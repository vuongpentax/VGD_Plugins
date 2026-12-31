# encoding: UTF-8
# Phần chat của bong bóng chung cho SketchUp, 3ds Max, AutoCAD. Dùng đúng mã khung chat của plugin SketchUp (thư mục chat/), chạy bằng Ruby đi kèm.
#   rubyw khung.rb <số cửa sổ> [gon]      do cửa sổ (window/Khung.cs) mở; 0 hoặc bỏ trống là không có cửa sổ, chỉ khi test. gon: thu gọn sẵn
# Nói với cửa sổ qua stdin, stdout, mỗi dòng một việc:
#   TRANG "<địa chỉ>"  trang đã sẵn sàng.   HIEN  đang chờ người dùng, phải thấy được khung.   LEN  đưa khung lên trước để gõ chữ.
#   BAO {...}  hiện thông báo của Windows (notice.rb).
#   TAT  người dùng bấm tắt hẳn bong bóng: cửa sổ đóng, rồi bên này thoát theo.
#   PHANMEM <số>  bao nhiêu cửa sổ SketchUp, 3ds Max, AutoCAD đang mở.   Bên kia đóng stdin là tắt.
require 'json'

# Ruby đi kèm không có RubyGems
WINDOWS = RUBY_PLATFORM.match?(/mingw|mswin/)
HERE = __dir__.dup.force_encoding('UTF-8')
CHAT = [File.join(HERE, '..', 'chat'), File.join(HERE, '..', '..', '..', 'plugins', 'VGD_AI_Chat', 'runtime', 'vgd_ai_chat')].map { |dir| File.expand_path(dir) }.find { |dir| File.directory?(dir) }

require File.join(HERE, 'ui.rb')
# Cùng danh sách, cùng thứ tự nạp như trong SketchUp
File.read(File.join(CHAT, 'main.rb'), encoding: 'UTF-8')[/CODE_FILES = %w\[([^\]]+)\]/, 1].split.each { |name| require File.join(CHAT, "#{name}.rb") }
%w[page craft craft_kits office design apps parts man_hinh max_window panel_tools su_side han_muc chuyen_file nghe panel phone phone_menu phone_file phone_watch phone_voice phone_room voice_room doc doc_room queue_room notice jobs jobs_room lam_tiep nhat_ky brief brief_room rooms clear_room window_dock cap_nhat].each { |name| require File.join(HERE, "#{name}.rb") }

module VGD
  module AiChat
    # Vòng chạy chính: trang và timer
    class Host
      LAST_CALL = 10

      def initialize(window, folded)
        @folded = folded
        $stdin.set_encoding('UTF-8')
        $stdout.sync = true
        WinWindow.sharp! if WINDOWS
        Shared.app = 'chung'
        @page = Page.new(File.join(CHAT, 'ui'))
        UI::HtmlDialog.page = @page
        UI::HtmlDialog.on_front = -> { say('HIEN') }
        UI.log = ->(error) { log(error) }
        UI::Windows.owner = window
        # Một cửa sổ, một chỗ đặt khung cho mọi đoạn chat
        dock = ->(_, on_fail) { @dock ||= ScreenDock.new(window, -> { @rooms.now.redraw_tray }, on_fail) } unless window.zero?
        @rooms = Rooms.new(on_open: ->(count) { say("PHANMEM #{@open = count}") unless count == @open }) do |rooms, first|
          Panel.new(rooms, first: first, dock: dock, on_quit: -> { say('TAT') }, on_type: -> { say('LEN') }, on_notice: ->(notice) { say("BAO #{JSON.generate(notice)}") })
        end
      end

      def run
        # Bên mở đóng đầu vào, hoặc tắt ngang, thì tắt theo
        Thread.new do
          nil while $stdin.gets
        ensure
          @over = true
          # Vòng chính có thể đang kẹt ở bảng chọn thư mục còn mở
          sleep LAST_CALL
          exit!
        end
        @rooms.phone = @phone = Phone.new(@rooms)
        @rooms.updater = @updater = Updater.new(@rooms) { say('TAT') }
        @rooms.show
        @dock&.fold(true) if @folded
        say("TRANG #{JSON.generate(@page.address)}")
        until @over
          @page.wait([UI.next_timer, 0.05].min)
          @page.tick
          UI.run_timers
          quietly { @phone.tick }
          quietly { @updater.tick }
        end
      ensure
        @phone&.shutdown
        @rooms&.shutdown
        @page&.close
        # Chương trình vừa bị dừng có thể còn giữ tệp một lúc
        5.times { Dir.exist?(File.join(Store.root, "run_#{Process.pid}")) ? (sleep 0.3; Store.remove_run_dir) : break }
        # Luồng đang chờ Telegram, GitHub trả lời, đang tải gói giọng nói thì không cắt ngang được, đừng để chương trình nằm chờ nó
        exit! if $!.nil? && (@phone&.alive? || @updater&.alive? || Listen.busy? || Speak.busy?)
      end

      private

      # Phần điện thoại, phần cập nhật có hỏng thì khung chat vẫn chạy
      def quietly
        yield
      rescue StandardError => e
        log(e)
      end

      def say(line)
        $stdout.puts(line)
      rescue SystemCallError, IOError
        @over = true
      end

      # Lỗi ghi vào một tệp nhỏ trong thư mục dữ liệu, không có nội dung chat
      def log(error)
        file = File.join(Store.root, 'khung_loi.txt')
        File.write(file, "#{Time.now.strftime('%d/%m/%Y %H:%M:%S')} #{error.class}: #{error.message[0, 300]}\n#{Array(error.backtrace).first(6).join("\n")}\n\n", mode: File.size?(file).to_i > 200_000 ? 'w' : 'a', encoding: 'UTF-8')
      rescue SystemCallError
        nil
      end
    end
  end
end

begin
  VGD::AiChat::Host.new(ARGV.first.to_i, ARGV[1] == 'gon').run
rescue StandardError, LoadError => e
  UI::Windows.message("Bong bóng chat không mở được.\n#{e.message}", 0) if WINDOWS
  raise
end
