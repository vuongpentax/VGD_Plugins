# encoding: UTF-8
# Phần chat của khung VGD AI Chat trong 3ds Max, AutoCAD. Dùng đúng mã khung chat của plugin SketchUp (thư mục chat/), chạy bằng Ruby đi kèm.
#   rubyw khung.rb max|cad      biến môi trường VGD_KHUNG (JSON): pid của phần mềm, với 3ds Max có thêm port, key của phần nối (vgd_max_mcp/ve.py);
#                               cua_so: số cửa sổ khi khung là cửa sổ riêng (window/)
# Nói với bên mở nó qua stdin, stdout, mỗi dòng một việc:
#   ra:  TRANG "<địa chỉ>"  trang đã sẵn sàng.   HIEN  đưa khung ra trước, vì đang chờ người dùng.
#   vào: VUNG <trái> <trên> <rộng> <cao>  chỗ của vùng nhìn trong cửa sổ 3ds Max.   Đóng stdin là tắt.
require 'json'

given = JSON.parse(ENV.delete('VGD_KHUNG') || '{}')
app = ARGV.first
abort 'Chương trình này do 3ds Max hoặc AutoCAD mở.' unless %w[max cad].include?(app) && given['pid'].to_i.positive?

# Ruby đi kèm không có RubyGems
WINDOWS = RUBY_PLATFORM.match?(/mingw|mswin/)
HERE = __dir__.dup.force_encoding('UTF-8')
CHAT = [File.join(HERE, '..', 'chat'), File.join(HERE, '..', '..', '..', 'plugins', 'VGD_AI_Chat', 'runtime', 'vgd_ai_chat')].map { |dir| File.expand_path(dir) }.find { |dir| File.directory?(dir) }

require File.join(HERE, 'ui.rb')
# Cùng danh sách, cùng thứ tự nạp như trong SketchUp
File.read(File.join(CHAT, 'main.rb'), encoding: 'UTF-8')[/CODE_FILES = %w\[([^\]]+)\]/, 1].split.each { |name| require File.join(CHAT, "#{name}.rb") }
%w[page home panel_tools panel window_dock].each { |name| require File.join(HERE, "#{name}.rb") }

module VGD
  module AiChat
    # Vòng chạy chính: trang, timer, và canh phần mềm chứa khung còn mở không
    class Host
      WATCH = 1

      def initialize(app, given)
        @pid = given['pid'].to_i
        $stdin.set_encoding('UTF-8')
        $stdout.sync = true
        WinWindow.sharp! if WINDOWS
        Shared.app = app
        Standards.guide_file = File.join(HERE, "#{app}.md")
        @page = Page.new(File.join(CHAT, 'ui'))
        UI::HtmlDialog.page = @page
        UI::HtmlDialog.on_front = -> { say('HIEN') }
        UI.log = ->(error) { log(error) }
        home = app == 'max' ? Home::Max.new(given) : Home::Cad.new(@pid)
        others = [Home::SketchUp.new, app == 'max' ? Links::Cad.new : Links::Max.new]
        @panel = Panel.new(home, others, dock: WindowDock.maker(app, @pid, given['cua_so'].to_i))
      end

      def run
        # Bên mở đóng đầu vào, hoặc tắt ngang, thì tắt theo
        Thread.new do
          while (line = $stdin.gets)
            WindowDock.area = line.split.drop(1).map(&:to_i) if line.start_with?('VUNG ')
          end
        ensure
          @over = true
        end
        UI.start_timer(WATCH, true) { @over = true unless Store.running?(@pid) }
        UI.start_timer(5, false) { StandardsSync.check }
        @panel.show
        say("TRANG #{JSON.generate(@page.address)}")
        until @over
          @page.wait([UI.next_timer, 0.05].min)
          @page.tick
          UI.run_timers
        end
      ensure
        @panel&.close
        @page&.close
        # Chương trình vừa bị dừng có thể còn giữ tệp một lúc
        5.times { Dir.exist?(File.join(Store.root, "run_#{Process.pid}")) ? (sleep 0.3; Store.remove_run_dir) : break }
      end

      private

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
  VGD::AiChat::Host.new(app, given).run
rescue StandardError, LoadError => e
  UI::Windows.message("Khung chat không mở được.\n#{e.message}", 0) if WINDOWS
  raise
end
