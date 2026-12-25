# encoding: UTF-8
# Kiểm tra phần dựng lệnh và đọc sự kiện của từng công cụ, không cần SketchUp, không gọi mạng.
#   ruby dev/test_engines.rb        (chạy từ plugins/VGD_Claude_Chat)
# Mẫu sự kiện lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật của Gemini và ChatGPT.
require 'json'
require 'tmpdir'
require 'fileutils'
ENV['LOCALAPPDATA'] = Dir.mktmpdir unless defined?(Sketchup)
unless defined?(VGD::ClaudeChat::Engines)
  %w[store win_process risk consent gate guard turn_undo skills engines chat].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb") }
end

module ClaudeChatEnginesTest
  E = VGD::ClaudeChat::Engines
  Server = Struct.new(:url, :token, :hook_url)
  @fails = []

  def self.check(name, ok)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}"
    @fails << name unless ok
  end

  def self.events(engine, lines)
    lines.flat_map { |line| engine.translate(line) }
  end

  def self.run
    @dir = Dir.mktmpdir
    @server = Server.new('http://127.0.0.1:5000/mcp', 'abc123', 'http://127.0.0.1:5000/hook')
    choices
    claude
    google
    openai
    chat_usage
    @fails
  ensure
    FileUtils.rm_rf(@dir)
  end

  def self.request(session: nil, model: '', mode: nil)
    E::Request.new(dir: @dir, folder: @dir, prompt: 'Vẽ tủ "1200"', session: session, model: model, server: @server, mode: mode)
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
    check 'Claude: phiên lạ bị bỏ qua', !engine.command(request(session: 'x" & calc')).include?('calc')
    got = events(engine, [{ 'type' => 'system', 'subtype' => 'init', 'session_id' => 's' },
                          { 'type' => 'stream_event', 'event' => { 'delta' => { 'text' => 'A' } } },
                          { 'type' => 'assistant', 'message' => { 'content' => [{ 'type' => 'text', 'text' => 'AB' }, { 'type' => 'tool_use', 'name' => 'Read' }] } },
                          { 'type' => 'result', 'is_error' => false }])
    check 'Claude: đọc đúng sự kiện', got == [{ session: 's' }, { delta: 'A' }, { text: 'AB' }, { tool: 'Read' }, { done: true }]
    claude_usage(engine)
    gate = VGD::ClaudeChat::Gate
    check 'Claude: cấp độ quyền là của chính Claude Code', gate::MODES.all? { |id, _| engine.command(request(mode: id)).include?("--permission-mode #{id} ") } && command.include?('--permission-mode acceptEdits ')
    check 'Claude: không tự cho phép công cụ nào ngoài SketchUp và Skill', command[/--allowedTools (\S+)/, 1].split(',').all? { |t| t.start_with?('mcp__sketchup__') || t == 'Skill' }
    check 'Claude: chỉ cấp Plan mới có công cụ nộp kế hoạch', !engine.command(request(mode: 'plan')).include?('ExitPlanMode') && command.include?('ExitPlanMode') && command.include?('Monitor')
    check 'Claude: không nạp cài đặt, hook, quyền riêng của người dùng', command.include?('--setting-sources "" ')
    settings = JSON.parse(File.read(File.join(@dir, 'quyen.json'), encoding: 'UTF-8'))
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

  # Khung chat giữ số của lượt gần nhất, chỉ hiện khi đúng hãng đang chọn
  def self.chat_usage
    sent = []
    dialog = Object.new
    dialog.define_singleton_method(:visible?) { true }
    dialog.define_singleton_method(:execute_script) { |js| sent << JSON.parse(js[/\Areceive\((.*)\)\z/m, 1]) }
    chat = VGD::ClaudeChat::Chat.allocate
    data = { 'sessions' => {}, 'log' => [{ 'role' => 'user', 'text' => 'a' }] }
    { :@dialog => dialog, :@data => data, :@engine => E::Claude.new }.each { |name, value| chat.instance_variable_set(name, value) }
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
    check 'Gemini: chỉ được dùng công cụ SketchUp', settings['permissions']['allow'].all? { |a| a.start_with?('mcp(sketchup/') }
    check 'Gemini: cấm chạy lệnh, ghi file, tải file bằng công cụ riêng', %w[command(*) unsandboxed(*) write_file(*) execute_url(*) download_url(*)].all? { |a| settings['permissions']['deny'].include?(a) }
    check 'Gemini: không tự chuyển sang chế độ tự duyệt, ở cấp nào cũng vậy', settings['toolPermission'] == 'strict' && VGD::ClaudeChat::Gate::MODES.all? { |id, _| engine.command(request(mode: id)) !~ /--mode|dangerously/ }
    check 'Gemini: tin nhắn là một dòng JSON', engine.input(request).count("\n") == 1 && JSON.parse(engine.input(request)).dig('message', 'content').include?('Vẽ tủ "1200"')
    check 'Gemini: chỉ gửi hướng dẫn ở tin đầu', engine.input(request).include?('huong_dan') && !engine.input(request(session: 'c-1')).include?('huong_dan')
    step = ->(state, text) { { 'event' => 'step_update', 'step_update' => { 'step_type' => 'agent_response', 'state' => state, 'text_delta' => text } } }
    check 'Gemini: ghép phần cuối', events(engine, [step['ACTIVE', 'Xin '], step['DONE', 'chào']]).last == { text: 'Xin chào' }
    check 'Gemini: phần cuối là cả câu thì không lặp', events(engine, [step['ACTIVE', 'Xin '], step['DONE', 'Xin chào']]).last == { text: 'Xin chào' }
    done = { 'event' => 'result', 'result' => { 'status' => 'SUCCESS', 'usage' => { 'input_tokens' => 10_418, 'output_tokens' => 589, 'cache_read_tokens' => 9000 } } }
    check 'Gemini: có số thì đưa tổng gửi và trả lời', engine.translate(done) == [{ usage: { 'new' => 10_418, 'out' => 589 } }, { done: true }]
    check 'Gemini: không có số thì không bịa', engine.translate('event' => 'result', 'result' => { 'status' => 'SUCCESS' }) == [{ done: true }]
    check 'Gemini: lỗi được báo', engine.translate('event' => 'result', 'result' => { 'status' => 'ERROR', 'error' => 'hết hạn mức' }) == [{ error: 'hết hạn mức' }]
  end

  def self.openai
    engine = E::OpenAI.new
    command = engine.command(request(session: 't-1'))
    check 'ChatGPT: chỉ đọc, nối tiếp phiên', command.include?('--sandbox read-only') && command.end_with?('resume t-1 -')
    off = %w[shell_tool unified_exec apps plugins hooks]
    check 'ChatGPT: tắt chạy lệnh, ứng dụng nối sẵn, plugin, hook riêng', off.all? { |name| command.include?("-c features.#{name}=false") } && %w[--ignore-user-config --ignore-rules].all? { |flag| command.include?(flag) }
    check 'ChatGPT: cấp nào cũng chỉ được đọc', VGD::ClaudeChat::Gate::MODES.all? { |id, _| engine.command(request(mode: id)).then { |c| c.include?('--sandbox read-only') && c !~ /bypass|workspace-write|full-access|approve-for-me/ } }
    check 'ChatGPT: mã bí mật không nằm trong lệnh', !command.include?('abc123') && engine.environment(request).value?('abc123')
    got = events(engine, [{ 'type' => 'thread.started', 'thread_id' => 't' },
                          { 'type' => 'item.started', 'item' => { 'type' => 'mcp_tool_call', 'tool' => 'run_ruby' } },
                          { 'type' => 'item.completed', 'item' => { 'type' => 'agent_message', 'text' => 'Xong' } },
                          { 'type' => 'turn.completed' }])
    check 'ChatGPT: đọc đúng sự kiện', got == [{ session: 't' }, { tool: 'run_ruby' }, { text: 'Xong' }, { done: true }]
    check 'ChatGPT: chưa rõ cách tính nên không đưa số', engine.translate('type' => 'turn.completed', 'usage' => { 'input_tokens' => 9 }) == [{ done: true }]
    check 'ChatGPT: lỗi được báo', engine.translate('type' => 'turn.failed', 'error' => { 'message' => 'x' }) == [{ error: 'x' }]
  end
end

fails = ClaudeChatEnginesTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1) unless defined?(Sketchup)
