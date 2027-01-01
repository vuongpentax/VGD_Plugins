# encoding: UTF-8

module VGD
  module AiChat
    module PhoneLink
      # Nhắn bằng lời thường mà đúng y một lệnh ("còn bao nhiêu hạn mức", "mở Photoshop") thì khung chat tự làm, không gửi cho bot, không tốn token.
      # Cả câu phải khớp: thừa ra một chữ có nghĩa thì là lời giao việc, để nguyên cho bot. Thà bỏ sót còn hơn nuốt nhầm.
      module Plain
        LONGEST = 60
        # Chữ đệm ở hai đầu, bỏ đi không đổi nghĩa
        HEAD = '(?:em ơi|ê em|bot ơi|này|ê|em|bot) '.freeze
        TAIL = ' (?:đi em|em ơi|cho anh|cho tôi|cho mình|giúp anh|giùm anh|giúp|giùm|dùm|với|đi|nhé|nha|nghe|hỉ|hè|hả|ạ|em)'.freeze
        LOOK = '(?:cho anh |cho tôi )?(?:kiểm tra |xem |coi )?'.freeze
        OPEN = 'mở (.+)'.freeze
        FILE = 'gửi (?:anh |tôi |mình )?(?:file |tệp )?([^/:*?"<>|]+\.[a-z0-9]{2,6})(?: (?:về|qua|vô|vào|lên) (?:đây|điện thoại|telegram|tele))?'.freeze

        # [lệnh, mẫu]. busy: chỉ khi bot đang làm; lúc rảnh thì câu đó có thể là đang trả lời bot. exact: gõ không dấu thì không nhận, vì trùng chữ khác (dựng lại, đúng)
        ORDERS = [
          ['hanmuc', "#{LOOK}(?:còn (?:lại )?)?(?:bao nhiêu |mấy )?(?:phần trăm )?hạn mức(?: (?:của )?(?:claude|gemini|chatgpt|tuần|5 giờ))?(?: còn)?(?: lại)?(?: (?:bao nhiêu|mấy))?(?: phần trăm)?(?: (?:không|chưa|rồi))?"],
          ['hanmuc', 'hết hạn mức chưa'],
          ['trangthai', "#{LOOK}(?:trạng thái|(?:máy |bot |em )?đang làm (?:gì|chi|tới đâu|đến đâu)(?: (?:rồi|đó|vậy|rứa))?)"],
          ['trangthai', "(?:làm )?(?:xong chưa|(?:tới|đến) (?:đâu|mô) rồi)", :busy],
          ['chup', "(?:cho anh xem |cho xem |xem |chụp |gửi )(?:ảnh )?(?:màn hình|cửa sổ)"],
          ['mo', 'mở (?:app|ứng dụng|phần mềm|file)'],
          ['app', '(?:bật|tắt|bật tắt) (?:app|ứng dụng)'],
          ['gui', 'gửi (?:các |mấy )?(?:file|tệp)(?: vừa (?:làm|xong|làm xong))?(?: (?:về|qua|vô|vào) (?:đây|điện thoại|telegram|tele))?(?: cho khách)?'],
          ['quyen', '(?:đổi|chỉnh) (?:cấp độ |cấp |mức )?quyền'],
          ['model', '(?:đổi|chọn) model'],
          ['moi', '(?:mở )?(?:đoạn )?chat mới|mở đoạn mới'],
          ['doan', 'đổi đoạn(?: chat)?'],
          ['rutgon', 'rút gọn(?: (?:đoạn )?chat)?'],
          ['nhatky', "#{LOOK}nhật ký(?: màn hình)?"],
          ['dung', 'dừng(?: lại| hết| hết lại| việc đang làm)?', :busy, :exact]
        ].freeze

        # Tên người ta hay gọi, thêm vào tên thật của phần mềm
        CALLED = { 'su' => %w[su skp], 'max' => ['max', '3dsmax'], 'cad' => %w[cad], 'corel' => %w[corel], 'illus' => %w[ai], 'ps' => %w[ps], 'ppt' => %w[ppt] }.freeze

        class << self
          # Trả [lệnh, phần đi kèm], nil là lời giao việc. Lệnh 'mo!' kèm mã phần mềm
          def order(text, busy = false)
            words = clean(text)
            return if words.nil?

            # Gõ không dấu thì so với mẫu bỏ dấu
            bare = strip(words) == words
            fit = ->(pattern, more = '\A%s\z') { Regexp.new(format(more, "(?:#{bare ? strip(pattern) : pattern})")) }
            words = words.sub(fit.call(HEAD, '\A%s'), '')
            2.times { words = words.sub(fit.call(TAIL, '%s\z'), '') }
            found = ORDERS.find do |_, pattern, *kinds|
              words.match?(fit.call(pattern)) && (busy || !kinds.include?(:busy)) && !(bare && kinds.include?(:exact))
            end
            return [found[0], ''] if found
            return ['gui', $1] if words =~ fit.call(FILE)

            app = program($1) if words =~ fit.call(OPEN)
            ['mo!', app] if app
          end

          # Mã phần mềm theo tên, nil là không phải tên phần mềm nào
          def program(name)
            name = strip(name.to_s.strip.downcase)
            Links::NAMES.find { |id, label| ([label.downcase] + CALLED[id].to_a).include?(name) }&.first
          end

          # Bỏ dấu
          def strip(text)
            text.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').tr('đĐ', 'dD')
          end

          private

          def clean(text)
            text = text.to_s.strip
            return if text.empty? || text.size > LONGEST || text.include?("\n")

            text.unicode_normalize(:nfc).downcase.sub(/[.!?…]+\z/, '').gsub(/[,;]/, ' ').squeeze(' ').strip
          end
        end
      end
    end
  end
end
