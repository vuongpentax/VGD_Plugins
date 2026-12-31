# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Các công cụ dòng lệnh chính thức mà khung chat có thể dùng. Mỗi lớp biết: tìm chương trình,
    # cài, đăng nhập, dựng lệnh cho một lượt, và đổi sự kiện riêng của hãng về dạng chung:
    #   { session: } { delta: } { text: } { tool: } { model: } { usage: } { totals: } { limits: } { retry: } { done: true } { error: }
    # model là mã model đã trả lời, do công cụ báo về; hãng nào không báo thì không có (xem reports_model?).
    # retry là [lần thử, tổng số lần, mã lỗi của máy chủ]; mã lỗi rỗng nghĩa là không tới được máy chủ.
    # usage là số token của cả lượt do chính công cụ báo: new (gửi mới), cached (đọc lại phần cũ), out (trả lời),
    # context (độ dài cuộc trò chuyện ở lần gửi cuối). Không báo số nào thì không có khoá đó, không tự ước lượng.
    # totals cũng là token nhưng cộng dồn từ đầu cuộc trò chuyện. limits là hạn mức của tài khoản (xem limits.rb).
    module Engines
      INSTALL = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ' \
                '"[Net.ServicePointManager]::SecurityProtocol = \'Tls12\'; irm %s | iex"'
      SKETCHUP_TOOLS = %w[run_ruby build modify undo_last layout_info layout_edit measure takeoff checkup make_scenes model_info screenshot user_image note_done user_file read_more read_pins reply_pin guide suggest_rule suggest_experience read_experience read_skill].freeze

      # Dữ liệu của một lượt: dir (thư mục tạm của cửa sổ này), folder (thư mục dự án), prompt, session, model, server, mode (cấp độ quyền),
      # linked (tên công cụ của 3ds Max, AutoCAD đang bật), own (công cụ của chính khung chat, bỏ trống là khung trong SketchUp),
      # fork (hỏi thêm một câu trên cuộc trò chuyện cũ mà không ghi vào nó, với hãng làm được: xem forks?)
      Request = Struct.new(:dir, :folder, :prompt, :session, :model, :server, :mode, :linked, :own, :guide, :fork, keyword_init: true) do
        def full_guide
          guide || Guides.prompt
        end

        def tools
          (own || SKETCHUP_TOOLS) + linked.to_a
        end
      end

      class Base
        def env_text(name)
          ENV[name].to_s.dup.force_encoding('UTF-8').scrub('').tr('\\', '/')
        end

        def program
          folders = [home_folder] + env_text('PATH').split(';')
          files = [Store.settings[id]] + folders.flat_map { |f| ["#{f}/#{exe}.exe", "#{f}/#{exe}.cmd"] }
          files.compact.find { |f| File.file?(f) }
        end

        def install_command
          format(INSTALL, install_url)
        end

        # Biến môi trường chỉ đặt trong lúc khởi động chương trình
        def environment(_request)
          {}
        end

        def work_dir(request)
          request.dir
        end

        # Trạng thái đăng nhập lấy từ mã thoát của lệnh kiểm tra
        def logged_in?(_output, exit_code)
          exit_code.zero?
        end

        def account(_output)
          nil
        end

        # Hỏi hạn mức qua lệnh chính thức của hãng; không có lệnh thì nil
        def limits_args
          nil
        end

        # Đầu vào gửi cho lệnh đó, nếu cần
        def limits_input
          nil
        end

        # Có được tự hỏi lại sau mỗi lượt chat không
        def limits_after_turn?
          false
        end

        # [giá trị gửi cho công cụ, tên hiện ra, mã model thật], mục đầu là mặc định. Chưa hỏi được thì dùng danh sách ghi sẵn
        def models
          found = Models.list(self)
          found.empty? ? fixed_models : found
        end

        def model_entry(value)
          models.find { |m| m[0] == value } || models.first
        end

        # Đầu vào gửi cho lệnh hỏi danh sách model, nếu cần
        def models_input
          nil
        end

        # Hướng dẫn được gửi lại mỗi lượt, hay chỉ ở tin đầu của cuộc trò chuyện
        def guide_every_turn?
          false
        end

        # Hãng tự nạp được kỹ năng (skill) không; không thì khung chat gửi danh sách và cho đọc qua read_skill
        def own_skills?
          false
        end

        # Hỏi thêm được một câu mà cuộc trò chuyện cũ vẫn y nguyên
        def forks?
          false
        end

        # Hãng có báo lại model đã trả lời ở mỗi lượt không
        def reports_model?
          false
        end

        def valid_session(request)
          request.session if request.session.to_s =~ /\A[\w-]+\z/
        end

        def valid_model(request)
          request.model if models.any? { |m| m[0] == request.model } && !request.model.to_s.empty?
        end

        # Hai công cụ ngoài Claude không có cờ nạp hướng dẫn, nên ghép vào tin nhắn đầu tiên của cuộc trò chuyện
        def prompt_with_guide(request)
          return request.prompt if valid_session(request)

          "<huong_dan>\n#{request.full_guide}\n</huong_dan>\n\n#{request.prompt}"
        end

        def quote(file)
          %("#{file.tr('/', '\\')}")
        end

        def write(request, name, content)
          file = File.join(request.dir, name)
          FileUtils.mkdir_p(File.dirname(file))
          File.binwrite(file, content)
          file
        end
      end

      class Claude < Base
        # Khung chat không dùng tới các công cụ này, mà mô tả của chúng dài và phải gửi kèm mỗi lượt. Monitor chạy được lệnh máy
        BLOCKED = %w[AskUserQuestion EnterPlanMode ExitPlanMode EnterWorktree ExitWorktree CronCreate
                     Agent Workflow ScheduleWakeup ReportFindings ListAgents Monitor].freeze

        def id; 'claude'; end
        def label; 'Claude'; end
        def exe; 'claude'; end
        def site; 'claude.ai'; end
        def install_url; 'https://claude.ai/install.ps1'; end
        def login_args; 'auth login'; end
        def status_args; 'auth status'; end
        def home_folder; "#{env_text('USERPROFILE')}/.local/bin"; end
        def limits_page; 'https://claude.ai/settings/usage'; end

        # Tên gọi tắt, luôn trỏ tới bản mới nhất, nên chưa hỏi Claude Code thì chưa biết là bản nào
        def fixed_models
          [['', 'Mặc định', nil], ['haiku', 'Haiku', nil], ['sonnet', 'Sonnet', nil], ['opus', 'Opus', nil], ['fable', 'Fable', nil]]
        end

        # Lời chào mà Agent SDK gửi cho Claude Code; câu trả lời có danh sách model, kèm mã thật của từng tên tắt
        def models_args
          '-p --input-format stream-json --output-format stream-json --verbose --no-session-persistence --strict-mcp-config --setting-sources ""'
        end

        def models_input
          "#{JSON.generate('type' => 'control_request', 'request_id' => 'models', 'request' => { 'subtype' => 'initialize' })}\n"
        end

        def models_from(output, _finished)
          answer = output.lines.map { |line| parse(line) }.find { |line| line.is_a?(Hash) && line['type'] == 'control_response' }
          list = answer.to_h.dig('response', 'response', 'models').to_a.select { |m| m['value'] && m['resolvedModel'] }
          return if list.empty?

          list.map { |m| [m['value'] == 'default' ? '' : m['value'], Models.pretty(m['resolvedModel']), m['resolvedModel']] }
              .sort_by.with_index { |m, i| [m[0].empty? ? 0 : 1, i] }
        end

        def reports_model?
          true
        end

        def own_skills?
          true
        end

        def forks?
          true
        end

        def guide_every_turn?
          true
        end

        def work_dir(request)
          request.folder
        end

        def logged_in?(output, _exit_code)
          status(output)['loggedIn'] == true
        end

        def account(output)
          status(output)['email']
        end

        def command(request)
          tools = request.tools.map { |t| "mcp__sketchup__#{t}" } + %w[Skill]
          config = write(request, 'mcp.json', JSON.generate(mcp_config(request.server)))
          settings = write(request, 'quyen.json', JSON.generate(permissions(request.server)))
          # Toàn quyền là cấp riêng của khung chat; với Claude Code thì là Bypass, hook vẫn báo mọi việc về đây
          mode = request.mode == FullAccess::MODE ? 'bypassPermissions' : request.mode || Gate::DEFAULT
          # Ở cấp Plan, Claude nộp kế hoạch bằng ExitPlanMode; khung chat nhận qua approve
          blocked = mode == 'plan' ? BLOCKED - ['ExitPlanMode'] : BLOCKED
          # Không có kỹ năng nào đang bật thì khỏi gửi công cụ mở kỹ năng
          tools -= %w[Skill] unless Skills.any_on?
          blocked += %w[Skill] unless Skills.any_on?
          args = ['-p', '--output-format stream-json', '--verbose', '--include-partial-messages',
                  "--mcp-config #{quote(config)}", '--strict-mcp-config',
                  "--append-system-prompt-file #{quote(write(request, 'huong_dan.md', request.full_guide))}",
                  "--allowedTools #{tools.join(',')}", "--disallowedTools #{blocked.join(',')}",
                  # Không nạp cài đặt, hook, quyền và CLAUDE.md riêng của người dùng; đăng nhập không nằm trong đó
                  "--settings #{quote(settings)}", '--setting-sources ""',
                  "--permission-mode #{mode}", '--permission-prompt-tool mcp__sketchup__approve']
          args << "--plugin-dir #{quote(Skills.plugin_dir)}" if Skills.any_on?
          args << "--model #{valid_model(request)}" if valid_model(request)
          args << "--resume #{valid_session(request)}" if valid_session(request)
          args << '--fork-session --no-session-persistence' if request.fork && valid_session(request)
          @context = nil
          args.join(' ')
        end

        def input(request)
          request.prompt
        end

        def translate(event)
          return [] if event['parent_tool_use_id']

          case event['type']
          when 'system' then system_event(event)
          when 'stream_event'
            text = event.dig('event', 'delta', 'text')
            text ? [{ delta: text }] : []
          when 'assistant'
            # Câu lỗi do Claude Code tự tạo đã có trong kết quả cuối lượt
            return [] if event.dig('message', 'model') == '<synthetic>'

            @context = sent(event.dig('message', 'usage')) || @context
            answered = event.dig('message', 'model')
            (answered ? [{ model: answered }] : []) + blocks(event.dig('message', 'content'))
          when 'rate_limit_event' then limits(event['rate_limit_info'].to_h)
          when 'result' then usage(event['usage']) + [event['is_error'] ? { error: error_of(event) } : { done: true }]
          else []
          end
        end

        private

        def system_event(event)
          case event['subtype']
          when 'init' then [{ session: event['session_id'] }]
          when 'api_retry' then [{ retry: [event['attempt'].to_i, event['max_retries'].to_i, event['error_status']] }]
          else []
          end
        end

        def error_of(event)
          event['result'].to_s.empty? ? Array(event['errors']).join("\n") : event['result'].to_s
        end

        # Cấp độ quyền là của chính Claude Code. Hook báo trước mọi lần chạy lệnh và ghi file về khung chat, để luật cứng
        # về xoá, ghi đè (gate.rb) có hiệu lực ở mọi cấp, kể cả Accept edits, Auto và Bypass. Hook hỏng thì việc đó bị chặn.
        def permissions(server)
          hook = { 'type' => 'http', 'url' => server.hook_url, 'timeout' => 60, 'onFailure' => 'block',
                   'headers' => { 'Authorization' => "Bearer #{server.token}" } }
          # Bộ nhớ riêng của Claude Code thì hãng khác không thấy, nên tắt, chỉ dùng quy tắc và kinh nghiệm của khung chat (rules.rb, experience.rb)
          # Kỹ năng lập trình kèm sẵn của Claude Code và lời dặn ký tên vào git thì ở đây không dùng, mà dài và phải gửi kèm mỗi cuộc trò chuyện
          { 'autoMemoryEnabled' => false, 'disableBundledSkills' => true, 'attribution' => { 'commit' => '', 'pr' => '' }, 'permissions' => { 'additionalDirectories' => [Skills.plugin_dir] },
            'hooks' => { 'PreToolUse' => [{ 'matcher' => (Gate::SHELLS + Gate::EDITORS).join('|'), 'hooks' => [hook] }] } }
        end

        # Số token đã gửi trong một yêu cầu: phần mới, phần vừa ghi nhớ đệm, phần đọc lại từ bộ nhớ đệm
        def sent(numbers)
          total = %w[input_tokens cache_creation_input_tokens cache_read_input_tokens].sum { |k| numbers.to_h[k].to_i }
          total if total.positive?
        end

        def usage(numbers)
          return [] unless sent(numbers)

          cached = numbers['cache_read_input_tokens'].to_i
          [{ usage: { 'new' => sent(numbers) - cached, 'cached' => cached, 'out' => numbers['output_tokens'].to_i, 'context' => @context }.compact }]
        end

        # Chỉ có khi đăng nhập bằng gói (Pro, Max, Ultra...); dùng khoá API thì Claude Code không báo
        def limits(info)
          windows = { 'five_hour' => 300, 'seven_day' => 10_080 }.map do |name, minutes|
            window = info.dig('unifiedWindows', name) || (info['rateLimitType'] == name ? info : {})
            next unless window['utilization']

            { 'minutes' => minutes, 'used' => (window['utilization'].to_f * 100).round, 'resets' => window['resetsAt'] }
          end.compact
          windows.empty? ? [] : [{ limits: windows }]
        end

        def parse(line)
          JSON.parse(line)
        rescue JSON::ParserError
          nil
        end

        def status(output)
          JSON.parse(output[/\{.*\}/m] || '{}')
        rescue JSON::ParserError
          {}
        end

        # alwaysLoad: nạp sẵn mấy công cụ SketchUp, đỡ một lượt gọi chỉ để đi tìm công cụ
        def mcp_config(server)
          { 'mcpServers' => { 'sketchup' => {
            'type' => 'http', 'url' => server.url, 'timeout' => 3_600_000, 'alwaysLoad' => true,
            'headers' => { 'Authorization' => "Bearer #{server.token}" }
          } } }
        end

        def blocks(content)
          Array(content).map do |block|
            case block['type']
            when 'text' then { text: block['text'] }
            when 'tool_use' then { tool: block['name'] }
            end
          end.compact
        end
      end

      # Gemini qua Antigravity CLI (agy), đăng nhập bằng tài khoản Google
      class Google < Base
        def id; 'google'; end
        def label; 'Gemini'; end
        def exe; 'agy'; end
        def site; 'antigravity.google'; end
        def install_url; 'https://antigravity.google/cli/install.ps1'; end
        def login_args; 'login'; end
        def status_args; 'login --status'; end
        def home_folder; "#{env_text('LOCALAPPDATA')}/agy/bin"; end
        def limits_page; 'https://antigravity.google/docs/cli/commands/usage'; end

        # Google có lệnh này cho script nhưng chưa công bố dạng dữ liệu, nên hiện nguyên chữ agy in ra.
        # Chỉ chạy khi người dùng bấm: Google không muốn app ngoài hỏi hạn mức liên tục
        def limits_args
          'usage'
        end

        def limits_from(output, finished)
          text = output.gsub(/\e\[[\d;?]*[A-Za-z]/, '').strip
          { 'text' => text[0, Limits::TEXT] } if finished && text =~ /\d/
        end

        def fixed_models
          [['gemini-helium-medium', 'Gemini Helium', 'gemini-helium-medium'], ['gemini-4-hydrogen-medium', 'Gemini Hydrogen', 'gemini-4-hydrogen-medium']]
        end

        def models_args
          'models'
        end

        # Mỗi dòng là mã model, dấu tab, tên hiện ra. agy có cả model hãng khác, ở đây chỉ lấy của Google
        def models_from(output, finished)
          return unless finished

          list = output.gsub(/\e\[[\d;?]*[A-Za-z]/, '').lines.map { |line| line.strip.match(/\A(gemini[\w.\-]*)(?:\t+| {2,})(\S.*)\z/) }.compact
          list.map { |m| [m[1], m[2], m[1]] } unless list.empty?
        end

        def command(request)
          write(request, '.agents/mcp_config.json', JSON.generate(mcp_config(request.server)))
          settings = write(request, 'agy.json', JSON.generate(permissions(request.tools)))
          args = ['--input-format stream-json', '--output-format stream-json', "--settings #{quote(settings)}"]
          args << "--model #{valid_model(request)}" if valid_model(request)
          args << "--conversation #{valid_session(request)}" if valid_session(request)
          @answer = ''.dup
          @said = false
          args.join(' ')
        end

        def input(request)
          "#{JSON.generate('event' => 'user', 'message' => { 'content' => prompt_with_guide(request) })}\n"
        end

        def translate(event)
          case event['event']
          when 'init' then [{ session: event['conversation_id'] }]
          when 'step_update' then step(event['step_update'] || {})
          when 'result'
            result = event['result'] || {}
            left = result['response'].to_s
            usage(result['usage'].to_h) + (@said || left.strip.empty? ? [] : [{ text: left }]) + [result['status'] == 'SUCCESS' ? { done: true } : { error: (result['error'] || result['status']).to_s }]
          else []
          end
        end

        private

        def mcp_config(server)
          { 'mcpServers' => { 'sketchup' => { 'serverUrl' => server.url, 'headers' => { 'Authorization' => "Bearer #{server.token}" } } } }
        end

        # Chỉ được dùng công cụ SketchUp, nên cấp độ quyền và luật cứng do cổng chung ở run_ruby giữ.
        # Công cụ ghi file, chạy lệnh, tải file có sẵn của agy đều bị cấm. agentMode để trống là chế độ mặc định, không tự duyệt.
        # agy không nhận chữ "default" ở đây (báo lỗi rồi không chạy), còn bỏ khoá này đi thì nó tự bật auto.
        # Không dùng strict: mức đó hỏi trước mọi công cụ, kể cả công cụ đã cho phép ở đây, mà chạy ngầm thì không có ai trả lời nên agy bỏ hết rồi kết thúc im lặng.
        # agy đọc cách dùng từng công cụ trong thư mục mcp của nó rồi mới gọi được, nên cho đọc đúng thư mục đó
        def permissions(tools)
          { 'toolPermission' => 'request-review', 'agentMode' => '', 'allowNonWorkspaceAccess' => false,
            'permissions' => { 'allow' => tools.map { |t| "mcp(sketchup/#{t})" } + ["read_file(#{env_text('USERPROFILE')}/.gemini/antigravity-cli/mcp)"],
                               'deny' => %w[command unsandboxed write_file execute_url download_url].map { |a| "#{a}(*)" } } }
        end

        def step(info)
          case info['step_type']
          when 'agent_response' then answer(info['text_delta'].to_s, info['state'] == 'DONE')
          when 'tool' then info['state'] == 'DONE' ? [] : [{ tool: tool_name(info) }]
          else []
          end
        end

        # Gọi công cụ của khung chat thì agy chỉ ghi call_mcp_tool, tên thật nằm trong phần kèm theo
        def tool_name(info)
          name = info['tool_name'].to_s
          name == 'call_mcp_tool' ? JSON.generate(info)[/"(?:mcp_)?tool_?name"\s*:\s*"(?!call_mcp_tool)(\w+)"/i, 1] || name : name
        end

        # Số của cả lượt. Tài liệu không nói rõ phần đọc lại nằm trong input hay tính riêng, nên chỉ đưa tổng gửi và trả lời
        def usage(numbers)
          return [] unless numbers['input_tokens'].to_i.positive?

          [{ usage: { 'new' => numbers['input_tokens'].to_i, 'out' => numbers['output_tokens'].to_i } }]
        end

        # Đoạn cuối có thể là phần còn lại hoặc cả câu trả lời
        def answer(text, last)
          @said ||= !text.strip.empty?
          whole = last && !@answer.empty? && text.start_with?(@answer)
          @answer = whole ? text.dup : @answer + text
          return [{ delta: text }] unless last

          full = @answer
          @answer = ''.dup
          [{ text: full }]
        end
      end

      # ChatGPT qua Codex CLI, đăng nhập bằng tài khoản ChatGPT
      class OpenAI < Base
        TOKEN_NAME = 'VGD_CHAT_TOKEN'
        # Tắt chạy lệnh máy, ứng dụng nối sẵn, plugin và hook riêng, để chỉ còn đường qua công cụ SketchUp
        OFF = %w[shell_tool unified_exec apps plugins hooks].freeze

        def id; 'openai'; end
        def label; 'ChatGPT'; end
        def exe; 'codex'; end
        def site; 'chatgpt.com'; end
        def install_url; 'https://chatgpt.com/codex/install.ps1'; end
        def login_args; 'login'; end
        def status_args; 'login status'; end
        def home_folder; "#{env_text('LOCALAPPDATA')}/Programs/OpenAI/Codex/bin"; end
        def limits_page; 'https://chatgpt.com/codex/settings/usage'; end
        def limits_args; 'app-server'; end
        def limits_after_turn?; true; end

        # Giao thức chính thức của Codex cho app ngoài: chào, rồi hỏi hạn mức
        def limits_input
          ask_app_server('account/rateLimits/read', 'excludeResetCreditDetails' => true)
        end

        def ask_app_server(method, params)
          hello = { 'id' => 1, 'method' => 'initialize', 'params' => { 'clientInfo' => { 'name' => 'vgd_ai_chat', 'title' => 'VGD AI Chat', 'version' => VERSION } } }
          ask = { 'id' => 2, 'method' => method, 'params' => params }
          [hello, { 'method' => 'initialized' }, ask].map { |line| "#{JSON.generate(line)}\n" }.join
        end

        def limits_from(output, _finished)
          found = answer(output).dig('result', 'rateLimits').to_h.values_at('primary', 'secondary').compact
          windows = found.select { |w| w['usedPercent'] && w['windowDurationMins'] }
                         .map { |w| { 'minutes' => w['windowDurationMins'], 'used' => w['usedPercent'], 'resets' => w['resetsAt'] } }
          { 'windows' => windows.sort_by { |w| w['minutes'] } } unless windows.empty?
        end

        def fixed_models
          [['', 'Mặc định', nil]]
        end

        def models_args
          'app-server'
        end

        def models_input
          ask_app_server('model/list', 'limit' => 50)
        end

        # Bản cũ mà Codex khuyên đổi (upgrade) thì không đưa vào danh sách
        def models_from(output, _finished)
          list = answer(output).dig('result', 'data').to_a.reject { |m| m['hidden'] || m['upgrade'] }.map { |m| [m['model'], m['displayName'], m['model'], m['isDefault']] }
          default = list.find(&:last)
          return if list.empty?

          (default ? [['', default[1], default[2]]] : fixed_models) + list.map { |m| m.first(3) }
        end

        def environment(request)
          { TOKEN_NAME => request.server.token }
        end

        # Chỉ được đọc trên máy, và chỉ nối với đúng cửa sổ SketchUp này. Cấp độ quyền và luật cứng do cổng chung ở run_ruby giữ
        def command(request)
          names = request.tools.map { |t| "'#{t}'" }.join(',')
          config = { 'url' => "'#{request.server.url}'", 'bearer_token_env_var' => "'#{TOKEN_NAME}'", 'tool_timeout_sec' => 3600,
                     'default_tools_approval_mode' => "'approve'", 'enabled_tools' => "[#{names}]" }
          args = ['exec', '--json', '--sandbox read-only', '--skip-git-repo-check', '--ignore-user-config', '--ignore-rules']
          args += OFF.map { |name| "-c features.#{name}=false" }
          args += config.map { |key, value| %(-c "mcp_servers.sketchup.#{key}=#{value}") }
          model = model_entry(request.model)[2]
          args << "--model #{model}" if model
          args << "resume #{valid_session(request)}" if valid_session(request)
          args << '-'
          args.join(' ')
        end

        def input(request)
          prompt_with_guide(request)
        end

        def translate(event)
          item = event['item'] || {}
          case event['type']
          when 'thread.started' then [{ session: event['thread_id'] }]
          when 'item.started' then item['type'] == 'agent_message' ? [] : [{ tool: (item['tool'] || item['type']).to_s }]
          when 'item.completed' then item['type'] == 'agent_message' ? [{ text: item['text'].to_s }] : rerouted(item)
          when 'turn.completed' then totals(event['usage'].to_h) + [{ done: true }]
          when 'turn.failed', 'error' then [{ error: (event.dig('error', 'message') || event['message']).to_s }]
          else []
          end
        end

        private

        # Codex không báo model đã trả lời, chỉ báo khi máy chủ đổi sang model khác với model đã chọn
        def rerouted(item)
          model = item['type'] == 'error' && item['message'].to_s[/\Amodel rerouted: \S+ -> (\S+)/, 1]
          model ? [{ model: model }] : []
        end

        def answer(output)
          output.lines.map { |line| parse(line) }.find { |line| line.is_a?(Hash) && line['id'] == 2 }.to_h
        end

        # input_tokens đã gồm phần đọc lại. Thử với Codex thật (0.180): số cộng dồn cả cuộc trò chuyện, không riêng lượt này
        def totals(numbers)
          sent = numbers['input_tokens'].to_i
          return [] unless sent.positive?

          cached = numbers['cached_input_tokens'].to_i
          [{ totals: { 'new' => sent - cached, 'cached' => cached, 'out' => numbers['output_tokens'].to_i } }]
        end

        def parse(line)
          JSON.parse(line)
        rescue JSON::ParserError
          nil
        end
      end

      ALL = [Claude, Google, OpenAI].freeze

      def self.list
        @list ||= ALL.map(&:new)
      end

      # Lựa chọn lưu dạng "hãng:model". Bản cũ chỉ lưu tên model của Claude
      def self.parse(choice)
        id, model = choice.to_s.include?(':') ? choice.split(':', 2) : ['claude', choice.to_s]
        engine = list.find { |e| e.id == id } || list.first
        model = engine.models.first[0] unless engine.models.any? { |m| m[0] == model }
        [engine, model]
      end

      def self.menu
        list.map { |e| { 'id' => e.id, 'label' => e.label, 'listed' => Models.list(e).any?, 'reports' => e.reports_model?, 'models' => e.models.map { |value, name, id| ["#{e.id}:#{value}", name, id] } } }
      end
    end
  end
end
