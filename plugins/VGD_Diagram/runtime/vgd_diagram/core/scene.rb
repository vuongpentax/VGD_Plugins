# encoding: UTF-8
require 'tmpdir'
# Lấy hình học 3D của model để vẽ trong hộp thoại (chỉ đọc, không đổi model).
# Mỗi bản (Group/Component) là một "mảnh": các mặt nằm trực tiếp trong bản đó, đã đổi về tọa độ thế giới.
# Cấu kiện con có mảnh riêng, với biến đổi lồng nhau.
module VGD
  module Diagram
    module Scene
      extend self

      MAX_TRIANGLES = 1_000_000            # trên mức này dừng đọc và báo truncated (trước đây 100.000: model lớn bị mất phần sau)
      MM_PER_INCH = 25.4
      MAX_TEXTURE_BYTES = 1_500_000        # mỗi texture lớn hơn thì bỏ, dùng màu trung bình của vật liệu
      MAX_TEXTURE_TOTAL = 8_000_000        # tổng dung lượng texture gửi sang hộp thoại
      FLAG_UV_FRONT = 1
      FLAG_UV_BACK = 2
      FLAG_NORMALS = 4

      # Trả về {'parts' => [...], 'materials' => [...], 'triangles' => n, 'truncated' => bool}.
      # Mỗi mảnh: id, name, order, positions (mm, làm tròn 0,01, bộ ba đỉnh x y z của từng tam giác) và tùy chọn:
      #   normals (pháp tuyến từng đỉnh, chỉ khi mảnh có mặt cong làm mượt), uvs (u v từng đỉnh, khi có texture),
      #   mats (chỉ số vật liệu của từng tam giác, -1 là không có).
      # materials: [{color: [r, g, b], alpha, texture: data URL hoặc nil}].
      def build(model)
        build_from(model.entities)
      end

      # Hình học của một danh sách thực thể (phạm vi đã chọn).
      def build_from(entities)
        state = { 'parts' => [], 'materials' => [], 'triangles' => 0, 'truncated' => false, :material_ids => {}, :texture_bytes => 0 }
        collect(entities, Geom::Transformation.new, nil, state, nil, [])
        state.delete(:material_ids)
        state.delete(:texture_bytes)
        state
      end

      # inherited: vật liệu của bản cha gần nhất (mặt không có vật liệu riêng lấy theo bản chứa nó, như SketchUp).
      # tags: tên tag của các bản cha (từ ngoài vào trong), để Diagram ẩn / hiện theo tag trong khung 3D.
      def collect(entities, transform, owner, state, inherited, tags)
        faces = entities.select { |entity| entity.is_a?(Sketchup::Face) && ModelIO.visible?(entity) }
        add_part(owner, faces, transform, state, inherited, tags) unless faces.empty?
        entities.each do |entity|
          next unless ModelIO.instance?(entity) && ModelIO.visible?(entity)
          return if state['truncated']
          name = tag_name(entity)
          collect(ModelIO.children_entities(entity), transform * entity.transformation, entity, state, entity.material || inherited,
                  name && !tags.include?(name) ? tags + [name] : tags)
        end
      end

      def tag_name(entity)
        layer = entity.respond_to?(:layer) ? entity.layer : nil
        layer.respond_to?(:name) && !layer.name.to_s.empty? ? layer.name.to_s : nil
      end

      def add_part(owner, faces, transform, state, inherited, tags)
        rows = []
        faces.each do |face|
          rows << face_rows(face, transform, state, inherited)
          break if state['truncated']
        end
        rows.reject! { |row| row[:positions].empty? }
        return if rows.empty?
        part = {
          'id' => owner && owner.entityID,
          'name' => owner ? ModelIO.label(owner) : 'Khác',
          'order' => owner && owner.get_attribute(ModelIO::DICT, ModelIO::KEY_ORDER),
          'positions' => rows.flat_map { |row| row[:positions] },
          'tags' => tags
        }
        part['normals'] = rows.flat_map { |row| row[:smooth] ? row[:normals] : row[:flat] * (row[:positions].size / 3) } if rows.any? { |row| row[:smooth] }
        part['uvs'] = rows.flat_map { |row| row[:textured] ? row[:uvs] : [0.0, 0.0] * (row[:positions].size / 3) } if rows.any? { |row| row[:textured] }
        mats = rows.flat_map { |row| [row[:material]] * row[:triangles] }
        part['mats'] = mats if mats.any? { |index| index >= 0 }
        state['parts'] << part
      end

      # Mặt có cạnh làm mượt hoặc làm mềm (mặt cong như ống, bo góc): cần pháp tuyến từng đỉnh để vẽ nhẵn như SketchUp.
      def smooth_face?(face)
        face.edges.any? { |edge| edge.smooth? || edge.soft? }
      rescue StandardError
        false
      end

      # Chia mỗi đa giác thành tam giác (quạt từ đỉnh đầu). Dừng khi vượt giới hạn số tam giác.
      # Trả về {positions, normals, uvs, triangles, smooth, textured, material}; normals luôn có đủ (mặt phẳng dùng pháp tuyến của mặt).
      def face_rows(face, transform, state, inherited)
        material = face.material || face.back_material || inherited
        material_index = material_index_of(material, state)
        textured = material_index >= 0 && state['materials'][material_index]['texture'] ? true : false
        back = face.material.nil? && !face.back_material.nil?
        smooth = smooth_face?(face)
        flags = (smooth ? FLAG_NORMALS : 0) | (textured ? (back ? FLAG_UV_BACK : FLAG_UV_FRONT) : 0)
        mesh = face.mesh(flags)
        flat = transform_vector(transform, face.normal)
        row = { positions: [], normals: [], uvs: [], triangles: 0, smooth: smooth, textured: textured, material: material_index, flat: flat }
        mesh.polygons.each do |polygon|
          corners = polygon.map do |signed|
            index = signed.abs
            { point: to_mm(transform * mesh.point_at(index)),
              normal: smooth ? transform_vector(transform, mesh.normal_at(index)) : flat,
              uv: textured ? uv_of(mesh, index, back) : [0.0, 0.0] }
          end
          (1...corners.size - 1).each do |k|
            if state['triangles'] >= MAX_TRIANGLES
              state['truncated'] = true
              return row
            end
            state['triangles'] += 1
            row[:triangles] += 1
            [corners[0], corners[k], corners[k + 1]].each do |corner|
              row[:positions].concat(corner[:point])
              row[:normals].concat(corner[:normal]) if smooth   # mặt phẳng: pháp tuyến lấy từ row[:flat] khi cần (add_part), đỡ tốn bộ nhớ với model lớn
              row[:uvs].concat(corner[:uv]) if textured
            end
          end
        end
        row
      end

      def to_mm(point)
        point.to_a.map { |value| compact((value * MM_PER_INCH).round(2)) }
      end

      # 25.0 -> 25 (JSON ngắn hơn).
      def compact(value)
        value == value.to_i ? value.to_i : value
      end

      # Pháp tuyến sau biến đổi, độ dài 1, làm tròn 3 số lẻ.
      def transform_vector(transform, vector)
        moved = (transform * vector).to_a
        length = Math.sqrt(moved.sum { |value| value * value })
        length = 1.0 if length < 1e-9
        moved.map { |value| (value / length).round(3) }
      end

      def uv_of(mesh, index, back)
        uvq = mesh.uv_at(index, !back).to_a
        q = uvq[2].to_f.abs < 1e-9 ? 1.0 : uvq[2].to_f
        [(uvq[0] / q).round(4), (uvq[1] / q).round(4)]
      end

      # Chỉ số của vật liệu trong bảng state['materials'] (thêm nếu chưa có); -1 nếu không có vật liệu.
      def material_index_of(material, state)
        return -1 if material.nil?
        key = material.object_id
        return state[:material_ids][key] if state[:material_ids].key?(key)
        color = material.color
        entry = {
          'name' => material.display_name.to_s,
          'color' => [color.red, color.green, color.blue],
          'alpha' => material.alpha.to_f,
          'texture' => texture_data(material, state)
        }
        state['materials'] << entry
        state[:material_ids][key] = state['materials'].size - 1
      end

      # Texture của vật liệu thành data URL (ghi ra file tạm rồi đọc lại). Quá lớn, hoặc lỗi: nil (dùng màu của vật liệu).
      def texture_data(material, state)
        texture = material.texture
        return nil if texture.nil?
        path = File.join(Dir.tmpdir, "vgd_diagram_texture_#{Process.pid}_#{state['materials'].size}.jpg")
        texture.write(path)
        bytes = File.binread(path)
        return nil if bytes.bytesize > MAX_TEXTURE_BYTES || state[:texture_bytes] + bytes.bytesize > MAX_TEXTURE_TOTAL
        state[:texture_bytes] += bytes.bytesize
        'data:image/jpeg;base64,' + [bytes].pack('m0')
      rescue StandardError
        nil
      ensure
        File.delete(path) if path && File.exist?(path)
      end
    end
  end
end
