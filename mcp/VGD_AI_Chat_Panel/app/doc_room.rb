# encoding: UTF-8

module VGD
  module AiChat
    # Đọc câu trả lời thành tiếng khi bot xong lượt (trang: ui/read.js), có nút tắt, nhớ qua lần mở sau. Đặt chồng lên Panel sau PhoneRoom.
    # Chỉ đọc đoạn đang hiện, và chỉ lượt nhắn ở máy tính: lượt từ điện thoại thì không ai ngồi ở máy mà nghe.
    module ReadRoom
      SETTING = 'doc_tieng'.freeze

      def add_callbacks
        super
        @dialog.add_action_callback('read_on') { |_, on| read_on(on == true) }
      end

      def over
        last = @work.data['log'].last.to_h
        aloud = read_on? && shown? && !job? && !phone_hears? && last['role'] == 'assistant'
        super
        read_aloud(last['text']) if aloud
      end

      private

      def read_on?
        Store.settings[SETTING] != false
      end

      def read_on(on)
        Store.save_setting(SETTING, on)
        push_read
      end

      def push_state
        super
        push_read
      end

      def push_read
        push('type' => 'read_set', 'on' => read_on?)
      end

      def read_aloud(text)
        parts = Spoken.parts(text)
        push('type' => 'read', 'parts' => parts) if parts.any?
      end
    end

    Panel.prepend(ReadRoom)
  end
end
