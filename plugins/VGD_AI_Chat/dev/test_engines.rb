# encoding: UTF-8
# Kiểm tra phần dựng lệnh và đọc sự kiện của từng công cụ, không cần SketchUp, không gọi mạng.
#   ruby dev/test_engines.rb        (chạy từ plugins/VGD_AI_Chat)
# Mẫu sự kiện lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật của Gemini và ChatGPT.
require 'json'
require 'tmpdir'
require 'fileutils'
ENV['LOCALAPPDATA'] = Dir.mktmpdir unless defined?(Sketchup)
unless defined?(VGD::AiChat::Engines)
  %w[version store shared guides win_process mcp_server teach rules experience plugin_commands risk consent stash full_access gate guard own_undo turn_undo query models meter limits solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot voice office dxf layout_book attachments sent_files places notes note_view skills engines windows relay links outside_server mcpb outside peer desk tab win_window bubble dock chat].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb") }
end

module AiChatEnginesTest
  E = VGD::AiChat::Engines
  Server = Struct.new(:url, :token, :hook_url)
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.events(engine, lines)
    lines.flat_map { |line| engine.translate(line) }
  end

  # Trên Windows thật: các lệnh của Windows gọi được và mục phím đúng khuôn. Dùng phím F24 để không mở gì trên máy
  def self.voice_on_windows
    voice = VGD::AiChat::Voice
    check 'mục phím đúng 40 byte của Windows 64 bit', voice.input(voice::WIN, 2).bytesize == voice::INPUT_SIZE
    return unless Gem.win_platform?

    check "Windows: đọc được số bản dựng (#{voice.build.inspect})", voice.build.to_i > 10_000
    check "Windows: đọc được ngôn ngữ đang chọn (#{voice.language.inspect})", %w[vi other missing].include?(voice.language)
    key = [0x87, 0x76, 0]
    sent = voice.send_keys([[key, 0], [key, voice::KEY_UP]])
    # 87 là sai khuôn dữ liệu; máy chạy test không có màn hình thì Windows từ chối với mã khác
    check "Windows: nhận mục phím (#{sent}, mã #{Fiddle.win32_last_error})", sent || Fiddle.win32_last_error != 87
  end

  def self.run
    @dir = Dir.mktmpdir
    @server = Server.new('http://127.0.0.1:5000/mcp', 'abc123', 'http://127.0.0.1:5000/hook')
    choices
    claude
    google
    openai
    limits
    limits_on_windows
    model_lists
    voice_on_windows
    chat_usage
    @fails
  ensure
    FileUtils.rm_rf(@dir)
  end

  def self.request(session: nil, model: '', mode: nil, fork: false)
    E::Request.new(dir: @dir, folder: @dir, prompt: 'Vẽ tủ "1200"', session: session, model: model, server: @server, mode: mode, fork: fork)
  end

  def self.choices
    check 'lựa chọn cũ chỉ có tên model vẫn là Claude', E.parse('sonnet').then { |e, m| [e.id, m] } == %w[claude sonnet]
    check 'chưa chọn thì dùng Claude mặc định', E.parse(nil).then { |e, m| [e.id, m] } == ['claude', '']
    check 'model lạ thì về model đầu của hãng', E.parse('google:"& calc').then { |e, m| [e.id, m] } == ['google', 'gemini-helium-medium']
  end

  def self.claude
    engine = E::Claude.new
    command = engine.command(request(session: 'a-1', model: 'haiku'))
    check 'Claude: có model, nối tiếp phiên, hỏi cho phép', ['--model haiku', '--resume a-1', 'mcp__sketchup__approve', '--strict-mcp-config'].all? { |s| command.include?(s) }
    fork = '--fork-session --no-session-persistence'
    check 'Claude: hỏi thêm ở nhánh riêng, cuộc trò chuyện cũ còn nguyên', engine.command(request(session: 'a-1', fork: true)).include?("--resume a-1 #{fork}") && !command.include?(fork) && !engine.command(request(fork: true)).include?(fork)
    check 'Claude: phiên lạ bị bỏ qua', !engine.command(request(session: 'x" & calc')).include?('calc')
    got = events(engine, [{ 'type' => 'system', 'subtype' => 'init', 'session_id' => 's' },
                          { 'type' => 'stream_event', 'event' => { 'delta' => { 'text' => 'A' } } },
                          { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'text', 'text' => 'AB' }, { 'type' => 'tool_use', 'name' => 'Read' }] } },
                          { 'type' => 'result', 'is_error' => false }])
    check 'Claude: đọc đúng sự kiện', got == [{ session: 's' }, { delta: 'A' }, { text: 'AB' }, { tool: 'Read' }, { done: true }]
    claude_usage(engine)
    gate = VGD::AiChat::Gate
    check 'Claude: cấp độ quyền là của chính Claude Code', gate::MODES.all? { |id, _| engine.command(request(mode: id)).include?("--permission-mode #{id == 'toanQuyen' ? 'bypassPermissions' : id} ") } && command.include?('--permission-mode acceptEdits ')
    check 'Claude: không tự cho phép công cụ nào ngoài SketchUp và Skill', command[/--allowedTools (\S+)/, 1].split(',').all? { |t| t.start_with?('mcp__sketchup__') || t == 'Skill' }
    check 'Claude: chỉ cấp Plan mới có công cụ nộp kế hoạch', !engine.command(request(mode: 'plan')).include?('ExitPlanMode') && command.include?('ExitPlanMode') && command.include?('Monitor')
    check 'Claude: không nạp cài đặt, hook, quyền riêng của người dùng', command.include?('--setting-sources "" ')
    settings = JSON.parse(File.read(File.join(@dir, 'quyen.json'), encoding: 'UTF-8'))
    check 'Claude: tắt bộ nhớ riêng, để lời dặn chỉ nằm ở quy tắc chung', settings['autoMemoryEnabled'] == false
    check 'Claude: không kèm kỹ năng lập trình và lời dặn git có sẵn, chưa có kỹ năng nào thì bỏ luôn công cụ mở kỹ năng',
          settings['disableBundledSkills'] == true && settings['attribution'] == { 'commit' => '', 'pr' => '' } && (VGD::AiChat::Skills.any_on? || command[/--disallowedTools (\S+)/, 1].split(',').include?('Skill'))
    check 'Claude: chỉ mở thêm thư mục skill, không tự cho phép việc gì', settings['permissions'].keys == ['additionalDirectories'] && settings['permissions'].values.flatten.size == 1
    hook = settings.dig('hooks', 'PreToolUse', 0)
    check 'Claude: lệnh máy và ghi file đều báo trước cho luật cứng, hook hỏng thì chặn',
          hook['matcher'].split('|').sort == %w[Bash Edit Monitor NotebookEdit PowerShell Write] && hook['hooks'][0].values_at('type', 'url', 'onFailure') == ['http', @server.hook_url, 'block'] &&
          hook['hooks'][0]['headers'] == { 'Authorization' => 'Bearer abc123' }
    check 'Claude: báo đang thử lại', engine.translate('type' => 'system', 'subtype' => 'api_retry', 'attempt' => 2, 'max_retries' => 10, 'error_status' => nil) == [{ retry: [2, 10, nil] }]
    check 'Claude: nạp sẵn công cụ SketchUp', JSON.parse(File.read(File.join(@dir, 'mcp.json'), encoding: 'UTF-8')).dig('mcpServers', 'sketchup', 'alwaysLoad') == true
    check 'Claude: không đổi model hay tự cắt chat', !engine.command(request).match?(/--model|--effort|--autocompact/)
    check 'Claude: đọc trạng thái đăng nhập', engine.logged_in?('{"loggedIn": true}', 0) && !engine.logged_in?('{"loggedIn": false}', 0) && !engine.logged_in?('lỗi', 0)
  end

  def self.claude_usage(engine)
    message = lambda do |fresh, written, read|
      { 'type' => 'assistant', 'message' => { 'content' => [], 'usage' => { 'input_tokens' => fresh, 'cache_creation_input_tokens' => written,
                                                                            'cache_read_input_tokens' => read, 'output_tokens' => 1 } } }
    end
    total = { 'input_tokens' => 30, 'cache_creation_input_tokens' => 500, 'cache_read_input_tokens' => 21_000, 'output_tokens' => 90 }
    engine.command(request)
    got = events(engine, [message[10, 400, 10_000], message[20, 100, 11_000], message[1, 1, 1].merge('parent_tool_use_id' => 'x'),
                          { 'type' => 'result', 'is_error' => false, 'usage' => total }])
    check 'Claude: token cả lượt và độ dài chat ở lần gửi cuối',
          got == [{ usage: { 'new' => 530, 'cached' => 21_000, 'out' => 90, 'context' => 11_120 } }, { done: true }]
    engine.command(request)
    got = events(engine, [{ 'type' => 'result', 'is_error' => true, 'result' => 'hỏng', 'usage' => total }])
    check 'Claude: lượt lỗi vẫn báo token, không lấy độ dài của lượt trước', got == [{ usage: { 'new' => 530, 'cached' => 21_000, 'out' => 90 } }, { error: 'hỏng' }]
    zero = total.transform_values { 0 }
    check 'Claude: số 0 coi như không báo', events(engine, [{ 'type' => 'result', 'is_error' => false, 'usage' => zero }]) == [{ done: true }]
  end

  # Mẫu lấy từ Claude Code 2.1.358 và Codex 0.180 thật, nối với máy chủ giả
  def self.limits
    claude = E::Claude.new
    info = { 'status' => 'allowed', 'resetsAt' => 100, 'rateLimitType' => 'five_hour', 'unifiedWindows' => { 'five_hour' => { 'utilization' => 0.42, 'resetsAt' => 100 }, 'seven_day' => { 'utilization' => 0.17, 'resetsAt' => 900 } } }
    event = ->(i) { claude.translate('type' => 'rate_limit_event', 'rate_limit_info' => i) }
    five = { 'minutes' => 300, 'used' => 42, 'resets' => 100 }
    check 'Claude: báo hạn mức 5 giờ và tuần', event[info] == [{ limits: [five, { 'minutes' => 10_080, 'used' => 17, 'resets' => 900 }] }]
    check 'Claude: bản cũ chỉ báo một mức', event[{ 'rateLimitType' => 'seven_day', 'utilization' => 0.8, 'resetsAt' => 9 }] == [{ limits: [{ 'minutes' => 10_080, 'used' => 80, 'resets' => 9 }] }]
    check 'Claude: không có phần trăm thì không bịa', event[{ 'status' => 'allowed', 'rateLimitType' => 'five_hour' }] == [] && event[nil] == []
    codex = E::OpenAI.new
    asked = codex.limits_input.lines.map { |line| JSON.parse(line) }
    check 'ChatGPT: chỉ chào và hỏi hạn mức', asked.map { |a| a['method'] } == %w[initialize initialized account/rateLimits/read]
    window = ->(used, minutes) { { 'usedPercent' => used, 'windowDurationMins' => minutes, 'resetsAt' => 7 } }
    answer = ->(limits) { "WARNING: x\n{\"id\":1,\"result\":{}}\n#{JSON.generate('id' => 2, 'result' => { 'rateLimits' => limits })}\n" }
    got = codex.limits_from(answer['primary' => window[42, 300], 'secondary' => window[17, 10_080]], false)
    check 'ChatGPT: đọc hạn mức 5 giờ và tuần', got == { 'windows' => [five.merge('resets' => 7), { 'minutes' => 10_080, 'used' => 17, 'resets' => 7 }] }
    check 'ChatGPT: gói không có mức 5 giờ', codex.limits_from(answer['primary' => window[3, 10_080], 'secondary' => nil], false)['windows'].size == 1
    check 'ChatGPT: chưa trả lời hoặc báo lỗi thì không có số', [answer[nil], '{"id":1}', '{"id":2,"error":{"message":"x"}}', '{"id":2,"res'].all? { |o| codex.limits_from(o, true).nil? }
    agy = E::Google.new
    check 'Gemini: hiện nguyên chữ của agy, bỏ mã màu', agy.limits_from("\e[1mGemini\e[0m  5h  60% left\r\n", true) == { 'text' => 'Gemini  5h  60% left' }
    check 'Gemini: chờ lệnh chạy xong, không có số thì thôi', agy.limits_from('60%', false).nil? && agy.limits_from('not available', true).nil?
    check 'Gemini: không tự hỏi sau mỗi lượt', !agy.limits_after_turn? && codex.limits_after_turn?
    before = { 'new' => 10, 'cached' => 5, 'out' => 1 }
    of = VGD::AiChat::Meter.method(:of_turn)
    check 'token của lượt là phần tăng thêm', of[before, 'new' => 30, 'cached' => 5, 'out' => 4] == { 'new' => 20, 'cached' => 0, 'out' => 3 } && of[{}, before] == before
    check 'không biết phần trước hoặc số lùi lại thì bỏ trống', of[nil, before].nil? && of[{ 'new' => 50 }, before].nil? && of[before.merge('out' => 9), before.merge('new' => 11)].nil?
  end

  # Chạy đường ống lệnh thật trên Windows với chương trình giả: đầu vào phải còn mở lúc chương trình trả lời
  def self.limits_on_windows
    return unless Gem.win_platform? && !defined?(Sketchup)

    script = File.join(@dir, 'gia.rb')
    File.write(script, <<~RUBY)
      $stdout.sync = true
      closed = false
      lines = 3.times.map { $stdin.gets }
      Thread.new { closed = $stdin.gets.nil? }
      sleep 1
      puts '{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":' + (closed ? '99' : lines.compact.size.to_s) + ',"windowDurationMins":300,"resetsAt":7}}}}'
      sleep 30
    RUBY
    program = File.join(@dir, 'codex gia.cmd')
    File.write(program, %(@"#{RbConfig.ruby.tr('/', '\\')}" "#{script.tr('/', '\\')}"\r\n))
    engine = E::OpenAI.new
    engine.define_singleton_method(:program) { program }
    ticks = []
    ui = Module.new
    ui.define_singleton_method(:start_timer) { |_time, _again, &block| ticks << block && 1 }
    ui.define_singleton_method(:stop_timer) { |_id| ticks.clear }
    Object.const_set(:UI, ui)
    limits = VGD::AiChat::Limits.new {}
    started = Time.now
    limits.read(engine)
    while ticks.any? && Time.now - started < 25
      sleep 0.2
      ticks.first&.call
    end
    check "Windows: hỏi được hạn mức qua đường ống lệnh, có số thì dừng (#{(Time.now - started).round(1)} giây)", limits.value(engine)['windows'].to_a.first.to_h['used'] == 3 && Time.now - started < 15
  ensure
    Object.send(:remove_const, :UI) if ui
  end

  def self.model_lists
    m = VGD::AiChat::Models
    check 'đổi mã model của Claude thành tên có số phiên bản', %w[claude-opus-5-6 claude-fable-5-2[1m] claude-sonnet-5 claude-haiku-4-5-20251001 gpt-6 claude-3-5-sonnet-20241022].map { |id| m.pretty(id) } ==
      ['Opus 5.6', 'Fable 5.2 (1M)', 'Sonnet 5', 'Haiku 4.5', 'gpt-6', 'claude-3-5-sonnet-20241022']
    claude = E::Claude.new
    answer = JSON.generate('type' => 'control_response', 'response' => { 'response' => { 'models' => [
                             { 'value' => 'opus', 'resolvedModel' => 'claude-opus-5-6' }, { 'value' => 'default', 'resolvedModel' => 'claude-opus-5-6' }, { 'value' => 'x' }] } })
    check 'Claude: danh sách có mã thật, mặc định đứng đầu', claude.models_from("WARN\n#{answer}\n", false) == [['', 'Opus 5.6', 'claude-opus-5-6'], ['opus', 'Opus 5.6', 'claude-opus-5-6']]
    check 'Claude: chưa trả lời hoặc đổi định dạng thì bỏ qua', ['', '{"type":"control_response"}', answer[0..-5]].all? { |o| claude.models_from(o, true).nil? }
    check 'Claude: hỏi danh sách không gửi tin nhắn nào', claude.models_input.lines.size == 1 && JSON.parse(claude.models_input).dig('request', 'subtype') == 'initialize'
    said = ->(id) { claude.translate('type' => 'assistant', 'message' => { 'model' => id, 'content' => [{ 'type' => 'text', 'text' => 'a' }] }) }
    check 'Claude: báo model đã trả lời', said['claude-opus-5-6'] == [{ model: 'claude-opus-5-6' }, { text: 'a' }] && said['<synthetic>'] == []
    codex = E::OpenAI.new
    list = [{ 'model' => 'gpt-b', 'displayName' => 'GPT-B' }, { 'model' => 'gpt-a', 'displayName' => 'GPT-A', 'isDefault' => true }, { 'model' => 'cu', 'displayName' => 'Cũ', 'upgrade' => 'gpt-a' }, { 'model' => 'an', 'displayName' => 'Ẩn', 'hidden' => true }]
    check 'ChatGPT: mặc định ghi rõ là bản nào, bỏ bản cũ và bản ẩn', codex.models_from(JSON.generate('id' => 2, 'result' => { 'data' => list }), false) == [['', 'GPT-A', 'gpt-a'], ['gpt-b', 'GPT-B', 'gpt-b'], ['gpt-a', 'GPT-A', 'gpt-a']]
    check 'ChatGPT: hỏi đúng lệnh danh sách model', JSON.parse(codex.models_input.lines.last).values_at('method', 'params') == ['model/list', { 'limit' => 50 }]
    check 'ChatGPT: máy chủ đổi model thì biết', codex.translate('type' => 'item.completed', 'item' => { 'type' => 'error', 'message' => 'model rerouted: gpt-a -> gpt-b (X)' }) == [{ model: 'gpt-b' }] &&
                                               codex.translate('type' => 'item.completed', 'item' => { 'type' => 'error', 'message' => 'khác' }) == []
    agy = E::Google.new
    check 'Gemini: đọc danh sách, chỉ lấy model của Google', agy.models_from("Fetching available models...\n\e[1mgemini-4-hydrogen-high\tGemini 4 Hydrogen (High)\e[0m\r\nclaude-x\tClaude X\n", true) == [['gemini-4-hydrogen-high', 'Gemini 4 Hydrogen (High)', 'gemini-4-hydrogen-high']]
    check 'Gemini: chưa chạy xong hoặc lạ định dạng thì bỏ qua', agy.models_from("gemini-a\tA\n", false).nil? && agy.models_from('Error: gemini', true).nil?
    check 'mã model lạ không lọt vào dòng lệnh', [['a & del x', 'A', 'a'], ['a', 'A', 'a"b'], ['a', ' ', 'a'], 'x', ['a', 'A']].none? { |x| m.valid?(x) } && m.valid?(['', 'Mặc định', nil])
  end

  # Khung chat giữ số của lượt gần nhất, chỉ hiện khi đúng hãng đang chọn
  def self.chat_usage
    sent = []
    dialog = Object.new
    dialog.define_singleton_method(:visible?) { true }
    dialog.define_singleton_method(:execute_script) { |js| sent << JSON.parse(js[/\Areceive\((.*)\)\z/m, 1]) }
    chat = VGD::AiChat::Chat.allocate
    data = { 'sessions' => {}, 'log' => [{ 'role' => 'user', 'text' => 'a' }] }
    tab = VGD::AiChat::Tab.allocate
    tab.data = data
    { :@dialog => dialog, :@tab => tab, :@work => tab, :@engine => E::Claude.new }.each { |name, value| chat.instance_variable_set(name, value) }
    chat.send(:handle_event, usage: { 'new' => 5, 'cached' => 1, 'out' => 2, 'context' => 500_000 })
    check 'Khung chat: hiện số của lượt', sent.last == { 'type' => 'usage', 'value' => { 'new' => 5, 'cached' => 1, 'out' => 2, 'context' => 500_000, 'engine' => 'claude' } }
    check 'Khung chat: chat dài mấy cũng không tự xoá', data['log'].size == 1
    chat.instance_variable_set(:@engine, E::OpenAI.new)
    chat.send(:push_usage)
    check 'Khung chat: đổi hãng thì không hiện số của hãng cũ', sent.last == { 'type' => 'usage', 'value' => nil }
  end

  def self.google
    engine = E::Google.new
    command = engine.command(request(session: 'c-1', model: 'gemini-helium-medium'))
    check 'Gemini: có model và cuộc trò chuyện cũ', command.include?('--model gemini-helium-medium') && command.include?('--conversation c-1')
    check 'Gemini: không tự cho phép mọi thứ', !command.include?('dangerously')
    settings = JSON.parse(File.read(File.join(@dir, 'agy.json'), encoding: 'UTF-8'))
    asked, read = settings['permissions']['allow'].partition { |a| a.start_with?('mcp(sketchup/') }
    check 'Gemini: chỉ được dùng công cụ SketchUp, và đọc đúng thư mục hướng dẫn công cụ của agy', asked.any? && read.size == 1 && read[0].end_with?('/.gemini/antigravity-cli/mcp)') && read[0].start_with?('read_file('), read
    check 'Gemini: cấm chạy lệnh, ghi file, tải file bằng công cụ riêng', %w[command(*) unsandboxed(*) write_file(*) execute_url(*) download_url(*)].all? { |a| settings['permissions']['deny'].include?(a) }
    check 'Gemini: không tự chuyển sang chế độ tự duyệt, ở cấp nào cũng vậy', settings['agentMode'] == '' && VGD::AiChat::Gate::MODES.all? { |id, _| engine.command(request(mode: id)) !~ /--mode|dangerously/ }
    check 'Gemini: không dùng strict, vì chạy ngầm thì agy từ chối cả công cụ đã cho phép', settings['toolPermission'] == 'request-review', settings['toolPermission']
    # Giá trị agy nhận, theo https://antigravity.google/docs/cli/reference. Sai một giá trị là agy báo lỗi rồi thoát, không chạy được lượt nào
    known = { 'agentMode' => ['', 'accept-edits', 'auto', 'plan'], 'toolPermission' => %w[request-review proceed-in-sandbox always-proceed strict], 'allowNonWorkspaceAccess' => [true, false] }
    check 'Gemini: thiết lập chỉ có khoá và giá trị agy nhận', settings.keys.sort == (known.keys + ['permissions']).sort && known.all? { |key, values| values.include?(settings[key]) } &&
                                                             settings['permissions'].keys == %w[allow deny] && settings['permissions'].values.flatten.all? { |rule| rule.match?(/\A(mcp|command|unsandboxed|\w+_(file|url))\(.+\)\z/) }, settings
    check 'Gemini: tin nhắn là một dòng JSON', engine.input(request).count("\n") == 1 && JSON.parse(engine.input(request)).dig('message', 'content').include?('Vẽ tủ "1200"')
    check 'Gemini: chỉ gửi hướng dẫn ở tin đầu', engine.input(request).include?('huong_dan') && !engine.input(request(session: 'c-1')).include?('huong_dan')
    step = ->(state, text) { { 'event' => 'step_update', 'step_update' => { 'step_type' => 'agent_response', 'state' => state, 'text_delta' => text } } }
    check 'Gemini: ghép phần cuối', events(engine, [step['ACTIVE', 'Xin '], step['DONE', 'chào']]).last == { text: 'Xin chào' }
    check 'Gemini: phần cuối là cả câu thì không lặp', events(engine, [step['ACTIVE', 'Xin '], step['DONE', 'Xin chào']]).last == { text: 'Xin chào' }
    done = { 'event' => 'result', 'result' => { 'status' => 'SUCCESS', 'usage' => { 'input_tokens' => 10_418, 'output_tokens' => 589, 'cache_read_tokens' => 9000 } } }
    check 'Gemini: có số thì đưa tổng gửi và trả lời', engine.translate(done) == [{ usage: { 'new' => 10_418, 'out' => 589 } }, { done: true }]
    check 'Gemini: không có số thì không bịa', engine.translate('event' => 'result', 'result' => { 'status' => 'SUCCESS' }) == [{ done: true }]
    engine.command(request)
    whole = { 'event' => 'result', 'result' => { 'status' => 'SUCCESS', 'response' => 'Có 3 đèn' } }
    check 'Gemini: chữ chỉ nằm ở kết quả cuối thì vẫn lấy', engine.translate(whole) == [{ text: 'Có 3 đèn' }, { done: true }], engine.translate(whole)
    events(engine, [step['DONE', 'Có 3 đèn']])
    check 'Gemini: đã nói rồi thì không lặp', engine.translate(whole) == [{ done: true }]
    call = { 'event' => 'step_update', 'step_update' => { 'step_type' => 'tool', 'state' => 'ACTIVE', 'tool_name' => 'call_mcp_tool', 'tool_info' => { 'ServerName' => 'sketchup', 'ToolName' => 'max_info' } } }
    check 'Gemini: ghi tên công cụ thật', engine.translate(call) == [{ tool: 'max_info' }], engine.translate(call)
    check 'Gemini: lỗi được báo', engine.translate('event' => 'result', 'result' => { 'status' => 'ERROR', 'error' => 'hết hạn mức' }) == [{ error: 'hết hạn mức' }]
  end

  def self.openai
    engine = E::OpenAI.new
    command = engine.command(request(session: 't-1'))
    check 'ChatGPT: chỉ đọc, nối tiếp phiên', command.include?('--sandbox read-only') && command.end_with?('resume t-1 -')
    off = %w[shell_tool unified_exec apps plugins hooks]
    check 'ChatGPT: tắt chạy lệnh, ứng dụng nối sẵn, plugin, hook riêng', off.all? { |name| command.include?("-c features.#{name}=false") } && %w[--ignore-user-config --ignore-rules].all? { |flag| command.include?(flag) }
    check 'ChatGPT: cấp nào cũng chỉ được đọc', VGD::AiChat::Gate::MODES.all? { |id, _| engine.command(request(mode: id)).then { |c| c.include?('--sandbox read-only') && c !~ /bypass|workspace-write|full-access|approve-for-me/ } }
    check 'ChatGPT: mã bí mật không nằm trong lệnh', !command.include?('abc123') && engine.environment(request).value?('abc123')
    got = events(engine, [{ 'type' => 'thread.started', 'thread_id' => 't' },
                          { 'type' => 'item.started', 'item' => { 'type' => 'mcp_tool_call', 'tool' => 'run_ruby' } },
                          { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Xong' } },
                          { 'type' => 'turn.completed' }])
    check 'ChatGPT: đọc đúng sự kiện', got == [{ session: 't' }, { tool: 'run_ruby' }, { text: 'Xong' }, { done: true }]
    numbers = { 'input_tokens' => 3000, 'cached_input_tokens' => 900, 'output_tokens' => 14, 'reasoning_output_tokens' => 0 }
    check 'ChatGPT: token là số cộng dồn, đọc lại nằm trong phần gửi', engine.translate('type' => 'turn.completed', 'usage' => numbers) == [{ totals: { 'new' => 2100, 'cached' => 900, 'out' => 14 } }, { done: true }]
    check 'ChatGPT: lỗi được báo', engine.translate('type' => 'turn.failed', 'error' => { 'message' => 'x' }) == [{ error: 'x' }]
  end
end

fails = AiChatEnginesTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1) unless defined?(Sketchup)
