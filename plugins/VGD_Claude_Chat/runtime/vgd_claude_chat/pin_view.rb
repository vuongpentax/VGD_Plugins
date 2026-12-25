# encoding: UTF-8

module VGD
  module ClaudeChat
    # Vẽ ghim lên khung nhìn bằng toạ độ màn hình. Dùng chung cho lớp phủ (từ SketchUp 2023) và công cụ đặt ghim.
    module PinDrawing
      COLORS = { mine: [180, 137, 99], other: [70, 110, 150], lost: [140, 140, 140] }.freeze
      WHITE = [255, 255, 255].freeze
      RADIUS = 11
      HIT = 14

      module_function

      # Từ SketchUp 2025 toạ độ màn hình tính theo điểm đã co giãn; trước đó là điểm ảnh thật
      def scale
        Sketchup.version.to_i >= 25 ? 1.0 : UI.scale_factor
      end

      # Các ghim chưa xong cùng chỗ trên màn hình: [ghim, điểm, loại màu]
      def on_screen(view)
        pins = Pins.of(view.model)
        return [] unless pins

        pins.open.map do |pin|
          spot = pins.spot(pin)
          place = project(view, spot.world)
          next unless place

          [pin, place, spot.path.nil? ? :lost : (pins.mine?(pin) ? :mine : :other)]
        end.compact
      end

      def project(view, world)
        camera = view.camera
        return if camera.perspective? && (world - camera.eye).dot(camera.direction) <= 0

        # Đang mở sửa một nhóm thì có bản SketchUp hiểu điểm theo toạ độ trong nhóm; đo bằng điểm giữa khung nhìn rồi mới chiếu
        world = world.transform(view.model.edit_transform.inverse) if local?(view)
        view.screen_coords(world)
      end

      def local?(view)
        return false if view.model.active_path.nil?

        camera = view.camera
        middle = camera.eye.offset(camera.direction, 100)
        off = [middle, middle.transform(view.model.edit_transform.inverse)].map do |p|
          seen = view.screen_coords(p)
          seen ? Math.hypot(seen.x - view.vpwidth / 2.0, seen.y - view.vpheight / 2.0) : Float::INFINITY
        end
        off[1] < off[0] - 2
      end

      def draw_pins(view)
        on_screen(view).each { |pin, place, kind| draw_pin(view, place, pin['n'].to_s, COLORS[kind]) }
      end

      def draw_pin(view, place, label, color)
        size = RADIUS * scale
        disc(view, place, size + 2 * scale, WHITE)
        disc(view, place, size, color)
        view.draw_text(Geom::Point3d.new(place.x, place.y, 0), label, size: 9, bold: true, color: Sketchup::Color.new(*WHITE),
                                                                      align: TextAlignCenter, vertical_align: TextVerticalAlignCenter)
      end

      def disc(view, center, radius, color)
        view.drawing_color = Sketchup::Color.new(*color)
        points = (0...24).map { |i| Geom::Point3d.new(center.x + radius * Math.cos(i * Math::PI / 12), center.y + radius * Math.sin(i * Math::PI / 12), 0) }
        view.draw2d(GL_POLYGON, points)
      end

      def pin_at(view, x, y)
        reach = HIT * scale
        on_screen(view).reverse.find { |_, place, _| (place.x - x).abs <= reach && (place.y - y).abs <= reach }&.first
      end
    end

    # Lớp phủ: chỉ vẽ, không nhận chuột, không chiếm công cụ đang dùng. Lớp phủ không phải đối tượng trong model
    if defined?(Sketchup::Overlay)
      class PinOverlay < Sketchup::Overlay
        ID = 'vgd.claude_chat.comment'

        def initialize
          super(ID, 'VGD Claude Chat · Comment')
        end

        # Vẽ theo màn hình nên không có vùng 3D; hộp rỗng để Zoom Extents không bị ảnh hưởng
        def getExtents
          Geom::BoundingBox.new
        end

        def draw(view)
          PinDrawing.draw_pins(view) unless PinView.quiet?
        rescue StandardError
          nil
        end
      end
    end

    # Bật tắt lớp phủ cho từng model. SketchUp 2022 không có lớp phủ: ghim chỉ hiện khi đang bật công cụ Comment
    module PinView
      class << self
        def show(model)
          return unless model && defined?(PinOverlay) && model.respond_to?(:overlays)

          old = model.overlays.find { |o| o.overlay_id == PinOverlay::ID }
          model.overlays.remove(old) if old
          overlay = PinOverlay.new
          model.overlays.add(overlay)
          overlay.enabled = true
        rescue StandardError
          nil
        end

        def hide(model)
          return unless model && defined?(PinOverlay) && model.respond_to?(:overlays)

          old = model.overlays.find { |o| o.overlay_id == PinOverlay::ID }
          model.overlays.remove(old) if old
        rescue StandardError
          nil
        end

        def refresh
          Sketchup.active_model&.active_view&.invalidate
        end

        # Bot chụp ảnh thì ghim không được che hình
        def without_pins
          @quiet = true
          yield
        ensure
          @quiet = false
        end

        def quiet?
          @quiet == true
        end
      end
    end

    # Công cụ Comment: bấm vào món thì đặt ghim, bấm vào ghim có sẵn thì mở ghim đó trong khung chat
    class PinTool
      # on: đối tượng có placed(anchor), clicked(ghim), stopped
      def initialize(on)
        @on = on
        @input = Sketchup::InputPoint.new
      end

      # Điểm vừa bấm, còn hiện trong lúc gõ chữ; nil để bỏ
      attr_writer :draft

      def activate
        Sketchup.status_text = 'Comment: bấm vào món cần sửa để đặt ghim, bấm vào ghim để đọc. Esc để thôi.'
        PinView.refresh
      end

      def deactivate(view)
        view.invalidate
        @on.stopped(self)
      end

      def suspend(view)
        view.invalidate
      end

      def resume(view)
        activate
        view.invalidate
      end

      def onCancel(reason, view)
        view.model.select_tool(nil) unless reason == 2
      end

      def onMouseMove(_flags, x, y, view)
        view.invalidate if @input.pick(view, x, y)
      end

      def onLButtonDown(_flags, x, y, view)
        pin = PinDrawing.pin_at(view, x, y)
        return @on.clicked(pin) if pin

        @input.pick(view, x, y)
        return unless @input.valid?

        @draft = @input.position
        view.invalidate
        @on.placed(anchor(view), view.model)
      end

      def getExtents
        box = Geom::BoundingBox.new
        box.add(@input.position) if @input.valid?
        box
      end

      def draw(view)
        @input.draw(view) if @input.valid? && @input.display?
        # Có lớp phủ rồi thì ghim đã hiện sẵn
        PinDrawing.draw_pins(view) unless defined?(PinOverlay)
        place = @draft && PinDrawing.project(view, @draft)
        PinDrawing.draw_pin(view, place, '+', PinDrawing::COLORS[:mine]) if place
      end

      private

      # Món ghim bám vào là nhóm hoặc component trong cùng dưới chuột; không có nhóm nào thì bám vào chính mặt, cạnh đó
      def anchor(view)
        path = full_path(view.model)
        steps = path.select { |e| Pins::INSTANCES.include?(e.typename) }
        steps = path.first(1) if steps.empty?
        world = @input.position
        move = steps.empty? ? nil : Pins.of(view.model).world_transform(steps)
        steps = [] unless move
        { 'path' => steps.map(&:persistent_id).join('.'), 'names' => Pins.names(steps), 'world' => world.to_a.map(&:to_f),
          'local' => (move ? world.transform(move.inverse) : world).to_a.map(&:to_f), 'camera' => Pins.camera_values(view.camera) }
      end

      # Đang mở sửa một nhóm thì đường dẫn phải tính từ ngoài cùng của model
      def full_path(model)
        path = @input.instance_path.to_a.select { |e| e.respond_to?(:persistent_id) }
        opened = model.active_path.to_a
        return path if opened.empty? || path.empty? || path.first == opened.first || path.first.parent == model

        opened + path
      end
    end
  end
end
