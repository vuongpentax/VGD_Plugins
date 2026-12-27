# encoding: UTF-8
# Khung chat với chính hai phần nối thật VGD 3dsMax MCP và VGD AutoCAD MCP. 3ds Max, AutoCAD, SketchUp vẫn là giả.
#   VGD_MCP_DIR=<thư mục mcp> ruby dev/test_links_real.rb
# Phần 3ds Max cần Python 3, chạy được trên mọi máy. Phần AutoCAD chỉ chạy trên Windows của GitHub Actions, vì có cài vào thư mục người dùng.
require 'json'
require 'tmpdir'
require 'open3'
require 'fileutils'
require 'timeout'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
MCP = File.expand_path(ENV.fetch('VGD_MCP_DIR'))
CAD = Gem.win_platform? && ENV['GITHUB_ACTIONS'] == 'true'
PYTHON = Gem.win_platform? ? 'python' : 'python3'
ENV['LOCALAPPDATA'] = Dir.mktmpdir unless CAD
ENV['USERPROFILE'] = ENV['LOCALAPPDATA'] unless CAD
require File.join(__dir__, 'fake_sketchup.rb')

module ClaudeChatRealLinksTest
  C = VGD::ClaudeChat
  @fails = []

  # Bấm nút trong ô hỏi của phần nối AutoCAD
  module Box
    if CAD
      require 'fiddle/import'
      extend Fiddle::Importer
      dlload 'user32'
      extern 'void* FindWindowW(void*, void*)'
      extern 'void* FindWindowExW(void*, void*, void*, void*)'
      extern 'long SendMessageW(void*, unsigned int, void*, void*)'
      extern 'int PostMessageW(void*, unsigned int, void*, void*)'
    end

    def self.wide(text)
      "#{text}\0".encode('UTF-16LE')
    end

    def self.open?
      !FindWindowW(nil, wide('Claude xin phép')).null?
    end

    def self.button(parent, words)
      child = FindWindowExW(parent, nil, nil, nil)
      until child.null?
        text = "\0" * 1024
        SendMessageW(child, 0x0D, 512, text)
        return child if text.force_encoding('UTF-16LE').encode('UTF-8').delete("\0") == words

        found = button(child, words)
        return found if found

        child = FindWindowExW(parent, child, nil, nil)
      end
      nil
    end

    def self.press(words)
      found = button(FindWindowW(nil, wide('Claude xin phép')), words)
      found && PostMessageW(found, 0xF5, nil, nil)
    end
  end

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      $stdout.flush
      @fails << name unless ok
    end

    def until_true(seconds = 40)
      Timeout.timeout(seconds) do
        until yield
          UI.timer&.call
          sleep 0.01
        end
      end
      true
    rescue Timeout::Error
      false
    end

    def dialog
      @chat.instance_variable_get(:@dialog)
    end

    def tools
      @chat.instance_variable_get(:@tools)
    end

    def send_text(text)
      C::WinProcess.scripts = [[{ 'type' => 'system', 'subtype' => 'init', 'session_id' => 'p1' }] + [:wait] * 100_000]
      dialog.callbacks['send'].call(nil, text, [])
    end

    # Khối: bấm gì đó trong lúc công cụ đang chờ
    def call(name, args = {})
      got = nil
      tools.call(name, args) { |result| got = result }
      yield if block_given?
      until_true { got } ? [got['content'].map { |part| part['text'] }.compact.join("\n"), got['isError'], got['content']] : ["không có trả lời: #{name}", true, []]
    end

    def max(order)
      @max_in.puts(order)
      Timeout.timeout(20) { @max_out.gets.to_i }
    end

    def run
      C::WinProcess.prompts = []
      C::WinProcess.commands = []
      program = File.join(ENV['LOCALAPPDATA'], 'claude gia.exe')
      File.write(program, '')
      C::Store.save_setting('claude', program)
      Sketchup.active_model = Sketchup::Model.new('')
      @chat = C::Chat.new
      setup = @chat.instance_variable_get(:@setup)
      setup.define_singleton_method(:check) {}
      setup.define_singleton_method(:state) { 'ready' }
      @chat.show
      max_part
      cad_part if CAD
      @chat.shutdown
      @fails
    end

    def max_part
      @max_in, @max_out, = Open3.popen2({ 'PYTHONUTF8' => '1' }, PYTHON, File.join(__dir__, 'max_that.py'), MCP)
      Timeout.timeout(30) { @max_out.gets }
      dialog.callbacks['link_on'].call(nil, 'max', true)
      send_text('vẽ trong 3ds Max')
      check '3ds Max: có công cụ ngay tin đầu', tools.list.map { |t| t['name'] }.count { |n| n.start_with?('max_') } >= 7, C::WinProcess.prompts.last
      said, bad = call('max_scene_info')
      check '3ds Max: xem cảnh, kèm hướng dẫn của bên đó', !bad && said.include?('<huong_dan>'), said[0, 300]
      box = { 'viec' => 'thử', 'mon' => [{ 'ten' => 'Tủ', 'co' => [600, 400, 700], 'o' => [[0, 0, 0]] }] }
      before = max('mon')
      _, bad = call('max_build', box) { until_true { max('hoi') == 1 } && max('khong') }
      check '3ds Max: bấm Không bên đó thì không vẽ', bad && max('mon') == before
      said, bad = call('max_build', box) { until_true { max('hoi') == 1 } && max('co') }
      check '3ds Max: bấm cho phép bên đó thì vẽ', !bad && max('mon') == before + 1, said
      tools.call('max_build', box) { |_| nil }
      until_true { max('hoi') == 1 }
      dialog.callbacks['stop'].call(nil)
      check '3ds Max: bấm Dừng trong khung chat thì câu hỏi bên đó mất, không vẽ', until_true { max('hoi').zero? } && max('mon') == before + 1
      dialog.callbacks['pick_mode'].call(nil, 'plan')
      send_text('coi')
      said, bad = call('max_run_maxscript', 'code' => 'box()')
      check '3ds Max: cấp Plan không sửa được', bad && said.include?('Plan') && max('mon') == before + 1
      dialog.callbacks['stop'].call(nil)
      dialog.callbacks['pick_mode'].call(nil, 'acceptEdits')
      @max_in.close
      check '3ds Max: đóng thì nói rõ', until_true { dialog.callbacks['links'].call(nil) && false || dialog.events.select { |e| e['type'] == 'links' }.last['list'][0]['problem'] == '3ds Max chưa mở' }
      dialog.callbacks['link_on'].call(nil, 'max', false)
    end

    # In khi hỏng, để biết kẹt ở phần nối, ở cửa sổ đóng vai AutoCAD hay ở khung chat
    def cad_state(cad, home)
      puts "phiên #{cad.instance_variable_get(:@pid).inspect}, còn chạy #{cad.send(:alive?)}, việc số #{cad.instance_variable_get(:@last)}, việc chờ #{@chat.instance_variable_get(:@links).instance_variable_get(:@jobs).map(&:id)}"
      Dir[File.join(C::Store.run_dir, 'cad_*.txt')].each { |file| puts "#{File.basename(file)} #{File.size(file)}: #{File.read(file, encoding: 'UTF-8')[-600..-1]}" }
      puts "việc: #{Dir[File.join(home, 'viec', '*')].map { |file| [File.basename(file), File.size(file)] }}", `tasklist /V /FO CSV | findstr /I "cad_gia VGD_Auto python"`.dup.force_encoding('BINARY').inspect
      cdb = Dir['C:/Program Files (x86)/Windows Kits/10/Debuggers/x64/cdb.exe'].first
      puts "cdb #{cdb.inspect}"
      %w[VGD_AutoCAD_MCP.exe cad_gia.exe].each do |name|
        said, = Open3.capture2e(cdb, '-pv', '-pn', name, '-c', '.loadby sos clr; ~*e !clrstack; ~*k 25; qd') if cdb
        puts "== #{name}", said.to_s.dup.force_encoding('BINARY').gsub(/[^\x20-\x7e\n]/n, '?').lines.reject { |l| l =~ /ModLoad|WARNING|\A\s*\z/ }.first(330).join
      end
    end

    def cad_part
      home = File.join(ENV['LOCALAPPDATA'].tr('\\', '/'), 'VGD_AutoCAD_MCP')
      source = File.join(MCP, 'VGD_AutoCAD_MCP')
      built, = Open3.capture2e('cmd', '/d', '/c', 'CAI_DAT.BAT', '/im', chdir: source)
      check 'AutoCAD: cài được phần nối', File.file?("#{home}/VGD_AutoCAD_MCP.exe"), built
      File.write("#{home}/cai_dat.json", JSON.generate('on' => true))
      fake = File.join(Dir.mktmpdir, 'cad_gia.exe')
      csc = File.join(ENV['WINDIR'], 'Microsoft.NET/Framework64/v4.0.30319/csc.exe')
      refs = 'System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll,System.IO.Compression.dll'
      said, = Open3.capture2e(csc, '/nologo', '/langversion:5', '/codepage:65001', '/main:VGD.AutoCad.Tests', "/out:#{fake.tr('/', '\\')}", "/r:#{refs}",
                              "/resource:#{source}/src/huong_dan.md,huong_dan.md".tr('/', '\\').sub('\\resource', '/resource'), "#{source}/src/*.cs".tr('/', '\\'), "#{source}/dev/Test.cs".tr('/', '\\'))
      check 'AutoCAD: có cửa sổ đóng vai AutoCAD', File.file?(fake), said
      drawing = Process.spawn(fake, PYTHON_PATH, source, 'cua-so')
      sleep 4
      cad = @chat.instance_variable_get(:@links).instance_variable_get(:@all)[1]
      whole = cad.command
      cad.define_singleton_method(:command) { whole + ['--chuong-trinh=cad_gia'] }
      dialog.callbacks['link_on'].call(nil, 'cad', true)
      send_text('vẽ trong AutoCAD')
      check 'AutoCAD: có công cụ ngay tin đầu', tools.list.map { |t| t['name'] }.count { |n| n.start_with?('cad_') } >= 8, C::WinProcess.prompts.last
      said, bad = call('cad_info')
      cad_state(cad, home) if bad
      check 'AutoCAD: xem đúng bản vẽ, chữ Việt không lỗi, kèm hướng dẫn', !bad && said.include?('Mặt bằng.dwg') && said.include?('<huong_dan>'), said[0, 400]
      line = { 'viec' => 'vẽ thử', 'hinh' => [{ 'loai' => 'line', 'diem' => [[0, 0], [3000, 4000]], 'lop' => 'Tường' }] }
      said, bad = call('cad_draw', line) { until_true { Box.open? } && Box.press('Không') }
      check 'AutoCAD: bấm Không thì không vẽ', bad && said.include?('không cho phép'), said
      said, bad = call('cad_draw', line) { until_true { !Box.open? } && until_true { Box.open? } && Box.press('Cho phép lần này') }
      check 'AutoCAD: bấm cho phép thì vẽ', !bad && said.include?('Đã vẽ 1 hình'), said
      tools.call('cad_draw', line) { |_| nil }
      shown = until_true { Box.open? }
      dialog.callbacks['stop'].call(nil)
      check 'AutoCAD: bấm Dừng trong khung chat thì ô hỏi tự đóng', shown && until_true(10) { !Box.open? }
      send_text('tiếp')
      _, bad, all = call('cad_screenshot')
      check 'AutoCAD: ảnh chụp về được khung chat', !bad && all.any? { |part| part['type'] == 'image' }
      said, = call('cad_read_objects')
      check 'AutoCAD: chỉ có một đoạn thẳng', said.include?('trong 1:'), said[0, 300]
      dialog.callbacks['stop'].call(nil)
      dialog.callbacks['link_on'].call(nil, 'cad', false)
      check 'AutoCAD: tắt công tắc thì phần nối thoát', until_true(15) { !`tasklist /FI "IMAGENAME eq VGD_AutoCAD_MCP.exe"`.include?('VGD_AutoCAD_MCP.exe') }
      Process.kill(:KILL, drawing)
    end
  end
  PYTHON_PATH = CAD ? `python -c "import sys; print(sys.executable)"`.strip : ''
end

fails = ClaudeChatRealLinksTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
