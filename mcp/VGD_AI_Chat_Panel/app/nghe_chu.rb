# encoding: UTF-8

module VGD
  module AiChat
    # Lời nghe được (nghe.rb) trước khi đưa cho người dùng xem: đổi tên phần mềm bị ghi theo âm về đúng tên, và tìm chỗ có số, có lời xoá để hỏi lại.
    # Không sửa số bao giờ: số nghe sao để vậy cho người dùng tự soi. Mẫu lấy từ những gì TinyASR ghi ra khi nghe 120 câu giọng máy, thử bằng dev/test_nghe.rb.
    module Heard
      UP = '(?:up|áp|ắp|ấp|úp|ạp|ắt)'.freeze
      # [mẫu, chữ đúng]. Xét lần lượt, không phân biệt hoa thường, chỉ khớp trọn chữ
      NAMES = [
        ['[bp]enxi két(?: ' + UP + ')', 'bên SketchUp'],
        ['(?:(?:sờ|sơ|s|xờ|xì|sì|xi|ích|ít) )+(?:két|kết|kéch|kếch|kẹt|cát)(?: ' + UP + ')?', 'SketchUp'],
        ['(?:(?:sờ|sơ|xì|sì|s) )*(?:ske?t?ch ?up|s?ketup|két ' + UP + ')', 'SketchUp'],
        ['(?:ba|3) ?(?:đê|đề|để|d|đi)(?: ?(?:ét|ép|ếch|ết|s))? ?(?:mác|mắc|mát|max|mạc|mắt)', '3ds Max'],
        ['ba,? (?:mác|max)', '3ds Max'],
        ['(?:ô tô|ôtô|au tô|âu tô|auto) ?(?:cát|cáp|cad|cắt|két)', 'AutoCAD'],
        ['(?:phô tô|phô to|photo|phốt)(?: (?:xô|sô))? ?(?:xốp|xóp|sốp|sóp|shop|xộp)', 'Photoshop'],
        ['(?:cô|co|cò|có|cồ|kho) ?ren(?:der| đờ| đơ| đưa)+(?: ?(?:rò|ro|rô|do|đo|dò|zo))+', 'CorelDRAW'],
        ['(?:cô|co|cò) ?(?:reo|réo|rel)', 'Corel'],
        ['in ?(?:lốt|lớt|lát|lót|lết|lợt) ?(?:trai|chạy|chây|trây|tray|chay|cháy|trấy) ?(?:tơ|tư|tờ|to|tớ)', 'Illustrator'],
        ['i[nl]+ust?r?ator|inlet traitor', 'Illustrator'],
        ['[áắạ]c (?:chi|ki|khi|si|chì) (?:cát|cad|cắt|cáp)', 'Archicad'],
        ['(?<!lợi )(?<!hữu )(?<!có )(?:ích|ếch|éch|ít) ?(?:sell|sel|xèo|xeo|xéo|cel|xen|sèo)', 'Excel'],
        ['(?<=vô |vào |trong |mở |qua |bằng )(?:ích|ếch) theo', 'Excel'],
        ['(?<=vô |vào |trong |mở |qua |bằng )(?:quật|quợt|quớt|quất|guật|uốt)', 'Word'],
        ['(?:bao|pao|pau|pô|pâu) ?(?:poi|point|boi|poin)', 'PowerPoint'],
        ['(?:lay|lai|lây|lê|lei) (?:ao|ảo|áo|out|aó|âu)', 'LayOut'],
        ['(?:bê|pê|pi|bi) (?:đê|đi|d) ?(?:ép phờ|ép|f|ét|ếp)', 'PDF'],
        ['tê ?lê ?gam|tele?gam', 'Telegram'],
        ['(?:đê|đi) (?:năm|5)(?: ren(?:der| đờ| đơ))?', 'D5'],
        ['(?:ren|gen)(?: đen)? (?:đơ|đưa|đờ|đo|đớ)', 'render'],
        ['com ?p[ôo] ?(?:nần|lần|nền|nân|nầng)', 'component'],
        ['mô (?:đồ|đô|đờ|đeo)(?! gỗ| ăn)', 'model'],
        ['(?:mắt )?(?:mắt|mát) tơ', 'master'],
        ['(?<=lưu )(?:phai|phái|phi)|(?<=lưu )phải(?= lại)|fiel', 'file'],
        ['(?<=khổ )a (?:ba|3)', 'A3'], ['(?<=khổ )a (?:bốn|4)', 'A4'], ['(?<=khổ )a (?:hai|2)', 'A2'], ['(?<=khổ )a (?:một|1)', 'A1']
      ].map { |pattern, name| [/(?<![\p{L}\p{N}])(?:#{pattern})(?![\p{L}\p{N}])/i, name] }.freeze
      # Tên có số ở trong: không phải số đo
      NUMBERED = /(?<![\p{L}\p{N}])(?:3ds Max|A[0-4]|D5|SU ?20\d\d)(?![\p{L}\p{N}])/.freeze

      DIGIT = 'không|một|mốt|hai|ba|bốn|tư|năm|lăm|nhăm|sáu|bảy|bẩy|tám|chín|mười|mươi|trăm|nghìn|ngàn|triệu|tỷ|tỉ|chục|linh|lẻ|rưỡi'.freeze
      UNIT = 'mét vuông|mét khối|mét|mi li mét|mi li|xăng ti mét|xăng ti|phân|tấc|ly|li|mm|cm|dm|m2|m²|m|độ|phần trăm|%'.freeze
      # Cả cụm: số bằng chữ hay chữ số, đơn vị xen giữa ("hai mét bảy lăm"), kể cả mã như S0502
      NUMBER = /(?<![\p{L}\p{N}])(?:âm |trừ )?(?:\p{L}{0,3}\d[\d.,:x]*|#{DIGIT})(?:[ ]?(?:m\d+|#{UNIT}|#{DIGIT}|\d[\d.,]*|phẩy|trên)(?![\p{L}\p{N}]))*/i.freeze
      # Đứng một mình thì thường không phải số: "một cái", "không", "tư vấn", "mười phần" thì vẫn là số
      ALONE = /\A(?:không|một|tư|tỷ|tỉ|linh|lẻ)\z/i.freeze
      DANGER = /(?<![\p{L}\p{N}])(?:x[oó]á|xóa|xoá|đè|ghi đè|lưu đè|bỏ hết|dọn hết|xoá hết|gỡ)(?![\p{L}\p{N}])/i.freeze

      class << self
        def fix(text)
          said = NAMES.inject(text.to_s.unicode_normalize(:nfc).strip) { |now, (pattern, name)| now.gsub(pattern, name) }
          said.sub(/\A\p{Ll}/) { |first| first.upcase }
        end

        # Các cụm số theo thứ tự nói, giữ nguyên chữ nghe được
        def numbers(text)
          spots(text).map { |from, to| text[from...to] }
        end

        def danger?(text)
          text.match?(DANGER)
        end

        # Phải hỏi lại người dùng rồi mới làm, dù đang ở cấp quyền nào
        def check?(text)
          danger?(text) || spots(text).any?
        end

        # Chữ HTML của Telegram, số in đậm
        def bold(text)
          at = 0
          spots(text).map do |from, to|
            piece = "#{PhoneLink::Words.safe(text[at...from])}<b>#{PhoneLink::Words.safe(text[from...to])}</b>"
            at = to
            piece
          end.join + PhoneLink::Words.safe(text[at..-1])
        end

        private

        def spots(text)
          names = matches(text, NUMBERED)
          matches(text, NUMBER).map { |from, to| [from, from + text[from...to].sub(/[\s.,:]+\z/, '').size] }
                               .reject { |from, to| text[from...to].match?(ALONE) || names.any? { |a, b| from < b && to > a } }
        end

        def matches(text, pattern)
          found, at = [], 0
          while (one = pattern.match(text, at))
            found << [one.begin(0), one.end(0)]
            at = [one.end(0), one.begin(0) + 1].max
          end
          found
        end
      end
    end
  end
end
