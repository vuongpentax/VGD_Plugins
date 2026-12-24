# encoding: UTF-8
require 'json'

module VGD
  module ClaudeChat
    # Khung chat: nối giao diện, đoạn chat của từng file và Claude Code
    class Chat
      TICK = 0.1
      TOOL_NAMES = {
        'run_ruby' => 'Đang thao tác trong SketchUp', 'model_info' => 'Đang xem model', 'screenshot' => 'Đang chụp khung nhìn',
        'user_image' => 'Đang xem ảnh', 'read_more' => 'Đang xem tiếp kết quả',
        'Read' => 'Đang đọc file', 'Write' => 'Đang ghi file', 'Edit' => 'Đang sửa file',
        'WebSearch' => 'Đang tìm trên mạng', 'reasoning' => 'Đang nghĩ'
      }.freeze

      def initialize
        @questions = {}
        @question_id = 0
        @engine, @model = Engines.parse(Store.settings['model'])
        @setup = Setup.new(@engine) { push_setup }
        load_model_chat
      end

      def show
        return @dialog.bring_to_front if @dialog&.visible?

        @dialog = UI::HtmlDialog.new(dialog_title: 'VGD Claude Chat', preferences_key: 'VGD_ClaudeChat', width: 420,
                                     height: 720, min_width: 320, min_height: 400, style: UI::HtmlDialog::STYLE_DIALOG)
        add_callbacks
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

        case @setup.state
        when 'installing' then "Đang cài #{@engine.label}."
        when 'logging_in' then "Đang chờ đăng nhập #{@engine.label}."
        end
      end

      def switch_model
        return if @path == model_path

        stop
        load_model_chat
        push_state
      end

      def shutdown
        stop
        @setup.shutdown
        @dialog.close if visible?
        @server&.close
        Store.remove_run_dir
      end

      private

      def add_callbacks
        @dialog.add_action_callback('ready') { |_| push_state }
        @dialog.add_action_callback('send') { |_, text, images| start_turn(text.to_s, Array(images)) }
        @dialog.add_action_callback('stop') { |_| stop }
        @dialog.add_action_callback('new_chat') { |_| reset_chat }
        @dialog.add_action_callback('answer') { |_, id, allowed| answer(id.to_i, allowed == true) }
        @dialog.add_action_callback('pick_folder') { |_| pick_folder }
        @dialog.add_action_callback('pick_model') { |_, choice| pick_model(choice.to_s) }
        @dialog.add_action_callback('skills') { |_| push_skills }
        @dialog.add_action_callback('add_skill') { |_| add_skill }
        @dialog.add_action_callback('toggle_skill') { |_, name, on| toggle_skill(name.to_s, on == true) }
        @dialog.add_action_callback('install') { |_| @setup.install }
        @dialog.add_action_callback('login') { |_| @setup.login }
        @dialog.add_action_callback('cancel_setup') { |_| @setup.cancel }
      end

      def model_path
        Sketchup.active_model ? Sketchup.active_model.path : ''
      end

      def load_model_chat
        @path = model_path
        @data = Store.load_chat(@path)
        @data['sessions'] ||= {}
      end

      def work_folder
        [Store.settings['folder'], File.dirname(@path), File.join(ENV['USERPROFILE'].to_s, 'Documents')]
          .compact.find { |f| f != '.' && File.directory?(f) } || Dir.pwd
      end

      def push(event)
        @dialog.execute_script("receive(#{JSON.generate(event)})") if @dialog&.visible?
      end

      def push_state
        push('type' => 'state', 'file' => @path.empty? ? 'Model chưa lưu' : File.basename(@path), 'folder' => work_folder,
             'log' => @data['log'], 'model' => "#{@engine.id}:#{@model}", 'models' => Engines.menu, 'running' => !@turn.nil?)
        push_usage
        push_setup
        @questions.each { |id, q| push_question(id, q) }
      end

      def push_setup
        push('type' => 'setup', 'state' => @setup.state, 'account' => @setup.account, 'error' => @setup.error,
             'name' => @engine.label, 'site' => @engine.site)
      end

      # Số token lượt gần nhất do công cụ đang chọn báo; không có số thì khung chat không hiện
      def push_usage
        usage = @data['usage']
        push('type' => 'usage', 'value' => usage && usage['engine'] == @engine.id ? usage : nil)
      end

      def add_log(role, text)
        @data['log'] << { 'role' => role, 'text' => text }
        Store.save_chat(@path, @data)
        push('type' => 'message', 'role' => role, 'text' => text)
      end

      # ---- một lượt chat

      def start_turn(text, images)
        return if @turn || (text.strip.empty? && images.empty?)
        return push_setup unless %w[ready checking].include?(@setup.state)

        follow_save_as
        add_log('user', images.empty? ? text : "#{text}\n[#{images.size} ảnh]".strip)
        folder = work_folder
        # Claude Code lưu cuộc trò chuyện theo thư mục, đổi thư mục thì phải mở cuộc mới
        @data['sessions'].delete('claude') if @data['folder'] != folder
        @data['folder'] = folder
        @server ||= McpServer.new(Tools.new { |title, detail, &done| ask(title, detail, &done) })
        @result = nil
        @stopped = false
        @data.delete('usage')
        push_usage
        request = Engines::Request.new(dir: Store.run_dir, folder: folder, prompt: build_prompt(text, images), model: @model,
                                       session: @data['sessions'][@engine.id], server: @server)
        @turn = Turn.new(@engine, request) { |e| handle_event(e) }
        push('type' => 'running', 'value' => true)
        start_timer
      rescue StandardError => e
        @turn = nil
        add_log('error', "Không gửi được: #{e.message}")
        push('type' => 'running', 'value' => false)
      end

      # Lưu file sang tên mới thì đoạn chat đi theo
      def follow_save_as
        @path = model_path
      end

      def build_prompt(text, images)
        files = images.each_with_index.map { |data, i| save_image(data, i) }
        selected = Sketchup.active_model ? Sketchup.active_model.selection.size : 0
        lines = [text, "\n[SketchUp: file #{@path.empty? ? 'chưa lưu' : @path}, đang chọn #{selected} đối tượng]"]
        files.each { |f| lines << "[Ảnh người dùng gửi, xem bằng công cụ user_image: #{File.basename(f)}]" }
        lines.join("\n")
      end

      def save_image(data, index)
        file = File.join(Store.run_dir, "anh_#{Time.now.to_i}_#{index}.png")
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
        push('type' => 'delta', 'text' => event[:delta]) if event[:delta]
        add_log('assistant', event[:text]) unless event[:text].to_s.strip.empty?
        push('type' => 'activity', 'text' => activity(event[:tool])) if event[:tool]
        if event[:usage]
          @data['usage'] = event[:usage].merge('engine' => @engine.id)
          push_usage
        end
        @result = event if event[:done] || event[:error]
      end

      def activity(tool)
        found = TOOL_NAMES.find { |name, _| tool.end_with?(name) }
        found ? found[1] : "Đang dùng #{tool}"
      end

      def finish_turn
        error = @stopped ? nil : turn_error
        @turn = nil
        @questions.clear
        Store.save_chat(@path, @data)
        add_log('error', error) if error
        push('type' => 'running', 'value' => false)
      end

      def turn_error
        return if @result && @result[:done]

        text = [@result && @result[:error], @turn.error_text].compact.reject(&:empty?).first || "#{@engine.label} dừng giữa chừng, không rõ lý do."
        if text =~ /log ?in|logged|authenticat|401/i
          @setup.check
          return "Chưa đăng nhập #{@engine.label}, hoặc phiên đăng nhập đã hết hạn. Bấm nút Đăng nhập ở đầu khung rồi gửi lại."
        end

        # Cuộc trò chuyện cũ không còn trên máy thì lần gửi sau mở cuộc mới
        @data['sessions'].delete(@engine.id) if text =~ /(conversation|session|thread).{0,60}not found|No conversation found/i
        text[0, 1000]
      end

      def stop
        return unless @turn

        @stopped = true
        @turn.stop
        @questions.keys.each { |id| answer(id, false) }
        @turn = nil
        stop_timer
        add_log('note', 'Đã dừng.')
        push('type' => 'running', 'value' => false)
      end

      def reset_chat
        stop
        @data = Store.new_chat
        Store.save_chat(@path, @data)
        push_state
      end

      def pick_model(choice)
        return push_state if @turn

        before = @engine
        @engine, @model = Engines.parse(choice)
        Store.save_setting('model', "#{@engine.id}:#{@model}")
        return if @engine.id == before.id

        add_log('note', "Chuyển sang #{@engine.label}. #{@engine.label} không thấy phần chat trước với #{before.label}.") unless @data['log'].empty?
        @setup.use(@engine)
        push_usage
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

      def ask(title, detail, &done)
        @question_id += 1
        @questions[@question_id] = { title: title, detail: detail, done: done }
        show unless @dialog&.visible?
        push_question(@question_id, @questions[@question_id])
      end

      def push_question(id, question)
        push('type' => 'question', 'id' => id, 'title' => question[:title], 'detail' => question[:detail])
      end

      def answer(id, allowed)
        question = @questions.delete(id)
        question[:done].call(allowed) if question
      end
    end
  end
end
