# encoding: UTF-8
# Kiểm tra khung chat dùng 3ds Max và AutoCAD: bật tắt, danh sách công cụ cho ba hãng, cấp độ quyền, dừng giữa chừng, bên kia tắt ngang.
#   ruby dev/test_links.rb        (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Tiến trình, cổng và ống nối là thật; SketchUp, 3ds Max, AutoCAD là giả (dev/noi_gia.rb).
require 'json'
require 'tmpdir'
require 'open3'
require 'fileutils'
require 'timeout'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir('nối ')
ENV['USERPROFILE'] = ENV['LOCALAPPDATA']
require File.join(__dir__, 'fake_sketchup.rb')

module AiChatLinksTest
  C = VGD::AiChat
  FAKE = File.join(__dir__, 'noi_gia.rb')
  KEY = 'khoa-bi-mat-cua-max'
  DONE = { 'type' => 'result', 'subtype' => 'success', 'is_error' => false, 'result' => 'ok' }.freeze
  START = { 'type' => 'system', 'subtype' => 'init', 'session_id' => 'p1' }.freeze
  @fails = []

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def folder(name)
      File.join(ENV['LOCALAPPDATA'], name).tap { |dir| FileUtils.mkdir_p(dir) }
    end

    def max_settings(changes)
      @max = { 'on' => true, 'pid' => @max_pid, 'port' => @max_port, 'key' => KEY, 'level' => 'default' }.merge(changes)
      File.write(File.join(folder('VGD_3dsMax_MCP'), 'settings.json'), JSON.generate('outside' => @max))
    end

    def cad_settings(changes)
      File.write(File.join(folder('VGD_AutoCAD_MCP'), 'cai_dat.json'), JSON.generate({ 'on' => true, 'level' => 'default' }.merge(changes)))
    end

    def start_max
      @max_log = File.join(ENV['LOCALAPPDATA'], 'max.log')
      @max_in, out, @max_thread = Open3.popen2(RbConfig.ruby, FAKE, 'max', @max_log, KEY)
      @max_port = Timeout.timeout(20) { out.gets.to_i }
      @max_pid = @max_thread.pid
    end

    def notes(file)
      File.file?(file) ? File.readlines(file, encoding: 'UTF-8').map { |line| JSON.parse(line) } : []
    end

    def links
      @chat.instance_variable_get(:@links)
    end

    def tools
      @chat.instance_variable_get(:@tools)
    end

    def dialog
      @chat.instance_variable_get(:@dialog)
    end

    def shown(type)
      dialog.events.select { |e| e['type'] == type }.last
    end

    def tick_until(seconds = 20)
      Timeout.timeout(seconds) do
        until yield
          UI.timer&.call
          sleep 0.005
        end
      end
    end

    # Gửi một tin, lượt còn chạy cho tới khi gọi finish_turn
    def send_text(text)
      C::WinProcess.scripts = [[START] + [:wait] * 100_000 + [DONE]]
      dialog.callbacks['send'].call(nil, text, [])
    end

    def stop
      dialog.callbacks['stop'].call(nil)
    end

    # Gọi một công cụ rồi đợi: [chữ, có lỗi]
    def call(name, args = {})
      got = nil
      tools.call(name, args) { |result| got = result }
      tick_until { got }
      [got['content'][0]['text'], got['isError']]
    end

    def names
      tools.list.map { |tool| tool['name'] }
    end

    def mode(id)
      dialog.callbacks['pick_mode'].call(nil, id)
    end

    def run
      C::WinProcess.prompts = []
      C::WinProcess.commands = []
      program = File.join(ENV['LOCALAPPDATA'], 'claude.exe')
      File.write(program, '')
      %w[claude google openai].each { |id| C::Store.save_setting(id, program) }
      Sketchup.active_model = Sketchup::Model.new("#{folder('du an')}/tu.skp")
      @chat = C::Chat.new
      setup = @chat.instance_variable_get(:@setup)
      setup.define_singleton_method(:check) {}
      setup.define_singleton_method(:state) { 'ready' }
      @chat.show
      off_at_first
      not_ready
      both
      schemas
      engines
      levels
      stopping
      dying
      secrets
      @chat.shutdown
      check 'đóng khung chat thì phần nối AutoCAD cũng thoát', wait_for { notes(@cad_log).last == ['dong'] }
      @fails
    ensure
      begin
        Process.kill(:KILL, @max_pid) if @max_pid
      rescue SystemCallError
        nil
      end
    end

    def wait_for(seconds = 10)
      Timeout.timeout(seconds) { sleep 0.02 until yield } || true
    rescue Timeout::Error
      false
    end

    def off_at_first
      dialog.callbacks['links'].call(nil)
      check 'tắt sẵn cả hai, nói rõ chưa cài', shown('links')['list'].map { |l| [l['id'], l['on']] } == [['max', false], ['cad', false]] && shown('links')['list'].all? { |l| l['problem'].include?('chưa cài') }, shown('links')
      send_text('chào')
      check 'đang tắt thì không thêm công cụ, không thêm chữ nào vào tin', names.none? { |n| n =~ /\A(max|cad)_/ } && !C::WinProcess.prompts.last.include?('Phần mềm khác')
      stop
    end

    def not_ready
      folder('VGD_3dsMax_MCP')
      dialog.callbacks['link_on'].call(nil, 'max', true)
      check 'bật mà bên 3ds Max chưa cho kết nối: chỉ chỗ bật', shown('links')['list'][0]['on'] && shown('links')['list'][0]['problem'].include?('Cho Claude kết nối')
      start_max
      gone = Process.spawn(RbConfig.ruby, '-e', '')
      Process.wait(gone)
      max_settings('pid' => gone)
      send_text('vẽ trong max')
      check '3ds Max đã đóng: không gửi khoá tới cổng đó, bot biết là chưa dùng được', C::WinProcess.prompts.last.include?('3ds Max: chưa dùng được, 3ds Max chưa mở') && notes(@max_log).empty?, C::WinProcess.prompts.last
      stop
    end

    def both
      max_settings({})
      cad_settings({})
      @cad_log = File.join(ENV['LOCALAPPDATA'], 'cad.log')
      File.write(File.join(folder('VGD_AutoCAD_MCP'), 'VGD_AutoCAD_MCP.exe'), '')
      log = @cad_log
      links.instance_variable_get(:@all)[1].define_singleton_method(:launch) do |file|
        run = %("#{RbConfig.ruby}" "#{FAKE}" cad "#{log}" > "#{file}")
        C::RealProcess.new(Gem.win_platform? ? %(cmd.exe /d /s /c "#{run.tr('/', '\\')}") : run, C::Store.run_dir, true)
      end
      dialog.callbacks['link_on'].call(nil, 'cad', true)
      send_text('vẽ cả hai bên')
      check 'tin đầu tiên sau khi bật là có công cụ của cả hai, tên không trùng nhau', (names & %w[max_scene_info max_draw cad_info cad_draw]).size == 4 && names.uniq == names, names
      check 'bot biết hai bên dùng được và phép hỏi ở đâu', C::WinProcess.prompts.last.include?('3ds Max: dùng được, công cụ max_*; AutoCAD: dùng được, công cụ cad_*')
      check 'gọi đúng bên', call('max_scene_info') == ['Đã làm scene_info', false] && call('cad_info') == ['Đã làm cad_info', false]
      check 'hai bên nhận đúng tên gốc', notes(@max_log).last[1] == 'scene_info' && notes(@cad_log).last[1] == 'cad_info'
      call('cad_draw', 'hinh' => [{ 'ten' => 'Cửa', 'thuoc_tinh' => '{"MÃ": "D1"}' }])
      check 'chữ tiếng Việt và phần dạng JSON tới nơi nguyên vẹn', notes(@cad_log).last[2] == { 'hinh' => [{ 'ten' => 'Cửa', 'thuoc_tinh' => { 'MÃ' => 'D1' } }] }, notes(@cad_log).last
      first = notes(@max_log).last[3]
      stop
      send_text('tiếp')
      call('max_scene_info')
      check 'tin sau vẫn là cùng một phiên bên kia', notes(@max_log).last[3] == first && notes(@cad_log).count { |n| n[0] == 'mo' } <= 2
      stop
      dialog.callbacks['new_chat'].call(nil)
      send_text('chat mới')
      call('max_scene_info')
      check 'chat mới thì bên kia cũng là phiên mới', notes(@max_log).last[3] != first
      stop
    end

    def schemas
      loose = lambda do |s|
        next [] unless s.is_a?(Hash)

        here = s['type'] == 'array' && s.dig('items', 'type').nil? || s['type'] == 'object' && s['properties'].to_h.empty? ? [s] : []
        here + s.values.flat_map { |v| loose[v] }
      end
      send_text('x')
      check 'mô tả công cụ dùng được cho cả Gemini: không mảng thiếu kiểu, không object trống', loose[links.offered.map { |t| [t['name'], t['inputSchema']] }.to_h].empty? && links.offered.size >= 8, links.offered
      stop
    end

    def engines
      { 'claude' => 'mcp__sketchup__max_draw', 'openai' => "'max_draw'", 'google' => 'mcp(sketchup/max_draw)' }.each do |id, wanted|
        dialog.callbacks['pick_model'].call(nil, "#{id}:")
        send_text('vẽ')
        said = C::WinProcess.commands.last + (id == 'google' ? File.read(File.join(C::Store.run_dir, 'agy.json'), encoding: 'UTF-8') : '')
        check "#{id}: được dùng công cụ của hai phần mềm", said.include?(wanted) && said.include?(wanted.sub('max_draw', 'cad_draw')), said[-600..-1]
        check "#{id}: Plan thì không sửa bên kia được", plan_refuses?
        stop
        mode('acceptEdits')
      end
      dialog.callbacks['pick_model'].call(nil, 'claude:')
    end

    def plan_refuses?
      stop
      mode('plan')
      send_text('coi thử')
      # Chỉ đếm việc được gọi, vì phiên cũ đóng xong có thể ghi thêm một dòng muộn
      calls = -> { (notes(@max_log) + notes(@cad_log)).count { |n| n[0] == 'goi' } }
      before = calls.call
      said = %w[max_draw cad_draw].map { |name| call(name, 'hinh' => []) }
      after = calls.call
      said.all? { |text, bad| bad && text.include?('Plan') } && after == before && call('max_scene_info')[1] == false
    end

    def levels
      mode('default')
      send_text('vẽ')
      dialog.events.clear
      check 'Manual mà bên kia tự hỏi: khung chat không hỏi thêm lần nữa', call('max_draw', 'hinh' => [])[1] == false && shown('question').nil?
      max_settings('level' => 'acceptEdits')
      cad_settings('level' => 'acceptEdits')
      got = nil
      size = notes(@max_log).size
      tools.call('max_draw', 'hinh' => []) { |r| got = r }
      check 'Manual mà bên kia đang tự sửa: khung chat hỏi trước, chưa làm gì', got.nil? && shown('question')['title'].include?('sửa trong 3ds Max') && notes(@max_log).size == size, shown('question')
      dialog.callbacks['answer'].call(nil, shown('question')['id'], false, false)
      check 'không cho thì thôi', got['isError'] && notes(@max_log).size == size
      tools.call('cad_draw', 'hinh' => []) { |r| got = r }
      dialog.callbacks['answer'].call(nil, shown('question')['id'], true, true)
      tick_until { !got['isError'] }
      check 'cho tới hết lượt chỉ tính cho đúng phần mềm đó', call('cad_draw', 'hinh' => [])[1] == false && begin
        asked = shown('question')['id']
        tools.call('max_draw', 'hinh' => []) { |_| nil }
        shown('question')['id'] > asked
      end
      stop
      mode('acceptEdits')
      send_text('vẽ')
      dialog.events.clear
      check 'cấp khác: theo mức bên kia', call('max_draw', 'hinh' => [])[1] == false && shown('question').nil?
      stop
    end

    def stopping
      send_text('làm lâu')
      tools.call('max_cho', {}) { |_| nil }
      tools.call('cad_cho', {}) { |_| nil }
      check 'đang chờ thì khung chat vẫn chạy', wait_for { UI.timer&.call; notes(@max_log).last[1] == 'cho' && notes(@cad_log).last[1] == 'cho' }
      stop
      check 'bấm Dừng thì cả hai bên thôi chờ, ô hỏi bên đó tự đóng', wait_for { notes(@max_log).last == ['huy'] && notes(@cad_log).last[0] == 'huy' }, [notes(@max_log).last, notes(@cad_log).last]
      check 'dừng rồi thì chỉ còn nhịp xem khung chat bên 3ds Max, AutoCAD (shared.rb)', UI.timer_count == 1
    end

    def dying
      send_text('vẽ')
      said, bad = call('cad_chet')
      check 'phần nối AutoCAD tắt ngang: nói thật, bảo xem lại', bad && said.include?('chưa biết') && said.include?('cad_info'), said
      check 'gọi lại thì tự mở lại', call('cad_info')[1] == false
      stop
      File.open(@max_log, 'a') { |f| f.puts('["doi khoa"]') }
      max_settings('key' => 'khoa khac')
      send_text('vẽ')
      said, bad = call('max_scene_info')
      check 'khoá bên 3ds Max vừa đổi: bảo gọi lại', bad && said.include?('đổi khoá'), said
      max_settings({})
      said, bad = call('max_chet')
      check '3ds Max tắt ngang: nói thật là chưa biết làm tới đâu', bad && said.include?('chưa biết'), said
      # Trên Windows, chưa detach là nơi khác còn giữ mã của tiến trình đã đóng
      check 'biết 3ds Max đã đóng dù nơi khác còn giữ mã tiến trình', wait_for { !C::Store.running?(@max_pid) } if Gem.win_platform?
      Process.detach(@max_pid)
      check 'tiến trình: đang chạy, đã đóng, không có', C::Store.running?(Process.pid) && wait_for { !C::Store.running?(@max_pid) } && !C::Store.running?(2**22 + 4)
      said, bad = call('max_draw', 'hinh' => [])
      check '3ds Max đóng rồi: chưa làm gì, nhờ người dùng mở', bad && said.include?('3ds Max chưa mở'), said
      dialog.callbacks['link_on'].call(nil, 'max', false)
      check 'tắt công tắc giữa lượt thì công cụ đó hết dùng ngay', call('max_draw', 'hinh' => [])[0].include?('Không có công cụ')
      stop
      @max_pid = nil
    end

    # Bot không được tự nâng mức quyền bên kia hay đọc khoá
    def secrets
      gate = C::Gate.new(mode: 'bypassPermissions', folder: ENV['LOCALAPPDATA'])
      file = File.join(folder('VGD_3dsMax_MCP'), 'settings.json')
      other = File.join(folder('VGD_AutoCAD_MCP'), 'cai_dat.json')
      check 'công cụ có sẵn của Claude Code không đọc, không sửa được cài đặt hai phần nối, ở mọi cấp',
            [file, other].all? { |f| %w[Read Write Edit].all? { |tool| gate.native(tool, 'file_path' => f).answer == :refuse && gate.hard_native(tool, 'file_path' => f) } }
      check 'lệnh máy cũng vậy, kể cả chạy thẳng phần nối AutoCAD', ["type \"#{file}\"", "Set-Content #{other} x", '& $env:LOCALAPPDATA\VGD_AutoCAD_MCP\VGD_AutoCAD_MCP.exe mcp'].all? { |c| gate.native('PowerShell', 'command' => c).answer == :refuse }
      send_text('x')
      before = File.read(file)
      said = ["File.read(#{file.inspect})", "File.write(#{file.inspect}, '{}')", "File.write(#{File.join(folder('VGD_AutoCAD_MCP'), 'moi.txt').inspect}, 'x')"].map do |code|
        got = nil
        dialog.events.clear
        tools.call('run_ruby', 'code' => code, 'ghi_de' => [file]) { |r| got = r }
        dialog.callbacks['answer'].call(nil, shown('question')['id'], true, false) if got.nil?
        [got['content'][0]['text'], got['isError']]
      end
      check 'lệnh Ruby cũng vậy', said.all? { |_, bad| bad } && File.read(file) == before && !File.exist?(File.join(folder('VGD_AutoCAD_MCP'), 'moi.txt')), said
      stop
      check 'khoá không nằm trong khung chat hay tệp của khung chat', dialog.events.none? { |e| JSON.generate(e).include?(KEY) } && Dir.glob(File.join(C::Store.root, '**', '*')).none? { |f| File.file?(f) && File.binread(f).include?(KEY) }
    end
  end
end

fails = AiChatLinksTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
