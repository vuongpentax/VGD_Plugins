# encoding: UTF-8
require File.join(__dir__, 'chung.rb')

module VGD
  module OfficeLink
    # CorelDRAW đang mở, qua COM. Cách gọi vài lệnh học từ hai dự án MIT CorelX và coreldraw_mcp, xem GIAY_PHEP.txt.
    # Ra ngoài mọi số là mm, gốc ở góc dưới bên trái trang, y hướng lên. Trong Corel trang 2 trở đi có toạ độ riêng, nên luôn cộng trừ góc của trang.
    class Corel < Drawing
      ID = 'CorelDRAW.Application'.freeze
      EXE = 'CorelDRW.exe'.freeze
      NUMBERS = (14..40).freeze
      KIND = '.cdr'.freeze
      MM = 3
      ALIGN = { 'left' => 1, 'right' => 2, 'center' => 3 }.freeze
      KINDS = { 1 => 'chữ nhật', 2 => 'elip', 3 => 'đường', 4 => 'đa giác', 5 => 'ảnh', 6 => 'chữ', 7 => 'nhóm', 9 => 'đường gióng', 10 => 'blend', 11 => 'khối nổi', 13 => 'viền contour', 14 => 'kích thước',
                16 => 'bóng đổ', 19 => 'đường nối', 20 => 'mesh', 23 => 'symbol', 27 => 'EPS' }.freeze
      TEXT = 6
      GROUP = 7
      # Tên bộ lọc trong Corel => số, phòng khi không đọc được danh sách tên của bản đang cài
      FILTERS = { '.png' => ['cdrPNG', 802], '.jpg' => ['cdrJPEG', 774], '.jpeg' => ['cdrJPEG', 774], '.svg' => ['cdrSVG', 1345], '.ai' => ['cdrAI', 1305], '.eps' => ['cdrEPS', 1289], '.dxf' => ['cdrDXF', 1296] }.freeze
      # Corel nhận cỡ chữ tối đa 3000 pt; lớn hơn thì kéo to cả chữ
      TOP_SIZE = 2900.0
      MOST = 150

      def label
        'CorelDRAW'
      end

      private

      def run(name, args)
        case name
        when 'app_open' then opened(args['duong_dan'])
        when 'app_path' then { 'tep' => full(doc = file(args, true)).tr('\\', '/'), 'chua_luu' => doc.Dirty == true }
        when 'app_save' then saved(file(args, true), args)
        when 'corel_info' then looking(args) { |doc| info(doc).merge(args['font'].to_s.empty? ? {} : { 'font' => fonts(args['font']) }) }
        when 'corel_read' then looking(args) { |doc| read(doc, args) }
        when 'corel_view' then looking(args) { |doc| view(doc, args) }
        when 'corel_edit' then change(args)
        end
      end

      def files
        @app.Documents.items
      end

      def active
        @app.ActiveDocument
      end

      def full(doc)
        doc.FullFileName.to_s
      end

      def state(doc)
        { 'tep' => saved?(doc) ? full(doc).tr('\\', '/') : "#{title(doc)} (chưa lưu lần nào)", 'chua_luu' => doc.Dirty == true, 'dang_mo' => (files.map { |one| title(one) } if files.size > 1) }.compact
      end

      # Tính bằng mm, xong trả lại đơn vị cũ. Corel có bản tự đổi đơn vị của file sau khi xuất ảnh
      def in_mm(doc)
        before = doc.Unit
        doc.Unit = MM
        yield
      ensure
        doc.Unit = before if before
      end

      # Chỉ xem: file đang sạch thì trả lại là sạch
      def looking(args)
        doc = file(args, false)
        clean = doc.Dirty == false
        in_mm(doc) { yield doc }
      ensure
        doc.Dirty = false if clean && doc && doc.Dirty == true
      end

      def opened(path)
        if path.to_s.empty? then doc = @app.CreateDocument
        else
          doc = files.find { |one| plain(full(one)) == plain(path) } || @app.OpenDocument(windows_path(path))
          doc.Activate
        end
        in_mm(doc) { info(doc) }
      end

      # ---- xem

      def fonts(words)
        wanted = plain(words)
        found = @app.FontList.items.map(&:to_s).select { |name| plain(name).include?(wanted) }
        found.empty? ? "không có font nào tên có \"#{words}\"" : found.first(60)
      end

      def info(doc)
        page = doc.ActivePage
        chosen = doc.SelectionRange.items
        state(doc).merge('ban' => "CorelDRAW #{@app.Version}", 'trang_dang_xem' => page.Index, 'trang' => doc.Pages.items.first(30).map { |one| "#{one.Index} #{one.Name}: #{round(one.SizeWidth)} x #{round(one.SizeHeight)}" },
                         'lop' => layers(page).map { |one| "#{one.Name}: #{one.Shapes.Count} hình#{', khoá' unless yes?(one.Editable)}#{', ẩn' unless yes?(one.Visible)}" }, 'dang_chon' => (chosen.first(20).map { |one| line(page, one) } if chosen.any?)).compact
      end

      # Không kể lớp riêng của Corel: đường gióng, lưới, mặt bàn
      def layers(page)
        page.Layers.items.reject do |one|
          yes?(one.IsSpecialLayer)
        rescue WIN32OLERuntimeError
          false
        end
      end

      def yes?(value)
        value == true || value == TRUE
      end

      def page_of(doc, number)
        return doc.ActivePage unless number
        raise No, "file chỉ có #{doc.Pages.Count} trang." unless number.to_i.between?(1, doc.Pages.Count)

        doc.Pages.Item(number.to_i)
      end

      def read(doc, args)
        page = page_of(doc, args['trang'])
        if args['hinh'].to_a.any?
          shapes = args['hinh'].map { |key| find(page, key) }
          inside = shapes.size == 1 && shapes[0].Type == GROUP ? shapes[0].Shapes.items : []
          return { 'hinh' => (shapes + inside).first(MOST).map { |one| line(page, one) } }
        end
        chosen = args['lop'].to_s.empty? ? layers(page) : [layer_of(page, args['lop'], false)]
        shapes = chosen.flat_map { |one| one.Shapes.items }
        shapes = matching(shapes, args['tim']) unless args['tim'].to_s.empty?
        from = [args['tu'].to_i, 1].max
        part = shapes[from - 1, MOST].to_a
        rest = shapes.size - from + 1 - part.size
        { 'trang' => page.Index, 'kho' => [round(page.SizeWidth), round(page.SizeHeight)], 'so_hinh' => shapes.size, 'hinh' => part.map { |one| line(page, one) }, 'con_lai' => ("còn #{rest} hình, đọc tiếp với tu: #{from + part.size}" if rest.positive?) }.compact
      end

      # Tìm theo tên hoặc chữ, vào cả trong nhóm
      def matching(shapes, words)
        wanted = plain(words)
        deep(shapes).select { |one| plain(one.Name).include?(wanted) || (one.Type == TEXT && plain(words_in(one)).include?(wanted)) }
      end

      def deep(shapes, level = 0)
        shapes.flat_map { |one| one.Type == GROUP && level < 8 ? [one] + deep(one.Shapes.items, level + 1) : [one] }
      end

      def words_in(shape)
        story = shape.Text.Story
        Fonts.from(story.Text, story.Font).delete("\x02").chomp("\r").tr("\r", "\n")
      end

      def box(page, shape)
        [shape.LeftX - page.LeftX, shape.BottomY - page.BottomY, shape.SizeWidth, shape.SizeHeight]
      end

      # Một dòng cho mỗi hình, để đỡ token
      def line(page, shape)
        type = shape.Type
        x, y, wide, high = box(page, shape).map { |one| round(one) }
        text = "#{shape.StaticID} #{KINDS.fetch(type, "loại #{type}")}"
        text += " \"#{shape.Name}\"" unless shape.Name.to_s.empty?
        text += " x #{x} y #{y} rộng #{wide} cao #{high}"
        if type == TEXT
          story = shape.Text.Story
          text += ", ghi \"#{words_in(shape)[0, 200]}\", font #{story.Font.to_s.empty? ? 'nhiều kiểu' : story.Font} #{round(story.Size)} pt"
        end
        text += ", #{shape.Shapes.Count} hình con" if type == GROUP
        text += ", khoá" if yes?(shape.Locked)
        text += ", lớp #{shape.Layer.Name}"
        text + look_of(shape, type)
      rescue WIN32OLERuntimeError => e
        "#{shape.StaticID} hình đọc không hết: #{tidy(e)}"
      end

      def look_of(shape, type)
        return '' if [GROUP, 5].include?(type)

        fill = case shape.Fill.Type
               when 0 then ''
               when 1 then ", màu #{color_text(shape.Fill.UniformColor)}"
               else ', màu chuyển hoặc hoa văn'
               end
        fill + (shape.Outline.Type == 0 ? '' : ", viền #{color_text(shape.Outline.Color)} #{round(shape.Outline.Width)}")
      rescue WIN32OLERuntimeError
        ''
      end

      # 2 là CMYK
      def color_text(color)
        color.Type == 2 ? "CMYK #{[color.CMYKCyan, color.CMYKMagenta, color.CMYKYellow, color.CMYKBlack].map { |one| round(one) }.join(',')}" : color.HexValue.to_s
      end

      def view(doc, args)
        page = page_of(doc, args['trang'])
        before = doc.ActivePage
        page.Activate
        area = page.BoundingBox
        wide, high = page.SizeWidth, page.SizeHeight
        if args['hinh'].to_a.any?
          left, bottom, right, top = around(page, args['hinh'].map { |key| find(page, key) })
          spare = [right - left, top - bottom].max * 0.05
          left, bottom, right, top = left - spare, bottom - spare, right + spare, top + spare
          wide, high = right - left, top - bottom
          area = @app.CreateRect(page.LeftX + left, page.BottomY + bottom, wide, high)
        end
        scale = 1400 / [wide, high].max
        { 'anh' => picture_of { |path| bitmap(doc, path, '.png', [(wide * scale).round, 1].max, [(high * scale).round, 1].max, area) }, 'kieu' => 'image/png' }
      ensure
        before.Activate if before
      end

      def around(page, shapes)
        boxes = shapes.map { |one| box(page, one) }
        [boxes.map { |b| b[0] }.min, boxes.map { |b| b[1] }.min, boxes.map { |b| b[0] + b[2] }.max, boxes.map { |b| b[1] + b[3] }.max]
      end

      # Không đưa vùng xuất thì Corel lấy khung bao của các hình rồi kéo giãn cho đủ cỡ ảnh. Có bản ExportBitmap không ra tệp, khi đó thử Export
      def bitmap(doc, path, kind, wide, high, area)
        filter = filter_of(kind)
        to = windows_path(path)
        attempts = [
          -> { doc.ExportBitmap(to, filter, 1, 4, wide, high, 96, 96, 1, false, false, true, false, 0, nil, area).Finish },
          lambda do
            how = @app.CreateStructExportOptions
            { ImageType: 4, SizeX: wide, SizeY: high, ResolutionX: 96, ResolutionY: 96, AntiAliasingType: 1, MaintainAspect: false, Overwrite: true, ExportArea: area }.each { |name, value| set(how, name, value) }
            doc.Export(to, filter, 1, how, @app.CreateStructPaletteOptions)
          end
        ]
        why = nil
        attempts.each do |work|
          work.call
          return if File.size?(path)
        rescue WIN32OLERuntimeError => e
          why = tidy(e)
        ensure
          doc.Unit = MM
        end
        raise No, "CorelDRAW không xuất được ảnh#{": #{why}" if why}."
      end

      # Bản cũ có thể chưa có thuộc tính này
      def set(object, name, value)
        object.public_send("#{name}=", value)
        true
      rescue WIN32OLERuntimeError
        false
      end

      # Hỏi đúng bản đang cài số nào ứng với tên bộ lọc
      def filter_of(kind)
        name, number = FILTERS.fetch(kind)
        @names ||= begin
          names = Module.new
          WIN32OLE.const_load(@app.object, names)
          names
        rescue StandardError
          Module.new
        end
        name = name.sub(/\A\w/, &:upcase)
        @names.const_defined?(name, false) ? @names.const_get(name) : number
      end

      # ---- lưu, xuất

      def saved(doc, args)
        path = args['duong_dan'].to_s
        kind = File.extname(path).downcase
        if path.empty? || plain(path) == plain(full(doc))
          raise No, 'file đang mở không phải .cdr. Ghi duong_dan là tên .cdr mới, hoặc đuôi muốn xuất.' unless full(doc).downcase.end_with?('.cdr')

          doc.Save
          return { 'da_luu' => full(doc).tr('\\', '/') }
        end
        if kind == '.cdr'
          how = @app.CreateStructSaveAsOptions
          how.Overwrite = true
          how.Version = args['doi_cu'].to_i if args['doi_cu']
          doc.SaveAs(windows_path(path), how)
          return { 'da_luu' => there(path), 'ban' => ("dạng CorelDRAW #{args['doi_cu'].to_i}" if args['doi_cu']), 'cua_so' => "cửa sổ giờ đang mở #{title(doc)}, file trước đó vẫn còn trên đĩa" }.compact
        end
        said = nil
        swapped(path) { |fresh| said = in_mm(doc) { exported(doc, fresh, kind, args) } }
        { 'da_luu' => there(path), 'chu' => (args['thanh_net'] == true ? 'chữ trong file xuất ra là nét' : 'chữ vẫn là chữ, máy mở file phải có font đó') }.merge(said)
      end

      def exported(doc, path, kind, args)
        before = doc.ActivePage
        page = page_of(doc, args['trang'])
        page.Activate
        curves = args['thanh_net'] == true
        case kind
        when '.pdf'
          how = doc.PDFSettings
          kept = { PublishRange: how.PublishRange, TextAsCurves: how.TextAsCurves }
          begin
            how.PublishRange = args['trang'] ? 1 : 0
            how.TextAsCurves = curves
            doc.PublishToPDF(windows_path(path))
          ensure
            kept.each { |name, value| set(how, name, value) }
          end
          { 'trang' => args['trang'] ? page.Index : "cả #{doc.Pages.Count} trang" }
        when '.png', '.jpg', '.jpeg'
          dpi = (args['dpi'] || 150).to_f
          scale = [dpi / 25.4, 10_000 / [page.SizeWidth, page.SizeHeight].max].min
          size = [page.SizeWidth, page.SizeHeight].map { |one| [(one * scale).round, 1].max }
          bitmap(doc, path, kind, *size, page.BoundingBox)
          { 'trang' => page.Index, 'diem_anh' => size.join(' x '), 'dpi' => (scale * 25.4).round, 'chu' => nil }.compact
        else
          vector(doc, path, kind, page, curves)
          { 'trang' => page.Index }
        end
      ensure
        before.Activate if before
      end

      def vector(doc, path, kind, page, curves)
        how = @app.CreateStructExportOptions
        set(how, :ExportArea, page.BoundingBox)
        filter = doc.ExportEx(windows_path(path), filter_of(kind), 1, how, nil)
        kept = set(filter, :TextAsCurves, curves)
        { '.svg' => { Units: 1, EmbedImages: true, EmbedJavaScript: false }, '.dxf' => { Units: MM } }.fetch(kind, {}).each { |name, value| set(filter, name, value) }
        filter.Finish
        raise No, "bản CorelDRAW này không cho chọn chữ thành nét khi xuất #{kind}. Tệp đã xuất với chữ còn là chữ; cần nét thì chép trang ra, thanh_net rồi xuất." if curves && !kept
      end

      # ---- sửa: cả lần gọi là một bước Ctrl+Z

      def change(args)
        doc = file(args, true)
        keep(doc)
        doc.Activate
        in_mm(doc) do
          @page = page_of(doc, args['trang'])
          @page.Activate
          @named = {}
          doc.BeginCommandGroup('VGD AI Chat')
          begin
            { 'tep' => title(doc), 'ket_qua' => steps(args['cac_viec']) { |one, _| work(doc, one) } }
          ensure
            doc.EndCommandGroup
          end
        end
      end

      def steps(list)
        super
      rescue Fonts::Missing => e
        raise No, e.message
      end

      # Mã số, hoặc tên. Tên đặt trong cùng lần gọi thì ưu tiên
      def find(page, key)
        key = key.to_s.strip
        return @named[key] if @named&.key?(key)

        if key =~ /\A\d+\z/
          found = page.Shapes.FindShape('', 0, key.to_i, true)
          # Có bản không tìm được hình có tên khi bỏ trống tên
          found = deep(page.Shapes.items).find { |one| one.StaticID == key.to_i } unless found.is_a?(Com) && found.StaticID == key.to_i
          return found if found
        end
        same = deep(page.Shapes.items).select { |one| one.Name == key }
        raise No, "trang #{page.Index} có #{same.size} hình tên \"#{key}\", dùng mã số." if same.size > 1

        same.first || raise(No, "không có hình #{key} ở trang #{page.Index}. Đọc lại bằng corel_read.")
      end

      def shapes_of(one, least = 1)
        list = one['hinh'].is_a?(Array) ? one['hinh'].map { |key| find(@page, key) } : []
        raise No, "cần hinh, ít nhất #{least} hình." if list.size < least

        shut = list.find { |shape| yes?(shape.Locked) }
        raise No, "hình #{shut.StaticID} đang khoá. Nhờ người dùng mở khoá." if shut

        list
      end

      # make: chưa có lớp đó thì tạo
      def layer_of(page, name, make = true)
        layer = if name.to_s.empty? then page.ActiveLayer
                else layers(page).find { |one| one.Name == name } || (make ? page.CreateLayer(name) : raise(No, "trang #{page.Index} không có lớp \"#{name}\"."))
                end
        raise No, "lớp #{layer.Name} đang khoá hoặc ẩn. Ghi lop là lớp khác, hoặc nhờ người dùng mở khoá." if make && !(yes?(layer.Editable) && yes?(layer.Visible))

        layer
      end

      def work(doc, one)
        case one['viec']
        when 'chu' then made(one, text(one))
        when 'khung' then made(one, rectangle(one))
        when 'elip' then made(one, layer_of(@page, one['lop']).CreateEllipse2(*at(number(one, 'x') + number(one, 'rong', 0) / 2, number(one, 'y') + (one['cao'] || one['rong']) / 2.0), one['rong'] / 2.0, (one['cao'] || one['rong']) / 2.0))
        when 'duong' then made(one, layer_of(@page, one['lop']).CreateCurve(curve(doc, Paths.read(one['duong']))))
        when 'nhap' then made(one, import(doc, one))
        when 'dim' then dimension(doc, one)
        when 'sua_chu' then rewrite(one)
        when 'dat' then each_shape(one) { |shape| place(shape, one) }
        when 'doi' then each_shape(one) { |shape| shape.Move(one['dx'].to_f, one['dy'].to_f) }
        when 'xoay' then each_shape(one) { |shape| shape.Rotate(number(one, 'goc')) }
        when 'lat' then each_shape(one) { |shape| shape.Flip({ 'ngang' => 1, 'doc' => 2 }.fetch(one['gia_tri']) { raise No, 'gia_tri là ngang hoặc doc.' }) }
        when 'kieu' then each_shape(one) { |shape| look(shape, one) }
        when 'chep' then duplicate(one)
        when 'xoa' then shapes_of(one).each(&:Delete) && 'xong'
        when 'nhom' then made(one, range(shapes_of(one, 2)).Group)
        when 'bo_nhom' then "các hình: #{shapes_of(one).flat_map { |shape| shape.UngroupEx.items.map(&:StaticID) }.join(', ')}"
        when 'han', 'tru', 'giao' then made(one, joined(one))
        when 'vien_ngoai' then around_line(one)
        when 'thanh_net' then each_shape(one, &:ConvertToCurves)
        when 'thu_tu' then each_shape(one) { |shape| shape.public_send({ 'tren' => :OrderToFront, 'duoi' => :OrderToBack }.fetch(one['gia_tri']) { raise No, 'gia_tri là tren hoặc duoi.' }) }
        when 'doi_ten' then rename(one)
        when 'doi_lop' then need(one, 'lop') && each_shape(one) { |shape| shape.MoveToLayer(layer_of(@page, one['lop'])) }
        when 'trang_moi' then new_page(doc, one)
        when 'kho_trang' then @page.SetSize(number(one, 'rong', 0), number(one, 'cao', 0)) && "trang #{@page.Index}: #{round(@page.SizeWidth)} x #{round(@page.SizeHeight)}"
        else raise No, "không có việc #{one['viec']}."
        end
      end

      def rename(one)
        need(one, 'ten')
        shape = shapes_of(one).first
        shape.Name = one['ten']
        "#{shape.StaticID}: #{one['ten']}"
      end

      def at(x, y)
        [@page.LeftX + x, @page.BottomY + y]
      end

      def each_shape(one)
        shapes = shapes_of(one)
        shapes.each { |shape| yield shape }
        shapes.size > 6 ? "#{shapes.size} hình" : shapes.map { |shape| spot(shape) }.join('; ')
      end

      def spot(shape)
        x, y, wide, high = box(@page, shape).map { |value| round(value) }
        "#{shape.StaticID}: x #{x} y #{y} rộng #{wide} cao #{high}"
      end

      # Hình vừa vẽ: đặt tên, tô màu, báo mã và chỗ nằm
      def made(one, shape)
        raise No, 'CorelDRAW không tạo ra hình nào.' unless shape.is_a?(Com)

        unless one['ten'].to_s.empty?
          shape.Name = one['ten']
          @named[one['ten']] = shape
        end
        look(shape, one)
        spot(shape)
      end

      def look(shape, one)
        if one['mau']
          color = paint(one['mau'])
          color ? shape.Fill.ApplyUniformFill(ink(color)) : shape.Fill.ApplyNoFill
          shape.Outline.SetNoOutline if color && !one['vien'] && %w[chu khung elip duong].include?(one['viec'])
        end
        if one['vien']
          color = paint(one['vien'])
          if color
            shape.Outline.Width = number(one, 'day_vien', 0) if one['day_vien']
            shape.Outline.Width = 0.2 if shape.Outline.Type == 0 || shape.Outline.Width.to_f.zero?
            shape.Outline.Color.CopyAssign(ink(color))
          else shape.Outline.SetNoOutline
          end
        elsif one['day_vien'] then shape.Outline.Width = number(one, 'day_vien', 0)
        end
        shape.Transparency.ApplyUniformTransparency(one['trong_suot'].to_i) if one['trong_suot']
      end

      def ink(color)
        color[0] == :rgb ? @app.CreateRGBColor(*color[1..-1]) : @app.CreateCMYKColor(*color[1..-1])
      end

      def rectangle(one)
        corner = one['bo'].to_f
        layer_of(@page, one['lop']).CreateRectangle2(*at(number(one, 'x'), number(one, 'y')), number(one, 'rong', 0), number(one, 'cao', 0), corner, corner, corner, corner)
      end

      def curve(doc, lines)
        made = doc.CreateCurve
        lines.each do |one|
          path = made.CreateSubPath(*at(*one.start))
          one.steps.each { |n| n.size == 2 ? path.AppendLineSegment(*at(*n)) : path.AppendCurveSegment2(*at(n[4], n[5]), *at(n[0], n[1]), *at(n[2], n[3])) }
          path.Closed = true if one.closed
        end
        made
      end

      # y là chân chữ, x theo canh
      def text(one)
        need(one, 'chu')
        font = one['font'].to_s
        layer = layer_of(@page, one['lop'])
        words = Fonts.to(one['chu'].gsub(/\r\n?/, "\n").tr("\n", "\r"), font)
        x, y = at(number(one, 'x'), number(one, 'y'))
        put = ->(chars, size) { layer.CreateArtisticText(x, y, chars, 0, 0, font, size, one['dam'] ? -1 : 0, one['nghieng'] ? -1 : 0, 0, ALIGN.fetch(one['canh'] || 'left') { raise No, 'canh là left, center, right.' }) }
        size = one['co_chu'] ? number(one, 'co_chu', 0) : 24.0
        size = size_for(one, put) if one['cao_hoa']
        shape = put.call(words, [size, TOP_SIZE].min)
        has_font(shape, font)
        stretch(shape, y, size / TOP_SIZE, one['canh'], x) if size > TOP_SIZE
        shape
      end

      # Đo chữ H để biết cỡ nào thì chữ hoa cao đúng chừng đó mm
      def size_for(one, put)
        probe = put.call('H', 1000.0)
        has_font(probe, one['font'].to_s)
        high = probe.SizeHeight
        probe.Delete
        raise No, "không đo được chiều cao chữ của font #{one['font']}, dùng co_chu." unless high.positive?

        number(one, 'cao_hoa', 0) / high * 1000
      end

      def has_font(shape, font)
        used = shape.Text.Story.Font.to_s
        return if font.empty? || plain(used) == plain(font)

        shape.Delete
        raise No, "máy này không có font \"#{font}\" (CorelDRAW dùng thay bằng #{used}). Hỏi người dùng font khác, đừng tự thay."
      end

      def stretch(shape, base, ratio, align, x)
        below = shape.BottomY - base
        wide, high = shape.SizeWidth * ratio, shape.SizeHeight * ratio
        left = { 'center' => x - wide / 2, 'right' => x - wide }.fetch(align, x)
        shape.SetBoundingBox(left, base + below * ratio, wide, high, false, 5)
      end

      def rewrite(one)
        each_shape(one) do |shape|
          raise No, "hình #{shape.StaticID} không phải chữ." unless shape.Type == TEXT

          story = shape.Text.Story
          old = story.Font.to_s
          # Đổi font mà không đổi chữ thì chữ cũ phải sang mã của font mới
          words = one['chu'] || (words_in(shape) if one['font'] && Fonts.kind(old) != Fonts.kind(one['font']))
          font = one['font'].to_s.empty? ? old : one['font']
          ready = Fonts.to(words.gsub(/\r\n?/, "\n").tr("\n", "\r"), font) if words
          if one['font']
            story.Font = font
            unless plain(story.Font) == plain(font)
              story.Font = old
              raise No, "máy này không có font \"#{font}\". Hỏi người dùng font khác, đừng tự thay."
            end
          end
          story.Text = ready if ready
          story.Size = number(one, 'co_chu', 0) if one['co_chu']
          story.Bold = one['dam'] ? -1 : 0 unless one['dam'].nil?
          story.Italic = one['nghieng'] ? -1 : 0 unless one['nghieng'].nil?
          look(shape, one)
        end
      end

      # Chỉ cho rong hoặc cao thì giữ tỷ lệ. canh: x là mép trái, giữa, hay mép phải
      def place(shape, one)
        x, y, wide, high = box(@page, shape)
        ratio = wide / high if high.positive?
        new_wide = one['rong'] ? number(one, 'rong', 0) : (one['cao'] && ratio ? one['cao'] * ratio : wide)
        new_high = one['cao'] ? number(one, 'cao', 0) : (one['rong'] && wide.positive? ? one['rong'] * high / wide : high)
        x = one['x'] - { 'center' => new_wide / 2, 'right' => new_wide }.fetch(one['canh'], 0) if one['x']
        y = one['y'] if one['y']
        shape.SetBoundingBox(*at(x, y), new_wide, new_high, false, 5)
      end

      def duplicate(one)
        times = [one['so'].to_i, 1].max
        raise No, 'mỗi lần chép tối đa 200 bản.' if times > 200

        copies = shapes_of(one).flat_map { |shape| (1..times).map { |i| shape.Duplicate(one['dx'].to_f * i, one['dy'].to_f * i) } }
        @named[one['ten']] = copies.first if copies.size == 1 && !one['ten'].to_s.empty? && (copies.first.Name = one['ten'])
        copies.size > 12 ? "#{copies.size} bản" : "bản mới: #{copies.map { |shape| spot(shape) }.join('; ')}"
      end

      def range(shapes)
        found = @app.CreateShapeRange
        shapes.each { |shape| found.Add(shape) }
        found
      end

      # han: thành một hình. tru: hình đầu bị các hình sau cắt. giao: phần chung
      def joined(one)
        shapes = shapes_of(one, 2)
        raise No, 'chữ đem hàn, cắt là thành nét, không sửa chữ được nữa. Người dùng đồng ý thì thanh_net trước.' if shapes.any? { |shape| shape.Type == TEXT }

        shapes[1..-1].inject(shapes.first) do |done, other|
          result = { 'han' => -> { other.Weld(done, false, false) }, 'tru' => -> { other.Trim(done, false, false) }, 'giao' => -> { other.Intersect(done, false, false) } }[one['viec']].call
          raise No, 'các hình không chạm nhau nên không ra hình nào.' unless result.is_a?(Com)

          result
        end
      end

      # Đường chạy quanh hình, cách ra chừng đó mm; số âm là vào trong. Hình gốc giữ nguyên, đường mới nằm dưới nó
      def around_line(one)
        gap = number(one, 'cach')
        raise No, 'cach phải khác 0.' if gap.zero?

        shapes_of(one).map do |shape|
          raise No, "hình #{shape.StaticID} là #{KINDS.fetch(shape.Type, 'loại khác')}, vien_ngoai chỉ làm với một hình hay một dòng chữ. Bỏ nhóm hoặc hàn lại trước." if [GROUP, 5, 14].include?(shape.Type)

          path = shape.DisplayCurve.Contour(gap.abs, gap.positive? ? 1 : 0)
          raise No, "cách #{gap} mm thì hình #{shape.StaticID} không còn đường nào." unless path.is_a?(Com) && path.Nodes.Count.positive?

          line = shape.Layer.CreateCurve(path)
          line.OrderBackOf(shape) if gap.positive?
          made(one.merge('viec' => 'duong'), line)
        end.join('; ')
      end

      def import(doc, one)
        need(one, 'duong_dan')
        doc.ClearSelection
        layer = layer_of(@page, one['lop'])
        layer.Activate
        layer.Import(windows_path(one['duong_dan']), 0, @app.CreateStructImportOptions)
        chosen = doc.SelectionRange
        raise No, 'không nhập được file này.' if chosen.Count.zero?

        shape = chosen.Count > 1 ? chosen.Group : chosen.Item(1)
        place(shape, one) if %w[x y rong cao].any? { |name| one[name] }
        shape
      end

      # Kích thước của chính Corel, số đo tự chạy theo hình. cach: đường kích thước cách ra bao nhiêu (ngang: lên trên; doc: sang phải), số âm là chiều ngược lại
      def dimension(doc, one)
        x1, y1, x2, y2 = %w[x y x2 y2].map { |name| number(one, name) }
        type = { 'ngang' => 0, 'doc' => 1, 'xien' => 2 }.fetch(one['gia_tri'] || 'ngang') { raise No, 'gia_tri là ngang, doc hoặc xien.' }
        big = [@page.SizeWidth, @page.SizeHeight].max
        high = (one['cao_hoa'] || big / 110).to_f
        gap = (one['cach'] || big / 30).to_f
        middle = [(x1 + x2) / 2, (y1 + y2) / 2]
        spot = case type
               when 0 then [middle[0], (gap.negative? ? [y1, y2].min : [y1, y2].max) + gap]
               when 1 then [(gap.negative? ? [x1, x2].min : [x1, x2].max) + gap, middle[1]]
               else long = Math.hypot(x2 - x1, y2 - y1)
                    long.zero? ? middle : [middle[0] - (y2 - y1) / long * gap, middle[1] + (x2 - x1) / long * gap]
               end
        ink = ink(paint(one['mau'] || '#000000') || [:rgb, 0, 0, 0])
        ends = [doc.CreateFreeSnapPoint(*at(x1, y1)), doc.CreateFreeSnapPoint(*at(x2, y2))]
        # Chữ hoa cao chừng 0,716 cỡ chữ với Arial
        size = high / 0.716 * POINTS
        shape = layer_of(@page, one['lop']).CreateLinearDimension(type, ends[0], ends[1], true, *at(*spot), 0, 0, false, 15, 0, false, false, true, '', '', high / 20, @app.ArrowHeads.Item(1), ink, 'Arial', size, ink)
        # Corel nhận số lẻ, đơn vị, nét khai ở trên mà không theo, phải đặt lại qua kiểu của hình (nét tính bằng phần vạn mm). Bản nào không có đường này thì theo mặc định của file
        plainly = begin
          shape.Style.StringAssign(%({"dimension":{"precision":"0","showUnits":"0","units":"3","textPlacement":"2"},"outline":{"width":"#{(high * 500).round}"}}))
          nil
        rescue WIN32OLERuntimeError
          ', số lẻ và đơn vị theo mặc định của file'
        end
        shape.Name = one['ten'] unless one['ten'].to_s.empty?
        "#{shape.StaticID}: ghi #{shape.Dimension.TextShape.Text.Story.Text.to_s.strip}#{plainly}"
      end

      def new_page(doc, one)
        doc.AddPages(1)
        @page = doc.Pages.Item(doc.Pages.Count)
        @page.Activate
        @page.SetSize(number(one, 'rong', 0), number(one, 'cao', 0)) if one['rong'] || one['cao']
        @page.Name = one['ten'] unless one['ten'].to_s.empty?
        "đang làm ở trang #{@page.Index}"
      end
    end
  end
end
