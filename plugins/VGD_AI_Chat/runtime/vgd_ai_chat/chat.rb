# encoding: UTF-8
require 'json'
require 'securerandom'

module VGD
  module AiChat
    # main.rb không nạp lại khi Tải lại code, nên bản có thêm file mới thì phải mở lại SketchUp
    raise 'Bản này có thêm file mới, đóng rồi mở lại SketchUp để dùng.' unless const_defined?(:Places, false)

    # Khung chat: nối giao diện, đoạn chat của từng file và Claude Code
    class Chat
      TITLE = 'VGD AI Chat'
      TICK = 0.1
      # Bao lâu xem lại một lần tab nào đang mở. SketchUp có báo khi đổi tab, nhưng tài liệu không hứa là luôn báo
      WATCH = 0.5
      # Bao lâu xem một lần khung chat bên 3ds Max, AutoCAD có nhắn thêm gì không (shared.rb)
      LOOK = 1
      TOOL_NAMES = {
        'run_ruby' => 'Đang thao tác trong SketchUp', 'build' => 'Đang dựng hình', 'modify' => 'Đang sửa món', 'megasu' => 'Đang dùng Megasu', 'megasu_doc' => 'Đang xem cách dùng Megasu', 'undo_last' => 'Đang hoàn tác phần vừa làm', 'layout_info' => 'Đang đọc file LayOut', 'layout_edit' => 'Đang làm file LayOut', 'measure' => 'Đang đo và kiểm khối', 'takeoff' => 'Đang bóc khối lượng', 'checkup' => 'Đang soát model', 'make_scenes' => 'Đang tạo scene', 'model_info' => 'Đang xem model', 'screenshot' => 'Đang chụp khung nhìn',
        'user_image' => 'Đang xem ảnh', 'note_done' => 'Đang đánh dấu ghi chú', 'user_file' => 'Đang đọc tệp', 'suggest_rule' => 'Đang ghi quy tắc', 'suggest_experience' => 'Đang ghi đề xuất kinh nghiệm', 'read_experience' => 'Đang xem kinh nghiệm', 'read_skill' => 'Đang đọc kỹ năng', 'read_pins' => 'Đang đọc comment', 'reply_pin' => 'Đang trả lời comment', 'guide' => 'Đang xem hướng dẫn', 'read_more' => 'Đang xem tiếp kết quả',
        'read_file' => 'Đang xem cách dùng công cụ', 'call_mcp_tool' => 'Đang gọi công cụ',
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
        # Các lệnh của bot đang chờ người dùng quay lại đúng tab
        @held = []
        Store.remove_old_runs
        Store.remove_old_loose
        UI.start_timer(20, false) { SentFiles.clean(Store.every_chat) }
        @engine, @model = engine_for(Store.settings['model'])
        @setup = Setup.new(@engine) { setup_changed }
        @limits = Limits.new { push_limits }
        @models = Models.new { models_changed }
        @links = new_links
        @pins = new_pins
        @dock = new_dock(-> { push_tray }, ->(why = "Không áp được khung chat vào mép cửa sổ #{Shared.name} trên máy này, nên để khung tự do.") { push('type' => 'message', 'role' => 'note', 'text' => why) })
        # @tab: tab đang hiện trong khung chat. @work: tab của lượt đang chạy hoặc lượt vừa xong
        @tabs = [@tab = first_tab]
      end

      def show
        return @dialog.bring_to_front if @dialog&.visible?

        sync

        # Khoá theo tên cũ của plugin, để giữ cỡ cửa sổ người dùng đã kéo
        @dialog = UI::HtmlDialog.new(dialog_title: TITLE, preferences_key: 'VGD_ClaudeChat', width: 420,
                                     height: 720, min_width: 320, min_height: 400, style: UI::HtmlDialog::STYLE_DIALOG)
        add_callbacks
        @dialog.set_on_closed { panel_closed }
        @dialog.set_file(File.join(__dir__, 'ui', 'index.html'))
        @dialog.show
        @dock.open
        watch_tabs
        look_around
        @looker ||= UI.start_timer(LOOK, true) { visible? ? look_around : stop_looking }
        @setup.check
      end

      # Đang thu gọn thì bấm nút là mở ra, chưa phải đóng
      def toggle
        return @dock.fold(false) if visible? && @dock.folded?

        visible? ? @dialog.close : show
      end

      def visible?
        !@dialog.nil? && @dialog.visible?
      end

      # Việc đang làm dở mà tải lại code sẽ cắt ngang; nil là đang rảnh
      def busy_reason
        return 'Đang trả lời trong khung chat.' if @turn
        return 'Đang hoàn tác.' if @tabs.any? { |tab| tab.undo.running? }

        case @setup.state
        when 'installing' then "Đang cài #{@engine.label}."
        when 'logging_in' then "Đang chờ đăng nhập #{@engine.label}."
        end
      end

      # fresh: vừa tạo file mới, nên mở đoạn chat trống dù hai file đều chưa có tên
      def switch_model(fresh = false, model = Sketchup.active_model || nil)
        return model_replaced(fresh, model) if Tab.multi?

        @pins.close
        same = @tab.model.equal?(model)
        if !fresh && @tab.path == (model ? model.path.to_s : '')
          @tab.undo.clear unless same
          return @tab.model = model
        end

        stop
        @tab.undo.clear
        @tabs = [@tab = Tab.new(model, id: @tab.id, draft: @tab.draft)]
        push_state
      end

      # Xem tab nào đang mở. Khác tab đang hiện thì đổi đoạn chat theo và trả về true
      def sync
        return false unless Tab.multi?

        drop_closed
        model = Sketchup.active_model || nil
        return false if @tabs.include?(@tab) && @tab.model.equal?(model)

        @pins.close
        @tab = tab_of(model) || add_tab(model)
        push_state
        true
      end

      # SketchUp sắp đóng một tab
      def tab_closing(model)
        tab = tab_of(model)
        tab_lost if tab && @turn && @work.equal?(tab)
      end

      # Thao tác của người dùng, của bot, Undo, Redo đều báo về đây: gom lại, vẽ lại danh sách một lần
      def model_changed(what, model = Sketchup.active_model)
        tab_of(model)&.undo&.public_send(what) if what
        return if @change_waiting || !visible?

        @change_waiting = true
        UI.start_timer(0, false) do
          @change_waiting = false
          @pins.push_state
          push_undo
        end
      end

      # File vừa được lưu lần đầu hoặc sang tên mới: đoạn chat đi theo ngay, không chờ tin nhắn sau
      def model_saved(model = Sketchup.active_model)
        tab = tab_of(model)
        return if tab.nil? || tab.path == model.path.to_s

        tab.path = model.path.to_s
        tab.save
        push('type' => 'file', 'file' => tab.name, 'folder' => work_folder) if tab.equal?(@tab)
      end

      def shutdown
        stop
        @setup.shutdown
        @limits.shutdown
        @models.shutdown
        @links.shutdown
        stop_watching
        stop_looking
        Shared.release
        @pins.close
        @dock.close
        @dialog.close if visible?
        @server&.close
        Store.remove_run_dir
      end

      private

      def first_tab
        Tab.new(Sketchup.active_model || nil)
      end

      # Mấy chỗ dưới đây khung chat trong 3ds Max, AutoCAD làm khác (mcp/VGD_AI_Chat_Panel/app/panel.rb)
      def new_dock(on_change, on_fail)
        Dock.new(TITLE, on_change: on_change, on_fail: on_fail)
      end

      def engine_for(choice)
        Engines.parse(choice)
      end

      # Nơi đặt các tệp của lượt đang chạy
      def turn_dir
        Store.run_dir
      end

      # nil: các công cụ SketchUp
      def own_tools; end

      def new_links
        Links.new
      end

      def new_pins
        PinPanel.new(->(event) { push(event) }, -> { @dialog.bring_to_front if visible? })
      end

      def new_tools
        Tools.new { |kinds, files, detail, &done| ask(kinds, files, detail, &done) }
      end

      def add_callbacks
        @dialog.add_action_callback('ready') do |_|
          @dock.wide = false
          sync || push_state
        end
        @dialog.add_action_callback('send') { |_, text, images, spoken, tab, files, small, notes, drawn| send_message(message(text, images, spoken, files, notes), tab, small, drawn) }
        @dialog.add_action_callback('draft') { |_, text, images, spoken, tab, files, notes| tab_with(tab)&.draft = message(text, images, spoken, files, notes) }
        @dialog.add_action_callback('file_part') { |_, id, slot, data| take_part(id.to_s, slot.to_s, data) }
        @dialog.add_action_callback('file_done') { |_, id, name, kind, total| take_file(id.to_s, name, kind.to_s, total) }
        @dialog.add_action_callback('page_drawn') { |_, id, data, reason| page_drawn(id.to_s, data.to_s, reason.to_s) }
        @dialog.add_action_callback('note_check') { |_, mark, number, on| check_note(mark.to_s, number.to_i, on == true) }
        @dialog.add_action_callback('look') { |_, id| look(id.to_s) }
        @dialog.add_action_callback('look_open') { |_, id| look_open(id.to_s) }
        @dialog.add_action_callback('widen') { |_, on| @dock.wide = on == true }
        @dialog.add_action_callback('voice') { |_, agreed| open_voice(agreed == true) }
        @dialog.add_action_callback('pick_mode') { |_, mode| sync || pick_mode(mode.to_s) }
        @dialog.add_action_callback('save_open') { |_, on| save_open(on == true) }
        @dialog.add_action_callback('go') { |_, mode| sync || go(mode.to_s) }
        @dialog.add_action_callback('stop') { |_| stop }
        @dialog.add_action_callback('new_chat') { |_| sync || reset_chat }
        @dialog.add_action_callback('answer') { |_, id, allowed, again| answer(id.to_i, allowed == true, again == true) }
        @dialog.add_action_callback('open_old') { |_, index| sync || open_old(index.to_i) }
        @dialog.add_action_callback('delete_old') { |_, index| sync || delete_old(index.to_i) }
        @dialog.add_action_callback('pick_folder') { |_| pick_folder }
        @dialog.add_action_callback('pick_model') { |_, choice| pick_model(choice.to_s) }
        @dialog.add_action_callback('skills') { |_| push_skills }
        @dialog.add_action_callback('add_skill') { |_| add_skill }
        @dialog.add_action_callback('skill_text') { |_, name| push('type' => 'skill_text', 'name' => name.to_s, 'text' => Skills.words(name.to_s).to_s) }
        @dialog.add_action_callback('skill_delete') { |_, name| delete_skill(name.to_s) }
        @dialog.add_action_callback('toggle_skill') { |_, name, on| toggle_skill(name.to_s, on == true) }
        @dialog.add_action_callback('rule_add') { |_, text| change_rules { Rules.add(text.to_s) } }
        @dialog.add_action_callback('rule_edit') { |_, id, text| change_rules { Rules.edit(id.to_s, text.to_s) } }
        @dialog.add_action_callback('rule_delete') { |_, id| change_rules { Rules.delete(id.to_s) } }
        @dialog.add_action_callback('rules') { |_| push_rules }
        @dialog.add_action_callback('notes') { |_| push_notes }
        @dialog.add_action_callback('exp_add') { |_, text, topic| change_notes { Experience.add(text.to_s, topic) } }
        @dialog.add_action_callback('exp_edit') { |_, id, text, topic| change_notes { Experience.edit(id.to_s, text.to_s, topic) } }
        @dialog.add_action_callback('exp_delete') { |_, id| change_notes { Experience.delete(id.to_s) } }
        @dialog.add_action_callback('exp_offers') { |_, on| change_notes { Store.save_setting(Experience::SETTING, on == true) } }
        @dialog.add_action_callback('offer_take') { |_, id, text, topic| change_notes { Experience.take(id.to_s, text.to_s, topic) } }
        @dialog.add_action_callback('offer_skip') { |_, id| change_notes { Experience.skip(id.to_s) } }
        @dialog.add_action_callback('teach') { |_, kind, files| teach(kind.to_s, files.to_a) }
        @dialog.add_action_callback('teach_add') { |_, kind, picks| teach_add(kind.to_s, picks.to_a) }
        @dialog.add_action_callback('tray') { |_, side| @dock.side = side.to_s }
        @dialog.add_action_callback('fold') { |_, folded, ratio| @dock.fold(folded == true, ratio) }
        @dialog.add_action_callback('grab') { |_, ratio| @dock.grab(ratio) }
        @dialog.add_action_callback('stretch') { |_, edge, ratio| @dock.stretch(edge.to_s, ratio) }
        @dialog.add_action_callback('big') { |_, on| @dock.big = on == true }
        @dialog.add_action_callback('page_size') { |_, width, height, ratio| @dock.page_size(width, height, ratio) }
        @dialog.add_action_callback('bubble_note') { |_, shown, wide, tall| @dock.note = wide ? [wide, tall] : shown == true }
        @dialog.add_action_callback('apps_stop') { |_| stop_other_app }
        @dialog.add_action_callback('join') { |_| sync || join_shared }
        @dialog.add_action_callback('go_home') { |_| sync || go_home }
        @dialog.add_action_callback('install') { |_| @setup.install }
        @dialog.add_action_callback('login') { |_| log_in }
        @dialog.add_action_callback('cancel_setup') { |_| @setup.cancel }
        @dialog.add_action_callback('undo_turn') { |_| sync || undo_turn }
        @dialog.add_action_callback('open_backups') { |_| sync || open_backups }
        @dialog.add_action_callback('kept') { |_| push_kept }
        @dialog.add_action_callback('kept_back') { |_, id| take_back(id.to_s) }
        @dialog.add_action_callback('kept_folder') { |_| UI.openURL("file:///#{Stash.room}") if Dir.exist?(Stash.room) }
        @dialog.add_action_callback('read_limits') { |_| @limits.read(@engine) }
        @dialog.add_action_callback('read_models') { |_| @models.read(@engine) if @setup.state == 'ready' }
        @dialog.add_action_callback('open_limits') { |_| UI.openURL(@engine.limits_page) }
        @dialog.add_action_callback('open_link') { |_, address| open_link(address.to_s) }
        @dialog.add_action_callback('places') { |_, texts| push('type' => 'places', 'list' => Places.among(texts.to_a, place_folders)) }
        @dialog.add_action_callback('open_place') { |_, path, beside| open_place(path.to_s, beside == true) }
        @pins.add_callbacks(@dialog)
      end

      # ---- các tab

      def tab_of(model)
        @tabs.find { |tab| tab.model.equal?(model || nil) } || (@tab unless Tab.multi?)
      end

      # Trang gửi kèm mã tab mà nó đang hiện; không gửi thì là tab đang hiện
      def tab_with(id)
        id.nil? ? @tab : @tabs.find { |tab| tab.id == id }
      end

      def add_tab(model)
        path = model ? model.path.to_s : ''
        twin = @tabs.find { |tab| !path.empty? && tab.path == path }
        AiChat.watch_once(model) if AiChat.respond_to?(:watch_once)
        Tab.new(model, data: twin&.data).tap { |tab| @tabs << tab }
      end

      # Tab vừa mở file khác vào chính nó thì đoạn chat cũ không còn đúng nữa
      def model_replaced(fresh, model)
        tab = tab_of(model)
        if tab && (fresh ? tab.data['log'].any? : tab.path != model.path.to_s)
          tab_lost if @turn && @work.equal?(tab)
          tab.undo.clear
          @tabs.delete(tab)
        end
        sync
      end

      def drop_closed
        closed = @tabs.reject(&:open?)
        return if closed.empty?

        tab_lost if @turn && closed.include?(@work)
        @tabs -= closed
      end

      # Tab bot đang làm không còn nữa
      def tab_lost
        stop('Đã dừng vì tab này đã đóng hoặc đã mở file khác.')
        # Khung chat sắp chuyển sang tab khác, lời báo này phải còn ở đó
        @lost = true
        push_elsewhere('closed')
      end

      def watch_tabs
        @watcher ||= UI.start_timer(WATCH, true) { visible? ? sync : stop_watching } if Tab.multi?
      end

      def stop_watching
        UI.stop_timer(@watcher) if @watcher
        @watcher = nil
      end

      # Lượt đang chạy thuộc tab đang hiện
      def working_here?
        !@turn.nil? && @work.equal?(@tab)
      end

      # Lệnh của bot chỉ được đụng vào model khi đúng tab của lượt này đang mở; không thì chờ người dùng quay lại.
      # Khối nhận nil là làm được, nhận chữ là lý do không làm
      def when_here(&run)
        return run.call(nil) unless Tab.multi?

        sync
        return run.call(TAB_GONE) if @turn.nil? || !@work.open?
        return run.call(nil) if @work.here?

        @held << run
        waiting
        Sketchup.status_text = "VGD AI Chat đang chờ quay lại tab #{@work.name} để làm tiếp." unless visible?
      end

      TAB_GONE = 'Tab SketchUp của tin nhắn này không còn. Dừng ở đây, không làm ở tab khác.'

      def release_held
        return if @held.empty? || !@work.here?

        held = @held
        @held = []
        waiting
        held.each { |run| run.call(nil) }
      end

      # Đồng hồ đứng lại khi bot chờ người dùng: chờ bấm cho phép, hoặc chờ quay lại đúng tab
      def waiting
        @meter.waiting(@questions.any? || @held.any?)
        push_clock
        push_elsewhere
      end

      # Bot đang bận ở một tab khác với tab đang hiện: ask (chờ bấm cho phép), wait (chờ quay lại), work, done, closed
      def push_elsewhere(state = nil)
        return unless Tab.multi?

        state ||= (@questions.any? ? 'ask' : @held.any? ? 'wait' : 'work') if @turn && !working_here?
        push('type' => 'elsewhere', 'state' => state, 'file' => state && @work.name)
      end

      # ---- khung chat trong 3ds Max, AutoCAD (shared.rb)

      # Bên kia nhắn thêm thì hiện ngay ở đây; bên kia đang trả lời thì báo và khoá nút gửi
      def look_around
        return if @turn || @tabs.any? { |tab| tab.undo.running? }

        catch_up if @tab.behind?
        push_apps
      rescue SystemCallError
        # Tệp đang được ghi, lần sau xem lại
        nil
      end

      def stop_looking
        UI.stop_timer(@looker) if @looker
        @looker = nil
      end

      def catch_up
        return unless @tab.catch_up

        # Phần mềm khác vừa làm tiếp thì nút hoàn tác, và việc so model với lúc trước, không còn khớp với câu trả lời cuối
        if @tab.data['app'].to_s != Shared.app && !@tab.data['app'].nil?
          @tab.undo.clear
          @tab.seen = nil
          @tab.planned = false
          follow_model
        end
        push_state
      end

      # Đoạn chat đi tiếp với đúng model bên kia vừa dùng, vì hãng khác thì không thấy phần chat trước
      def follow_model
        wanted = @tab.data['model'].to_s
        return if wanted.empty? || wanted == "#{@engine.id}:#{@model}" || busy_reason

        engine, model = engine_for(wanted)
        return unless wanted == "#{engine.id}:#{model}"

        changed = engine.id != @engine.id
        @engine = engine
        @model = model
        @setup.use(engine) if changed
      end

      # busy: phần mềm khác đang trả lời. offer: đoạn vừa nhắn ở phần mềm khác, để nối tiếp. back: đang nối, về lại được đoạn của file này
      def push_apps
        rival = Shared.rival
        now = { 'type' => 'apps', 'busy' => rival && { 'name' => Shared.name(rival['app']), 'state' => rival['state'], 'file' => rival['ten'].to_s },
                'offer' => offer, 'back' => !@tab.own? }
        return if now == @apps_shown && @apps_dialog.equal?(@dialog)

        @apps_shown = now
        @apps_dialog = @dialog
        push(now)
      end

      def offer
        found = Shared.pointed
        { 'name' => Shared.name(found[:app]), 'title' => found[:title] } if found && found[:app] != Shared.app && found[:file] != @tab.file
      end

      def stop_other_app
        rival = Shared.rival
        Shared.ask_stop(rival) if rival
      end

      # Nối tiếp ở đây đoạn đang nói bên phần mềm khác. Đoạn của file đang mở vẫn còn, bấm về lại được
      def join_shared
        found = Shared.pointed
        return if working_here? || found.nil? || found[:file] == @tab.file

        twin = @tabs.find { |tab| tab.file == found[:file] }
        @tab.join(found[:file])
        @tab.data = twin.data if twin
        other_chat
      end

      def go_home
        return if working_here? || @tab.own?

        @tab.go_home
        other_chat
      end

      def other_chat
        @tab.undo.clear
        @tab.seen = nil
        @tab.plan = @tab.planned = false
        follow_model
        push_state
      end

      # Phần mềm khác đang trả lời: giữ tin trong ô nhắn, không gửi
      def wait_for(rival, sent)
        @tab.draft = sent
        push_state
        push('type' => 'message', 'role' => 'note', 'text' => "Bot đang trả lời trong #{Shared.name(rival['app'])}. Tin còn trong ô nhắn, chờ bên đó xong hoặc bấm Dừng rồi gửi lại.")
      end

      # Đoạn nối từ phần mềm khác thì giữ thư mục của nó, vì Claude Code tìm cuộc trò chuyện cũ theo thư mục
      def work_folder(tab = @tab)
        [Store.settings['folder'], (tab.data['thu_muc'] unless tab.own?), File.dirname(tab.path), File.join(ENV['USERPROFILE'].to_s, 'Documents')]
          .compact.find { |f| f != '.' && File.directory?(f) } || Dir.pwd
      end

      def push(event)
        @dialog.execute_script("receive(#{JSON.generate(event)})") if @dialog&.visible?
      end

      def push_state
        push('type' => 'state', 'app' => Shared.app, 'tab' => @tab.id, 'file' => @tab.name, 'folder' => work_folder,
             'log' => @tab.data['log'], 'old' => old_list, 'running' => working_here?, 'draft' => @tab.draft)
        push_elsewhere(@lost ? 'closed' : nil)
        @lost = false
        push('type' => 'delta', 'text' => @partial) if working_here? && !@partial.empty?
        push_models
        push_clock
        push_mode
        push_usage
        push_limits
        push_rules
        push_notes
        push_tray
        @apps_shown = nil
        push_apps
        push_setup
        @pins.push_state
        push_undo
        @questions.each { |id, q| push_question(id, q) } if working_here?
      end

      def push_models
        push('type' => 'models', 'value' => "#{@engine.id}:#{@model}", 'groups' => Engines.menu, 'busy' => @models.busy?(@engine), 'ready' => @setup.state == 'ready')
      end

      # Danh sách mới không còn model đang chọn thì chuyển về mặc định và nói rõ, không đổi ngầm
      def models_changed
        unless @engine.models.any? { |m| m[0] == @model }
          gone = @model
          @model = @engine.models.first[0]
          Store.save_setting('model', "#{@engine.id}:#{@model}")
          add_log('note', "#{@engine.label} không còn model #{gone}, đã chuyển sang #{@engine.models.first[1]}.")
        end
        push_models
      end

      def setup_changed
        push_setup
        push_models
        @models.refresh(@engine) if @setup.state == 'ready'
      end

      # Khung đang áp vào mép nào, có đang thu gọn không (dock.rb)
      def push_tray
        push({ 'type' => 'tray' }.merge(@dock.value))
      end

      def push_mode
        push('type' => 'mode', 'value' => mode, 'modes' => Gate::MODES, 'planned' => @tab.planned == true && @turn.nil?, 'save_open' => Store.settings['save_open'] == true)
      end

      # Nút dưới câu trả lời: hoàn tác cả lượt, mở chỗ để bản sao lưu
      def push_undo
        push('type' => 'undo', 'ready' => !working_here? && @tab.undo.ready?, 'backup' => Backup.any?(@tab.path))
      end

      def push_setup
        push('type' => 'setup', 'state' => @setup.state, 'busy' => %w[installing logging_in].include?(@setup.state), 'account' => @setup.account, 'error' => @setup.error,
             'name' => @engine.label, 'site' => @engine.site)
      end

      # Thời gian và số token của lượt gần nhất với công cụ đang chọn; token chỉ có khi công cụ báo
      def push_usage
        usage = @tab.data['usage']
        push('type' => 'usage', 'value' => usage && usage['engine'] == @engine.id ? usage : nil)
      end

      # Khung chat tự đếm tiếp từ số giây này; ticking: false là đang chờ người dùng bấm
      def push_clock
        push('type' => 'clock', 'seconds' => @meter.times['work'], 'ticking' => !@meter.waiting?) if working_here?
      end

      # Có thể đăng nhập tài khoản khác, nên hạn mức cũ không còn đúng
      def log_in
        @limits.forget(@engine)
        @models.forget(@engine)
        @setup.login
      end

      def push_limits
        push({ 'type' => 'limits' }.merge(@limits.value(@engine)))
      end

      # by: model và số liệu của lượt, ghi kèm câu trả lời cuối (xem sign_answer)
      # sent: ảnh, tệp đi kèm tin này, để bấm vào xem lại
      # more: gc là mã của bộ ghi chú trong tin, loi là lời nhắn không kể các ghi chú
      def add_log(role, text, tab = @tab, sent = [], more = {})
        line = { 'role' => role, 'text' => text }.merge(more)
        line['gui'] = sent if sent.any?
        line['app'] = Shared.app if role == 'user' && Shared.app != 'su'
        tab.data['log'] << line
        tab.save
        push({ 'type' => 'message' }.merge(line.slice('role', 'text', 'gui', 'gc', 'loi', 'dt', 'dp', 'ma', 'dai', 'ton'))) if tab.equal?(@tab)
      end

      # Phần của lượt đang chạy: ghi vào đoạn chat của tab đó, và chỉ hiện khi tab đó đang hiện
      def log_work(role, text)
        add_log(role, text, @work)
      end

      def push_work(event)
        push(event) if @work.equal?(@tab)
      end

      # ---- cấp độ quyền, nhớ theo thư mục dự án như app Claude; riêng Plan chỉ giữ trong đoạn chat đang mở

      def mode
        return 'plan' if @tab.plan

        settings = Store.settings
        saved = (settings['modes'] || {})[work_folder.downcase]
        return Gate::DEFAULT unless Gate::MODES.any? { |id, _| id == saved } && saved != 'plan'

        saved == 'bypassPermissions' && settings['allow_bypass'] != true || saved == FullAccess::MODE && settings['allow_full'] != true ? Gate::DEFAULT : saved
      end

      def pick_mode(wanted)
        return push_mode if working_here? || Gate::MODES.none? { |id, _| id == wanted }
        return push_mode if wanted == 'bypassPermissions' && !bypass_allowed?
        return push_mode if wanted == FullAccess::MODE && !full_allowed?

        @tab.plan = wanted == 'plan'
        @tab.planned = false
        Store.save_setting('modes', (Store.settings['modes'] || {}).merge(work_folder.downcase => wanted)) unless @tab.plan
        push_mode
      end

      # Chỉ khung chat gọi: lưu file đang mở vào đúng chỗ cũ thì khỏi hỏi (gate.rb). Dùng cho mọi model và cả Claude bên ngoài
      def save_open(on)
        Store.save_setting('save_open', on)
        push_mode
      end

      # App Claude bắt bật riêng một công tắc trước khi dùng cấp này; ở đây là một lần xác nhận
      BYPASS_WARNING = "Bot sẽ tự sửa model, ghi file mới và chạy chương trình trên máy mà không hỏi. " \
                       "Chỉ nên dùng với bản nháp.\n\nLuật cứng vẫn giữ: xoá file, lưu đè, đóng model chưa lưu thì vẫn hỏi.".freeze

      def bypass_allowed?
        return true if Store.settings['allow_bypass'] == true
        return false unless UI.messagebox("Bật Bypass permissions?\n\n#{BYPASS_WARNING}", MB_OKCANCEL) == IDOK

        Store.save_setting('allow_bypass', true)
        true
      end

      FULL_WARNING = "Bot sẽ làm tới xong mà không hỏi câu nào: sửa, lưu đè, xoá file, chạy chương trình trên máy, ở mọi phần mềm đã nối, kể cả lúc không có ai ở máy.\n\n" \
                     "File có sẵn thì được cất bản cũ trước khi đè hay xoá, lấy lại ở mục Bản cũ. Nhưng bot vẫn có thể làm sai ý, và chương trình bot tự chạy thì khung chat không soi được.\n\n" \
                     'Bot không được đụng chỗ của Windows, chương trình đã cài và cài đặt của khung chat. Claude bên ngoài kết nối vào không được cấp này.'.freeze

      # Như Bypass: một lần xác nhận. Bật từ điện thoại thì lời cảnh báo nằm ở đó (phone.rb)
      def full_allowed?
        return true if Store.settings['allow_full'] == true
        return false unless UI.messagebox("Bật Toàn quyền?\n\n#{FULL_WARNING}", MB_OKCANCEL) == IDOK

        Store.save_setting('allow_full', true)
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

      # files: thông tin các tệp đã nhận xong, trang giữ và gửi lại nguyên như lúc nhận từ take_file
      # notes: ghi chú trên từng ảnh (notes.rb)
      def message(text, images, spoken, files, notes = nil)
        sent = { 'text' => text.to_s, 'images' => Array(images), 'files' => Array(files).select { |f| f.is_a?(Hash) }, 'spoken' => spoken == true }
        Notes.any?(notes) ? sent.merge('notes' => notes) : sent
      end

      # id: tab mà trang đang hiện lúc bấm gửi. Người dùng vừa đổi tab, hoặc bot đang bận ở tab khác, thì trả tin về ô nhắn
      # small: hình nhỏ của các ảnh gửi kèm, để hiện trong đoạn chat. drawn: ảnh đã vẽ sẵn số ghi chú lên, cho bot xem
      def send_message(sent, id, small = nil, drawn = nil)
        sync
        tab = tab_with(id)
        unless tab.equal?(@tab)
          tab&.draft = sent
          return push('type' => 'message', 'role' => 'note', 'text' => 'Anh/chị vừa chuyển sang tab khác nên tin chưa gửi. Tin còn trong ô nhắn của tab kia.')
        end
        if @turn && !working_here?
          @tab.draft = sent
          return push_state
        end
        catch_up if !@turn && @tab.behind?
        @tab.draft = Tab.blank_draft
        @small = Array(small)
        @notes = Notes.clean(sent['notes'], sent['images'].size)
        @drawn = Array(drawn)
        start_turn(sent['text'], sent['images'], sent['spoken'], sent['files'])
      end

      # spoken: tin có chữ nhập bằng giọng nói
      def start_turn(text, images, spoken = false, files = [])
        return if busy_reason_for_turn? || (text.strip.empty? && images.empty? && files.empty?)
        return push_setup unless %w[ready checking].include?(@setup.state)

        rival = Shared.take(@tab.file, @tab.name)
        return wait_for(rival, message(text, images, spoken, files, @notes)) if rival

        place_tab
        @lost = false
        @work = @tab
        @work.working = true
        @work.data.merge!('app' => Shared.app, 'model' => "#{@engine.id}:#{@model}", 'thu_muc' => work_folder, 'ten' => @tab.name)
        @work.planned = false
        push_mode
        files = files.map { |f| Attachments.find(f['tep']) }.compact
        # Nhắn tiếp không kèm ghi chú thì các số của tin trước vẫn còn hiệu lực
        noted = images.any? && Notes.any?(@notes)
        @notes = @drawn = nil unless noted
        sent = [("#{images.size} ảnh" if images.any?), *files.map { |f| f['ten'] }].compact
        said = noted ? [text, *Notes.summary(@notes)].reject(&:empty?).join("\n") : text
        add_log('user', sent.empty? ? said : "#{said}\n[#{sent.join(', ')}]".strip, @tab, keep_sent(images, files), noted ? { 'gc' => SecureRandom.hex(6), 'loi' => text } : {})
        Shared.point(@work.file, @work.name)
        @message = build_prompt(text, images, spoken, files)
        @work.undo.start(@work.model)
        push_undo
        @retried = @reminded = @spoke = false
        @meter = Meter.new
        # Giọng nói có thể nghe sai tên file, nên tin có chữ nói không bao giờ được tính là lời cho phép xoá, lưu đè
        # Ô "Được lưu file đang mở" cũng không áp cho tin có chữ nói
        @gate = Gate.new(mode: turn_mode, folder: work_folder, model: @work.model, text: spoken ? '' : text, turn: @number, save_open: -> { !spoken && Store.settings['save_open'] == true }) do |action, file|
          log_work('note', self.class.consent_line(action, file))
        end
        RubyRunner.reset
        run_turn(@message)
      rescue StandardError => e
        @turn = nil
        over
        add_log('error', "Không gửi được: #{e.message}")
        push('type' => 'running', 'value' => false)
      end

      def place_tab
        @tab.model = Sketchup.active_model || nil unless Tab.multi?
        @tab.path = @tab.model ? @tab.model.path.to_s : ''
      end

      # Lượt đã xong, hỏng hoặc bị dừng: phần mềm khác được chạy
      def over
        @work.working = false
        Shared.release
        tell_kept
      end

      # Cấp Toàn quyền: kể đã đè, xoá, bỏ qua những gì trong lượt vừa rồi
      def tell_kept
        return if !@gate&.full? || @told_turn == @gate.full.turn

        @told_turn = @gate.full.turn
        said = Stash.told(@told_turn)
        log_work('note', said) if said
      end

      # Ba chỗ bot điều phối của bong bóng làm khác (jobs_room.rb): cấp độ của lượt, cấp độ báo cho hãng, lượt này có ra kế hoạch chờ bấm làm không
      def turn_mode
        mode
      end

      def engine_mode
        @gate.mode
      end

      def plan_turn?
        @gate.plan?
      end

      ON_REQUEST = { delete: 'Xoá', rename: 'Đổi tên', overwrite: 'Lưu đè' }.freeze

      # Ghi vào đoạn chat khi làm một việc cứng mà không hỏi, để người dùng biết vì sao
      def self.consent_line(action, file)
        action == :save ? "Lưu #{file}, vì ô \"Được lưu file đang mở\" đang bật." : "#{ON_REQUEST[action]} #{file} theo tin nhắn vừa gửi."
      end

      def run_turn(prompt)
        folder = work_folder(@work)
        @tools ||= new_tools
        @tools.gate = @gate
        @tools.mark = -> { @work.undo.mark }
        @tools.own_undo = @work.undo
        @tools.when_here = ->(&run) { when_here(&run) }
        @tools.before_change = -> { back_up }
        @tools.skills = !@engine.own_skills?
        @tools.on_note_done = ->(number, good, reply) { note_done(number, good, reply) }
        @tools.on_rule = lambda do |said|
          push_rules
          log_work('note', "#{said}. Xem lại trong mục Quy tắc.")
        end
        @tools.on_offer = -> { push_notes }
        @tools.draw_page = ->(tep, page, width, area, &done) { draw_page(tep, page, width, area, &done) }
        @tools.links = @links
        @tools.on_plan = ->(plan) { add_answer(plan) }
        @server ? @server.renew : @server = McpServer.new(@tools)
        @result = nil
        @stopped = false
        @partial = ''.dup
        @steps = []
        # Model đã chọn lúc gửi, và các model mà công cụ báo là đã trả lời
        @asked = @engine.model_entry(@model)
        @answered = []
        @retrying = false
        @allowed = []
        @held = []
        @work.data.delete('usage')
        push_usage
        session = @work.data['sessions'][@engine.id]
        rules, @rules_sent = Rules.for_turn(session && @work.data['rules'].to_h[@engine.id], @engine.own_skills? ? [] : Skills.on)
        fresh = guide_part(session) + old_standards_part(session)
        begin_links(session)
        # Lượt bị dừng hoặc hỏng thì không có số cộng dồn, lượt sau không trừ được nên bỏ trống
        @before = session ? @work.data.delete('totals') : {}
        request = Engines::Request.new(dir: turn_dir, folder: folder, prompt: fresh + rules + [prompt, @links.line].compact.join("\n"), model: @model,
                                       session: session, server: @server, mode: engine_mode, linked: @links.offered.map { |tool| tool['name'] }, own: own_tools, guide: guide)
        @turn = Turn.new(@engine, request) { |e| handle_event(e) }
        push_work('type' => 'running', 'value' => true)
        push_clock
        push_elsewhere
        start_timer
      end

      # Hãng chỉ nhận hướng dẫn ở tin đầu, mà cuộc trò chuyện bắt đầu ở phần mềm khác thì hướng dẫn của phần mềm này chưa gửi lần nào
      def guide_part(session)
        return '' if @engine.guide_every_turn?

        told = @work.data['huong_dan'].to_h
        @guided = false
        known = session ? told[@engine.id] || ['su'] : []
        @work.data['huong_dan'] = told.merge(@engine.id => known | [Shared.app])
        return '' if session.nil? || known.include?(Shared.app)

        @guided = true
        "<huong_dan>\nTừ tin này, người dùng nhắn trong #{Shared.name}. Hướng dẫn cho khung chat ở đây:\n#{Guides.prompt}\n</huong_dan>\n\n"
      end

      # nil là hướng dẫn chung của khung chat (prompt.md)
      def guide; end

      # Tới beta.31 khung chat gửi cho mọi người một bộ quy chuẩn dựng hình chung. Cuộc trò chuyện đang dở đã nhận bộ đó thì báo hãng thôi theo, một lần
      def old_standards_part(session)
        told = @work.data['quy_chuan'].to_h
        @old_standards = told[@engine.id]
        return '' unless @old_standards

        @work.data['quy_chuan'] = told.reject { |id, _| id == @engine.id }
        return '' if session.nil? || @engine.guide_every_turn?

        "<quy_chuan>\nKhung chat không còn bộ quy chuẩn chung VGD. Đừng theo phần quy chuẩn gửi trước đó nữa, chỉ theo tin nhắn, quy tắc, kinh nghiệm, kỹ năng của người dùng.\n</quy_chuan>\n\n"
      end

      # Cuộc trò chuyện mới với hãng thì bên 3ds Max, AutoCAD cũng tính là phiên mới, để gửi lại hướng dẫn
      def begin_links(session)
        known = @work.data['noi'].to_h
        known = known.merge(@engine.id => SecureRandom.hex(6)) unless session && known[@engine.id]
        @work.data['noi'] = known
        @links.begin_turn(known[@engine.id])
      end

      def build_prompt(text, images, spoken, attached)
        files = images.each_with_index.map { |data, i| save_image(@drawn.to_a[i].to_s.start_with?('data:image/') ? @drawn[i] : data, i) }
        lines = [text, "\n[#{place_line}. Cấp độ quyền: #{mode_line}]"]
        since = since_last_turn
        lines << "[#{since}]" if since
        lines << '[Tin này có phần nhập bằng giọng nói, tên và số có thể nghe sai. Chỗ nào vô lý thì hỏi lại, đừng đoán]' if spoken
        files.each_with_index { |f, i| lines.concat(image_lines(f, @notes.to_a[i])) }
        lines << NOTES_HOW if Notes.any?(@notes)
        attached.each { |entry| lines << Attachments.line(entry) }
        lines.join("\n")
      end

      NOTES_HOW = '[Ảnh có ghi chú đã vẽ sẵn số. Xem ảnh rồi làm lần lượt theo số, xong số nào gọi note_done số đó. Số nào chưa rõ thì note_done với xong false kèm câu hỏi rồi làm tiếp số khác. ' \
                  'Món hoặc toạ độ ghi sau dấu | là chỗ người dùng chấm: sửa đúng món đó, không đoán món khác]'.freeze

      def image_lines(file, note)
        return ["[Ảnh người dùng gửi, xem bằng công cụ user_image: #{File.basename(file)}]"] unless note

        ["[#{note['nguon'].empty? ? 'Ảnh người dùng gửi' : note['nguon']}, có ghi chú đánh số, xem bằng công cụ user_image: #{File.basename(file)}]", *Notes.lines(note)]
      end

      def place_line
        selected = @work.model ? @work.model.selection.size : 0
        waiting = Pins.current&.open.to_a.size
        "SketchUp: file #{@work.path.empty? ? 'chưa lưu' : @work.path}, #{opened_group}đang chọn #{selected} đối tượng#{", #{waiting} comment chưa xong" if waiting.positive?}"
      end

      def opened_group
        path = @work.model&.active_path.to_a
        path.empty? ? '' : "đang mở để sửa nhóm #{Pins.names(path).join(' > ')} (id #{path.map(&:persistent_id).join('.')}), "
      end

      def since_last_turn
        Changes.since(@work.undo, @work.seen, @work.model)
      end

      def mode_line
        _, name, about = Gate::MODES.find { |id, _| id == mode }
        "#{name}. #{about}#{" #{FULL_NOTE}" if mode == FullAccess::MODE}"
      end

      FULL_NOTE = 'Có thể không có ai ở máy: làm tới xong, đừng dừng lại hỏi hay xin phép. Chỗ chưa rõ thì tự chọn cách hợp lý nhất. Việc nào không làm được thì bỏ qua, làm tiếp việc khác. ' \
                  'Câu trả lời cuối ghi rõ đã tự chọn gì, bỏ qua gì. Vẫn chỉ làm việc được nhờ, không đè hay xoá thêm file khác'.freeze

      # Công cụ của hãng không còn giữ cuộc trò chuyện cũ: mở cuộc mới, kèm vài tin gần nhất, rồi gửi lại
      def retry_without_session
        @retried = true
        @turn = nil
        @work.data['sessions'].delete(@engine.id)
        recap = recap_text
        log_work('note', "#{@engine.label} không còn giữ cuộc trò chuyện cũ. Đã mở cuộc mới#{' và gửi kèm vài tin gần nhất' unless recap.empty?}.")
        run_turn(recap + @message)
      end

      # Các tin để kể lại; bong bóng chung bỏ phần đã có phiếu tóm tắt (brief_room.rb)
      def recap_log
        @work.data['log']
      end

      def recap_text
        lines = recap_log.select { |m| %w[user assistant].include?(m['role']) }[0...-1].last(RECAP_MESSAGES)
                            .map { |m| "#{m['role'] == 'user' ? 'Người dùng' : 'Bot'}: #{m['text'][0, RECAP_LENGTH]}" }
        lines.empty? ? '' : "<chat_truoc>\nCác tin gần nhất trong khung chat, để nối tiếp:\n#{lines.join("\n")}\n</chat_truoc>\n\n"
      end

      def save_image(data, index)
        ending = IMAGE_ENDINGS.fetch(data.to_s[%r{\Adata:([\w/+.-]+)}, 1], 'png')
        file = File.join(Store.run_dir, "anh_#{Shared.app}_#{SecureRandom.hex(4)}_#{index}.#{ending}")
        File.binwrite(file, data.to_s.split(',', 2).last.unpack1('m'))
        file
      end

      # ---- tệp gửi kèm (attachments.rb, ui/files.js)

      # Trang gửi từng khúc và chờ báo mới gửi khúc sau, để tệp lớn không làm nghẽn khung chat
      def take_part(id, slot, data)
        Attachments.receive(id, slot, data)
        push('type' => 'file_next', 'id' => id)
      rescue StandardError => e
        push('type' => 'file_result', 'id' => id, 'error' => e.message)
      end

      def take_file(id, name, kind, total)
        push('type' => 'file_result', 'id' => id, 'value' => Attachments.finish(id, name, kind, total))
      rescue StandardError => e
        push('type' => 'file_result', 'id' => id, 'error' => e.is_a?(Attachments::BadFile) ? e.message : "Không đọc được tệp: #{e.message}")
      end

      # ---- xem lại ảnh, tệp (sent_files.rb, ui/viewer.js)

      # Không chép được, như ổ đĩa đầy, thì tin vẫn gửi bình thường
      def keep_sent(images, files)
        images.each_with_index.map { |data, i| SentFiles.keep_image(data, @small.to_a[i], i).merge({ 'ghi' => @notes.to_a[i] }.compact) } + files.map { |entry| SentFiles.keep_file(entry) }
      rescue SystemCallError
        []
      end

      # ---- ghi chú đánh số (notes.rb)

      # Bot báo xong một số. Trả các số chưa làm; nil là không có số đó
      def note_done(number, good, reply)
        line, pin = Notes.find(@work.data['log'], number)
        return unless pin

        Notes.mark(pin, good, reply)
        @work.save
        push_note(line, pin) if @work.equal?(@tab)
        Notes.pins(line).reject { |one| one.key?('xong') }.map { |one| one['n'] }
      end

      # Người dùng tự đánh dấu, hoặc bỏ dấu
      def check_note(mark, number, done)
        line, pin = Notes.find(@tab.data['log'], number, mark)
        return unless pin

        Notes.mark(pin, done ? true : nil)
        @tab.save
        push_note(line, pin)
      end

      def push_note(line, pin)
        push('type' => 'note_state', 'gc' => line['gc'], 'n' => pin['n'], 'xong' => pin['xong'], 'dap' => pin['dap'])
      end

      # Ảnh, PDF thì trang vẽ từ chính tệp; loại khác thì hiện phần chữ đã lấy ra
      def look(id)
        found = SentFiles.find(id)
        return push('type' => 'look', 'id' => id, 'gone' => true) unless found

        whole = %w[anh pdf].include?(found['loai'])
        pages = whole ? [] : found['phan'].to_a
        push('type' => 'look', 'id' => id, 'ten' => found['ten'], 'loai' => found['loai'], 'mo' => found['mo'], 'phan' => shorten(pages))
        return unless whole

        data = [File.binread(found['file'])].pack('m0')
        0.step([data.size - 1, 0].max, DATA_PART) { |at| push('type' => 'look_data', 'id' => id, 'data' => data[at, DATA_PART], 'last' => at + DATA_PART >= data.size) }
      rescue SystemCallError
        push('type' => 'look', 'id' => id, 'gone' => true)
      end

      def shorten(pages)
        left = SentFiles::TEXT
        pages.map do |part|
          shown = part['chu'].to_s[0, [left, 0].max]
          left -= shown.size
          part.merge('chu' => shown) unless shown.empty? && !part['chu'].to_s.empty?
        end.compact
      end

      # Mở bản chép bằng chương trình của máy, chỉ những loại tệp không chạy được
      def look_open(id)
        found = SentFiles.find(id)
        UI.openURL("file:///#{found['file']}") if found && found['mo']
      end

      PAGE_SECONDS = 60
      DATA_PART = 1_500_000

      # Trang PDF được vẽ trong khung chat (pdf.js), nên khung phải đang mở
      def draw_page(tep, page, width, area, &done)
        return done.call(nil, 'khung chat đang đóng. Nhờ người dùng mở khung chat rồi thử lại.') unless visible?

        id = SecureRandom.hex(4)
        pages_waiting[id] = { done: done, until: Time.now + PAGE_SECONDS, ask: { 'type' => 'draw_page', 'id' => id, 'tep' => tep, 'page' => page, 'width' => width, 'area' => area } }
        push(pages_waiting[id][:ask])
      end

      def pages_waiting
        @pages_waiting ||= {}
      end

      # reason missing: khung vừa mở lại nên không còn giữ tệp, gửi tệp sang rồi nhờ vẽ lại
      def page_drawn(id, data, reason)
        return unless (waiting = pages_waiting[id])

        if reason == 'missing' && !waiting[:sent]
          waiting[:sent] = true
          send_pdf(waiting[:ask]['tep'])
          return push(waiting[:ask])
        end
        pages_waiting.delete(id)
        data.empty? ? waiting[:done].call(nil, reason) : waiting[:done].call(data.unpack1('m'), nil)
      end

      def send_pdf(tep)
        data = [File.binread(Attachments.path(tep))].pack('m0')
        0.step(data.size - 1, DATA_PART) { |at| push('type' => 'pdf_data', 'tep' => tep, 'data' => data[at, DATA_PART], 'first' => at.zero?) }
      end

      def give_up_pages
        pages_waiting.each_key.to_a.each do |id|
          waiting = pages_waiting[id]
          next if visible? && Time.now < waiting[:until]

          pages_waiting.delete(id)
          waiting[:done].call(nil, visible? ? 'vẽ quá lâu.' : 'khung chat vừa đóng.')
        end
      end

      def start_timer
        @timer ||= UI.start_timer(TICK, true) { tick }
      end

      # Hộp thoại của SketchUp có thể làm timer chạy lồng nhau, nên chặn lại
      def tick
        return if @ticking

        @ticking = true
        sync
        return if told_to_stop?

        release_held
        @server.tick
        give_up_pages
        finish_turn if @turn&.finished?
        stop_timer unless @turn
      rescue StandardError => e
        @turn&.stop
        @turn = nil
        @links.cancel
        @questions.clear
        @held.clear
        log_work('error', "Lỗi khung chat: #{e.message}")
        push_work('type' => 'running', 'value' => false)
        over
        stop_timer
      ensure
        @ticking = false
      end

      # Báo cho khung chat ở phần mềm khác là đang làm, và nghe xem bên đó có nhờ dừng không
      def told_to_stop?
        Shared.beat(@questions.any? ? 'ask' : 'work')
        asked = Shared.stop_asked
        return false unless asked

        stop("Đã dừng theo lời nhờ từ khung chat trong #{asked}.")
        true
      end

      def stop_timer
        UI.stop_timer(@timer) if @timer
        @timer = nil
      end

      def handle_event(event)
        @work.data['sessions'][@engine.id] = event[:session] if event[:session]
        push_activity(retry_text(*event[:retry])) if event[:retry]
        # Nối lại được rồi thì bỏ dòng báo mất kết nối
        push_activity('Đang nghĩ') if @retrying && (event[:delta] || event[:text] || event[:tool])
        @retrying = !event[:retry].nil? || (@retrying && !(event[:delta] || event[:text] || event[:tool]))
        if event[:delta]
          @partial << event[:delta]
          push_work('type' => 'delta', 'text' => event[:delta])
        end
        add_answer(event[:text]) if event[:text]
        if event[:tool]
          push_activity(activity(event[:tool]))
          @steps << activity(event[:tool])
        end
        @answered |= [event[:model]] if event[:model]
        note_usage(event[:usage]) if event[:usage]
        if event[:totals]
          @work.data['totals'] = event[:totals]
          note_usage(Meter.of_turn(@before, event[:totals]))
        end
        @limits.keep(@engine, event[:limits]) if event[:limits]
        @result = event if event[:done] || event[:error]
      end

      def note_usage(numbers)
        @work.data['usage'] = (@work.data['usage'] || {}).merge(numbers.to_h).merge('engine' => @engine.id)
        push_usage
      end

      def add_answer(text)
        @partial = ''.dup
        return if text.strip.empty?

        @spoke = true
        log_steps
        log_work('assistant', text)
      end

      # Các việc bot vừa làm, thu gọn thành một dòng trong đoạn chat
      def log_steps
        steps = @steps.reject { |step| step == TOOL_NAMES['reasoning'] }
        @steps = []
        log_work('steps', steps.join("\n")) if steps.any?
      end

      # Ghi dưới câu trả lời cuối của lượt: model nào trả lời, làm trong bao lâu, bao nhiêu token
      def sign_answer
        log_steps
        last = @work.data['log'].last
        return unless last && %w[assistant steps].include?(last['role'])

        usage = @work.data['usage'].to_h
        last['by'] = { 'asked' => @asked[2] && @asked[1], 'engine' => @engine.label, 'answered' => @answered.map { |id| Models.pretty(id) },
                       'ids' => @answered.empty? ? [@asked[2]].compact : @answered, 'reports' => @engine.reports_model? }
                     .merge(usage.select { |key, _| %w[work new cached out].include?(key) })
        @work.save
        push_work('type' => 'by', 'value' => last['by'])
        # Tên tắt đã trỏ sang bản khác với danh sách đang có
        @models.read(@engine) if @engine.reports_model? && @asked[2] && @answered.any? && !@answered.include?(@asked[2].delete_suffix('[1m]'))
      end

      def push_activity(text)
        push_work('type' => 'activity', 'text' => text)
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

      LINKED_TOOL = /(?:\A|[^a-z0-9])(max|cad)_\w+\z/.freeze

      def activity(tool)
        app = Shared::APPS[tool[LINKED_TOOL, 1]]
        return "Đang làm trong #{app}" if app

        found = TOOL_NAMES.find { |name, _| tool.end_with?(name) }
        found ? found[1] : "Đang dùng #{tool}"
      end

      # Bot làm xong mà không viết câu nào: người dùng chỉ thấy khung chat im
      BUSY_NEW = 'Bot đang làm dở nên chưa mở chat mới. Chờ xong hoặc bấm Dừng. Muốn mấy đoạn chat cùng làm thì dùng bong bóng chung.'.freeze
      SILENT = 'Lượt vừa rồi khung chat chưa nhận được câu trả lời nào. Việc chưa xong thì làm tiếp cho xong, rồi viết câu trả lời cho người dùng. Công cụ nào không gọi được thì nói rõ công cụ đó và lý do.'

      def finish_turn
        text = @result && @result[:done] ? nil : error_source
        return retry_without_session if text =~ LOST_SESSION && !@retried && @work.data['sessions'][@engine.id]

        silent = text.nil? && !@spoke && @partial.strip.empty?
        return ask_for_answer if silent && !@reminded && @work.data['sessions'][@engine.id]

        text = "#{@engine.label} làm xong lượt này mà không trả lời câu nào, dù đã được nhắc. Nhắn lại, hoặc chọn model khác.#{" (#{@turn.error_text[0, 300]})" unless @turn.error_text.empty?}" if silent

        # Chỉ ghi nhận hãng đã có bộ quy tắc khi lượt xong trọn vẹn, không thì lượt sau gửi lại
        text ? doubt_rules : keep_rules(@rules_sent)
        @turn.remove_files
        @turn = nil
        @links.cancel
        note_usage(@meter.times)
        turn_over
        @questions.clear
        @held.clear
        add_answer(@partial)
        sign_answer
        @work.save
        log_work('error', explain(text)) if text
        over
        push_work('type' => 'running', 'value' => false)
        push_elsewhere(@work.equal?(@tab) ? nil : 'done')
        @work.planned = plan_turn? && text.nil?
        push_mode
        Sketchup.status_text = 'VGD AI Chat: đã xong, mở khung chat để xem.' if !visible? || @dock.folded?
        @limits.read_after_turn(@engine)
      end

      # Nhắc một lần, vẫn trong cuộc trò chuyện đó và đúng cấp quyền của tin nhắn đang làm
      def ask_for_answer
        @reminded = true
        kept_steps, kept_meter = @steps, @meter
        keep_rules(@rules_sent)
        @turn.remove_files
        @turn = nil
        @links.cancel
        run_turn(SILENT)
        @steps = kept_steps
        @meter = kept_meter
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

      def stop(reason = 'Đã dừng.')
        return unless @turn

        @stopped = true
        @turn.stop
        doubt_rules
        pages_waiting.clear
        @questions.keys.each { |id| answer(id, false) }
        @links.cancel
        @turn = nil
        held = @held
        @held = []
        held.each { |run| run.call(TAB_GONE) }
        note_usage(@meter.times)
        turn_over
        stop_timer
        add_answer(@partial)
        sign_answer
        log_work('note', reason)
        over
        push_work('type' => 'running', 'value' => false)
        push_elsewhere
      end

      def busy_reason_for_turn?
        !@turn.nil? || @tab.undo.running? || Outside.current.undoing?
      end

      def turn_over
        @work.seen = Changes.snapshot(@work.model) if @work.open?
        push_undo
      end

      # ---- hoàn tác cả lượt, sao lưu, mở link

      # sure: đã hỏi rồi, ở điện thoại
      def undo_turn(sure = false)
        return if working_here? || !@tab.undo.ready? || Outside.current.undoing?

        tab = @tab
        others = tab.undo.others
        warning = "Từ lúc bot bắt đầu sửa có #{others} thao tác khác xen vào (anh/chị tự sửa, hoặc plugin khác). " \
                  "SketchUp chỉ lùi theo thứ tự, nên hoàn tác cả lượt sẽ bỏ luôn các thao tác đó.\n\nVẫn hoàn tác? Muốn lấy lại thì bấm Ctrl+Y."
        return if others.positive? && !sure && UI.messagebox(warning, MB_OKCANCEL) != IDOK

        push('type' => 'running', 'value' => true)
        push_activity('Đang hoàn tác')
        tab.undo.run do |count, complete|
          push('type' => 'running', 'value' => working_here?) if tab.equal?(@tab)
          add_log('note', undone_line(count, complete), tab)
          tab.seen = Changes.snapshot(tab.model) if tab.open?
          push_undo
        end
      end

      def undone_line(count, complete)
        complete ? "Đã hoàn tác cả lượt vừa rồi (#{count} bước). Muốn lấy lại thì bấm Ctrl+Y #{count} lần." : "Mới lùi được #{count} bước, SketchUp không cho lùi thêm. Xem lại model, cần thì mở bản sao lưu."
      end

      def back_up
        file = Backup.before_change(@work.model)
        return if file.nil?
        return log_work('note', 'Chưa sao lưu được file trước khi sửa, có thể do ổ đĩa đầy. Ctrl+Z vẫn dùng được.') if file == :failed

        log_work('note', "Đã sao lưu file trước khi sửa: #{File.basename(file)}")
        size = Backup.too_big
        log_work('note', "Các bản sao lưu đang chiếm #{(size / 1024.0**3).round(1)} GB. Bấm Mở bản sao lưu để dọn bớt.") if size
      end

      def open_backups
        folder = Backup.folder(@tab.path)
        UI.openURL("file:///#{folder}") if Dir.exist?(folder)
      end

      # Mục Bản cũ (stash.rb)
      def push_kept(said = nil, bad = false)
        list = Stash.list.map { |row| row.slice('id', 'luc', 'viec', 'goc', 'vi').merge('co' => (Stash.human(row['co']) if row['ban']), 'ban' => !row['ban'].nil?) }
        push('type' => 'kept', 'list' => list, 'total' => Stash.human(Stash.total), 'said' => said, 'bad' => bad)
      end

      def take_back(id)
        push_kept(Stash.give_back(id))
      rescue StandardError => e
        push_kept(e.message, true)
      end

      # Link bot viết chỉ mở bằng trình duyệt, và chỉ nhận địa chỉ web
      def open_link(address)
        UI.openURL(address) if address =~ %r{\Ahttps?://[^\s"<>\\^`{|}]+\z}
      end

      # Bot chỉ nói tên file thì tìm ở đây
      def place_folders
        [work_folder, (File.dirname(@tab.path) unless @tab.path.to_s.empty?)].compact.uniq
      end

      def open_place(path, beside)
        push('type' => 'message', 'role' => 'note', 'text' => "Không còn thấy #{File.basename(path)} ở chỗ cũ, có thể đã bị dời, đổi tên hoặc xoá.") unless Places.open(path, beside)
      end

      # Một khung trong SketchUp chỉ chạy một đoạn. Đang làm dở mà bấm nhầm thì không được mất việc
      def reset_chat
        return push('type' => 'message', 'role' => 'note', 'text' => BUSY_NEW) if working_here?

        @tab.data = Store.start_over(@tab.data)
        @tab.save
        @tab.plan = @tab.planned = false
        push_state
      end

      # ---- đoạn chat cũ của file này, chỉ hiện khi đoạn đang mở còn trống

      def old_list
        @tab.data['old'].map { |chat| old_title(chat) }
      end

      def old_title(chat)
        first = chat['log'].find { |m| m['role'] == 'user' } || chat['log'].first
        { 'at' => chat['at'], 'title' => first['text'][0, 80] }
      end

      def open_old(index)
        chat = @tab.data['old'][index]
        return if working_here? || chat.nil?

        rest = @tab.data['old'].reject.with_index { |_, i| i == index }
        @tab.data = Store.start_over(@tab.data.merge('old' => rest)).merge(chat.reject { |k, _| k == 'at' })
        @tab.save
        push_state
      end

      def delete_old(index)
        return unless @tab.data['old'][index]

        @tab.data['old'].delete_at(index)
        @tab.save
        push_state
      end

      def pick_model(choice)
        # Đang cài hoặc đang đăng nhập mà đổi hãng thì việc đó bị cắt ngang
        return push_state if busy_reason

        before = @engine
        @engine, @model = engine_for(choice)
        Store.save_setting('model', "#{@engine.id}:#{@model}")
        push_models
        return if @engine.id == before.id

        add_log('note', "Chuyển sang #{@engine.label}. #{@engine.label} không thấy phần chat trước với #{before.label}.") unless @tab.data['log'].empty?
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

      # ---- quy tắc chung

      # Bộ quy tắc mà hãng đang giữ trong cuộc trò chuyện này
      def keep_rules(record)
        @work.data['rules'] = @work.data['rules'].to_h.merge(@engine.id => record)
      end

      def doubt_guide
        told = @work.data['huong_dan'].to_h
        @work.data['huong_dan'] = told.merge(@engine.id => told[@engine.id] - [Shared.app]) if @guided
      end

      # Lượt hỏng thì không chắc hãng đã nhận, lượt sau gửi lại
      def doubt_rules
        doubt_guide
        @work.data['quy_chuan'] = @work.data['quy_chuan'].to_h.merge(@engine.id => @old_standards) if @old_standards
        keep_rules(Rules.unsure(@work.data['rules'].to_h[@engine.id], @rules_sent))
      end

      # size: số ký tự gửi kèm khi có quy tắc, để người dùng biết nặng nhẹ
      def push_rules(error = nil)
        push('type' => 'rules', 'list' => Rules.list, 'size' => Rules.own_block.size, 'error' => error)
      end

      def change_rules
        yield
        push_rules
      rescue Rules::BadRule => e
        push_rules(e.message)
      rescue SystemCallError => e
        push_rules("Chưa lưu được: #{e.message}")
      end

      # ---- kinh nghiệm (experience.rb)

      def push_notes(error = nil)
        push('type' => 'notes', 'list' => Experience.list.reverse, 'offers' => Experience.offers, 'size' => Experience.block.size, 'all' => Experience.all_sent?,
             'offering' => Experience.offering?, 'error' => error)
      end

      def change_notes
        yield
        push_notes
      rescue Experience::BadNote => e
        push_notes(e.message)
      rescue SystemCallError => e
        push_notes("Chưa lưu được: #{e.message}")
      end

      # ---- dạy bot bằng file .md (teach.rb): đọc, cho người dùng xem từng mục, họ bấm Thêm mới lưu

      # files: [[tên file, chữ trong file], ...]
      def teach(kind, files)
        @taught = []
        errors = files.size > Teach::MAX_FILES ? ["Mỗi lần tối đa #{Teach::MAX_FILES} file, chỉ đọc #{Teach::MAX_FILES} file đầu."] : []
        files.first(Teach::MAX_FILES).each do |name, words|
          found = kind == 'skills' ? [Teach.skill(name, words)] : Teach.items(words)
          errors << "#{name}: không thấy ý nào. Mỗi ý viết một dòng, đầu dòng có dấu gạch." if found.empty?
          @taught.concat(found)
        rescue Teach::BadFile => e
          errors << "#{name}: #{e.message}"
        end
        push('type' => 'taught', 'kind' => kind, 'items' => taught_items(kind), 'errors' => errors)
      end

      # Mỗi mục kèm lý do không nhận được (no), hoặc điều cần biết trước khi thêm (note)
      def taught_items(kind)
        case kind
        when 'rules' then @taught.zip(Rules.plan(@taught.map { |i| i['text'] })).map { |item, no| item.slice('text').merge('no' => no) }
        when 'notes' then @taught.zip(Experience.plan(@taught)).map { |item, no| item.slice('text', 'topic').merge('no' => no) }
        else
          have = Skills.list.map { |s| s['name'] }
          @taught.each_with_index.map do |skill, i|
            twice = @taught.first(i).any? { |s| s['name'] == skill['name'] }
            skill.slice('name', 'title', 'about').merge('no' => ('Trùng tên với file phía trên.' if twice), 'note' => ('Đã có kỹ năng trùng tên, bản cũ sẽ bị thay.' if have.include?(skill['name'])))
          end
        end
      end

      # picks: [[số thứ tự, mô tả người dùng ghi thêm], ...]
      def teach_add(kind, picks)
        chosen = picks.map { |index, about| [@taught.to_a[index.to_i], about.to_s] }.select(&:first)
        results = case kind
                  when 'rules' then Rules.add_all(chosen.map { |item, _| item['text'] })
                  when 'notes' then Experience.add_all(chosen.map(&:first))
                  else chosen.map { |skill, about| add_taught_skill(skill, about) }
                  end
        @taught = []
        push('type' => 'taught_done', 'kind' => kind, 'count' => results.count(nil), 'errors' => results.compact.uniq)
        push_rules
        push_notes
        push_skills
      rescue SystemCallError => e
        push('type' => 'taught_done', 'kind' => kind, 'count' => 0, 'errors' => ["Chưa lưu được: #{e.message}"])
      end

      def add_taught_skill(skill, about)
        Skills.write(skill['name'], skill['title'], about.strip.empty? ? skill['about'] : about, skill['body'])
        nil
      rescue RuntimeError, SystemCallError => e
        "#{skill['title']}: #{e.message}"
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

      def delete_skill(name)
        Skills.delete(name)
      rescue SystemCallError
        UI.messagebox('Skill đang được dùng. Đợi Claude trả lời xong rồi thử lại.')
      ensure
        push_skills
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
      # place: làm ở phần mềm, cửa sổ nào, chỉ bong bóng chung dùng. Phép cho hết lượt chỉ tính trong đúng cửa sổ đó
      def ask(kinds, files, detail, place = nil, &done)
        return done.call(true, true) if (tagged(kinds, place) - @allowed).empty?
        # Chốt cuối của cấp Toàn quyền: có chỗ nào còn hỏi thì trả lời không, chứ không để bot đứng chờ tới sáng
        if @gate&.full?
          Stash.note(@gate.full.turn, 'bo_qua', files.to_a.first.to_s, "cần người bấm cho phép #{kinds.join(', ')}")
          return done.call(false)
        end

        @question_id += 1
        @questions[@question_id] = { kinds: kinds, files: files, detail: detail, place: place, done: done }
        show unless @dialog&.visible?
        # Không tự bung khung ra che chỗ đang vẽ: dải mỏng hoặc bong bóng nhấp nháy, và nhắc thêm ở thanh trạng thái
        Sketchup.status_text = "VGD AI Chat đang chờ anh/chị cho phép. Bấm #{@dock.value['side'] == 'bubble' ? 'bong bóng chat' : 'dải mỏng ở mép cửa sổ'} để xem." if @dock.folded?
        waiting
        push_question(@question_id, @questions[@question_id]) if working_here?
      end

      # Đóng khung trong lúc bot đang chờ trả lời thì nhắc ở thanh trạng thái, vì bot sẽ chờ mãi
      def panel_closed
        @dock.close
        @pins.close
        stop_watching
        Sketchup.status_text = 'VGD AI Chat đang chờ anh/chị cho phép. Bấm nút VGD AIC để mở lại khung chat.' if @questions.any?
        Sketchup.status_text = "VGD AI Chat đang chờ quay lại tab #{@work.name} để làm tiếp." if @held.any?
      end

      def push_question(id, question)
        kinds = question[:kinds]
        push('type' => 'question', 'id' => id, 'title' => "Cho phép #{kinds.join(', ')}?", 'place' => question[:place], 'files' => question[:files],
             'detail' => question[:detail], 'permanent' => (kinds & Risk::PERMANENT).any?, 'again' => (kinds - Risk::REPEATABLE).empty?, 'comment' => (kinds & [Risk::COMMENT, Risk::RULE]).any?, 'rule' => kinds.include?(Risk::RULE))
      end

      # again: các loại việc trong câu hỏi này được phép tới hết lượt
      def answer(id, allowed, again = false)
        question = @questions.delete(id)
        return unless question

        @allowed |= tagged(question[:kinds] & Risk::REPEATABLE, question[:place]) if allowed && again
        waiting
        question[:done].call(allowed)
      end

      def tagged(kinds, place)
        kinds.map { |kind| [place, kind] }
      end
    end
  end
end
