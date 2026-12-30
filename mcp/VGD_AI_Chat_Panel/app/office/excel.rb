# encoding: UTF-8

module VGD
  module OfficeLink
    class Excel < Program
      ID = 'Excel.Application'.freeze
      KIND = '.xlsx'.freeze
      MOST = 4000
      EPOCH = Time.utc(1899, 12, 30)
      ERRORS = { 2000 => '#NULL!', 2007 => '#DIV/0!', 2015 => '#VALUE!', 2023 => '#REF!', 2029 => '#NAME?', 2036 => '#NUM!', 2042 => '#N/A', 2043 => '#GETTING_DATA', 2045 => '#SPILL!', 2050 => '#CALC!' }.freeze
      CHARTS = { 'cot' => 51, 'cot_chong' => 52, 'thanh' => 57, 'duong' => 65, 'tron' => 5, 'vanh' => -4120, 'vung' => 1, 'diem' => -4169 }.freeze
      EDGES = { 'top' => [8], 'bottom' => [9], 'left' => [7], 'right' => [10], 'outside' => [7, 8, 9, 10], 'all' => [7, 8, 9, 10, 11, 12] }.freeze
      ALIGN = { 'left' => -4131, 'center' => -4108, 'right' => -4152 }.freeze
      # Chữ mà Excel hay tự đổi thành ngày, số, công thức: 01.02, 1/2, 007, Mar 5, 10%, (5), -x
      GUESSED = /\A[\s\d+\-@.,=('$€£¥₫]|\A(?:true|false)\z|\A(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*[\s\-\/.,]*\d/i.freeze
      # Hàm trả về cả vùng, phải ghi bằng Formula2 thì Excel mới trải ra
      SPILLS = /\b(?:FILTER|SORT|SORTBY|UNIQUE|SEQUENCE|RANDARRAY|LET|LAMBDA|MAP|BYROW|BYCOL|XLOOKUP|VSTACK|HSTACK|TOCOL|TOROW|WRAPROWS|WRAPCOLS|TAKE|DROP|CHOOSEROWS|CHOOSECOLS|TEXTSPLIT|TRANSPOSE)\s*\(/i.freeze
      # Việc làm trên cả vùng, đang lọc thì Excel chỉ làm với hàng đang hiện
      FULL = %w[chen_hang xoa_hang xoa_noi_dung chep_vung sap_xep].freeze
      # Hàm gọi ra mạng, chương trình khác hoặc mở liên kết; công thức lấy số từ file khác
      BARRED = /\b(?:WEBSERVICE|IMAGE|RTD|CALL|REGISTER(?:\.ID)?|EXEC|EVALUATE|HYPERLINK|DDE\w*|SQL\.REQUEST|COPILOT|PY)\s*\(/i.freeze
      OTHER_FILE = /\[[^\]]*\][^!'"\[\]]*'?!|\A=\s*'?[\w. ]+'?\s*\|/.freeze

      def label
        'Excel'
      end

      private

      def run(name, args)
        case name
        when 'office_open' then opened(args['duong_dan'])
        when 'office_path' then { 'tep' => saved?(book = file(args, true)) ? book.FullName.to_s.tr('\\', '/') : '', 'chua_luu' => book.Saved != true }
        when 'office_save' then saved(file(args, true), args['duong_dan'])
        when 'excel_info' then info(file(args, false))
        when 'excel_read' then read(file(args, false), args)
        when 'excel_write' then changing(args) { |book| write(book, args) }
        when 'excel_format' then changing(args) { |book| format(book, args) }
        when 'excel_edit' then changing(args) { |book| edit(book, args) }
        end
      end

      # Sổ macro riêng của người dùng (PERSONAL.XLSB) luôn mở ngầm, không tính
      def files
        @app.Workbooks.items.select { |book| book.Windows.Count.zero? ? false : book.Windows.Item(1).Visible }
      end

      def active
        found = @app.ActiveWorkbook
        found if found && files.any? { |book| book.Name == found.Name }
      end

      def copy(book, target)
        book.SaveCopyAs(windows_path(target))
        true
      end

      # Sửa thì sự kiện của file không chạy theo, vì đó là macro
      def changing(args)
        book = editable(file(args, true))
        quiet('EnableEvents', false) { yield(book) }.merge('tep' => book.Name)
      end

      # ---- mở, lưu

      def opened(path)
        # Excel do khung chat mở lên thì vẫn là của người dùng, khung chat buông ra không được tắt theo
        @app.UserControl = true
        if path.to_s.empty?
          book = @app.Workbooks.Add
        else
          book = files.find { |one| plain(one.FullName) == plain(path) }
          book ? book.Activate : quiet('AutomationSecurity', NO_MACRO) { book = @app.Workbooks.Open(windows_path(path), 0) }
        end
        info(book)
      end

      def saved(book, path)
        if path.to_s.empty? || plain(path) == plain(book.FullName)
          quiet('DisplayAlerts', false) { book.Save }
          return { 'da_luu' => book.FullName.to_s.tr('\\', '/') }
        end

        kind = File.extname(path).downcase
        quiet('DisplayAlerts', false) do
          if kind == '.pdf' then book.ExportAsFixedFormat(0, windows_path(path))
          elsif !saved?(book)
            raise No, 'File mới thì lưu đuôi .xlsx.' unless kind == '.xlsx'
            raise No, 'File này có macro, lưu .xlsx là mất macro. Nhờ người dùng tự lưu.' if book.HasVBProject

            book.SaveAs(windows_path(path), 51)
          elsif kind == File.extname(book.Name.to_s).downcase then book.SaveCopyAs(windows_path(path))
          else raise No, "Bản chép phải cùng đuôi với file đang mở (#{File.extname(book.Name.to_s)}), hoặc là .pdf."
          end
        end
        { 'da_luu' => path, 'cua_so' => "vẫn đang mở #{book.Name}" }
      end

      # ---- xem

      def info(book)
        sheets = book.Worksheets.items.map do |sheet|
          { 'ten' => sheet.Name, 'vung' => address(sheet.UsedRange), 'an' => (true if sheet.Visible != TRUE), 'khoa' => (true if sheet.ProtectContents), 'table' => names(sheet.ListObjects), 'bieu_do' => names(sheet.ChartObjects) }.compact
        end
        here = @app.ActiveWorkbook
        chosen = here && here.Name == book.Name ? picked : nil
        state(book).merge('sheet' => sheets, 'dang_xem' => (book.ActiveSheet.Name if book.ActiveSheet), 'dang_chon' => chosen, 'macro' => (true if book.HasVBProject), 'tinh_tay' => (true if @app.Calculation == -4135)).compact
      end

      def names(list)
        found = list.items.map(&:Name)
        found unless found.empty?
      end

      # Đang chọn hình, biểu đồ thì không có địa chỉ
      def picked
        address(@app.Selection)
      rescue WIN32OLERuntimeError, NoMethodError
        nil
      end

      def address(range)
        range.Address(false, false)
      end

      def read(book, args)
        return look_for(book, args) unless args['tim'].to_s.empty?

        sheet, range = place(book, args)
        range = args['vung'].to_s.empty? ? sheet.UsedRange : @app.Intersect(range, sheet.UsedRange)
        return { 'sheet' => sheet.Name, 'hang' => [], 'ghi_chu' => 'Vùng này trống.' } unless range
        raise No, 'Mỗi lần chỉ đọc một vùng liền nhau.' if range.Areas.Count > 1

        rows, columns = range.Rows.Count, range.Columns.Count
        shown = [rows, [MOST / columns, 1].max].min
        part = range.Resize(shown, columns)
        { 'sheet' => sheet.Name, 'vung' => address(part), 'hang' => args['cong_thuc'] == true ? grid(part.Formula, shown, columns) : values(part, shown, columns),
          'con_lai' => ("còn #{rows - shown} hàng, đọc tiếp từ hàng #{range.Row + shown}" if rows > shown) }.compact
      end

      # Value2 giữ số nguyên vẹn, Value mới cho biết ô nào là ngày
      def values(range, rows, columns)
        plain, typed = grid(range.Value2, rows, columns), grid(range.Value, rows, columns)
        plain.each_with_index.map { |row, r| row.each_with_index.map { |value, c| shown(value, typed[r][c]) } }
      end

      def grid(value, rows, columns)
        rows == 1 && columns == 1 ? [[value]] : value
      end

      def shown(value, typed)
        case value
        when Integer then typed.is_a?(Time) ? date(typed) : ERRORS.fetch((value & 0xFFFF), '#LỖI')
        when Float then typed.is_a?(Time) ? date(typed) : (value == value.round && value.abs < 1e15 ? value.round : value)
        else value
        end
      end

      def date(time)
        return time.strftime('%H:%M:%S') if time.year < 1900

        time.strftime(time.hour.zero? && time.min.zero? && time.sec.zero? ? '%Y-%m-%d' : '%Y-%m-%d %H:%M:%S')
      end

      def look_for(book, args)
        sheets = args['sheet'].to_s.empty? ? book.Worksheets.items : [sheet_of(book, args['sheet'])]
        found = []
        sheets.each do |sheet|
          area = sheet.UsedRange
          # Tham số thứ 2 bỏ trống không được qua COM, nên bắt đầu sau ô cuối để ô đầu cũng được tìm trước
          cell = area.Find(args['tim'].to_s, area.Cells.Item(area.Cells.Count), -4163, 2, 1, 1, false)
          first = cell && address(cell)
          while cell && found.size < 60
            found << { 'o' => "#{sheet.Name}!#{address(cell)}", 'chu' => cell.Text.to_s[0, 200] }
            cell = area.FindNext(cell)
            break if cell.nil? || address(cell) == first
          end
        end
        { 'thay' => found, 'ghi_chu' => ('Mới kể 60 ô đầu.' if found.size >= 60) }.compact
      end

      def sheet_of(book, name)
        return book.ActiveSheet if name.to_s.empty?

        book.Worksheets.items.find { |sheet| plain(sheet.Name) == plain(name) } || raise(No, "không có sheet \"#{name}\". Có: #{book.Worksheets.items.map(&:Name).join(', ')}.")
      end

      # vung kiểu A1:D20 hoặc Sheet2!A1:D20
      def place(book, args, change = false)
        text = args['vung'].to_s.strip
        name = args['sheet'].to_s
        if (at = text.rindex('!'))
          name = text[0...at].sub(/\A'(.*)'\z/m, '\1').gsub("''", "'")
          text = text[(at + 1)..-1]
        end
        sheet = sheet_of(book, name)
        raise No, "#{sheet.Name} là sheet biểu đồ, không có ô." unless sheet.Type == -4167
        raise No, "sheet #{sheet.Name} đang khoá. Nhờ người dùng mở khoá rồi làm lại." if change && sheet.ProtectContents

        range = begin
          sheet.Range(text.empty? ? 'A1' : text)
        rescue WIN32OLERuntimeError
          raise No, "vùng #{text} không đúng. Viết kiểu A1:D20, 5:7 hoặc C:D."
        end
        [sheet, range]
      end

      # ---- ghi ô

      def write(book, args)
        rows = args['hang']
        raise No, 'Chưa làm gì. hang phải là danh sách các hàng, mỗi hàng là danh sách ô.' unless rows.is_a?(Array) && rows.any? && rows.all? { |row| row.is_a?(Array) }

        wide = rows.map(&:size).max
        raise No, 'Chưa làm gì. Không có ô nào để ghi.' if wide.zero?
        raise No, "Chưa làm gì. Mỗi lần ghi tối đa #{MOST} ô, chia ra nhiều lần." if rows.size * wide > MOST

        bad = rows.flatten.map(&:to_s).find { |cell| barred?(cell) }
        raise No, "Chưa làm gì. Công thức này gọi ra ngoài file nên khung chat không ghi: #{bad[0, 120]}" if bad

        sheet, start = place(book, args, true)
        range = sheet.Range(start.Cells.Item(1), start.Cells.Item(1)).Resize(rows.size, wide)
        days = []
        filled = rows.each_with_index.map do |row, r|
          (0...wide).map do |c|
            value = args['chu'] == true ? as_text(row[c]) : cell_value(row[c], book)
            days << [r, c] if value.is_a?(Day)
            value.is_a?(Day) ? value.number : value
          end
        end
        range.NumberFormat = '@' if args['chu'] == true
        put(sheet, range, rows.size == 1 && wide == 1 ? filled[0][0] : filled)
        days.each do |r, c|
          cell = range.Cells.Item(r + 1, c + 1)
          cell.NumberFormat = 'dd/mm/yyyy' if cell.NumberFormat == 'General'
        end
        checked(sheet, range, rows.size, wide)
      end

      # Số ngày trong Excel
      Day = Struct.new(:number)

      def as_text(value)
        value.to_s
      end

      # Số thì ghi số, ngày viết 2026-12-30 thì ghi ngày, còn lại là chữ. Không để Excel tự đoán 01.02 hay 1/2 thành ngày
      def cell_value(value, book)
        return value if value == true || value == false || value.is_a?(Float)
        return value.to_f if value.is_a?(Integer)

        text = value.to_s
        return text if text.empty? || text.start_with?('=') && text.size > 1
        return text.to_f if text =~ /\A-?(?:0|[1-9]\d{0,14})(?:\.\d+)?\z/ && text.count('0-9') <= 15

        if text =~ /\A(\d{4})-(\d\d)-(\d\d)\z/
          begin
            return Day.new((Time.utc($1.to_i, $2.to_i, $3.to_i) - EPOCH) / 86_400 - (book.Date1904 ? 1462 : 0))
          rescue ArgumentError
            nil
          end
        end
        text =~ GUESSED ? "'#{text}" : text
      end

      def put(sheet, range, values)
        rows = values.is_a?(Array) ? values : [[values]]
        # Đang lọc mà ghi cả vùng một lần thì Excel chỉ ghi vào hàng đang hiện, nên ghi từng ô
        if sheet.FilterMode then rows.each_with_index { |row, r| row.each_with_index { |value, c| range.Cells.Item(r + 1, c + 1).Value2 = value } }
        else range.Value2 = values
        end
        rows.each_with_index do |row, r|
          row.each_with_index { |value, c| spill(range.Cells.Item(r + 1, c + 1), value) if value.to_s.start_with?('=') && value =~ SPILLS }
        end
      end

      # Excel trước bản 2021 không có Formula2, công thức vẫn nằm đó theo kiểu cũ
      def spill(cell, formula)
        cell.Formula2 = formula
      rescue WIN32OLERuntimeError
        nil
      end

      def checked(sheet, range, rows, columns)
        after = grid(range.Value2, rows, columns)
        wrong = []
        after.each_with_index { |row, r| row.each_with_index { |value, c| wrong << "#{address(range.Cells.Item(r + 1, c + 1))}: #{ERRORS.fetch(value & 0xFFFF, '#LỖI')}" if value.is_a?(Integer) && wrong.size < 20 } }
        { 'da_ghi' => "#{sheet.Name}!#{address(range)}", 'o_loi' => (wrong unless wrong.empty?),
          'ghi_chu' => [('Vùng này có ô gộp: chỉ ô trên cùng bên trái của ô gộp nhận chữ, đọc lại coi đúng chưa.' unless range.MergeCells == false), ('Excel đang để tính tay, số mới chưa tính lại.' if @app.Calculation == -4135)].compact.join(' ') }
          .reject { |_, value| value.nil? || value.empty? }
      end

      def barred?(cell)
        return false unless cell.start_with?('=')

        bare = cell.gsub(/"(?:[^"]|"")*"/, '""')
        bare =~ BARRED || bare =~ OTHER_FILE
      end

      # ---- định dạng

      def format(book, args)
        _, range = place(book, args, true)
        font = range.Font
        font.Bold = args['dam'] unless args['dam'].nil?
        font.Italic = args['nghieng'] unless args['nghieng'].nil?
        font.Size = args['co_chu'].to_f if args['co_chu']
        font.Color = color(args['mau_chu']) if args['mau_chu']
        if args['mau_nen'] == 'none' then range.Interior.Pattern = -4142
        elsif args['mau_nen'] then range.Interior.Color = color(args['mau_nen'])
        end
        range.NumberFormat = args['dang_so'] if args['dang_so']
        range.HorizontalAlignment = ALIGN.fetch(args['canh']) { raise No, 'canh là left, center hoặc right.' } if args['canh']
        range.WrapText = args['xuong_dong'] unless args['xuong_dong'].nil?
        borders(range, args['vien']) if args['vien']
        { 'da_dinh_dang' => address(range) }
      end

      def borders(range, kind)
        return range.Borders.LineStyle = -4142 if kind == 'none'

        single = { 11 => range.Columns.Count, 12 => range.Rows.Count }
        EDGES.fetch(kind) { raise No, "vien là #{EDGES.keys.join(', ')} hoặc none." }.each { |edge| range.Borders.Item(edge).LineStyle = 1 unless single[edge] == 1 }
      end

      # ---- các việc khác

      def edit(book, args)
        { 'ket_qua' => steps(args['cac_viec']) { |one, _| work(book, { 'sheet' => args['sheet'] }.merge(one)) } }
      end

      def work(book, one)
        case one['viec']
        when 'them_sheet'
          last = book.Worksheets.Item(book.Worksheets.Count)
          need(one, 'ten')
          sheet = book.Worksheets.Add('After' => last)
          begin
            sheet.Name = one['ten']
          rescue WIN32OLERuntimeError
            quiet('DisplayAlerts', false) { sheet.Delete }
            raise No, "tên sheet \"#{one['ten']}\" trùng, dài quá 31 chữ hoặc có ký tự không được dùng."
          end
          return "sheet #{sheet.Name}"
        when 'doi_ten_sheet'
          need(one, 'ten', 'gia_tri')
          sheet_of(book, one['ten']).Name = one['gia_tri']
        when 'xoa_sheet'
          need(one, 'ten')
          sheet = sheet_of(book, one['ten'])
          raise No, 'file phải còn ít nhất một sheet.' if book.Sheets.Count == 1

          quiet('DisplayAlerts', false) { sheet.Delete }
        when 'chep_sheet'
          need(one, 'ten')
          sheet_of(book, one['ten']).Copy('After' => book.Worksheets.Item(book.Worksheets.Count))
          return "sheet #{book.ActiveSheet.Name}"
        else return on_range(book, one)
        end
        nil
      end

      def on_range(book, one)
        need(one, 'vung')
        sheet, range = place(book, one, true)
        raise No, 'sheet đang lọc nên có hàng ẩn, làm việc này dễ sai hàng. Người dùng đồng ý bỏ lọc thì làm bo_loc trước.' if FULL.include?(one['viec']) && sheet.FilterMode

        case one['viec']
        when 'chen_hang' then range.EntireRow.Insert
        when 'xoa_hang' then range.EntireRow.Delete
        when 'chen_cot' then range.EntireColumn.Insert
        when 'xoa_cot' then range.EntireColumn.Delete
        when 'xoa_noi_dung' then range.ClearContents
        when 'gop_o' then quiet('DisplayAlerts', false) { range.Merge }
        when 'bo_gop_o' then range.UnMerge
        when 'rong_cot'
          need(one, 'so')
          range.ColumnWidth = one['so'].to_f
        when 'cao_hang'
          need(one, 'so')
          range.RowHeight = one['so'].to_f
        when 'tu_gian' then range.EntireColumn.AutoFit
        when 'bang'
          table = sheet.ListObjects.Add('SourceType' => 1, 'Source' => range, 'XlListObjectHasHeaders' => 1)
          table.Name = one['ten'] unless one['ten'].to_s.empty?
          return "table #{table.Name}"
        when 'loc' then range.AutoFilter unless sheet.AutoFilterMode
        when 'bo_loc' then sheet.ShowAllData if sheet.FilterMode
        when 'sap_xep' then sort(sheet, range, one['gia_tri'].to_s)
        when 'co_dinh' then hold(sheet, range)
        when 'bieu_do' then return chart(sheet, range, one)
        when 'chep_vung'
          need(one, 'gia_tri')
          _, target = place(book, one.merge('vung' => one['gia_tri']), true)
          # Chép thẳng tới chỗ đích, không qua bộ nhớ tạm của người dùng
          range.Copy(target)
        else raise No, "không có việc #{one['viec']}."
        end
        nil
      end

      # gia_tri: "C giảm, A tăng". Hàng đầu của vùng là tiêu đề
      def sort(sheet, range, by)
        keys = by.unicode_normalize(:nfc).split(',').map(&:strip).reject(&:empty?)
        raise No, 'gia_tri ghi cột và chiều, ví dụ "C giảm, A tăng".' if keys.empty? || keys.any? { |key| key !~ /\A[A-Za-z]{1,3}(?:\s+(?:tăng|giảm))?\z/ }

        order = sheet.Sort
        order.SortFields.Clear
        first, last = range.Row, range.Row + range.Rows.Count - 1
        keys.each { |key| order.SortFields.Add(sheet.Range("#{key[/\A[A-Za-z]+/]}#{first + 1}:#{key[/\A[A-Za-z]+/]}#{last}"), 0, key.end_with?('giảm') ? 2 : 1) }
        order.SetRange(range)
        order.Header = 1
        order.Apply
      end

      # Giữ yên các hàng phía trên và các cột bên trái ô này
      def hold(sheet, range)
        sheet.Activate
        window = @app.ActiveWindow
        window.FreezePanes = false
        window.ScrollRow = 1
        window.ScrollColumn = 1
        window.SplitRow = range.Row - 1
        window.SplitColumn = range.Column - 1
        window.FreezePanes = true if range.Row > 1 || range.Column > 1
      end

      # gia_tri: loại biểu đồ. o: ô đặt góc trên bên trái
      def chart(sheet, range, one)
        kind = CHARTS.fetch(one['gia_tri'].to_s.empty? ? 'cot' : one['gia_tri']) { raise No, "gia_tri là loại biểu đồ: #{CHARTS.keys.join(', ')}." }
        at = one['o'].to_s.empty? ? sheet.Cells.Item(range.Row, range.Column + range.Columns.Count + 1) : sheet.Range(one['o'])
        box = sheet.ChartObjects.Add(at.Left, at.Top, 420, 260)
        box.Chart.ChartType = kind
        box.Chart.SetSourceData(range)
        unless one['ten'].to_s.empty?
          box.Chart.HasTitle = true
          box.Chart.ChartTitle.Text = one['ten']
        end
        "biểu đồ #{box.Name}"
      end
    end
  end
end
