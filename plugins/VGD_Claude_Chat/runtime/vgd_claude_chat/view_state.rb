# encoding: UTF-8

module VGD
  module ClaudeChat
    # Những gì người dùng đang thấy trên màn hình: góc nhìn, scene, tag, món ẩn, mặt cắt, kiểu hiển thị, bóng đổ.
    # Ghi lại trước khi công cụ đổi qua scene khác, xong thì trả về đúng như cũ. Chỉ ghi vào model chỗ nào đang khác.
    class ViewState
      SHADOW = %w[DisplayShadows ShadowTime UseSunForAllShading Light Dark].freeze

      def self.camera(camera)
        same = Sketchup::Camera.new(camera.eye, camera.target, camera.up, camera.perspective?)
        same.aspect_ratio = camera.aspect_ratio unless camera.aspect_ratio.zero?
        camera.perspective? ? same.fov = camera.fov : same.height = camera.height
        same
      end

      def initialize(model)
        @model = model
        @camera = self.class.camera(model.active_view.camera)
        @page = model.pages.selected_page
        @tags = model.layers.map { |tag| [tag, tag.visible?] }
        @hidden = groups.map { |item| [item, item.hidden?] }
        @section = model.entities.active_section_plane
        @style = styles&.selected_style
        @render = model.rendering_options.map { |key, value| [key, value] }
        @shadow = shadow ? SHADOW.map { |key| [key, shadow[key]] } : []
        @sky = skies&.current
        @moves = moves ? moves['ShowTransition'] : nil
      end

      # Đổi scene ngay, không chạy hiệu ứng
      def still
        moves['ShowTransition'] = false if moves
      end

      def restore
        still
        pages = @model.pages
        # Mở lại scene cũ làm đổi góc nhìn, tag, kiểu hiển thị, nên phải làm trước rồi mới trả các phần kia
        pages.selected_page = @page if @page && pages.include?(@page) && !@page.equal?(pages.selected_page)
        restore_parts
      ensure
        moves['ShowTransition'] = @moves if moves
      end

      # Còn phần nào khác lúc đầu không (không kể góc nhìn, vì góc nhìn đặt lại được mà không cần bước Undo)
      def changed?
        @tags.any? { |tag, was| tag.valid? && tag.visible? != was } || @hidden.any? { |item, was| item.valid? && item.hidden? != was } ||
          @section != @model.entities.active_section_plane || @render.any? { |key, value| @model.rendering_options[key] != value } ||
          @shadow.any? { |key, value| shadow[key] != value } || styles && styles.selected_style != @style || skies && skies.current != @sky || !@page.nil? && @page != @model.pages.selected_page
      end

      private

      def restore_parts
        styles.selected_style = @style if styles && styles.selected_style != @style
        skies.current = @sky if skies && skies.current != @sky
        @render.each { |key, value| @model.rendering_options[key] = value if @model.rendering_options[key] != value }
        @shadow.each { |key, value| shadow[key] = value if shadow[key] != value }
        @hidden.each { |item, was| item.hidden = was if item.valid? && item.hidden? != was }
        @tags.each { |tag, was| tag.visible = was if tag.valid? && tag.visible? != was }
        section = @section if @section&.valid?
        @model.entities.active_section_plane = section if @model.entities.active_section_plane != section
        @model.active_view.camera = @camera
      end

      # Mọi nhóm, component trong model
      def groups
        ([@model.entities] + @model.definitions.reject(&:image?).map(&:entities)).flat_map { |list| list.select { |e| e.respond_to?(:definition) } }
      end

      def moves
        @model.options['PageOptions']
      end

      def styles
        @model.styles if @model.respond_to?(:styles)
      end

      # Bầu trời HDR, có từ SketchUp 2025
      def skies
        @model.environments if @model.respond_to?(:environments)
      end

      def shadow
        @model.shadow_info if @model.respond_to?(:shadow_info)
      end
    end
  end
end
