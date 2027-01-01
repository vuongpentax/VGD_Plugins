# encoding: UTF-8

module VGD
  module AiChat
    # Tin thoại từ điện thoại (nghe.rb). Nghe ra chữ rồi luôn nhắn lại chữ đó cho người dùng thấy. Có số đo, số lượng hay lời xoá, đè thì phải bấm Đúng mới giao cho bot,
    # kể cả ở Toàn quyền, vì nghe sai một số là vẽ sai cả món. Trong lúc chờ mà nhắn hay nói thêm thì coi là lời sửa, gộp lại.
    class Phone
      YES = /\A(?:đúng|đúng rồi|dung|dung roi|phải|phải rồi|ok|oke|ừ|chuẩn|làm đi|đúng,? làm đi)(?: em| nghe| nhé| hỉ| đó)?[.!]*\z/i.freeze
      NO = /\A(?:sai|sai rồi|không phải|bỏ|bỏ đi|thôi|hủy|huỷ)[.!]*\z/i.freeze

      # Tin thoại đang nghe dở thì khung chat đừng tắt để cập nhật
      def hearing?
        @hearing.to_i.positive?
      end

      private

      # Bản cài thiếu phần nghe thì trả false, để báo như trước
      def take_voice(message)
        voice = message['voice']
        return false unless voice && Listen.able?
        return say('Tin thoại dài quá 10 phút, chia ra giúp.') if voice['duration'].to_i > Listen::LONGEST
        return say('Tin thoại lớn hơn 20 MB, Telegram không cho máy tính tải. Chia ra giúp.') if voice['file_size'].to_i > BIGGEST

        seen(message)
        @hearing = @hearing.to_i + 1
        say("Lần đầu nghe tin thoại nên đang tải gói tiếng Việt (#{Listen::PACK.megabytes} MB, một lần thôi). Xong sẽ làm tới tin này.") unless Listen.ready? || Listen::PACK.loading?
        line = @line
        line.download(voice['file_id']) do |bytes, error|
          next heard(line) { say('Không tải được tin thoại vừa gửi. Gửi lại giúp.') } if error

          Listen.hear(bytes) { |text, why| heard(line) { why ? say(why) : understood(message, text) } }
        end
        true
      end

      # Trong lúc nghe mà người dùng đã ngắt điện thoại thì thôi
      def heard(line)
        @hearing -= 1 if @hearing.to_i.positive?
        yield if line.equal?(@line) && on?
      end

      def understood(message, text)
        return say('Không nghe ra lời nào. Nói gần micro hơn rồi gửi lại giúp.') if text.empty?

        order = plain_order(message, text)
        if order
          say("Nghe được: #{text}")
          return obey(*order)
        end
        text = [words(message), text].reject(&:empty?).join("\n")
        return check_voice(message, text) if @unsure || Heard.check?(text)

        say("Nghe được: #{text}")
        begin_work(quoted(message, text), [])
      end

      # Hỏi lại trước khi làm. Câu trước còn chờ thì gộp vào, câu hỏi cũ hết hiệu lực
      def check_voice(message, text)
        old, @unsure = @unsure, nil
        settle_ask(old[:mark], 'Gộp vào tin dưới') if old
        said = [*old.to_h[:said], text]
        ask = { said: said, work: [*old.to_h[:work], quoted(message, text)] }
        head = Heard.danger?(said.join("\n")) ? 'Có lời xoá hoặc đè, xem lại cho chắc.' : 'Soi lại số giúp.'
        lines = said.map { |one| Heard.bold(one) }.join("\n")
        offer("Nghe được:\n#{lines}\n\n#{head} Sai chỗ nào thì nhắn hoặc nói lại chỗ đó.", { '1' => 'Đúng, làm đi', '0' => 'Bỏ' }) { |choice| voice_checked(ask, choice == '1') }
        ask[:mark] = @asks.keys.last
        @unsure = ask
      end

      def voice_checked(ask, right)
        return 'Tin này đã xử lý rồi' unless @unsure.equal?(ask)

        @unsure = nil
        begin_work(ask[:work].join("\n"), []) if right
        right ? 'Đúng, đang làm' : 'Đã bỏ'
      end

      # Nhắn chữ trong lúc câu hỏi lại còn chờ: đồng ý, bỏ, hoặc sửa. Trả true khi đã xử lý xong
      def answer_voice(message, text)
        return false if @unsure.nil? || text.empty? || message.key?('forward_origin')

        ask = @unsure
        return settle_ask(ask[:mark], voice_checked(ask, true)) || true if text.match?(YES)
        return settle_ask(ask[:mark], voice_checked(ask, false)) || true if text.match?(NO)

        @unsure = nil
        settle_ask(ask[:mark], 'Đã nhận lời sửa, đang làm')
        begin_work("#{ask[:work].join("\n")}\n[Người dùng soi lại chữ máy nghe được ở trên và sửa: #{text}]", [])
        true
      end

      def forget_voice
        settle_ask(@unsure[:mark], 'Đã bỏ') if @unsure && @line
        @unsure = nil
      end
    end
  end
end
