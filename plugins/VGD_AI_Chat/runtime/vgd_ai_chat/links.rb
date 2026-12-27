# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Cho bot trong khung chat dùng thêm 3ds Max và AutoCAD trên cùng máy, qua hai phần nối riêng (VGD 3dsMax MCP, VGD AutoCAD MCP).
    # Tắt sẵn, chỉ người dùng bật trong khung chat. Công cụ của hai bên đi qua chung máy chủ của khung chat, nên ba hãng dùng như nhau.
    # Ô hỏi phép vẫn do 3ds Max, AutoCAD tự hiện; khung chat chỉ làm chặt thêm (Tools#linked), không bao giờ nới ra.
    class Links
      TICK = 0.1
      # Bên kia chờ người dùng bấm tối đa 210 giây, cộng thời gian chạy lệnh
      WAIT = 330
      # Lần đầu bật chưa có danh sách công cụ thì đợi tối đa chừng này giây rồi mới gửi tin
      FIRST = 2

      # Một việc đang chờ bên kia trả lời
      Job = Struct.new(:link, :until, :relay, :id, :done)

      # Phần chung: danh sách công cụ, đổi mô tả cho cả ba hãng dùng được
      class Link
        attr_reader :session

        # Phần mềm mà khung chat này đang nằm trong: không cần công tắc, và việc phải hỏi thì khung chat hỏi (Tools#linked)
        def home?
          false
        end

        def folder
          File.join(ENV['LOCALAPPDATA'].to_s.dup.force_encoding('UTF-8').tr('\\', '/'), self.class::FOLDER)
        end

        def tools
          @tools ||= Store.read_json(cache).to_h['tools'].to_a
        end

        def keep(list)
          return if list.empty? || list == tools

          @tools = list
          Store.write_json(cache, 'tools' => list)
        end

        # Tên thêm đầu max_ hoặc cad_, vì hai bên và SketchUp đều có công cụ trùng tên
        def offered
          tools.map do |tool|
            tool.merge('name' => named(tool), 'description' => "[#{label}] #{tool['description']}", 'inputSchema' => plain(tool['inputSchema']))
          end
        end

        def find(name)
          tools.find { |tool| named(tool) == name }
        end

        def named(tool)
          tool['name'].start_with?("#{id}_") ? tool['name'] : "#{id}_#{tool['name']}"
        end

        def sample
          "#{id}_*"
        end

        # Gemini từ chối object không kể ra thuộc tính nào, nên phần đó nhận chữ dạng JSON, tới đây mới đọc ra
        def plain(schema, top = true)
          return schema unless schema.is_a?(Hash)

          inside = schema['properties'].to_h.map { |key, value| [key, plain(value, false)] }.to_h
          if schema['type'] == 'object' && inside.empty?
            return top ? schema.merge('properties' => { 'ly_do' => { 'type' => 'string' } }) : { 'type' => 'string', 'description' => 'Viết dạng JSON {"tên": "giá trị"}' }
          end

          schema = schema.merge('properties' => inside) if schema['type'] == 'object'
          schema['items'] ? schema.merge('items' => plain(schema['items'], false)) : schema
        end

        def original(value, schema)
          case schema && schema['type']
          when 'object'
            return read_object(value) if schema['properties'].to_h.empty?

            value.is_a?(Hash) ? value.map { |key, inner| [key, original(inner, schema['properties'][key])] }.to_h : value
          when 'array' then value.is_a?(Array) ? value.map { |inner| original(inner, schema['items']) } : value
          else value
          end
        end

        private

        def read_object(value)
          value.is_a?(String) ? JSON.parse(value) : value
        rescue JSON::ParserError
          value
        end

        def cache
          File.join(Store.root, "noi_#{id}.json")
        end

        # Tệp của phần nối bên kia: có thể đang ghi dở, hoặc chưa có
        def settings(name)
          found = JSON.parse(File.read(File.join(folder, name), encoding: 'UTF-8'))
          found.is_a?(Hash) ? found : {}
        rescue JSON::ParserError, SystemCallError
          {}
        end
      end

      # 3ds Max: máy chủ HTTP ngay trong 3ds Max, cổng và khoá nằm trong cài đặt của phần nối đó
      class Max < Link
        FOLDER = 'VGD_3dsMax_MCP'
        WORDS = { gone: 'Không nối được với 3ds Max, có thể vừa đóng. Nhờ người dùng mở lại 3ds Max rồi gọi lại.',
                  cut: '3ds Max ngắt giữa chừng nên chưa biết đã làm tới đâu. Gọi max_scene_info xem lại cảnh trước khi làm tiếp.',
                  locked: 'Vừa đổi khoá kết nối của 3ds Max. Chờ vài giây rồi gọi lại.' }.freeze

        def id; 'max'; end
        def label; '3ds Max'; end

        # nil là dùng được
        def problem
          now = own
          return 'chưa cài VGD 3dsMax MCP' unless File.directory?(folder)
          return 'trong 3ds Max, mở bảng VGD 3dsMax MCP (menu VGD) rồi tích "Cho Claude kết nối"' unless now['on'] == true
          # 3ds Max đóng rồi thì cổng đó có thể là của chương trình khác, nên không gửi khoá tới
          return '3ds Max chưa mở' unless now['pid'] && Store.running?(now['pid'].to_i)

          nil
        end

        # Bên đó đang cho tự sửa, không hỏi từng lần
        def free?
          own['level'] == 'acceptEdits'
        end

        def start(job, method, params, session)
          now = own
          job.relay = Relay.new(now['port'].to_i, now['key'].to_s, session, method, params, WORDS)
        end

        def tick(job)
          job.relay.tick
          job.relay.answer
        end

        def drop(job)
          job.relay&.close
        end

        def close; end

        private

        def own
          settings('settings.json')['outside'].to_h
        end
      end

      # AutoCAD: một chương trình riêng nói chuyện qua stdin, stdout, mỗi dòng một tin. Mở khi cần, đóng theo khung chat
      class Cad < Link
        FOLDER = 'VGD_AutoCAD_MCP'
        CUT = 'Phần nối AutoCAD vừa tắt giữa chừng nên chưa biết đã làm tới đâu. Gọi cad_info xem lại bản vẽ trước khi làm tiếp.'

        def id; 'cad'; end
        def label; 'AutoCAD'; end

        def problem
          return 'chưa cài VGD AutoCAD MCP' unless File.file?(program)

          'mở bảng VGD AutoCAD MCP (gõ VGDMCP trong AutoCAD) rồi tích "Cho Claude kết nối"' unless own['on'] == true
        end

        def free?
          own['level'] == 'acceptEdits'
        end

        # Hướng dẫn chỉ gửi một lần mỗi phiên, nên cuộc trò chuyện mới thì mở phiên mới
        def start(job, method, params, session)
          close if @process && (session != @session || !alive?)
          open(session) unless @process
          @last += 1
          job.id = @last
          say('id' => job.id, 'method' => method, 'params' => params)
        end

        def tick(job)
          read
          return @answers.delete(job.id) if @answers.key?(job.id)

          { 'content' => [{ 'type' => 'text', 'text' => CUT }], 'isError' => true } unless alive?
        end

        def drop(job)
          say('method' => 'notifications/cancelled', 'params' => { 'requestId' => job.id }) if @process && job.id
        rescue SystemCallError, IOError
          nil
        end

        # Đóng stdin là chương trình tự thoát, kể cả lúc đang hiện ô hỏi
        def close
          return unless @process

          @process.close
          @out.close
          @process = nil
        end

        # Bài test đặt chương trình khác
        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" mcp > "#{file.tr('/', '\\')}" 2> nul"), Store.run_dir, true)
        end

        private

        def program
          File.join(folder, 'VGD_AutoCAD_MCP.exe')
        end

        def own
          settings('cai_dat.json')
        end

        # Kết quả ghi ra tệp rồi đọc dần, vì Ruby trên Windows không đọc ống được mà không chờ
        def open(session)
          @runs = @runs.to_i + 1
          file = File.join(Store.run_dir, "cad_#{@runs}.txt")
          File.binwrite(file, '')
          @process = launch(file)
          @out = File.open(file, 'rb')
          @rest = ''.b
          @answers = {}
          @last = 0
          @session = session
          say('id' => 0, 'method' => 'initialize', 'params' => { 'protocolVersion' => '2025-06-18', 'capabilities' => {}, 'clientInfo' => { 'name' => 'vgd-ai-chat', 'version' => VERSION } })
          say('method' => 'notifications/initialized')
        end

        def say(message)
          @process.write("#{JSON.generate({ 'jsonrpc' => '2.0' }.merge(message))}\n")
        end

        def read
          @rest << @out.read.to_s.b
          while (line = @rest.slice!(/\A[^\n]*\n/n))
            message = JSON.parse(line.force_encoding('UTF-8'))
            @answers[message['id']] = message['result'] || { 'content' => [{ 'type' => 'text', 'text' => message.dig('error', 'message').to_s }], 'isError' => true } if message['id']
          end
        rescue JSON::ParserError
          nil
        end

        def alive?
          @process.running?
        end
      end

      FOLDERS = [Max::FOLDER, Cad::FOLDER].freeze
      # Chỗ cài khung chat cho 3ds Max, AutoCAD (mcp/VGD_AI_Chat_Panel)
      PROGRAM = 'Programs/VGD_AI_Chat'.freeze
      NAMES = { 'max' => '3ds Max', 'cad' => 'AutoCAD', 'su' => 'SketchUp' }.freeze

      # Chỗ để vé xin phép trong _meta của tin MCP
      TICKET = 've_vgd'.freeze

      # Báo cho khung chat vẽ lại khi có gì đổi
      attr_writer :on_change

      def initialize(all = [Max.new, Cad.new])
        @all = all
        @jobs = []
      end

      # Chỉ khung chat gọi, khi người dùng gạt công tắc
      def turn(id, on)
        link = @all.find { |l| l.id == id }
        return unless link

        Store.save_setting('noi', Store.settings['noi'].to_h.merge(id => on))
        link.close unless on
        refresh
        changed
      end

      def on
        chosen = Store.settings['noi'].to_h
        @all.select { |link| link.home? || chosen[link.id] == true }
      end

      def value
        chosen = on
        @all.reject(&:home?).map { |link| { 'id' => link.id, 'name' => link.label, 'on' => chosen.include?(link), 'problem' => link.problem } }
      end

      # Trước mỗi lượt. session: riêng cho từng cuộc trò chuyện, để bên kia biết lúc nào phải gửi lại hướng dẫn
      def begin_turn(session)
        @session = session
        @ready = on.select { |link| link.problem.nil? }
        refresh
        finish = Time.now + FIRST
        while @ready.any? { |link| link.tools.empty? } && @jobs.any? && Time.now < finish
          sleep(0.02)
          tick
        end
        @offered = @ready.flat_map(&:offered)
      end

      def offered
        @offered.to_a
      end

      # Một dòng gửi kèm tin nhắn, để bot biết phần mềm nào dùng được
      def line
        states = on.reject(&:home?).map { |link| "#{link.label}: #{@ready.to_a.include?(link) && link.tools.any? ? "dùng được, công cụ #{link.sample}" : "chưa dùng được, #{link.problem || 'chưa thấy trả lời'}"}" }
        return if states.empty?

        "[Phần mềm khác trên máy: #{states.join('; ')}. Hướng dẫn của 3ds Max, AutoCAD thì tên công cụ thêm đầu max_ hoặc cad_. Bên đó tự hiện ô hỏi phép, nhắc người dùng qua đó bấm]"
      end

      def find(name)
        link = on.find { |l| l.find(name) }
        link && [link, link.find(name)]
      end

      # ticket: vé mà lần gọi trước trả về, đã được phép (Tools#at_home)
      def call(link, tool, args, ticket = nil, &done)
        problem = link.problem
        return done.call(refused("Chưa làm gì. #{link.label} chưa dùng được: #{problem}. Nhờ người dùng làm bước đó rồi gọi lại.")) if problem

        ask(link, 'tools/call', { 'name' => tool['name'], 'arguments' => link.original(args, tool['inputSchema']) }.merge(ticket ? { '_meta' => { TICKET => ticket } } : {}), &done)
      end

      # Hỏi riêng phần mềm mà khung chat đang nằm trong, ngoài các công cụ của bot
      def ask_home(method, &done)
        home = @all.find(&:home?)
        ask(home, method, {}, &done) if home && home.problem.nil?
      end

      # Người dùng bấm Dừng, hoặc lượt đã xong: bên kia thôi chờ, ô hỏi bên đó tự đóng
      def cancel
        jobs = @jobs
        @jobs = []
        jobs.each { |job| job.link.drop(job) }
        stop_timer
      end

      def shutdown
        cancel
        @all.each(&:close)
      end

      private

      def changed
        @on_change&.call
      end

      # Hỏi lại danh sách công cụ, vì bên kia có thể vừa lên bản mới
      def refresh
        on.select { |link| link.problem.nil? }.each do |link|
          ask(link, 'tools/list', {}) do |result|
            link.keep(result['tools'].to_a.select { |tool| tool['name'].to_s =~ /\A\w{1,40}\z/ && tool['inputSchema'].is_a?(Hash) })
            changed
          end
        end
      end

      def ask(link, method, params, &done)
        job = Job.new(link, Time.now + WAIT, nil, nil, done)
        @jobs << job
        link.start(job, method, params, @session.to_s)
        @timer ||= UI.start_timer(TICK, true) { tick }
        hear(job)
      rescue SystemCallError, IOError, RuntimeError => e
        @jobs.delete(job)
        done.call(refused("Không mở được phần nối #{link.label}: #{e.message}"))
      end

      def tick
        return if @ticking

        @ticking = true
        @jobs.dup.each { |job| hear(job) }
        stop_timer if @jobs.empty?
      ensure
        @ticking = false
      end

      def hear(job)
        answer = job.link.tick(job)
        if answer.nil? && Time.now > job.until
          job.link.drop(job)
          answer = refused("#{job.link.label} làm lâu quá nên đã thôi chờ, có thể việc vẫn đang chạy. Chờ một lát rồi xem lại bên đó.")
        end
        return unless answer && @jobs.delete(job)

        job.done.call(answer)
      end

      def stop_timer
        UI.stop_timer(@timer) if @timer
        @timer = nil
      end

      def refused(words)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true }
      end
    end
  end
end
