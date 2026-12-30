# encoding: UTF-8
# Word, Excel, PowerPoint giả, thay cho lớp WIN32OLE của Windows. Chỉ để test phần tính toán của app/office; Office thật thì phải thử trên máy có Office.
#   ruby -r ./office_gia.rb ../app/office/noi.rb excel
# VGD_GIA_BAN: số lần đầu trả lời "đang bận". VGD_GIA_FILE: các file mở sẵn, cách nhau bằng dấu |
$LOADED_FEATURES << 'win32ole.rb' << 'win32ole.so'
module Kernel
  alias vgd_require require
  def require(name)
    name == 'win32ole' ? false : vgd_require(name)
  end
end

class WIN32OLERuntimeError < RuntimeError; end

class WIN32OLE
  CP_UTF8 = 65_001
  class << self
    attr_accessor :codepage, :locale

    def connect(id)
      Gia.app(id) || raise(WIN32OLERuntimeError, "failed to connect\n    HRESULT error code:0x800401e3\n      Operation unavailable")
    end

    def new(id = nil)
      return super() if self != WIN32OLE

      raise "sai mã ngôn ngữ #{locale}" unless locale == 1033
      Gia.app(id, true)
    end
  end

  # Tên thuộc tính thường: gán được, đọc lại được
  def self.has(**values)
    @has ||= superclass.respond_to?(:kept) ? superclass.kept.dup : {}
    @has.merge!(values)
    values.each_key do |name|
      define_method(name) { @own ||= {}; @own.fetch(name) { value = self.class.kept[name]; value.is_a?(Proc) ? @own[name] = instance_exec(&value) : value } }
      define_method("#{name}=") { |value| (@own ||= {})[name] = value }
    end
  end

  def self.kept
    @has ||= superclass.respond_to?(:kept) ? superclass.kept.dup : {}
  end

  def self.inherited(child)
    super
    child.singleton_class.send(:define_method, :new) { |*args, **named| child.allocate.tap { |made| made.send(:initialize, *args, **named) } }
  end

  def method_missing(name, *_args)
    raise WIN32OLERuntimeError, "unknown property or method: `#{name}'\n    HRESULT error code:0x80020006\n      Unknown name. (#{self.class})"
  end

  def respond_to_missing?(*)
    false
  end

  # Bị từ chối giữa lúc bận
  def self.busy!
    left = ENV['VGD_GIA_BAN'].to_i
    return unless left.positive?

    ENV['VGD_GIA_BAN'] = (left - 1).to_s
    raise WIN32OLERuntimeError, "(in OLE method `x': )\n    OLE error code:0\n    HRESULT error code:0x800ac472\n"
  end
end

