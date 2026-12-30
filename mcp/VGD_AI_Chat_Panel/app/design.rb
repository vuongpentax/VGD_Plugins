# encoding: UTF-8

module VGD
  module AiChat
    # CorelDRAW (và phần mềm thiết kế khác) đang mở trên máy: đi cùng đường với Office (office.rb), chương trình con ở app/design. Tắt sẵn, bật từng phần mềm.
    # Bot chỉ gọi được các việc khai ở đây, không gửi mã chạy trong phần mềm. Bản trước khi sửa cất ở sao_luu/Thiet ke.
    module DesignApps
      GROUP = 'Thiet ke'.freeze
      PREFIX = 'app'.freeze
      FILE = OfficeApps::FILE
      NUMBER = { 'type' => 'number' }.freeze

      class << self
        def room
          File.join(Store.root, 'sao_luu', GROUP).tap { |dir| FileUtils.mkdir_p(dir) }
        end

        def tool(name, about, needed = [], **inputs)
          Craft.tool(name, about, needed, **inputs)
        end

        # Công cụ chung cho phần mềm nào đang bật
        def shared(apps)
          which = { 'type' => 'string', 'enum' => apps.map(&:id) }
          more = apps.flat_map { |app| app.class::SAVE_MORE.to_a }.uniq.to_h
          [
            tool('app_open', "Mở file trong #{apps.map(&:label).join(', ')} cho người dùng thấy, hoặc tạo file mới (bỏ trống duong_dan). File đang mở rồi thì khỏi gọi.", ['app'],
                 app: which, duong_dan: Craft.text("Đuôi #{apps.flat_map { |app| app.class::OPENS }.uniq.join(' ')}")),
            tool('app_save', 'Lưu file đang mở, chỉ khi người dùng nhờ. Bỏ trống duong_dan là lưu vào chính file đó; có duong_dan thì lưu tên khác hoặc xuất ra đuôi đó.', ['app'],
                 app: which, tep: FILE, duong_dan: Craft.text(apps.map { |app| "#{app.label}: #{app.class::SAVES.join(' ')}" }.join('; ')), **more)
          ]
        end

        # Tiêu đề các cửa sổ của một chương trình, cửa sổ trên cùng đứng trước. nil là chương trình đó không có cửa sổ nào
        def windows_of(exe)
          long, pointer, int = Fiddle::TYPE_LONG_LONG, Fiddle::TYPE_VOIDP, Fiddle::TYPE_INT
          user = Fiddle.dlopen('user32')
          kernel = Fiddle.dlopen('kernel32')
          @next ||= Fiddle::Function.new(user['FindWindowExW'], [long, long, pointer, pointer], long)
          @title ||= Fiddle::Function.new(user['GetWindowTextW'], [long, pointer, int], int)
          @owner ||= Fiddle::Function.new(user['GetWindowThreadProcessId'], [long, pointer], int)
          @look ||= Fiddle::Function.new(kernel['OpenProcess'], [int, int, int], long)
          @image ||= Fiddle::Function.new(kernel['QueryFullProcessImageNameW'], [long, int, pointer, pointer], int)
          @done ||= Fiddle::Function.new(kernel['CloseHandle'], [long], int)
          names = Hash.new { |all, pid| all[pid] = image(pid) }
          found = nil
          window = 0
          2000.times do
            window = @next.call(0, window, nil, nil)
            break if window.zero?
            next unless WinWindow.shown?(window)

            pid = "\0".b * 4
            @owner.call(window, pid)
            next unless names[pid.unpack1('L')].casecmp?(exe)

            found ||= []
            text = "\0".b * 2048
            size = @title.call(window, text, 1024)
            found << wide(text, size) if size.positive?
          end
          found
        end

        private

        # Tên tệp chạy của một tiến trình. 0x1000: chỉ hỏi được tên
        def image(pid)
          handle = @look.call(0x1000, 0, pid)
          return '' if handle.zero?

          text = "\0".b * 2048
          size = [1024].pack('L')
          good = @image.call(handle, 0, text, size)
          @done.call(handle)
          good.zero? ? '' : wide(text, size.unpack1('L')).split('\\').last.to_s
        end

        def wide(text, size)
          text[0, size * 2].force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace)
        end
      end

      class App < OfficeApps::App
        CUT = 'Phần nối vừa tắt giữa chừng nên chưa biết đã làm tới đâu. Xem lại file trước khi làm tiếp.'.freeze
        SAVE_MORE = {}.freeze
        # Phần hướng dẫn cho bot (huong_dan)
        PART = nil

        def family
          DesignApps
        end

        def titles
          names_in(titles_now.to_a)
        end

        # Có phần mềm không ghi tên file lên tiêu đề cửa sổ
        def open_line
          now = titles_now
          return "#{label} chưa mở" unless now

          open = names_in(now)
          open.empty? ? "#{label} đang chạy" : "#{label} đang mở #{open.first(8).join(', ')}"
        end

        private

        def titles_now
          WINDOWS ? DesignApps.windows_of(self.class::EXE) : nil
        rescue StandardError
          nil
        end

        def names_in(_titles)
          []
        end

        # Bản cũ có khi chỉ ghi tên kèm số bản
        def registered?
          return true if super
          return false unless WINDOWS

          self.class::NUMBERS.any? do |number|
            Win32::Registry::HKEY_CLASSES_ROOT.open("#{self.class::ID}.#{number}\\CLSID") { true }
          rescue StandardError
            false
          end
        end
      end

      # Phần mềm vẽ vector: Corel, Illustrator dùng chung một bộ việc, để bot làm giống nhau ở hai bên
      class Vector < App
        PART = 've'.freeze
        INSERTS = %w[.svg .pdf .ai .eps .dxf .dwg .png .jpg .jpeg .tif .tiff .bmp .psd].freeze
        JOBS = %w[chu khung elip duong nhap dim sua_chu dat doi xoay lat kieu chep xoa nhom bo_nhom han tru giao vien_ngoai thanh_net thu_tu doi_ten doi_lop trang_moi kho_trang].freeze
        PAGE = Craft.number('Số trang, bỏ trống là trang đang xem')
        COLOR = Craft.text('#RRGGBB, hoặc C,M,Y,K (0 tới 100), hoặc none')
        SAVE_MORE = { trang: Craft.number('Chỉ xuất trang này'), thanh_net: Craft.yes('Chữ trong file xuất ra thành nét, chỉ khi người dùng bảo'), dpi: Craft.number('Cho .png .jpg, mặc định 150'), doi_cu: Craft.number('Lưu cho bản cũ mở được: số bản') }.freeze
        SHAPES = { 'type' => 'array', 'items' => { 'type' => 'string' } }.freeze
        WAYS = 'Làm các việc theo thứ tự, dừng ở việc lỗi đầu tiên. mm, gốc ở góc dưới bên trái trang, y hướng lên; x, y là góc dưới bên trái của hình. hinh: mã số hoặc tên, tên vừa đặt ở việc trước dùng được ngay. ' \
               'chu: y là chân chữ, x theo canh; cao_hoa là chiều cao chữ hoa mm, hoặc co_chu là pt. duong: đường kiểu SVG (M L H V C Q A Z) theo mm, y hướng lên nên cờ sweep 1 của A là ngược chiều kim đồng hồ. dat: đặt vào x, y, rong, cao, cho một cạnh thì giữ tỷ lệ. doi: dời dx, dy. ' \
               'chep: so bản, mỗi bản cách dx, dy. han, tru, giao: gộp, lấy hình đầu trừ các hình sau, phần chung. vien_ngoai: đường chạy quanh cách ra cach mm, số âm là vào trong. ' \
               'dim: từ x, y tới x2, y2, gia_tri ngang, doc, xien, cach là đường kích thước cách ra. lat: gia_tri ngang, doc. thu_tu: gia_tri tren, duoi. kieu: đổi mau, vien. thanh_net: chữ thành nét, chỉ khi người dùng bảo.'.freeze

        def self.tools_for(id, label)
          fields = { 'viec' => { 'type' => 'string', 'enum' => JOBS }, 'hinh' => SHAPES, 'ten' => Craft.text('Đặt tên'), 'lop' => Craft.text('Chưa có thì tạo') }
          %w[x y rong cao].each { |name| fields[name] = NUMBER }
          fields.merge!('bo' => { 'type' => 'number', 'description' => 'Bo góc khung' }, 'chu' => Craft.text, 'font' => Craft.text, 'co_chu' => NUMBER, 'cao_hoa' => NUMBER, 'dam' => { 'type' => 'boolean' }, 'nghieng' => { 'type' => 'boolean' },
                        'canh' => { 'type' => 'string', 'enum' => %w[left center right] }, 'mau' => COLOR, 'vien' => Craft.text('Màu viền'), 'day_vien' => { 'type' => 'number', 'description' => 'mm' }, 'trong_suot' => { 'type' => 'number', 'description' => 'Phần trăm' },
                        'duong' => Craft.text, 'goc' => { 'type' => 'number', 'description' => 'Độ, ngược chiều kim đồng hồ' })
          %w[dx dy so cach x2 y2].each { |name| fields[name] = NUMBER }
          fields.merge!('gia_tri' => Craft.text, 'duong_dan' => Craft.text('File để nhap'))
          [
            DesignApps.tool("#{id}_info", "Xem file #{label} đang mở: khổ trang, lớp, hình đang chọn, đã lưu chưa.", [], font: Craft.text('Tìm font có trong máy theo tên này'), tep: FILE),
            DesignApps.tool("#{id}_read", 'Đọc các hình trên trang: mã số, loại, tên, vị trí, cỡ, chữ, font, màu. tim: tìm theo chữ hoặc tên. hinh: chỉ các hình này, một nhóm thì kể hình bên trong.', [],
                            trang: PAGE, lop: Craft.text('Chỉ lớp này'), tim: Craft.text, hinh: SHAPES, tu: Craft.number('Từ hình thứ mấy'), tep: FILE),
            DesignApps.tool("#{id}_view", 'Xem ảnh một trang, hoặc phóng gần vài hình (hinh). Sửa xong thì xem lại trước khi báo xong.', [], trang: PAGE, hinh: SHAPES, tep: FILE),
            DesignApps.tool("#{id}_edit", WAYS, ['cac_viec'], cac_viec: Craft.list({ 'type' => 'object', 'properties' => fields, 'required' => ['viec'] }, 'Gộp nhiều việc một lần'), trang: PAGE, tep: FILE)
          ].freeze
        end
      end

      class Corel < Vector
        ID = 'CorelDRAW.Application'.freeze
        EXE = 'CorelDRW.exe'.freeze
        NUMBERS = (14..40).freeze
        OPENS = %w[.cdr .cdt].freeze
        SAVES = %w[.cdr .pdf .svg .png .jpg .ai .eps .dxf].freeze
        LOOKS = %w[corel_info corel_read corel_view].freeze
        TOOLS = tools_for('corel', 'CorelDRAW')

        def id; 'corel'; end
        def label; 'CorelDRAW'; end
        def about; 'bản vẽ, bảng hiệu đang mở'; end

        private

        # "CorelDRAW 2024 (64-Bit) - D:\Bảng hiệu\bang.cdr*"
        def names_in(titles)
          titles.map { |title| title[/\ACorelDRAW\b.*?\s[-–—]\s+\[?(.+?)\]?\s*\*?\s*\z/, 1].to_s.split(/[\\\/]/).last.to_s }.reject(&:empty?).uniq
        end
      end

      # Xong app nào thì thêm app đó
      ALL = [Corel].freeze
    end
  end
end
