# encoding: UTF-8
require 'json'
require 'fileutils'
require 'securerandom'

module VGD
  module AiChat
    # Chỗ SketchUp nhận việc từ bong bóng chung, là khung chat chạy riêng cho cả ba phần mềm (mcp/VGD_AI_Chat_Panel).
    # Bong bóng biết người dùng vừa nhắn gì và đang chọn cấp độ quyền nào. Nó gửi kèm hai thứ đó, ở đây xét bằng đúng Gate và Guard như khung chat riêng
    # trong SketchUp; việc phải hỏi thì trả câu hỏi về cho bong bóng hỏi, người dùng bấm xong mới làm.
    # Tách hẳn đường cho Claude bên ngoài (outside.rb): cổng và khoá mỗi lần mở SketchUp một khác, và chỉ nhận chương trình bong bóng đã cài (peer.rb).
    class Desk
      TICK = 0.1
      # Bao lâu ghi lại một lần cửa sổ này đang mở file nào
      LOOK = 1
      MARK = 'dau_chung'.freeze
      # Để trong _meta của kết quả
      ASKING = 'hoi'.freeze
      MAX_QUESTIONS = 20

      # Một lần gọi đang chờ trả lời
      Job = Struct.new(:name, :reply, :open)
      Question = Struct.new(:job, :done)
      # Một lượt chat trong bong bóng. save: ô "Được lưu file đang mở" đang bật. notes: lời cần ghi vào đoạn chat
      Turn = Struct.new(:id, :gate, :model, :save, :marking)

      def self.current
        @current ||= new
      end

      # Máy này có cài bong bóng chung không
      def self.installed?
        File.file?(Peer.window_program)
      end

      # Bong bóng chưa chạy thì mở, đang chạy thì ẩn hoặc hiện nó
      def self.toggle_bubble
        current.start
        WinProcess.new(%("#{Peer.window_program.tr('/', '\\')}" su), Peer.folder).close
      end

      def initialize
        @undo = TurnUndo.new(MARK)
        @questions = {}
        @notes = []
      end

      attr_reader :port, :key

      def start
        return if @server || !self.class.installed?

        @key = SecureRandom.hex(32)
        @server = DeskServer.new(self, @key)
        @port = @server.port
        @timer = UI.start_timer(TICK, true) { tick }
        show
      rescue SystemCallError
        # Máy không cho mở cổng: bong bóng sẽ báo SketchUp chưa nối được
        shutdown
      end

      def shutdown
        UI.stop_timer(@timer) if @timer
        @server&.close
        @timer = @server = @turn = nil
        @questions.clear
        FileUtils.rm_f(file) if @shown
        @shown = nil
      end

      # Việc đang làm dở mà tải lại code sẽ cắt ngang
      def busy_reason
        return 'Bong bóng chat đang làm trong SketchUp.' if @job&.open
        return 'Đang hoàn tác phần bong bóng chat làm.' if undoing?
      end

      def undoing?
        @undo.running?
      end

      # ---- SketchUp báo

      def model_changed(what, model)
        @undo.public_send(what) if what && model.equal?(@undo_model)
      end

      # Bản SketchUp cũ dùng lại chính model đó cho file khác, nên phải xem lại model
      def model_opened(model)
        @looked = @turn = @snapshot = nil
        @undo.clear if model.equal?(@undo_model)
      end

      # ---- bong bóng gọi vào (DeskServer)

      def tools
        @list ||= new_tools.list.reject { |tool| Outside::PANEL_ONLY.include?(tool['name']) || %w[guide read_experience].include?(tool['name']) }
      end

      # meta: phần _meta bong bóng gửi kèm, có "luot" là lượt chat đang chạy
      def call(session, name, args, meta, &reply)
        job = @job = Job.new(name, reply, true)
        with(job) { name.start_with?('vgd/') ? order(job, name, args) : work(job, session, name, args, meta['luot']) }
        job
      end

      # Bong bóng thôi chờ: không trả lời nữa
      def drop(job)
        job.open = false
      end

      private

      def order(job, name, args)
        case name
        when 'vgd/tra_loi' then answer(job, args)
        when 'vgd/hoan_tac' then undo(job, args['chac'] == true)
        when 'vgd/xong' then turn_over(job, args['so'])
        when 'vgd/goc_nhin', 'vgd/cho' then look(job, name, args)
        else finish(job, refused("Không có việc #{name}."))
        end
      end

      # Người dùng ghi chú lên ảnh khung nhìn trong bong bóng: chỉ xem, không thuộc lượt chat nào
      def look(job, name, args)
        model = Sketchup.active_model || nil
        return send_back(job, refused('SketchUp chưa mở file nào.')) unless model

        found = name == 'vgd/goc_nhin' ? NoteView.take(model) : NoteView.at(model, args['goc'].to_h, args['x'].to_f, args['y'].to_f)
        send_back(job, said('').merge(found.to_h))
      rescue StandardError => e
        send_back(job, refused("Không chụp được khung nhìn SketchUp: #{e.message}"))
      end

      def work(job, session, name, args, info)
        return finish(job, refused("Không có công cụ #{name}.")) unless tools.any? { |tool| tool['name'] == name }
        return finish(job, refused('Thiếu thông tin lượt chat. Đóng rồi mở lại bong bóng chat.')) unless info.is_a?(Hash)

        # Xem model của file khác thì phần còn lại của lượt tính theo file đó
        @turn = nil if name == 'model_info' && @turn && !@turn.model.equal?(Sketchup.active_model || nil)
        begin_turn(session, info)
        problem = refusal(name)
        return finish(job, refused(problem)) if problem

        @tools.call(name, args) { |result| finish(job, result) }
      end

      # ---- lượt chat

      def begin_turn(session, info)
        # Cuộc trò chuyện khác thì bot chưa biết gì về model này
        @looked = nil if @session != session
        @session = session
        return @turn.save = info['luu'] == true if @turn && @turn.id == info['so']

        @questions.clear
        model = Sketchup.active_model || nil
        say_what_changed(model)
        @turn = Turn.new(info['so'], nil, model, info['luu'] == true)
        turn = @turn
        turn.gate = Gate.new(mode: info['cap'].to_s, folder: info['thu_muc'].to_s, text: info['loi'].to_s, model: model, save_open: -> { turn.save }) { |action, path| @notes << Chat.consent_line(action, path) }
        @tools ||= new_tools
        @tools.gate = turn.gate
        RubyRunner.reset
      end

      def new_tools
        Tools.new { |kinds, files, detail, &done| ask(kinds, files, detail, &done) }.tap do |tools|
          tools.when_here = ->(&run) { run.call(refusal(@job.name)) }
          tools.before_change = -> { before_change }
          tools.mark = -> { marking && @undo.mark }
          tools.own_undo = @undo
        end
      end

      # Lượt đã xong ở bong bóng. Nhớ model lúc này, để lượt sau biết người dùng vừa tự sửa gì
      def turn_over(job, number)
        if @turn && @turn.id == number
          @questions.clear
          @snapshot = { model: @turn.model, seen: Changes.snapshot(@turn.model) } if @turn.model&.valid?
          @turn = nil
        end
        finish(job, said(''))
      end

      def say_what_changed(model)
        last = @snapshot
        @snapshot = nil
        return unless last && last[:model].equal?(model)

        @since = Changes.since(@undo, last[:seen], model)
      end

      # Lý do chưa được đụng vào model, nil là được. Phải xem model trước, và đổi file hay đổi tab thì phải xem lại, để không sửa nhầm file
      def refusal(name)
        return 'Chưa làm gì. Khung chat riêng trong SketchUp đang làm việc khác, chờ nó xong rồi gọi lại.' if AiChat.current_chat&.working? || Outside.current.undoing?

        model = Sketchup.active_model || nil
        if name == 'model_info'
          @looked = [model]
          return
        end
        return if @looked && @looked[0].equal?(model) && @turn.model.equal?(model)

        "Chưa làm gì. SketchUp đang mở #{file_name(model)}, chưa được xem trong lượt này. Gọi model_info xem có đúng file người dùng nói không, rồi gọi lại."
      end

      def marking
        return true if @turn.marking

        @undo_model = @turn.model
        @undo.start(@turn.model)
        @turn.marking = true
      end

      def before_change
        marking
        file = Backup.before_change(@turn.model)
        return if file.nil?

        @notes << (file == :failed ? 'Chưa sao lưu được file trước khi sửa, có thể do ổ đĩa đầy. Ctrl+Z vẫn dùng được.' : "Đã sao lưu file trước khi sửa: #{File.basename(file)}")
      end

      # ---- hỏi người dùng, trong bong bóng

      def ask(kinds, files, detail, &done)
        number = SecureRandom.hex(12)
        @questions[number] = Question.new(@job, done)
        @questions.shift while @questions.size > MAX_QUESTIONS
        send_back(@job, 'content' => [], 'isError' => false, '_meta' => { ASKING => { 'so' => number, 'viec' => kinds, 'tep' => files, 'chi_tiet' => detail } })
      end

      # Người dùng vừa bấm trong bong bóng. lai: loại việc này đã được cho phép hết lượt, nên không ai xem nội dung lần này
      def answer(job, args)
        question = @questions.delete(args['so'].to_s)
        return finish(job, refused('Chưa làm gì: câu hỏi đó không còn. Gọi lại từ đầu.')) unless question && @turn

        # Bong bóng thôi chờ lần này thì việc cũ cũng không còn ai nghe
        question.job.reply = ->(result) { send_back(job, result) }
        question.job.open = true
        with(question.job) { args['lai'] == true ? question.done.call(args['duoc'] == true, true) : question.done.call(args['duoc'] == true) }
      end

      # ---- hoàn tác cả lượt, người dùng bấm trong bong bóng

      def undo(job, sure)
        return finish(job, refused('SketchUp không còn gì của lượt vừa rồi để lùi.')) unless @undo.ready? && @undo_model.equal?(Sketchup.active_model || nil)

        others = @undo.others
        return finish(job, said('').merge('_meta' => { 'khac' => others })) if others.positive? && !sure

        @undo.run do |count, complete|
          finish(job, (complete ? said('') : refused("SketchUp mới lùi được #{count} bước. Xem lại model, cần thì mở bản sao lưu.")).merge('_meta' => { 'buoc' => count }))
        end
      end

      # ---- trả lời

      def with(job)
        before = @job
        @job = job
        yield
      ensure
        @job = before || job
      end

      # Kèm tên file, lời cần ghi vào đoạn chat, và còn lùi được không
      def finish(job, result)
        model = Sketchup.active_model || nil
        parts = result['content']
        parts += [{ 'type' => 'text', 'text' => "[#{@since}]" }] if @since && !job.name.start_with?('vgd/')
        parts += [{ 'type' => 'text', 'text' => "SketchUp đang mở: #{file_name(model)}" }] if Tools::ON_MODEL.include?(job.name)
        @since = nil unless job.name.start_with?('vgd/')
        send_back(job, result.merge('content' => parts, '_meta' => { 'hoan_tac' => @turn&.marking == true && @undo.ready?, 'ghi' => @notes }.merge(result['_meta'].to_h)))
        @notes = []
      end

      def send_back(job, result)
        return unless job.open

        job.open = false
        job.reply.call(result)
      end

      def said(words)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => false }
      end

      def refused(words)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true }
      end

      def file_name(model)
        model && !model.path.to_s.empty? ? File.basename(model.path) : 'model chưa lưu'
      end

      # ---- cho bong bóng biết cửa sổ này đang mở file nào

      def tick
        return if @ticking

        @ticking = true
        @server&.tick
        show if @look_at.nil? || Time.now >= @look_at
      rescue SystemCallError, IOError
        # Tệp đang được đọc, nhịp sau ghi lại
        nil
      ensure
        @ticking = false
      end

      def show
        @look_at = Time.now + LOOK
        model = Sketchup.active_model || nil
        now = { 'port' => @port, 'key' => @key, 'tep' => Windows.path(model), 'chua_luu' => !model.nil? && model.modified?, 'chon' => model ? model.selection.size : 0 }
        return if now == @shown

        FileUtils.mkdir_p(File.dirname(file))
        Store.write_json(file, now)
        @shown = now
      end

      def file
        File.join(Store.root, Links::KEYS, "#{Process.pid}.json")
      end
    end

    # Cổng của Desk: cùng cách nói chuyện với cổng cho Claude bên ngoài, thêm bước xét đúng chương trình bong bóng
    class DeskServer < OutsideServer
      def initialize(desk, key)
        super(desk, 0, key)
        @port = @server.addr[1]
      end

      private

      def handle_request(socket, *rest)
        return respond(socket, 403) unless Peer.panel?(socket, @port)

        super
      end

      # Việc riêng của bong bóng đi như một lần gọi công cụ, tên bắt đầu bằng vgd/
      def handle_message(socket, message)
        return super unless message['method'].to_s.start_with?('vgd/')

        call_tool(socket, message.merge('params' => { 'name' => message['method'], 'arguments' => message['params'] }))
      end

      def file_of(params)
        hash(params['_meta'])
      end
    end
  end
end