module Gia
  # Đối tượng chỉ có vài thuộc tính
  class Bag < WIN32OLE
    def initialize(**values)
      values.each do |name, value|
        define_singleton_method(name) { value }
        define_singleton_method("#{name}=") { |given| value = given }
      end
    end
  end

  class List < WIN32OLE
    include Enumerable
    attr_reader :all

    def initialize(all = [])
      @all = all
    end

    def Count; @all.size; end

    def Item(key)
      found = key.is_a?(Integer) ? (key.positive? ? @all[key - 1] : nil) : @all.find { |one| one.Name == key }
      found || raise(WIN32OLERuntimeError, "Item\n    HRESULT error code:0x80020009\n      Không có mục #{key}")
    end
  end

  class Props < WIN32OLE
    has Bold: false, Italic: false, Size: 11, Color: 0, Pattern: -4142, LineStyle: -4142, Alignment: 0, Visible: -1
    has ForeColor: -> { Rgb.new }
    def Solid; end
    def Color; @color ||= Rgb.new; end
    def Color=(value); @color = value; end
  end

  class Rgb < WIN32OLE
    has RGB: 0
  end

  # ---- Excel

  class Range < WIN32OLE
    attr_reader :sheet, :r, :c, :h, :w

    has ColumnWidth: 8, RowHeight: 15, HorizontalAlignment: 1, WrapText: false
    has Font: -> { Props.new }, Interior: -> { Props.new }, Borders: -> { Edges.new }

    def initialize(sheet, r, c, h, w)
      @sheet, @r, @c, @h, @w = sheet, r, c, h, w
    end

    def self.letters(n)
      text = ''
      text, n = (65 + (n - 1) % 26).chr + text, (n - 1) / 26 while n.positive?
      text
    end

    def self.number(text)
      text.upcase.each_char.inject(0) { |sum, char| sum * 26 + char.ord - 64 }
    end

    def Address(row = true, column = true)
      raise 'cần địa chỉ không có dấu $' if row || column

      return "#{Range.letters(c)}:#{Range.letters(c + w - 1)}" if h == 1_048_576
      return "#{r}:#{r + h - 1}" if w == 16_384

      one = "#{Range.letters(c)}#{r}"
      h == 1 && w == 1 ? one : "#{one}:#{Range.letters(c + w - 1)}#{r + h - 1}"
    end

    def Row; r; end
    def Column; c; end
    def Rows; Bag.new(Count: h); end
    def Columns; Bag.new(Count: w); end
    def Areas; Bag.new(Count: 1); end
    def Left; c * 50.0; end
    def Top; r * 15.0; end
    def Resize(rows, columns); Range.new(sheet, r, c, rows, columns); end
    def MergeCells; sheet.merged.any? { |m| m.r <= r + h - 1 && r <= m.r + m.h - 1 && m.c <= c + w - 1 && c <= m.c + m.w - 1 } ? nil : false; end
    def Merge; sheet.merged << self; end
    def UnMerge; sheet.merged.clear; end
    def EntireRow; Range.new(sheet, r, 1, h, 16_384); end
    def EntireColumn; Range.new(sheet, 1, c, 1_048_576, w); end
    def AutoFit; sheet.log << "tự giãn #{self.Address(false, false)}"; end

    def Cells; self; end

    def Item(row, column = nil)
      row, column = (row - 1) / w + 1, (row - 1) % w + 1 unless column
      Range.new(sheet, r + row - 1, c + column - 1, 1, 1)
    end

    def Count; h * w; end

    def each_cell
      h.times { |i| w.times { |j| yield [r + i, c + j], i, j } }
    end

    def grid
      return yield(sheet.cells[[r, c]], [r, c]) if h == 1 && w == 1

      Array.new(h) { |i| Array.new(w) { |j| yield(sheet.cells[[r + i, c + j]], [r + i, c + j]) } }
    end

    def Value2; WIN32OLE.busy!; grid { |cell| cell && cell[:value] }; end
    def Value; grid { |cell, at| cell && (cell[:value].is_a?(Float) && sheet.formats[at].to_s.include?('yy') ? Time.new(1899, 12, 30) + cell[:value] * 86_400 : cell[:value]) }; end
    def Formula; grid { |cell| cell ? cell[:formula] || cell[:value].to_s.sub(/\.0\z/, '') : '' }; end
    def Text; sheet.cells[[r, c]].to_h[:value].to_s; end

    def Value2=(values)
      raise 'đang lọc thì chỉ ghi từng ô' if sheet.FilterMode && h * w > 1
      raise 'mảng phải đủ hàng đủ cột' if (h > 1 || w > 1) && !(values.is_a?(Array) && values.size == h && values.all? { |row| row.size == w })

      each_cell { |at, i, j| sheet.put(at, values.is_a?(Array) ? values[i][j] : values) }
    end

    def Formula2=(value); sheet.put([r, c], value, true); end

    def NumberFormat; sheet.formats[[r, c]] || 'General'; end
    def NumberFormat=(kind); each_cell { |at, _, _| sheet.formats[at] = kind }; end

    def ClearContents; sheet.cells.delete_if { |(row, column), _| row.between?(r, r + h - 1) && column.between?(c, c + w - 1) }; end
    def Insert; sheet.shift(self, w == 16_384 ? [h, 0] : [0, w]); end
    def Delete; self.ClearContents; sheet.shift(self, w == 16_384 ? [-h, 0] : [0, -w]); end

    def Copy(target)
      each_cell { |at, i, j| target.sheet.cells[[target.r + i, target.c + j]] = sheet.cells[at].dup if sheet.cells[at] }
    end

    def AutoFilter; sheet.AutoFilterMode = true; end

    def Find(text, after, look, part, order, way, match)
      raise 'sai tham số tìm' unless after.is_a?(Range) && [look, part, order, way, match] == [-4163, 2, 1, 1, false]

      @found = sheet.cells.keys.sort.select { |at| sheet.cells[at][:value].to_s.downcase.include?(text.downcase) }.map { |at| Range.new(sheet, *at, 1, 1) }
      @found.first
    end

    def FindNext(cell)
      @found[(@found.index { |one| one.r == cell.r && one.c == cell.c } + 1) % @found.size]
    end
  end

  class Edges < WIN32OLE
    has LineStyle: 0
    def Item(n); (@each ||= {})[n] ||= Props.new; end
  end

  class Tables < List
    def initialize(sheet, kind); super([]); @sheet, @kind = sheet, kind; end

    def Add(*args)
      made = @kind == :table ? Table.new : ChartBox.new
      made.Name = "#{@kind == :table ? 'Table' : 'Chart '}#{@all.size + 1}"
      raise 'table cần tham số theo tên' if @kind == :table && !(args[0].is_a?(Hash) && args[0]['Source'].is_a?(Range))

      @all << made
      made
    end
  end

  class Table < WIN32OLE
    has Name: ''
  end

  class ChartBox < WIN32OLE
    has Name: '', Chart: -> { Chart.new }
  end

  class Chart < WIN32OLE
    has ChartType: 0, HasTitle: false, ChartTitle: -> { Bag.new(Text: nil) }
    def SetSourceData(range); raise 'thiếu vùng' unless range.is_a?(Range); end
  end

  class Fields < WIN32OLE
    attr_reader :keys
    def Clear; @keys = []; end
    def Add(range, on, way); @keys << [range.c, way]; raise unless on.zero?; end
  end

  class Sorter < WIN32OLE
    has Header: 0, SortFields: -> { Fields.new }
    def SetRange(range); @range = range; end

    def Apply
      sheet = @range.sheet
      rows = (@range.r + 1..@range.r + @range.h - 1).map { |row| (@range.c..@range.c + @range.w - 1).map { |c| [c, sheet.cells[[row, c]]] }.to_h }
      self.SortFields.keys.reverse.each { |c, way| rows = rows.each_with_index.sort_by { |row, i| [row[c].to_h[:value].to_f * (way == 2 ? -1 : 1), i] }.map(&:first) }
      rows.each_with_index { |row, i| row.each { |c, cell| cell ? sheet.cells[[@range.r + 1 + i, c]] = cell : sheet.cells.delete([@range.r + 1 + i, c]) } }
    end
  end

  class Sheet < WIN32OLE
    attr_reader :cells, :formats, :merged, :log, :book

    has Name: '', Visible: -1, ProtectContents: false, Type: -4167, AutoFilterMode: false, FilterMode: false, Sort: -> { Sorter.new }

    def initialize(book, name)
      @book, @cells, @formats, @merged, @log = book, {}, {}, [], []
      self.Name = name
      @tables, @charts = Tables.new(self, :table), Tables.new(self, :chart)
    end

    def ListObjects; @tables; end
    def ChartObjects; @charts; end
    def Cells; Range.new(self, 1, 1, 1_048_576, 16_384); end
    def Activate; book.front = self; end
    def ShowAllData; self.FilterMode = false; end

    def UsedRange
      return Range.new(self, 1, 1, 1, 1) if cells.empty?

      rows, columns = cells.keys.transpose
      Range.new(self, rows.min, columns.min, rows.max - rows.min + 1, columns.max - columns.min + 1)
    end

    def Range(one, two = nil)
      return Gia::Range.new(self, one.r, one.c, two.r - one.r + 1, two.c - one.c + 1) if two

      case one.delete('$')
      when /\A([A-Za-z]{1,3})(\d+)(?::([A-Za-z]{1,3})(\d+))?\z/
        r, c = $2.to_i, Gia::Range.number($1)
        Gia::Range.new(self, r, c, $4 ? $4.to_i - r + 1 : 1, $3 ? Gia::Range.number($3) - c + 1 : 1)
      when /\A([A-Za-z]{1,3}):([A-Za-z]{1,3})\z/ then Gia::Range.new(self, 1, Gia::Range.number($1), 1_048_576, Gia::Range.number($2) - Gia::Range.number($1) + 1)
      when /\A(\d+):(\d+)\z/ then Gia::Range.new(self, $1.to_i, 1, $2.to_i - $1.to_i + 1, 16_384)
      else raise WIN32OLERuntimeError, "Range\n    OLE error code:800A03EC in Microsoft Excel\n    HRESULT error code:0x80020009\n      Exception occurred."
      end
    end

    # Excel tự đoán chữ thành số, ngày như khi gõ tay; dấu ' đứng đầu thì giữ là chữ
    def put(at, value, whole = false)
      raise 'nil không ghi thành ô trống được' if value.nil?

      book.Saved = false
      return cells.delete(at) if value == ''

      cells[at] = case value
                  when /\A=/ then { formula: value, value: counted(value), whole: whole }
                  when /\A'/m then { value: value[1..-1] }
                  when String
                    formats[at] == '@' || value !~ /\A[\d.\/:%\-]+\z|\A(?:mar|jan) ?\d/i ? { value: value } : { value: 45_000.0, guessed: true }
                  else { value: value }
                  end
    end

    def counted(formula)
      return -2_146_826_281 if formula.include?('/0')
      return cells.values.map { |cell| cell[:value] }.grep(Float).sum if formula =~ /\A=SUM/

      0.0
    end

    def shift(range, by)
      moved = cells.map { |(r, c), cell| [[by[0] != 0 && r >= range.r ? r + by[0] : r, by[1] != 0 && c >= range.c ? c + by[1] : c], cell] }.to_h
      cells.replace(moved)
    end

    def Copy(where)
      copy = Sheet.new(book, "#{self.Name} (2)")
      copy.cells.merge!(cells)
      book.sheets.insert(book.sheets.index(where.fetch('After')) + 1, copy)
      book.front = copy
    end

    def Delete; book.sheets.delete(self); end
  end

  class Sheets < List
    def initialize(book); @book = book; super(book.sheets); end

    def Add(where)
      sheet = Sheet.new(@book, "Sheet#{@all.size + 1}")
      @all.insert(@all.index(where.fetch('After')) + 1, sheet)
      sheet
    end
  end

  class Book < WIN32OLE
    attr_reader :sheets
    attr_accessor :front

    has Name: '', Path: '', FullName: '', Saved: true, ReadOnly: false, HasVBProject: false, Date1904: false, AutoSaveOn: false

    def initialize(app, path)
      @app = app
      @sheets = [Sheet.new(self, 'Sheet1')]
      @front = @sheets.first
      path ? moved(path) : (self.Name = self.FullName = 'Book1')
    end

    def moved(path)
      raise 'đường dẫn phải kiểu Windows' if path.include?('/')

      self.FullName = path
      self.Name = path.split('\\').last
      self.Path = path.split('\\')[0..-2].join('\\')
    end

    def Worksheets; Sheets.new(self); end
    def Sheets; Sheets.new(self); end
    def ActiveSheet; @front; end
    def Activate; @app.front = self; end
    def Windows; List.new([Bag.new(Visible: true)]); end

    def write(path)
      File.binwrite(path.tr('\\', '/'), Marshal.dump(sheets.map { |sheet| [sheet.Name, sheet.cells] }))
    end

    def SaveCopyAs(path); write(path); end
    def Save; write(self.FullName); self.Saved = true; end

    def SaveAs(path, kind)
      raise 'sai loại' unless kind == 51 && @app.DisplayAlerts == false

      write(path)
      moved(path)
      self.Saved = true
    end

    def ExportAsFixedFormat(kind, path)
      raise 'sai loại' unless kind.zero?

      File.binwrite(path.tr('\\', '/'), '%PDF giả')
    end
  end

  class Books < List
    def initialize(app); @app = app; super(app.books); end
    def Add; @all << (book = Book.new(@app, nil)); @app.front = book; end

    def Open(path, links)
      raise 'macro phải tắt' unless @app.AutomationSecurity == 3 && links.zero?

      book = Book.new(@app, path)
      Marshal.load(File.binread(path.tr('\\', '/'))).each_with_index { |(name, cells), i| (book.sheets[i] ||= Sheet.new(book, name)).tap { |sheet| sheet.Name = name; sheet.cells.merge!(cells) } } if File.size?(path.tr('\\', '/'))
      @all << book
      @app.front = book
    end
  end

  class Panes < WIN32OLE
    has FreezePanes: false, ScrollRow: 1, ScrollColumn: 1, SplitRow: 0, SplitColumn: 0
  end

  class ExcelApp < WIN32OLE
    attr_reader :books
    attr_writer :front

    has Visible: false, UserControl: false, DisplayAlerts: true, EnableEvents: true, AutomationSecurity: 1, Calculation: -4105, ActiveWindow: -> { Panes.new }

    def initialize(paths)
      @books = []
      paths.each { |path| @books << Book.new(self, path) }
      @front = @books.last
    end

    def Workbooks; WIN32OLE.busy!; Books.new(self); end
    def ActiveWorkbook; @front; end
    def Selection; Range.new(@front.front, 2, 2, 1, 1); end
    def ProtectedViewWindows; List.new; end

    def Intersect(one, two)
      top, left = [one.r, two.r].max, [one.c, two.c].max
      bottom, right = [one.r + one.h, two.r + two.h].min, [one.c + one.w, two.c + two.w].min
      Range.new(one.sheet, top, left, bottom - top, right - left) if bottom > top && right > left
    end
  end

  # ---- Word: cả file là một chuỗi, mỗi đoạn hết bằng \r. Các chỗ đang giữ tự dời khi chữ phía trước đổi, như Word thật

  class Spot < WIN32OLE
    attr_reader :doc
    attr_accessor :from, :to

    def initialize(doc, from, to)
      @doc, @from, @to = doc, from, to
      doc.spots << self
    end

    def Start; from; end
    def End; to; end
    def Text; doc.text[from...to]; end
    def SetRange(a, b); @from, @to = a, b; end
    def Collapse(way); way.zero? ? @from = to : @to = from; end

    def Text=(value)
      raise 'chữ phải là UTF-8' unless value.encoding == Encoding::UTF_8

      doc.swap(from, to, value, self)
      @to = from + value.size
    end

    def MoveEnd(unit, count)
      raise unless unit == 1

      @to += count
    end

    def InsertParagraphAfter; doc.swap(to, to, "\r", self); @to += 1; end
    def InsertParagraphBefore; doc.swap(from, from, "\r", self); @to += 1; end
    def InsertBreak(kind); raise unless kind == 7; doc.swap(from, to, "\f", self); end
    def Delete; doc.swap(from, to, '', self); @to = from; end

    def Expand(unit)
      raise unless unit == 4

      @from = (doc.text.rindex("\r", from - 1) || -1) + 1 if from.positive?
      @from = 0 if from.zero?
      @to = doc.text.index("\r", [to - 1, from].max) + 1
    end

    def Paragraphs; Paras.new(doc, self); end
    def Information(kind); raise unless kind == 12; doc.in_table?(from); end
    def Style=(style); doc.marks(from, [to, from + 1].max) { |at| doc.styles[at] = style.NameLocal }; end
    def Font; Face.new(self); end
    def ParagraphFormat; doc.look; end
    def Find; Finder.new(self); end
    def Tables; List.new(doc.tables.select { |table| table.Range.from <= to }); end
  end

  class Face < WIN32OLE
    def initialize(spot); @spot = spot; end
    %i[Bold Italic Size Color].each { |name| define_method("#{name}=") { |value| @spot.doc.log << [name, value, @spot.Text] } }
  end

  class Finder < WIN32OLE
    def initialize(spot); @spot = spot; end

    def Execute(given)
      raise 'thiếu tham số' unless given['Wrap'].zero? && given['Forward'] && given['MatchWildcards'] == false

      text = given['FindText'].gsub('^^', '^')
      at = @spot.doc.text.index(text, @spot.from)
      return false unless at

      @spot.SetRange(at, at + text.size)
      true
    end
  end

  class Paras < WIN32OLE
    def initialize(doc, spot = nil); @doc, @spot = doc, spot; end

    def starts
      all = [0] + @doc.text.each_char.with_index.select { |char, _| char == "\r" }.map { |_, i| i + 1 }[0..-2]
      return all unless @spot

      all.each_with_index.select { |start, i| (all[i + 1] || @doc.text.size) > @spot.from && (start < @spot.to || start <= @spot.from) }.map(&:first)
    end

    def Count; starts.size; end
    def Item(n); Para.new(@doc, starts[n - 1] || raise(WIN32OLERuntimeError, 'không có đoạn')); end
    def Last; Para.new(@doc, starts.last); end
  end

  class Para < WIN32OLE
    def initialize(doc, from); @doc, @from = doc, from; end
    def Range; Spot.new(@doc, @from, @doc.text.index("\r", @from) + 1); end

    def Next(count)
      raise unless count == 1

      after = @doc.text.index("\r", @from) + 1
      Para.new(@doc, after) if after < @doc.text.size
    end

    def Style; Bag.new(NameLocal: @doc.styles[@from] || 'Normal'); end
    def OutlineLevel; self.Style.NameLocal.start_with?('Heading') ? 1 : 10; end
  end

  class Cell < WIN32OLE
    attr_reader :said
    def Range; self; end
    def Text=(text); @said = text; end
  end

  class Grid < WIN32OLE
    attr_reader :cells, :spot
    has Borders: -> { Bag.new(Enable: nil) }

    def initialize(spot, rows, columns)
      @spot, @rows, @columns = spot, rows, columns
      @cells = Hash.new { |hash, key| hash[key] = Cell.new }
    end

    def Range; @spot; end
    def Columns; Bag.new(Count: @columns); end
    def Cell(r, c); raise WIN32OLERuntimeError, "Cell\n      The requested member of the collection does not exist." unless r.between?(1, @rows) && c.between?(1, @columns); @cells[[r, c]]; end
    def Rows; List.new(Array.new(@rows) { TableRow.new }); end
  end

  class TableRow < WIN32OLE
    has HeadingFormat: 0
    def Range; Bag.new(Font: Props.new); end
  end

  class Maker < List
    def initialize(doc, kind, all); @doc, @kind = doc, kind; super(all); end

    def Add(range, *more)
      @all << (made = @kind == :table ? Grid.new(range, *more) : Bag.new(Text: more.first))
      @doc.Saved = false
      made
    end

    def AddPicture(path, link, keep, _range)
      raise 'ảnh phải nằm trong file' if link || !keep

      @all << (made = Picture.new(path))
      made
    end
  end

  class Picture < WIN32OLE
    has LockAspectRatio: 0, Width: 100.0
    def initialize(path); @path = path; end
  end

  class Styles < WIN32OLE
    NAMES = { -1 => 'Normal', -2 => 'Heading 1', -3 => 'Heading 2', -49 => 'List Bullet', -63 => 'Title' }.freeze
    def Item(key); name = NAMES[key] || (key if NAMES.value?(key)); name ? Bag.new(NameLocal: name) : raise(WIN32OLERuntimeError, 'không có kiểu'); end
  end

  class Doc < WIN32OLE
    attr_reader :text, :spots, :styles, :tables, :log

    has Name: '', Path: '', FullName: '', Saved: true, ReadOnly: false, HasVBProject: false, ProtectionType: -1, TrackRevisions: false, AutoSaveOn: false

    def initialize(app, path)
      @app, @text, @spots, @styles, @tables, @log, @pictures, @comments = app, "\r".dup, [], {}, [], [], [], []
      return self.Name = self.FullName = 'Document1' unless path

      self.FullName = path
      self.Name = path.split('\\').last
      self.Path = path.split('\\')[0..-2].join('\\')
      @text = File.binread(path.tr('\\', '/')).force_encoding('UTF-8') if File.size?(path.tr('\\', '/'))
    end

    def look; @look ||= Props.new; end
    def in_table?(at); @tables.any? { |table| at >= table.spot.from && at < table.spot.to }; end

    def swap(from, to, value, own)
      raise 'mất dấu hết đoạn cuối' if to == @text.size && !value.end_with?("\r") && from != to

      by = value.size - (to - from)
      @text[from...to] = value
      @spots.each do |spot|
        next if spot.equal?(own)

        spot.from += by if spot.from >= to && !(spot.from == to && from == to && spot.from == spot.to)
        spot.to += by if spot.to > to || (spot.to == to && from != to)
      end
      moved = @styles.map { |at, name| [at >= to && !(at == from && from == to && by.zero?) ? at + by : at, name] }.to_h
      # Đoạn mới mang kiểu của đoạn đứng trước
      moved[from] ||= @styles[@text.rindex("\r", from - 2).to_i.then { |at| at.zero? ? 0 : at + 1 }] if value == "\r" && from.positive?
      @styles = moved.compact
      self.Saved = false
    end

    def marks(from, to)
      Paras.new(self, Spot.new(self, from, to)).starts.each { |at| yield at }
    end

    def Content; Spot.new(self, 0, @text.size); end
    def Range(a, b); raise WIN32OLERuntimeError, "Range\n      Value out of range" if b > @text.size; Spot.new(self, a, b); end
    def Paragraphs; Paras.new(self); end
    def Tables; Maker.new(self, :table, @tables); end
    def InlineShapes; Maker.new(self, :picture, @pictures); end
    def Comments; Maker.new(self, :comment, @comments); end
    def Styles; Gia::Styles.new; end
    def ComputeStatistics(kind); raise unless kind == 2; 1; end
    def GetCrossReferenceItems(kind); raise unless kind == 1; @styles.select { |_, name| name.start_with?('Heading') }.keys.sort.map { |at| @text[at...@text.index("\r", at)] }; end
    def Activate; @app.front = self; end
    def Save; File.binwrite(self.FullName.tr('\\', '/'), @text); self.Saved = true; end

    def SaveAs2(path, kind)
      raise unless kind == 16 && @app.DisplayAlerts.zero?

      File.binwrite(path.tr('\\', '/'), @text)
      self.FullName, self.Name, self.Path = path, path.split('\\').last, 'x'
      self.Saved = true
    end

    def ExportAsFixedFormat(path, kind); raise unless kind == 17; File.binwrite(path.tr('\\', '/'), '%PDF giả'); end
  end

  class Docs < List
    def initialize(app); @app = app; super(app.docs); end
    def Add; @all << (doc = Doc.new(@app, nil)); @app.front = doc; end

    def Open(path, convert, read_only, recent)
      raise 'macro phải tắt' unless @app.AutomationSecurity == 3 && [convert, read_only, recent] == [false, false, false]

      @all << (doc = Doc.new(@app, path))
      @app.front = doc
    end
  end

  class Record < WIN32OLE
    attr_reader :open, :done
    def StartCustomRecord(name); raise 'chưa đóng lần trước' if @open; @open = name; end
    def EndCustomRecord; @done = @done.to_i + 1; @open = nil; end
  end

  class WordApp < WIN32OLE
    attr_reader :docs
    attr_writer :front

    has Visible: false, DisplayAlerts: -1, AutomationSecurity: 1, UndoRecord: -> { Record.new }

    def initialize(paths)
      @docs = paths.map { |path| Doc.new(self, path) }
      @front = @docs.last
    end

    def Documents; WIN32OLE.busy!; Docs.new(self); end
    def ActiveDocument; @front; end
    def Selection; Bag.new(Range: Spot.new(@front, 0, 0)); end
    def ProtectedViewWindows; List.new; end
  end

  # ---- PowerPoint

  class Words < WIN32OLE
    has Text: '', Font: -> { Props.new }, ParagraphFormat: -> { Props.new }
  end

  class Shape < WIN32OLE
    attr_reader :Id
    has Name: '', Left: 0.0, Top: 0.0, Width: 100.0, Height: 50.0, LockAspectRatio: 0, HasTextFrame: -1, HasTable: 0, Fill: -> { Props.new }, TextFrame: -> { Bag.new(TextRange: Words.new) }, kind: nil

    def initialize(slide, id, name, box = nil)
      @slide, @Id = slide, id
      self.Name = name
      self.Left, self.Top, self.Width, self.Height = box if box
    end

    def PlaceholderFormat; Bag.new(Type: kind); end
    def Delete; @slide.shapes.delete(self); end
    def Table; @table; end
    def table=(size); @table = Board.new(*size); self.HasTable = -1; self.HasTextFrame = 0; end
  end

  class Board < WIN32OLE
    def initialize(rows, columns); @rows, @columns, @cells = rows, columns, {}; end
    def Rows; Bag.new(Count: @rows); end
    def Columns; Bag.new(Count: @columns); end
    def Cell(r, c); Bag.new(Shape: @cells[[r, c]] ||= Gia::Shape.new(nil, 0, '')); end
  end

  class Shapes < List
    def initialize(slide); @slide = slide; super(slide.shapes); end
    def add(name, box = nil); @all << (made = Shape.new(@slide, @slide.next_id, name, box)); made; end
    def HasTitle; @all.any? { |one| one.kind == 1 } ? -1 : 0; end
    def Title; @all.find { |one| one.kind == 1 }; end
    def Placeholders; List.new(@all.select(&:kind)); end
    def AddTextbox(way, *box); raise unless way == 1 && box.size == 4; add('TextBox', box); end
    def AddTable(rows, columns, *box); add('Table', box).tap { |made| made.table = [rows, columns] }; end

    def AddPicture(path, link, keep, left, top)
      raise 'ảnh phải nằm trong file' unless link.zero? && keep == -1 && File.file?(path.tr('\\', '/'))

      add('Picture', [left, top, 2000.0, 1000.0]).tap { |made| made.HasTextFrame = 0 }
    end
  end

  class Slide < WIN32OLE
    attr_reader :shapes, :show, :layout

    def initialize(show, layout)
      @show, @layout, @shapes, @ids = show, layout, [], 1
      [[1, 'Title 1'], [2, 'Content 2']].first(layout.Name == 'Title Only' ? 1 : 2).each { |kind, name| Shapes.new(self).add(name).kind = kind }
      @note = Shape.new(self, 2, 'Notes')
      @note.kind = 2
    end

    def next_id; @ids += 1; end
    def SlideIndex; show.slides.index(self) + 1; end
    def Shapes; Gia::Shapes.new(self); end
    def CustomLayout; layout; end
    def SlideShowTransition; Bag.new(Hidden: 0); end
    def NotesPage; Bag.new(Shapes: Bag.new(Placeholders: List.new([@note]))); end
    def Delete; show.slides.delete(self); end
    def MoveTo(to); show.slides.insert(to - 1, show.slides.delete(self)); end
    def Duplicate; copy = Slide.new(show, layout); show.slides.insert(self.SlideIndex, copy); List.new([copy]); end
    def Export(path, kind, wide, tall); raise 'sai cỡ' unless kind == 'PNG' && [wide, tall] == [1280, 720]; File.binwrite(path.tr('\\', '/'), "\x89PNG giả".b); end
  end

  class SlideList < List
    def initialize(show); @show = show; super(show.slides); end
    def AddSlide(at, layout); @all.insert(at - 1, made = Slide.new(@show, layout)); made; end
  end

  class Layout < WIN32OLE
    has Name: ''
    def initialize(name); self.Name = name; end
  end

  class Show < WIN32OLE
    attr_reader :slides
    has Name: '', Path: '', FullName: '', Saved: -1, ReadOnly: 0, HasVBProject: false, AutoSaveOn: 0, PageSetup: -> { Bag.new(SlideWidth: 960.0, SlideHeight: 540.0) }

    def initialize(app, path)
      @app, @slides = app, []
      @layouts = %w[Title\ Slide Title\ and\ Content Title\ Only].map { |name| Layout.new(name) }
      return self.Name = self.FullName = 'Presentation1' unless path

      self.FullName, self.Name, self.Path = path, path.split('\\').last, 'x'
      2.times { @slides << Slide.new(self, @layouts[1]) }
    end

    def Slides; SlideList.new(self); end
    def SlideMaster; Bag.new(CustomLayouts: List.new(@layouts)); end
    def Windows; List.new([Bag.new(View: Bag.new(Slide: @slides.first || Bag.new(SlideIndex: 0)))]); end
    def Save; File.binwrite(self.FullName.tr('\\', '/'), 'pptx'); end
    def SaveCopyAs(path, kind = 24); File.binwrite(path.tr('\\', '/'), kind == 32 ? '%PDF giả' : 'pptx'); end
    def SaveAs(path, kind); raise unless kind == 24; File.binwrite(path.tr('\\', '/'), 'pptx'); self.FullName, self.Name, self.Path = path, path.split('\\').last, 'x'; end
  end

  class ShowList < List
    def initialize(app); @app = app; super(app.shows); end
    def Add(window); raise unless window == -1; @all << (show = Show.new(@app, nil)); show; end
    def Open(path, *how); raise unless how == [0, 0, -1] && @app.AutomationSecurity == 3; @all << (show = Show.new(@app, path)); show; end
  end

  class PptApp < WIN32OLE
    attr_reader :shows, :undo
    has Visible: 0, DisplayAlerts: 2, AutomationSecurity: 1

    def initialize(paths); @shows = paths.map { |path| Show.new(self, path) }; end
    def Presentations; WIN32OLE.busy!; ShowList.new(self); end
    def ActivePresentation; @shows.last; end
    def StartNewUndoEntry; @undo = @undo.to_i + 1; end
    def ProtectedViewWindows; List.new; end
  end

  KINDS = { 'Excel.Application' => ExcelApp, 'Word.Application' => WordApp, 'PowerPoint.Application' => PptApp }.freeze

  def self.app(id, start = false)
    files = ENV['VGD_GIA_FILE'].to_s.split('|').map { |path| path.tr('/', '\\') }
    return @app if @app
    return if files.empty? && !start

    @app = KINDS.fetch(id).new(files)
  end
end
