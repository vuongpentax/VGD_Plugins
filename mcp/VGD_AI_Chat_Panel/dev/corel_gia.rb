# encoding: UTF-8
# CorelDRAW giả, thay cho lớp WIN32OLE. Tên lệnh, số tham số theo tài liệu CorelDRAW Object Model và hai dự án MIT CorelX, coreldraw_mcp. Gọi sai tên, thừa thiếu tham số, quên đổi đơn vị sang mm thì báo lỗi.
# Hình chỉ tính theo khung bao. Corel thật thì phải thử trên máy có Corel.
#   ruby -r ./corel_gia.rb ../app/office/noi.rb corel
require File.join(__dir__, 'office_gia.rb')
require 'zlib'

module Gia
  module CorelDraw
    MM_PT = 25.4 / 72
    FONTS = ['Arial', 'Montserrat', 'Montserrat Black', 'VNI-Times', '.VnTime', 'UTM Avo'].freeze

    class Color < WIN32OLE
      attr_reader :parts
      def initialize(type, parts); @type, @parts = type, parts; end
      def Type; @type; end
      %w[Cyan Magenta Yellow Black].each_with_index { |name, i| define_method("CMYK#{name}") { raise 'không phải CMYK' unless @type == 2; @parts[i] } }
      def HexValue; '#%02X%02X%02X' % @parts; end
      def CopyAssign(other); @type, @parts = other.Type, other.parts; end
    end

    class Fill < WIN32OLE
      attr_reader :color
      def Type; @color ? 1 : 0; end
      def UniformColor; @color; end
      def ApplyUniformFill(color); raise 'cần màu' unless color.is_a?(Color); @color = color; end
      def ApplyNoFill; @color = nil; end
    end

    class Outline < WIN32OLE
      def initialize; @width, @color = 0.2, Color.new(5, [0, 0, 0]); end
      def Type; @width.zero? ? 0 : 1; end
      def Width; @width; end
      def Width=(value); @width = value.to_f; end
      def Color; @color; end
      def SetNoOutline; @width = 0.0; end
    end

    class Story < WIN32OLE
      has Bold: 0, Italic: 0
      def initialize(shape, text, font, size); @shape, @text, @font, @size = shape, text, font, size; end
      def Text; @text; end
      def Text=(value); raise 'xuống dòng phải là \r' if value.include?("\n"); @text = value; @shape.measure; end
      def Font; @font; end
      def Font=(name); @font = name if FONTS.include?(name); @shape.measure; end
      def Size; @size; end
      def Size=(value); @size = value; @shape.measure; end
    end

    class Shape < WIN32OLE
      attr_reader :x, :y, :w, :h, :kids, :fill, :log, :story, :curve
      attr_accessor :layer, :parent, :dim
      has Name: '', Locked: false

      def initialize(layer, type, x, y, w, h)
        @layer, @type, @x, @y, @w, @h, @kids, @log = layer, type, x.to_f, y.to_f, w.to_f, h.to_f, [], []
        @id = layer.doc.next_id
        @fill, @outline = Fill.new, Outline.new
      end

      def self.text(layer, x, y, text, font, size, align)
        new(layer, 6, x, y, 0, 0).tap { |made| made.be_text(x, y, text, FONTS.include?(font) ? font : 'Arial', size, align) }
      end

      def be_text(x, y, text, font, size, align)
        @base, @align = [x, y], align
        @story = Story.new(self, text, font, size)
        measure
        @outline.SetNoOutline
        @fill.ApplyUniformFill(Color.new(2, [0, 0, 0, 100]))
      end

      # Chữ H cao 0,716 cỡ chữ; có chữ g, p, q, y thì thò xuống dưới chân chữ
      def measure
        lines = @story.Text.split("\r")
        high = @story.Size * MM_PT * 0.716
        below = @story.Text =~ /[gpqy]/ ? high * 0.3 : 0
        @w, @h = lines.map(&:size).max.to_i * high * 0.8, high + below + (lines.size - 1) * high * 1.6
        @x = @base[0] - { 1 => 0, 3 => @w / 2, 2 => @w }.fetch(@align)
        @y = @base[1] - below - (lines.size - 1) * high * 1.6
      end

      def doc; @layer.doc; end
      def mm; raise "đơn vị đang là #{doc.Unit}, không phải mm" unless doc.Unit == 3; end
      def touch; doc.Dirty = true; end
      def Type; @type; end
      def StaticID; @id; end
      def Layer; @layer; end
      def LeftX; mm; @x; end
      def BottomY; mm; @y; end
      def SizeWidth; mm; @w; end
      def SizeHeight; mm; @h; end
      def Fill; @fill; end
      def Outline; raise WIN32OLERuntimeError, 'nhóm không có viền' if @type == 7; @outline; end
      def Text; raise WIN32OLERuntimeError, 'không phải chữ' unless @story; Bag.new(Story: @story); end
      def Shapes; List.new(@kids); end
      def Transparency; Dir_.new(self); end
      def Dimension; Bag.new(TextShape: Bag.new(Text: Bag.new(Story: Bag.new(Text: @dim)))); end
      def Style; StyleOf.new(self); end

      def SetBoundingBox(x, y, w, h, keep, point)
        mm
        raise 'sai tham số' unless keep == false && point == 5

        shift(x - @x, y - @y)
        @w, @h = w.to_f, h.to_f
        touch
      end

      def shift(dx, dy)
        @x += dx
        @y += dy
        @base = [@base[0] + dx, @base[1] + dy] if @base
        @kids.each { |kid| kid.shift(dx, dy) }
      end

      def Move(dx, dy); mm; shift(dx, dy); touch; end
      def Rotate(angle); @log << [:xoay, angle]; touch; end
      def Flip(way); raise unless [1, 2].include?(way); @log << [:lat, way]; end
      def Delete; home.delete(self); touch; end
      def home; @parent ? @parent.kids : @layer.shapes; end
      def ConvertToCurves; @type = 3; @story = nil; touch; end
      def OrderToFront; home.push(home.delete(self)); end
      def OrderToBack; home.unshift(home.delete(self)); end
      def OrderBackOf(other); home.delete(self); home.insert(home.index(other), self); end
      def MoveToLayer(layer); home.delete(self); @layer = layer; layer.shapes << self; end
      def DisplayCurve; CurveOf.new([[@x, @y, @w, @h]]); end

      def Duplicate(dx, dy)
        copy = Shape.new(@layer, @type, @x + dx, @y + dy, @w, @h)
        copy.instance_variable_set(:@fill, @fill)
        copy.be_text(@base[0] + dx, @base[1] + dy, @story.Text, @story.Font, @story.Size, @align) if @story
        @layer.shapes << copy
        copy
      end

      def UngroupEx
        raise WIN32OLERuntimeError, 'không phải nhóm' unless @type == 7

        home.delete(self)
        @kids.each { |kid| kid.parent = nil }
        @layer.shapes.concat(@kids)
        ShapeRange.new(@kids)
      end

      def meets?(other)
        @x < other.x + other.w && other.x < @x + @w && @y < other.y + other.h && other.y < @y + @h
      end

      def result(target, box)
        [self, target].each { |one| one.home.delete(one) }
        Shape.new(target.layer, 3, *box).tap { |made| target.layer.shapes << made }
      end

      def Weld(target, source, keep)
        raise unless [source, keep] == [false, false]
        left, bottom = [@x, target.x].min, [@y, target.y].min
        result(target, [left, bottom, [@x + @w, target.x + target.w].max - left, [@y + @h, target.y + target.h].max - bottom])
      end

      def Trim(target, _source, _keep); result(target, [target.x, target.y, target.w, target.h]) if meets?(target); end

      def Intersect(target, _source, _keep)
        return unless meets?(target)
        left, bottom = [@x, target.x].max, [@y, target.y].max
        result(target, [left, bottom, [@x + @w, target.x + target.w].min - left, [@y + @h, target.y + target.h].min - bottom])
      end
    end

    class Dir_ < WIN32OLE
      def initialize(shape); @shape = shape; end
      def ApplyUniformTransparency(percent); raise unless percent.is_a?(Integer); @shape.log << [:trong, percent]; end
    end

    class StyleOf < WIN32OLE
      def initialize(shape); @shape = shape; end
      def StringAssign(text); JSON.parse(text); @shape.dim = @shape.dim.to_s[/\A\d+/]; end
    end

    class ShapeRange < List
      def initialize(all = []); super(all.dup); end
      def Add(shape); @all << shape; end

      def Group
        layer = @all.first.layer
        left, bottom = @all.map(&:x).min, @all.map(&:y).min
        made = Shape.new(layer, 7, left, bottom, @all.map { |one| one.x + one.w }.max - left, @all.map { |one| one.y + one.h }.max - bottom)
        @all.each { |one| one.home.delete(one); one.parent = made; made.kids << one }
        layer.shapes << made
        made
      end
    end

    class CurveOf < WIN32OLE
      attr_reader :boxes, :paths
      def initialize(boxes = []); @boxes, @paths = boxes, []; end
      def CreateSubPath(x, y); @paths << (path = SubPath.new(x, y)); path; end
      def Nodes; Bag.new(Count: @boxes.size * 4 + @paths.sum { |one| one.points.size }); end

      def box
        points = @paths.flat_map(&:points)
        return @boxes[0] if points.empty?

        xs, ys = points.transpose
        [xs.min, ys.min, xs.max - xs.min, ys.max - ys.min]
      end

      def Contour(offset, way)
        raise 'khoảng cách phải dương' unless offset.positive?

        by = way == 1 ? offset : -offset
        x, y, w, h = @boxes[0]
        w + by * 2 > 0 && h + by * 2 > 0 ? CurveOf.new([[x - by, y - by, w + by * 2, h + by * 2]]) : nil
      end
    end

    class SubPath < WIN32OLE
      attr_reader :points, :kinds
      has Closed: false
      def initialize(x, y); @points, @kinds = [[x, y]], []; end
      def AppendLineSegment(x, y); @points << [x, y]; @kinds << :line; end
      # Hai điểm lái đứng sau điểm cuối
      def AppendCurveSegment2(x, y, x1, y1, x2, y2); @points << [x, y]; @kinds << [[x1, y1], [x2, y2]]; end
    end

    class Layer < WIN32OLE
      attr_reader :doc, :shapes, :page
      has Name: '', Editable: true, Visible: true, IsSpecialLayer: false

      def initialize(page, name); @page, @doc, @shapes = page, page.doc, []; self.Name = name; end
      def Shapes; List.new(@shapes); end
      def Activate; @page.active = self; end

      def put(shape)
        raise WIN32OLERuntimeError, 'lớp khoá' unless self.Editable
        raise "đơn vị đang là #{doc.Unit}" unless doc.Unit == 3

        @shapes << shape
        doc.Dirty = true
        shape
      end

      def CreateRectangle2(x, y, w, h, a, b, c, d); put(Shape.new(self, 1, x, y, w, h)).tap { |made| made.log << [:bo, a] if [a, b, c, d].any?(&:positive?) }; end
      def CreateEllipse2(cx, cy, rx, ry); put(Shape.new(self, 2, cx - rx, cy - ry, rx * 2, ry * 2)); end
      def CreateCurve(curve); put(Shape.new(self, 3, *curve.box)).tap { |made| made.instance_variable_set(:@curve, curve) }; end

      def CreateArtisticText(x, y, text, _language, _charset, font, size, bold, italic, underline, align)
        raise WIN32OLERuntimeError, 'cỡ chữ quá lớn' if size > 3000
        raise 'xuống dòng phải là \r' if text.include?("\n")
        raise 'sai kiểu' unless [bold, italic].all? { |one| [0, -1].include?(one) } && underline.zero?

        put(Shape.text(self, x, y, text, font, size, align))
      end

      def CreateLinearDimension(type, one, two, _outside, tx, ty, _a, _b, _c, _precision, _units, _d, _e, _f, _before, _after, _width, _arrow, _color, _font, _size, _ink)
        a, b = one.PositionX, two.PositionX
        c, d = one.PositionY, two.PositionY
        long = { 0 => (a - b).abs, 1 => (c - d).abs, 2 => Math.hypot(a - b, c - d) }.fetch(type)
        put(Shape.new(self, 14, [a, b, tx].min, [c, d, ty].min, [a, b, tx].max - [a, b, tx].min, [c, d, ty].max - [c, d, ty].min)).tap { |made| made.dim = "#{long.round}.00 mm" }
      end

      def Import(path, filter, _options)
        raise WIN32OLERuntimeError, 'không thấy file' unless File.file?(path.tr('\\', '/')) && filter.zero?

        doc.selected = File.read(path.tr('\\', '/')).include?('hai') ? [put(Shape.new(self, 3, 0, 0, 40, 20)), put(Shape.new(self, 3, 50, 0, 50, 20))] : [put(Shape.new(self, 3, 0, 0, 100, 20))]
      end
    end

    # Từ trang 2, gốc toạ độ của Corel không nằm ở góc trang
    class Page < WIN32OLE
      attr_reader :doc, :layers
      attr_accessor :active
      has Name: ''

      def initialize(doc, number)
        @doc, @w, @h = doc, 210.0, 297.0
        @left = number > 1 ? 1000.0 : 0.0
        self.Name = "Page #{number}"
        guides = Layer.new(self, 'Guides')
        guides.IsSpecialLayer = true
        @layers = [guides, Layer.new(self, 'Layer 1')]
        @active = @layers.last
      end

      def Index; @doc.pages.index(self) + 1; end
      def SizeWidth; @w; end
      def SizeHeight; @h; end
      def SetSize(w, h); @w, @h = w.to_f, h.to_f; end
      def LeftX; raise "đơn vị #{@doc.Unit}" unless @doc.Unit == 3; @left; end
      def BottomY; @left / 2; end
      def BoundingBox; Rect.new(@left, @left / 2, @w, @h); end
      def Layers; List.new(@layers); end
      def ActiveLayer; @active; end
      def CreateLayer(name); @layers << (made = Layer.new(self, name)); made; end
      def Activate; @doc.front = self; end
      def Shapes; PageShapes.new(@layers.flat_map(&:shapes)); end
    end

    class Rect < WIN32OLE
      attr_reader :box
      def initialize(*box); @box = box; end
    end

    class PageShapes < List
      # Bản này không tìm ra hình có tên
      def FindShape(name, type, id, inside)
        raise unless name == '' && type.zero? && inside == true

        look = ->(list) { list.flat_map { |one| [one] + look.(one.kids) } }
        look.(@all).find { |one| one.StaticID == id && one.Name == '' }
      end
    end

    class Filter < WIN32OLE
      attr_reader :set
      def initialize(work); @set, @work = {}, work; end
      %w[Units EmbedImages EmbedJavaScript TextAsCurves].each { |name| define_method("#{name}=") { |value| @set[name] = value } }
      def Finish; @work.call(@set); end
    end

    class Document < WIN32OLE
      attr_reader :pages, :app, :undo, :depth
      attr_accessor :front, :selected
      has Dirty: false, Unit: 1, FullFileName: '', PDFSettings: -> { Bag.new(PublishRange: 2, TextAsCurves: false) }

      def initialize(app, path)
        @app, @pages, @undo, @depth, @selected, @id = app, [], 0, 0, [], 0
        @pages << Page.new(self, 1)
        @front = @pages[0]
        self.FullFileName = path if path
        @blank = "Untitled-#{app.docs.size + 1}"
      end

      def next_id; @id += 1; end
      def Name; self.FullFileName.empty? ? @blank : self.FullFileName.split('\\').last; end
      def Pages; List.new(@pages); end
      def ActivePage; @front; end
      def Activate; @app.front = self; end
      def SelectionRange; ShapeRange.new(@selected); end
      def ClearSelection; @selected = []; end
      def CreateCurve; CurveOf.new; end
      def CreateFreeSnapPoint(x, y); Bag.new(PositionX: x, PositionY: y); end
      def AddPages(count); count.times { @pages << Page.new(self, @pages.size + 1) }; @pages.last; end
      def BeginCommandGroup(name); raise unless name.is_a?(String); @depth += 1; end
      def EndCommandGroup; @depth -= 1; @undo += 1; end
      def write(path, text); raise 'đường dẫn phải kiểu Windows' if path.include?('/'); File.binwrite(path.tr('\\', '/'), text); end
      def Save; write(self.FullFileName, "cdr #{@pages.sum { |page| page.Shapes.Count }}"); self.Dirty = false; end

      def SaveAs(path, how)
        write(path, "cdr bản #{how.Version}")
        self.FullFileName = path
        self.Dirty = false
      end

      # Bản 1: ExportBitmap không ra tệp (VGD_GIA_ANH=0). Xuất xong đơn vị nhảy về inch
      def ExportBitmap(path, filter, range, type, w, h, _x, _y, _smooth, _dither, _clear, _profile, _layers, _press, _palette, area)
        raise 'thiếu vùng xuất' unless area.is_a?(Rect) && range == 1 && type == 4 && [802, 774].include?(filter)

        Filter.new(lambda do |_|
          self.Unit = 1
          self.Dirty = true
          write(path, CorelDraw.png(w, h, area.box)) unless ENV['VGD_GIA_ANH'] == '0'
        end)
      end

      def Export(path, filter, _range, how, _palette)
        raise 'thiếu vùng xuất' unless how.ExportArea.is_a?(Rect) && filter == 802

        write(path, CorelDraw.png(how.SizeX, how.SizeY, how.ExportArea.box))
      end

      def ExportEx(path, filter, range, how, _palette)
        raise 'thiếu vùng xuất' unless how.ExportArea.is_a?(Rect) && range == 1

        Filter.new(->(set) { write(path, JSON.generate('loc' => filter, 'dat' => set)) })
      end

      def PublishToPDF(path); write(path, JSON.generate('trang' => self.PDFSettings.PublishRange, 'net' => self.PDFSettings.TextAsCurves, 'dang_xem' => @front.Index)); end
    end

    def self.png(w, h, box)
      part = ->(name, data) { [data.bytesize].pack('N') + name + data + [Zlib.crc32(name + data)].pack('N') }
      "\x89PNG\r\n\x1a\n".b + part['IHDR', [w, h, 8, 0, 0, 0, 0].pack('NNCCCCC')] + part['tEXt', "vung\0#{box.join(" ")};".b] + part['IDAT', Zlib::Deflate.deflate("\0#{"\xff" * w}".b * h)] + part['IEND', '']
    end

    class App < WIN32OLE
      attr_reader :docs
      attr_accessor :front
      has Visible: false, Version: '25.2.0.72'

      def initialize(paths)
        @docs = []
        paths.each { |path| @docs << Document.new(self, path) }
        @front = @docs.last
      end

      def Documents; WIN32OLE.busy!; List.new(@docs); end
      def ActiveDocument; @front; end
      def CreateDocument; @docs << (@front = Document.new(self, nil)); @front; end
      def OpenDocument(path); raise unless path.include?('\\'); @docs << (@front = Document.new(self, path)); @front; end
      def CreateRGBColor(*parts); Color.new(5, parts); end
      def CreateCMYKColor(*parts); Color.new(2, parts); end
      def ArrowHeads; List.new([Bag.new, Bag.new]); end
      def CreateRect(*box); Rect.new(*box); end
      def CreateShapeRange; ShapeRange.new; end
      def CreateStructSaveAsOptions; Bag.new(Overwrite: false, Version: 0); end
      def CreateStructImportOptions; Bag.new; end
      def CreateStructPaletteOptions; Bag.new; end
      def CreateStructExportOptions; Bag.new(**%i[ImageType SizeX SizeY ResolutionX ResolutionY AntiAliasingType MaintainAspect Overwrite ExportArea].to_h { |name| [name, nil] }); end
      def FontList; Bag.new(Count: FONTS.size).tap { |list| list.define_singleton_method(:Item) { |i| FONTS[i - 1] } }; end
    end
  end

  MORE = { 'CorelDRAW.Application' => CorelDraw::App }
  class << self
    alias office_app app
    def app(id, start = false)
      kind = MORE[id] or return (KINDS.key?(id) ? office_app(id, start) : nil)
      files = ENV['VGD_GIA_FILE'].to_s.split('|').map { |path| path.tr('/', '\\') }
      return @app if @app
      return if files.empty? && !start

      @app = kind.new(files)
    end
  end
end
