# encoding: UTF-8
require 'tmpdir'

module VGD
  module OfficeLink
    class PowerPoint < Program
      ID = 'PowerPoint.Application'.freeze
      KIND = '.pptx'.freeze
      ALIGN = { 'left' => 1, 'center' => 2, 'right' => 3, 'justify' => 4 }.freeze
      # ppPlaceholderBody, ppPlaceholderObject
      BODY = [2, 7].freeze
      # Ảnh xem slide rộng chừng này điểm ảnh
      WIDE = 1280

      def label
        'PowerPoint'
      end

      private

      def run(name, args)
        case name
        when 'office_open' then opened(args['duong_dan'])
        when 'office_path' then { 'tep' => saved?(show = file(args, true)) ? show.FullName.to_s.tr('\\', '/') : '', 'chua_luu' => show.Saved != TRUE }
        when 'office_save' then saved(file(args, true), args['duong_dan'])
        when 'ppt_info' then info(file(args, false))
        when 'ppt_read' then read(file(args, false), args)
        when 'ppt_view' then view(file(args, false), args)
        when 'ppt_edit' then change(args)
        end
      end

      def files
        @app.Presentations.items.select { |show| show.Windows.Count.positive? }
      end

      def active
        @app.ActivePresentation
      end

      def copy(show, target)
        show.SaveCopyAs(windows_path(target))
        true
      end

      def opened(path)
        if path.to_s.empty?
          show = @app.Presentations.Add(TRUE)
        else
          show = files.find { |one| plain(one.FullName) == plain(path) }
          show ||= quiet('AutomationSecurity', NO_MACRO) { @app.Presentations.Open(windows_path(path), 0, 0, TRUE) }
        end
        info(show)
      end

      def saved(show, path)
        own = path.to_s.empty? || plain(path) == plain(show.FullName)
        # ppAlertsNone
        quiet('DisplayAlerts', 1) do
          if own then show.Save
          elsif File.extname(path).casecmp?('.pdf') then show.SaveCopyAs(windows_path(path), 32)
          elsif show.HasVBProject then raise No, 'File này có macro, lưu .pptx là mất macro. Nhờ người dùng tự lưu.'
          elsif saved?(show) then show.SaveCopyAs(windows_path(path), 24)
          else show.SaveAs(windows_path(path), 24)
          end
        end
        { 'da_luu' => own ? show.FullName.to_s.tr('\\', '/') : path, 'cua_so' => "đang mở #{show.Name}" }
      end

      # ---- xem. Kích thước đổi ra mm

      def info(show)
        page = show.PageSetup
        slides = show.Slides.items.map { |slide| "#{slide.SlideIndex}#{' (ẩn)' if slide.SlideShowTransition.Hidden == TRUE}: #{title_of(slide) || '(không có tiêu đề)'}" }
        state(show).merge('kho' => "#{mm(page.SlideWidth)} x #{mm(page.SlideHeight)} mm", 'slide' => slides, 'bo_cuc' => show.SlideMaster.CustomLayouts.items.map(&:Name), 'dang_xem' => seen(show)).compact
      end

      # Đang ở kiểu xem không có slide nào thì PowerPoint báo lỗi
      def seen(show)
        show.Windows.Item(1).View.Slide.SlideIndex
      rescue WIN32OLERuntimeError
        nil
      end

      def mm(points)
        (points / POINTS).round(1)
      end

      def title_of(slide)
        words(slide.Shapes.Title) if slide.Shapes.HasTitle == TRUE
      end

      def words(shape)
        shape.TextFrame.TextRange.Text.to_s.tr("\r\v", "\n\n") if shape.HasTextFrame == TRUE
      end

      def slide_of(show, number)
        count = show.Slides.Count
        raise No, "không có slide #{number}, file có #{count} slide." unless number.to_i.between?(1, count)

        show.Slides.Item(number.to_i)
      end

      def read(show, args)
        slide = slide_of(show, args['slide'])
        { 'slide' => slide.SlideIndex, 'bo_cuc' => slide.CustomLayout.Name, 'hinh' => slide.Shapes.items.map { |shape| about(shape) }, 'ghi_chu' => (words(notes(slide)) if notes(slide)) }.reject { |_, value| value.nil? || value == '' }
      end

      def about(shape)
        said = { 'so' => shape.Id, 'ten' => shape.Name, 'x' => mm(shape.Left), 'y' => mm(shape.Top), 'rong' => mm(shape.Width), 'cao' => mm(shape.Height), 'chu' => words(shape) }
        if shape.HasTable == TRUE
          table = shape.Table
          said['bang'] = (1..table.Rows.Count).map { |r| (1..table.Columns.Count).map { |c| words(table.Cell(r, c).Shape) } }
        end
        said.reject { |_, value| value.nil? || value == '' }
      end

      # Khung ghi chú của slide
      def notes(slide)
        slide.NotesPage.Shapes.Placeholders.items.find { |shape| shape.PlaceholderFormat.Type == 2 }
      end

      def view(show, args)
        slide = slide_of(show, args['slide'])
        page = show.PageSetup
        Dir.mktmpdir('vgd_slide') do |room|
          target = File.join(room, 'slide.png')
          slide.Export(windows_path(target), 'PNG', WIDE, (WIDE * page.SlideHeight / page.SlideWidth).round)
          { 'anh' => [File.binread(target)].pack('m0'), 'kieu' => 'image/png' }
        end
      end

      # ---- sửa: cả lần gọi là một bước Ctrl+Z

      def change(args)
        show = editable(file(args, true))
        list = args['cac_viec']
        # Số slide, số hình tính theo lần đọc trước, nên giữ sẵn trước khi làm
        held = list.is_a?(Array) ? list.map { |one| spots(show, one) } : []
        @app.StartNewUndoEntry
        { 'tep' => show.Name, 'ket_qua' => steps(list) { |one, i| work(show, one, *held[i]) } }
      end

      def spots(show, one)
        return [] unless one.is_a?(Hash) && one['slide']

        slide = slide_of(show, one['slide'])
        return [slide] unless one['hinh']

        shape = slide.Shapes.items.find { |found| found.Id == one['hinh'].to_i }
        raise No, "Chưa sửa gì. Slide #{one['slide']} không có hình số #{one['hinh']}. Gọi ppt_read lại lấy số." unless shape

        [slide, shape]
      end

      def work(show, one, slide = nil, shape = nil)
        return add_slide(show, one, slide) if one['viec'] == 'them_slide'

        raise No, 'thiếu slide.' unless slide
        raise No, 'thiếu hinh.' if %w[chu vi_tri dinh_dang xoa_hinh sua_o].include?(one['viec']) && shape.nil?

        case one['viec']
        when 'xoa_slide' then slide.Delete
        when 'chep_slide' then return "slide #{slide.Duplicate.Item(1).SlideIndex}"
        when 'doi_cho'
          need(one, 'toi')
          slide.MoveTo([[one['toi'].to_i, 1].max, show.Slides.Count].min)
        when 'chu'
          raise No, 'hình này không chứa chữ.' unless shape.HasTextFrame == TRUE

          write(shape, one['chu'])
        when 'o_chu'
          need(one, 'chu')
          made = slide.Shapes.AddTextbox(1, *box(show, one))
          write(made, one['chu'])
          look(made, one)
          return "hình số #{made.Id}"
        when 'anh' then return picture(show, slide, one)
        when 'bang' then return table(show, slide, one)
        when 'sua_o'
          need(one, 'hang_so', 'cot')
          raise No, 'hình này không phải bảng.' unless shape.HasTable == TRUE

          write(shape.Table.Cell(one['hang_so'].to_i, one['cot'].to_i).Shape, one['chu'])
        when 'vi_tri' then move(shape, one)
        when 'dinh_dang' then look(shape, one)
        when 'xoa_hinh' then shape.Delete
        when 'ghi_chu'
          place = notes(slide) || raise(No, 'slide này không có khung ghi chú.')
          write(place, one['chu'])
        else raise No, "không có việc #{one['viec']}."
        end
        nil
      end

      def write(shape, text)
        shape.TextFrame.TextRange.Text = text.to_s.gsub(/\r\n?|\n/, "\r")
      end

      # Không nói chỗ thì giữa slide
      def box(show, one)
        page = show.PageSetup
        wide = one['rong'] ? one['rong'].to_f * POINTS : page.SlideWidth * 0.5
        tall = one['cao'] ? one['cao'].to_f * POINTS : page.SlideHeight * 0.15
        [one['x'] ? one['x'].to_f * POINTS : (page.SlideWidth - wide) / 2, one['y'] ? one['y'].to_f * POINTS : (page.SlideHeight - tall) / 2, wide, tall]
      end

      # slide: đứng sau slide này, bỏ trống là cuối
      def add_slide(show, one, after)
        layouts = show.SlideMaster.CustomLayouts.items
        wanted = one['bo_cuc'].to_s
        layout = if !wanted.empty? then layouts.find { |found| plain(found.Name) == plain(wanted) } || raise(No, "không có bố cục \"#{wanted}\". Có: #{layouts.map(&:Name).join(', ')}.")
                 # Bố cục thứ hai của mẫu PowerPoint là tiêu đề và nội dung
                 else after && show.Slides.Count.positive? ? after.CustomLayout : layouts[1] || layouts[0]
                 end
        slide = show.Slides.AddSlide((after ? after.SlideIndex : show.Slides.Count) + 1, layout)
        write(slide.Shapes.Title, one['tieu_de']) if one['tieu_de'] && slide.Shapes.HasTitle == TRUE
        if one['chu']
          body = slide.Shapes.Placeholders.items.find { |shape| BODY.include?(shape.PlaceholderFormat.Type) && shape.HasTextFrame == TRUE }
          raise No, "đã thêm slide #{slide.SlideIndex} nhưng bố cục #{layout.Name} không có khung nội dung, thêm chữ bằng o_chu." unless body

          write(body, one['chu'])
        end
        "slide #{slide.SlideIndex}"
      end

      def picture(show, slide, one)
        need(one, 'duong_dan')
        made = slide.Shapes.AddPicture(windows_path(one['duong_dan']), 0, TRUE, 0, 0)
        made.LockAspectRatio = TRUE
        page = show.PageSetup
        if one['rong'] then made.Width = one['rong'].to_f * POINTS
        elsif one['cao'] then made.Height = one['cao'].to_f * POINTS
        else
          fit = [page.SlideWidth * 0.8 / made.Width, page.SlideHeight * 0.8 / made.Height, 1].min
          made.Width = made.Width * fit
        end
        made.Left = one['x'] ? one['x'].to_f * POINTS : (page.SlideWidth - made.Width) / 2
        made.Top = one['y'] ? one['y'].to_f * POINTS : (page.SlideHeight - made.Height) / 2
        "hình số #{made.Id}"
      end

      def table(show, slide, one)
        rows = one['hang']
        raise No, 'hang phải là danh sách các hàng, mỗi hàng là danh sách ô.' unless rows.is_a?(Array) && rows.any? && rows.all? { |row| row.is_a?(Array) && row.any? }

        wide = rows.map(&:size).max
        raise No, 'bảng tối đa 300 ô mỗi lần.' if rows.size * wide > 300

        made = slide.Shapes.AddTable(rows.size, wide, *box(show, { 'rong' => mm(show.PageSetup.SlideWidth) * 0.8 }.merge(one)))
        rows.each_with_index { |row, r| row.each_with_index { |cell, c| write(made.Table.Cell(r + 1, c + 1).Shape, cell) unless cell.to_s.empty? } }
        "hình số #{made.Id}"
      end

      def move(shape, one)
        # Khoá tỉ lệ thì đổi rộng là cao đổi theo; dặn cả hai thì mở khoá
        shape.LockAspectRatio = 0 if one['rong'] && one['cao']
        shape.Width = one['rong'].to_f * POINTS if one['rong']
        shape.Height = one['cao'].to_f * POINTS if one['cao']
        shape.Left = one['x'].to_f * POINTS if one['x']
        shape.Top = one['y'].to_f * POINTS if one['y']
      end

      def look(shape, one)
        if one['mau_nen'] == 'none' then shape.Fill.Visible = 0
        elsif one['mau_nen']
          shape.Fill.Visible = TRUE
          shape.Fill.Solid
          shape.Fill.ForeColor.RGB = color(one['mau_nen'])
        end
        return if (one.keys & %w[dam nghieng co_chu mau_chu canh]).empty?
        raise No, 'hình này không chứa chữ.' unless shape.HasTextFrame == TRUE

        range = shape.TextFrame.TextRange
        font = range.Font
        font.Bold = one['dam'] ? TRUE : 0 unless one['dam'].nil?
        font.Italic = one['nghieng'] ? TRUE : 0 unless one['nghieng'].nil?
        font.Size = one['co_chu'].to_f if one['co_chu']
        font.Color.RGB = color(one['mau_chu']) if one['mau_chu']
        range.ParagraphFormat.Alignment = ALIGN.fetch(one['canh']) { raise No, "canh là #{ALIGN.keys.join(', ')}." } if one['canh']
      end
    end
  end
end
