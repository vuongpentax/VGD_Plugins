# encoding: UTF-8

module VGD
  module ClaudeChat
    # Ngăn Comment trong khung chat: đặt ghim, danh sách ghim, và những việc chỉ người dùng được làm
    # (sửa chữ, đánh dấu xong, xoá, cho làm theo ghim của người khác)
    class PinPanel
      # push: gửi một sự kiện sang giao diện. focus: đưa khung chat lên để gõ chữ
      def initialize(push, focus)
        @push = push
        @focus = focus
      end

      def add_callbacks(dialog)
        dialog.add_action_callback('pins_open') { |_, on| on == true ? start : stop }
        dialog.add_action_callback('pin_tool') { |_, on| on == true ? start : stop }
        dialog.add_action_callback('pin_add') { |_, text| add(text.to_s) }
        dialog.add_action_callback('pin_cancel') { |_| drop_draft }
        dialog.add_action_callback('pin_edit') { |_, uid, text| change { |pins| pins.edit(uid.to_s, text.to_s) unless text.to_s.strip.empty? } }
        dialog.add_action_callback('pin_done') { |_, uid, on| change { |pins| pins.done(uid.to_s, on == true) } }
        dialog.add_action_callback('pin_delete') { |_, uid| change { |pins| pins.delete(uid.to_s) } }
        dialog.add_action_callback('pin_allow') { |_, uid| change { |pins| pins.allow([uid.to_s]) } }
        dialog.add_action_callback('pin_show') { |_, uid| show(uid.to_s) }
      end

      def push_state
        pins = Pins.current
        @push.call('type' => 'pins', 'tool' => !@tool.nil?, 'draft' => @anchor && { 'place' => @anchor['names'].join(' › ') },
                   'unsaved' => !pins.nil? && pins.model.path.to_s.empty?, 'always' => defined?(PinOverlay) ? true : false,
                   'list' => pins ? pins.all.map { |pin| row(pins, pin) } : [])
      end

      # Mở file khác, hoặc đóng khung: bỏ ghim đang gõ dở và trả lại công cụ chọn
      def close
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
