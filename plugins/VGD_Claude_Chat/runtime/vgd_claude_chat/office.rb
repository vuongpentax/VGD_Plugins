# encoding: UTF-8
require 'zlib'
require 'date'

module VGD
  module ClaudeChat
    # Đọc chữ trong tệp Word, Excel, PowerPoint (.docx, .xlsx, .pptx) bằng thư viện có sẵn của Ruby, không cần máy cài Office.
    # Mỗi hàm đọc trả về các phần [{ 'ten', 'chu' }] và danh sách hình nằm trong tệp.
    module Office
      class BadFile < StandardError; end

      IMAGES = /\.(?:png|jpe?g|gif|webp)\z/i.freeze
      # Chặn tệp nén quá to và bảng quá dài, để SketchUp không đứng lâu
      ENTRY_LIMIT = 60_000_000
      CELL_LIMIT = 150_000

      # Gói zip, đọc theo mục lục ở cuối tệp
      class Zip
        def initialize(file)
          @data = File.binread(file)
          raise BadFile, 'Tệp có mật khẩu, hoặc là bản Office cũ. Mở ra rồi lưu lại thành .docx, .xlsx, .pptx không mật khẩu.' if @data.start_with?("\xD0\xCF\x11\xE0".b)

          tail = @data.rindex("PK\x05\x06".b)
          raise BadFile, 'Tệp bị hỏng hoặc không đúng định dạng như đuôi tệp.' unless tail

          count, _, at = @data[tail + 10, 10].unpack('vVV')
          @entries = {}
          count.times do
            head = @data[at, 46]
            raise BadFile, 'Tệp bị hỏng.' unless head && head.bytesize == 46 && head.start_with?("PK\x01\x02".b)

            method, packed, _, name, extra, comment, start = head.unpack('x10vx8VVvvvx8V')
            @entries[@data[at + 46, name].force_encoding('UTF-8')] = [method, packed, start]
            at += 46 + name + extra + comment
          end
        end

        def names
          @entries.keys
        end

        def bytes(name)
          method, packed, start = @entries[name]
          return unless method

          name_size, extra = @data[start + 26, 4].to_s.unpack('vv')
          raise BadFile, 'Tệp bị hỏng.' unless extra

          body = @data[start + 30 + name_size + extra, packed].to_s
          method.zero? ? body : inflate(body)
        rescue Zlib::Error
          raise BadFile, 'Tệp bị hỏng.'
        end

        def xml(name)
          bytes(name)&.force_encoding('UTF-8')&.scrub
        end

        private

        def inflate(body)
          out = ''.b
          stream = Zlib::Inflate.new(-Zlib::MAX_WBITS)
          stream.inflate(body) do |part|
            out << part
            raise BadFile, 'Tệp giải nén ra quá lớn.' if out.bytesize > ENTRY_LIMIT
          end
          out
        ensure
          stream&.close
        end
      end

      TOKEN = %r{<(/?)(?:\w+:)?(\w+)((?:\s+[^\s=>]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(/?)>|([^<]+)}.freeze
      ENTITIES = { 'amp' => '&', 'lt' => '<', 'gt' => '>', 'quot' => '"', 'apos' => "'" }.freeze

      class << self
        def read(file, kind)
          zip = Zip.new(file)
          parts = send(kind, zip)
          raise BadFile, 'Tệp không đúng định dạng như đuôi tệp.' unless parts

          { 'phan' => parts, 'hinh' => zip.names.select { |n| n =~ %r{\A(?:word|xl|ppt)/media/} && n =~ IMAGES } }
        end

        # Hình nằm trong tệp, theo tên trong danh sách hinh
        def picture(file, name)
          Zip.new(file).bytes(name)
        end

        private

        # ---- Word

        def docx(zip)
          return unless (body = zip.xml('word/document.xml'))

          media = zip.names.select { |n| n =~ %r{\Aword/media/} && n =~ IMAGES }
          parts = [{ 'ten' => 'Nội dung', 'chu' => flow(body, pictures(zip, 'word/_rels/document.xml.rels', 'word', media)) }]
          { 'header' => 'Đầu trang', 'footer' => 'Chân trang', 'footnotes' => 'Chú thích', 'endnotes' => 'Chú thích cuối', 'comments' => 'Nhận xét' }.each do |name, title|
            said = zip.names.grep(%r{\Aword/#{name}\d*\.xml\z}).sort.map { |n| flow(zip.xml(n)) }.reject(&:empty?).uniq
            parts << { 'ten' => title, 'chu' => said.join("\n") } if said.any?
          end
          parts
        end

        # ---- PowerPoint

        def pptx(zip)
          return unless (deck = zip.xml('ppt/presentation.xml'))

          media = zip.names.select { |n| n =~ %r{\Appt/media/} && n =~ IMAGES }
          links = links(zip, 'ppt/_rels/presentation.xml.rels', 'ppt')
          deck.scan(/<p:sldId\b[^>]*r:id="([^"]+)"/).flatten.map { |id| links[id] }.compact.each_with_index.map do |name, i|
            rels = name.sub('slides/', 'slides/_rels/') + '.rels'
            words = flow(zip.xml(name).to_s, pictures(zip, rels, 'ppt/slides', media))
            notes = links(zip, rels, 'ppt/slides').values.grep(/notesSlide/).map { |n| flow(zip.xml(n).to_s) }.reject(&:empty?)
            { 'ten' => "Trang #{i + 1}", 'chu' => [words, *notes.map { |n| "Ghi chú: #{n}" }].join("\n") }
          end
        end

        # Tên file đích của từng mã liên kết
        def links(zip, rels, base)
          tags(zip.xml(rels).to_s, 'Relationship').map do |a|
            target = a['Target'].to_s
            steps = (target.start_with?('/') ? target : "#{base}/#{target}").split('/').reject(&:empty?)
            [a['Id'], steps.each_with_object([]) { |step, way| step == '..' ? way.pop : way << step }.join('/')]
          end.to_h
        end

        def pictures(zip, rels, base, media)
          links(zip, rels, base).map { |id, name| [id, media.index(name)] }.to_h
        end

        # Chữ của Word và PowerPoint: mỗi đoạn một dòng, mỗi hàng của bảng một dòng, ô cách nhau bằng |
        def flow(xml, pictures = {})
          out = ''.dup
          depth = 0
          take = field = false
          walk(xml) do |kind, name, value|
            if kind == :text
              out << value if take
            elsif kind == :open
              case name
              when 't' then take = !field
              # Số trang tự điền của PowerPoint
              when 'fld' then field = true
              when 'tab' then out << ' ' unless out.empty?
              when 'br', 'cr' then out << (depth.zero? ? "\n" : ' ')
              when 'tc' then depth += 1
              when 'blip' then out << "[hình #{pictures[value['embed']] + 1}]" if pictures[value['embed']]
              end
            else
              case name
              when 't' then take = false
              when 'fld' then field = false
              when 'p' then out << (depth.zero? ? "\n" : ' ')
              when 'tc'
                depth -= 1
                out.chop! while out.end_with?(' ')
                out << ' | '
              when 'tr' then out << (depth.zero? ? "\n" : ' ')
              end
            end
          end
          out.gsub(/ \| *\n/, "\n").gsub(/\n{3,}/, "\n\n").strip
        end

        # ---- Excel

        def xlsx(zip)
          return unless (book = zip.xml('xl/workbook.xml'))

          links = links(zip, 'xl/_rels/workbook.xml.rels', 'xl')
          strings = zip.xml('xl/sharedStrings.xml').to_s.scan(%r{<(?:\w+:)?si\b[^>]*?(?:/>|>(.*?)</(?:\w+:)?si>)}m).map { |(body)| words(body.to_s) }
          formats = formats(zip.xml('xl/styles.xml').to_s)
          from = book =~ /date1904="(?:1|true)"/ ? Date.new(1904, 1, 1) : Date.new(1899, 12, 30)
          left = CELL_LIMIT
          tags(book, 'sheet').map do |sheet|
            chu, used = rows(zip.xml(links[sheet['id']].to_s).to_s, strings, formats, from, left)
            left -= used
            { 'ten' => "Sheet #{sheet['name']}#{' (đang ẩn)' if sheet['state'].to_s =~ /hidden/i}", 'chu' => chu }
          end
        end

        # Chữ của một ô, bỏ phần phiên âm
        def words(xml)
          xml.gsub(%r{<(?:\w+:)?rPh\b.*?</(?:\w+:)?rPh>}m, '').scan(%r{<(?:\w+:)?t\b[^>]*>([^<]*)</}).map { |(t)| plain(t) }.join
        end

        # Cách hiện số của từng kiểu ô: ngày, phần trăm, hay số thường
        def formats(xml)
          custom = tags(xml, 'numFmt').map { |a| [a['numFmtId'].to_i, a['formatCode'].to_s.gsub(/"[^"]*"|\[[^\]]*\]|\\./, '')] }.to_h
          tags(xml[%r{<(?:\w+:)?cellXfs\b.*?</(?:\w+:)?cellXfs>}m].to_s, 'xf').map do |a|
            id = a['numFmtId'].to_i
            code = custom[id].to_s
            if (14..22).cover?(id) || (45..47).cover?(id) || code =~ /[ymdhs]/i && code !~ /general|[#0]/i then :date
            elsif [9, 10].include?(id) || code.include?('%') then :percent
            end
          end
        end

        CELL = %r{<(?:\w+:)?c\b([^>]*?)(?:/>|>(.*?)</(?:\w+:)?c>)}m.freeze

        def rows(xml, strings, formats, from, limit)
          used = 0
          lines = []
          last = 0
          xml.scan(%r{<(?:\w+:)?row\b([^>]*?)(?:/>|>(.*?)</(?:\w+:)?row>)}m) do |head, body|
            if used >= limit
              lines << "[Bảng quá dài, chỉ đọc được tới hàng #{last}. Phần sau chưa có ở đây.]"
              break
            end
            last = (head[/\br="(\d+)"/, 1] || last + 1).to_i
            cells = []
            body.to_s.scan(CELL) do |attributes, inner|
              used += 1
              value = cell(attributes, inner.to_s, strings, formats, from)
              cells << [column(attributes[/\br="([A-Z]+)/, 1]) || cells.size, value] unless value.empty?
            end
            lines << "#{last}: #{line(cells)}" if cells.any?
          end
          lines.unshift('Số hàng: cột A | B | C...') if lines.any?
          [lines.join("\n"), used]
        end

        # Ô trống giữ chỗ bằng dấu gạch; trống nhiều thì ghi tên cột cho gọn
        def line(cells)
          at = 0
          cells.map do |index, value|
            gap = index - at
            at = index + 1
            (gap > 4 ? "[cột #{letters(index)}] " : '- | ' * [gap, 0].max) + value
          end.join(' | ')
        end

        def cell(attributes, inner, strings, formats, from)
          type = attributes[/\bt="(\w+)"/, 1]
          return words(inner).gsub(/\s*\n\s*/, ' ') if type == 'inlineStr'

          value = plain(inner[%r{<(?:\w+:)?v\b[^>]*>([^<]*)</}, 1].to_s)
          return (f = inner[%r{<(?:\w+:)?f\b[^>]*>([^<]*)</}, 1]) ? "=#{plain(f)}" : '' if value.empty?
          return strings[value.to_i].to_s.gsub(/\s*\n\s*/, ' ') if type == 's'
          return value == '1' ? 'đúng' : 'sai' if type == 'b'
          return value.gsub(/\s*\n\s*/, ' ') if type && type != 'n'

          number(value, formats[attributes[/\bs="(\d+)"/, 1].to_i], from)
        end

        def number(value, format, from)
          number = Float(value)
          case format
          when :date
            day = from + number.floor
            minutes = ((number % 1) * 1440).round
            time = format('%02d:%02d', minutes / 60, minutes % 60)
            return time if number < 1

            minutes.zero? ? day.strftime('%d/%m/%Y') : "#{day.strftime('%d/%m/%Y')} #{time}"
          when :percent then "#{tidy(number * 100)}%"
          else tidy(number)
          end
        rescue ArgumentError, RangeError
          value
        end

        # 1234.5600000000001 thành 1234.56
        def tidy(number)
          number == number.round && number.abs < 1e15 ? number.round.to_s : format('%.12g', number)
        end

        def column(name)
          name && name.each_char.inject(0) { |n, c| n * 26 + c.ord - 64 } - 1
        end

        def letters(index)
          index < 26 ? (65 + index).chr : letters(index / 26 - 1) + (65 + index % 26).chr
        end

        # ---- XML

        def walk(xml)
          xml.scan(TOKEN) do |close, name, attributes, single, text|
            if text then yield :text, nil, plain(text)
            elsif close == '/' then yield :close, name, nil
            else
              yield :open, name, attributes(attributes)
              yield :close, name, nil if single == '/'
            end
          end
        end

        def tags(xml, name)
          xml.scan(/<(?:\w+:)?#{name}\b((?:[^>"']|"[^"]*"|'[^']*')*)>/).map { |(a)| attributes(a) }
        end

        def attributes(text)
          text.scan(/([\w:]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/).map { |k, a, b| [k.sub(/\A\w+:/, ''), plain(a || b)] }.to_h
        end

        def plain(text)
          text.gsub(/&(?:#(\d+)|#x(\h+)|(\w+));/) do |same|
            code = $1 ? $1.to_i : $2&.hex
            code ? [code].pack('U') : ENTITIES.fetch($3, same)
          rescue RangeError
            ''
          end
        end
      end
    end
  end
end
