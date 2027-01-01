# encoding: UTF-8

module VGD
  module AiChat
    # Đọc câu trả lời thành tiếng khi bot xong lượt (doc.rb, trang: ui/read.js), có nút tắt, nhớ qua lần mở sau. Đặt chồng lên Panel sau PhoneRoom.
    # Chỉ đọc đoạn đang hiện, và chỉ lượt nhắn ở máy tính: lượt từ điện thoại thì không ai ngồi ở máy mà nghe.
    # Dài thì đọc từng đoạn, đoạn trước xong mới làm đoạn sau, nên bấm tắt là thôi ngay.
    module ReadRoom
      SETTING = 'doc_tieng'.freeze
      HELLO = 'Dạ, em đọc bằng giọng này nghe anh chị.'.freeze

      def add_callbacks
        super
        @dialog.add_action_callback('read_on') { |_, on, agreed| read_on(on == true, agreed == true) }
        @dialog.add_action_callback('read_voice') { |_, name| read_voice(name.to_s) }
        @dialog.add_action_callback('read_stop') { |_| read_stop }
      end

      def over
        last = @work.data['log'].last.to_h
        aloud = read_on? && shown? && !job? && !phone_hears? && last['role'] == 'assistant'
        super
        read_aloud(Spoken.parts(last['text'])) if aloud
      end

      private

      def read_on?
        Speak.able? && Speak.ready? && Store.settings[SETTING] != false
      end

      # agreed: đồng ý tải gói giọng ở lần đầu
      def read_on(on, agreed)
        return unless Speak.able?

        Store.save_setting(SETTING, on)
        read_stop unless on
        push_read
        return if !on || Speak.ready? || !agreed

        Speak::PACK.fetch do |why|
          push_read(why)
          read_aloud([HELLO]) unless why
        end
        push_read
      end

      def read_voice(name)
        return unless Speak::VOICES.any? { |one, _| one == name }

        Store.save_setting(Speak::SETTING, name)
        push_read
        read_aloud([HELLO]) if read_on?
      end

      def push_state
        super
        push_read
      end

      # able: gói cài có phần đọc. stage: chua (chưa tải giọng), tai, san
      def push_read(why = nil)
        push('type' => 'read_set', 'able' => Speak.able?, 'on' => read_on?, 'stage' => Speak.ready? ? 'san' : Speak::PACK.loading? ? 'tai' : 'chua', 'mb' => Speak::PACK.megabytes,
             'voices' => Speak::VOICES, 'voice' => Speak.voice, 'error' => why && "Chưa tải được giọng đọc. #{why}")
      end

      def read_stop
        @reading = nil
      end

      def read_aloud(parts)
        read_next(@reading = SecureRandom.hex(4), parts, true) if parts.any?
      end

      def read_next(id, parts, first)
        return if parts.empty? || @reading != id || !shown?

        Speak.say(parts[0]) do |sound|
          next if sound.nil? || @reading != id || !shown?

          push('type' => 'read', 'first' => first, 'sound' => [sound].pack('m0'))
          read_next(id, parts.drop(1), false)
        end
      end
    end

    Panel.prepend(ReadRoom)
  end
end
