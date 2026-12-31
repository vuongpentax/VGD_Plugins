# encoding: UTF-8

module VGD
  module AiChat
    # Phần của một đoạn chat dính tới điện thoại (phone.rb), đặt chồng lên Panel. Lượt bắt đầu từ điện thoại đi đúng đường của tin gõ ở máy tính:
    # cùng Gate, cùng câu hỏi, cùng model đang chọn. Câu hỏi hiện ở cả hai nơi, bấm nơi nào trước thì tính nơi đó.
    # Lượt nhắn ở máy tính thì ở lại máy tính, trừ khi bot cần hỏi mà không có ai ở máy: câu hỏi qua điện thoại, và phần còn lại của lượt cũng báo qua đó, tới khi có người trả lời ở máy.
    module PhoneRoom
      # Gửi kèm tin từ điện thoại, thay cho dòng báo tin có giọng nói
      NOTE = '[Người dùng nhắn từ điện thoại, không ngồi ở máy, có thể đọc bằng giọng nói nên tên và số có thể sai: chỗ nào vô lý thì hỏi lại. Họ chỉ thấy câu trả lời và ảnh khung nhìn chụp sau lần sửa cuối, ' \
             'không thấy màn hình, không mở được file. Trả lời gọn; việc có hình thì chụp lại trước khi trả lời. Làm ra file thì ghi đường dẫn đầy đủ, họ tự có nút để nhận]'.freeze

      # Trả nil khi đã bắt đầu, hoặc lý do chưa làm được
      def from_phone(text, images)
        why = phone_blocked
        return why if why

        catch_up if @tab.behind?
        by_phone { start_turn(text, images, true) }
      end

      def phone_go(mode)
        phone_blocked || by_phone { go(mode) }
      end

      # nil: đã đủ số đoạn
      def phone_new
        return @rooms.open_new if busy? || waiting?

        reset_chat if @tab.data['log'].any?
        self
      end

      def phone_answer(id, allowed, again)
        @pressed = true
        answer(id, allowed, again)
        nil
      ensure
        @pressed = false
      end

      # Câu hỏi của lượt nhắn ở máy tính vừa được gửi qua điện thoại
      def phone_takes
        @away = true
      end

      # Điện thoại có đang theo dõi lượt này không
      def phone_hears?
        @by_phone == true || @away == true
      end

      def phone_asking?(id)
        @questions.key?(id)
      end

      def phone_planned?
        @tab.planned == true && @turn.nil?
      end

      # Lượt điện thoại đang theo dõi còn chạy, không phải đang chờ bấm
      def phone_working?
        phone_hears? && !@turn.nil? && !asking?
      end

      def phone_status
        apps = %w[su max cad].map do |id|
          open = @links.of(id).windows
          "#{Links::NAMES[id]}: #{open.empty? ? 'chưa mở' : open.map { |window| "#{window.name}#{' (chưa lưu)' if window.changed}" }.join(', ')}"
        end
        _, level = Gate::MODES.find { |id, _| id == mode }
        [phone_doing, ("Tin đang chờ: #{queue.size}" if waiting?), "Đoạn chat: #{title}", *apps, "Model: #{@engine.label}, #{@engine.model_entry(@model).to_a[1]}", Quota.brief(@limits.value(@engine)), "Cấp độ quyền: #{level}", ("#{@engine.label} chưa đăng nhập hoặc chưa cài xong, phải làm ở máy tính" unless %w[ready checking].include?(@setup.state))].compact.join("\n")
      end

      def phone_doing
        @turn ? (asking? ? 'Đang chờ anh/chị cho phép, bấm nút ở câu hỏi trong khung này.' : 'Đang làm.') : 'Đang rảnh.'
      end

      # ---- các bảng chọn trên điện thoại (phone_menu.rb)

      def phone_level_id
        @level_later || mode
      end

      # Lời cảnh báo của cấp phải xác nhận mà chưa xác nhận lần nào
      def phone_level_warning(id)
        return BYPASS if id == 'bypassPermissions' && Store.settings['allow_bypass'] != true

        FULL if id == FullAccess::MODE && Store.settings['allow_full'] != true
      end

      # step: 'co' là vừa bấm đồng ý ở điện thoại, 'ngay' là dừng rồi làm tiếp bằng cấp mới. Trả :doi, :sau (đang làm nên để lượt sau), :ngay
      def phone_level(id, step)
        Store.save_setting({ 'bypassPermissions' => 'allow_bypass', FullAccess::MODE => 'allow_full' }.fetch(id), true) if step == 'co' && phone_level_warning(id)
        return :doi if phone_level_warning(id)

        working = busy? || board_moving?
        if working && step != 'ngay'
          @level_later = id
          return :sau
        end
        halt('Dừng để đổi cấp độ quyền.') if working
        @level_later = nil
        pick_mode(id)
        return :doi unless working

        board && !board.over? && can_go? ? go_board(board.stamp) : queue_from_phone(Phone::CONTINUE, [])
        :ngay
      end

      # [model đang dùng, danh sách theo hãng]
      def phone_models
        [@model_later || "#{@engine.id}:#{@model}", Engines.menu]
      end

      # Trả lời ghi vào bảng chọn
      def phone_model(choice)
        why = busy_reason
        return "#{why} Xong thì đổi được." if why && !@turn

        if @turn
          @model_later = choice
          return 'Đang làm dở, từ lượt sau sẽ đổi.'
        end
        pick_model(choice)
        %w[ready checking].include?(@setup.state) ? 'Đã đổi.' : "Đã đổi, nhưng #{@engine.label} chưa cài xong hoặc chưa đăng nhập, phải làm ở máy tính."
      end

      def phone_apps
        value = @links.craft_value
        value['office'] + value['design'] + value['list']
      end

      # App Craft cần một thư mục chung: chưa chọn thì lấy thư mục dự án. Trả lời ghi vào bảng chọn, nil là không có gì để nói
      def phone_app(id, on)
        app = phone_apps.find { |one| one['id'] == id }
        return unless app

        note = nil
        if on && @links.craft_value['list'].include?(app) && Craft.wrong_folder(Craft.folder)
          why = Craft.wrong_folder(work_folder)
          return "Chưa bật được #{app['name']}: #{why}. Chọn thư mục ở máy tính, nút App." if why

          Store.save_setting(Craft::FOLDER_SETTING, work_folder)
          note = "App Craft dùng thư mục #{work_folder}."
        end
        @links.turn(id, on)
        push_craft
        [note, ('Bot đang làm dở thì từ lượt sau mới có.' if busy?)].compact.join(' ').then { |words| words.empty? ? nil : words }
      end

      def phone_app_on?(id)
        phone_apps.any? { |app| app['id'] == id && app['on'] }
      end

      def phone_apps_off
        on = phone_apps.select { |app| app['on'] }
        on.each { |app| @links.turn(app['id'], false) }
        push_craft
        "Đã tắt #{on.size} app.#{' Bot đang làm dở thì từ lượt sau mới áp dụng.' if busy?}"
      end

      # Mở app mà bot chưa được dùng thì bật luôn (chủ dự án chọn, 31/12/2026). Trả câu kể lại, nil là không đổi gì
      def phone_app_for_bot(id)
        app = phone_apps.find { |one| one['id'] == id }
        return if app.nil? || app['on']

        note = phone_app(id, true)
        phone_app_on?(id) ? ["Đã bật #{app['name']} cho bot dùng", note&.chomp('.')].compact.join('. ') : note
      end

      # Chỗ có cửa sổ của app Craft; phần mềm khác thì Windows tự biết chỗ
      def phone_app_program(id)
        app = @links.of(id)
        app.window_program if app.respond_to?(:window_program)
      end

      # File lượt vừa rồi làm ra (chuyen_file.rb)
      def phone_made
        return [] unless @began_at

        log = @tab.data['log'].to_a
        told = log[(log.rindex { |line| line['role'] == 'user' } || 0)..-1].select { |line| %w[assistant note].include?(line['role']) }.map { |line| line['text'].to_s }
        Courier.fresh(told, phone_folders, @began_at)
      end

      # File đang mở ở một phần mềm mà còn chỗ chưa lưu
      def phone_unsaved?(file)
        @links.windows.any? { |window| window.changed && same?(window.path, file) }
      end

      def quota_changed
        push_limits
      end

      # Phần mềm để mở, để xem: ba phần mềm chính và app đang bật
      def phone_programs
        JobsRoom::BIG + phone_apps.select { |app| app['on'] && ManHinh::STARTS.key?(app['id']) }.map { |app| app['id'] }
      end

      # File các đoạn chat đã làm, mới nhất đứng đầu
      def phone_files
        ([@tab.data] + Dir.glob(File.join(Store.chats, '*.json')).sort_by { |file| -File.mtime(file).to_f }.first(12).map { |file| Store.peek(file).to_h })
          .flat_map { |data| data['cac_tep'].to_a }.map(&:to_s).uniq(&:downcase)
      rescue SystemCallError
        []
      end

      def phone_folders
        place_folders.select { |folder| File.directory?(folder) }
      end

      def phone_opened?(app)
        !JobsRoom::BIG.include?(app) || @links.of(app).windows.any?
      end

      # Đã nối được với khung chat, đang mở đúng file nếu có
      def phone_ready(app, file)
        @links.look
        open = @links.of(app).windows
        file ? open.any? { |window| window.name.casecmp?(file) } : open.any?
      end

      # Cửa sổ bot đang làm, không thì cửa sổ người dùng vừa dùng
      def phone_window_pid
        rooms = [self, *(@rooms.phone_working.select { |room| room.job_of?(self) } if board)].compact
        rooms.map(&:phone_working_pid).compact.first || front&.pid
      end

      def phone_working_pid
        @at_window if @turn
      end

      # Khối nhận ảnh khung nhìn do chính phần mềm vẽ, nil là không có
      def phone_view(app, pid)
        window = @links.windows.find { |one| one.app == app && one.pid == pid }
        return yield(nil) unless window && JobsRoom::BIG.include?(app)

        @links.order(window, 'vgd/goc_nhin', {}) { |result| yield(result['anh'].to_s.empty? ? nil : result['anh'].unpack1('m')) }
      end

      # Câu trả lời cuối của đoạn này
      def phone_last
        @tab.data['log'].to_a.reverse.find { |line| line['role'] == 'assistant' }&.fetch('text', nil)
      end

      def phone_can_undo?
        @turn.nil? && @tab.undo.ready?
      end

      def phone_undo_others
        @tab.undo.others
      end

      def phone_undo
        return false unless phone_can_undo?

        undo_turn(true)
        true
      end

      # Lượt này do điện thoại nhắn
      def phone_asked?
        @asked_by_phone == true
      end

      # Vì sao lượt vừa rồi hỏng, nil là không hỏng. again: gửi lại y nguyên được, resets: giờ mở lại hạn mức
      def phone_trouble
        return if @trouble.nil? || @turn

        limit, login = @trouble =~ KeepGoing::LIMIT, @trouble =~ /[Đđ]ăng nhập/
        { why: @trouble, again: !@last_turn.nil? && !limit, login: !login.nil?, model: !limit.nil? || @trouble =~ /model/, resets: (opens_at if limit) }
      end

      # Phần mềm bot cần mà chưa mở, ở lượt vừa rồi
      def phone_closed_app
        @closed_app unless @turn
      end

      # Bot vừa tự mở phần mềm đó, không phải đang chờ ai mở
      def phone_opening?
        @opened_app == true
      end

      # Gửi lại đúng tin vừa hỏng
      def phone_retry
        return false if @last_turn.nil? || busy?

        text, images = @last_turn
        queue_from_phone(text, images)
      end

      # Vừa bật hay tắt nối điện thoại thì cửa sổ phải biết ngay, vì đang nối thì nó không tự tắt
      def look_now
        @rooms.opened(@links.windows.size)
      end

      BYPASS = Chat::BYPASS_WARNING
      FULL = Chat::FULL_WARNING

      private

      # Lượt nhắn từ điện thoại, hoặc đang được trả lời ở điện thoại: câu hỏi gửi thẳng qua đó, khỏi chờ xem có ai ở máy
      def phone_first?
        phone_hears?
      end

      def phone
        @rooms.phone
      end

      def phone_blocked
        return 'Máy đang làm dở việc khác trong đoạn chat này.' if busy?
        return "#{@engine.label} trên máy tính chưa cài xong hoặc chưa đăng nhập, phải làm ở máy tính." unless %w[ready checking].include?(@setup.state)

        rival = Shared.rival
        "Bot đang trả lời trong #{Shared.name(rival['app'])} trên máy tính. Chờ bên đó xong rồi nhắn lại." if rival
      end

      def by_phone
        @small = []
        @notes = @drawn = nil
        @next_by_phone = true
        @phone_error = false
        yield
        @turn || @phone_error ? nil : 'Chưa bắt đầu được, nhắn lại giúp.'
      ensure
        @next_by_phone = false
      end

      def start_turn(text, images, spoken = false, files = [])
        @by_phone = @asked_by_phone = @next_by_phone == true
        @away = false
        @began_at = Time.now
        @trouble = @closed_app = @opened_app = @at_window = nil
        # Có tệp kèm thì không gửi lại y nguyên được, chỉ làm tiếp
        @last_turn = files.empty? ? [text, images] : nil
        super
      end

      # Bên kia vừa giành chỗ: tin nằm lại ở điện thoại, không ghi đè chữ đang gõ dở ở máy tính
      def wait_for(rival, sent)
        super unless @by_phone
      end

      def build_prompt(text, images, spoken, attached)
        @by_phone ? "#{super(text, images, false, attached)}\n#{NOTE}" : super
      end

      # Mọi lời của lượt đều qua đây. Lỗi lúc mới bắt đầu thì tới sau khi lượt đã đóng
      def add_log(role, text, tab = @tab, sent = [], more = {})
        more = more.merge('dt' => true) if role == 'user' && @by_phone
        super
        @trouble = text if role == 'error' && tab.equal?(@work)
        return unless tab.equal?(@work) && (phone_hears? || @next_by_phone)

        @phone_error = true if role == 'error'
        phone&.wrote(self, role, text)
      end

      def ask(kinds, files, detail, place = nil, &done)
        before = @question_id
        super
        return unless phone && @question_id != before && @questions.key?(@question_id)

        names = files.to_a.map { |file| File.basename(file.to_s) }
        question = { title: "Cho phép #{kinds.join(', ')}?", place: place.to_h.values_at('app', 'file').compact.reject(&:empty?).join(', '), files: files, detail: readable(detail),
                     permanent: (kinds & Risk::PERMANENT).any?, again: (kinds - Risk::REPEATABLE).empty?, short: [kinds.join(', '), (names.first if names.size == 1)].compact.join(' ') }
        phone_first? ? phone.ask(self, @question_id, question, !@by_phone) : phone.later(self, @question_id, question)
      end

      # Các việc gửi cho Office, Corel, Photoshop là một khối JSON: trên điện thoại thì viết mỗi việc một dòng
      def readable(detail)
        jobs = JSON.parse(detail)['cac_viec']
        return detail unless jobs.is_a?(Array) && jobs.all?(Hash)

        jobs.each_with_index.map { |job, i| "#{i + 1}. #{job['viec']}#{': ' if job.size > 1}#{job.reject { |key, _| key == 'viec' }.map { |key, value| "#{key} #{value.is_a?(String) ? value : JSON.generate(value)}" }.join(', ')}" }.join("\n")
      rescue JSON::ParserError, TypeError, NoMethodError
        detail
      end

      def answer(id, allowed, again = false)
        if phone_hears? && @questions.key?(id)
          phone&.answered(self, id, allowed)
          back_at_pc unless @by_phone || @pressed
        end
        super
      end

      # Vừa có người trả lời ở máy
      def back_at_pc
        @away = false
        phone&.forget(self)
      end

      def over
        super
        phone_hears? ? phone&.over(self) : (phone&.ending(self) unless @stopped || job?)
        @by_phone = @away = false
        # Đổi cấp, đổi model lúc bot đang làm thì tới đây mới áp dụng
        UI.start_timer(0, false) { apply_later } if @level_later || @model_later
      end

      # Không có ai ở máy thì nhờ thẳng chương trình cửa sổ mở, trang ở máy có thể đang đóng
      def open_program(id)
        @closed_app, @opened_app = id, true
        return super unless phone&.on? && ManHinh.able?

        ManHinh.start(id) { |said| add_log('note', "Chưa mở được #{ManHinh.label(id)}: #{said['loi']}") if said['loi'] }
      end

      def apply_later
        return if @turn

        level, choice = @level_later, @model_later
        @level_later = @model_later = nil
        pick_mode(level) if level
        pick_model(choice) if choice
      end

      # Gọi sau mỗi lần bot sửa xong một cửa sổ
      def about(tab, window)
        phone&.changed(self) if phone_hears? && @turn
        super
      end

      def new_tools
        super.tap do |tools|
          tools.on_picture = ->(kind, data) { phone&.picture(self, kind, data) if phone_hears? }
          tools.on_closed = ->(app) { @closed_app = app }
        end
      end

      def push_state
        super
        push(phone.value) if phone
      end

      def add_callbacks
        super
        { 'phone' => -> { push(phone.value) }, 'phone_code' => -> { phone.new_code }, 'phone_cancel' => -> { phone.cancel }, 'phone_unpair' => -> { phone.unpair } }
          .each { |name, run| @dialog.add_action_callback(name) { |_| run.call } }
        @dialog.add_action_callback('phone_folder') { |_| phone.pick_folder }
        @dialog.add_action_callback('phone_link') { |_, text| phone.connect(text.to_s) }
        @dialog.add_action_callback('phone_sure') { |_, yes| phone.sure(yes == true) }
        @dialog.add_action_callback('phone_on') { |_, on| phone.turn(on == true) }
        @dialog.add_action_callback('phone_open') { |_, where| UI.openURL(Phone::LINKS[where]) if Phone::LINKS.key?(where) }
      end
    end

    Panel.prepend(PhoneRoom)
  end
end
