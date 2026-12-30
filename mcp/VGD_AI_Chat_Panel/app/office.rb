# encoding: UTF-8
require 'json'
require 'rbconfig'

module VGD
  module AiChat
    # Word, Excel, PowerPoint đang mở trên máy: bot sửa thẳng trong cửa sổ, qua chương trình con office/noi.rb. Tắt sẵn, bật từng phần mềm.
    # Tên OfficeApps vì khung chat đã có Office, phần đọc chữ trong tệp Office đính kèm (chat/office.rb).
    # Ở đây khai công cụ cho bot và xét đường dẫn. Quyền thì panel_tools.rb hỏi qua gate.rb. Bản trước khi sửa cất ở sao_luu/Office.
    module OfficeApps
      class No < StandardError; end

      # edit: có sửa. writes: file sẽ ghi. own: lưu vào chính file đang mở. reads: file đọc từ đĩa
      Job = Struct.new(:name, :args, :edit, :writes, :own, :reads, keyword_init: true)

      GROUP = 'Office'.freeze
      # Đầu tên các công cụ dùng chung: office_open, office_save
      PREFIX = 'office'.freeze
      PICTURES = %w[.png .jpg .jpeg .bmp .gif .tif .tiff].freeze
      COLORS = '#RRGGBB'.freeze

      class << self
        def room
          File.join(Store.root, 'sao_luu', GROUP).tap { |dir| FileUtils.mkdir_p(dir) }
        end

        # Đường dẫn đầy đủ. Chỉ ghi tên file thì là trong thư mục làm việc
        def path(text, folder, kinds)
          text = text.to_s.strip.tr('\\', '/')
          raise No, 'Thiếu đường dẫn file (duong_dan).' if text.empty?
          raise No, "Đường dẫn không hợp lệ: #{text}" if text =~ /[\0-\x1f"<>|?*]/ || text.sub(/\A[a-z]:/i, '').include?(':')
          # Hỏi tới máy lạ trên mạng là Windows tự gửi thông tin đăng nhập
          raise No, "Khung chat không mở đường dẫn mạng. Nhờ người dùng gắn #{text} thành ổ đĩa, hoặc tự mở file." if text.start_with?('//') && !(folder.start_with?('//') && text.downcase.start_with?("#{folder.downcase}/"))

          full = File.expand_path(text, folder.empty? ? nil : folder)
          raise No, "Tên file phải có đuôi #{kinds.join(' ')}, không phải #{File.basename(full)}." unless kinds.include?(File.extname(full).downcase)

          full
        end

        # Tiêu đề các cửa sổ đang hiện thuộc loại này, cửa sổ trên cùng đứng trước
        def titles(kind)
          long, pointer = Fiddle::TYPE_LONG_LONG, Fiddle::TYPE_VOIDP
          @user ||= Fiddle.dlopen('user32')
          @next ||= Fiddle::Function.new(@user['FindWindowExW'], [long, long, pointer, pointer], long)
          @title ||= Fiddle::Function.new(@user['GetWindowTextW'], [long, pointer, Fiddle::TYPE_INT], Fiddle::TYPE_INT)
          name = "#{kind}\0".encode('UTF-16LE').b
          found = []
          window = 0
          60.times do
            window = @next.call(0, window, name, nil)
            break if window.zero?
            next unless WinWindow.shown?(window)

            text = "\0".b * 1024
            size = @title.call(window, text, 512)
            found << text[0, size * 2].force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace) if size.positive?
          end
          found
        end

        def tool(name, about, needed = [], **inputs)
          Craft.tool(name, about, needed, **inputs)
        end

        # Công cụ chung cho phần mềm nào đang bật
        def shared(apps)
          which = { 'type' => 'string', 'enum' => apps.map(&:id) }
          open = apps.map { |app| app.class::OPENS.join(' ') }.join(' ')
          [
            tool('office_open', 'Mở file trong Word, Excel hoặc PowerPoint cho người dùng thấy, hoặc tạo file mới (bỏ trống duong_dan). File đang mở rồi thì khỏi gọi.', ['app'],
                 app: which, duong_dan: Craft.text("Đuôi #{open}")),
            tool('office_save', 'Lưu file đang mở, chỉ khi người dùng nhờ. Bỏ trống duong_dan là lưu vào chính file đó; có duong_dan thì lưu thêm một bản, hoặc xuất .pdf.', ['app'],
                 app: which, tep: FILE, duong_dan: Craft.text("#{apps.map { |app| "#{app.label}: #{app.class::SAVES.join(' ')}" }.join('; ')}"))
          ]
        end
      end

      FILE = Craft.text('Tên file đang mở, cần khi mở nhiều file')
      CELLS = { 'type' => 'array', 'items' => { 'type' => 'string' } }.freeze

      # Một phần mềm Office. Dùng cách nói chuyện với chương trình con của phần nối AutoCAD
      class App < Links::Cad
        LOOK = 30
        # Loại file được chèn vào file đang mở
        INSERTS = PICTURES
        CUT = 'Phần nối Office vừa tắt giữa chừng nên chưa biết đã làm tới đâu. Xem lại file trước khi làm tiếp.'.freeze

        # Office và phần mềm thiết kế (design.rb) đi chung một đường, khác bộ công cụ chung và chỗ cất bản cũ
        def family
          OfficeApps
        end

        def windows
          []
        end

        def target; end
        def begin_turn; end
        def choose(_pid); end
        def keep(_list); end

        def free?
          false
        end

        def tools
          @tools ||= self.class::TOOLS + family.shared([self])
        end

        def offered
          self.class::TOOLS
        end

        def named(tool)
          tool['name']
        end

        def sample
          "#{id}_*"
        end

        def problem
          "không thấy #{label} trên máy" unless found?
        end

        # Có cài trên máy không: Windows ghi tên phần mềm này trong registry
        def found?
          return @found if @looked && Time.now - @looked < LOOK

          @looked = Time.now
          @found = registered?
        end

        # Các file đang mở theo tiêu đề cửa sổ, cửa sổ vừa dùng đứng trước. Chỉ hỏi Windows, không đụng tới Office
        def titles
          return [] unless WINDOWS

          OfficeApps.titles(self.class::WINDOW).map { |title| title.sub(/\s+[-–—]\s+(?:Microsoft )?#{label}\b.*\z/, '').strip }.reject { |title| title.empty? || title == label }.uniq
        rescue StandardError
          []
        end

        # Ghi kèm tin nhắn
        def open_line
          open = titles
          open.empty? ? "#{label} chưa mở" : "#{label} đang mở #{open.first(8).join(', ')}"
        end

        def start(job, method, params, session)
          return job.id = :list if method == 'tools/list'

          # Giữ nguyên chương trình con qua các cuộc trò chuyện
          super(job, method, params, @session || session)
        end

        def tick(job)
          job.id == :list ? { 'tools' => tools } : super
        end

        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{ruby}" --disable=gems "#{shown(File.join(__dir__, 'office', 'noi.rb'))}" #{id} > "#{shown(file)}" 2> nul"), Store.run_dir, true)
        end

        # folder: thư mục làm việc của đoạn chat
        def job(name, args, folder)
          case name
          when "#{family::PREFIX}_open"
            return Job.new(name: name, args: {}, edit: true) if args['duong_dan'].to_s.strip.empty?

            full = OfficeApps.path(args['duong_dan'], folder, self.class::OPENS)
            raise No, "Không thấy file #{full}." unless File.file?(full)

            Job.new(name: name, args: { 'duong_dan' => full }, reads: [full])
          when "#{family::PREFIX}_save"
            args = args.slice('tep', *family.shared([self]).last['inputSchema']['properties'].keys - %w[app duong_dan]).merge(args.slice('duong_dan'))
            return Job.new(name: name, args: args.slice('tep'), edit: true, own: true) if args['duong_dan'].to_s.strip.empty?

            full = OfficeApps.path(args['duong_dan'], folder, self.class::SAVES)
            raise No, "#{full} là thư mục, cần tên file." if File.directory?(full)

            Job.new(name: name, args: args.merge('duong_dan' => full), edit: true, writes: [full])
          else
            changed = !self.class::LOOKS.include?(name)
            job = Job.new(name: name, args: args, edit: changed, reads: [])
            job.args = args.merge('cac_viec' => args['cac_viec'].map { |one| with_picture(one, folder, job) }) if changed && args['cac_viec'].is_a?(Array)
            job
          end
        end

        private

        def with_picture(one, folder, job)
          return one unless one.is_a?(Hash) && one.key?('duong_dan')

          full = OfficeApps.path(one['duong_dan'], folder, self.class::INSERTS)
          raise No, "Không thấy file #{full}." unless File.file?(full)

          job.reads |= [full]
          one.merge('duong_dan' => full)
        end

        def registered?
          return false unless WINDOWS

          require 'win32/registry'
          Win32::Registry::HKEY_CLASSES_ROOT.open("#{self.class::ID}\\CLSID") { true }
        rescue StandardError
          false
        end

        def ruby
          shown(File.join(RbConfig::CONFIG['bindir'], 'rubyw.exe'))
        end

        def shown(path)
          path.tr('/', '\\')
        end
      end

      class Excel < App
        ID = 'Excel.Application'.freeze
        WINDOW = 'XLMAIN'.freeze
        OPENS = %w[.xlsx .xlsm .xlsb .xls .csv].freeze
        SAVES = %w[.xlsx .xlsm .xlsb .xls .pdf].freeze
        LOOKS = %w[excel_info excel_read].freeze
        SHEET = Craft.text('Tên sheet, bỏ trống là sheet đang xem')
        JOBS = %w[them_sheet doi_ten_sheet xoa_sheet chep_sheet chen_hang xoa_hang chen_cot xoa_cot xoa_noi_dung chep_vung gop_o bo_gop_o rong_cot cao_hang tu_gian bang loc bo_loc sap_xep co_dinh bieu_do].freeze
        TOOLS = [
          OfficeApps.tool('excel_info', 'Xem file Excel đang mở: các sheet, vùng có dữ liệu, ô đang chọn, table, biểu đồ, đã lưu chưa.', [], tep: FILE),
          OfficeApps.tool('excel_read', 'Đọc ô, hoặc tìm chữ (tim) trong cả file. Bỏ trống vung là cả vùng có dữ liệu của sheet.', [],
                      vung: Craft.text('A1:D20 hoặc Sheet2!A1:D20'), sheet: SHEET, cong_thuc: Craft.yes('Trả công thức thay cho kết quả'), tim: Craft.text, tep: FILE),
          OfficeApps.tool('excel_write', 'Ghi nhiều ô một lần, theo hàng. Số viết 1234.5, ngày viết 2026-12-30, công thức bắt đầu bằng =, tên hàm tiếng Anh, ngăn bằng dấu phẩy. Chuỗi trống là xoá ô. Còn lại ghi đúng nguyên chữ.', %w[vung hang],
                      vung: Craft.text('Ô trên cùng bên trái'), hang: Craft.list(CELLS, 'Các hàng, mỗi hàng là các ô'), chu: Craft.yes('Giữ mọi ô là chữ, kể cả số'), sheet: SHEET, tep: FILE),
          OfficeApps.tool('excel_format', 'Định dạng một vùng.', ['vung'],
                      vung: Craft.text, sheet: SHEET, dam: Craft.yes('Chữ đậm'), nghieng: Craft.yes('Chữ nghiêng'), co_chu: Craft.number('Cỡ chữ'), mau_chu: Craft.text(COLORS), mau_nen: Craft.text("#{COLORS} hoặc none"),
                      dang_so: Craft.text('Mã như #,##0 hoặc dd/mm/yyyy'), canh: { 'type' => 'string', 'enum' => %w[left center right] }, xuong_dong: Craft.yes('Tự xuống dòng trong ô'),
                      vien: { 'type' => 'string', 'enum' => %w[all outside none bottom top left right] }, tep: FILE),
          OfficeApps.tool('excel_edit', 'Làm các việc khác theo thứ tự, dừng ở việc lỗi đầu tiên. Hàng, cột: vung kiểu 5:7 hoặc C:D. sap_xep: vung gồm hàng tiêu đề, gia_tri "C giảm, A tăng". bieu_do: gia_tri là cot, cot_chong, thanh, duong, tron, vanh, vung, diem; ten là tiêu đề; o là chỗ đặt. ' \
                                    'co_dinh: giữ yên phần trên và bên trái ô vung. bang: thành table tên ten. doi_ten_sheet: ten đổi thành gia_tri. chep_vung: gia_tri là ô đích.', ['cac_viec'],
                      cac_viec: Craft.list({ 'type' => 'object', 'properties' => { 'viec' => { 'type' => 'string', 'enum' => JOBS }, 'vung' => Craft.text, 'ten' => Craft.text, 'gia_tri' => Craft.text, 'so' => { 'type' => 'number', 'description' => 'Độ rộng cột, cao hàng' }, 'o' => Craft.text },
                                             'required' => ['viec'] }, 'Gộp nhiều việc một lần'), sheet: SHEET, tep: FILE)
        ].freeze

        def id; 'excel'; end
        def label; 'Excel'; end
        def about; 'bảng tính đang mở'; end
      end

      class Word < App
        ID = 'Word.Application'.freeze
        WINDOW = 'OpusApp'.freeze
        OPENS = %w[.docx .docm .doc .dotx .rtf].freeze
        SAVES = %w[.docx .pdf].freeze
        LOOKS = %w[word_info word_read].freeze
        STYLES = 'thuong, tieu_de, muc_1 tới muc_4, dau_dong, danh_so, hoặc tên kiểu trong file'.freeze
        TOOLS = [
          OfficeApps.tool('word_info', 'Xem file Word đang mở: số đoạn, trang, bảng, đề mục, chỗ đang chọn, đã lưu chưa.', [], tep: FILE),
          OfficeApps.tool('word_read', 'Đọc theo đoạn, mỗi đoạn có số để sửa; hoặc tìm chữ (tim).', [], tu: Craft.number('Từ đoạn, mặc định 1'), den: Craft.number('Tới đoạn'), tim: Craft.text, tep: FILE),
          OfficeApps.tool('word_edit', 'Sửa file Word, theo thứ tự, dừng ở việc lỗi đầu tiên. Số đoạn tính theo lần đọc trước, việc trước chèn thêm cũng không lệch. chen: mỗi dòng của chu thành một đoạn, sau đoạn so (truoc: true là trước), bỏ trống so là cuối file. ' \
                                   'thay_doan: thay chữ của một đoạn, giữ định dạng. thay_chu: tim thành chu trong cả file. bang: hang là nội dung, hàng đầu là tiêu đề. sua_o: bang, hang_so, cot. anh: duong_dan, rong mm.', ['cac_viec'],
                      cac_viec: Craft.list({ 'type' => 'object', 'properties' => { 'viec' => { 'type' => 'string', 'enum' => %w[chen thay_doan xoa_doan thay_chu dinh_dang bang sua_o anh ngat_trang comment] },
                                                                                   'so' => Craft.number('Số đoạn'), 'den' => Craft.number('Tới đoạn, cho xoa_doan, dinh_dang'), 'truoc' => { 'type' => 'boolean' }, 'chu' => Craft.text, 'tim' => Craft.text, 'kieu' => Craft.text(STYLES),
                                                                                   'dam' => { 'type' => 'boolean' }, 'nghieng' => { 'type' => 'boolean' }, 'co_chu' => { 'type' => 'number' }, 'mau_chu' => Craft.text(COLORS), 'canh' => { 'type' => 'string', 'enum' => %w[left center right justify] },
                                                                                   'hang' => { 'type' => 'array', 'items' => CELLS }, 'bang' => Craft.number, 'hang_so' => Craft.number, 'cot' => Craft.number, 'duong_dan' => Craft.text, 'rong' => { 'type' => 'number' } },
                                             'required' => ['viec'] }, 'Gộp nhiều việc một lần'), tep: FILE)
        ].freeze

        def id; 'word'; end
        def label; 'Word'; end
        def about; 'văn bản đang mở'; end
      end

      class PowerPoint < App
        ID = 'PowerPoint.Application'.freeze
        WINDOW = 'PPTFrameClass'.freeze
        OPENS = %w[.pptx .pptm .ppt .potx].freeze
        SAVES = %w[.pptx .pdf].freeze
        LOOKS = %w[ppt_info ppt_read ppt_view].freeze
        SLIDE = Craft.number('Số slide')
        TOOLS = [
          OfficeApps.tool('ppt_info', 'Xem file PowerPoint đang mở: khổ slide, tiêu đề từng slide, các bố cục, đã lưu chưa.', [], tep: FILE),
          OfficeApps.tool('ppt_read', 'Đọc một slide: từng hình có số, vị trí và cỡ (mm), chữ, bảng, ghi chú.', ['slide'], slide: SLIDE, tep: FILE),
          OfficeApps.tool('ppt_view', 'Xem ảnh một slide. Sửa xong thì xem lại trước khi báo xong.', ['slide'], slide: SLIDE, tep: FILE),
          OfficeApps.tool('ppt_edit', 'Sửa file PowerPoint, theo thứ tự, dừng ở việc lỗi đầu tiên. Vị trí, cỡ tính bằng mm. Số slide, số hình tính theo lần đọc trước. them_slide: sau slide này (bỏ trống là cuối), tieu_de, chu là nội dung, bo_cuc. chu: thay chữ của hinh. o_chu: thêm khung chữ. ' \
                                  'doi_cho: dời tới số toi. bang: hang. sua_o: hang_so, cot của bảng hinh. ghi_chu: lời nhắc của slide.', ['cac_viec'],
                      cac_viec: Craft.list({ 'type' => 'object', 'properties' => { 'viec' => { 'type' => 'string', 'enum' => %w[them_slide xoa_slide chep_slide doi_cho chu o_chu anh bang sua_o vi_tri dinh_dang xoa_hinh ghi_chu] },
                                                                                   'slide' => Craft.number, 'hinh' => Craft.number('Số của hình'), 'toi' => Craft.number, 'tieu_de' => Craft.text, 'chu' => Craft.text, 'bo_cuc' => Craft.text,
                                                                                   'x' => { 'type' => 'number' }, 'y' => { 'type' => 'number' }, 'rong' => { 'type' => 'number' }, 'cao' => { 'type' => 'number' },
                                                                                   'dam' => { 'type' => 'boolean' }, 'nghieng' => { 'type' => 'boolean' }, 'co_chu' => { 'type' => 'number' }, 'mau_chu' => Craft.text(COLORS), 'mau_nen' => Craft.text("#{COLORS} hoặc none"),
                                                                                   'canh' => { 'type' => 'string', 'enum' => %w[left center right justify] }, 'hang' => { 'type' => 'array', 'items' => CELLS }, 'hang_so' => Craft.number, 'cot' => Craft.number, 'duong_dan' => Craft.text },
                                             'required' => ['viec'] }, 'Gộp nhiều việc một lần'), tep: FILE)
        ].freeze

        def id; 'ppt'; end
        def label; 'PowerPoint'; end
        def about; 'trình chiếu đang mở'; end
      end
    end
  end
end
