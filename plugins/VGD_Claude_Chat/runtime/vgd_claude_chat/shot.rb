# encoding: UTF-8

module VGD
  module ClaudeChat
    # Chụp model theo scene, theo món, theo góc chuẩn, rồi trả màn hình của người dùng về như cũ.
    class Shot
      M = Solids
      # Hướng nhìn và hướng lên của các góc chuẩn
      VIEWS = {
        'truoc' => [[0, 1, 0], [0, 0, 1]], 'sau' => [[0, -1, 0], [0, 0, 1]], 'trai' => [[1, 0, 0], [0, 0, 1]], 'phai' => [[-1, 0, 0], [0, 0, 1]],
        'tren' => [[0, 0, -1], [0, 1, 0]], 'duoi' => [[0, 0, 1], [0, 1, 0]], 'phoi_canh' => [[-1, 1.4, -0.9], [0, 0, 1]]
      }.freeze
      FOV = 35.0
      # Lề quanh món
      MARGIN = 1.1

      class BadInput < StandardError; end

      def initialize(model, pins)
        @model = model
        @pins = pins
        @view = model.active_view
      end

      # scene: tên. items: id các món. look: tên góc chuẩn. Khối chụp ảnh lúc góc nhìn đã sẵn sàng
      def take(scene: nil, items: [], look: nil, camera: nil, &shoot)
        return PinView.without_pins(&shoot) unless scene || items.any? || look || camera
        # Góc 2 điểm tụ, Match Photo: API không cho dựng lại, đổi đi là người dùng mất góc đó
        raise BadInput, 'Người dùng đang nhìn ở góc 2 điểm tụ nên không đổi góc được. Chụp góc hiện tại (bỏ comment, scene, mon, goc).' if @view.camera.is_2d?

        scene ? in_scene(scene) { aim(items, look, camera, &shoot) } : in_place { aim(items, look, camera, &shoot) }
      end

      private

      # Chỉ đổi góc nhìn: không đụng tới model, không thành bước Undo nào
      def in_place
        before = ViewState.camera(@view.camera)
        yield
      ensure
        @view.camera = before if before
      end

      # Mở scene làm đổi tag, món ẩn, mặt cắt, kiểu hiển thị. Làm trong một thao tác rồi huỷ thao tác đó, sau đó soát lại từng thứ
      def in_scene(name)
        page = @model.pages.find { |p| p.name == name } || @model.pages.find { |p| p.name.casecmp?(name) }
        raise BadInput, "Không có scene #{name}. Có: #{@model.pages.map(&:name).first(40).join(', ')}." unless page

        before = ViewState.new(@model)
        @model.start_operation('Chụp ảnh', true)
        begin
          before.still
          @model.pages.selected_page = page
          # Đặt thẳng góc nhìn của scene, khỏi phụ thuộc SketchUp đã đổi góc xong chưa
          @view.camera = ViewState.camera(page.camera) if page.use_camera? && !page.camera.is_2d?
          yield
        ensure
          before.restore
          @model.abort_operation
          put_back(before)
        end
      end

      def put_back(before)
        return before.restore unless before.changed?

        @model.start_operation('Trả lại khung nhìn', true)
        before.restore
        @model.commit_operation
      end

      def aim(items, look, camera, &shoot)
        @view.camera = camera if camera
        frame(items, look) if items.any? || look
        PinView.without_pins(&shoot)
      end

      def frame(items, look)
        now = @view.camera
        flat = look ? look != 'phoi_canh' : !now.perspective?
        way, up = look ? VIEWS[look] : [now.direction.to_a, now.up.to_a].map { |v| v.map(&:to_f) }
        corners = corners_of(items)
        way = M.unit(way)
        right = M.unit(M.cross(way, up))
        up = M.cross(right, way)
        low, high = M.limits(corners)
        middle = low.zip(high).map { |a, b| (a + b) / 2.0 }
        spots = corners.map { |c| M.minus(c, middle).then { |v| [M.dot(v, right).abs, M.dot(v, up).abs, -M.dot(v, way)] } }
        aspect = @view.vpwidth.to_f / [@view.vpheight, 1].max
        flat ? flat_camera(middle, way, up, spots, aspect) : deep_camera(middle, way, up, spots, aspect, now.perspective? ? now.fov : FOV)
      end

      def flat_camera(middle, way, up, spots, aspect)
        far = spots.map(&:last).max + 1000 / 25.4
        camera = camera_at(middle, way, up, far)
        camera.perspective = false
        camera.height = [spots.map { |s| s[1] }.max, spots.map { |s| s[0] }.max / aspect, 0.5].max * 2 * MARGIN
        @view.camera = camera
      end

      # Lùi ra vừa đủ để mọi góc của món nằm trong khung
      def deep_camera(middle, way, up, spots, aspect, fov)
        tall = Math.tan(fov * Math::PI / 360)
        far = spots.map { |x, y, near| [y / tall, x / (tall * aspect)].max * MARGIN + near }.max
        camera = camera_at(middle, way, up, [far, 1.0].max)
        camera.fov = fov
        @view.camera = camera
      end

      def camera_at(middle, way, up, far)
        eye = M.minus(middle, way.map { |v| v * far })
        Sketchup::Camera.new(Geom::Point3d.new(*eye), Geom::Point3d.new(*middle), Geom::Vector3d.new(*up))
      end

      # Tám góc hộp bao của các món, hoặc của mọi thứ đang hiện
      def corners_of(ids)
        boxes = ids.any? ? boxes_of(ids) : seen_boxes
        raise BadInput, 'Model chưa có gì đang hiện để chụp.' if boxes.empty?

        boxes.flat_map { |low, high| [0, 1].product([0, 1], [0, 1]).map { |pick| pick.each_with_index.map { |k, i| [low, high][k][i].to_f } } }
      end

      def boxes_of(ids)
        solids = Solids.new(@model, @pins)
        places = solids.places
        ids.map do |id|
          path = places.find { |p| p.last.persistent_id.to_s == id || p.map(&:persistent_id).join('.') == id }
          raise BadInput, "Không thấy món id #{id} đang hiện#{' trong scene này' if @model.pages.selected_page}." unless path

          solids.reach(path) || raise(BadInput, "Món id #{id} không có hình gì để chụp.")
        end
      end

      def seen_boxes
        @model.entities.select { |e| e.respond_to?(:bounds) && !e.hidden? && e.layer.visible? && !e.bounds.empty? && !e.respond_to?(:get_plane) }.map { |e| [e.bounds.min.to_a, e.bounds.max.to_a] }
      end
    end
  end
end
