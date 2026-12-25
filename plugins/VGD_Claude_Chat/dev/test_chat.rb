# encoding: UTF-8
# Kiểm tra khung chat qua các tình huống làm việc: lưu file, đổi file, phiên cũ bị mất, bấm Dừng, lỗi của hãng, hỏi cho phép.
#   ruby dev/test_chat.rb           (chạy từ plugins/VGD_Claude_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Lớp Chat, Turn, McpServer, Tools là mã thật; SketchUp và chương trình của hãng là giả, không gọi mạng.
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = ENV['LOCALAPPDATA']

module Sketchup
  Model = Struct.new(:path) do
    def selection
      []
    end
  end

  class << self
    attr_accessor :active_model
  end
end

module UI
  class HtmlDialog
    STYLE_DIALOG = 0
    attr_reader :events, :callbacks

    def initialize(**_options)
      @events = []
      @callbacks = {}
    end

    def add_action_callback(name, &block)
      @callbacks[name] = block
    end

    def set_file(_file); end

    def show
      @visible = true
    end

    def visible?
      @visible == true
    end

    def close
      @visible = false
    end

    def execute_script(script)
      @events << JSON.parse(script[/\Areceive\((.*)\)\z/m, 1])
    end
  end

  class << self
    attr_reader :timer

    def start_timer(*_args, &block)
      @timer = block
    end

    def stop_timer(_timer)
      @timer = nil
    end
  end
end

%w[version store win_process mcp_server risk ruby_runner tools skills engines turn setup chat].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb")
end

module VGD
  module ClaudeChat
    # Thay chương trình của hãng: mỗi lượt lấy một kịch bản là các dòng sự kiện, :wait là còn đang chạy
    class WinProcess
      class << self
        attr_accessor :scripts, :prompts, :commands
      end

      def initialize(command, _folder)
        input, @output = command.scan(/[<>] "([^"]+)"/).flatten.first(2).map { |f| f.tr('\\', '/') }
        self.class.commands << command
        self.class.prompts << File.read(input, encoding: 'UTF-8')
        @lines = self.class.scripts.shift
        step
      end

      def running?
        return false unless @lines

        @lines.shift if @lines.first == :wait
        step
        !@lines.nil?
      end

      def stop
        @lines = nil
      end

      private

      def step
        File.open(@output, 'ab') { |f| f.write("#{JSON.generate(@lines.shift)}\n") } until @lines.empty? || @lines.first == :wait
        @lines = nil if @lines.empty?
      end
    end
  end
end

