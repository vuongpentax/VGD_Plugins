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
      # Đọc một mạch; chế độ Render đọc từng lượt bằng Job (từ 0.20.0-beta.50), ra đúng cùng kết quả.
      def build(model, known = {})
        job = Job.new(model, known, count: false)
        job.step(nil)
        job.result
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

      FACE_BATCH = 200 # mặt mỗi phần việc khi đọc từng lượt (một mesh lớn vẫn chia nhỏ được)
      CHILD_BATCH = 2000 # đối tượng duyệt mỗi phần việc khi tìm bản đặt trong một tập lớn

      # Một lần đọc model chia thành nhiều phần việc nhỏ (từ 0.20.0-beta.50): step(hạn) làm từng phần cho tới hạn rồi
      # trả lại, để SketchUp vẽ màn chờ của hộp thoại và nhận nút Hủy giữa các lượt. Thứ tự đọc giữ đúng như đọc đệ quy
      # trước đây (ngăn xếp khung thay cho đệ quy), nên kết quả giống hệt. Không dùng Fiber: mã gốc của SketchUp chạy
      # trên ngăn xếp nhỏ của Fiber dễ làm SketchUp thoát đột ngột.
      # Tiến độ: trước hết đếm số mặt cần đọc (mỗi định nghĩa một phần việc, bỏ định nghĩa khung render đã có), rồi
      # đếm mặt đã đọc. Tổng là ước lượng (mặt ẩn vẫn đếm, định nghĩa đọc lại khi bản cha khác màu), nên tiến độ dừng
      # ở 0.99 cho tới khi xong.
      class Job
        include ModelExport

        attr_reader :faces_done, :faces_total

        # count = false: không đếm trước số mặt (đọc một mạch không cần tiến độ).
        def initialize(model, known, count: true)
          @model = model
          @known = known || {}
          @sent = {}
          @meshes = []
          @nodes = []
          @materials = []
          @material_ids = {}
          @stats = { 'triangles' => 0, 'new_triangles' => 0, 'meshes' => 0, 'new_meshes' => 0, 'nodes' => 0,
                     'instances' => 0, 'textures' => 0, 'skipped_textures' => 0, 'lights' => 0, 'assets' => 0, 'scatter' => 0 }
          @root = add_node('SketchUp', ROOT_MATRIX.dup)
          @faces_done = 0
          @faces_total = 0
          @count_sum = 0
          @count_queue = count ? nil : []
          @frames = [frame(model.entities, :model, nil, @root)]
          @done = false
        end

        def done?
          @done
        end

        # Làm từng phần việc cho tới khi xong hoặc quá hạn (giây theo Process::CLOCK_MONOTONIC; nil = đọc một mạch).
        # Luôn làm ít nhất một phần. Trả về true khi đã đọc xong.
        def step(deadline)
          until @done
            work
            break if deadline && Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
          end
          @done
        end

        def progress
          return 1.0 if @done
          return 0.0 unless @faces_total.positive?
          [@faces_done.to_f / @faces_total, 0.99].min
        end

        def result
          @result ||= begin
            @stats['meshes'] = @sent.count { |_key, info| !info['empty'] }
            @stats['new_meshes'] = @meshes.size
            @stats['triangles'] = @sent.values.sum { |info| info['tris'].to_i }
            @stats['nodes'] = @nodes.size
            sent = @sent.transform_values { |info| info.reject { |name, _| name == 'mesh' } }
            [{ meshes: @meshes, nodes: @nodes, roots: [@root], materials: @materials }, @stats, sent]
          end
        end

        private

        # Một tập đang đọc (thay cho một tầng đệ quy). Struct thay Hash cho nhanh (model nhiều component có hàng nghìn khung).
        Frame = Struct.new(:entities, :owner, :inherited, :node, :stage, :key, :index, :list, :faces, :face_index, :info,
                           :tris_before, :groups)

        def frame(entities, owner, inherited, node)
          Frame.new(entities, owner, inherited, node, :start)
        end

        def work
          return count_step if @count_queue.nil? || !@count_queue.empty?
          top = @frames.last
          return @done = true if top.nil?
          case top.stage
          when :start then start_frame(top)
          when :faces then face_batch(top)
          else child_batch(top)
          end
        end

        # Đếm mặt: phần việc đầu lập danh sách cần đếm, mỗi phần sau đếm một tập (model hoặc một định nghĩa).
        def count_step
          if @count_queue.nil?
            owners = @known.values.map { |info| info['owner'] }.uniq
            @count_queue = []
            @count_queue << @model.entities unless owners.include?('model')
            @model.definitions.each do |definition|
              next if owners.include?(definition.entityID)
              next if definition.respond_to?(:image?) && definition.image?
              next if definition.respond_to?(:count_used_instances) && definition.count_used_instances.zero?
              @count_queue << definition.entities
            end
          else
            @count_sum += @count_queue.shift.count { |entity| entity.is_a?(Sketchup::Face) }
          end
          @faces_total = [@count_sum, 1].max if @count_queue.empty?
        end

        # Đầu một khung: mesh của tập này đã có (lần này hay khung render) thì dùng lại, không thì chuẩn bị đọc mặt.
        # info: owner, mats (vật liệu đã dùng), layers (tag của các mặt), tris, empty, và mesh = chỉ số mesh trong GLB
        # lần này (nil khi giao diện đã có mesh đó).
        def start_frame(top)
          owner = top.owner
          inherited = top.inherited
          key = "#{owner_id(owner)}|#{inherited ? inherited.entityID : 0}"
          top.key = key
          top.stage = :children
          top.index = 0
          return if @sent.key?(key)
          if @known.key?(key)
            @sent[key] = @known[key].merge('mesh' => nil)
            return
          end
          faces = top.entities.select { |entity| entity.is_a?(Sketchup::Face) && ModelIO.visible?(entity) }
          info = { 'owner' => owner_id(owner), 'mats' => [], 'layers' => [], 'tris' => 0, 'faces' => faces.size, 'empty' => faces.empty? }
          return @sent[key] = info if faces.empty?
          top.stage = :faces
          top.faces = faces
          top.face_index = 0
          top.info = info
          top.tris_before = @stats['new_triangles']
          top.groups = Hash.new { |hash, index| hash[index] = { 'positions' => [], 'normals' => [], 'uvs' => [], 'indices' => [] } }
        end

        def face_batch(top)
          faces = top.faces
          info = top.info
          inherited = top.inherited
          groups = top.groups
          stop = [top.face_index + FACE_BATCH, faces.size].min
          (top.face_index...stop).each do |index|
            face = faces[index]
            material = face.material || face.back_material || inherited
            info['mats'] |= [material.entityID] if material
            info['layers'] |= [face.layer.entityID] if face.layer
            mat = material_index(material)
            textured = mat && @materials[mat]['image'] ? true : false
            add_face(groups[mat], face, textured, face.material.nil? && !face.back_material.nil?)
          end
          @faces_done += stop - top.face_index
          top.face_index = stop
          return if stop < faces.size
          primitives = top.groups.map { |index, prim| prim.merge('material' => index) }
          @meshes << { 'name' => top.owner.equal?(:model) ? 'Model' : top.owner.name.to_s, 'primitives' => primitives }
          info['mesh'] = @meshes.size - 1
          info['tris'] = @stats['new_triangles'] - top.tris_before
          @sent[top.key] = info
          top.faces = nil
          top.groups = nil
          top.stage = :children
        end

        # Gắn hình vào node (lần đầu), rồi duyệt tiếp các đối tượng: gặp bản đặt cần đọc tiếp thì đẩy khung con lên
        # ngăn xếp (khung con đọc xong mới duyệt tiếp ở đây, đúng thứ tự đệ quy).
        def child_batch(top)
          if top.list.nil?
            info = @sent[top.key]
            unless info['empty']
              geometry = add_node('', nil)
              @nodes[geometry]['mesh'] = info['mesh']
              @nodes[geometry]['extras'] = { 'meshKey' => top.key }
              @nodes[top.node]['children'] << geometry
            end
            top.list = top.entities.to_a
          end
          list = top.list
          index = top.index
          stop = [index + CHILD_BATCH, list.size].min
          while index < stop
            entity = list[index]
            index += 1
            next unless ModelIO.instance?(entity) && ModelIO.visible?(entity)
            top.index = index
            child = add_child(entity, top)
            return @frames << frame(entity.definition.entities, entity.definition, entity.material || top.inherited, child) if child
          end
          top.index = index
          @frames.pop if index >= list.size
        end

        # Node của một bản đặt. Trả về node khi cần đọc tiếp định nghĩa của nó (nil với đèn và mô hình thư viện).
        def add_child(entity, top)
          child = add_node(label(entity), entity.transformation.to_a.map(&:to_f))
          @nodes[top.node]['children'] << child
          light = RenderLights.settings(entity)
          if light
            @stats['lights'] += 1
            @nodes[child]['extras'] = { 'light' => light, 'pid' => entity.persistent_id }
            return nil
          end
          asset = RenderAssets.asset_of(entity)
          if asset
            @stats['assets'] += 1
            @nodes[child]['extras'] = { 'asset' => asset, 'pid' => entity.persistent_id }
            return nil
          end
          scatter = RenderScatter.settings(entity)
          if scatter
            @stats['scatter'] += 1
            @nodes[child]['extras'] = { 'scatter' => scatter, 'pid' => entity.persistent_id }
          end
          # Đối tượng ngoài cùng mang pid để chọn trong khung render (bản lồng bên trong thì không).
          @nodes[child]['extras'] ||= { 'pid' => entity.persistent_id } if top.owner.equal?(:model)
          @stats['instances'] += 1
          child
        end
      end

      private

      def add_node(name, matrix)
        @nodes << { 'name' => name, 'matrix' => matrix, 'mesh' => nil, 'children' => [] }
        @nodes.size - 1
      end

      def label(entity)
        name = entity.name.to_s.strip
        name.empty? ? entity.definition.name.to_s : name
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
