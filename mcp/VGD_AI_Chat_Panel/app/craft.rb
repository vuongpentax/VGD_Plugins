# encoding: UTF-8
require 'json'
require 'fileutils'

module VGD
  module AiChat
    # App Craft (GridCraft làm bảng tính, PdfCraft làm PDF) cài sẵn trên máy, qua phần nối MCP đi kèm chính app đó. Bộ cài không kèm app nào.
    # App chạy ngầm, không mở cửa sổ. Tự nó ghi đè file không hỏi, và GridCraft 0.20 đọc được file ở mọi nơi trên máy, nên mọi việc rào ở đây:
    # bot chỉ thấy các công cụ trong tệp này, đường dẫn nào cũng phải nằm trong thư mục người dùng chọn, ghi đè thì qua gate.rb như phần mềm khác.
    module Craft
      # Việc bị từ chối, lời ghi cho bot đọc
      class No < StandardError; end

      # name, args: công cụ thật của app. edit: có sửa (Plan thì không cho). writes: các file sẽ ghi. own: công cụ hỏi file đang mở, khi lưu mà không nói tên
      # folder: thư mục chứa nhiều file sắp xuất. shape: đổi kết quả trước khi đưa cho bot
      Job = Struct.new(:name, :args, :edit, :writes, :own, :folder, :shape, keyword_init: true)

      FOLDER_SETTING = 'thu_muc_craft'.freeze
      # Đuôi được ghi ra, để không ai nhờ bot tạo được tệp chạy
      WRITABLE = %w[.xlsx .csv .tsv .json .html .pdf .docx .pptx .rtf .md .txt .png .jpg .jpeg .tif .tiff].freeze

      class << self
        def folder
          Store.settings[FOLDER_SETTING].to_s
        end

        # Vì sao không dùng thư mục này được, nil là được
        def wrong_folder(path)
          return 'chưa chọn thư mục' if path.to_s.empty?
          return 'thư mục không còn' unless File.directory?(path)
          # Đường dẫn đi qua cmd.exe, hai dấu % thì nó hiểu thành biến
          return 'tên thư mục có dấu % hoặc dấu nháy, đổi tên rồi chọn lại' if path =~ /%[^%]*%|"/

          real = place(path)
          return 'chọn thư mục con, đừng chọn cả ổ đĩa' if real =~ %r{\A(?:[a-z]:)?/?\z} || real =~ %r{\A//[^/]+(?:/[^/]+)?\z}

          system = %w[SystemRoot ProgramFiles ProgramFiles(x86) ProgramData APPDATA LOCALAPPDATA].map { |name| ENV[name].to_s }.reject(&:empty?).map { |dir| place(dir) }
          return 'thư mục của Windows hoặc của phần mềm, chọn thư mục hồ sơ của anh/chị' if system.any? { |dir| within?(real, dir) || within?(dir, real) }

          home = ENV['USERPROFILE'].to_s
          'chọn thư mục con, đừng chọn cả thư mục người dùng' if !home.empty? && within?(place(home), real)
        end

        # Đường dẫn đầy đủ, chắc chắn nằm trong thư mục đã chọn kể cả khi đi qua lối tắt
        def inside(path)
          text = path.to_s.strip.tr('\\', '/')
          raise No, 'Thiếu đường dẫn file.' if text.empty?
          raise No, "Đường dẫn không hợp lệ: #{path}" if text =~ /[\0-\x1f"<>|?*]/ || text.sub(/\A[a-z]:/i, '').include?(':') || text.split('/').any? { |part| part =~ /[. ]\z/ && part !~ /\A\.\.?\z/ }

          full = File.expand_path(text, folder)
          unless !File.symlink?(full) && within?(place(full), place(folder))
            raise No, "Chưa làm gì. App Craft chỉ được dùng file trong #{folder}, còn #{full} nằm ngoài. Nhờ người dùng chép file vào đó, hoặc bấm nút App để đổi thư mục."
          end
          full
        end

        def reading(path, kinds)
          full = inside(path)
          raise No, "Không thấy file #{full}. Trong thư mục đang có: #{listing}" unless File.file?(full)
          raise No, "Loại file này không mở được ở đây: #{File.basename(full)}. Nhận #{kinds.join(' ')}" unless kinds.include?(File.extname(full).downcase)

          full
        end

        def writing(path, kinds = WRITABLE)
          full = inside(path)
          raise No, "#{full} là thư mục, cần tên file." if File.directory?(full)
          raise No, "Tên file phải có đuôi #{kinds.join(' ')}" unless kinds.include?(File.extname(full).downcase)

          full
        end

        # Xuất nhiều file một lần thì app tự đặt tên và ghi đè, nên chỉ nhận thư mục mới hoặc đang trống
        def new_folder(path)
          full = inside(path)
          raise No, "Chưa làm gì. #{full} đã có file. Đặt tên thư mục mới để khỏi ghi đè." if File.exist?(full) && !(File.directory?(full) && Dir.empty?(full))

          full
        end

        # Vài tên file để bot khỏi đoán
        def listing
          names = Dir.children(folder, encoding: 'UTF-8').reject { |name| name.start_with?('.', '~$') }.sort
          names.empty? ? 'chưa có file nào.' : "#{names.first(30).join(', ')}#{" và #{names.size - 30} mục nữa" if names.size > 30}."
        rescue SystemCallError
          'không đọc được.'
        end

        # Trước khi lưu đè file có sẵn: chép bản cũ vào chỗ sao lưu
        def keep_old(file, group = 'App Craft')
          room = File.join(Store.root, 'sao_luu', group)
          FileUtils.mkdir_p(room)
          kind = File.extname(file)
          start = File.join(room, "#{File.basename(file, kind)[0, 60].strip}_#{Time.now.strftime('%y%m%d_%H%M%S')}")
          copy = "#{start}#{kind}"
          number = 1
          copy = "#{start}_#{number += 1}#{kind}" while File.exist?(copy)
          FileUtils.cp(file, copy)
          copy
        end

        private

        def place(path)
          (@paths ||= Gate.new(mode: Gate::DEFAULT, folder: '')).real_path(path)
        end

        def within?(path, dir)
          path == dir || path.start_with?("#{dir.chomp('/')}/")
        end
      end

      # Phần chung của hai app: tìm chỗ cài, mở chương trình, chọn thư mục
      class App < Links::Cad
        # Lâu lâu mới tìm lại chỗ cài
        LOOK = 5
        CUT = 'App vừa tắt giữa chừng. Phần chưa lưu ra file đã mất. Mở lại file, xem đã lưu tới đâu rồi mới làm tiếp.'.freeze
        KEY = 'Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\'.freeze

        def windows
          []
        end

        def target; end
        def begin_turn; end
        def choose(_pid); end

        def free?
          false
        end

        # Danh sách ghi sẵn ở đây, nên bật lên cũng chưa phải mở app
        def tools
          self.class::TOOLS
        end

        def keep(_list); end

        # Đuôi file được ghi ra
        def saves
          WRITABLE
        end

        def found?
          !program.empty?
        end

        def problem
          return "không thấy #{label} trên máy" unless found?

          why = Craft.wrong_folder(Craft.folder)
          "#{why}, bấm Chọn thư mục" if why
        end

        # Đang mở dở file thì giữ nguyên app qua các cuộc trò chuyện, để phần chưa lưu không mất
        def start(job, method, params, _session)
          return job.id = :list if method == 'tools/list'

          super(job, method, params, @folder == Craft.folder ? @session : @folder = Craft.folder)
        end

        def tick(job)
          job.id == :list ? { 'tools' => tools } : super
        end

        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" #{options} > "#{file.tr('/', '\\')}" 2> nul"), Store.run_dir, true)
        end

        # Hỏi lại chỗ cài, vì người dùng có thể vừa cài hoặc gỡ
        def program
          return @program if @looked && Time.now - @looked < LOOK

          @looked = Time.now
          @program = places.map { |dir| File.join(dir, "#{file_name}-cli.exe") }.find { |file| File.file?(file) }.to_s
        end

        # Cửa sổ của app, để người dùng mở. Chương trình ở trên chỉ chạy lệnh, không có cửa sổ
        def window_program
          file = File.join(File.dirname(program), "#{file_name}.exe") if found?
          file if file && File.file?(file)
        end

        private

        def file_name
          label.downcase
        end

        # Chỗ cài mặc định của bản cài và của ArtCraft Launcher, cùng chỗ tự chọn ghi trong registry
        def places
          roots = %w[ProgramW6432 ProgramFiles].map { |name| ENV[name] } + [File.join(ENV['LOCALAPPDATA'].to_s, 'Programs')]
          (registered + roots.compact.reject(&:empty?).uniq.map { |root| File.join(root, 'ArtCraft', label) }).map { |dir| dir.dup.force_encoding('UTF-8').tr('\\', '/') }
        end

        def registered
          return [] unless WINDOWS

          require 'win32/registry'
          [Win32::Registry::HKEY_CURRENT_USER, Win32::Registry::HKEY_LOCAL_MACHINE].map do |root|
            root.open("#{KEY}#{file_name}.exe") { |key| File.dirname(key.read('')[1].encode('UTF-8').delete('"').tr('\\', '/')) }
          rescue StandardError
            # Registry có gì lạ thì coi như không ghi, đừng để hỏng cả khung chat
            nil
          end.compact
        end

        def options
          roots = %(--automation-read-root "#{shown(Craft.folder)}" --automation-write-root "#{shown(Craft.folder)}")
          ['mcp', *extra, (roots if knows?('--automation-read-root'))].compact.join(' ')
        end

        def shown(path)
          path.tr('/', '\\')
        end

        # Bản mới của app mặc định làm ngay trong cửa sổ đang mở, nên phải dặn chạy ngầm. Bản cũ gặp cờ lạ thì thoát liền: mở lại không có cờ đó
        def extra
          knows?('--headless') && @refused != @known[:stamp] ? ['--headless'] : []
        end

        def open(session)
          super
          return if extra.empty?

          finish = Time.now + 5
          while alive? && Time.now < finish
            read
            return if @answers.key?(0)

            sleep 0.02
          end
          read
          return if @answers.key?(0) || alive?

          @refused = @known[:stamp]
          close
          super
        end

        # Cờ nào bản đang cài hiểu được thì có chữ đó trong chương trình
        def knows?(flag)
          stamp = [program, File.size(program), File.mtime(program).to_i]
          @known = { stamp: stamp, flags: nil } unless @known && @known[:stamp] == stamp
          @known[:flags] ||= seen(%w[--headless --automation-read-root --config-dir --data-dir])
          @known[:flags].include?(flag)
        end

        def seen(words)
          found = []
          rest = ''.b
          File.open(program, 'rb') do |io|
            while (part = io.read(4 << 20))
              text = rest + part
              found |= words.select { |word| text.include?(word) }
              break if found.size == words.size

              rest = text[-40, 40].to_s
            end
          end
          found
        end
      end

      class << self
        # Công cụ khai cho bot. Gemini không nhận thuộc tính tự do hay nhiều kiểu cùng lúc, nên tham số riêng của app thì viết dạng JSON
        def tool(name, about, needed = [], **inputs)
          { 'name' => name, 'description' => about, 'inputSchema' => { 'type' => 'object', 'properties' => inputs.map { |key, value| [key.to_s, value] }.to_h, 'required' => needed } }
        end

        def text(about = nil)
          about ? { 'type' => 'string', 'description' => about } : { 'type' => 'string' }
        end

        def number(about = nil)
          about ? { 'type' => 'integer', 'description' => about } : { 'type' => 'integer' }
        end

        def yes(about)
          { 'type' => 'boolean', 'description' => about }
        end

        def list(items, about)
          { 'type' => 'array', 'items' => items, 'description' => about }
        end

        # Tham số bot viết dạng JSON
        def parsed(value)
          return value if value.is_a?(Hash)
          return {} if value.to_s.strip.empty?

          found = JSON.parse(value.to_s)
          found.is_a?(Hash) ? found : raise(No, 'tham_so phải là một object JSON.')
        rescue JSON::ParserError => e
          raise No, "tham_so không phải JSON đúng: #{e.message[0, 120]}"
        end
      end

      class Grid < App
        OPENS = %w[.xlsx .xlsm .xls .xlsb .ods .csv .tsv .txt .json].freeze
        SAVES = %w[.xlsx .csv .tsv .json .html].freeze
        BOOK = Craft.number('Số doc của bảng tính, xem ở grid_info tat_ca. Bỏ trống là bảng đang làm.')
        BORDERS = %w[all outside none bottom top left right inside thickOutside thickBottom doubleBottom].freeze
        CHARTS = %w[column bar line pie doughnut area scatter combo waterfall radar].freeze
        TOOLS = [
          Craft.tool('grid_open', 'Mở file bảng tính trong thư mục đã chọn, hoặc tạo bảng mới (bỏ trống duong_dan). Chạy ngầm, người dùng chỉ thấy khi đã lưu ra file.', [], duong_dan: Craft.text('xlsx, xls, ods, csv... Tên file hoặc đường dẫn.')),
          Craft.tool('grid_info', 'Xem bảng đang mở: các sheet, vùng có dữ liệu, table, biểu đồ, đã lưu chưa.', [], doc: BOOK, tat_ca: Craft.yes('Liệt kê mọi bảng đang mở')),
          Craft.tool('grid_read', 'Đọc ô. Bỏ trống vung là cả vùng có dữ liệu của sheet; bảng lớn thì đọc từng vùng.', [],
                     vung: Craft.text('A1:D20 hoặc Sheet2!A1:D20'), sheet: Craft.text, cong_thuc: Craft.yes('Trả công thức thay cho kết quả'), doc: BOOK),
          Craft.tool('grid_write', 'Ghi nhiều ô một lần, theo hàng. Số viết 1234.5; công thức bắt đầu bằng =, tên hàm tiếng Anh, ngăn bằng dấu phẩy.', %w[vung hang],
                     vung: Craft.text('Ô trên cùng bên trái, ví dụ A1 hoặc Sheet2!B3'), hang: Craft.list({ 'type' => 'array', 'items' => { 'type' => 'string' } }, 'Các hàng, mỗi hàng là các ô'),
                     chu: Craft.yes('Giữ nguyên là chữ, dùng cho mã như 01.02 hay 1/2 để khỏi thành ngày'), doc: BOOK),
          Craft.tool('grid_format', 'Định dạng một vùng.', ['vung'],
                     vung: Craft.text, dam: Craft.yes('Chữ đậm'), nghieng: Craft.yes('Chữ nghiêng'), co_chu: Craft.number('Cỡ chữ'), mau_chu: Craft.text('#RRGGBB'), mau_nen: Craft.text('#RRGGBB hoặc none'),
                     dang_so: Craft.text('General, Number, Currency, Percentage... hoặc mã như #,##0.00'), canh: { 'type' => 'string', 'enum' => %w[left center right] },
                     xuong_dong: Craft.yes('Tự xuống dòng trong ô'), vien: { 'type' => 'string', 'enum' => BORDERS }, doc: BOOK),
          Craft.tool('grid_table', 'Biến vùng (hàng đầu là tiêu đề) thành table có nút lọc.', ['vung'], vung: Craft.text, ten: Craft.text('Tên table'), doc: BOOK),
          Craft.tool('grid_chart', 'Chèn biểu đồ từ một vùng, gồm cả tiêu đề.', %w[vung loai], vung: Craft.text, loai: { 'type' => 'string', 'enum' => CHARTS }, tieu_de: Craft.text, o: Craft.text('Ô đặt góc trên bên trái'), doc: BOOK),
          Craft.tool('grid_commands', 'Tìm lệnh khác của GridCraft để chạy bằng grid_command: sắp xếp, lọc, gộp ô, độ rộng cột, sheet, pivot, in ấn...', ['tim'], tim: Craft.text('Từ tiếng Anh, ví dụ sort, merge, width, freeze')),
          Craft.tool('grid_command', 'Chạy một lệnh tìm được bằng grid_commands.', ['lenh'], lenh: Craft.text('Ví dụ data.sort'), tham_so: Craft.text('Object JSON theo params của lệnh'), doc: BOOK),
          Craft.tool('grid_undo', 'Lùi các bước vừa sửa trong bảng.', [], buoc: Craft.number('Số bước, mặc định 1'), doc: BOOK),
          Craft.tool('grid_save', 'Lưu ra file trong thư mục đã chọn. File đang có thì khung chat hỏi người dùng, nên cứ đặt tên mới trừ khi họ bảo lưu đè.', [],
                     duong_dan: Craft.text("Tên file mới, đuôi #{SAVES.join(' ')}. Bỏ trống là lưu vào chính file đang mở."), doc: BOOK)
        ].freeze
        # Các nhóm lệnh chỉ sửa trong bảng. Macro, script, Python, mở liên kết, nút bấm, file, khoá sheet thì không cho
        GROUPS = /\A(?:cell|range|selection|edit|home|sheet|insert|table|chart|shape|object|review|data|formulas|view|pageLayout|wordArt|pivot|slicer|analysis|arrange|equation)\.\w+\z/.freeze
        CLOSED = %w[home.addIns view.macros view.newWindow view.switchWindows view.hideWindow view.unhideWindow view.arrangeAll insert.button insert.slider insert.spinButton edit.beginEdit
                    review.protectSheet review.unprotectSheet review.protectWorkbook review.allowEditRanges review.addToDictionary].freeze
        # Lệnh đọc file: tham số nào là đường dẫn, nhận loại nào
        LOADS = { 'data.fromTextCsv' => %w[.csv .tsv .txt], 'data.getData' => %w[.csv .tsv .txt .json], 'insert.picture' => %w[.png .jpg .jpeg .gif .bmp], 'pageLayout.background' => %w[.png .jpg .jpeg] }.freeze
        FILE_WORD = /path|file|folder|base64|url/i.freeze

        def id; 'grid'; end
        def about; 'bảng tính'; end
        def label; 'GridCraft'; end

        def job(name, args)
          doc = args['doc'] ? { 'doc' => args['doc'].to_i } : {}
          case name
          when 'grid_open'
            return Job.new(name: 'new_workbook', args: {}, edit: true) if args['duong_dan'].to_s.strip.empty?

            Job.new(name: 'open_workbook', args: { 'path' => Craft.reading(args['duong_dan'], OPENS) })
          when 'grid_info' then Job.new(name: args['tat_ca'] == true ? 'list_windows' : 'inspect_workbook', args: args['tat_ca'] == true ? {} : doc)
          when 'grid_read' then Job.new(name: 'read_range', args: doc.merge(given(args, 'range' => 'vung', 'sheet' => 'sheet', 'formulas' => 'cong_thuc')))
          when 'grid_write'
            rows = args['hang'].is_a?(Array) && args['hang'].all? { |row| row.is_a?(Array) } ? args['hang'] : raise(No, 'hang phải là danh sách các hàng, mỗi hàng là danh sách ô.')
            Job.new(name: 'write_range', args: doc.merge('range' => args['vung'].to_s, 'values' => rows, 'parse' => args['chu'] != true), edit: true)
          when 'grid_format'
            how = given(args, 'range' => 'vung', 'bold' => 'dam', 'italic' => 'nghieng', 'fontSize' => 'co_chu', 'fontColor' => 'mau_chu', 'fillColor' => 'mau_nen', 'numberFormat' => 'dang_so', 'horizontalAlign' => 'canh', 'wrapText' => 'xuong_dong', 'borders' => 'vien')
            Job.new(name: 'format_range', args: doc.merge(how), edit: true)
          when 'grid_table' then Job.new(name: 'create_table', args: doc.merge(given(args, 'range' => 'vung', 'name' => 'ten')), edit: true)
          when 'grid_chart' then Job.new(name: 'insert_chart', args: doc.merge(given(args, 'range' => 'vung', 'type' => 'loai', 'title' => 'tieu_de', 'at' => 'o')), edit: true)
          when 'grid_commands' then Job.new(name: 'list_commands', args: { 'search' => args['tim'].to_s }, shape: method(:allowed))
          when 'grid_command' then command(args['lenh'].to_s.strip, Craft.parsed(args['tham_so']), doc)
          when 'grid_undo' then Job.new(name: 'undo', args: doc.merge('steps' => [args['buoc'].to_i, 1].max), edit: true)
          when 'grid_save'
            return Job.new(name: 'save_workbook', args: doc, edit: true, own: ['inspect_workbook', doc, ->(info) { info['path'] }]) if args['duong_dan'].to_s.strip.empty?
            # GridCraft 0.20 xuất PDF bằng phông không có chữ tiếng Việt: chữ ộ, ủ, Đ mất hẳn mà không báo
            raise No, 'Chưa làm gì. PDF do GridCraft xuất bị mất chữ tiếng Việt có dấu. Lưu .xlsx rồi nhờ người dùng mở bằng Excel hoặc GridCraft để in ra PDF.' if args['duong_dan'].to_s =~ /\.pdf\s*\z/i

            file = Craft.writing(args['duong_dan'], SAVES)
            Job.new(name: 'save_workbook', args: doc.merge('path' => file), edit: true, writes: [file])
          end
        end

        private

        def given(args, names)
          names.map { |real, mine| [real, args[mine]] unless args[mine].nil? || args[mine] == '' }.compact.to_h
        end

        def can?(id)
          id =~ GROUPS && !CLOSED.include?(id)
        end

        def command(id, params, doc)
          raise No, "Lệnh #{id} không dùng được ở đây. Mở, lưu file thì dùng grid_open, grid_save; macro, script, Python, liên kết thì khung chat không cho." unless can?(id)

          params = params.dup
          params['path'] = Craft.reading(params['path'], LOADS[id]) if LOADS.key?(id) && params['path']
          strange = params.keys.find { |key| key =~ FILE_WORD && !(key == 'path' && LOADS.key?(id)) }
          raise No, "Lệnh #{id} không nhận #{strange} ở đây." if strange

          Job.new(name: 'execute_command', args: doc.merge('command' => id, 'params' => params), edit: true)
        end

        def allowed(found)
          found.is_a?(Array) ? found.select { |one| can?(one['id'].to_s) }.first(40).map { |one| one.slice('id', 'label', 'params') } : found
        end
      end

      class Pdf < App
        PAPER = Craft.number('Số doc mà pdf_open trả về')
        PICTURES = %w[.png .jpg .jpeg .tif .tiff .bmp .gif].freeze
        TOOLS = [
          Craft.tool('pdf_open', 'Mở một file PDF trong thư mục đã chọn, trả về số doc. Chạy ngầm. PDF có mật khẩu thì chưa mở được.', ['duong_dan'], duong_dan: Craft.text('Tên file hoặc đường dẫn')),
          Craft.tool('pdf_info', 'Xem PDF đang mở: số trang, khổ giấy, dấu trang, phông. Bỏ trống doc thì liệt kê các PDF đang mở.', [], doc: PAPER),
          Craft.tool('pdf_text', 'Lấy chữ trong PDF.', ['doc'], doc: PAPER, trang: Craft.list(Craft.number, 'Số trang, bỏ trống là tất cả')),
          Craft.tool('pdf_find', 'Tìm một cụm chữ, trả về trang và vị trí.', %w[doc tim], doc: PAPER, tim: Craft.text),
          Craft.tool('pdf_view', 'Xem hình một trang.', %w[doc trang], doc: PAPER, trang: Craft.number, dpi: Craft.number('Mặc định 72, chữ nhỏ thì 110 tới 150')),
          Craft.tool('pdf_combine', 'Gộp nhiều file PDF, ảnh theo thứ tự thành một file mới.', %w[cac_file ra], cac_file: Craft.list(Craft.text, 'Các file theo thứ tự'),
                     trang: Craft.list(Craft.text, 'Trang lấy của từng file, ví dụ "1-3,5"; chuỗi trống là lấy hết. Bỏ hẳn thì lấy hết mọi file.'), ra: Craft.text('Tên file PDF mới')),
          Craft.tool('pdf_split', 'Tách PDF đang mở thành nhiều file vào một thư mục mới.', %w[doc thu_muc], doc: PAPER, moi: Craft.number('Mỗi file bao nhiêu trang'),
                     truoc: Craft.list(Craft.number, 'Hoặc: các trang bắt đầu một phần mới'), thu_muc: Craft.text('Tên thư mục mới')),
          Craft.tool('pdf_tools', 'Tìm việc khác PdfCraft làm được, để gọi bằng pdf_run: xoay, xoá, chèn trang, đóng dấu, đánh số, ghi chú, đo, giảm dung lượng, xuất Word, ảnh...', [],
                     tim: Craft.text('Từ tiếng Anh, ví dụ rotate, watermark, export'), ten: Craft.text('Tên một việc, để xem đủ tham số trước khi gọi')),
          Craft.tool('pdf_run', 'Chạy một việc tìm được bằng pdf_tools. Sửa chỉ nằm trong bộ nhớ tới khi pdf_save.', ['ten'], ten: Craft.text('Ví dụ page_rotate'), tham_so: Craft.text('Object JSON theo input_schema của việc đó')),
          Craft.tool('pdf_undo', 'Lùi lần sửa gần nhất của một PDF.', ['doc'], doc: PAPER),
          Craft.tool('pdf_save', 'Lưu PDF đang mở. File đang có thì khung chat hỏi người dùng, nên cứ đặt tên mới trừ khi họ bảo lưu đè.', ['doc'], doc: PAPER, duong_dan: Craft.text('Tên file .pdf mới. Bỏ trống là lưu vào chính file đang mở.')),
          Craft.tool('pdf_close', 'Đóng một PDF.', ['doc'], doc: PAPER, bo: Craft.yes('Bỏ phần chưa lưu'))
        ].freeze
        LOOKS = %w[doc_list doc_info page_render text_extract text_find text_word_count bookmark_list bookmark_suggest form_fields doc_hidden_info doc_audit_redactions content_list link_list measure_info measure_list
                   comment_list doc_compare print_readiness page_images text_lines text_paragraphs doc_audit_space doc_backdrops ocr_status].freeze
        EDITS = %w[text_replace text_edit page_rotate page_delete page_move page_reverse page_insert_blank page_duplicate page_number page_set_box page_enhance_scan bookmark_add bookmark_rename bookmark_delete
                   bookmark_move bookmark_set_page bookmark_from_text_styles form_fill form_reset doc_set_info redact_mark redact_apply redact_clear doc_remove_hidden content_update content_delete page_add_text
                   comment_add comment_reply comment_edit comment_delete comments_hide link_add link_delete measure_distance measure_perimeter measure_area measure_scale doc_header_footer doc_remove_marks
                   doc_flatten doc_convert_colours edit_undo edit_redo].freeze
        # Việc đọc thêm file, và việc ghi ra file: tham số nào là đường dẫn
        LOADS = { 'page_insert_file' => ['path', %w[.pdf]], 'page_replace' => ['path', %w[.pdf]], 'page_add_image' => ['path', PICTURES], 'doc_watermark' => ['file', PICTURES + %w[.pdf]],
                  'doc_background' => ['file', PICTURES + %w[.pdf]], 'doc_create' => ['paths', PICTURES] }.freeze
        MAKES = { 'page_extract' => ['out', %w[.pdf]], 'doc_export_text' => ['path', %w[.txt]], 'doc_export_office' => ['path', %w[.docx .pptx .rtf .html .md]], 'doc_reduce' => ['path', %w[.pdf]],
                  'doc_optimize' => ['path', %w[.pdf]], 'comments_summarize' => ['out', %w[.pdf]], 'doc_compare_report' => ['path', %w[.pdf]], 'measure_export' => ['out', %w[.csv]],
                  'image_save' => ['path', %w[.png .jpg]], 'ocr_recognize' => ['out', %w[.pdf]] }.freeze
        FOLDERS = { 'doc_export_images' => 'folder', 'doc_export_all_images' => 'folder' }.freeze
        # Tham số trỏ tới file. bookmark_* cũng có path, nhưng đó là vị trí trong cây dấu trang
        FILE_WORDS = %w[path paths file files folder out out_dir directories].freeze
        KNOWN = (LOOKS + EDITS + LOADS.keys + MAKES.keys + FOLDERS.keys).freeze

        def id; 'pdf'; end
        def about; 'PDF'; end
        def label; 'PdfCraft'; end

        def job(name, args)
          doc = { 'doc' => args['doc'].to_i }
          case name
          when 'pdf_open' then Job.new(name: 'doc_open', args: { 'path' => Craft.reading(args['duong_dan'], %w[.pdf]) })
          when 'pdf_info' then args['doc'] ? Job.new(name: 'doc_info', args: doc) : Job.new(name: 'doc_list', args: {})
          when 'pdf_text' then Job.new(name: 'text_extract', args: args['trang'].to_a.empty? ? doc : doc.merge('pages' => args['trang']))
          when 'pdf_find' then Job.new(name: 'text_find', args: doc.merge('query' => args['tim'].to_s, 'limit' => 60))
          when 'pdf_view' then Job.new(name: 'page_render', args: doc.merge('page' => args['trang'].to_i, 'dpi' => (args['dpi'] || 72).to_i.clamp(20, 200)))
          when 'pdf_combine'
            files = args['cac_file'].to_a.map { |file| Craft.reading(file, %w[.pdf] + PICTURES) }
            raise No, 'Cần từ hai file trở lên.' if files.size < 2

            out = Craft.writing(args['ra'], %w[.pdf])
            pages = args['trang'].to_a.map { |one| one.to_s.strip.empty? ? nil : one.to_s }
            Job.new(name: 'doc_combine', args: { 'paths' => files, 'out' => out }.merge(pages.empty? ? {} : { 'pages' => pages }), edit: true, writes: [out])
          when 'pdf_split'
            how = args['truoc'].to_a.empty? ? { 'every' => [args['moi'].to_i, 1].max } : { 'before' => args['truoc'] }
            folder = Craft.new_folder(args['thu_muc'])
            Job.new(name: 'doc_split', args: doc.merge(how).merge('out_dir' => folder), edit: true, folder: folder)
          when 'pdf_tools' then Job.new(name: 'tool_search', args: args['ten'].to_s.empty? ? { 'query' => args['tim'].to_s } : { 'name' => known(args['ten'].to_s) }, shape: method(:allowed))
          when 'pdf_run' then other(known(args['ten'].to_s), Craft.parsed(args['tham_so']))
          when 'pdf_undo' then Job.new(name: 'edit_undo', args: doc, edit: true)
          when 'pdf_close' then Job.new(name: 'doc_close', args: doc.merge('discard_changes' => args['bo'] == true), edit: args['bo'] == true)
          when 'pdf_save'
            return Job.new(name: 'doc_save', args: doc, edit: true, own: ['doc_info', doc, ->(info) { info.dig('document', 'path') }]) if args['duong_dan'].to_s.strip.empty?

            file = Craft.writing(args['duong_dan'], %w[.pdf])
            Job.new(name: 'doc_save', args: doc.merge('path' => file), edit: true, writes: [file])
          end
        end

        private

        # Danh sách công cụ dài hơn 200, chỉ cần bản gọn; gọi theo tên thì vẫn đủ
        def extra
          super + ['--compact']
        end

        def known(name)
          KNOWN.include?(name) ? name : raise(No, "Việc #{name} không dùng được ở đây. Tìm việc khác bằng pdf_tools; chữ ký số, mật khẩu, in, chạy script thì người dùng tự làm trong PdfCraft.")
        end

        def other(name, params)
          params = params.dup
          job = Job.new(name: name, args: params, edit: !LOOKS.include?(name), writes: [])
          key, kinds = LOADS[name]
          if key && params[key]
            files = Array(params[key]).map { |file| Craft.reading(file, kinds) }
            params[key] = params[key].is_a?(Array) ? files : files.first
          end
          out, types = MAKES[name]
          job.writes = [params[out] = Craft.writing(params[out], types)] if out && (params[out] || name != 'page_extract' && name != 'ocr_recognize')
          job.folder = params[FOLDERS[name]] = Craft.new_folder(params[FOLDERS[name]]) if FOLDERS[name]
          strange = (params.keys & FILE_WORDS) - [key, out, FOLDERS[name]]
          strange -= ['path'] if name.start_with?('bookmark_')
          raise No, "Việc #{name} không nhận #{strange.join(', ')} ở đây." if strange.any?

          job
        end

        def allowed(found)
          return found['tool'] || found unless found.is_a?(Hash) && found['tools']

          found['tools'].select { |one| KNOWN.include?(one['name']) }.first(30).map { |one| one.slice('name', 'description').merge('description' => one['description'].to_s[0, 220]) }
        end
      end
    end
  end
end
