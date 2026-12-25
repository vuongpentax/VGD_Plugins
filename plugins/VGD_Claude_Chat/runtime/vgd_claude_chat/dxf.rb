# encoding: UTF-8

module VGD
  module ClaudeChat
    # Tóm tắt bản vẽ DXF dạng chữ: lớp, chữ, kích thước, khối chèn. Không dựng lại hình; muốn thấy hình thì nhập vào SketchUp.
    module Dxf
      UNITS = { 1 => 'inch', 2 => 'foot', 4 => 'mm', 5 => 'cm', 6 => 'm' }.freeze
      TEXTS = %w[TEXT MTEXT ATTRIB ATTDEF].freeze
      LINES = 3_000

      class << self
        # text: cả tệp DXF. nil là không phải DXF dạng chữ
        def summary(text)
          pairs = text.split(/\r\n|\n|\r/).each_slice(2)
          return unless pairs.first(40).any? { |code, value| code.strip == '0' && value.to_s.strip == 'SECTION' }

          section = nil
          header = {}
          key = nil
          item = nil
          items = []
          pairs.each do |code, value|
            code = code.to_i
            value = value.to_s.strip
            if code.zero?
              items << item if item
              item = nil
              section = nil if value == 'ENDSEC'
              item = { type: value, at: section } if %w[ENTITIES BLOCKS].include?(section)
              section = :next if value == 'SECTION'
            elsif section == :next && code == 2 then section = value
            elsif section == 'HEADER' then code == 9 ? key = value : (header[key] ||= {})[code] = value
            elsif item then code == 3 ? (item[3] ||= []) << value : item[code] ||= value
            end
          end
          items << item if item
          report(header, without_drawn_sizes(items))
        end

        private

        # AutoCAD vẽ sẵn mỗi kích thước thành một khối tên *D, chữ trong đó đã có ở mục Kích thước
        def without_drawn_sizes(items)
          drawn = false
          items.reject do |i|
            drawn = i[2].to_s.start_with?('*D') if i[:type] == 'BLOCK'
            i[:at] == 'BLOCKS' && drawn
          end
        end

        def report(header, items)
          drawn = items.select { |i| i[:at] == 'ENTITIES' && !%w[SEQEND VERTEX ENDSEC].include?(i[:type]) }
          unit = UNITS[header.dig('$INSUNITS', 70).to_i]
          low = header['$EXTMIN']
          high = header['$EXTMAX']
          size = [10, 20].map { |c| high[c].to_f - low[c].to_f } if low && high
          lines = ["Đơn vị ghi trong tệp: #{unit || 'không ghi'}."]
          lines << "Khung bao bản vẽ: #{size.map { |v| short(v) }.join(' x ')}." if size && size.all? { |v| v.positive? && v < 1e15 }
          lines << "Đối tượng: #{count(drawn.map { |i| i[:type] })}." if drawn.any?
          lines << "Lớp (số đối tượng): #{count(drawn.map { |i| i[8].to_s })}." if drawn.any?
          inserts = drawn.select { |i| i[:type] == 'INSERT' }.map { |i| i[2].to_s }
          lines << "Khối chèn (số lần): #{count(inserts)}." if inserts.any?
          { 'Kích thước' => sizes(items), 'Chữ' => words(items) }.each do |title, found|
            next if found.empty?

            lines << "\n#{title} (#{found.size}):"
            lines.concat(found.first(LINES))
            lines << "[Còn #{found.size - LINES} dòng chưa hiện.]" if found.size > LINES
          end
          lines.join("\n")
        end

        def count(names)
          names.group_by { |n| n }.map { |n, all| [n, all.size] }.sort_by { |n, c| [-c, n] }.map { |n, c| "#{n} #{c}" }.join(', ')
        end

        def sizes(items)
          items.select { |i| i[:type] == 'DIMENSION' }.map do |i|
            real = measured(i)
            said = clean(i[1].to_s)
            next if said.empty? && real.nil?

            said = said.empty? || said == '<>' ? real : "#{said.sub('<>', real.to_s)}#{" (đo được #{real})" if real && !said.include?('<>')}"
            "- #{said}#{" (lớp #{i[8]})" if i[8]}#{place(i)}"
          end.compact
        end

        # Số đo AutoCAD ghi sẵn; phần mềm khác bỏ trống thì tính từ hai điểm của kích thước thẳng
        def measured(item)
          return short(item[42].to_f) if item[42].to_f.positive?
          return unless [0, 1].include?(item[70].to_i & 7) && item[13] && item[14]

          dx = item[14].to_f - item[13].to_f
          dy = item[24].to_f - item[23].to_f
          turn = item[50].to_f * Math::PI / 180
          short((item[70].to_i & 7).zero? ? (dx * Math.cos(turn) + dy * Math.sin(turn)).abs : Math.hypot(dx, dy))
        end

        def words(items)
          items.select { |i| TEXTS.include?(i[:type]) }.map { |i| [clean(i[3].to_a.join + i[1].to_s), i] }.reject { |said, _| said.empty? }
               .map { |said, i| "- #{said}#{" (lớp #{i[8]})" if i[8]}#{place(i)}" }
        end

        def place(item)
          item[:at] == 'BLOCKS' ? ' trong khối' : " tại #{short(item[10].to_f)}, #{short(item[20].to_f)}"
        end

        # Bỏ mã trình bày của AutoCAD
        def clean(text)
          text.gsub(/\\U\+(\h{4})/i) { [$1.hex].pack('U') }.gsub(/%%c/i, 'Ø').gsub(/%%d/i, '°').gsub(/%%p/i, '±').gsub(/%%[uo]/i, '')
              .gsub(/\\P/, ' ').gsub('\\~', ' ').gsub(/\\S([^;]*);/) { $1.tr('^#', '/') }.gsub(/\\[ACFHQTWfp][^;\\]*;/, '').gsub(/\\[LlOoKk]/, '').gsub(/(?<!\\)[{}]/, '')
              .gsub(/\s+/, ' ').strip
        end

        def short(value)
          (value.round(1) + 0.0).to_s.sub(/\.0\z/, '')
        end
      end
    end
  end
end
