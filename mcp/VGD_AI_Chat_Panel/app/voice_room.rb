# encoding: UTF-8

module VGD
  module AiChat
    # Nút micro trong khung chat: trang tự thu (ui/voice.js), gửi tiếng qua đây, máy này đổi ra chữ (nghe.rb) rồi đưa chữ vào ô nhắn cho người dùng soi. Không tự gửi.
    # Đặt chồng lên Panel. Bản cài thiếu phần nghe thì còn đường cũ: bảng giọng nói của Windows (voice.rb).
    module VoiceRoom
      # Trang thu tối đa chừng này giây
      SECONDS = 120
      BYTES = SECONDS * 16_000 * 2 + 64_000

      def add_callbacks
        super
        @dialog.add_action_callback('voice_sound') { |_, id, sound| voice_sound(id.to_s, sound.to_s) }
      end

      # agreed: đồng ý tải gói tiếng Việt ở lần đầu
      def open_voice(agreed)
        return super unless Listen.able?
        return voice_state('thu', 'giay' => SECONDS) if Listen.ready?
        return voice_state('xin', 'mb' => Listen::PACK.megabytes) unless agreed || Listen::PACK.loading?

        voice_state('tai', 'mb' => Listen::PACK.megabytes)
        Listen::PACK.fetch { |why| why ? voice_state('hong', 'chu' => "Chưa tải được gói tiếng Việt. #{why}") : voice_state('thu', 'giay' => SECONDS) }
      end

      private

      # id: lần thu mà trang đang chờ, trả lời kèm lại để trang bỏ lần đã thôi
      def voice_sound(id, sound)
        bytes = sound.unpack1('m')
        return voice_state('hong', 'id' => id, 'chu' => 'Đoạn thu trống hoặc dài quá.') unless bytes.bytesize.between?(2, BYTES)

        Listen.hear(bytes) do |text, why|
          why ? voice_state('hong', 'id' => id, 'chu' => why) : voice_state('xong', 'id' => id, 'chu' => text, 'so' => Heard.numbers(text))
        end
      end

      def voice_state(state, more = {})
        push({ 'type' => 'voice', 'state' => state }.merge(more))
      end
    end

    Panel.prepend(VoiceRoom)
  end
end
