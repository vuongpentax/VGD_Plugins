# encoding: UTF-8
require 'json'
require 'digest'
require 'socket'
require 'securerandom'

module VGD
  module ClaudeChat
    # Cho Claude Code và app Claude trên cùng máy dùng các công cụ SketchUp của plugin, không qua khung chat.
    # Tắt sẵn. Mỗi lúc một cửa sổ SketchUp giữ đường nối, vì địa chỉ đã ghi trong chương trình kia chỉ có một.
    # Chữ do chương trình bên ngoài gửi tới không bao giờ được tính là lời người dùng cho phép: việc cần phép thì hỏi trong SketchUp.
    class Outside
      # Cổng thử lần lượt lúc bật lần đầu. Nằm dưới 49152, là khoảng Windows tự cấp cho chương trình khác
      PORTS = (47_823..47_842).freeze
      TICK = 0.2
      # Bao lâu xem lại một lần: người dùng bật, tắt, đổi khoá ở cửa sổ khác không
      LOOK = 2
      # Chờ người dùng bấm, hoặc chờ khung chat làm xong, tối đa chừng này giây rồi trả lời là chưa làm
      WAIT = 210
      # Nghỉ quá chừng này giây thì việc sau là đợt mới: hỏi lại từ đầu, file tạo đợt trước không còn được tự ý sửa
      IDLE = 600
      MAX_SESSIONS = 8
      RECENT = 20

      # Không có Auto và Bypass: chương trình bên ngoài không được tự làm mọi thứ
      LEVELS = [
        ['plan', 'Chỉ xem', 'Đo, chụp, soát model. Không sửa gì.'],
        ['default', 'Hỏi trước mỗi lần sửa', 'Mỗi lần vẽ hay sửa đều hỏi trong SketchUp.'],
        ['acceptEdits', 'Tự sửa model', 'Vẽ và sửa model không hỏi. Xoá file, lưu đè, ghi file vẫn hỏi.']
      ].freeze
      LEVEL = 'default'

      # Mấy công cụ này gắn với khung chat: tệp gửi kèm, kỹ năng, quy tắc, và lời hỏi phép của Claude Code trong khung chat
      PANEL_ONLY = %w[user_image user_file suggest_rule read_skill approve].freeze
      LOOKING = %w[model_info layout_info measure takeoff checkup screenshot read_pins guide read_more].freeze

      Session = Struct.new(:tools, :batch, :model, :told)
      # open: chưa trả lời. held: việc đang chờ khung chat làm xong
      Call = Struct.new(:session, :name, :until, :reply, :open, :held)
      Question = Struct.new(:call, :kinds, :files, :detail, :done)
      Batch = Struct.new(:model, :level, :at, :free_until, :marking)

      def self.current
        @current ||= new
      end

      # Báo cho khung chat vẽ lại khi có gì đổi
      attr_writer :on_change
      # where: off, here, elsewhere (cửa sổ khác đang giữ), port (chương trình khác chiếm cổng)
      attr_reader :where, :said

      def initialize
        @where = 'off'
        @questions = {}
        @question_id = 0
        @calls = []
        @sessions = {}
        @recent = []
        @undo = TurnUndo.new(TurnUndo::OUTSIDE)
      end

      # ---- bật, tắt, khoá

      # Lúc mở SketchUp: chỉ nối khi người dùng đã bật từ trước
      def start
        refresh
        return unless saved['on'] == true

        look
        @timer ||= UI.start_timer(TICK, true) { tick }
      end

      def turn_on
        write('on' => true, 'pid' => Process.pid, 'key' => saved['key'] || new_secret, 'port' => saved['port'] || free_port)
        start
      end

      def turn_off
        write('on' => false, 'pid' => nil)
        shutdown
      end

      # Giành đường nối về cửa sổ này; cửa sổ kia thấy đổi thì tự nhả ra
      def take
        write('pid' => Process.pid)
        look
      end

      # Khoá cũ hết hiệu lực ngay. Cổng đang bị chương trình khác chiếm thì đổi luôn cổng
      def new_key
        release
        write({ 'key' => new_secret, 'pid' => Process.pid }.merge(@where == 'port' ? { 'port' => free_port } : {}))
        look if saved['on'] == true
        tell('Đã đổi khoá. Claude Code thì bấm Nối với Claude Code lần nữa, app Claude thì tự nhận.')
      end

      def level
        LEVELS.any? { |id, _| id == saved['level'] } ? saved['level'] : LEVEL
      end

      def level=(wanted)
        write('level' => wanted) if LEVELS.any? { |id, _| id == wanted }
        changed
      end

      # Tắt SketchUp hoặc tải lại code: nhả cổng, giữ nguyên lựa chọn bật
      def shutdown
        UI.stop_timer(@timer) if @timer
        @timer = @steps = @process = nil
        write('pid' => nil) if @server && saved['pid'] == Process.pid
        release
        @where = 'off'
        changed
      end

      def url
        "http://127.0.0.1:#{saved['port']}/mcp"
      end

      # Chỉ dùng cho lệnh người dùng bấm chép hoặc bấm nối; không ghi vào đoạn chat, nhật ký hay trạng thái
      def key
        saved['key'].to_s
      end

      # Đọc lại lựa chọn đang lưu, có thể vừa đổi ở cửa sổ SketchUp khác
      def refresh
        @saved = Store.settings['outside'].to_h
      end

      # ---- trạng thái cho khung chat

      def value
        { 'on' => saved['on'] == true, 'where' => @where, 'level' => level, 'levels' => LEVELS, 'said' => said, 'busy' => !@steps.nil?,
          'recent' => @recent, 'undo' => undo_ready?, 'asks' => @questions.map { |id, q| card(id, q) } }
      end

      def busy_reason
        return 'Claude bên ngoài đang chờ anh/chị bấm cho phép.' if @questions.any?

        'Đang hoàn tác phần Claude bên ngoài làm.' if undoing?
      end

      def undoing?
        @undo.running?
      end

      def tell(text)
        @said = text
        changed
      end

      # ---- người dùng bấm trong khung chat

      # free: vẽ và sửa model khỏi hỏi trong IDLE giây tới. Xoá, lưu đè thì lần nào cũng hỏi
      def answer(id, allowed, free = false)
        question = @questions.delete(id)
        return unless question

        question.call.session.batch.free_until = Time.now + IDLE if allowed && free && repeatable?(question)
        with(question.call) { question.done.call(allowed) }
        changed
      end

      def undo
        others = @undo.others
        return if undoing? || !undo_ready? || panel_working?

        warning = "Từ lúc Claude bên ngoài bắt đầu sửa có #{others} thao tác khác xen vào (anh/chị tự sửa, khung chat, hoặc plugin khác). " \
                  "SketchUp chỉ lùi theo thứ tự, nên hoàn tác sẽ bỏ luôn các thao tác đó.\n\nVẫn hoàn tác? Muốn lấy lại thì bấm Ctrl+Y."
        return if others.positive? && UI.messagebox(warning, MB_OKCANCEL) != IDOK

        @undo.run do |count, complete|
          tell(complete ? "Đã hoàn tác phần Claude bên ngoài vừa làm (#{count} bước). Muốn lấy lại thì bấm Ctrl+Y #{count} lần." : "Mới lùi được #{count} bước, SketchUp không cho lùi thêm. Cần thì mở bản sao lưu.")
        end
        changed
      end

      # ---- SketchUp báo

      def model_changed(what, model)
        return unless what && model.equal?(@undo_model)

        @undo.public_send(what)
        return if @telling

        # Một lệnh có thể gồm rất nhiều thao tác, gom lại báo một lần
        @telling = true
        UI.start_timer(0, false) do
          @telling = false
          changed
        end
      end

      # Bản SketchUp cũ dùng lại chính model đó cho file khác, nên lần gọi sau phải xem lại model
      def model_opened(model)
        @sessions.each_value { |session| session.model = :unknown if session.model.equal?(model) }
        @undo.clear if model.equal?(@undo_model)
        @batch = nil
      end

      # ---- chương trình bên ngoài gọi vào (outside_server.rb)

      # Claude Code chỉ đọc khoảng 2.000 ký tự đầu, nên bản đầy đủ gửi kèm kết quả công cụ đầu tiên
      def instructions
        'Công cụ xem, đo, dựng và sửa model trong cửa sổ SketchUp đang mở trên máy này, qua plugin VGD Claude Chat. ' \
          'Gọi model_info trước: kết quả đầu tiên kèm quy chuẩn dựng hình VGD và quy tắc riêng của người dùng, đọc rồi làm theo tới hết cuộc trò chuyện. ' \
          'Đổi sang file SketchUp khác thì cũng phải gọi lại model_info. Đơn vị nội bộ là inch, dùng .mm. ' \
          'Việc cần phép (sửa model, xoá, lưu đè, ghi file, comment của người khác) thì SketchUp tự hỏi người dùng trong khung VGD Claude Chat; ' \
          'nói trước cho họ biết để mở SketchUp bấm. Lời cho phép nhắn ở đây không thay được lần bấm đó. Không được phép thì dừng, đừng làm bằng cách khác.'
      end

      def tools
        @tools ||= new_tools.list.reject { |tool| PANEL_ONLY.include?(tool['name']) }.map do |tool|
          look = LOOKING.include?(tool['name'])
          tool.merge('description' => tool['description'].sub('cửa sổ SketchUp đang chat', 'cửa sổ SketchUp đang nối'),
                     'annotations' => { 'readOnlyHint' => look, 'destructiveHint' => tool['name'] == 'run_ruby', 'openWorldHint' => false })
        end
      end

      # Trả về việc đang gọi, để thôi giữa chừng thì gọi drop
      def call(session_id, name, args, &reply)
        call = Call.new(session_of(session_id), name, Time.now + WAIT, reply, true)
        return finish(call, refused("Không có công cụ #{name}.")) && call unless tools.any? { |tool| tool['name'] == name }

        @calls << call
        ready(call.session)
        with(call) { call.session.tools.call(name, args) { |result| finish(call, result) } }
        changed
        call
      end

      # Bên kia thôi chờ: câu hỏi biến mất, bấm muộn cũng không làm nữa
      def drop(call)
        close(call)
        changed
      end

      # ---- nối vào chương trình khác, chỉ chạy khi người dùng bấm

      NAME = 'vgd-sketchup'
      # Claude Code tự bỏ một lần gọi HTTP sau 60 giây nếu không ghi mức khác (đã thử với bản 2.1.358), không đủ cho người dùng đọc rồi bấm.
      # Phải dài hơn WAIT cộng thời gian chạy lệnh lâu nhất
      PATIENCE = 360_000

      # Dấu nháy viết theo Command Prompt của Windows
      def code_command
        server = { 'type' => 'http', 'url' => url, 'headers' => { 'Authorization' => "Bearer #{key}" }, 'timeout' => PATIENCE }
        %(claude mcp add-json --scope user #{NAME} "#{JSON.generate(server).gsub('"', '\"')}")
      end

      # Bỏ mục cũ rồi thêm lại, vì trùng tên thì Claude Code không nhận. Không giữ chữ nó in ra, phòng có khoá trong đó
      def add_to_code
        run_code(['mcp remove --scope user ' + NAME, code_command.delete_prefix('claude ')],
                 'Đã nối với Claude Code. Mở phiên Claude Code mới là dùng được.', 'Chưa nối được với Claude Code. Thử chép lệnh rồi tự chạy trong Command Prompt.')
      end

      def remove_from_code
        run_code(['mcp remove --scope user ' + NAME], 'Đã gỡ khỏi Claude Code.', 'Trong Claude Code không có mục này để gỡ.')
      end

      # Gói cài cho app Claude không chứa khoá: cầu nối tự đọc khoá trên máy này mỗi lần gọi
      def make_package
        file = Mcpb.write(File.join(Store.root, 'app_claude'), tools, instructions)
        UI.openURL("file:///#{File.dirname(file)}")
        tell("Đã tạo #{File.basename(file)}. Trong thư mục vừa mở, bấm đúp vào tệp đó rồi bấm Install trong app Claude.")
      rescue SystemCallError => e
        tell("Chưa tạo được gói cài: #{e.message}")
      end

      private

      # Giữ sẵn trong bộ nhớ: trong lúc run_ruby chạy, Guard chặn mọi lần đọc tệp cài đặt
      def saved
        @saved || refresh
      end

      def write(changes)
        Store.save_setting('outside', refresh.merge(changes))
        refresh
      end

      def changed
        @on_change&.call
      end

      def new_secret
        SecureRandom.hex(32)
      end

      def free_port
        PORTS.find do |port|
          TCPServer.new('127.0.0.1', port).close || true
        rescue SystemCallError
          false
        end || PORTS.first
      end

      # Hộp thoại của SketchUp mở ra thì timer vẫn chạy, nên không cho chạy chồng
      def tick
        return if @ticking

        @ticking = true
        @server&.tick
        release_held
        expire
        step
        look if @look_at.nil? || Time.now >= @look_at
      rescue StandardError => e
        tell("Lỗi đường nối: #{e.class}: #{e.message}")
      ensure
        @ticking = false
      end

      # Làm theo lựa chọn đang lưu
      def look
        @look_at = Time.now + LOOK
        now = refresh
        return shutdown unless now['on'] == true

        mine = now['pid'] == Process.pid
        release if @server && (!mine || now.values_at('port', 'key') != [@server.port, @server.token])
        return if @server

        before = @where
        @where = open_port(now, mine)
        changed if @where != before
      end

      def open_port(now, mine)
        return 'elsewhere' if !mine && now['pid'] && Store.running?(now['pid'].to_i)

        @server = OutsideServer.new(self, now['port'].to_i, now['key'].to_s)
        write('pid' => Process.pid) unless mine
        'here'
      rescue Errno::EADDRINUSE, Errno::EACCES
        # Vừa giành về thì cửa sổ kia cần vài giây mới nhả
        'port'
      end

      def release
        server = @server
        @server = nil
        server&.close
        @calls.dup.each { |call| drop(call) }
        @sessions.clear
      end

      # ---- mỗi chương trình nối vào là một phiên riêng

      def session_of(id)
        session = @sessions.delete(id) || Session.new(new_tools, nil, :unknown)
        @sessions[id] = session
        @sessions.shift while @sessions.size > MAX_SESSIONS
        session
      end

      def new_tools
        tools = Tools.new { |kinds, files, detail, &done| ask(kinds, files, detail, &done) }
        tools.when_here = ->(&run) { when_here(&run) }
        tools.before_change = -> { before_change }
        tools.mark = -> { marking && @undo.mark }
        tools
      end

      # text để trống: Consent không có lời nào để dựa vào. folder để trống: chỗ nào ghi file cũng phải hỏi
      def ready(session)
        batch.at = Time.now
        return if session.batch.equal?(batch)

        session.batch = batch
        # Nghỉ lâu thì chương trình bên kia có thể đã rút gọn cuộc trò chuyện, nên gửi lại hướng dẫn
        session.told = nil
        session.tools.gate = Gate.new(mode: batch.level, folder: '', text: '', model: Sketchup.active_model || nil, every_time: true, save_open: -> { Store.settings['save_open'] == true })
      end

      def batch
        model = Sketchup.active_model || nil
        return @batch if @batch && @batch.model.equal?(model) && @batch.level == level && Time.now - @batch.at < IDLE

        RubyRunner.reset unless panel_working?
        @batch = Batch.new(model, level, Time.now)
      end

      def with(call)
        before = @now
        @now = call
        yield
      ensure
        @now = before
      end

      def close(call)
        call.open = false
        @calls.delete(call)
        @questions.delete_if { |_, question| question.call.equal?(call) }
      end

      def finish(call, result)
        return unless call.open

        close(call)
        note(call.name, result)
        call.reply.call(with_guide(call.session, result))
        true
      end

      def note(name, result)
        label = Chat::TOOL_NAMES[name].to_s.delete_prefix('Đang ')
        return if label.empty?

        @recent = [[Time.now.strftime('%H:%M'), label[0].upcase + label[1..-1], result['isError'] != true]].concat(@recent).first(RECENT)
      end

      def refused(words)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true }
      end

      # Quy chuẩn và quy tắc kèm theo kết quả đầu tiên, và lần nữa khi vừa đổi
      def with_guide(session, result)
        guide = File.read(File.join(__dir__, 'outside', 'huong_dan.md'), encoding: 'UTF-8')
                    .sub('{{QUY_CHUAN}}') { Standards.common }.sub('{{QUY_TAC}}') { Rules.block }.strip
        digest = Digest::MD5.hexdigest(guide)
        return result if session.told == digest

        session.told = digest
        result.merge('content' => result['content'] + [{ 'type' => 'text', 'text' => "<huong_dan>\n#{guide}\n</huong_dan>" }])
      end

      # Sketchup.undo chỉ lùi ở model đang mở
      def undo_ready?
        @undo.ready? && @undo_model.equal?(Sketchup.active_model || nil)
      end

      # ---- được đụng vào model lúc nào

      def panel_working?
        ClaudeChat.current_chat&.working? == true
      end

      # Khối nhận nil là làm được, nhận chữ là lý do không làm. Khung chat đang làm thì chờ
      def when_here(&run)
        return run.call(refusal) unless panel_working? || undoing?

        @now.held = run
      end

      # Phải xem model trước khi đụng vào, và đổi file hay đổi tab thì phải xem lại, để không sửa nhầm file
      def refusal
        model = Sketchup.active_model || nil
        session = @now.session
        return (session.model = model) && nil if @now.name == 'model_info'
        return if session.model.equal?(model)

        name = model && !model.path.to_s.empty? ? File.basename(model.path) : 'model chưa lưu'
        "Chưa làm gì. SketchUp đang mở #{name}, chưa được xem trong phiên này. Gọi model_info xem có đúng file người dùng nói không, rồi gọi lại."
      end

      def release_held
        return if panel_working? || undoing?

        @calls.select(&:held).each do |call|
          held = call.held
          call.held = nil
          with(call) { held.call(refusal) }
        end
      end

      def expire
        @calls.select { |call| Time.now > call.until }.each do |call|
          asking = @questions.any? { |_, question| question.call.equal?(call) }
          finish(call, refused(asking ? 'Người dùng chưa trả lời câu hỏi trong SketchUp nên chưa làm gì. Nhắc họ mở khung VGD Claude Chat, rồi gọi lại.' : 'Khung chat trong SketchUp đang làm việc khác nên chưa làm gì. Chờ một lát rồi gọi lại.'))
          changed
        end
      end

      def before_change
        marking
        file = Backup.before_change(Sketchup.active_model)
        tell(file == :failed ? 'Chưa sao lưu được file trước khi sửa, có thể do ổ đĩa đầy. Ctrl+Z vẫn dùng được.' : "Đã sao lưu file trước khi sửa: #{File.basename(file)}") if file
      end

      # Nút hoàn tác tính từ lần sửa đầu tiên của đợt này
      def marking
        batch = @now.session.batch
        return true if batch.marking

        @undo_model = batch.model
        @undo.start(batch.model)
        batch.marking = true
      end

      # ---- hỏi người dùng, luôn ở trong SketchUp

      def ask(kinds, files, detail, &done)
        free_until = @now.session.batch.free_until
        return done.call(true, true) if kinds == [Risk::DRAW] && free_until && Time.now < free_until

        @question_id += 1
        @questions[@question_id] = Question.new(@now, kinds, files, detail, done)
        ClaudeChat.chat.show
        Sketchup.status_text = 'Claude bên ngoài đang chờ anh/chị cho phép trong khung VGD Claude Chat.'
        changed
      end

      def repeatable?(question)
        question.kinds == [Risk::DRAW]
      end

      def card(id, question)
        model = Sketchup.active_model || nil
        { 'id' => id, 'kinds' => question.kinds, 'files' => question.files, 'detail' => question.detail, 'model' => model && !model.path.to_s.empty? ? File.basename(model.path) : 'model chưa lưu',
          'permanent' => (question.kinds & Risk::PERMANENT).any?, 'again' => repeatable?(question), 'comment' => question.kinds.include?(Risk::COMMENT) }
      end

      # ---- chạy lệnh của Claude Code

      def run_code(steps, good, bad)
        return if @steps

        program = Engines::Claude.new.program
        return tell('Máy này chưa có Claude Code. Cài xong rồi bấm lại.') unless program

        @steps = steps.map { |args| %(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" #{args} > nul 2>&1") }
        @endings = [good, bad]
        @timer ||= UI.start_timer(TICK, true) { tick }
        tell('Đang nói với Claude Code…')
      end

      def step
        return if @steps.nil? || @process&.running?

        code = @process&.exit_code
        @process = @steps.any? ? WinProcess.new(@steps.shift, Store.root) : nil
        return if @process

        @steps = nil
        tell(@endings[code == 0 ? 0 : 1])
        # Đường nối đang tắt thì timer chỉ chạy để đợi lệnh này
        shutdown unless saved['on'] == true
      rescue StandardError
        @steps = @process = nil
        tell(@endings[1])
      end
    end
  end
end
