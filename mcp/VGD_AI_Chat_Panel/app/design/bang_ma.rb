# encoding: UTF-8

module VGD
  module OfficeLink
    # Font VNI-... và .Vn... không theo Unicode: cùng một chữ "Đà" phải gõ bằng mã khác. Bot luôn viết tiếng Việt bình thường, đổi mã ở đây.
    module Fonts
      class Missing < StandardError; end

      def self.pairs(text)
        text.split.map { |one| one.split(':') }.to_h
      end

      VNI = pairs('á:aù à:aø ả:aû ã:aõ ạ:aï â:aâ ấ:aá ầ:aà ẩ:aå ẫ:aã ậ:aä ă:aê ắ:aé ằ:aè ẳ:aú ẵ:aü ặ:aë é:eù è:eø ẻ:eû ẽ:eõ ẹ:eï ê:eâ ế:eá ề:eà ể:eå ễ:eã ệ:eä ' \
                  'í:í ì:ì ỉ:æ ĩ:ó ị:ò ó:où ò:oø ỏ:oû õ:oõ ọ:oï ô:oâ ố:oá ồ:oà ổ:oå ỗ:oã ộ:oä ơ:ô ớ:ôù ờ:ôø ở:ôû ỡ:ôõ ợ:ôï ú:uù ù:uø ủ:uû ũ:uõ ụ:uï ư:ö ứ:öù ừ:öø ử:öû ữ:öõ ự:öï ' \
                  'ý:yù ỳ:yø ỷ:yû ỹ:yõ ỵ:î đ:ñ').freeze
      TCVN = pairs('à:b5 ả:b6 ã:b7 á:b8 ạ:b9 ă:a8 ằ:bb ẳ:bc ẵ:bd ắ:be ặ:c6 â:a9 ầ:c7 ẩ:c8 ẫ:c9 ấ:ca ậ:cb đ:ae è:cc ẻ:ce ẽ:cf é:d0 ẹ:d1 ê:aa ề:d2 ể:d3 ễ:d4 ế:d5 ệ:d6 ' \
                   'ì:d7 ỉ:d8 ĩ:dc í:dd ị:de ò:df ỏ:e1 õ:e2 ó:e3 ọ:e4 ô:ab ồ:e5 ổ:e6 ỗ:e7 ố:e8 ộ:e9 ơ:ac ờ:ea ở:eb ỡ:ec ớ:ed ợ:ee ù:ef ủ:f1 ũ:f2 ú:f3 ụ:f4 ư:ad ừ:f5 ử:f6 ữ:f7 ứ:f8 ự:f9 ' \
                   'ỳ:fa ỷ:fb ỹ:fc ý:fd ỵ:fe Ă:a1 Â:a2 Ê:a3 Ô:a4 Ơ:a5 Ư:a6 Đ:a7').map { |char, code| [char, [code.hex].pack('U')] }.to_h.freeze
      VNI_BOTH = VNI.merge(VNI.map { |char, code| [char.upcase, code.upcase] }.to_h).freeze
      LETTERS = /[àáảãạăằắẳẵặâầấẩẫậđèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵ]/i.freeze

      class << self
        def kind(font)
          return :vni if font.to_s =~ /\A@?VNI[- ]/i

          :tcvn if font.to_s =~ /\A@?\.Vn/i
        end

        # Chữ Unicode thành chữ để gõ với font này
        def to(text, font)
          text = text.to_s.unicode_normalize(:nfc)
          case kind(font)
          when :vni then text.gsub(LETTERS) { |char| VNI_BOTH.fetch(char, char) }
          when :tcvn
            # Font .Vn...H vẽ chữ hoa từ mã chữ thường; font thường thì không có chữ hoa mang dấu
            text = text.downcase if font =~ /H\z/
            lost = text.scan(LETTERS).uniq.reject { |char| TCVN.key?(char) }
            raise Missing, "Font #{font} không có chữ #{lost.join(', ')}. Dùng font .Vn có đuôi H để viết chữ hoa." if lost.any?

            text.gsub(LETTERS) { |char| TCVN[char] }
          else text
          end
        end

        # Ngược lại, để bot đọc được chữ đang có trong file
        def from(text, font)
          case kind(font)
          when :vni
            @vni ||= VNI_BOTH.invert
            @vni_seen ||= Regexp.union(@vni.keys.sort_by { |code| -code.size })
            text.to_s.gsub(@vni_seen) { |code| @vni[code] }
          when :tcvn
            @tcvn ||= TCVN.invert
            found = text.to_s.gsub(Regexp.union(@tcvn.keys)) { |code| @tcvn[code] }
            font =~ /H\z/ ? found.upcase : found
          else text.to_s
          end
        end
      end
    end
  end
end
