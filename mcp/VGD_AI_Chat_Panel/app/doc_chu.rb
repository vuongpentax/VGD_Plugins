# encoding: UTF-8

module VGD
  module AiChat
    # Câu trả lời của bot viết để đọc bằng mắt (Markdown, đường dẫn, bảng). Ở đây rút thành lời để đọc thành tiếng: bỏ phần nghe không ra gì, đơn vị viết tắt đổi thành chữ, dài thì đọc phần đầu.
    module Spoken
      # Đọc tối đa chừng này ký tự (chừng một phút), phần còn lại thì xem trong khung
      MOST = 700
      # Một lần đọc chừng này ký tự, để tiếng đầu ra sớm và dừng được ngay
      PART = 220
      REST = 'Phần còn lại xem trong khung chat.'.freeze
      UNITS = { 'mm' => 'mi li mét', 'cm' => 'xăng ti mét', 'km' => 'ki lô mét', 'm2' => 'mét vuông', 'm²' => 'mét vuông', 'm3' => 'mét khối', 'm³' => 'mét khối', 'm' => 'mét', 'kg' => 'ki lô gam', '°' => 'độ', '%' => 'phần trăm', 'đ' => 'đồng' }.freeze

      class << self
        # Các đoạn sẽ đọc lần lượt, trống là không có gì để đọc
        def parts(text)
          cut(shorten(sentences(plain(text))))
        end

        private

        def plain(text)
          text = text.to_s.unicode_normalize(:nfc).gsub(/^\s*```.*?(?:^\s*```|\z)/m, "\n").gsub(/^\s*\|.*$/, '')
          text = text.gsub(/!?\[([^\]]*)\]\([^)]*\)/, '\1').gsub(%r{https?://\S+}, 'đường link')
          # Đường dẫn dài thì chỉ đọc tên cuối
          text = text.gsub(%r{(?<![\p{L}\p{N}])[A-Za-z]:[\\/](?:(?:(?!\.\w{2,5}\s)[^\\/\n"*<>|:,;])+[\\/])*|(?<![\p{L}\p{N}/])/(?:[\w.\-]+/)+}, '')
          text = text.gsub(/[`*_#>]+/, '').gsub(/^\s*(?:[-•+]|\d+[.)])\s+/, '')
          text = text.gsub(/(\d)\s*[x×]\s*(?=\d)/, '\1 nhân ').gsub(/(\d)\s*(#{UNITS.keys.sort_by { |key| -key.size }.map { |key| Regexp.escape(key) }.join('|')})(?![\p{L}\p{N}])/) { "#{$1} #{UNITS[$2]}" }
          text.gsub(/(?:→|->|=>)/, ', ').gsub(/[^\p{L}\p{M}\p{N}\s.,;:!?()%\/+\-'"–]/, ' ')
        end

        def sentences(text)
          text.split("\n").map { |line| line.gsub(/\s+/, ' ').strip }.grep(/[\p{L}\p{N}]/)
              .map { |line| line.match?(/[.!?:;,]\z/) ? line : "#{line}." }.flat_map { |line| line.scan(/.+?(?:[.!?;:]+(?=\s|\z)|\z)/).map(&:strip) }.reject(&:empty?)
        end

        def shorten(list)
          size = 0
          kept = list.take_while { |one| (size += one.size) <= MOST }
          kept = [list[0][0, MOST][/\A.*(?=\s)/m] || list[0][0, MOST]] if kept.empty? && list.any?
          kept.size < list.size || (list.any? && kept[0].size < list[0].size) ? kept + [REST] : kept
        end

        def cut(list)
          list.each_with_object([]) { |one, parts| parts.last && parts.last.size + one.size < PART ? parts.last << " #{one}" : parts << one.dup }
        end
      end
    end
  end
end