module ClaudeChatChatTest
  C = VGD::ClaudeChat
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.start(id = 'p1')
    { 'type' => 'system', 'subtype' => 'init', 'session_id' => id }
  end

  def self.delta(text)
    { 'type' => 'stream_event', 'event' => { 'delta' => { 'text' => text } } }
  end

  def self.said(text)
    { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'text', 'text' => text }] } }
  end

  def self.failed(text)
    { 'type' => 'result', 'is_error' => true, 'result' => text }
  end

  DONE = { 'type' => 'result', 'is_error' => false }.freeze

  def self.new_chat(path)
    Sketchup.active_model = Sketchup::Model.new(path)
    chat = C::Chat.new
    setup = chat.instance_variable_get(:@setup)
    setup.define_singleton_method(:check) { @checked = true }
    setup.define_singleton_method(:state) { 'ready' }
    chat.show
    chat
  end

  def self.dialog(chat)
    chat.instance_variable_get(:@dialog)
  end

  def self.log(chat)
    chat.instance_variable_get(:@data)['log'].map { |m| [m['role'], m['text']] }
  end

  # Gửi một tin và chạy tới khi xong, hoặc tới khi hết số nhịp
  def self.send_text(chat, text, *scripts, ticks: 50)
    C::WinProcess.scripts = scripts
    dialog(chat).callbacks['send'].call(nil, text, [])
    ticks.times { UI.timer&.call }
  end

  def self.events(chat, type)
    dialog(chat).events.select { |e| e['type'] == type }
  end

  def self.run
    C::WinProcess.prompts = []
    C::WinProcess.commands = []
    # Có sẵn chương trình giả để plugin coi là đã cài
    program = File.join(ENV['LOCALAPPDATA'], 'claude.exe')
    File.write(program, '')
    C::Store.save_setting('claude', program)
    @folder = %w[a b].map { |n| File.join(ENV['LOCALAPPDATA'], n).tap { |d| FileUtils.mkdir_p(d) } }
    saving
    new_files
    lost_session
    stopping
    errors
    permission
    old_chats
    stale_commands
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  def self.saving
    chat = new_chat('')
    send_text(chat, 'vẽ tủ', [start, said('Đã vẽ.'), DONE])
    Sketchup.active_model.path = "#{@folder[0]}/tu.skp"
    chat.model_saved
    check 'lưu file lần đầu: khung chat đổi tên file ngay', events(chat, 'file').last['file'] == 'tu.skp'
    Sketchup.active_model = Sketchup::Model.new("#{@folder[0]}/khac.skp")
    chat.switch_model
    check 'sang file khác thì thấy đoạn chat khác', log(chat).empty?
    Sketchup.active_model = Sketchup::Model.new("#{@folder[0]}/tu.skp")
    chat.switch_model
    check 'mở lại file vừa lưu vẫn còn đoạn chat', log(chat) == [['user', 'vẽ tủ'], %w[assistant Đã\ vẽ.]]
    Sketchup.active_model.path = "#{@folder[1]}/tu.skp"
    chat.model_saved
    send_text(chat, 'tiếp', [start, said('Ok'), DONE])
    check 'lưu sang thư mục khác vẫn nối tiếp cuộc trò chuyện', C::WinProcess.commands.last.include?('--resume p1')
    check 'Claude: không dùng chế độ tự cho xoá file', C::WinProcess.commands.last.include?('--permission-mode default') && C::WinProcess.commands.none? { |c| c.include?('acceptEdits') }
  end

  def self.new_files
    chat = new_chat('')
    send_text(chat, 'việc của file A', [start, said('Ok'), DONE])
    Sketchup.active_model = Sketchup::Model.new('')
    chat.switch_model(true)
    check 'tạo thêm file mới thì mở đoạn chat trống', log(chat).empty?
    send_text(chat, 'việc của file B', [start, said('Ok'), DONE])
    check 'và cuộc trò chuyện mới', !C::WinProcess.commands.last.include?('--resume')
  end

  def self.lost_session
    chat = new_chat("#{@folder[0]}/lau.skp")
    send_text(chat, 'cánh dày 18', [start('cu'), said('Đã nhớ.'), DONE])
    send_text(chat, 'làm tiếp', [failed('No conversation found with session ID: cu')], [start('moi'), said('Đang làm.'), DONE])
    check 'phiên cũ mất: tự mở cuộc mới, gửi lại, báo bằng tiếng Việt', log(chat).last(3).map(&:first) == %w[user note assistant], log(chat)
    check 'phiên cũ mất: gửi kèm tin gần nhất, không lặp tin đang gửi', C::WinProcess.prompts.last.include?("Người dùng: cánh dày 18\nBot: Đã nhớ.") && C::WinProcess.prompts.last.scan('làm tiếp').size == 1
    send_text(chat, 'nữa', [start('moi'), said('Ok'), DONE])
    check 'lượt sau nối vào cuộc mới, không gửi kèm nữa', C::WinProcess.commands.last.include?('--resume moi') && !C::WinProcess.prompts.last.include?('chat_truoc')
    lost = [failed('No conversation found with session ID: moi')]
    send_text(chat, 'nữa', lost, lost.dup)
    check 'vẫn không được thì dừng, không gửi mãi', C::WinProcess.scripts.empty? && log(chat).last.first == 'error'
  end

  def self.stopping
    chat = new_chat("#{@folder[0]}/dung.skp")
    send_text(chat, 'kể dài', [start, delta('Bước 1 '), delta('xong'), :wait, :wait, :wait], ticks: 1)
    dialog(chat).callbacks['stop'].call(nil)
    check 'bấm Dừng vẫn giữ phần đã viết', log(chat).last(2) == [['assistant', 'Bước 1 xong'], ['note', 'Đã dừng.']], log(chat)
    send_text(chat, 'tiếp', [start, delta('A'), said('A'), DONE])
    check 'lượt sau không lặp phần cũ', log(chat).last(2) == [%w[user tiếp], %w[assistant A]]
    files = C::WinProcess.commands.last(2).map { |c| c[/> "([^"]+)"/, 1] }
    check 'mỗi lượt một bộ file riêng, xong thì dọn', files.uniq.size == 2 && Dir.children(C::Store.run_dir).grep(/\Aluot_/).empty?
  end

  def self.errors
    chat = new_chat("#{@folder[0]}/loi.skp")
    again = ->(n, status) { { 'type' => 'system', 'subtype' => 'api_retry', 'attempt' => n, 'max_retries' => 10, 'error_status' => status } }
    send_text(chat, 'vẽ', [start, again[3, nil], :wait, again[4, 529], :wait, delta('A'), said('A'), DONE])
    seen = events(chat, 'activity').map { |e| e['text'] }
    check 'rớt mạng thì báo đang thử lại', seen == ['Mất kết nối tới Claude, đang thử lại lần 3/10', 'Máy chủ Claude đang bận, đang thử lại lần 4/10', 'Đang nghĩ'], seen
    { 'API Error: Connection refused — a firewall or proxy may be blocking it (ECONNREFUSED)' => 'Không kết nối được tới Claude',
      'fetch failed: 14013 ms' => 'Không kết nối được tới Claude',
      "You've hit your session limit · resets 3pm" => 'đã chạm giới hạn sử dụng',
      'Usage limit reached. Run /login to switch account' => 'đã chạm giới hạn sử dụng',
      'Invalid API key · Please run /login' => 'Chưa đăng nhập Claude',
      'API Error: 401 authentication_error' => 'Chưa đăng nhập Claude',
      "There's an issue with the selected model (x). It may not exist" => 'không dùng được model đang chọn',
      'API Error: 529 Overloaded' => 'đang quá tải',
      'Prompt is too long' => 'Đoạn chat đã quá dài' }.each do |text, expected|
      send_text(chat, 'vẽ', [start, failed(text)])
      check "báo lỗi dễ hiểu, kèm câu gốc: #{text[0, 45]}", log(chat).last[0] == 'error' && log(chat).last[1].include?(expected) && log(chat).last[1].include?(text), log(chat).last
    end
    send_text(chat, 'vẽ', [start, failed('Lỗi dialog in progress')])
    check 'lỗi lạ thì hiện nguyên văn, không đổ cho đăng nhập', log(chat).last[1] == 'Lỗi dialog in progress'
    send_text(chat, 'vẽ', [start, { 'type' => 'result', 'is_error' => true, 'errors' => ['hỏng ở đây'] }])
    check 'lỗi nằm trong danh sách errors vẫn hiện', log(chat).last[1] == 'hỏng ở đây'
  end

  def self.permission
    chat = new_chat("#{@folder[0]}/hoi.skp")
    send_text(chat, 'lưu', [start, :wait] + [:wait] * 200, ticks: 1)
    risk = C::Risk
    answers = []
    ask = ->(kinds) { chat.send(:ask, kinds, ['a.pdf'], 'code') { |ok| answers << ok } }
    reply = ->(*args) { dialog(chat).callbacks['answer'].call(nil, events(chat, 'question').last['id'], *args) }
    ask[[risk::SAVE]]
    question = events(chat, 'question').last
    check 'câu hỏi nói bằng lời, có tên file', question['title'] == 'Cho phép lưu hoặc xuất file?' && question['files'] == ['a.pdf'] && question['permanent'] && question['again']
    reply[true, false]
    ask[[risk::SAVE]]
    check 'cho phép một lần thì lần sau vẫn hỏi', answers == [true] && events(chat, 'question').size == 2
    reply[true, true]
    ask[[risk::SAVE]]
    check 'cho phép hết lượt thì không hỏi lại việc cùng loại', answers == [true, true, true] && events(chat, 'question').size == 2
    ask[[risk::SAVE, risk::DELETE]]
    check 'nhưng kèm việc xoá thì vẫn hỏi, không có nút hết lượt', events(chat, 'question').size == 3 && !events(chat, 'question').last['again']
    reply[true, true]
    ask[[risk::DELETE]]
    check 'xoá file thì lần nào cũng hỏi', events(chat, 'question').size == 4
    dialog(chat).callbacks['stop'].call(nil)
    check 'bấm Dừng thì câu hỏi đang chờ coi như không cho', answers.last == false
    send_text(chat, 'lưu nữa', [start, :wait] + [:wait] * 200, ticks: 1)
    ask[[risk::SAVE]]
    check 'sang lượt mới thì hỏi lại từ đầu', events(chat, 'question').size == 5
    dialog(chat).callbacks['stop'].call(nil)
  end

  def self.old_chats
    chat = new_chat("#{@folder[0]}/cu.skp")
    send_text(chat, 'đoạn một', [start('mot'), said('1'), DONE])
    dialog(chat).callbacks['new_chat'].call(nil)
    state = events(chat, 'state').last
    check 'Chat mới cất đoạn cũ thay vì xoá', state['log'].empty? && state['old'].map { |o| o['title'] } == ['đoạn một']
    dialog(chat).callbacks['new_chat'].call(nil)
    check 'bấm thêm lần nữa không cất đoạn trống', events(chat, 'state').last['old'].size == 1
    send_text(chat, 'đoạn hai', [start('hai'), said('2'), DONE])
    check 'đoạn mới là cuộc trò chuyện mới', !C::WinProcess.commands.last.include?('--resume')
    dialog(chat).callbacks['new_chat'].call(nil)
    dialog(chat).callbacks['open_old'].call(nil, 1)
    check 'mở lại đúng đoạn đã chọn', log(chat).first == ['user', 'đoạn một']
    send_text(chat, 'tiếp', [start('mot'), said('ok'), DONE])
    check 'và nối tiếp đúng cuộc trò chuyện đó', C::WinProcess.commands.last.include?('--resume mot')
    again = new_chat("#{@folder[0]}/cu.skp")
    check 'đoạn cũ còn sau khi mở lại SketchUp', again.instance_variable_get(:@data)['old'].size == 1
    dialog(again).callbacks['delete_old'].call(nil, 0)
    check 'xoá hẳn được', C::Store.load_chat("#{@folder[0]}/cu.skp")['old'].empty? && log(again).size == 4
    12.times { |i| chat.instance_variable_get(:@data)['log'] << { 'role' => 'user', 'text' => i.to_s }; dialog(chat).callbacks['new_chat'].call(nil) }
    check 'chỉ giữ 10 đoạn gần nhất', chat.instance_variable_get(:@data)['old'].size == 10
  end

  # Chương trình của lượt đã dừng chưa kịp tắt mà gửi lệnh thì không được chạy
  def self.stale_commands
    runs = 0
    tools = Object.new
    tools.define_singleton_method(:call) { |_name, _args, &done| runs += 1; done.call({}) }
    server = C::McpServer.new(tools)
    call = lambda do |token|
      body = JSON.generate('id' => 1, 'method' => 'tools/call', 'params' => { 'name' => 'run_ruby' })
      socket = TCPSocket.new('127.0.0.1', server.port)
      socket.write("POST /mcp HTTP/1.1\r\nAuthorization: Bearer #{token}\r\nContent-Length: #{body.bytesize}\r\n\r\n#{body}")
      40.times { server.tick; sleep 0.005 }
      socket.read.to_s[/\d{3}/]
    end
    old = server.token
    check 'mã đúng thì chạy', call[old] == '200' && runs == 1
    server.renew
    check 'mã của lượt trước thì bị từ chối', call[old] == '403' && runs == 1
    check 'mã mới thì chạy', call[server.token] == '200' && runs == 2
    server.close
  end
end

fails = ClaudeChatChatTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
