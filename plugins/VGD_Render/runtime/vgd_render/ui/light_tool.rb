# encoding: UTF-8
# Công cụ Đặt đèn trong SketchUp (như công cụ Light của D5, từ 0.20.0-beta.15): bấm lên một mặt trong khung nhìn
# SketchUp để thêm đèn tại đó, chiếu theo pháp tuyến của mặt (phía nhìn thấy). Gõ 1, 2, 3, 4 rồi Enter (ô Measurements)
# để chọn đèn điểm, đèn rọi, đèn mảng, đèn dải; Esc để thoát. Đặt xong thì khung Render (nếu đang mở) hiện và chọn đèn đó.
module VGD
  module Render
    class LightTool
      KEYS = { '1' => 'point', '2' => 'spot', '3' => 'rect', '4' => 'strip' }.freeze
      NAMES = { 'point' => 'đèn điểm', 'spot' => 'đèn rọi', 'rect' => 'đèn mảng', 'strip' => 'đèn dải' }.freeze
      PREVIEW = 8.0 # inch: dài vạch xem trước hướng chiếu

      class << self
        attr_writer :last_type

        def last_type
          @last_type || 'spot'
        end
      end

      attr_reader :type

      def initialize(type = nil)
        @type = RenderLights::TYPES.include?(type) ? type : self.class.last_type
      end

      def activate
        @ip = Sketchup::InputPoint.new
        @hover = nil
        status
      end

      def deactivate(view)
        view.invalidate
      end

      def resume(_view)
        status
      end

      def onCancel(_reason, _view)
        Sketchup.active_model.select_tool(nil)
      end

      def enableVCB?
        true
      end

      def onUserText(text, view)
        type = KEYS[text.to_s.strip]
        if type
          @type = type
          self.class.last_type = type
        else
          UI.beep
        end
        status
        view.invalidate
      end

      def onMouseMove(_flags, x, y, view)
        @ip.pick(view, x, y)
        @hover = target(view)
        view.tooltip = @hover ? "Đặt #{NAMES[@type]}" : ''
        view.invalidate
      end

      def onLButtonDown(_flags, x, y, view)
        @ip.pick(view, x, y)
        hit = target(view)
        unless hit
          Sketchup.status_text = 'Bấm lên một mặt của model để đặt đèn.'
          return
        end
        instance = RenderLights.place_at(view.model, @type, hit[0], hit[1])
        Dialog.light_placed(instance)
        view.invalidate
      rescue StandardError => e
        UI.messagebox("Không thêm được đèn: #{e.message}")
      end

      def draw(view)
        return unless @hover
        point, normal = @hover
        tip = point.offset(normal, PREVIEW)
        view.line_width = 2
        view.drawing_color = 'orange'
        view.draw(GL_LINES, [point, tip])
        view.draw_points([point], 8, 2, 'orange')
      end

      def getExtents
        bounds = Geom::BoundingBox.new
        bounds.add(Sketchup.active_model.bounds)
        bounds.add(@hover[0], @hover[0].offset(@hover[1], PREVIEW)) if @hover
        bounds
      end

      # Điểm và pháp tuyến (hệ thế giới, đã chuẩn hóa, quay về phía máy ảnh) của mặt dưới con trỏ; nil nếu không có mặt.
      def target(view)
        face = @ip.valid? ? @ip.face : nil
        return nil unless face
        normal = face.normal.transform(@ip.transformation).normalize
        normal.reverse! if normal.dot(view.camera.direction) > 0
        [@ip.position, normal]
      end

      private

      def status
        Sketchup.status_text = "Bấm lên một mặt để đặt #{NAMES[@type]}. Gõ 1 đèn điểm, 2 đèn rọi, 3 đèn mảng, 4 đèn dải rồi Enter; Esc để thoát."
        Sketchup.vcb_label = 'Loại đèn'
        Sketchup.vcb_value = KEYS.key(@type)
      end
    end
  end
end
