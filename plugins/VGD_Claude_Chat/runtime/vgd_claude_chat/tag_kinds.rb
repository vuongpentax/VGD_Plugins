# encoding: UTF-8

module VGD
  module ClaudeChat
    # Đoán một tag (hoặc tên món) là sàn, tường, trần... để bóc khối lượng, soát model, đặt scene mà không bắt người dùng đổi tag.
    # Hiểu tên tiếng Việt, tiếng Anh (bộ tag của VGD BIM: A. WALL, A. DOOR; của VGD Structure: Cột, Dầm, Tường, Sàn, Trần) và mã hai chữ hay dùng (FL, WL).
    # Không đoán được thì trả nil để hỏi người dùng, không gán bừa.
    module TagKinds
      # Mã: tên hiện ra
      LABELS = { 'san' => 'Sàn', 'tran' => 'Trần', 'tuong' => 'Tường', 'len' => 'Len chân tường, phào', 'cua' => 'Cửa đi', 'cua_so' => 'Cửa sổ', 'den' => 'Đèn', 'do' => 'Nội thất, thiết bị',
                 'lan_can' => 'Lan can', 'cau_thang' => 'Cầu thang', 'cot' => 'Cột', 'dam' => 'Dầm', 'khac' => 'Chưa rõ loại', 'bo_qua' => 'Không tính' }.freeze

      # Có dấu: so nguyên từ. Từ dài đứng trước để "cửa sổ" không thành "cửa"
      MARKED = { 'cửa sổ' => 'cua_so', 'cửa' => 'cua', 'cầu thang' => 'cau_thang', 'lan can' => 'lan_can', 'tay vịn' => 'lan_can', 'len' => 'len', 'phào' => 'len', 'nẹp chân' => 'len', 'chân tường' => 'len',
                 'đèn' => 'den', 'trần' => 'tran', 'sàn' => 'san', 'gạch lát' => 'san', 'tường' => 'tuong', 'vách' => 'tuong', 'cột' => 'cot', 'dầm' => 'dam',
                 'tủ' => 'do', 'kệ' => 'do', 'bàn' => 'do', 'ghế' => 'do', 'giường' => 'do', 'nội thất' => 'do', 'đồ rời' => 'do', 'đồ gỗ' => 'do', 'thiết bị' => 'do', 'tivi' => 'do', 'bếp' => 'do', 'quạt' => 'do', 'rèm' => 'do', 'thảm' => 'do', 'gương' => 'do', 'chậu' => 'do',
                 'tay nắm' => 'khac', 'bản lề' => 'khac', 'phụ kiện' => 'khac', 'trục' => 'bo_qua', 'ghi chú' => 'bo_qua', 'kích thước' => 'bo_qua', 'mặt cắt' => 'bo_qua', 'tham khảo' => 'bo_qua', 'người' => 'bo_qua' }.freeze
      # Không dấu. Bỏ những từ không dấu thành ra nhiều nghĩa (den, ban, cua so vẫn rõ)
      PLAIN = { 'cua so' => 'cua_so', 'cua' => 'cua', 'cau thang' => 'cau_thang', 'lan can' => 'lan_can', 'len' => 'len', 'phao' => 'len', 'tran' => 'tran', 'san' => 'san', 'tuong' => 'tuong', 'vach' => 'tuong', 'cot' => 'cot', 'dam' => 'dam',
                'den' => 'den', 'tay nam' => 'khac', 'phu kien' => 'khac', 'tu ao' => 'do', 'tu bep' => 'do', 'tu' => 'do', 'ke' => 'do', 'giuong' => 'do', 'ghe' => 'do', 'ban' => 'do', 'noi that' => 'do', 'do roi' => 'do', 'thiet bi' => 'do', 'truc' => 'bo_qua', 'ghi chu' => 'bo_qua', 'mat cat' => 'bo_qua' }.freeze
      # Tiếng Anh: từ chính đứng cuối (wall light là đèn), nên lấy từ khớp cuối cùng
      ENGLISH = { 'window' => 'cua_so', 'windows' => 'cua_so', 'door' => 'cua', 'doors' => 'cua', 'stair' => 'cau_thang', 'stairs' => 'cau_thang', 'railing' => 'lan_can', 'handrail' => 'lan_can',
                  'skirting' => 'len', 'baseboard' => 'len', 'cornice' => 'len', 'light' => 'den', 'lights' => 'den', 'lighting' => 'den', 'lamp' => 'den', 'ceiling' => 'tran', 'ceilings' => 'tran', 'floor' => 'san', 'floors' => 'san', 'flooring' => 'san', 'slab' => 'san',
                  'wall' => 'tuong', 'walls' => 'tuong', 'partition' => 'tuong', 'column' => 'cot', 'columns' => 'cot', 'beam' => 'dam', 'beams' => 'dam',
                  'furniture' => 'do', 'cabinet' => 'do', 'wardrobe' => 'do', 'table' => 'do', 'chair' => 'do', 'sofa' => 'do', 'bed' => 'do', 'equipment' => 'do', 'joinery' => 'do', 'fan' => 'do', 'rug' => 'do', 'curtain' => 'do', 'decor' => 'do', 'handle' => 'khac', 'hardware' => 'khac',
                  'grid' => 'bo_qua', 'dimension' => 'bo_qua', 'dimensions' => 'bo_qua', 'dims' => 'bo_qua', 'annotation' => 'bo_qua', 'context' => 'bo_qua', 'section' => 'bo_qua', 'people' => 'bo_qua' }.freeze
      # Mã đứng đầu tên tag, viết hoa: "FL-01 Gỗ sồi"
      CODES = { 'FL' => 'san', 'WL' => 'tuong', 'CL' => 'tran', 'SK' => 'len', 'LT' => 'den', 'DR' => 'cua', 'WN' => 'cua_so', 'FN' => 'do', 'JN' => 'do' }.freeze

      class << self
        def of(name)
          name = name.to_s.unicode_normalize(:nfc)
          code = name[/\A\s*([A-Z]{2})(?:[\s\-_.\d]|\z)/, 1]
          return CODES[code] if CODES.key?(code)

          words = name.downcase.gsub(/[^[:alnum:]]+/, ' ').strip
          return if words.empty?

          first(words, MARKED) || last(words) || (first(words, PLAIN) if words.ascii_only?)
        end

        # Tag nào cũng so như nhau dù viết hoa, thường hay thừa khoảng trắng
        def key(name)
          name.to_s.unicode_normalize(:nfc).downcase.gsub(/\s+/, ' ').strip
        end

        private

        # Tiếng Việt: từ chính đứng đầu (đèn trần là đèn, tủ tường là tủ)
        def first(words, table)
          text = " #{words} "
          found = table.map { |word, kind| [text.index(" #{word} "), -word.size, kind] }.select(&:first)
          found.min&.last
        end

        def last(words)
          ENGLISH[words.split.reverse.find { |w| ENGLISH.key?(w) }]
        end
      end
    end
  end
end
