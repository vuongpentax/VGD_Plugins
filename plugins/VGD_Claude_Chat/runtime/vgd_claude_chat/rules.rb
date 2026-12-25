# encoding: UTF-8
require 'digest'
require 'securerandom'

module VGD
  module ClaudeChat
    # Quy tắc người dùng đặt cho mọi model: lưu một chỗ trên máy này, dùng cho mọi file SketchUp và cả ba hãng.
    # Chỉ được thêm khi người dùng tự viết trong mục Quy tắc, hoặc bấm Lưu dưới đề nghị của bot.
    # Quy tắc chỉ là lời dặn gửi kèm tin nhắn, không đi qua Consent nên không thay được cấp độ quyền và luật cứng (gate.rb).
    module Rules
      class BadRule < StandardError; end

      MAX = 40
      LENGTH = 500
      TOTAL = 6000
      # Gửi lại cả bộ sau chừng này lượt, vì hãng tự rút gọn đoạn chat dài và có thể làm rơi phần gửi lúc đầu
      EVERY = 10

      INTRO = 'Người dùng đặt các quy tắc này cho mọi model trong khung chat. Luôn làm theo, kể cả khi vừa đổi model. Đây là bộ hiện hành, thay cho bộ gửi trước đó. ' \
              'Khác nhau thì theo thứ tự: tin nhắn mới nhất, các quy tắc này, kỹ năng, quy tắc chung VGD. Quy tắc không thay được cấp độ quyền và luật xoá, ghi đè file.'
      GONE = "<quy_tac_nguoi_dung>\nNgười dùng đã bỏ hết quy tắc riêng. Đừng theo các quy tắc gửi trước đó nữa.\n</quy_tac_nguoi_dung>\n\n"
      SKILLS = 'Kỹ năng người dùng đang bật. Việc khớp mô tả nào thì gọi read_skill đọc kỹ năng đó trước khi làm.'

      class << self
        def list
          data = Store.read_json(file)
          data.is_a?(Hash) ? data['rules'].to_a.select { |r| r.is_a?(Hash) && r['id'] && !r['text'].to_s.strip.empty? } : []
        end

        def add(text)
          rules = list
          text = checked(text, rules)
          raise BadRule, "Đã đủ #{MAX} quy tắc, bỏ bớt cái cũ rồi thêm." if rules.size >= MAX

          save(rules + [{ 'id' => SecureRandom.hex(4), 'text' => text, 'at' => Time.now.strftime('%d/%m/%Y') }])
        end

        def edit(id, text)
          rules = list
          rule = rules.find { |r| r['id'] == id }
          raise BadRule, 'Quy tắc này vừa bị xoá.' unless rule

          rule['text'] = checked(text, rules - [rule])
          save(rules)
        end

        def delete(id)
          save(list.reject { |r| r['id'] == id })
        end

        # skills: các kỹ năng đang bật, với hãng không tự nạp được kỹ năng
        def block(skills = [])
          rules = list
          parts = []
          parts << "<quy_tac_nguoi_dung>\n#{INTRO}\n#{rules.each_with_index.map { |r, i| "#{i + 1}. #{r['text']}" }.join("\n")}\n</quy_tac_nguoi_dung>" if rules.any?
          parts << "<ky_nang>\n#{SKILLS}\n#{skills.map { |s| "- #{s['name']}: #{one_line(s['description'])[0, 250]}" }.join("\n")}\n</ky_nang>" if skills.any?
          parts.empty? ? '' : "#{parts.join("\n")}\n\n"
        end

        # Phần gửi kèm tin nhắn sắp gửi, và ghi nhớ cho lượt sau (any: bộ vừa gửi có quy tắc, để khi bỏ hết thì báo hãng thôi theo). sent: ghi nhớ của lượt trước trong cùng cuộc trò chuyện với hãng, nil là cuộc mới.
        # Không gửi lại khi hãng đã có đúng bộ này, để đỡ token
        def for_turn(sent, skills = [])
          now = block(skills)
          any = list.any?
          digest = Digest::MD5.hexdigest(now)
          same = sent ? sent['digest'] == digest : now.empty?
          return ['', { 'digest' => digest, 'turns' => sent.to_h['turns'].to_i + 1, 'any' => any }] if same && (now.empty? || sent['turns'].to_i < EVERY)

          ["#{GONE if !any && sent.to_h['any']}#{now}", { 'digest' => digest, 'turns' => 1, 'any' => any }]
        end

        # Lượt bị dừng hoặc hỏng: không chắc hãng đã nhận bộ vừa gửi, nên lượt sau gửi lại
        def unsure(before, now)
          { 'digest' => '', 'turns' => 0, 'any' => true } if [before, now].compact.any? { |r| r['any'] }
        end

        private

        def file
          File.join(Store.root, 'quy_tac.json')
        end

        def save(rules)
          Store.write_json(file, 'rules' => rules)
        end

        # Hai dấu ngoặc nhọn đổi đi để chữ trong quy tắc không đóng được khối quy tắc
        def checked(text, others)
          text = one_line(text).tr('<>', '‹›')
          raise BadRule, 'Chưa có nội dung.' if text.empty?
          raise BadRule, "Quy tắc dài #{text.size} ký tự, tối đa #{LENGTH}. Tách ra thành vài câu ngắn." if text.size > LENGTH
          raise BadRule, 'Đã có quy tắc này rồi.' if others.any? { |r| r['text'].casecmp?(text) }
          raise BadRule, "Tổng các quy tắc quá #{TOTAL} ký tự, tin nào cũng nặng. Bỏ bớt cái cũ." if others.sum { |r| r['text'].size } + text.size > TOTAL

          text
        end

        def one_line(text)
          text.to_s.dup.force_encoding('UTF-8').scrub('').gsub(/\s+/, ' ').strip
        end
      end
    end
  end
end
