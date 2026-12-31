# encoding: UTF-8
# Kiểm tra khung chat qua các tình huống làm việc: lưu file, đổi file, phiên cũ bị mất, bấm Dừng, lỗi của hãng, hỏi cho phép.
#   ruby dev/test_chat.rb           (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Lớp Chat, Turn, McpServer, Tools là mã thật; SketchUp và chương trình của hãng là giả, không gọi mạng.
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = ENV['LOCALAPPDATA']

require File.join(__dir__, 'fake_sketchup.rb')

module AiChatChatTest
  C = VGD::AiChat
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
    chat.instance_variable_get(:@tab).data['log'].map { |m| [m['role'], m['text']] }
  end

  # Gửi một tin và chạy tới khi xong, hoặc tới khi hết số nhịp
  def self.send_text(chat, text, *scripts, ticks: 50, spoken: false)
    C::WinProcess.scripts = scripts
    dialog(chat).callbacks['send'].call(nil, text, [], spoken)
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
    @folder = %w[a b c].map { |n| File.join(ENV['LOCALAPPDATA'], n).tap { |d| FileUtils.mkdir_p(d) } }
    saving
    new_files
    lost_session
    silent_turn
    stopping
    errors
    permission
    tray
    old_chats
    stale_commands
    levels
    planning
    two_windows
    leftovers
    undoing
    own_undo
    manual_edits
    backups
    links
    working_time
    voice
    account_limits
    real_models
    shared_rules
    attached_files
    tabs
    tab_drafts
    tab_versions
    comments
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  # Khung nằm như tray (dock.rb): nút trong trang, nút toolbar, hỏi phép lúc đang thu gọn
  def self.tray
    chat = new_chat("#{@folder[0]}/tray.skp")
    dialog(chat).callbacks['ready'].call(nil)
    check 'không áp mép được thì trang chỉ có khung tự do', events(chat, 'tray').last == { 'type' => 'tray', 'able' => false, 'side' => 'free', 'folded' => false, 'corner' => 'br', 'bubble' => true, 'soft' => false, 'big' => false, 'over' => [0, 0] }
    dock = chat.instance_variable_get(:@dock)
    asked = []
    folded = true
    dock.define_singleton_method(:side=) { |side| asked << [:side, side] }
    dock.define_singleton_method(:fold) { |wanted, ratio = nil| (asked << [:fold, wanted, ratio]) && folded = wanted }
    dock.define_singleton_method(:folded?) { folded }
    dialog(chat).callbacks['tray'].call(nil, 'left')
    dialog(chat).callbacks['fold'].call(nil, true, 1.25)
    check 'nút trong trang: chọn mép, thu gọn kèm tỉ lệ màn hình', asked == [[:side, 'left'], [:fold, true, 1.25]], asked
    C::WinProcess.scripts = [[start, :wait, :wait, :wait, said('Xong'), DONE]]
    dialog(chat).callbacks['pick_mode'].call(nil, 'default')
    dialog(chat).callbacks['send'].call(nil, 'vẽ', [])
    Sketchup.status_text = nil
    chat.instance_variable_get(:@tools).call('run_ruby', 'code' => format(ADD, 'A')) { |_| nil }
    check 'đang thu gọn mà cần phép: không tự bung, nhắc ở thanh trạng thái', folded && events(chat, 'question').size == 1 && Sketchup.status_text.to_s.include?('dải mỏng'), [folded, events(chat, 'question'), Sketchup.status_text, chat.send(:mode), log(chat), events(chat, 'running'), chat.send(:working_here?)]
    dialog(chat).callbacks['answer'].call(nil, events(chat, 'question').last['id'], true, false)
    20.times { UI.timer&.call }
    check 'làm xong lúc đang thu gọn cũng nhắc', Sketchup.status_text.include?('đã xong')
    asked.clear
    chat.toggle
    check 'bấm nút toolbar lúc đang thu gọn thì mở ra, không đóng', asked == [[:fold, false, nil]] && chat.visible? && !folded
    chat.toggle
    check 'bấm lần nữa mới đóng', !chat.visible?
    chat.shutdown
  end

  # Lượt chat mà bot chạy mấy lệnh Ruby thật vào model giả
  def self.work(chat, text, *codes)
    C::WinProcess.scripts = [[start, :wait, :wait, said('Xong'), DONE]]
    dialog(chat).callbacks['send'].call(nil, text, [])
    tools = chat.instance_variable_get(:@tools)
    answers = codes.map { |code| code.is_a?(Proc) ? code.call : tools.call('run_ruby', 'code' => code) { |r| @said = r['content'][0]['text'] } && @said }
    20.times { UI.timer&.call }
    answers
  end

  def self.chat_with_model(name)
    chat = new_chat("#{@folder[0]}/#{name}.skp")
    model = Sketchup.active_model
    model.listener = ->(what) { C::Pins.refresh; chat.model_changed(what) }
    model.add('Có sẵn')
    [chat, model]
  end

  def self.names(model)
    model.entities.map(&:name)
  end

  ADD = "m = Sketchup.active_model; m.start_operation('Vẽ', true); m.entities.add_item('%s'); m.commit_operation"

  def self.undoing
    chat, model = chat_with_model('lui')
    ready = -> { events(chat, 'undo').last['ready'] }
    work(chat, 'xem thôi', 'Sketchup.active_model.path')
    check 'bot chỉ xem thì không có nút hoàn tác', !ready.call
    work(chat, 'vẽ', format(ADD, 'A'), format(ADD, 'B'), "Sketchup.active_model.entities.add_item('C'); Sketchup.active_model.entities.add_item('D')")
    check 'bot sửa xong thì có nút hoàn tác', ready.call && names(model) == ['Có sẵn', 'A', 'B', 'C', 'D']
    check 'bot quên bọc thao tác thì được bọc giúp thành một bước', model.log.count('AI Chat') == 1
    UI.asked = []
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'một nút lùi hết cả lượt, không lố sang việc trước, không hỏi thừa', names(model) == ['Có sẵn'] && UI.asked.empty? && log(chat).last[1].start_with?('Đã hoàn tác cả lượt vừa rồi (3 bước)'), [names(model), log(chat).last]
    check 'lùi rồi thì nút biến mất', !ready.call
    3.times { model.redo }
    check 'Ctrl+Y lấy lại đủ, nút hiện lại', names(model).size == 5 && ready.call
    3.times { model.undo }
    work(chat, 'tiếp')
    check 'người dùng tự Ctrl+Z hết phần bot làm thì bot được báo', C::WinProcess.prompts.last.include?('đã hoàn tác hết phần bot sửa')

    work(chat, 'vẽ', format(ADD, 'A'), format(ADD, 'B'))
    model.undo
    work(chat, 'tiếp')
    check 'lùi một phần thì bot được bảo xem lại', C::WinProcess.prompts.last.include?('hoàn tác một phần')

    work(chat, 'vẽ', format(ADD, 'X'), -> { model.add('Tay giữa') }, format(ADD, 'Y'))
    model.add('Tay sau')
    before = names(model)
    UI.answer = 0
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'có phần tự sửa xen giữa: hỏi trước, nói rõ mấy thao tác, không đồng ý thì giữ nguyên', names(model) == before && UI.asked.last.include?('có 2 thao tác khác'), UI.asked.last
    model.undo
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'tự lùi bớt thì đếm lại đúng', UI.asked.last.include?('có 1 thao tác khác'), UI.asked.last
    UI.answer = IDOK
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'đồng ý thì lùi hết', names(model) == ['Có sẵn', 'A'], names(model)

    work(chat, 'vẽ', format(ADD, 'Z'))
    model.undo_works = false
    UI.late = []
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'đang hoàn tác thì chưa nhận tin mới, chưa tải lại code', chat.busy_reason == 'Đang hoàn tác.'
    UI.late.each(&:call)
    check 'SketchUp không lùi được thì báo thật, không treo', log(chat).last[1].include?('không cho lùi thêm') && chat.busy_reason.nil?
    model.undo_works = true

    said = work(chat, 'vẽ', "Sketchup.active_model.entities.add_item('hỏng'); raise 'lỗi giữa chừng'")[0]
    check 'code không bọc thao tác mà lỗi giữa chừng thì phần dở được huỷ', !names(model).include?('hỏng') && said.include?('Đã huỷ thao tác dở') && !ready.call, said
    pins = C::Pins.current
    pins.add({ 'path' => '', 'names' => [], 'world' => [0, 0, 0], 'local' => [0, 0, 0], 'camera' => nil }, 'nâng lên')
    work(chat, 'sửa theo comment', -> { chat.instance_variable_get(:@tools).call('reply_pin', 'so' => 1, 'tra_loi' => 'Đã nâng') { |r| r } })
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'câu trả lời dưới comment cũng lùi theo, comment thì còn', C::Pins.current.all.map { |p| p['replies'] } == [[]], C::Pins.current.all
  end

  # "Đạt khi": bot làm sai thì lùi đúng phần của mình, phần người dùng sửa sau đó không mất
  def self.own_undo
    chat, model = chat_with_model('tu lui')
    back = lambda do
      chat.instance_variable_get(:@tools).call('undo_last', {}) { |r| @bad = r['isError'] && @said = r['content'][0]['text']; @good = r['content'][0]['text'] unless r['isError'] }
      @bad ? @said : @good
    end
    work(chat, 'vẽ', back)
    check 'chưa sửa gì thì nói chưa có gì để lùi', @bad && @said.include?('Chưa có lần sửa nào')
    two = "#{format(ADD, 'C')}; #{format(ADD, 'D')}"
    work(chat, 'vẽ', format(ADD, 'A'), format(ADD, 'B'), two, back)
    check 'lùi đúng một lần gọi, dù lần đó có hai thao tác', names(model) == ['Có sẵn', 'A', 'B'] && @good.include?('2 bước'), [names(model), @said]
    check 'nút hoàn tác cả lượt vẫn đúng phần còn lại', events(chat, 'undo').last['ready']
    work(chat, 'sai rồi, lùi lại đi', back, back)
    check 'lùi được cả lần sửa ở lượt trước, từng lần một', names(model) == ['Có sẵn'] && !@bad, [names(model), @said]
    work(chat, 'lùi nữa', back)
    check 'hết phần của mình thì dừng, không lố sang việc có sẵn', @bad && names(model) == ['Có sẵn']

    work(chat, 'vẽ', format(ADD, 'X'))
    model.add('Tay')
    work(chat, 'lùi', back)
    check 'người dùng sửa sau đó: từ chối, không mất gì', @bad && @said.include?('thao tác của người dùng') && names(model) == ['Có sẵn', 'X', 'Tay'], [@said, names(model)]
    model.undo
    work(chat, 'lùi', back)
    check 'người dùng vừa tự bấm Ctrl+Z: không lùi chồng lên', @bad && @said.include?('vừa tự lùi') && names(model) == ['Có sẵn', 'X']
    inside = "m = Sketchup.active_model; #{format(ADD, 'P')}; m.listener.call(:committed); #{format(ADD, 'Q')}"
    work(chat, 'vẽ', inside, back)
    check 'việc của plugin khác nằm giữa lần sửa: từ chối', @bad && names(model).last == 'Q', [@said, names(model)]

    work(chat, 'vẽ', format(ADD, 'Y'))
    heard = model.listener
    model.listener = nil
    model.add('Lén')
    model.listener = heard
    before = names(model)
    work(chat, 'lùi', back)
    check 'có thao tác mà SketchUp không báo: lùi trúng thì làm lại ngay, không mất phần đó', @bad && names(model) == before && @said.include?('không phải của mình'), [@said, names(model)]
    work(chat, 'lùi', back)
    check 'sau đó không thử lùi nữa', @bad && names(model) == before

    work(chat, 'vẽ', format(ADD, 'Z'))
    model.undo_works = false
    UI.late = []
    tools = chat.instance_variable_get(:@tools)
    answer = nil
    C::WinProcess.scripts = [[start] + [:wait] * 40 + [DONE]]
    dialog(chat).callbacks['send'].call(nil, 'lùi', [])
    tools.call('undo_last', {}) { |r| answer = r }
    check 'SketchUp không lùi được thì chờ rồi báo thật', answer.nil? && UI.late.each(&:call) && answer['isError'] && answer['content'][0]['text'].include?('không báo'), answer
    model.undo_works = true
    50.times { UI.timer&.call }

    work(chat, 'vẽ', format(ADD, 'M'), format(ADD, 'N'), back, format(ADD, 'O'))
    UI.asked = []
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'bot tự lùi rồi làm lại: nút hoàn tác cả lượt vẫn lùi đủ, không lố', names(model) == before + ['Z'] && UI.asked.empty?, [names(model), UI.asked]
    work(chat, 'vẽ', format(ADD, 'R'))
    work(chat, 'lùi rồi vẽ', back, format(ADD, 'S'))
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'lùi sang phần lượt trước rồi vẽ tiếp: nút chỉ lùi phần vẽ mới', names(model) == before + ['Z'], names(model)

    work(chat, 'vẽ', format(ADD, 'K'))
    dialog(chat).callbacks['pick_mode'].call(nil, 'plan')
    work(chat, 'lùi', back)
    check 'cấp Plan thì không lùi', @bad && @said.include?('Plan') && names(model).last == 'K'
    dialog(chat).callbacks['pick_mode'].call(nil, 'acceptEdits')
    chat.switch_model(true, Sketchup.active_model = Sketchup::Model.new("#{@folder[0]}/khac.skp"))
    work(chat, 'lùi', back)
    check 'mở file khác thì quên, không lùi trong file mới', @bad && @said.include?('Chưa có')
  end

  def self.manual_edits
    chat, model = chat_with_model('tay')
    work(chat, 'vẽ', format(ADD, 'Hông'), format(ADD, 'Nóc'))
    work(chat, 'tiếp')
    check 'người dùng không sửa gì thì không báo gì', !C::WinProcess.prompts.last.include?('tự sửa')
    first, side, top = model.entities
    side.move(5)
    top.name = 'Nóc tủ'
    first.erase!
    model.add('Kệ')
    work(chat, 'tiếp')
    line = C::WinProcess.prompts.last[/^\[Người dùng vừa tự sửa: .*\]$/].to_s
    check 'bot biết người dùng vừa thêm, xoá, dời, đổi tên món nào', ['thêm Kệ (id', 'xoá Có sẵn', "Hông (id #{side.persistent_id}): dời hoặc xoay", "Nóc tủ (id #{top.persistent_id}): đổi tên"].all? { |t| line.include?(t) }, line
    work(chat, 'tiếp')
    check 'báo một lần, lượt sau không nhắc lại', !C::WinProcess.prompts.last.include?('tự sửa')
    20.times { |i| model.add("M#{i}") }
    work(chat, 'tiếp')
    check 'sửa nhiều món thì báo gọn', C::WinProcess.prompts.last.include?('và 12 món khác') && C::WinProcess.prompts.last.size < 900, C::WinProcess.prompts.last.size
    model.active_path = [side]
    work(chat, 'thêm đợt')
    check 'bot biết đang mở sửa nhóm nào', C::WinProcess.prompts.last.include?("đang mở để sửa nhóm Hông (id #{side.persistent_id})") && !C::WinProcess.prompts.last.include?('tự sửa'), C::WinProcess.prompts.last
    model.active_path = nil
    limit = C::Changes::LIMIT
    C::Changes.send(:remove_const, :LIMIT)
    C::Changes.const_set(:LIMIT, 3)
    model.add('Nữa')
    work(chat, 'tiếp')
    check 'model quá nhiều món thì bỏ qua, không làm chậm', !C::WinProcess.prompts.last.include?('tự sửa')
    C::Changes.send(:remove_const, :LIMIT)
    C::Changes.const_set(:LIMIT, limit)
  end

  def self.backups
    chat, model = chat_with_model('tủ bếp')
    work(chat, 'xem', 'Sketchup.active_model.path')
    check 'chỉ xem thì không chép file', model.copies.empty?
    work(chat, 'vẽ', format(ADD, 'A'), format(ADD, 'B'))
    file = model.copies[0].to_s
    check 'trước khi sửa thì chép một bản, một lần cho cả lượt', model.copies.size == 1 && File.basename(file) =~ /\Atủ bếp_\d{6}_\d{6}\.skp\z/ && Marshal.load(File.binread(file))[:items].size == 1, model.copies
    check 'có ghi trong khung chat, có nút mở', log(chat).any? { |_, t| t.start_with?('Đã sao lưu file trước khi sửa: tủ bếp_') } && events(chat, 'undo').last['backup']
    dialog(chat).callbacks['open_backups'].call(nil)
    check 'mở đúng thư mục bản sao', UI.opened.last == "file:///#{File.dirname(file)}"
    work(chat, 'vẽ', format(ADD, 'C'))
    check 'vừa chép xong thì lượt sau khỏi chép lại', model.copies.size == 1
    C::Backup.instance_variable_get(:@last)[model.path] = [Time.now - 700, 0.1]
    work(chat, 'vẽ', format(ADD, 'D'))
    check 'quá 10 phút thì chép bản mới, bản cũ còn nguyên', model.copies.uniq.size == 2 && model.copies.all? { |f| File.file?(f) }, model.copies
    C::Backup.instance_variable_get(:@last)[model.path] = [Time.now - 700, 20]
    work(chat, 'vẽ', format(ADD, 'E'))
    check 'model chép lâu thì giãn ra', model.copies.size == 2
    C::Backup.instance_variable_get(:@last).clear
    model.copy_fails = true
    work(chat, 'vẽ', format(ADD, 'F'))
    check 'không chép được thì báo, vẫn làm tiếp', log(chat).any? { |_, t| t.start_with?('Chưa sao lưu được') } && names(model).include?('F')
  end

  def self.links
    chat = new_chat('')
    UI.opened.clear
    ['https://a.com/x?a=1&b=2', 'javascript:alert(1)', 'file:///C:/Windows/System32/calc.exe', 'C:/x.exe', "https://a.com/\ncalc", 'https://a.com/" & calc', 'HTTP//x', 'ms-settings:x'].each { |a| dialog(chat).callbacks['open_link'].call(nil, a) }
    check 'link chỉ mở địa chỉ web', UI.opened == ['https://a.com/x?a=1&b=2'], UI.opened
  end

  # Thay đồng hồ của Meter bằng số giây tự đặt
  def self.with_clock
    @now = 0
    C::Meter.send(:alias_method, :real_now, :now)
    C::Meter.send(:define_method, :now) { AiChatChatTest.now }
    yield
  ensure
    C::Meter.send(:alias_method, :now, :real_now)
  end

  def self.now
    @now
  end

  def self.working_time
    with_clock do
      chat = new_chat("#{@folder[0]}/dong_ho.skp")
      line = -> { events(chat, 'usage').last['value'] }
      wait = [:wait] * 200
      numbers = { 'input_tokens' => 5, 'output_tokens' => 2 }
      send_text(chat, 'vẽ', [start, *wait[0, 60], said('xong'), DONE.merge('usage' => numbers)], ticks: 1)
      check 'gửi xong thì đồng hồ chạy từ 0', events(chat, 'clock').last == { 'type' => 'clock', 'seconds' => 0.0, 'ticking' => true }, events(chat, 'clock')
      @now = 30
      chat.send(:ask, [C::Risk::SAVE], ['a.pdf'], 'code') { |_| nil }
      check 'chờ người dùng bấm thì đồng hồ đứng lại', events(chat, 'clock').last.values_at('seconds', 'ticking') == [30.0, false], events(chat, 'clock').last(3)
      @now = 100
      dialog(chat).callbacks['ready'].call(nil)
      check 'mở lại khung vẫn đúng số giây', events(chat, 'clock').last.values_at('seconds', 'ticking') == [30.0, false], events(chat, 'clock').last(3)
      dialog(chat).callbacks['answer'].call(nil, events(chat, 'question').last['id'], true)
      check 'bấm xong thì chạy tiếp', events(chat, 'clock').last.values_at('seconds', 'ticking') == [30.0, true]
      @now = 112
      70.times { UI.timer&.call }
      check 'xong lượt thì ghi tổng thời gian cạnh số token', line.call.values_at('work', 'wait', 'new', 'out') == [42.0, 70.0, 5, 2], line.call
      send_text(chat, 'vẽ', [start, *wait], ticks: 1)
      check 'lượt mới thì xoá số cũ', line.call.nil?
      @now = 120
      dialog(chat).callbacks['stop'].call(nil)
      check 'bấm Dừng vẫn có thời gian, không bịa số token', line.call.values_at('work', 'new') == [8.0, nil], line.call
    end
  end

  # Windows giả: ghi lại các phím đã gửi
  def self.voice
    chat = new_chat("#{@folder[0]}/giong_noi.skp")
    build = 26_100
    keys = []
    language = 'vi'
    accept = true
    C::Voice.define_singleton_method(:build) { build }
    C::Voice.define_singleton_method(:language) { language }
    C::Voice.define_singleton_method(:send_keys) { |list| keys << list && accept }
    press = lambda do |agreed = false|
      dialog(chat).callbacks['voice'].call(nil, agreed)
      events(chat, 'voice').last.values_at('state', 'language')
    end
    check 'lần đầu bấm micro thì hỏi trước, chưa mở gì', press[] == ['ask', nil] && keys.empty?
    check 'đồng ý thì gửi Win + H, thả đủ phím', press[true] == %w[on vi] && keys == [[[C::Voice::WIN, 0], [C::Voice::KEY_H, 0], [C::Voice::KEY_H, 2], [C::Voice::WIN, 2]]], keys
    check 'lần sau không hỏi lại', press[] == %w[on vi] && keys.size == 2
    language = 'missing'
    accept = false
    check 'Windows không nhận phím thì báo tự bấm, kèm chuyện thiếu tiếng Việt', press[] == %w[manual missing]
    build = 19_045
    check 'Windows 10 thì báo, không gửi phím', press[] == ['old', nil] && keys.size == 3
    build = nil
    check 'không đọc được bản Windows thì vẫn mở', press[][0] == 'manual' && keys.size == 4
    dialog(chat).callbacks['draft'].call(nil, 'tin nói dở', [], true)
    dialog(chat).callbacks['ready'].call(nil)
    check 'đóng mở lại khung vẫn nhớ tin nháp có chữ nói', events(chat, 'state').last['draft'] == { 'text' => 'tin nói dở', 'images' => [], 'files' => [], 'spoken' => true }
  end

  # ---- nhiều tab trong SketchUp 2027

  def self.open_tab(name)
    path = name.empty? ? '' : "#{@folder[1]}/#{name}.skp"
    Sketchup::Model.new(path).tap { |model| model.add('Có sẵn') }
  end

  # Đổi tab mà SketchUp không báo gì: khung chat phải tự thấy
  def self.go_to(model)
    Sketchup.active_model = model
    3.times { UI.timer&.call }
  end

  def self.shown(chat)
    events(chat, 'state').last['log'].map { |m| m['text'] }
  end

  def self.saved_log(model)
    C::Store.read_json(C::Store.chat_file(model.path)).to_h['log'].to_a.map { |m| m['text'] }
  end

  def self.tabs
    Sketchup.tabs = true
    a = open_tab('tab_a')
    b = open_tab('tab_b')
    Sketchup.active_model = a
    chat = C::Chat.new
    chat.instance_variable_get(:@setup).define_singleton_method(:state) { 'ready' }
    chat.instance_variable_get(:@setup).define_singleton_method(:check) { nil }
    chat.show
    dialog(chat).callbacks['ready'].call(nil)
    [a, b].each { |m| m.listener = ->(what) { C::Pins.refresh; chat.model_changed(what, m) } }
    long = [start, :wait] + [:wait] * 400
    tools = -> { chat.instance_variable_get(:@tools) }
    answers = []
    draw = ->(name) { tools.call.call('run_ruby', 'code' => format(ADD, name)) { |r| answers << r['content'][0]['text'] } }
    stop = -> { dialog(chat).callbacks['stop'].call(nil) }

    send_text(chat, 'việc A', [start('pa'), said('Xong A'), DONE])
    go_to(b)
    check 'đổi tab thì hiện đoạn chat của tab đó', shown(chat).empty? && events(chat, 'state').last['file'] == 'tab_b.skp', events(chat, 'state').last
    send_text(chat, 'việc B', [start('pb'), said('Xong B'), DONE])
    check 'mỗi tab một đoạn chat, không ghi lẫn sang file kia', saved_log(a) == ['việc A', 'Xong A'] && saved_log(b) == ['việc B', 'Xong B'], [saved_log(a), saved_log(b)]
    check 'mỗi tab một cuộc trò chuyện với bot', !C::WinProcess.commands.last.include?('--resume')
    go_to(a)
    check 'quay lại tab cũ thì đoạn chat cũ còn nguyên', shown(chat) == ['việc A', 'Xong A']
    b.path = "#{@folder[1]}/tab_b2.skp"
    chat.model_saved(b)
    check 'lưu tên mới ở tab kia không đụng đoạn chat đang hiện', saved_log(b) == ['việc B', 'Xong B'] && shown(chat) == ['việc A', 'Xong A'] && saved_log(a) == ['việc A', 'Xong A']

    send_text(chat, 'vẽ', long.dup, ticks: 1)
    draw['Một']
    go_to(b)
    draw['Hai']
    check 'đang ở tab khác thì lệnh vẽ phải chờ, không vẽ vào tab nào', names(b) == ['Có sẵn'] && names(a) == ['Có sẵn', 'Một'] && answers.size == 1, [names(a), names(b)]
    where = events(chat, 'elsewhere').last
    check 'báo rõ bot đang chờ ở tab nào', where && where['state'] == 'wait' && where['file'] == 'tab_a.skp', where
    count = log(chat).size
    dialog(chat).callbacks['send'].call(nil, 'xen ngang', [], false)
    check 'bot đang bận ở tab kia thì tin ở tab này chưa gửi, không mất chữ', log(chat).size == count && events(chat, 'state').last['draft']['text'] == 'xen ngang'
    go_to(a)
    check 'quay lại đúng tab thì làm tiếp vào tab đó', names(a) == ['Có sẵn', 'Một', 'Hai'] && names(b) == ['Có sẵn'] && answers.size == 2, [names(a), names(b)]
    check 'sao lưu đúng file của tab đó', a.copies.size == 1 && b.copies.empty?
    go_to(b)
    stop.call
    check 'bấm Dừng ở tab kia vẫn dừng được, ghi vào đúng đoạn chat', saved_log(a).last == 'Đã dừng.' && saved_log(b) == ['việc B', 'Xong B'] && events(chat, 'elsewhere').last['state'].nil?
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'nút hoàn tác không lùi nhầm tab', names(a).size == 3 && names(b) == ['Có sẵn'] && !events(chat, 'undo').last['ready']
    go_to(a)
    dialog(chat).callbacks['undo_turn'].call(nil)
    check 'về đúng tab thì hoàn tác được', names(a) == ['Có sẵn'], names(a)

    asked = C::Gate::MODES[0][0]
    dialog(chat).callbacks['pick_mode'].call(nil, asked)
    send_text(chat, 'vẽ', long.dup, ticks: 1)
    draw['Ba']
    question = events(chat, 'question').last['id']
    Sketchup.active_model = b
    dialog(chat).callbacks['answer'].call(nil, question, true)
    check 'bấm Cho phép ngay sau khi đổi tab cũng không vẽ nhầm', names(a) == ['Có sẵn'] && names(b) == ['Có sẵn'], [names(a), names(b)]
    go_to(a)
    check 'quay lại thì vẽ đúng chỗ đã cho phép', names(a) == ['Có sẵn', 'Ba']
    stop.call
    dialog(chat).callbacks['pick_mode'].call(nil, 'acceptEdits')

    send_text(chat, 'mở file khác rồi vẽ', long.dup, ticks: 1)
    answers.clear
    tools.call.call('run_ruby', 'code' => "Sketchup.open_file('C:/moi mo.skp'); Sketchup.active_model.entities.add_item('Lạc')") { |r| answers << r['content'][0]['text'] }
    dialog(chat).callbacks['answer'].call(nil, events(chat, 'question').last['id'], true)
    check 'bot tự mở tab khác thì phần sau của lệnh không vẽ vào tab đó', names(Sketchup.active_model).empty? && answers.last.include?('tab khác'), [names(Sketchup.active_model), answers]
    go_to(a)
    count = names(a).size
    tools.call.call('run_ruby', 'code' => "UI.start_timer(0) { Sketchup.active_model.entities.add_item('Trễ') }") { |r| answers << r['content'][0]['text'] }
    check 'bot không hẹn giờ vẽ sau được, vì lúc đó có thể đang ở tab khác', names(a).size == count && answers.last.include?('Không hẹn giờ')
    stop.call

    send_text(chat, 'vẽ', long.dup, ticks: 1)
    go_to(b)
    draw['Bốn']
    a.closed = true
    chat.tab_closing(a)
    3.times { UI.timer&.call }
    check 'đóng tab bot đang làm thì dừng và báo, không vẽ sang tab khác', chat.busy_reason.nil? && names(b) == ['Có sẵn'] && saved_log(a).last.include?('đã đóng') && events(chat, 'elsewhere').last['state'] == 'closed', [saved_log(a).last(2), events(chat, 'elsewhere').last]
    check 'tab còn lại vẫn dùng bình thường', shown(chat) == ['việc B', 'Xong B']
    send_text(chat, 'tiếp B', [start('pb'), said('Ok'), DONE])
    check 'và nối đúng cuộc trò chuyện của nó', C::WinProcess.commands.last.include?('--resume pb')

    again = open_tab('tab_a')
    go_to(again)
    check 'mở lại file đã đóng thì đoạn chat cũ còn', shown(chat).first(2) == ['việc A', 'Xong A']
    send_text(chat, 'vẽ', long.dup, ticks: 1)
    again.closed = true
    go_to(b)
    check 'đóng tab đang hiện lúc bot đang làm: qua tab kế vẫn thấy lời báo', events(chat, 'elsewhere').last.values_at('state', 'file') == ['closed', 'tab_a.skp'] && chat.busy_reason.nil?, events(chat, 'elsewhere').last
    check 'tab đóng mà SketchUp không báo thì vẫn chạy tiếp được', shown(chat).last == 'Ok'
    Sketchup.active_model = nil
    3.times { UI.timer&.call }
    check 'đóng hết tab thì khung chat không lỗi', events(chat, 'state').last['log'].empty?
    chat.shutdown
  ensure
    Sketchup.tabs = false
  end

  def self.tab_versions
    multi = lambda do |version|
      Sketchup.define_singleton_method(:version) { version }
      C::Tab.multi?
    ensure
      Sketchup.singleton_class.send(:remove_method, :version)
    end
    check 'chỉ SketchUp 2027 trở lên mới coi là có tab', %w[22.0.354 24.0.1 26.2.10 27.0.1].map(&multi) == [false, false, false, true]
  end

  def self.tab_drafts
    Sketchup.tabs = true
    one = open_tab('')
    two = open_tab('')
    Sketchup.active_model = one
    chat = C::Chat.new
    chat.instance_variable_get(:@setup).define_singleton_method(:state) { 'ready' }
    chat.instance_variable_get(:@setup).define_singleton_method(:check) { nil }
    chat.show
    dialog(chat).callbacks['ready'].call(nil)
    state = -> { events(chat, 'state').last }
    first = state.call['tab']
    send_text(chat, 'việc một', [start, said('Ok'), DONE])
    go_to(two)
    check 'hai tab đều chưa lưu vẫn là hai đoạn chat', shown(chat).empty? && state.call['tab'] != first
    dialog(chat).callbacks['draft'].call(nil, 'gõ dở ở tab một', [], false, first)
    check 'chữ gõ dở ở lại đúng tab', state.call['draft']['text'] == ''
    go_to(one)
    check 'quay lại thì chữ gõ dở còn', shown(chat) == ['việc một', 'Ok'] && state.call['draft']['text'] == 'gõ dở ở tab một'
    Sketchup.active_model = two
    dialog(chat).callbacks['send'].call(nil, 'vẽ ở tab một', [], false, first)
    check 'vừa đổi tab mà bấm gửi thì không gửi nhầm, có báo', chat.busy_reason.nil? && state.call['log'].empty? && events(chat, 'message').last['text'].include?('chưa gửi')
    go_to(one)
    check 'tin đó còn trong ô nhắn của tab cũ', state.call['draft']['text'] == 'vẽ ở tab một'
    one.path = "#{@folder[1]}/mot.skp"
    chat.model_saved(one)
    check 'lưu tab lần đầu thì đoạn chat đi theo đúng tab', saved_log(one) == ['việc một', 'Ok'] && events(chat, 'file').last['file'] == 'mot.skp'
    chat.shutdown
  ensure
    Sketchup.tabs = false
  end

  def self.account_limits
    chat = new_chat("#{@folder[0]}/han_muc.skp")
    shown = -> { events(chat, 'limits').last }
    dialog(chat).callbacks['ready'].call(nil)
    check 'chưa chat thì chưa có số, nói rõ hãng', shown.call['windows'].nil? && shown.call['name'] == 'Claude' && !shown.call['can_read'], shown.call
    info = { 'unifiedWindows' => { 'five_hour' => { 'utilization' => 0.42, 'resetsAt' => 100 }, 'seven_day' => { 'utilization' => 0.17, 'resetsAt' => 900 } } }
    send_text(chat, 'xin chào', [start, { 'type' => 'rate_limit_event', 'rate_limit_info' => info }, said('Chào'), DONE])
    check 'Claude báo trong lúc trả lời thì hiện ngay', shown.call['windows'].map { |w| w['used'] } == [42, 17] && shown.call['at']
    check 'không chạy thêm lệnh nào để hỏi', C::WinProcess.commands.last.include?('stream-json')
    chat = new_chat("#{@folder[0]}/han_muc2.skp")
    dialog(chat).callbacks['ready'].call(nil)
    check 'mở file khác vẫn thấy số lần trước', shown.call['windows'].size == 2
    dialog(chat).callbacks['login'].call(nil)
    check 'đăng nhập lại thì bỏ số cũ', shown.call['windows'].nil?
    chatgpt(chat, shown)
  end

  # Cùng một bộ quy tắc phải tới cả ba hãng, và chỉ gửi lại khi cần
  def self.shared_rules
    %w[openai google].each { |id| C::Store.save_setting(id, C::Store.settings['claude']) }
    dialog = nil
    chat = new_chat("#{@folder[0]}/quy_tac.skp")
    dialog = dialog(chat)
    shown = -> { events(chat, 'rules').last }
    finish = {
      'claude:' => [start('c1'), said('Ok'), DONE],
      'openai:' => [{ 'type' => 'thread.started', 'thread_id' => 'o1' }, { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Ok' } }, { 'type' => 'turn.completed', 'usage' => {} }],
      'google:gemini-helium-medium' => [{ 'event' => 'init', 'conversation_id' => 'g1' }, { 'event' => 'step_update', 'step_update' => { 'step_type' => 'agent_response', 'state' => 'DONE', 'text_delta' => 'Ok' } }, { 'event' => 'result', 'result' => { 'status' => 'SUCCESS' } }]
    }
    C::WinProcess.limits = {}
    # Chữ thật mà hãng nhận; Gemini nhận trong JSON
    ask = lambda do |choice, words = 'vẽ tủ', script = finish[choice]|
      dialog.callbacks['pick_model'].call(nil, choice)
      send_text(chat, words, script.dup)
      sent = C::WinProcess.prompts.last
      choice.start_with?('google') ? JSON.parse(sent)['message']['content'] : sent
    end
    part = ->(text) { text[%r{<quy_tac_nguoi_dung>.*?</quy_tac_nguoi_dung>}m] }
    check 'chưa có quy tắc thì không gửi thêm chữ nào', finish.keys.none? { |c| ask[c].include?('quy_tac_nguoi_dung>') }
    dialog.callbacks['rule_add'].call(nil, 'Gọi người dùng là anh')
    dialog.callbacks['rule_add'].call(nil, 'Ván mặc định dày 18 mm')
    check 'thêm quy tắc thì danh sách hiện ngay', shown.call['list'].map { |r| r['text'] } == ['Gọi người dùng là anh', 'Ván mặc định dày 18 mm'] && shown.call['size'].positive?
    got = finish.keys.map { |c| part[ask[c]] }
    check 'cả ba hãng nhận đúng cùng một bộ, ngay giữa đoạn chat đang có', got.uniq.size == 1 && got[0].include?("1. Gọi người dùng là anh\n2. Ván mặc định dày 18 mm"), got
    check 'không hiện phần gửi kèm trong khung chat', log(chat).none? { |_, text| text.include?('quy_tac') }
    check 'đã gửi rồi thì tin sau không gửi lại', finish.keys.none? { |c| part[ask[c]] }
    dialog.callbacks['rule_edit'].call(nil, shown.call['list'][1]['id'], 'Ván mặc định dày 17')
    check 'sửa quy tắc giữa chừng: tin kế tiếp của hãng nào cũng có bộ mới', finish.keys.map { |c| part[ask[c]].to_s.include?('2. Ván mặc định dày 17') }.all?
    times = Array.new(C::Rules::EVERY + 1) { part[ask['claude:']] ? 1 : 0 }
    check 'đoạn chat dài thì lâu lâu gửi lại một lần', times.sum == 1, times
    ask['claude:', 'hỏng', [start('c1'), failed('hỏng')]]
    check 'lượt hỏng thì lượt sau gửi lại cho chắc', part[ask['claude:']]
    C::Rules.add('Trả lời thật ngắn')
    check 'cửa sổ SketchUp khác thêm quy tắc thì cửa sổ này cũng theo', part[ask['openai:']].include?('3. Trả lời thật ngắn')
    dialog.callbacks['rule_add'].call(nil, 'trả lời thật ngắn')
    check 'trùng thì báo, không thêm', shown.call['error'].to_s.include?('Đã có') && shown.call['list'].size == 3
    shown.call['list'].each { |r| dialog.callbacks['rule_delete'].call(nil, r['id']) }
    check 'xoá hết thì báo cho hãng thôi theo, đúng một lần', finish.keys.map { |c| part[ask[c]].to_s.include?('bỏ hết quy tắc') }.all? && finish.keys.none? { |c| part[ask[c]] }
    C::Rules.add('Gọi người dùng là anh')
    dialog.callbacks['new_chat'].call(nil)
    check 'chat mới thì có quy tắc ngay từ tin đầu', finish.keys.all? { |c| part[ask[c]] }
    remember(chat, finish)
    shared_skills(ask)
    shared_notes(chat, ask, finish)
    taught_files(chat)
    old_standards(chat, ask, finish)
  ensure
    C::Rules.list.each { |r| C::Rules.delete(r['id']) }
    dialog&.callbacks&.[]('pick_model')&.call(nil, 'claude:')
  end

  # Kinh nghiệm đi cùng quy tắc tới cả ba hãng, đổi thì gửi bộ mới, bỏ hết thì báo
  def self.shared_notes(chat, ask, finish)
    panel = dialog(chat).callbacks
    shown = -> { events(chat, 'notes').last }
    part = ->(text) { text[%r{<kinh_nghiem>.*?</kinh_nghiem>}m] }
    panel['exp_add'].call(nil, 'Tủ âm tường trừ 20 mm mỗi bên', 'Tủ áo')
    got = finish.keys.map { |c| part[ask[c]] }
    check 'thêm kinh nghiệm: cả ba hãng nhận cùng một bộ ngay tin sau', got.uniq.size == 1 && got[0].to_s.include?('- [Tủ áo] Tủ âm tường trừ 20 mm mỗi bên'), got
    check 'không đổi thì không gửi lại', finish.keys.none? { |c| part[ask[c]] }
    C::Experience.offer('Bản lề cách mép 100 mm', 'Cánh tủ')
    check 'đề xuất chưa lưu thì không gửi cho bot nào', finish.keys.none? { |c| ask[c].include?('Bản lề') }
    panel['notes'].call(nil)
    offer = shown.call['offers'].first
    panel['offer_take'].call(nil, offer['id'], 'Bản lề cách mép 90 mm', 'Cánh tủ')
    check 'bấm Lưu đề xuất thì vào danh sách, hết đề xuất, mới nhất đứng đầu', shown.call['offers'].empty? && shown.call['list'].map { |n| n['text'] } == ['Bản lề cách mép 90 mm', 'Tủ âm tường trừ 20 mm mỗi bên']
    panel['exp_edit'].call(nil, shown.call['list'][1]['id'], 'Bản lề cách mép 90 mm', '')
    check 'sửa thành trùng thì báo, giữ nguyên', shown.call['error'].to_s.include?('Đã có') && shown.call['list'][1]['topic'] == 'Tủ áo'
    shown.call['list'].each { |n| panel['exp_delete'].call(nil, n['id']) }
    check 'xoá hết thì báo hãng thôi theo, đúng một lần', finish.keys.map { |c| part[ask[c]].to_s.include?('bỏ hết kinh nghiệm') }.all? && finish.keys.none? { |c| part[ask[c]] }
  end

  # Dạy bằng file .md: xem trước, chưa bấm Thêm thì chưa lưu gì
  def self.taught_files(chat)
    panel = dialog(chat).callbacks
    seen = -> { events(chat, 'taught').last }
    done = -> { events(chat, 'taught_done').last }
    count = C::Rules.list.size
    panel['teach'].call(nil, 'rules', [['a.md', "# Của tôi\n- Ván 18 mm\n- Gọi tôi là anh\n- #{'dài ' * 200}"], ['b.md', "```\nkhông có ý nào\n```"]])
    check 'quy tắc từ file: thấy từng câu, câu quá dài có lý do, file trống thì báo, chưa lưu', seen.call['items'].map { |i| i['no'].nil? } == [true, true, false] && seen.call['errors'].first.to_s.start_with?('b.md') && C::Rules.list.size == count
    panel['teach_add'].call(nil, 'rules', [[1, '']])
    check 'chỉ thêm câu được tick', C::Rules.list.last['text'] == 'Gọi tôi là anh' && C::Rules.list.size == count + 1 && done.call['count'] == 1
    panel['teach_add'].call(nil, 'rules', [[0, '']])
    check 'bấm Thêm lần nữa thì không còn gì để thêm', C::Rules.list.size == count + 1 && done.call['count'].zero?
    panel['teach'].call(nil, 'notes', [['k.md', "# Tủ bếp\n- Chừa 20 mm\n# Trần\n- Tắt tag trước khi chụp"]])
    panel['teach_add'].call(nil, 'notes', [[0, ''], [1, '']])
    check 'kinh nghiệm từ file: tựa đề là tên việc', C::Experience.list.map { |n| [n['topic'], n['text']] } == [['Tủ bếp', 'Chừa 20 mm'], ['Trần', 'Tắt tag trước khi chụp']]
    panel['teach'].call(nil, 'skills', [['Tủ bếp.md', "# Dựng tủ bếp\n> Dùng khi: dựng tủ bếp\n\nHông trước."], ['khác.md', 'Làm vầy nè']])
    check 'kỹ năng từ file: tên không dấu, có tựa đề, thiếu mô tả thì để trống cho người dùng ghi', seen.call['items'].map { |i| [i['name'], i['title'], i['about']] } == [['tu-bep', 'Dựng tủ bếp', 'dựng tủ bếp'], ['khac', 'khác', '']]
    panel['teach_add'].call(nil, 'skills', [[0, ''], [1, '']])
    check 'thiếu mô tả thì không thêm được, cái kia vẫn vào', done.call['count'] == 1 && done.call['errors'].first.to_s.include?('khi nào') && C::Skills.on.map { |s| s['name'] } == ['tu-bep']
    panel['teach'].call(nil, 'skills', [['tu_bep.md', "Bản hai"], ['khac.md', 'x']])
    check 'trùng tên thì nói trước là sẽ thay', seen.call['items'][0]['note'].to_s.include?('sẽ bị thay') && seen.call['items'][1]['note'].nil?
    panel['teach_add'].call(nil, 'skills', [[0, 'dựng tủ bếp trên'], [1, 'việc khác']])
    panel['skill_text'].call(nil, 'tu-bep')
    check 'xem lại được chữ trong kỹ năng', events(chat, 'skill_text').last['text'] == 'Bản hai' && C::Skills.list.find { |s| s['name'] == 'tu-bep' }['description'] == 'dựng tủ bếp trên'
    panel['skill_delete'].call(nil, '../skills')
    %w[tu-bep khac].each { |name| panel['skill_delete'].call(nil, name) }
    check 'xoá đúng kỹ năng, tên lạ thì bỏ qua', C::Skills.list.empty? && File.directory?(C::Skills.folder(true))
  ensure
    C::Rules.list.drop(count.to_i).each { |r| C::Rules.delete(r['id']) }
    C::Experience.list.each { |n| C::Experience.delete(n['id']) }
  end

  # Tới beta.31 mọi máy theo một bộ quy chuẩn chung. Đoạn chat đang dở thì báo hãng thôi theo, một lần; bản đã tải còn trên máy cũng không dùng nữa
  def self.old_standards(chat, ask, finish)
    old = File.join(C::Store.root, 'quy_chuan', 'e' * 12)
    FileUtils.mkdir_p(File.join(old, 'viec'))
    File.write(File.join(old, 'chung.md'), '- Ván dày 19 mm.')
    File.write(File.join(C::Store.root, 'quy_chuan', 'hien_tai.json'), JSON.generate('commit' => 'e' * 40, 'files' => {}))
    finish.each_key { |c| ask[c] }
    chat.instance_variable_get(:@work).data['quy_chuan'] = { 'claude' => 'x', 'openai' => 'x', 'google' => 'x' }
    got = finish.keys.map { |c| ask[c].include?('không còn bộ quy chuẩn chung') }
    check 'đoạn chat cũ đã nhận bộ quy chuẩn chung: báo thôi theo, một lần', got == [false, true, true] && finish.keys.none? { |c| ask[c].include?('<quy_chuan>') }, got
    dialog(chat).callbacks['new_chat'].call(nil)
    sent = finish.keys.map { |c| ask[c] }
    file = C::WinProcess.commands.reverse.map { |c| c[/--append-system-prompt-file "([^"]+)"/, 1] }.compact.first.tr('\\', '/')
    every = [File.read(file, encoding: 'UTF-8'), *sent].join
    check 'không hãng nào còn nhận cỡ ván, tên món của riêng ai, kể cả từ bản đã tải', every.include?('Khi người dùng chưa dặn khác') && !every.match?(/\{\{|19 mm|17[.,]5|cao 40 mm|Quy chuẩn chung VGD/)
    check 'bản đã tải trên máy không bị xoá', File.file?(File.join(old, 'chung.md'))
  ensure
    FileUtils.rm_rf(File.join(C::Store.root, 'quy_chuan'))
  end

  # Tệp gửi kèm: trang gửi từng khúc, cả ba hãng nhận cùng một dòng và cùng một nội dung
  def self.attached_files
    chat = new_chat("#{@folder[0]}/tep.skp")
    panel = dialog(chat).callbacks
    send_file = lambda do |id, name, kind, pages = nil, total = nil|
      raw = File.binread(File.join(__dir__, 'mau_tep', name))
      raw.scan(/.{1,9000}/mn).each { |part| panel['file_part'].call(nil, id, 'tep', [part].pack('m0')) } unless kind == 'chu'
      panel['file_part'].call(nil, id, 'chu', [JSON.generate(pages)].pack('m0')) if pages
      panel['file_done'].call(nil, id, name, kind, total)
      events(chat, 'file_result').last
    end
    excel = send_file['0000000a', 'bao_gia.xlsx', 'xlsx']
    check 'Excel: nhận đủ từng khúc, báo số sheet, số ký tự', excel.dig('value', 'note').to_s.start_with?('Excel, 2 sheet, 1 hình') && events(chat, 'file_next').any?, excel
    pdf = send_file['0000000b', 'ban_ve.pdf', 'pdf', [{ 'ten' => 'Trang 1', 'chu' => 'Mặt đứng ' * 9000 }, { 'ten' => 'Trang 2', 'chu' => '' }], 2]
    check 'PDF dài thì có cờ nhắc tốn token', pdf['value']['long'] && pdf['value']['note'].include?('2 trang') && !excel['value']['long'], pdf
    wrong = [send_file['0000000c', 'ban_ve.dxf', 'xlsx'], send_file['../x', 'ban_ve.dxf', 'xlsx'], send_file['0000000d', 'ban_ve.dxf', 'lạ']]
    check 'tệp hỏng, sai loại, mã lạ thì báo lý do, không đứng', wrong.all? { |e| !e['error'].to_s.empty? && e['value'].nil? }, wrong
    left = Dir.children(C::Store.run_dir).grep(/\Anhan_/)
    check 'không để lại khúc dở trong thư mục tạm', left.empty?, left
    files = [excel['value'], pdf['value'], { 'tep' => '../settings.json' }]
    panel['draft'].call(nil, 'xem giúp', [], false, nil, files)
    check 'tin nháp nhớ tệp đã thêm', chat.instance_variable_get(:@tab).draft['files'].size == 3
    finish = {
      'claude:' => [start('t1'), said('Ok'), DONE],
      'openai:' => [{ 'type' => 'thread.started', 'thread_id' => 'o9' }, { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Ok' } }, { 'type' => 'turn.completed', 'usage' => {} }],
      'google:gemini-helium-medium' => [{ 'event' => 'init', 'conversation_id' => 'g9' }, { 'event' => 'step_update', 'step_update' => { 'step_type' => 'agent_response', 'state' => 'DONE', 'text_delta' => 'Ok' } }, { 'event' => 'result', 'result' => { 'status' => 'SUCCESS' } }]
    }
    C::WinProcess.limits = {}
    lines = finish.map do |choice, script|
      panel['pick_model'].call(nil, choice)
      C::WinProcess.scripts = [script]
      panel['send'].call(nil, '', [], false, nil, files)
      50.times { UI.timer&.call }
      sent = C::WinProcess.prompts.last
      sent = JSON.parse(sent)['message']['content'] if choice.start_with?('google')
      sent.scan(/^\[Tệp người dùng gửi.*$/)
    end
    check 'cả ba hãng được báo cùng các tệp, tệp lạ bị bỏ', lines.uniq.size == 1 && lines[0].size == 2 && lines[0][0].include?("tep=#{excel['value']['tep']}"), lines
    check 'khung chat ghi tên tệp đã gửi', log(chat).any? { |role, text| role == 'user' && text == '[bao_gia.xlsx, ban_ve.pdf]' }
    panel['pick_model'].call(nil, 'claude:')
    look_again(chat, excel['value']['tep'], pdf['value']['tep'])
    pdf_pages(chat, pdf['value']['tep'])
  end

  # Xem lại ảnh, tệp: đã gửi thì còn cả sau khi mở lại, chưa gửi cũng xem được; chỉ mở bằng phần mềm của máy những loại không chạy được
  def self.look_again(chat, excel, pdf)
    panel = dialog(chat).callbacks
    small = 'data:image/jpeg;base64,/9j/AA=='
    C::WinProcess.scripts = [[start('t1'), said('Ok'), DONE]]
    panel['send'].call(nil, 'xem ảnh', ['data:image/png;base64,AAEC', 'data:image/png;base64,AAED'], false, nil, [{ 'tep' => excel }, { 'tep' => pdf }], [small, 'javascript:1'])
    50.times { UI.timer&.call }
    gui = chat.instance_variable_get(:@tab).data['log'].reverse.find { |line| line['role'] == 'user' }['gui']
    check 'tin đã gửi nhớ từng ảnh, từng tệp, hình nhỏ lạ thì bỏ', gui.map { |g| g['ten'] } == ['Ảnh 1.png', 'Ảnh 2.png', 'bao_gia.xlsx', 'ban_ve.pdf'] && gui[0]['nho'] == small && gui[1]['nho'].nil?, gui
    check 'trang nhận được ngay để vẽ', events(chat, 'message').reverse.find { |e| e['role'] == 'user' }['gui'] == gui
    seen = lambda do |id|
      before = events(chat, 'look_data').size
      panel['look'].call(nil, id)
      [events(chat, 'look').last, events(chat, 'look_data').drop(before)]
    end
    about, parts = seen[gui[0]['id']]
    check 'xem ảnh: tới đúng từng byte', about['loai'] == 'anh' && about['mo'] && parts.map { |e| e['data'] }.join.unpack1('m') == "\x00\x01\x02".b && parts.last['last'], [about, parts.size]
    about, parts = seen[gui[2]['id']]
    check 'xem Excel: hiện phần chữ theo sheet', about['phan'].size == 2 && !about['phan'][0]['chu'].empty? && parts.empty?, about
    about, parts = seen[pdf]
    check 'tệp còn trong ô nhắn cũng xem được', about['ten'] == 'ban_ve.pdf' && parts.map { |e| e['data'] }.join.unpack1('m').start_with?('%PDF'), about
    UI.opened&.clear
    panel['look_open'].call(nil, gui[3]['id'])
    check 'mở bằng phần mềm của máy: đúng bản chép, giữ đúng tên', UI.opened == ["file:///#{C::Store.root}/da_gui/#{gui[3]['id']}/ban_ve.pdf"], UI.opened
    UI.opened.clear
    risky = ['chay.exe', 'chay.bat', 'macro.xlsm', 'trang.html', 'ma.vbs', 'loi_tat.lnk', 'khong_duoi'].map { |name| C::SentFiles.send(:put, name, 'chu', 'x', [{ 'ten' => 'Nội dung', 'chu' => 'x' }]) }
    risky.each { |one| panel['look_open'].call(nil, one['id']) }
    ['../settings', 'tep_../../settings.json', gui[0]['id'] + '/..'].each { |id| panel['look_open'].call(nil, id) }
    check 'tệp chạy được, có macro, mã lạ: không bao giờ tự mở', UI.opened.empty? && risky.none? { |one| C::SentFiles.find(one['id'])['mo'] }, UI.opened
    check 'mã lạ thì báo không còn', seen['../../settings'][0]['gone'] && seen['f' * 16][0]['gone']
    named = C::SentFiles.send(:put, '..\\a:b/c#50%?.pdf', 'pdf', 'x')
    check 'tên lạ thành tên dùng được, không ra khỏi thư mục', named['ten'] == '.._a_b_c_50__.pdf' && File.file?("#{C::Store.root}/da_gui/#{named['id']}/#{named['ten']}"), named
    keep_and_clean(gui)
  end

  def self.keep_and_clean(gui)
    folder = "#{C::Store.root}/da_gui"
    kept = -> { Dir.children(folder).grep(/\.json\z/).map { |name| name[0, 16] } }
    old = Time.now - 2 * 86_400
    first = kept.call
    C::SentFiles.clean(C::Store.every_chat)
    check 'vừa gửi thì chưa dọn', kept.call.sort == first.sort
    Dir.glob("#{folder}/*.json").each { |file| File.utime(old, old, file) }
    C::SentFiles.clean(C::Store.every_chat)
    check 'cũ mà không đoạn chat nào nhắc tới thì dọn, còn nhắc thì giữ', (gui.map { |g| g['id'] } - kept.call).empty? && kept.call.size < first.size && Dir.children(folder).size == kept.call.size * 2, [first.size, kept.call.size]
    room = C::SentFiles::ROOM
    C::SentFiles.send(:remove_const, :ROOM)
    C::SentFiles.const_set(:ROOM, 2000)
    new = C::SentFiles.send(:put, 'to.txt', 'chu', 'x' * 1990)
    check 'đầy chỗ thì bỏ cái cũ nhất trước', kept.call.include?(new['id']) && Dir.glob("#{folder}/*/*").sum { |f| File.size(f) } <= 2000, kept.call
  ensure
    C::SentFiles.send(:remove_const, :ROOM)
    C::SentFiles.const_set(:ROOM, room)
  end

  # Trang PDF vẽ trong khung chat: bot chờ, khung trả ảnh; khung vừa mở lại thì xin lại tệp; đóng khung thì báo
  def self.pdf_pages(chat, tep)
    send_text(chat, 'xem bản vẽ', [start('t1'), :wait] + [:wait] * 200, ticks: 1)
    panel = -> { dialog(chat).callbacks }
    tools = chat.instance_variable_get(:@tools)
    result = nil
    look = lambda do |area = nil|
      result = nil
      tools.call('user_file', { 'tep' => tep, 'hinh' => 2, 'vung' => area }.compact) { |r| result = r }
      events(chat, 'draw_page').last
    end
    asked = look[[0, 0, 0.5, 2]]
    check 'bot xin xem trang PDF thì nhờ khung chat vẽ đúng trang, đúng vùng', asked['page'] == 2 && asked['area'] == [0, 0, 0.5, 1] && result.nil?, asked
    panel.call['page_drawn'].call(nil, asked['id'], '', 'missing')
    data = events(chat, 'pdf_data')
    check 'khung không còn giữ tệp thì được gửi lại nguyên tệp rồi vẽ', data.map { |e| e['data'] }.join.unpack1('m') == File.binread(File.join(__dir__, 'mau_tep', 'ban_ve.pdf')) && events(chat, 'draw_page').last['id'] == asked['id']
    panel.call['page_drawn'].call(nil, asked['id'], ['anh'].pack('m0'), '')
    check 'bot nhận được ảnh', result['content'][0] == { 'type' => 'image', 'mimeType' => 'image/jpeg', 'data' => ['anh'].pack('m0') }, result
    look.call
    dialog(chat).close
    UI.timer&.call
    check 'đóng khung giữa chừng thì bot được báo, không chờ mãi', result && result['isError'], result
    look.call
    check 'khung đang đóng thì báo ngay', result['content'][0]['text'].include?('đang đóng')
    chat.show
    dialog(chat).callbacks['stop'].call(nil)
  end

  # Người dùng dặn trong chat: bot đề nghị, bấm Lưu mới tính
  def self.remember(chat, finish)
    dialog(chat).callbacks['pick_model'].call(nil, 'claude:')
    send_text(chat, 'từ nay nhớ là hậu tủ 5 ly', [start('c1'), :wait] + [:wait] * 200, ticks: 1)
    tools = chat.instance_variable_get(:@tools)
    result = nil
    tools.call('suggest_rule', 'noi_dung' => 'Hậu tủ dày 5 mm') { |r| result = r }
    question = events(chat, 'question').last
    check 'hiện đúng câu sẽ lưu, chưa bấm thì chưa lưu', question['rule'] && question['detail'] == 'Hậu tủ dày 5 mm' && !question['again'] && C::Rules.list.size == 1 && result.nil?, question
    dialog(chat).callbacks['answer'].call(nil, question['id'], true, false)
    check 'bấm Lưu thì vào bộ quy tắc, khung chat ghi lại', C::Rules.list.last['text'] == 'Hậu tủ dày 5 mm' && !result['isError'] && events(chat, 'rules').last['list'].size == 2 && log(chat).last == ['note', 'Đã lưu quy tắc: Hậu tủ dày 5 mm. Xem lại trong mục Quy tắc.'], log(chat).last
    dialog(chat).callbacks['stop'].call(nil)
    finish
  end

  def self.shared_skills(ask)
    dir = File.join(C::Skills.folder(true), 'tu-bep')
    FileUtils.mkdir_p(dir)
    File.write(File.join(dir, 'SKILL.md'), "---\nname: tu-bep\ndescription: Vẽ tủ bếp\n---\nTủ dưới cao 810")
    sent = %w[claude: openai: google:gemini-helium-medium].map { |c| ask[c].include?('- tu-bep: Vẽ tủ bếp') }
    check 'kỹ năng đang bật: Gemini và ChatGPT được báo, Claude tự nạp nên không gửi trùng', sent == [false, true, true], sent
    C::Rules.list.each { |r| C::Rules.delete(r['id']) }
    text = ask['openai:']
    check 'bỏ hết quy tắc mà kỹ năng còn bật: vẫn báo thôi theo quy tắc cũ', text.include?('bỏ hết quy tắc') && text.include?('- tu-bep')
  ensure
    FileUtils.rm_rf(dir)
  end

  # Tên model lấy từ công cụ của hãng, và model đã trả lời được ghi dưới câu trả lời
  def self.real_models
    C::Store.save_setting('models', {})
    chat = new_chat("#{@folder[0]}/model.skp")
    shown = -> { events(chat, 'models').last }
    group = ->(id) { shown.call['groups'].find { |g| g['id'] == id } }
    signed = -> { chat.instance_variable_get(:@tab).data['log'].reverse.find { |m| m['by'] }.to_h['by'] }
    dialog(chat).callbacks['ready'].call(nil)
    check 'chưa hỏi thì tên tắt không kèm phiên bản', shown.call['value'] == 'claude:' && group['claude']['models'].all? { |m| m[2].nil? } && !group['claude']['listed']
    list = ->(opus) { { 'type' => 'control_response', 'response' => { 'response' => { 'models' => [{ 'value' => 'default', 'resolvedModel' => opus }, { 'value' => 'opus', 'resolvedModel' => opus }, { 'value' => 'haiku', 'resolvedModel' => 'claude-haiku-5-5' }] } } } }
    C::WinProcess.limits = list['claude-opus-5-6']
    earlier = C::WinProcess.commands.size
    asked = -> { C::WinProcess.commands.drop(earlier).count { |c| c.include?('--input-format stream-json') } }
    chat.send(:setup_changed)
    check 'đăng nhập xong thì tự hỏi danh sách', asked.call == 1 && shown.call['busy']
    10.times { UI.timer&.call }
    check 'hỏi xong thì có mã model thật', group['claude']['models'].first == ['claude:', 'Opus 5.6', 'claude-opus-5-6'] && !shown.call['busy'], group['claude']
    chat.send(:setup_changed)
    check 'vừa hỏi xong thì khỏi hỏi lại', asked.call == 1
    answer = ->(id) { { 'type' => 'assistant', 'message' => { 'model' => id, 'content' => [{ 'type' => 'text', 'text' => 'Ok' }] } } }
    look = { 'type' => 'assistant', 'message' => { 'model' => 'claude-opus-5-6', 'content' => [{ 'type' => 'tool_use', 'name' => 'mcp__sketchup__model_info' }] } }
    send_text(chat, 'một', [start, look, look, answer['claude-opus-5-6'], DONE])
    check 'ghi model đã trả lời dưới câu trả lời', signed.call.values_at('asked', 'answered', 'ids') == ['Opus 5.6', ['Opus 5.6'], ['claude-opus-5-6']] && signed.call['work'], signed.call
    check 'các bước đã làm nằm trước câu trả lời', log(chat).last(3) == [['user', 'một'], ['steps', "Đang xem model\nĐang xem model"], ['assistant', 'Ok']], log(chat)
    check 'đúng model đã biết thì không hỏi lại danh sách', asked.call == 1
    C::WinProcess.limits = list['claude-opus-5-7']
    send_text(chat, 'hai', [start, answer['claude-opus-5-7'], DONE])
    check 'tên tắt đã sang bản mới: ghi đúng bản mới và cập nhật danh sách', signed.call.values_at('asked', 'answered') == ['Opus 5.6', ['Opus 5.7']] && asked.call == 2 && group['claude']['models'].first[1] == 'Opus 5.7', shown.call
    send_text(chat, 'ba', [start, look, :wait] + [:wait] * 200, ticks: 3)
    dialog(chat).callbacks['stop'].call(nil)
    check 'bấm Dừng giữa chừng vẫn ghi model và các bước', signed.call['answered'] == ['Opus 5.6'] && log(chat).last(2).map(&:first) == %w[steps note], log(chat).last(3)
    dialog(chat).callbacks['pick_model'].call(nil, 'claude:haiku')
    check 'chọn model thì khung chat hiện ngay', shown.call['value'] == 'claude:haiku'
    send_text(chat, 'bốn', [start, answer['claude-haiku-5-5'], DONE])
    check 'gửi đúng model đã chọn', C::WinProcess.commands.last.include?('--model haiku') && signed.call['asked'] == 'Haiku 5.5'
    C::WinProcess.limits = { 'type' => 'control_response', 'response' => { 'response' => { 'models' => [{ 'value' => 'default', 'resolvedModel' => 'claude-opus-5-7' }] } } }
    dialog(chat).callbacks['read_models'].call(nil)
    10.times { UI.timer&.call }
    check 'model đang chọn không còn: về mặc định và nói rõ', shown.call['value'] == 'claude:' && log(chat).last == ['note', 'Claude không còn model haiku, đã chuyển sang Opus 5.7.'], log(chat).last
    C::WinProcess.limits = { 'type' => 'khac' }
    dialog(chat).callbacks['read_models'].call(nil)
    40.times { UI.timer&.call }
    check 'hỏi không được thì giữ danh sách cũ', group['claude']['models'].first[1] == 'Opus 5.7' && !shown.call['busy']
    send_text(chat, 'năm', [start, failed('hỏng')])
    check 'lượt lỗi không ghi model vào câu trả lời cũ', chat.instance_variable_get(:@tab).data['log'].last(2).none? { |m| m['by'] }
    codex_models(chat, shown, signed)
  ensure
    C::Store.save_setting('models', {})
  end

  def self.codex_models(chat, shown, signed)
    C::Store.save_setting('openai', C::Store.settings['claude'])
    dialog(chat).callbacks['pick_model'].call(nil, 'openai:')
    begun = { 'type' => 'thread.started', 'thread_id' => 't1' }
    reply = { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Ok' } }
    over = { 'type' => 'turn.completed', 'usage' => { 'input_tokens' => 9, 'output_tokens' => 1 } }
    C::WinProcess.limits = {}
    command = -> { C::WinProcess.commands.reverse.find { |c| c.include?('exec --json') } }
    send_text(chat, 'một', [begun, reply, over])
    check 'ChatGPT: chưa biết danh sách thì để Codex tự chọn, ghi là chưa rõ', !command.call.include?('--model') && signed.call.values_at('asked', 'answered', 'reports') == [nil, [], false], signed.call
    C::WinProcess.limits = { 'id' => 2, 'result' => { 'data' => [{ 'model' => 'gpt-a', 'displayName' => 'GPT-A', 'isDefault' => true }] } }
    dialog(chat).callbacks['read_models'].call(nil)
    40.times { UI.timer&.call }
    send_text(chat, 'hai', [begun, reply, over])
    check 'ChatGPT: biết rồi thì gửi đúng tên model, để model hiện ra là model được gọi', command.call.include?('--model gpt-a') && signed.call.values_at('asked', 'ids') == ['GPT-A', ['gpt-a']], [command.call, signed.call]
    send_text(chat, 'ba', [begun, { 'type' => 'item.completed', 'item' => { 'type' => 'error', 'message' => 'model rerouted: gpt-a -> gpt-b (X)' } }, reply, over])
    check 'ChatGPT: máy chủ đổi model thì ghi model mới', signed.call['answered'] == ['gpt-b']
    dialog(chat).callbacks['pick_model'].call(nil, 'claude:')
  end

  def self.chatgpt(chat, shown)
    C::Store.save_setting('openai', C::Store.settings['claude'])
    dialog(chat).callbacks['pick_model'].call(nil, 'openai:')
    answer = { 'id' => 2, 'result' => { 'rateLimits' => { 'primary' => { 'usedPercent' => 5, 'windowDurationMins' => 300, 'resetsAt' => 7 } } } }
    C::WinProcess.limits = answer
    total = ->(new, cached, out) { { 'type' => 'turn.completed', 'usage' => { 'input_tokens' => new + cached, 'cached_input_tokens' => cached, 'output_tokens' => out } } }
    begun = { 'type' => 'thread.started', 'thread_id' => 't1' }
    told = { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Dạ' } }
    line = -> { events(chat, 'usage').last['value'].to_h.values_at('new', 'cached', 'out') }
    asked = -> { C::WinProcess.commands.count { |c| c.include?('app-server') } }
    send_text(chat, 'một', [begun, told, total[2100, 900, 14]])
    check 'ChatGPT: lượt đầu', line.call == [2100, 900, 14], line.call
    check 'ChatGPT: xong lượt thì tự hỏi hạn mức', asked.call == 1 && shown.call['windows'].map { |w| w['used'] } == [5] && !shown.call['busy'], shown.call
    send_text(chat, 'hai', [begun, told, total[4200, 1800, 21]])
    check 'ChatGPT: lượt sau chỉ tính phần tăng thêm', line.call == [2100, 900, 7], line.call
    check 'ChatGPT: vừa hỏi hạn mức xong thì khỏi hỏi lại', asked.call == 1
    send_text(chat, 'ba', [begun, :wait] + [:wait] * 200, ticks: 1)
    dialog(chat).callbacks['stop'].call(nil)
    send_text(chat, 'bốn', [begun, told, total[9000, 1800, 30]])
    check 'ChatGPT: sau lượt bị dừng thì không trừ được nên bỏ trống', line.call == [nil, nil, nil], line.call
    send_text(chat, 'năm', [begun, told, total[9100, 1800, 31]])
    check 'ChatGPT: lượt kế tiếp lại có số', line.call == [100, 0, 1], line.call
    C::WinProcess.limits = { 'id' => 2, 'error' => {} }
    dialog(chat).callbacks['read_limits'].call(nil)
    check 'đang hỏi thì báo', shown.call['busy']
    30.times { UI.timer&.call }
    check 'hỏi không được thì báo, giữ số cũ', shown.call['failed'] && !shown.call['busy'] && shown.call['windows'].size == 1
    UI.opened.clear
    dialog(chat).callbacks['open_limits'].call(nil)
    check 'mở đúng trang hạn mức của hãng', UI.opened == ['https://chatgpt.com/codex/settings/usage']
    dialog(chat).callbacks['pick_model'].call(nil, 'claude:')
  end

  # Phần của khung chat với comment ghim trên model; bản thân comment kiểm ở test_pins.rb
  def self.comments
    chat = new_chat("#{@folder[0]}/ghim.skp")
    pins = C::Pins.current
    pins.define_singleton_method(:open) { [1, 2] }
    send_text(chat, 'sửa theo comment', [start, { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'tool_use', 'id' => 't', 'name' => 'mcp__sketchup__read_pins', 'input' => {} }] } }, :wait, said('Ok'), DONE])
    check 'bot được báo số comment chưa xong', C::WinProcess.prompts.last.include?('đang chọn 0 đối tượng, 2 comment chưa xong. Cấp độ quyền'), C::WinProcess.prompts.last
    check 'báo bot đang đọc comment', events(chat, 'activity').any? { |e| e['text'] == 'Đang đọc comment' }, events(chat, 'activity')
    send_text(chat, 'nữa', [start, :wait] + [:wait] * 200, ticks: 1)
    answers = []
    chat.send(:ask, [C::Risk::COMMENT], [], 'Comment 1 (Hà): đổi màu') { |ok| answers << ok }
    question = events(chat, 'question').last
    check 'hỏi trước khi làm theo comment của người khác, không có nút hết lượt', question['title'] == 'Cho phép làm theo comment của người khác?' && question['comment'] && !question['again'] && !question['permanent']
    dialog(chat).callbacks['stop'].call(nil)
    check 'bấm Dừng thì coi như không cho', answers == [false]
    waiting = []
    UI.define_singleton_method(:start_timer) { |*_, &block| waiting << block }
    count = events(chat, 'pins').size
    3.times { chat.model_changed(nil) }
    waiting.each(&:call)
    check 'nhiều thao tác liền nhau thì danh sách comment vẽ lại một lần', waiting.size == 1 && events(chat, 'pins').size == count + 1
    UI.singleton_class.send(:remove_method, :start_timer)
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

  # Bot gọi công cụ xong rồi hết lượt mà không viết câu nào
  def self.silent_turn
    chat = new_chat("#{@folder[0]}/im.skp")
    silent = -> { [start('im'), { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'tool_use', 'name' => 'mcp__sketchup__model_info' }] } }, DONE] }
    C::WinProcess.prompts.clear
    send_text(chat, 'có mấy món', silent.call, [start('im'), said('Có 3 món'), DONE])
    check 'bot im thì được nhắc đúng một lần, trong cuộc trò chuyện đó, rồi có câu trả lời', C::WinProcess.prompts.size == 2 && C::WinProcess.commands.last.include?('im') && log(chat).map(&:first) == %w[user steps assistant] && log(chat).last[1] == 'Có 3 món', [C::WinProcess.prompts.size, log(chat)]
    check 'lời nhắc không tính là lời người dùng', log(chat).count { |role, _| role == 'user' } == 1 && !chat.instance_variable_get(:@gate).inspect.include?('chưa nhận được câu trả lời')
    C::WinProcess.prompts.clear
    send_text(chat, 'có mấy món nữa', silent.call, silent.call, silent.call)
    check 'nhắc rồi vẫn im thì báo rõ, không nhắc hoài', C::WinProcess.prompts.size == 2 && log(chat).last[0] == 'error' && log(chat).last[1].include?('không trả lời câu nào') && events(chat, 'running').last['value'] == false, [C::WinProcess.prompts.size, log(chat).last]
    chat.shutdown
  end

  def self.stopping
    chat = new_chat("#{@folder[0]}/dung.skp")
    send_text(chat, 'kể dài', [start, delta('Bước 1 '), delta('xong'), :wait, :wait, :wait], ticks: 1)
    dialog(chat).callbacks['new_chat'].call(nil)
    check 'đang làm mà bấm Chat mới thì không mất việc đang làm, có nói vì sao', chat.busy_reason && last(chat, 'message')['text'].include?('Bot đang làm dở') && log(chat).any?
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
    check 'đoạn cũ còn sau khi mở lại SketchUp', again.instance_variable_get(:@tab).data['old'].size == 1
    dialog(again).callbacks['delete_old'].call(nil, 0)
    check 'xoá hẳn được', C::Store.load_chat("#{@folder[0]}/cu.skp")['old'].empty? && log(again).size == 4
    12.times { |i| chat.instance_variable_get(:@tab).data['log'] << { 'role' => 'user', 'text' => i.to_s }; dialog(chat).callbacks['new_chat'].call(nil) }
    check 'chỉ giữ 10 đoạn gần nhất', chat.instance_variable_get(:@tab).data['old'].size == 10
  end

  def self.last(chat, type)
    events(chat, type).last
  end

  def self.tool(chat, name, args)
    answer = nil
    chat.instance_variable_get(:@tools).call(name, args) { |r| answer = r }
    answer && answer['content'][0]['text']
  end

  # Ô chọn cấp độ quyền, và câu nhắn rõ của người dùng
  def self.levels
    chat = new_chat("#{@folder[2]}/cap.skp")
    dialog(chat).callbacks['ready'].call(nil)
    pick = ->(mode) { dialog(chat).callbacks['pick_mode'].call(nil, mode) || last(chat, 'mode')['value'] }
    value = ->(mode) { pick[mode]; last(chat, 'mode')['value'] }
    check 'mặc định là Accept edits', last(chat, 'mode')['value'] == 'acceptEdits' && last(chat, 'mode')['modes'].size == 6
    check 'chọn cấp nào thì dùng cấp đó', value['auto'] == 'auto'
    send_text(chat, 'vẽ', [start, said('Ok'), DONE])
    check 'cấp đang chọn tới được Claude và tới được bot', C::WinProcess.commands.last.include?('--permission-mode auto ') && C::WinProcess.prompts.last.include?('Cấp độ quyền: Auto.')
    check 'nhớ theo thư mục dự án', last(new_chat("#{@folder[2]}/khac.skp").tap { |c| dialog(c).callbacks['ready'].call(nil) }, 'mode')['value'] == 'auto' &&
                                    last(new_chat("#{@folder[1]}/khac.skp").tap { |c| dialog(c).callbacks['ready'].call(nil) }, 'mode')['value'] == 'acceptEdits'
    Sketchup.active_model = Sketchup::Model.new("#{@folder[2]}/cap.skp")
    UI.answer = 2
    check 'Bypass phải xác nhận, không xác nhận thì giữ cấp cũ', value['bypassPermissions'] == 'auto' && UI.asked.size == 1 && UI.asked[0].include?('Luật cứng vẫn giữ')
    UI.answer = IDOK
    check 'xác nhận rồi thì bật, lần sau không hỏi lại', value['bypassPermissions'] == 'bypassPermissions' && value['default'] == 'default' && value['bypassPermissions'] == 'bypassPermissions' && UI.asked.size == 2
    check 'cấp lạ thì bỏ qua', value['x'] == 'bypassPermissions'

    file = "#{@folder[2]}/thua.txt"
    try = lambda do |text, spoken = false|
      File.write(file, 'x')
      send_text(chat, text, [start, :wait] + [:wait] * 200, ticks: 1, spoken: spoken)
      before = events(chat, 'question').size
      tool(chat, 'run_ruby', 'code' => "File.delete('#{file}')", 'xoa' => [file])
      asked = events(chat, 'question').size > before
      dialog(chat).callbacks['stop'].call(nil)
      [asked, File.exist?(file)]
    end
    check 'Bypass: bot tự ý xoá thì vẫn hỏi, bấm Dừng thì file còn', try['dọn dẹp đi'] == [true, true]
    check 'nhắn rõ tên file thì xoá, có ghi trong khung chat', try['xoá thua.txt nghe'] == [false, false] && log(chat).include?(['note', "Xoá #{file} theo tin nhắn vừa gửi."])
    check 'lời cho phép chỉ có hiệu lực trong đúng tin nhắn đó', try['vẽ tiếp'] == [true, true]
    check 'tin có chữ nói thì nhắn đủ tên file vẫn hỏi, bot được nhắc là có thể nghe sai', try['xoá thua.txt nghe', true] == [true, true] && C::WinProcess.prompts.last.include?('nhập bằng giọng nói')
    check 'tin gõ sau đó lại được tính bình thường', try['xoá thua.txt nghe'] == [false, false] && !C::WinProcess.prompts.last.include?('giọng nói')
    keep = lambda do |spoken = false|
      send_text(chat, 'vẽ tủ', [start, :wait] + [:wait] * 200, ticks: 1, spoken: spoken)
      before = events(chat, 'question').size
      tool(chat, 'run_ruby', 'code' => 'Sketchup.active_model.save', 'ghi_de' => [Sketchup.active_model.path])
      asked = events(chat, 'question').size > before
      dialog(chat).callbacks['stop'].call(nil)
      asked
    end
    File.write(Sketchup.active_model.path, 'x')
    check 'ô "Được lưu file đang mở" mặc định tắt: lưu thì hỏi', events(chat, 'mode').last['save_open'] == false && keep[]
    dialog(chat).callbacks['save_open'].call(nil, true)
    check 'bật ô thì lưu không hỏi, có ghi trong khung chat; tin có chữ nói vẫn hỏi', events(chat, 'mode').last['save_open'] == true && !keep[] && log(chat).last(3).any? { |_, said| said.include?('đang bật') } && keep[true], log(chat).last(3)
    dialog(chat).callbacks['save_open'].call(nil, false)
    check 'tắt ô thì hỏi lại', keep[]
    %w[google openai].each do |vendor|
      program = File.join(ENV['LOCALAPPDATA'], "#{vendor}.exe")
      File.write(program, '')
      C::Store.save_setting(vendor, program)
      chat.instance_variable_set(:@engine, C::Engines.list.find { |e| e.id == vendor })
      check "#{vendor}: cùng luật, tự ý xoá thì hỏi, nhắn rõ thì làm", try['dọn dẹp đi'] == [true, true] && try['xoá thua.txt nghe'] == [false, false]
      check "#{vendor}: chữ nói không cho phép xoá", try['xoá thua.txt nghe', true] == [true, true]
      value['plan']
      check "#{vendor}: cấp Plan không sửa được model", tool_in_plan(chat)
      value['bypassPermissions']
    end
  end

  def self.tool_in_plan(chat)
    send_text(chat, 'xem thử', [start, :wait] + [:wait] * 200, ticks: 1)
    said = tool(chat, 'run_ruby', 'code' => 'Sketchup.active_model.entities.add_group')
    dialog(chat).callbacks['stop'].call(nil)
    said.include?('cấp Plan')
  end

  def self.planning
    chat = new_chat("#{@folder[0]}/ke_hoach.skp")
    dialog(chat).callbacks['pick_mode'].call(nil, 'plan')
    send_text(chat, 'làm tủ', [start, said('1. Vẽ thùng'), DONE])
    check 'xong kế hoạch thì hiện nút làm luôn', last(chat, 'mode')['planned'] && C::WinProcess.commands.last.include?('--permission-mode plan ')
    C::WinProcess.scripts = [[start, said('Xong'), DONE]]
    dialog(chat).callbacks['go'].call(nil, 'acceptEdits')
    50.times { UI.timer&.call }
    check 'bấm nút thì đổi cấp và làm theo kế hoạch', log(chat).last(2) == [['user', 'Làm theo kế hoạch trên.'], %w[assistant Xong]] && last(chat, 'mode').values_at('value', 'planned') == ['acceptEdits', false]
    dialog(chat).callbacks['pick_mode'].call(nil, 'plan')
    dialog(chat).callbacks['new_chat'].call(nil)
    check 'Plan không giữ sang đoạn chat mới', last(chat, 'mode')['value'] == 'acceptEdits'
    dialog(chat).callbacks['pick_mode'].call(nil, 'plan')
    send_text(chat, 'làm tủ', [start, failed('hỏng')])
    check 'lượt lỗi thì không hiện nút làm theo kế hoạch', !last(chat, 'mode')['planned']
  end

  # Hai cửa sổ SketchUp mở cùng một file: mỗi cửa sổ có bộ nhớ riêng về lần ghi gần nhất
  def self.two_windows
    path = "#{@folder[0]}/chung.skp"
    seen = [{}, {}]
    turn = lambda do |i, &work|
      C::Store.instance_variable_set(:@seen, seen[i])
      work.call.tap { seen[i] = C::Store.instance_variable_get(:@seen) }
    end
    line = ->(text) { { 'role' => 'user', 'text' => text } }
    first = turn.call(0) { C::Store.load_chat(path).tap { |d| d['log'] << line['mở đầu']; C::Store.save_chat(path, d) } }
    second = turn.call(1) { C::Store.load_chat(path) }
    turn.call(0) { first['log'] << line['từ cửa sổ một']; C::Store.save_chat(path, first) }
    turn.call(1) { second['log'] << line['từ cửa sổ hai']; C::Store.save_chat(path, second) }
    turn.call(0) { first['log'] << line['một nữa']; C::Store.save_chat(path, first) }
    texts = C::Store.read_json(C::Store.chat_file(path))['log'].map { |m| m['text'] }
    check 'hai cửa sổ cùng ghi thì không mất tin nào, không lặp', texts == ['mở đầu', 'từ cửa sổ một', 'từ cửa sổ hai', 'một nữa'], texts
    turn.call(1) { second = C::Store.start_over(second); second['log'] << line['đoạn mới']; C::Store.save_chat(path, second) }
    saved = C::Store.read_json(C::Store.chat_file(path))
    check 'cửa sổ kia mở đoạn mới thì đoạn đang có vào danh sách cũ, không bị đè', saved['log'].map { |m| m['text'] } == ['đoạn mới'] && saved['old'].any? { |o| o['log'].any? { |m| m['text'] == 'một nữa' } }

    other = "#{@folder[0]}/da_co.skp"
    kept = C::Store.new_chat.merge('log' => [line['chat của file cũ']])
    C::Store.save_chat(other, kept)
    C::Store.instance_variable_set(:@seen, {})
    C::Store.save_chat(other, C::Store.new_chat.merge('log' => [line['chat đang mở']]))
    check 'lưu đè lên file đã có chat thì chat cũ được cất lại', C::Store.load_chat(other)['old'][0]['log'][0]['text'] == 'chat của file cũ'
    file = C::Store.chat_file(other)
    File.write(file, '{"log": [{"ro')
    check 'file chat hỏng thì mở đoạn trống và giữ lại bản hỏng', C::Store.load_chat(other)['log'].empty? && File.read("#{file}.hong").start_with?('{"log"')
    check 'ghi xong không để sót file tạm', Dir.children(File.dirname(file)).grep(/tmp/).empty?
  end

  def self.leftovers
    old = File.join(C::Store.root, 'run_4194999')
    FileUtils.mkdir_p([old, C::Store.run_dir])
    chat = new_chat("#{@folder[0]}/nhap.skp")
    check 'thư mục tạm của SketchUp đã tắt ngang được dọn, của cửa sổ đang chạy thì giữ', !File.exist?(old) && File.directory?(C::Store.run_dir)
    dialog(chat).callbacks['draft'].call(nil, 'đang gõ dở', ['data:image/png;base64,AA=='])
    chat.toggle
    chat.toggle
    dialog(chat).callbacks['ready'].call(nil)
    check 'đóng khung rồi mở lại thì tin đang gõ còn nguyên', last(chat, 'state')['draft'] == { 'text' => 'đang gõ dở', 'images' => ['data:image/png;base64,AA=='], 'files' => [], 'spoken' => false }
    send_text(chat, 'gửi', [start, :wait] + [:wait] * 200, ticks: 1)
    check 'gửi xong thì bỏ tin nháp', chat.instance_variable_get(:@tab).draft['text'].empty?
    chat.send(:ask, [C::Risk::DELETE], [], 'x') { |_| nil }
    dialog(chat).close
    check 'đóng khung lúc bot đang chờ trả lời thì nhắc ở thanh trạng thái', Sketchup.status_text.include?('đang chờ anh/chị cho phép')
    chat.show
    dialog(chat).callbacks['stop'].call(nil)
    image = lambda do |data|
      C::WinProcess.scripts = [[start, said('thấy rồi'), DONE]]
      dialog(chat).callbacks['send'].call(nil, 'xem ảnh', [data])
      50.times { UI.timer&.call }
      C::WinProcess.prompts.last[/anh_\w+\.\w+/]
    end
    check 'ảnh JPG lưu đúng đuôi', image['data:image/jpeg;base64,/9j/'].end_with?('.jpg') && image['data:image/png;base64,AA=='].end_with?('.png')
    setup = chat.instance_variable_get(:@setup)
    setup.define_singleton_method(:state) { 'installing' }
    dialog(chat).callbacks['pick_model'].call(nil, 'google:gemini-helium-medium')
    check 'đang cài thì không đổi hãng', chat.instance_variable_get(:@engine).id == 'claude'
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
    tools.define_singleton_method(:check) { |event| { 'thay' => event['tool_name'] } }
    ask = lambda do |token|
      socket = TCPSocket.new('127.0.0.1', server.port)
      body = JSON.generate('tool_name' => 'Bash')
      socket.write("POST /hook HTTP/1.1\r\nAuthorization: Bearer #{token}\r\nContent-Length: #{body.bytesize}\r\n\r\n#{body}")
      40.times { server.tick; sleep 0.005 }
      socket.read.to_s
    end
    check 'hook của Claude Code được trả lời, sai mã thì từ chối', ask[server.token].end_with?('{"thay":"Bash"}') && ask['x'].include?(' 403 ')
    server.close
  end
end

fails = AiChatChatTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
