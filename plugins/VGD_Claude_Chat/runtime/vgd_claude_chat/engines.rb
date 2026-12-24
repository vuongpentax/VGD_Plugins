# encoding: UTF-8
require 'json'

module VGD
  module ClaudeChat
    # Các công cụ dòng lệnh chính thức mà khung chat có thể dùng. Mỗi lớp biết: tìm chương trình,
    # cài, đăng nhập, dựng lệnh cho một lượt, và đổi sự kiện riêng của hãng về dạng chung:
    #   { session: } { delta: } { text: } { tool: } { done: true } { error: }
    module Engines
      INSTALL = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ' \
                '"[Net.ServicePointManager]::SecurityProtocol = \'Tls12\'; irm %s | iex"'
      SKETCHUP_TOOLS = %w[run_ruby model_info screenshot user_image].freeze

      # Dữ liệu của một lượt: dir (thư mục tạm của cửa sổ này), folder (thư mục dự án), prompt, session, model, server
      Request = Struct.new(:dir, :folder, :prompt, :session, :model, :server, keyword_init: true)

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

        def valid_session(request)
          request.session if request.session.to_s =~ /\A[\w-]+\z/
        end

        def valid_model(request)
          request.model if models.any? { |m| m[0] == request.model } && !request.model.to_s.empty?
        end

        # Hai công cụ ngoài Claude không có cờ nạp hướng dẫn, nên ghép vào tin nhắn đầu tiên của cuộc trò chuyện
        def prompt_with_guide(request)
          return request.prompt if valid_session(request)

          guide = File.read(File.join(__dir__, 'prompt.md'), encoding: 'UTF-8')
          "<huong_dan>\n#{guide}\n</huong_dan>\n\n#{request.prompt}"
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
        BLOCKED = %w[AskUserQuestion EnterPlanMode ExitPlanMode EnterWorktree ExitWorktree CronCreate].freeze

        def id; 'claude'; end
        def label; 'Claude'; end
        def exe; 'claude'; end
        def site; 'claude.ai'; end
        def install_url; 'https://claude.ai/install.ps1'; end
        def login_args; 'auth login'; end
        def status_args; 'auth status'; end
        def home_folder; "#{env_text('USERPROFILE')}/.local/bin"; end

        # Tên gọi tắt, luôn trỏ tới bản mới nhất
        def models
          [['', 'Mặc định'], %w[haiku Haiku], %w[sonnet Sonnet], %w[opus Opus], %w[fable Fable]]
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
          tools = SKETCHUP_TOOLS.map { |t| "mcp__sketchup__#{t}" } + %w[Read Glob Grep Skill]
          config = write(request, 'mcp.json', JSON.generate(mcp_config(request.server)))
          args = ['-p', '--output-format stream-json', '--verbose', '--include-partial-messages',
                  "--mcp-config #{quote(config)}", '--strict-mcp-config',
                  "--append-system-prompt-file #{quote(File.join(__dir__, 'prompt.md'))}",
                  "--allowedTools #{tools.join(',')}", "--disallowedTools #{BLOCKED.join(',')}",
                  '--permission-mode acceptEdits', '--permission-prompt-tool mcp__sketchup__approve']
          args << "--plugin-dir #{quote(Skills.plugin_dir)}" if Skills.any_on?
          args << "--model #{valid_model(request)}" if valid_model(request)
          args << "--resume #{valid_session(request)}" if valid_session(request)
          args.join(' ')
        end

        def input(request)
          request.prompt
        end

        def translate(event)
          return [] if event['parent_tool_use_id']

          case event['type']
          when 'system' then event['subtype'] == 'init' ? [{ session: event['session_id'] }] : []
          when 'stream_event'
            text = event.dig('event', 'delta', 'text')
            text ? [{ delta: text }] : []
          when 'assistant'
            # Câu lỗi do Claude Code tự tạo đã có trong kết quả cuối lượt
            event.dig('message', 'model') == '<synthetic>' ? [] : blocks(event.dig('message', 'content'))
          when 'result' then [event['is_error'] ? { error: event['result'].to_s } : { done: true }]
          else []
          end
        end

        private

        def status(output)
          JSON.parse(output[/\{.*\}/m] || '{}')
        rescue JSON::ParserError
          {}
        end

        def mcp_config(server)
          { 'mcpServers' => { 'sketchup' => {
            'type' => 'http', 'url' => server.url, 'timeout' => 3_600_000,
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

        def models
          [['gemini-helium-medium', 'Gemini Helium'], ['gemini-4-hydrogen-medium', 'Gemini Hydrogen']]
        end

        def command(request)
          write(request, '.agents/mcp_config.json', JSON.generate(mcp_config(request.server)))
          settings = write(request, 'agy.json', JSON.generate(permissions))
          args = ['--input-format stream-json', '--output-format stream-json', "--settings #{quote(settings)}"]
          args << "--model #{valid_model(request)}" if valid_model(request)
          args << "--conversation #{valid_session(request)}" if valid_session(request)
          @answer = ''.dup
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
            [result['status'] == 'SUCCESS' ? { done: true } : { error: (result['error'] || result['status']).to_s }]
          else []
          end
        end

        private

        def mcp_config(server)
          { 'mcpServers' => { 'sketchup' => { 'serverUrl' => server.url, 'headers' => { 'Authorization' => "Bearer #{server.token}" } } } }
        end

        # Chỉ được dùng công cụ SketchUp, không chạy lệnh trên máy
        def permissions
          { 'permissions' => { 'allow' => SKETCHUP_TOOLS.map { |t| "mcp(sketchup/#{t})" }, 'deny' => ['command(*)'] } }
        end

        def step(info)
          case info['step_type']
          when 'agent_response' then answer(info['text_delta'].to_s, info['state'] == 'DONE')
          when 'tool' then info['state'] == 'DONE' ? [] : [{ tool: info['tool_name'].to_s }]
          else []
          end
        end

        # Đoạn cuối có thể là phần còn lại hoặc cả câu trả lời
        def answer(text, last)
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

        def id; 'openai'; end
        def label; 'ChatGPT'; end
        def exe; 'codex'; end
        def site; 'chatgpt.com'; end
        def install_url; 'https://chatgpt.com/codex/install.ps1'; end
        def login_args; 'login'; end
        def status_args; 'login status'; end
        def home_folder; "#{env_text('LOCALAPPDATA')}/Programs/OpenAI/Codex/bin"; end

        def models
          [['', 'ChatGPT']]
        end

        def environment(request)
          { TOKEN_NAME => request.server.token }
        end

        # Chỉ được đọc trên máy, và chỉ nối với đúng cửa sổ SketchUp này
        def command(request)
          names = SKETCHUP_TOOLS.map { |t| "'#{t}'" }.join(',')
          config = { 'url' => "'#{request.server.url}'", 'bearer_token_env_var' => "'#{TOKEN_NAME}'", 'tool_timeout_sec' => 3600,
                     'default_tools_approval_mode' => "'approve'", 'enabled_tools' => "[#{names}]" }
          args = ['exec', '--json', '--sandbox read-only', '--skip-git-repo-check', '--ignore-user-config']
          args += config.map { |key, value| %(-c "mcp_servers.sketchup.#{key}=#{value}") }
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
          when 'item.completed' then item['type'] == 'agent_message' ? [{ text: item['text'].to_s }] : []
          when 'turn.completed' then [{ done: true }]
          when 'turn.failed', 'error' then [{ error: (event.dig('error', 'message') || event['message']).to_s }]
          else []
          end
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
        list.map { |e| { 'label' => e.label, 'models' => e.models.map { |value, name| ["#{e.id}:#{value}", name] } } }
      end
    end
  end
end
