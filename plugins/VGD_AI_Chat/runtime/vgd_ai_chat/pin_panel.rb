# encoding: UTF-8

module VGD
  module AiChat
    # Ngăn Comment của khung chat, phần nằm trong SketchUp: đặt ghim, danh sách ghim, và những việc chỉ người dùng được làm
    # (sửa chữ, đánh dấu xong, xoá, cho làm theo ghim của người khác). Trang nằm ở bong bóng chung, bấm gì thì tới đây qua desk.rb
    class PinPanel
      # push: gửi một sự kiện sang giao diện. focus: đưa khung chat lên để gõ chữ
      def initialize(push, focus)
        @push = push
        @focus = focus
      end

      # Những nút trên trang
      ACTS = %w[pins_open pin_tool pin_add pin_cancel pin_edit pin_done pin_delete pin_allow pin_show].freeze

      def add_callbacks(dialog)
        ACTS.each { |what| dialog.add_action_callback(what) { |_, *args| act(what, *args) } }
      end

      # Người dùng bấm trên trang
      def act(what, one = nil, two = nil)
        case what
        when 'pins_open', 'pin_tool' then one == true ? start : stop
        when 'pin_add' then add(one.to_s)
        when 'pin_cancel' then drop_draft
        when 'pin_edit' then change { |pins| pins.edit(one.to_s, two.to_s) unless two.to_s.strip.empty? }
        when 'pin_done' then change { |pins| pins.done(one.to_s, two == true) }
        when 'pin_delete' then change { |pins| pins.delete(one.to_s) }
        when 'pin_allow' then change { |pins| pins.allow([one.to_s]) }
        when 'pin_show' then show(one.to_s)
        end
      end

      def push_state
        @push.call(value)
      end

      def value
        pins = Pins.current
        { 'type' => 'pins', 'tool' => !@tool.nil?, 'draft' => @anchor && { 'place' => @anchor['names'].join(' › ') },
          'unsaved' => !pins.nil? && pins.model.path.to_s.empty?, 'always' => defined?(PinOverlay) ? true : false,
          'list' => pins ? pins.all.map { |pin| row(pins, pin) } : [] }
      end

      # Mở file khác, hoặc đóng khung: bỏ ghim đang gõ dở và trả lại công cụ chọn
      def close
        return unless @tool || @anchor

        @anchor = nil
        stop
      end

      # ---- PinTool gọi

      def placed(anchor, model)
        @anchor = anchor
        @anchor_model = model
        push_state
        @focus.call
      end

      def clicked(pin)
        @push.call('type' => 'pin_focus', 'uid' => pin['uid'])
        @focus.call
      end

      # Công cụ của một tab khác tắt thì không liên quan tới công cụ đang bật ở tab này
      def stopped(tool)
        return unless tool.equal?(@tool)

        @tool = nil
        push_state
      end

      private

      def row(pins, pin)
        spot = pins.spot(pin)
        place = spot.path.nil? || spot.path.empty? ? pin['names'] : Pins.names(spot.path)
        { 'uid' => pin['uid'], 'n' => pin['n'], 'text' => pin['text'], 'by' => pin['by'], 'at' => pin['at'], 'done' => pin['done'],
          'mine' => pins.mine?(pin), 'allowed' => pins.allowed?(pin), 'lost' => spot.path.nil?, 'place' => place.join(' › '),
          'replies' => pin['replies'].map { |r| { 'at' => r['at'].to_s[0, 20], 'text' => r['text'] } } }
      end

      def start
        model = Sketchup.active_model
        if model && @tool.nil?
          @tool = PinTool.new(self)
          @tool_model = model
          model.select_tool(@tool)
        end
        push_state
      end

      # Trả công cụ chọn thì SketchUp gọi deactivate, từ đó về stopped
      def stop
        tool = @tool
        @tool_model.select_tool(nil) if tool && @tool_model.valid?
        @tool = nil if tool.equal?(@tool)
        push_state
      end

      def add(text)
        return if @anchor.nil? || text.strip.empty? || (Tab.multi? && !@anchor_model.equal?(Sketchup.active_model))

        change { |pins| pins.add(@anchor, text) }
        drop_draft
      end

      def drop_draft
        @anchor = nil
        @tool.draft = nil if @tool
        push_state
        PinView.refresh
      end

      def change
        pins = Pins.current
        return unless pins

        yield(pins)
        push_state
        PinView.refresh
      end

      # Về đúng góc nhìn lúc đặt ghim và chọn món, để người dùng thấy ngay chỗ đó
      def show(uid)
        pins = Pins.current
        pin = pins&.find(uid)
        return unless pin

        pins.model.active_view.camera = Pins.camera_from(pin['camera']) if pin['camera']
        path = pins.spot(pin).path
        # SketchUp chỉ cho chọn món ở đúng tầng đang mở, nên ở tầng ngoài thì chọn nhóm ngoài cùng
        if path && !path.empty? && pins.model.active_path.nil?
          pins.model.selection.clear
          pins.model.selection.add(path.first)
        end
        PinView.refresh
      end
    end
  end
end
