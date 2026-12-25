# encoding: UTF-8
require 'json'
require 'securerandom'

module VGD
  module ClaudeChat
    # main.rb không nạp lại khi Tải lại code, nên bản có thêm file mới thì phải mở lại SketchUp
    raise 'Bản này có thêm file mới, đóng rồi mở lại SketchUp để dùng.' unless const_defined?(:Voice, false)

    # Khung chat: nối giao diện, đoạn chat của từng file và Claude Code
    class Chat
      TICK = 0.1
      TOOL_NAMES = {
        'run_ruby' => 'Đang thao tác trong SketchUp', 'build' => 'Đang dựng hình', 'measure' => 'Đang đo và kiểm khối', 'model_info' => 'Đang xem model', 'screenshot' => 'Đang chụp khung nhìn',
        'user_image' => 'Đang xem ảnh', 'read_pins' => 'Đang đọc comment', 'reply_pin' => 'Đang trả lời comment', 'guide' => 'Đang xem hướng dẫn', 'read_more' => 'Đang xem tiếp kết quả',
        'Read' => 'Đang đọc file', 'Write' => 'Đang ghi file', 'Edit' => 'Đang sửa file',
        'WebSearch' => 'Đang tìm trên mạng', 'reasoning' => 'Đang nghĩ'
      }.freeze

      # Khi cuộc trò chuyện cũ không còn: gửi kèm chừng này tin gần nhất, mỗi tin cắt ở chừng này chữ
      RECAP_MESSAGES = 12
      RECAP_LENGTH = 600
      IMAGE_ENDINGS = { 'image/jpeg' => 'jpg', 'image/gif' => 'gif', 'image/webp' => 'webp' }.freeze
      GO = 'Làm theo kế hoạch trên.'
      LOST_SESSION = /(conversation|session|thread).{0,60}not found|No conversation found/i.freeze
      # [dấu hiệu trong câu lỗi của hãng, câu báo cho người dùng]. Xét từ trên xuống, %s là tên hãng
      ERRORS = [
        [/prompt is too long|context (?:length|window|limit)|too many tokens/i, 'Đoạn chat đã quá dài. Bấm Chat mới rồi gửi lại.'],
        [/\blimit(?:ed)?\b|rate.?limit|quota|credit balance|\b429\b|hạn mức/i, 'Tài khoản %s đã chạm giới hạn sử dụng. Chờ tới giờ mở lại, hoặc chọn model khác ở góc dưới.'],
        [%r{/login|not logged in|log ?in (?:again|required)|please (?:log|sign) in|authenticat|unauthori[sz]ed|api key|oauth|\b401\b}i,
         'Chưa đăng nhập %s, hoặc phiên đăng nhập đã hết hạn. Bấm nút Đăng nhập ở đầu khung rồi gửi lại.'],
        [/selected model|model.{0,40}(?:not exist|not found|not available|not supported)/i, 'Tài khoản %s không dùng được model đang chọn. Chọn model khác ở góc dưới rồi gửi lại.'],
        [/overloaded|\b(?:500|502|503|529)\b/i, 'Máy chủ %s đang quá tải. Chờ vài phút rồi gửi lại.'],
        [/unable to connect|connection (?:error|refused|reset|closed)|fetch failed|network|timed? ?out|getaddrinfo|E(?:CONN\w+|NOTFOUND|TIMEDOUT|AI_AGAIN)/i,
         'Không kết nối được tới %s. Kiểm tra mạng rồi gửi lại.']
      ].freeze
      SIGN_IN = ERRORS[2][1]

      def initialize
        @questions = {}
        @allowed = []
        @question_id = 0
        @draft = { 'text' => '', 'images' => [], 'spoken' => false }
        @undo = TurnUndo.new
        Store.remove_old_runs
        @engine, @model = Engines.parse(Store.settings['model'])
        @setup = Setup.new(@engine) { push_setup }
        @limits = Limits.new { push_limits }
        @pins = PinPanel.new(->(event) { push(event) }, -> { @dialog.bring_to_front if visible? })
        load_model_chat
      end

      def show
        return @dialog.bring_to_front if @dialog&.visible?

        @dialog = UI::HtmlDialog.new(dialog_title: 'VGD Claude Chat', preferences_key: 'VGD_ClaudeChat', width: 420,
                                     height: 720, min_width: 320, min_height: 400, style: UI::HtmlDialog::STYLE_DIALOG)
        add_callbacks
        @dialog.set_on_closed { panel_closed }
        @dialog.set_file(File.join(__dir__, 'ui', 'index.html'))
        @dialog.show
        @setup.check
      end

      def toggle
        visible? ? @dialog.close : show
      end

      def visible?
        !@dialog.nil? && @dialog.visible?
      end

      # Việc đang làm dở mà tải lại code sẽ cắt ngang; nil là đang rảnh
      def busy_reason
        return 'Đang trả lời trong khung chat.' if @turn
        return 'Đang hoàn tác.' if @undo.running?

        case @setup.state
        when 'installing' then "Đang cài #{@engine.label}."
        when 'logging_in' then "Đang chờ đăng nhập #{@engine.label}."
        end
      end

      # fresh: vừa tạo file mới, nên mở đoạn chat trống dù hai file đều chưa có tên
      def switch_model(fresh = false)
        @pins.close
        return if !fresh && @path == model_path

        stop
        @undo.clear
        @seen = nil
        load_model_chat
        @plan = false
        push_state
      end

      # Thao tác của người dùng, của bot, Undo, Redo đều báo về đây: gom lại, vẽ lại danh sách một lần
      def model_changed(what)
        @undo.public_send(what) if what
        return if @change_waiting || !visible?

        @change_waiting = true
        UI.start_timer(0, false) do
          @change_waiting = false
          @pins.push_state
          push_undo
        end
      end

      # File vừa được lưu lần đầu hoặc sang tên mới: đoạn chat đi theo ngay, không chờ tin nhắn sau
      def model_saved
        return if @path == model_path

        @path = model_path
        Store.save_chat(@path, @data)
        push('type' => 'file', 'file' => file_name, 'folder' => work_folder)
      end

      def shutdown
        stop
        @setup.shutdown
        @limits.shutdown
        @pins.close
        @dialog.close if visible?
        @server&.close
        Store.remove_run_dir
      end

      private

      def add_callbacks
        @dialog.add_action_callback('ready') { |_| push_state }
        @dialog.add_action_callback('send') { |_, text, images, spoken| send_message(text.to_s, Array(images), spoken == true) }
        @dialog.add_action_callback('draft') { |_, text, images, spoken| @draft = { 'text' => text.to_s, 'images' => Array(images), 'spoken' => spoken == true } }
        @dialog.add_action_callback('voice') { |_, agreed| open_voice(agreed == true) }
        @dialog.add_action_callback('pick_mode') { |_, mode| pick_mode(mode.to_s) }
        @dialog.add_action_callback('go') { |_, mode| go(mode.to_s) }
        @dialog.add_action_callback('stop') { |_| stop }
        @dialog.add_action_callback('new_chat') { |_| reset_chat }
        @dialog.add_action_callback('answer') { |_, id, allowed, again| answer(id.to_i, allowed == true, again == true) }
        @dialog.add_action_callback('open_old') { |_, index| open_old(index.to_i) }
        @dialog.add_action_callback('delete_old') { |_, index| delete_old(index.to_i) }
        @dialog.add_action_callback('pick_folder') { |_| pick_folder }
        @dialog.add_action_callback('pick_model') { |_, choice| pick_model(choice.to_s) }
        @dialog.add_action_callback('skills') { |_| push_skills }
        @dialog.add_action_callback('add_skill') { |_| add_skill }
        @dialog.add_action_callback('toggle_skill') { |_, name, on| toggle_skill(name.to_s, on == true) }
        @dialog.add_action_callback('install') { |_| @setup.install }
        @dialog.add_action_callback('login') { |_| log_in }
        @dialog.add_action_callback('cancel_setup') { |_| @setup.cancel }
        @dialog.add_action_callback('undo_turn') { |_| undo_turn }
        @dialog.add_action_callback('open_backups') { |_| open_backups }
        @dialog.add_action_callback('read_limits') { |_| @limits.read(@engine) }
        @dialog.add_action_callback('open_limits') { |_| UI.openURL(@engine.limits_page) }
        @dialog.add_action_callback('open_link') { |_, address| open_link(address.to_s) }
        @pins.add_callbacks(@dialog)
      end

      def model_path
        Sketchup.active_model ? Sketchup.active_model.path : ''
      end

      def load_model_chat
        @path = model_path
        @data = Store.load_chat(@path)
        @data['id'] ||= SecureRandom.hex(6)
        @data['sessions'] ||= {}
        @data['old'] ||= []
      end

      def file_name
        @path.empty? ? 'Model chưa lưu' : File.basename(@path)
      end

      def work_folder
        [Store.settings['folder'], File.dirname(@path), File.join(ENV['USERPROFILE'].to_s, 'Documents')]
          .compact.find { |f| f != '.' && File.directory?(f) } || Dir.pwd
      end

      def push(event)
        @dialog.execute_script("receive(#{JSON.generate(event)})") if @dialog&.visible?
      end

      def push_state
        push('type' => 'state', 'file' => file_name, 'folder' => work_folder,
             'log' => @data['log'], 'old' => @data['old'].map { |chat| old_title(chat) }, 'model' => "#{@engine.id}:#{@model}", 'models' => Engines.menu, 'running' => !@turn.nil?, 'draft' => @draft)
        push_clock
        push_mode
        push_usage
        push_limits
        push_setup
        @pins.push_state
        push_undo
        @questions.each { |id, q| push_question(id, q) }
      end

      def push_mode
        push('type' => 'mode', 'value' => mode, 'modes' => Gate::MODES, 'planned' => @planned == true && @turn.nil?)
      end

      # Nút dưới câu trả lời: hoàn tác cả lượt, mở chỗ để bản sao lưu
      def push_undo
        push('type' => 'undo', 'ready' => @turn.nil? && @undo.ready?, 'backup' => Backup.any?(@path))
      end

      def push_setup
        push('type' => 'setup', 'state' => @setup.state, 'busy' => %w[installing logging_in].include?(@setup.state), 'account' => @setup.account, 'error' => @setup.error,
             'name' => @engine.label, 'site' => @engine.site)
      end

      # Thời gian và số token của lượt gần nhất với công cụ đang chọn; token chỉ có khi công cụ báo
      def push_usage
        usage = @data['usage']
        push('type' => 'usage', 'value' => usage && usage['engine'] == @engine.id ? usage : nil)
      end

      # Khung chat tự đếm tiếp từ số giây này; ticking: false là đang chờ người dùng bấm
      def push_clock
        push('type' => 'clock', 'seconds' => @meter.times['work'], 'ticking' => !@meter.waiting?) if @turn
      end

      # Có thể đăng nhập tài khoản khác, nên hạn mức cũ không còn đúng
      def log_in
        @limits.forget(@engine)
        @setup.login
      end

      def push_limits
        push({ 'type' => 'limits' }.merge(@limits.value(@engine)))
      end

      def add_log(role, text)
        @data['log'] << { 'role' => role, 'text' => text }
        Store.save_chat(@path, @data)
        push('type' => 'message', 'role' => role, 'text' => text)
      end

      # ---- cấp độ quyền, nhớ theo thư mục dự án như app Claude; riêng Plan chỉ giữ trong đoạn chat đang mở

      def mode
        return 'plan' if @plan

        settings = Store.settings
        saved = (settings['modes'] || {})[work_folder.downcase]
        return Gate::DEFAULT unless Gate::MODES.any? { |id, _| id == saved } && saved != 'plan'

        saved == 'bypassPermissions' && settings['allow_bypass'] != true ? Gate::DEFAULT : saved
      end

      def pick_mode(wanted)
        return push_mode if @turn || Gate::MODES.none? { |id, _| id == wanted }
        return push_mode if wanted == 'bypassPermissions' && !bypass_allowed?

        @plan = wanted == 'plan'
        @planned = false
        Store.save_setting('modes', (Store.settings['modes'] || {}).merge(work_folder.downcase => wanted)) unless @plan
        push_mode
      end

      # App Claude bắt bật riêng một công tắc trước khi dùng cấp này; ở đây là một lần xác nhận
      def bypass_allowed?
        return true if Store.settings['allow_bypass'] == true

        warning = "Bật Bypass permissions?\n\nBot sẽ tự sửa model, ghi file mới và chạy chương trình trên máy mà không hỏi. " \
                  "Chỉ nên dùng với bản nháp.\n\nLuật cứng vẫn giữ: xoá file, lưu đè, đóng model chưa lưu thì vẫn hỏi."
        return false unless UI.messagebox(warning, MB_OKCANCEL) == IDOK

        Store.save_setting('allow_bypass', true)
        true
      end

      # Bấm nút dưới kế hoạch: đổi cấp độ rồi làm
      def go(wanted)
        return if @turn || !%w[default acceptEdits].include?(wanted)

        pick_mode(wanted)
        start_turn(GO, [])
      end

      # Lần đầu phải đồng ý, vì Windows gửi âm thanh tới Microsoft
      def open_voice(agreed)
        Store.save_setting('voice', true) if agreed
        push({ 'type' => 'voice' }.merge(Voice.start(Store.settings['voice'] == true)))
      end

      # ---- một lượt chat

      def send_message(text, images, spoken)
        @draft = { 'text' => '', 'images' => [], 'spoken' => false }
        start_turn(text, images, spoken)
      end

      # spoken: tin có chữ nhập bằng giọng nói
      def start_turn(text, images, spoken = false)
        return if busy_reason_for_turn? || (text.strip.empty? && images.empty?)
        return push_setup unless %w[ready checking].include?(@setup.state)

        @path = model_path
        @planned = false
        push_mode
        add_log('user', images.empty? ? text : "#{text}\n[#{images.size} ảnh]".strip)
        @message = build_prompt(text, images, spoken)
        @undo.start(Sketchup.active_model)
        push_undo
        @retried = false
        @meter = Meter.new
        # Giọng nói có thể nghe sai tên file, nên tin có chữ nói không bao giờ được tính là lời cho phép xoá, lưu đè
        @gate = Gate.new(mode: mode, folder: work_folder, text: spoken ? '' : text) { |action, file| add_log('note', "#{ON_REQUEST[action]} #{file} theo tin nhắn vừa gửi.") }
        RubyRunner.reset
        run_turn(@message)
      rescue StandardError => e
        @turn = nil
        add_log('error', "Không gửi được: #{e.message}")
        push('type' => 'running', 'value' => false)
      end

      ON_REQUEST = { delete: 'Xoá', rename: 'Đổi tên', overwrite: 'Lưu đè' }.freeze

      def run_turn(prompt)
        folder = work_folder
        @tools ||= Tools.new { |kinds, files, detail, &done| ask(kinds, files, detail, &done) }
        @tools.gate = @gate
        @tools.mark = -> { @undo.mark }
        @tools.before_change = -> { back_up }
        @tools.on_plan = ->(plan) { add_log('assistant', plan) unless plan.strip.empty? }
        @server ? @server.renew : @server = McpServer.new(@tools)
        @result = nil
        @stopped = false
        @partial = ''.dup
        @retrying = false
        @allowed = []
        @data.delete('usage')
        push_usage
        session = @data['sessions'][@engine.id]
        # Lượt bị dừng hoặc hỏng thì không có số cộng dồn, lượt sau không trừ được nên bỏ trống
        @before = session ? @data.delete('totals') : {}
        request = Engines::Request.new(dir: Store.run_dir, folder: folder, prompt: prompt, model: @model,
                                       session: session, server: @server, mode: @gate.mode)
        @turn = Turn.new(@engine, request) { |e| handle_event(e) }
        push('type' => 'running', 'value' => true)
        push_clock
        start_timer
      end

      def build_prompt(text, images, spoken)
        files = images.each_with_index.map { |data, i| save_image(data, i) }
        selected = Sketchup.active_model ? Sketchup.active_model.selection.size : 0
        waiting = Pins.current&.open.to_a.size
        lines = [text, "\n[SketchUp: file #{@path.empty? ? 'chưa lưu' : @path}, #{opened_group}đang chọn #{selected} đối tượng#{", #{waiting} comment chưa xong" if waiting.positive?}. Cấp độ quyền: #{mode_line}]"]
        since = since_last_turn
        lines << "[#{since}]" if since
        lines << '[Tin này có phần nhập bằng giọng nói, tên và số có thể nghe sai. Chỗ nào vô lý thì hỏi lại, đừng đoán]' if spoken
        files.each { |f| lines << "[Ảnh người dùng gửi, xem bằng công cụ user_image: #{File.basename(f)}]" }
        lines.join("\n")
      end

      def opened_group
        path = Sketchup.active_model&.active_path.to_a
        path.empty? ? '' : "đang mở để sửa nhóm #{Pins.names(path).join(' > ')} (id #{path.map(&:persistent_id).join('.')}), "
      end

      # Người dùng làm gì với model từ lúc bot trả lời xong: tự sửa tay, hay lùi phần bot vừa làm
      def since_last_turn
        case @undo.outcome
        when :gone then 'Người dùng đã hoàn tác hết phần bot sửa ở lượt trước'
        when :part then 'Người dùng đã hoàn tác một phần những gì bot sửa ở lượt trước, xem lại model trước khi làm tiếp'
        else
          changes = @seen && Changes.between(@seen, Changes.snapshot(Sketchup.active_model))
          "Người dùng vừa tự sửa: #{changes}" if changes
        end
      end

      def mode_line
        _, name, about = Gate::MODES.find { |id, _| id == mode }
        "#{name}. #{about}"
      end

      # Công cụ của hãng không còn giữ cuộc trò chuyện cũ: mở cuộc mới, kèm vài tin gần nhất, rồi gửi lại
      def retry_without_session
        @retried = true
        @turn = nil
        @data['sessions'].delete(@engine.id)
        recap = recap_text
        add_log('note', "#{@engine.label} không còn giữ cuộc trò chuyện cũ. Đã mở cuộc mới#{' và gửi kèm vài tin gần nhất' unless recap.empty?}.")
        run_turn(recap + @message)
      end

      def recap_text
        lines = @data['log'].select { |m| %w[user assistant].include?(m['role']) }[0...-1].last(RECAP_MESSAGES)
                            .map { |m| "#{m['role'] == 'user' ? 'Người dùng' : 'Bot'}: #{m['text'][0, RECAP_LENGTH]}" }
        lines.empty? ? '' : "<chat_truoc>\nCác tin gần nhất trong khung chat, để nối tiếp:\n#{lines.join("\n")}\n</chat_truoc>\n\n"
      end

      def save_image(data, index)
        ending = IMAGE_ENDINGS.fetch(data.to_s[%r{\Adata:([\w/+.-]+)}, 1], 'png')
        file = File.join(Store.run_dir, "anh_#{Time.now.to_i}_#{index}.#{ending}")
        File.binwrite(file, data.to_s.split(',', 2).last.unpack1('m'))
        file
      end

      def start_timer
        @timer ||= UI.start_timer(TICK, true) { tick }
      end

      # Hộp thoại của SketchUp có thể làm timer chạy lồng nhau, nên chặn lại
      def tick
        return if @ticking

        @ticking = true
        @server.tick
        finish_turn if @turn&.finished?
        stop_timer unless @turn
      rescue StandardError => e
        @turn&.stop
        @turn = nil
        @questions.clear
        add_log('error', "Lỗi khung chat: #{e.message}")
        push('type' => 'running', 'value' => false)
        stop_timer
      ensure
        @ticking = false
      end

      def stop_timer
        UI.stop_timer(@timer) if @timer
        @timer = nil
      end

      def handle_event(event)
        @data['sessions'][@engine.id] = event[:session] if event[:session]
        push_activity(retry_text(*event[:retry])) if event[:retry]
        # Nối lại được rồi thì bỏ dòng báo mất kết nối
        push_activity('Đang nghĩ') if @retrying && (event[:delta] || event[:text] || event[:tool])
        @retrying = !event[:retry].nil? || (@retrying && !(event[:delta] || event[:text] || event[:tool]))
        if event[:delta]
          @partial << event[:delta]
          push('type' => 'delta', 'text' => event[:delta])
        end
        add_answer(event[:text]) if event[:text]
        push_activity(activity(event[:tool])) if event[:tool]
        note_usage(event[:usage]) if event[:usage]
        if event[:totals]
          @data['totals'] = event[:totals]
          note_usage(Meter.of_turn(@before, event[:totals]))
        end
        @limits.keep(@engine, event[:limits]) if event[:limits]
        @result = event if event[:done] || event[:error]
      end

      def note_usage(numbers)
        @data['usage'] = (@data['usage'] || {}).merge(numbers.to_h).merge('engine' => @engine.id)
        push_usage
      end

      def add_answer(text)
        @partial = ''.dup
        add_log('assistant', text) unless text.strip.empty?
      end

      def push_activity(text)
        push('type' => 'activity', 'text' => text)
      end

      def retry_text(attempt, total, status)
        reason = case status.to_i
                 when 0 then "Mất kết nối tới #{@engine.label}"
                 when 429 then "#{@engine.label} đang giới hạn tốc độ"
                 when 401, 403 then "#{@engine.label} chưa nhận đăng nhập"
                 else "Máy chủ #{@engine.label} đang bận"
                 end
        "#{reason}, đang thử lại lần #{attempt}/#{total}"
      end

      def activity(tool)
        found = TOOL_NAMES.find { |name, _| tool.end_with?(name) }
        found ? found[1] : "Đang dùng #{tool}"
      end

      def finish_turn
        text = @result && @result[:done] ? nil : error_source
        return retry_without_session if text =~ LOST_SESSION && !@retried && @data['sessions'][@engine.id]

        @turn.remove_files
        @turn = nil
        note_usage(@meter.times)
        turn_over
        @questions.clear
        add_answer(@partial)
        Store.save_chat(@path, @data)
        add_log('error', explain(text)) if text
        push('type' => 'running', 'value' => false)
        @planned = @gate.plan? && text.nil?
        push_mode
        Sketchup.status_text = 'VGD Claude Chat: đã xong, mở khung chat để xem.' unless visible?
        @limits.read_after_turn(@engine)
      end

      def error_source
        [@result && @result[:error], @turn.error_text].compact.reject(&:empty?).first ||
          "#{@engine.label} dừng giữa chừng, không rõ lý do."
      end

      # Câu dễ hiểu trước, câu gốc của hãng để trong ngoặc
      def explain(text)
        _, message = ERRORS.find { |pattern, _| text =~ pattern }
        return text[0, 1000] unless message

        @setup.check if message == SIGN_IN
        "#{format(message, @engine.label)}\n(#{text[0, 300]})"
      end

      def stop
        return unless @turn

        @stopped = true
        @turn.stop
        @questions.keys.each { |id| answer(id, false) }
        @turn = nil
        note_usage(@meter.times)
        turn_over
        stop_timer
        add_answer(@partial)
        add_log('note', 'Đã dừng.')
        push('type' => 'running', 'value' => false)
      end

      def busy_reason_for_turn?
        !@turn.nil? || @undo.running?
      end

      def turn_over
        @seen = Changes.snapshot(Sketchup.active_model)
        push_undo
      end

      # ---- hoàn tác cả lượt, sao lưu, mở link

      def undo_turn
        return if @turn || !@undo.ready?

        others = @undo.others
        warning = "Từ lúc bot bắt đầu sửa có #{others} thao tác khác xen vào (anh/chị tự sửa, hoặc plugin khác). " \
                  "SketchUp chỉ lùi theo thứ tự, nên hoàn tác cả lượt sẽ bỏ luôn các thao tác đó.\n\nVẫn hoàn tác? Muốn lấy lại thì bấm Ctrl+Y."
        return if others.positive? && UI.messagebox(warning, MB_OKCANCEL) != IDOK

        push('type' => 'running', 'value' => true)
        push_activity('Đang hoàn tác')
        @undo.run do |count, complete|
          push('type' => 'running', 'value' => false)
          add_log('note', complete ? "Đã hoàn tác cả lượt vừa rồi (#{count} bước). Muốn lấy lại thì bấm Ctrl+Y #{count} lần." : "Mới lùi được #{count} bước, SketchUp không cho lùi thêm. Xem lại model, cần thì mở bản sao lưu.")
          turn_over
        end
      end

      def back_up
        file = Backup.before_change(Sketchup.active_model)
        return if file.nil?
        return add_log('note', 'Chưa sao lưu được file trước khi sửa, có thể do ổ đĩa đầy. Ctrl+Z vẫn dùng được.') if file == :failed

        add_log('note', "Đã sao lưu file trước khi sửa: #{File.basename(file)}")
        size = Backup.too_big
        add_log('note', "Các bản sao lưu đang chiếm #{(size / 1024.0**3).round(1)} GB. Bấm Mở bản sao lưu để dọn bớt.") if size
      end

      def open_backups
        folder = Backup.folder(@path)
        UI.openURL("file:///#{folder}") if Dir.exist?(folder)
      end

      # Link bot viết chỉ mở bằng trình duyệt, và chỉ nhận địa chỉ web
      def open_link(address)
        UI.openURL(address) if address =~ %r{\Ahttps?://[^\s"<>\\^`{|}]+\z}
      end

      def reset_chat
        stop
        @data = Store.start_over(@data)
        Store.save_chat(@path, @data)
        @plan = @planned = false
        push_state
      end

      # ---- đoạn chat cũ của file này, chỉ hiện khi đoạn đang mở còn trống

      def old_title(chat)
        first = chat['log'].find { |m| m['role'] == 'user' } || chat['log'].first
        { 'at' => chat['at'], 'title' => first['text'][0, 80] }
      end

      def open_old(index)
        chat = @data['old'][index]
        return if @turn || chat.nil?

        rest = @data['old'].reject.with_index { |_, i| i == index }
        @data = Store.start_over(@data.merge('old' => rest)).merge(chat.reject { |k, _| k == 'at' })
        Store.save_chat(@path, @data)
        push_state
      end

      def delete_old(index)
        return unless @data['old'][index]

        @data['old'].delete_at(index)
        Store.save_chat(@path, @data)
        push_state
      end

      def pick_model(choice)
        # Đang cài hoặc đang đăng nhập mà đổi hãng thì việc đó bị cắt ngang
        return push_state if busy_reason

        before = @engine
        @engine, @model = Engines.parse(choice)
        Store.save_setting('model', "#{@engine.id}:#{@model}")
        return if @engine.id == before.id

        add_log('note', "Chuyển sang #{@engine.label}. #{@engine.label} không thấy phần chat trước với #{before.label}.") unless @data['log'].empty?
        @setup.use(@engine)
        push_usage
        push_limits
        push_setup
      end

      def pick_folder
        folder = UI.select_directory(title: 'Chọn thư mục làm việc cho Claude', directory: work_folder)
        return unless folder

        Store.save_setting('folder', folder.tr('\\', '/'))
        push_state
      end

      # ---- kỹ năng

      def push_skills
        push('type' => 'skills', 'list' => Skills.list)
      end

      def add_skill
        file = UI.openpanel('Chọn gói skill', '', 'Gói skill|*.skill;*.zip||')
        return unless file

        package = Skills.open_package(file.tr('\\', '/'))
        Skills.install(package) if confirm_skill?(package)
        push_skills
      rescue StandardError => e
        UI.messagebox("Không thêm được skill.\n#{e.message}")
      end

      def confirm_skill?(package)
        lines = ["Thêm skill \"#{package[:name]}\"?", package[:description][0, 300]]
        lines << 'Skill này có kèm lệnh hoặc script chạy trên máy. Chỉ thêm nếu tin người gửi.' if package[:runs_code]
        lines << 'Đã có skill trùng tên, bản cũ sẽ bị thay.' if Skills.list.any? { |s| s['name'] == package[:name] }
        UI.messagebox(lines.join("\n\n"), MB_OKCANCEL) == IDOK
      end

      def toggle_skill(name, on)
        Skills.toggle(name, on)
      rescue SystemCallError
        UI.messagebox('Skill đang được dùng. Đợi Claude trả lời xong rồi thử lại.')
      ensure
        push_skills
      end

      # ---- hỏi cho phép

      # kinds: các loại việc cần phép (risk.rb), files: tên file nếu biết, detail: nội dung đầy đủ
      def ask(kinds, files, detail, &done)
        return done.call(true) if (kinds - @allowed).empty?

        @question_id += 1
        @questions[@question_id] = { kinds: kinds, files: files, detail: detail, done: done }
        show unless @dialog&.visible?
        @meter.waiting(true)
        push_clock
        push_question(@question_id, @questions[@question_id])
      end

      # Đóng khung trong lúc bot đang chờ trả lời thì nhắc ở thanh trạng thái, vì bot sẽ chờ mãi
      def panel_closed
        @pins.close
        Sketchup.status_text = 'VGD Claude Chat đang chờ anh/chị cho phép. Bấm nút VGD CLD để mở lại khung chat.' if @questions.any?
      end

      def push_question(id, question)
        kinds = question[:kinds]
        push('type' => 'question', 'id' => id, 'title' => "Cho phép #{kinds.join(', ')}?", 'files' => question[:files],
             'detail' => question[:detail], 'permanent' => (kinds & Risk::PERMANENT).any?, 'again' => (kinds - Risk::REPEATABLE).empty?, 'comment' => kinds.include?(Risk::COMMENT))
      end

      # again: các loại việc trong câu hỏi này được phép tới hết lượt
      def answer(id, allowed, again = false)
        question = @questions.delete(id)
        return unless question

        @allowed |= question[:kinds] & Risk::REPEATABLE if allowed && again
        @meter.waiting(@questions.any?)
        push_clock
        question[:done].call(allowed)
      end
    end
  end
end
