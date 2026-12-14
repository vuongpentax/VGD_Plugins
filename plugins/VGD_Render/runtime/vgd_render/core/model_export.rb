# encoding: UTF-8
require 'tmpdir'
require_relative 'render_materials'
require_relative 'render_lights'
require_relative 'render_assets'
require_relative 'render_scatter'
# Đọc model SketchUp thành dữ liệu cho GlbWriter (chỉ đọc, không đổi model). Dùng cho chế độ Render (ui/render.js).
# Ẩn / hiện theo đúng quy tắc của sơ đồ (ModelIO.visible?).
#
# Mỗi định nghĩa (component, group) thành MỘT mesh ở tọa độ riêng của nó; mỗi bản đặt trong model là một node có ma
# trận biến đổi. Bản lặp lại (ghế, cửa, cây) dùng chung mesh, khung render vẽ bằng instancing. Mặt không có vật liệu
# riêng lấy vật liệu của bản chứa nó (như SketchUp), nên cùng một định nghĩa có thể ra nhiều mesh khi bản cha khác màu.
# Đơn vị giữ nguyên inch trong mesh và node; node gốc đổi sang mét và trục Y hướng lên (quy ước glTF).
# Đèn (RenderLights, từ 0.20.0-beta.14): bản đặt của định nghĩa đèn thành node không hình, extras {light, pid}.
# Mô hình thư viện (RenderAssets, từ 0.20.0-beta.24): hộp thay thế thành node không hình, extras {asset, pid}.
# Vùng rải (RenderScatter, từ 0.20.0-beta.25): xuất như bản đặt thường, thêm extras {scatter, pid}.
module VGD
  module Render
    module ModelExport
      extend self

      INCH_TO_M = 0.0254
      # SketchUp (x, y, z) inch, Z hướng lên  ->  glTF (x, z, -y) mét, Y hướng lên. Ma trận cột trước.
      ROOT_MATRIX = [INCH_TO_M, 0, 0, 0, 0, 0, -INCH_TO_M, 0, 0, INCH_TO_M, 0, 0, 0, 0, 0, 1].freeze
      FLAG_UV_FRONT = 1
      FLAG_UV_BACK = 2
      FLAG_NORMALS = 4
      MAX_TEXTURE_BYTES = 16_000_000 # texture lớn hơn thì bỏ, dùng màu của vật liệu (tránh treo khi gửi sang hộp thoại)

      # Trả về [dữ liệu cho GlbWriter.build, thống kê, các mesh có trong lần này].
      # known (LiveSync): khóa mesh -> thông tin, các mesh khung render đã có từ lần gửi trước và chưa bị đổi. Mesh có
      # trong known không đọc lại mặt: node hình chỉ ghi khóa (extras.meshKey), giao diện dùng lại hình đã có. Kết quả
      # thứ ba là known cho lần sau (mọi mesh của model hiện tại, kể cả mesh rỗng để khỏi quét lại mặt).
      def build(model, known = {})
        @known = known || {}
        @sent = {}
        @meshes = []
        @nodes = []
        @materials = []
        @material_ids = {}
        @stats = { 'triangles' => 0, 'new_triangles' => 0, 'meshes' => 0, 'new_meshes' => 0, 'nodes' => 0,
                   'instances' => 0, 'textures' => 0, 'skipped_textures' => 0, 'lights' => 0, 'assets' => 0, 'scatter' => 0 }
        root = add_node('SketchUp', ROOT_MATRIX.dup)
        add_contents(model.entities, :model, nil, root)
        @stats['meshes'] = @sent.count { |_key, info| !info['empty'] }
        @stats['new_meshes'] = @meshes.size
        @stats['triangles'] = @sent.values.sum { |info| info['tris'].to_i }
        @stats['nodes'] = @nodes.size
        sent = @sent.transform_values { |info| info.reject { |name, _| name == 'mesh' } }
        [{ meshes: @meshes, nodes: @nodes, roots: [root], materials: @materials }, @stats, sent]
      end

      # Bỏ khỏi known các mesh bị ảnh hưởng bởi thay đổi trong SketchUp (LiveSync): hình của định nghĩa đổi (owners:
      # 'model' hoặc entityID của định nghĩa), vật liệu đổi (entityID), tag đổi ẩn / hiện (entityID). Lần build sau đọc
      # lại các mesh đó.
      def invalidate(known, owners: [], materials: [], layers: [])
        known.reject do |_key, info|
          owners.include?(info['owner']) || !(info['mats'] & materials).empty? || !(info['layers'] & layers).empty?
        end
      end

      def owner_id(owner)
        owner.equal?(:model) || owner.is_a?(Sketchup::Model) ? 'model' : owner.entityID
      end

      # Camera đang xem trong SketchUp, đã đổi sang hệ tọa độ của khung render (mét, Y hướng lên).
      def camera(view)
        camera_data(view.camera)
      end

      # Một camera SketchUp bất kỳ (camera đang xem, camera của Scene) theo hệ tọa độ của khung render.
      def camera_data(cam)
        { 'eye' => to_render(cam.eye), 'target' => to_render(cam.target), 'up' => direction(cam.up),
          'fov' => cam.perspective? ? cam.fov.to_f : 35.0, 'perspective' => cam.perspective?,
          'fov_is_height' => cam.respond_to?(:fov_is_height?) ? cam.fov_is_height? : true }
      end

      def to_render(point)
        x, y, z = point.to_a
        [x * INCH_TO_M, z * INCH_TO_M, -y * INCH_TO_M]
      end

      def direction(vector)
        x, y, z = vector.to_a
        [x, z, -y]
      end

      private

      def add_node(name, matrix)
        @nodes << { 'name' => name, 'matrix' => matrix, 'mesh' => nil, 'children' => [] }
        @nodes.size - 1
      end

      # owner: định nghĩa chứa entities (hoặc :model), dùng làm khóa để bản lặp lại dùng chung mesh. Hình nằm ở một node
      # con riêng (ma trận đơn vị, extras.meshKey), để giao diện thay node đó bằng hình đã có khi mesh không gửi lại.
      def add_contents(entities, owner, inherited, node)
        key, info = mesh_for(entities, owner, inherited)
        unless info['empty']
          geometry = add_node('', nil)
          @nodes[geometry]['mesh'] = info['mesh']
          @nodes[geometry]['extras'] = { 'meshKey' => key }
          @nodes[node]['children'] << geometry
        end
        entities.each do |entity|
          next unless ModelIO.instance?(entity) && ModelIO.visible?(entity)
          child = add_node(label(entity), entity.transformation.to_a.map(&:to_f))
          @nodes[node]['children'] << child
          light = RenderLights.settings(entity)
          if light
            @stats['lights'] += 1
            @nodes[child]['extras'] = { 'light' => light, 'pid' => entity.persistent_id }
            next
          end
          asset = RenderAssets.asset_of(entity)
          if asset
            @stats['assets'] += 1
            @nodes[child]['extras'] = { 'asset' => asset, 'pid' => entity.persistent_id }
            next
          end
          scatter = RenderScatter.settings(entity)
          if scatter
            @stats['scatter'] += 1
            @nodes[child]['extras'] = { 'scatter' => scatter, 'pid' => entity.persistent_id }
          end
          # Đối tượng ngoài cùng mang pid để chọn trong khung render (bản lồng bên trong thì không).
          @nodes[child]['extras'] ||= { 'pid' => entity.persistent_id } if owner.equal?(:model)
          @stats['instances'] += 1
          add_contents(entity.definition.entities, entity.definition, entity.material || inherited, child)
        end
      end

      def label(entity)
        name = entity.name.to_s.strip
        name.empty? ? entity.definition.name.to_s : name
      end

      # Trả về [khóa, thông tin]. Thông tin: owner, mats (vật liệu đã dùng), layers (tag của các mặt), tris, empty, và
      # mesh = chỉ số mesh trong GLB lần này (nil khi giao diện đã có mesh đó).
      def mesh_for(entities, owner, inherited)
        key = "#{owner_id(owner)}|#{inherited ? inherited.entityID : 0}"
        return [key, @sent[key]] if @sent.key?(key)
        if @known.key?(key)
          @sent[key] = @known[key].merge('mesh' => nil)
          return [key, @sent[key]]
        end
        faces = entities.select { |entity| entity.is_a?(Sketchup::Face) && ModelIO.visible?(entity) }
        info = { 'owner' => owner_id(owner), 'mats' => [], 'layers' => [], 'tris' => 0, 'faces' => faces.size, 'empty' => faces.empty? }
        unless faces.empty?
          before = @stats['new_triangles']
          info['mesh'] = add_mesh(owner.equal?(:model) ? 'Model' : owner.name.to_s, faces, inherited, info)
          info['tris'] = @stats['new_triangles'] - before
        end
        @sent[key] = info
        [key, info]
      end

      def add_mesh(name, faces, inherited, info)
        groups = Hash.new { |hash, index| hash[index] = { 'positions' => [], 'normals' => [], 'uvs' => [], 'indices' => [] } }
        faces.each do |face|
          material = face.material || face.back_material || inherited
          info['mats'] |= [material.entityID] if material
          info['layers'] |= [face.layer.entityID] if face.layer
          index = material_index(material)
          textured = index && @materials[index]['image'] ? true : false
          add_face(groups[index], face, textured, face.material.nil? && !face.back_material.nil?)
        end
        primitives = groups.map { |index, prim| prim.merge('material' => index) }
        @meshes << { 'name' => name, 'primitives' => primitives }
        @meshes.size - 1
      end

      # Đỉnh của một mặt nối thẳng vào primitive (không gộp đỉnh giữa các mặt: cạnh giữa hai mặt phẳng phải sắc).
      # UV có cho MỌI mặt: mặt có texture lấy UV của SketchUp, mặt không texture chiếu phẳng theo mặt (đơn vị mét),
      # để giai đoạn vật liệu gán ảnh PBR được ngay.
      def add_face(prim, face, textured, back)
        smooth = face.edges.any? { |edge| edge.smooth? || edge.soft? }
        flags = (smooth ? FLAG_NORMALS : 0) | (textured ? (back ? FLAG_UV_BACK : FLAG_UV_FRONT) : 0)
        mesh = face.mesh(flags)
        normal = face.normal
        axes = normal.axes
        base = prim['positions'].size / 3
        (1..mesh.count_points).each do |index|
          point = mesh.point_at(index)
          prim['positions'].concat(point.to_a.map(&:to_f))
          prim['normals'].concat((smooth ? mesh.normal_at(index) : normal).normalize.to_a.map(&:to_f))
          prim['uvs'].concat(textured ? texture_uv(mesh, index, back) : planar_uv(point, axes))
        end
        mesh.polygons.each do |polygon|
          corners = polygon.map { |signed| base + signed.abs - 1 }
          (1...corners.size - 1).each do |k|
            prim['indices'].push(corners[0], corners[k], corners[k + 1])
            @stats['new_triangles'] += 1
          end
        end
      end

      def texture_uv(mesh, index, back)
        u, v, q = mesh.uv_at(index, !back).to_a
        q = 1.0 if q.to_f.abs < 1e-9
        [u / q, 1.0 - v / q] # glTF đặt gốc UV ở góc trên trái, SketchUp ở góc dưới trái
      end

      def planar_uv(point, axes)
        vector = Geom::Vector3d.new(*point.to_a)
        [vector.dot(axes[0]) * INCH_TO_M, 1.0 - vector.dot(axes[1]) * INCH_TO_M]
      end

      def material_index(material)
        return nil if material.nil?
        return @material_ids[material.entityID] if @material_ids.key?(material.entityID)
        color = material.color
        @materials << { 'name' => material.display_name.to_s, 'color' => [color.red, color.green, color.blue],
                        'alpha' => material.alpha.to_f, 'image' => texture_image(material),
                        'key' => RenderMaterials.key(material) }
        @material_ids[material.entityID] = @materials.size - 1
      end

      # Ảnh texture gốc (ghi ra file tạm rồi đọc lại). Lỗi hoặc quá lớn: nil, dùng màu của vật liệu.
      def texture_image(material)
        texture = material.texture
        return nil if texture.nil?
        png = File.extname(texture.filename.to_s).casecmp('.png').zero?
        path = File.join(Dir.tmpdir, "vgd_render_render_texture_#{Process.pid}_#{@materials.size}#{png ? '.png' : '.jpg'}")
        texture.write(path)
        bytes = File.binread(path)
        if bytes.bytesize > MAX_TEXTURE_BYTES
          @stats['skipped_textures'] += 1
          return nil
        end
        @stats['textures'] += 1
        { 'bytes' => bytes, 'mime' => png ? 'image/png' : 'image/jpeg' }
      rescue StandardError
        @stats['skipped_textures'] += 1
        nil
      ensure
        File.delete(path) if path && File.exist?(path)
      end
    end
  end
end
