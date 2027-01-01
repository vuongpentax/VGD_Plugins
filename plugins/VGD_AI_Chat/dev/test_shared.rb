# encoding: UTF-8
# Kiểm tra đoạn chat dùng chung với khung chat trong 3ds Max, AutoCAD (shared.rb, store.rb, tab.rb), phía SketchUp.
#   ruby dev/test_shared.rb         (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Khung bên kia là một tiến trình Ruby khác dùng đúng mã thật; cả ba khung thật cùng mở thì xem mcp/VGD_AI_Chat_Panel/dev.
require 'json'
require 'tmpdir'
require 'fileutils'
require 'open3'
require 'rbconfig'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
OTHER = ARGV.first == 'ben_kia'
unless OTHER
  ENV['LOCALAPPDATA'] = Dir.mktmpdir
  ENV['USERPROFILE'] = ENV['LOCALAPPDATA']
end
require File.join(__dir__, 'fake_sketchup.rb')

module AiChatSharedTest
  C = VGD::AiChat
  DONE = { 'type' => 'result', 'is_error' => false }.freeze
  @fails = []

  class << self
    # ---- khung bên kia: nhận từng lệnh qua stdin, trả lời một dòng

    def other_side
      C::Shared.app = 'max'
      $stdout.sync = true
      while (line = $stdin.gets)
        name, *args = JSON.parse(line)
        puts JSON.generate([other(name, args)])
      end
    end

    # Như khung chat trong 3ds Max: theo đúng đoạn đang chung, ghi tin vào đó
    def other(name, args)
      case name
      when 'theo' then C::Shared.pointed&.fetch(:file)&.then { |f| [File.basename(f), C::Store.load_file(f)['log'].map { |m| m['text'] }] }
      when 'giu' then C::Shared.take('doan_x.json', 'canh.max')&.fetch('app')
      when 'cho' then C::Shared.beat('ask')
      when 'nha' then C::Shared.release
      when 'dung' then C::Shared.stop_asked
      when 'nho_dung' then C::Shared.ask_stop(C::Shared.rival)
      when 'doi_thu' then C::Shared.rival&.fetch('app')
      when 'nhan'
        file, id, text, more = args
        file = file ? File.join(C::Store.chats, file) : C::Store.loose_file(id)
        data = C::Store.load_file(file)
        data['id'] = id if id
        data['log'] += [{ 'role' => 'user', 'text' => text, 'app' => 'max' }, { 'role' => 'assistant', 'text' => "đã #{text}" }]
        C::Store.save_file(file, data.merge('app' => 'max').merge(more.to_h))
        C::Shared.point(file, 'canh.max')
        File.basename(file)
      end
    end

    # ---- phía SketchUp

    def there(*command)
      @in.puts(JSON.generate(command))
      JSON.parse(@out.gets).first
    end

    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    def start(id = 'p1'); { 'type' => 'system', 'subtype' => 'init', 'session_id' => id }; end
    def said(text); { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'text', 'text' => text }] } }; end

    def new_chat(path = '')
      Sketchup.active_model = Sketchup::Model.new(path)
      @chat = C::Chat.new
      setup = @chat.instance_variable_get(:@setup)
      setup.define_singleton_method(:check) { @checked = true }
      setup.define_singleton_method(:state) { 'ready' }
      @chat.show
      call('ready')
      @chat
    end

    def call(name, *args); dialog.callbacks[name].call(nil, *args); end
    def dialog; @chat.instance_variable_get(:@dialog); end
    def events(type); dialog.events.select { |e| e['type'] == type }; end
    def tab; @chat.instance_variable_get(:@tab); end
    def texts; tab.data['log'].map { |m| m['text'] }; end
    def tick(times = 50); times.times { UI.timer&.call }; end
    def file; tab.file && File.basename(tab.file); end
    def close; @chat.shutdown; end

    def send_text(text, *lines, ticks: 50)
      C::WinProcess.scripts = [lines]
      call('send', text, [], false)
      tick(ticks)
    end

    def run
      C::WinProcess.prompts = []
      C::WinProcess.commands = []
      %w[claude google openai].each do |id|
        program = File.join(ENV['LOCALAPPDATA'], "#{id}.exe")
        File.write(program, '')
        C::Store.save_setting(id, program)
      end
      @folder = %w[a b].map { |n| File.join(ENV['LOCALAPPDATA'], n).tap { |d| FileUtils.mkdir_p(d) } }
      @in, @out, @wait = Open3.popen2(RbConfig.ruby, __FILE__, 'ben_kia')
      goes_there
      comes_back
      joins
      saved_later
      one_at_a_time
      other_guide
      follows_model
      crossing_writes
      locked
      tidy
      @fails
    ensure
      @in&.close
      @wait&.value
      FileUtils.rm_rf(ENV['LOCALAPPDATA'])
    end

    def goes_there
      check 'chưa nhắn gì thì chưa có đoạn chung', there('theo').nil?
      new_chat("#{@folder[0]}/tu.skp")
      check 'mở khung chat thôi thì chưa thành đoạn chung', there('theo').nil? && events('apps').last == { 'type' => 'apps', 'busy' => nil, 'offer' => nil, 'back' => false }
      send_text('vẽ tủ', start, said('Đã vẽ.'), DONE)
      check 'nhắn trong SketchUp thì 3ds Max thấy ngay đúng đoạn đó', there('theo') == [file, ['vẽ tủ', 'Đã vẽ.']]
      check 'trả lời xong thì nhả chỗ', there('doi_thu').nil? && Dir.children(File.join(C::Store.root, 'dang_chay')).empty?
    end

    def comes_back
      call('draft', 'đang gõ dở', [], false, tab.id, [])
      there('nhan', file, nil, 'xuất qua max', { 'sessions' => { 'claude' => 'p2' } })
      tick(1)
      state = events('state').last
      check 'bên kia nhắn thêm thì khung SketchUp hiện theo, giữ chữ đang gõ', texts.last(2) == ['xuất qua max', 'đã xuất qua max'] && state['log'].size == 4 && state['draft']['text'] == 'đang gõ dở', state
      check 'tin nhắn bên kia có ghi nơi nhắn', state['log'][2]['app'] == 'max' && !state['log'][0].key?('app')
      count = events('state').size
      tick(3)
      check 'không có gì mới thì không vẽ lại', events('state').size == count
      send_text('làm tiếp', start('p2'), said('ok'), DONE)
      check 'nhắn tiếp ở SketchUp là nối đúng cuộc trò chuyện bên kia vừa nói', C::WinProcess.commands.last.include?('--resume p2'), C::WinProcess.commands.last
      check 'không mất, không lặp tin nào', there('theo')[1] == ['vẽ tủ', 'Đã vẽ.', 'xuất qua max', 'đã xuất qua max', 'làm tiếp', 'ok'], there('theo')
      call('new_chat')
      check 'bấm Chat mới thì bên kia cũng thành đoạn mới, đoạn cũ còn trong danh sách', there('theo') == [file, []] && tab.data['old'].size == 1
      close
    end

    def joins
      new_chat("#{@folder[1]}/khac.skp")
      mine = file
      send_text('đoạn của khac', start('k1'), said('ừ'), DONE)
      max = there('nhan', nil, 'max001', 'dựng cảnh', { 'sessions' => { 'claude' => 'm1' }, 'thu_muc' => @folder[0], 'app' => 'max' })
      tick(1)
      check 'đang ở file khác thì không tự đổi đoạn, chỉ mời nối tiếp', file == mine && events('apps').last['offer'] == { 'name' => '3ds Max', 'title' => 'canh.max' }, events('apps').last
      call('join')
      check 'bấm nối tiếp thì hiện đoạn bên 3ds Max, có nút về lại', file == max && texts == ['dựng cảnh', 'đã dựng cảnh'] && events('apps').last.values_at('offer', 'back') == [nil, true], events('apps').last
      send_text('tiếp ở đây', start('m1'), said('rồi'), DONE)
      check 'nối đúng cuộc trò chuyện, chạy trong đúng thư mục của nó', C::WinProcess.commands.last.include?('--resume m1') && @chat.send(:work_folder) == @folder[0]
      check 'bên 3ds Max thấy tiếp', there('theo') == [max, ['dựng cảnh', 'đã dựng cảnh', 'tiếp ở đây', 'rồi']]
      call('go_home')
      check 'về lại thì đoạn của file này còn nguyên', file == mine && texts == ['đoạn của khac', 'ừ'] && @chat.send(:work_folder) == @folder[1]
      call('join')
      Sketchup.active_model.path = "#{@folder[1]}/khac_2.skp"
      @chat.model_saved
      check 'đang nối đoạn rời mà lưu .skp sang tên khác thì đoạn đó đi theo file, 3ds Max vẫn theo đúng', file == File.basename(C::Store.chat_file("#{@folder[1]}/khac_2.skp")) && there('theo')[0] == file && there('theo')[1].size == 4
      close
    end

    def saved_later
      new_chat
      check 'model chưa lưu, chưa nhắn gì thì không tạo tệp', file.nil? && Dir.children(C::Store.chats).grep(/doan_/).size == 1, Dir.children(C::Store.chats)
      send_text('phác thử', start('n1'), said('xong'), DONE)
      loose = file
      check 'model chưa lưu cũng nói tiếp được ở 3ds Max', loose.start_with?('doan_') && there('theo') == [loose, ['phác thử', 'xong']]
      Sketchup.active_model.path = "#{@folder[0]}/moi.skp"
      @chat.model_saved
      check 'lưu file rồi thì cả hai bên theo tệp mới', file != loose && there('theo') == [file, ['phác thử', 'xong']]
      close
      new_chat("#{@folder[0]}/moi.skp")
      check 'mở lại file vẫn còn đoạn chat', texts == ['phác thử', 'xong']
      close
    end

    def one_at_a_time
      new_chat("#{@folder[0]}/tu.skp")
      check '3ds Max rảnh thì giữ được chỗ', there('giu').nil?
      tick(1)
      check 'khung SketchUp báo bên kia đang chạy', events('apps').last['busy'] == { 'name' => '3ds Max', 'state' => 'work', 'file' => 'canh.max' }, events('apps').last
      there('cho')
      tick(1)
      check 'bên kia chờ cho phép thì cũng báo', events('apps').last['busy']['state'] == 'ask'
      runs = C::WinProcess.commands.size
      call('send', 'chen ngang', ['data:image/png;base64,AA=='], false, tab.id, [])
      check 'bên kia đang chạy thì không gửi, tin trả về ô nhắn', C::WinProcess.commands.size == runs && events('state').last['draft'].values_at('text', 'images') == ['chen ngang', ['data:image/png;base64,AA==']] && events('message').last['text'].include?('3ds Max') && !texts.include?('chen ngang')
      call('apps_stop')
      check 'bấm Dừng ở đây thì bên kia nhận được lời nhờ, một lần', there('dung') == 'SketchUp' && there('dung').nil?
      there('nha')
      tick(1)
      check 'bên kia xong thì mở lại', events('apps').last['busy'].nil?

      C::WinProcess.scripts = [[start, :wait, :wait, :wait, :wait, :wait, :wait, said('muộn'), DONE]]
      call('send', 'việc dài', [], false)
      check 'SketchUp đang chạy thì 3ds Max phải chờ', there('giu') == 'su' && there('doi_thu') == 'su'
      there('nho_dung')
      tick(2)
      check '3ds Max nhờ dừng thì lượt ở SketchUp dừng, có ghi ai nhờ', texts.last.include?('3ds Max') && there('doi_thu').nil?, texts.last

      # Khung bên kia hỏng giữa chừng: tiến trình không còn
      dead = Process.spawn(RbConfig.ruby, '-e', '')
      Process.wait(dead)
      C::Store.write_json(File.join(C::Store.root, 'dang_chay', "#{dead}.json"), 'pid' => dead, 'app' => 'cad', 'id' => 'x', 'at' => Time.now.to_i)
      check 'khung bên kia đã tắt ngang thì không chặn ai, tệp sót được dọn', C::Shared.rival.nil? && !File.exist?(File.join(C::Store.root, 'dang_chay', "#{dead}.json"))
      C::Store.write_json(File.join(C::Store.root, 'dang_chay', "#{Process.ppid}.json"), 'pid' => Process.ppid, 'app' => 'su', 'id' => 'x', 'at' => Time.now.to_i)
      check 'hai cửa sổ SketchUp thì vẫn chạy cùng lúc như trước, 3ds Max thì chờ', C::Shared.rival.nil? && there('doi_thu') == 'su'
      C::Store.write_json(File.join(C::Store.root, 'dang_chay', "#{Process.ppid}.json"), 'pid' => Process.ppid, 'app' => 'cad', 'id' => 'x', 'at' => Time.now.to_i - 1000)
      check 'số tiến trình bị chương trình khác dùng lại thì cũng không chặn mãi', C::Shared.rival.nil?
      close
      check 'đóng khung thì nhả chỗ', there('doi_thu').nil?
    end

    # Gemini, ChatGPT chỉ nhận hướng dẫn ở tin đầu
    def other_guide
      new_chat("#{@folder[0]}/gemini.skp")
      call('pick_model', 'google:gemini-helium-medium')
      ready = { 'event' => 'init', 'conversation_id' => 'g1' }
      ok = { 'event' => 'result', 'result' => { 'status' => 'SUCCESS', 'response' => 'Dạ' } }
      send_text('một', ready, ok)
      check 'tin đầu có hướng dẫn', C::WinProcess.prompts.last.include?('<huong_dan>')
      send_text('hai', ready, ok)
      check 'tin sau ở cùng phần mềm thì không gửi lại', !C::WinProcess.prompts.last.include?('<huong_dan>')
      there('nhan', file, nil, 'bên max', { 'huong_dan' => { 'google' => ['max'] }, 'model' => 'google:gemini-helium-medium' })
      tick(1)
      send_text('ba', ready, ok)
      check 'đoạn bắt đầu ở 3ds Max thì gửi hướng dẫn của SketchUp một lần', C::WinProcess.prompts.last.include?('người dùng nhắn trong SketchUp') && tab.data['huong_dan']['google'] == %w[max su]
      send_text('bốn', ready, ok)
      check 'rồi thôi', !C::WinProcess.prompts.last.include?('<huong_dan>')
      close
    end

    def follows_model
      new_chat("#{@folder[0]}/hang.skp")
      call('pick_model', 'claude:')
      send_text('một', start('h1'), said('1'), DONE)
      there('nhan', file, nil, 'bên max', { 'model' => 'google:gemini-helium-medium' })
      tick(1)
      check 'bên kia đổi hãng thì ở đây nói tiếp đúng hãng đó', events('models').last['value'] == 'google:gemini-helium-medium', events('models').last['value']
      there('nhan', file, nil, 'bên max', { 'model' => 'google:khong-co' })
      tick(1)
      check 'model không có trong danh sách ở đây thì giữ model đang chọn', events('models').last['value'] == 'google:gemini-helium-medium'
      close
    end

    # Bên kia ghi đúng lúc bên này đọc hoặc ghi: không được hiểu là đoạn chat trống, vì tin sau sẽ ghi đè mất cả đoạn
    def crossing_writes
      store = C::Store
      file = store.loose_file('chen')
      chat = ->(*said) { store.new_chat.merge('id' => 'chen', 'log' => said.map { |text| { 'role' => 'user', 'text' => text } }) }
      store.save_file(file, chat['một'])
      whole = JSON.generate(chat['một', 'hai'])
      File.write(file, whole[0, 30])
      late = Thread.new { sleep 0.1; File.write(file, whole) }
      check 'đọc trúng lúc bên kia ghi nửa chừng thì đọc lại, không thành đoạn trống', store.load_file(file)['log'].size == 2
      late.join
      check 'không để lại bản báo hỏng', !File.exist?("#{file}.hong")

      mine = chat['một', 'hai', 'ba']
      once = [chat['một', 'hai', 'của bên kia']]
      real = store.method(:write_json)
      store.define_singleton_method(:write_json) do |place, data|
        text = real.call(place, data)
        other = once.shift
        real.call(place, other) if other
        text
      end
      store.save_file(file, mine)
      check 'bên kia ghi ngay sau khi mình ghi thì lần sau thấy là đã đổi', store.changed?(file)
    ensure
      store.define_singleton_method(:write_json, real) if real
      FileUtils.rm_f(file)
    end

    # Diệt virus, đồng bộ Drive giữ tệp một lúc: Windows báo EACCES cả khi đổi tên lẫn khi ghi thẳng
    def locked
      new_chat
      tab = C::Tab.new(nil)
      tab.data['log'] << { 'role' => 'user', 'text' => 'một' }
      tab.save
      file = tab.file
      C::Shared.take(file, 'x')
      calls = 0
      blocked = -> { (calls += 1) && raise(Errno::EACCES, 'bị giữ') }
      rename, binwrite = File.method(:rename), IO.method(:binwrite)
      File.define_singleton_method(:rename) { |*_| blocked.call }
      File.define_singleton_method(:binwrite) { |path, *more| path.to_s.end_with?('.tmp') ? binwrite.call(path, *more) : blocked.call }
      tab.data['log'] << { 'role' => 'assistant', 'text' => 'hai' }
      check 'tệp bị giữ thì không đứt việc đang làm', begin
        tab.save
        calls > C::Store::TRIES
      rescue SystemCallError
        false
      end
      check 'chưa lâu thì chưa báo, lâu rồi thì báo một lần', [tab.save_again(60), tab.save_again(0).to_s.include?('bị giữ'), tab.save_again(0)] == [nil, true, nil]
      check 'báo còn sống mà tệp bị giữ thì bỏ qua', C::Shared.beat('ask').nil?
    ensure
      File.define_singleton_method(:rename, rename) if rename
      File.singleton_class.send(:remove_method, :binwrite) if binwrite
      tab.save_again(60)
      check 'hết bị giữ thì ghi lại đủ', C::Store.load_file(file)['log'].map { |m| m['text'] } == %w[một hai]
      check 'không để lại tệp tạm', Dir.glob(File.join(C::Store.root, '**/*.tmp')).empty?
      C::Shared.release
    end

    def tidy
      50.times { |i| C::Store.save_file(C::Store.loose_file("cu#{i}"), C::Store.new_chat) }
      new_chat
      check 'đoạn rời chỉ giữ 40 đoạn mới nhất', Dir.children(C::Store.chats).grep(/doan_/).size == C::Store::MAX_LOOSE
      bad = C::Store.loose_file('hong')
      File.write(bad, '{"log": [{"ro')
      C::Shared.point(bad, 'x')
      call('join')
      tick(2)
      check 'tệp đoạn chat bên kia bị hỏng thì mở đoạn trống, không lỗi', texts.empty?
      File.write(File.join(C::Store.root, 'doan_chung.json'), '{"tep": "../settings.json"}')
      check 'tệp chỉ đường ghi chỗ lạ thì bỏ qua', C::Shared.pointed.nil?
      close
    end
  end
end

if OTHER
  AiChatSharedTest.other_side
else
  fails = AiChatSharedTest.run
  puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
  exit(fails.empty? ? 0 : 1)
end
