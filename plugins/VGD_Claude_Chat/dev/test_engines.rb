# encoding: UTF-8
# Kiểm tra phần dựng lệnh và đọc sự kiện của từng công cụ, không cần SketchUp, không gọi mạng.
#   ruby dev/test_engines.rb        (chạy từ plugins/VGD_Claude_Chat)
# Mẫu sự kiện lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật của Gemini và ChatGPT.
require 'json'
require 'tmpdir'
require 'fileutils'
ENV['LOCALAPPDATA'] = Dir.mktmpdir unless defined?(Sketchup)
unless defined?(VGD::ClaudeChat::Engines)
  %w[store win_process risk skills engines chat].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb") }
end

module ClaudeChatEnginesTest
  E = VGD::ClaudeChat::Engines
  Server = Struct.new(:url, :token)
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
    @server = Server.new('http://127.0.0.1:5000/mcp', 'abc123')
    choices
    claude
    google
    openai
    chat_usage
    @fails
  ensure
    FileUtils.rm_rf(@dir)
  end

  def self.request(session: nil, model: '')
    E::Request.new(dir: @dir, folder: @dir, prompt: 'Vẽ tủ "1200"', session: session, model: model, server: @server)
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
    check 'Claude: chế độ thường, hỏi trước khi xoá file', command.include?('--permission-mode default') && !command.match?(/acceptEdits|bypass|dangerously|Read,|Glob|Grep/)
    folders = JSON.parse(File.read(File.join(@dir, 'quyen.json'), encoding: 'UTF-8'))['permissions']
    check 'Claude: chỉ mở thêm thư mục skill, không tự cho phép việc gì', folders.keys == ['additionalDirectories'] && folders.values.flatten.size == 1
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
    settings = JSON.parse(File.read(File.join(@dir, 'agy.json'), encoding: 'UTF-8'))['permissions']
    check 'Gemini: chỉ được dùng công cụ SketchUp', settings['allow'].all? { |a| a.start_with?('mcp(sketchup/') } && settings['deny'] == ['command(*)']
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
