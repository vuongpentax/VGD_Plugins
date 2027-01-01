# encoding: UTF-8

module VGD
  module OfficeLink
    class Word < Program
      ID = 'Word.Application'.freeze
      KIND = '.docx'.freeze
      # Mỗi lần đọc tối đa chừng này đoạn
      MOST = 150
      ALIGN = { 'left' => 0, 'center' => 1, 'right' => 2, 'justify' => 3 }.freeze
      # Kiểu có sẵn của Word gọi bằng mã, vì tên đổi theo ngôn ngữ
      STYLES = { 'thuong' => -1, 'tieu_de' => -63, 'muc_1' => -2, 'muc_2' => -3, 'muc_3' => -4, 'muc_4' => -5, 'dau_dong' => -49, 'danh_so' => -50 }.freeze
      IN_TABLE = 12
      PAGE = 3

      def label
        'Word'
      end

      private

      def run(name, args)
        case name
        when 'office_open' then opened(args['duong_dan'])
        when 'office_path' then { 'tep' => saved?(doc = file(args, true)) ? doc.FullName.to_s.tr('\\', '/') : '', 'chua_luu' => doc.Saved != true }
        when 'office_save' then saved(file(args, true), args['duong_dan'])
        when 'word_info' then info(file(args, false))
        when 'word_read' then read(file(args, false), args)
        when 'word_edit' then change(args)
        end
      end

      def files
        @app.Documents.items
      end

      def active
        @app.ActiveDocument
      end

      # Word không chép được bản đang mở, nên cất bản trên đĩa. Phần vừa sửa thì lùi bằng Ctrl+Z
      def copy(doc, target)
        path = doc.FullName.to_s.tr('\\', '/')
        return false unless saved?(doc) && File.file?(path)

        FileUtils.cp(path, target)
        true
      end

      def opened(path)
        if path.to_s.empty?
          doc = @app.Documents.Add
        else
          doc = files.find { |one| plain(one.FullName) == plain(path) }
          doc ||= quiet('AutomationSecurity', NO_MACRO) { @app.Documents.Open(windows_path(path), false, false, false) }
        end
        doc.Activate
        info(doc)
      end

      def saved(doc, path)
        own = path.to_s.empty? || plain(path) == plain(doc.FullName)
        quiet('DisplayAlerts', 0) do
          if own then doc.Save
          elsif File.extname(path).casecmp?('.pdf') then doc.ExportAsFixedFormat(windows_path(path), 17)
          else
            raise No, 'File này có macro, lưu .docx là mất macro. Nhờ người dùng tự lưu.' if doc.HasVBProject

            doc.SaveAs2(windows_path(path), 16)
          end
        end
        { 'da_luu' => own ? doc.FullName.to_s.tr('\\', '/') : path, 'cua_so' => "đang mở #{doc.Name}" }
      end

      # ---- xem

      def info(doc)
        chosen = @app.Selection.Range if @app.Documents.Count.positive? && active.FullName == doc.FullName
        # Danh sách đề mục mà Word tự dựng cho phần tham chiếu chéo: lấy một lần là đủ, khỏi đi từng đoạn
        heads = doc.GetCrossReferenceItems(1).to_a.map { |text| text.to_s.rstrip }
        state(doc).merge('so_doan' => doc.Paragraphs.Count, 'so_trang' => doc.ComputeStatistics(2), 'so_bang' => doc.Tables.Count, 'so_hinh' => doc.InlineShapes.Count, 'de_muc' => (heads.first(80) unless heads.empty?),
                         'comment' => (doc.Comments.Count if doc.Comments.Count.positive?), 'theo_doi_sua' => ('đang bật Track Changes, mọi chỗ sửa đều hiện dấu' if doc.TrackRevisions),
                         'dang_chon' => (selection(doc, chosen) if chosen)).compact
      end

      def selection(doc, range)
        { 'doan' => number_at(doc, range.Start), 'chu' => tidy_text(range.Text)[0, 500] }
      end

      # Vị trí này nằm ở đoạn thứ mấy
      def number_at(doc, place)
        doc.Range(0, place + 1).Paragraphs.Count
      end

      def tidy_text(text)
        text.to_s.delete("\a").chomp("\r").tr("\r\v", "\n\n").gsub(/[\x00-\x08\x0c\x0e-\x1f]/, '')
      end

      def read(doc, args)
        return look_for(doc, args['tim']) unless args['tim'].to_s.empty?

        total = doc.Paragraphs.Count
        from = [args['tu'].to_i, 1].max
        raise No, "File chỉ có #{total} đoạn." if from > total

        to = [args['den'].to_i.positive? ? args['den'].to_i : total, total, from + MOST - 1].min
        one = doc.Paragraphs.Item(from)
        lines = []
        (from..to).each do |number|
          break unless one

          lines << line(number, one)
          one = one.Next(1) if number < to
        end
        { 'doan' => lines, 'con_lai' => ("còn từ đoạn #{to + 1} tới #{total}" if to < total && args['den'].to_i != to), 'bang' => (tables(doc, from, to) if doc.Tables.Count.positive?) }.compact
      end

      # Mỗi đoạn: số, kiểu, chữ
      def line(number, paragraph)
        range = paragraph.Range
        inside = range.Information(IN_TABLE)
        "#{number} [#{inside ? 'trong bảng' : paragraph.Style.NameLocal}] #{tidy_text(range.Text)}"
      end

      # Bảng nào nằm trong khoảng vừa đọc, để sửa ô bằng sua_o
      def tables(doc, from, to)
        first, last = doc.Paragraphs.Item(from).Range.Start, doc.Paragraphs.Item(to).Range.End
        found = doc.Tables.items.each_with_index.map do |table, i|
          range = table.Range
          "bảng #{i + 1}: #{table.Rows.Count} hàng, #{table.Columns.Count} cột" if range.Start < last && range.End > first
        end.compact
        found unless found.empty?
      end

      def look_for(doc, text)
        found = []
        each_match(doc, text) do |range|
          found << "#{number_at(doc, range.Start)} #{tidy_text(range.Paragraphs.Item(1).Range.Text)[0, 300]}"
          found.size < 40
        end
        { 'thay' => found.uniq, 'ghi_chu' => ('Mới kể 40 chỗ đầu.' if found.size >= 40) }.compact
      end

      # Khối trả về false thì thôi tìm
      def each_match(doc, text)
        raise No, 'chữ cần tìm dài quá 250 ký tự.' if text.size > 250

        range = doc.Content
        while range.Find.Execute('FindText' => text.gsub('^', '^^'), 'MatchCase' => true, 'MatchWildcards' => false, 'Forward' => true, 'Wrap' => 0, 'Format' => false)
          break unless yield(range)

          range.Collapse(0)
        end
      end

      # ---- sửa: cả lần gọi là một bước Ctrl+Z

      def change(args)
        doc = editable(file(args, true))
        raise No, "#{doc.Name} đang khoá không cho sửa. Nhờ người dùng mở khoá." unless doc.ProtectionType == -1

        doc.Activate
        list = args['cac_viec']
        # Số đoạn tính theo lần đọc trước: giữ sẵn chỗ của từng việc, để việc trước chèn thêm đoạn thì việc sau không lệch
        held = list.is_a?(Array) ? list.map { |one| spots(doc, one) } : []
        record = @app.UndoRecord
        record.StartCustomRecord('VGD AI Chat')
        begin
          { 'tep' => doc.Name, 'ket_qua' => steps(list) { |one, i| work(doc, one, held[i]) } }
        ensure
          record.EndCustomRecord
        end
      end

      def spots(doc, one)
        return unless one.is_a?(Hash) && one['so']

        total = doc.Paragraphs.Count
        from = one['so'].to_i
        to = one['den'] ? one['den'].to_i : from
        raise No, "Chưa sửa gì. Đoạn #{from}#{" tới #{to}" if to != from} không có, file có #{total} đoạn." unless from.between?(1, total) && to.between?(from, total)

        doc.Range(doc.Paragraphs.Item(from).Range.Start, doc.Paragraphs.Item(to).Range.End)
      end

      def work(doc, one, spot)
        case one['viec']
        when 'chen' then insert(doc, one, spot)
        when 'thay_doan'
          need(one, 'so', 'chu')
          raise No, 'thay_doan chỉ thay từng đoạn một.' if spot.Paragraphs.Count > 1

          inner(spot).Text = lines_of(one['chu']).join("\v")
        when 'xoa_doan'
          need(one, 'so')
          raise No, 'đoạn này nằm trong bảng, dùng sua_o.' if spot.Information(IN_TABLE)

          spot.Delete
        when 'thay_chu' then replace(doc, one)
        when 'dinh_dang' then format(doc, one, spot)
        when 'bang' then table(doc, one, spot)
        when 'sua_o'
          need(one, 'bang', 'hang_so', 'cot')
          raise No, "không có bảng #{one['bang']}." unless one['bang'].to_i.between?(1, doc.Tables.Count)

          doc.Tables.Item(one['bang'].to_i).Cell(one['hang_so'].to_i, one['cot'].to_i).Range.Text = lines_of(one['chu'].to_s).join("\r")
          nil
        when 'anh' then picture(doc, one, spot)
        when 'ngat_trang' then new_paragraph(doc, spot, one['truoc'] == true).InsertBreak(7) && nil
        when 'comment'
          need(one, 'so', 'chu')
          doc.Comments.Add(spot, one['chu'])
          nil
        else raise No, "không có việc #{one['viec']}."
        end
      end

      def lines_of(text)
        text.to_s.gsub(/\r\n?/, "\n").split("\n", -1)
      end

      # Bỏ dấu xuống đoạn ở cuối, để giữ định dạng của đoạn
      def inner(range)
        range.MoveEnd(1, -1)
        range
      end

      # Một đoạn trống mới, sau (hoặc trước) chỗ này; không có chỗ thì ở cuối file
      def new_paragraph(doc, spot, before = false)
        if spot.nil?
          last = doc.Paragraphs.Last.Range
          # File mới tạo: dùng luôn đoạn trống sẵn có
          return inner(last) if tidy_text(last.Text).empty? && !last.Information(IN_TABLE)

          last.InsertParagraphAfter
          return inner(doc.Paragraphs.Last.Range)
        end
        raise No, 'chỗ này nằm trong bảng. Chèn sau bảng thì dùng đoạn kế tiếp sau bảng với truoc: true.' if spot.Information(IN_TABLE)

        if before
          start = spot.Start
          spot.InsertParagraphBefore
          made = doc.Range(start, start).Paragraphs.Item(1).Range
          # InsertParagraphBefore nới chỗ đang giữ ra cả đoạn mới
          spot.SetRange(made.End, spot.End)
        else
          stop = spot.End
          spot.InsertParagraphAfter
          made = doc.Range(stop, stop).Paragraphs.Item(1).Range
          spot.SetRange(spot.Start, stop)
        end
        inner(made)
      end

      # Mỗi dòng của chu là một đoạn
      def insert(doc, one, spot)
        need(one, 'chu')
        range = new_paragraph(doc, spot, one['truoc'] == true)
        range.Text = lines_of(one['chu']).join("\r")
        range.Expand(4)
        # Đoạn mới mang kiểu của đoạn bên cạnh; đứng cạnh đề mục mà không dặn kiểu thì về chữ thường
        style = one['kieu'] || ('thuong' if range.Paragraphs.Item(1).OutlineLevel != 10)
        range.Style = style_of(doc, style) if style
        look(range, one)
        "#{lines_of(one['chu']).size} đoạn"
      end

      def style_of(doc, name)
        doc.Styles.Item(STYLES.fetch(name, name))
      rescue WIN32OLERuntimeError
        raise No, "không có kiểu \"#{name}\". Dùng #{STYLES.keys.join(', ')} hoặc đúng tên kiểu trong file."
      end

      def look(range, one)
        font = range.Font
        font.Bold = one['dam'] ? 1 : 0 unless one['dam'].nil?
        font.Italic = one['nghieng'] ? 1 : 0 unless one['nghieng'].nil?
        font.Size = one['co_chu'].to_f if one['co_chu']
        font.Color = color(one['mau_chu']) if one['mau_chu']
        range.ParagraphFormat.Alignment = ALIGN.fetch(one['canh']) { raise No, "canh là #{ALIGN.keys.join(', ')}." } if one['canh']
      end

      def format(doc, one, spot)
        need(one, 'so')
        spot.Style = style_of(doc, one['kieu']) if one['kieu']
        look(spot, one)
        nil
      end

      def replace(doc, one)
        need(one, 'tim')
        count = 0
        each_match(doc, one['tim']) do |range|
          range.Text = one['chu'].to_s
          (count += 1) < 2000
        end
        raise No, "không thấy \"#{one['tim']}\" trong phần thân file. Đầu trang, cuối trang, khung chữ thì chưa tìm tới." if count.zero?

        "#{count} chỗ"
      end

      def table(doc, one, spot)
        rows = one['hang']
        raise No, 'hang phải là danh sách các hàng, mỗi hàng là danh sách ô.' unless rows.is_a?(Array) && rows.any? && rows.all? { |row| row.is_a?(Array) && row.any? }

        wide = rows.map(&:size).max
        raise No, 'bảng tối đa 600 ô mỗi lần.' if rows.size * wide > 600

        range = new_paragraph(doc, spot, one['truoc'] == true)
        # Đoạn mới cạnh đề mục thì mang kiểu đề mục, bảng sẽ vào mục lục
        range.Style = style_of(doc, 'thuong')
        made = doc.Tables.Add(range, rows.size, wide)
        made.Borders.Enable = 1
        rows.each_with_index { |row, r| row.each_with_index { |cell, c| made.Cell(r + 1, c + 1).Range.Text = cell.to_s unless cell.to_s.empty? } }
        made.Rows.Item(1).Range.Font.Bold = 1
        made.Rows.Item(1).HeadingFormat = TRUE
        "bảng #{doc.Range(0, made.Range.End).Tables.Count}"
      end

      def picture(doc, one, spot)
        need(one, 'duong_dan')
        range = new_paragraph(doc, spot, one['truoc'] == true)
        made = doc.InlineShapes.AddPicture(windows_path(one['duong_dan']), false, true, range)
        made.LockAspectRatio = TRUE
        made.Width = one['rong'].to_f * POINTS if one['rong']
        nil
      end
    end
  end
end
