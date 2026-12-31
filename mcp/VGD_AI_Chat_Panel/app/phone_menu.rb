# encoding: UTF-8

module VGD
  module AiChat
    # Điều khiển khung chat từ điện thoại bằng nút: cấp độ quyền, model, app, mở phần mềm và file, chụp cửa sổ, đổi đoạn chat, bản cũ.
    # Bảng chọn dùng chung cách của câu xin phép (Phone#offer): mã ngẫu nhiên, chỉ tài khoản đã ghép bấm được, để lâu thì hỏi lại, mở lại khung chat là hết hiệu lực.
    # Khối của bảng trả chữ thì bảng đóng lại với chữ đó, trả {html, choices} thì bảng đổi tại chỗ và bấm tiếp được.
    class Phone
      # Ảnh /chup: cạnh dài nhất, độ nét JPEG. Telegram tự nén ảnh lớn hơn
      SHOT = [2400, 85].freeze
      RECENT = 8
      FILES = { 'skp' => 'su', 'max' => 'max', 'dwg' => 'cad', 'dxf' => 'cad', 'docx' => 'word', 'xlsx' => 'excel', 'pptx' => 'ppt', 'cdr' => 'corel', 'ai' => 'illus', 'psd' => 'ps', 'pln' => 'arch', 'layout' => nil }.freeze
      # Tìm file theo tên: sâu chừng này thư mục, xem tối đa chừng này file
      DEEP = 4
      LOOK = 20_000
      # Phần mềm mở quá chừng này giây mà chưa dùng được thì báo
      OPENING = 240

      private

      def list_commands
        @line.post('setMyCommands', 'commands' => COMMANDS.map { |name, about| { 'command' => name, 'description' => about } }, 'scope' => { 'type' => 'chat', 'chat_id' => owner })
      end

      # Mỗi loại bảng chọn chỉ còn một cái bấm được: mở lại thì cái cũ mất nút
      def menu(kind, page, &run)
        old = @menus[kind]
        settle_ask(old, nil) if old && @asks.key?(old)
        offer(page[:html], page[:choices], wide: page[:wide] || 1, &run)
        @menus[kind] = @asks.keys.last
        # Bấm mà không có gì để đổi thì bảng giữ nguyên nút
        @asks[@menus[kind]][:stay] = true
      end

      def bold(text)
        "<b>#{PhoneLink::Words.safe(text)}</b>"
      end

      def safe(text)
        PhoneLink::Words.safe(text)
      end

      # ---- /trangthai

      def status_menu
        here = room
        choices = { 'quyen' => 'Cấp độ quyền', 'model' => 'Model', 'app' => 'App', 'mo' => 'Mở phần mềm', 'chup' => 'Chụp cửa sổ', 'nhatky' => 'Nhật ký', 'doan' => 'Đoạn chat' }
        choices['dung'] = 'Dừng việc đang làm' if here.busy? || here.moving? || here.board_moving?
        choices['lui'] = 'Hoàn tác cả lượt' if here.phone_can_undo?
        menu('trangthai', html: safe(here.phone_status), choices: choices, wide: 2) do |key|
          case key
          when 'quyen' then level_menu
          when 'model' then model_menu
          when 'app' then app_menu
          when 'mo' then open_menu('')
          when 'chup' then shot
          when 'nhatky' then diary_menu
          when 'doan' then room_menu
          when 'dung' then stop
          when 'lui' then undo_menu
          end
          key == 'dung' ? 'Đã bấm dừng' : nil
        end
        here.board_again
      end

      def undo_menu
        here = room
        others = here.phone_undo_others
        offer("#{bold('Hoàn tác cả lượt vừa rồi?')}#{"\nTừ lúc bot bắt đầu sửa có #{others} thao tác khác xen vào, các thao tác đó cũng bị bỏ theo." if others.positive?}", { '1' => 'Hoàn tác', '0' => 'Thôi' }) do |key|
          next 'Giữ nguyên' if key == '0'

          here.phone_undo ? 'Đang hoàn tác' : 'Không hoàn tác được nữa'
        end
      end

      # ---- /quyen

      def level_menu
        menu('quyen', level_page, &method(:pick_level))
      end

      def level_page(note = nil)
        now = room.phone_level_id
        lines = Gate::MODES.map { |id, name, about| "#{id == now ? '• ' : ''}#{bold(name)}#{' (đang dùng)' if id == now}: #{safe(about)}" }
        { html: [bold('Cấp độ quyền'), *lines, (safe(note) if note)].compact.join("\n"), choices: Gate::MODES.reject { |id, _| id == now }.map { |id, name, _| [id, name] }.to_h, wide: 2 }
      end

      # Cấp phải xác nhận lần đầu thì hỏi ngay trên điện thoại (chủ dự án đồng ý, 31/12/2026)
      def pick_level(key)
        id, step = key.split('!', 2)
        return level_page if id == 'thoi'

        warning = room.phone_level_warning(id)
        return { html: "#{bold("Bật #{Gate::MODES.assoc(id)[1]}?")}\n\n#{safe(warning)}", choices: { "#{id}!co" => 'Bật', 'thoi' => 'Thôi' }, wide: 2 } if warning && step.nil?

        case room.phone_level(id, step)
        when :sau
          name = Gate::MODES.assoc(id)[1]
          { html: "Lượt đang chạy vẫn theo cấp cũ, từ lượt sau sẽ là #{bold(name)}.", choices: { "#{id}!ngay" => "Dừng, rồi làm tiếp bằng #{name}" } }
        when :ngay then "Đã đổi sang #{Gate::MODES.assoc(id)[1]} và đang làm tiếp"
        else level_page('Đổi rồi. Áp dụng cho cả tin nhắn ở máy tính trong cùng thư mục dự án.')
        end
      end

      # ---- /model

      def model_menu(engine = nil)
        menu('model', model_page(engine)) { |key| pick_model(key) }
      end

      # Mã model có thể dài hơn chỗ Telegram cho, nên nút chỉ mang số thứ tự
      def model_page(engine = nil, note = nil)
        now, groups = room.phone_models
        group = groups.find { |one| one['id'] == (engine || now.split(':').first) } || groups.first
        @model_keys = {}
        choices = group['models'].each_with_index.map do |(choice, name, full), i|
          @model_keys["m#{i}"] = choice
          ["m#{i}", "#{'• ' if choice == now}#{name}#{" (#{full})" if full && !name.include?(full)}"]
        end.to_h
        groups.each { |one| choices["h#{one['id']}"] = "#{one['label']}..." unless one.equal?(group) }
        { html: [bold("Model của #{group['label']}"), 'Dấu • là đang dùng.', note && safe(note)].compact.join("\n"), choices: choices, wide: 1 }
      end

      def pick_model(key)
        return model_page(key[1..-1]) if key.start_with?('h')

        note = room.phone_model(@model_keys[key])
        model_page(nil, note)
      end

      # ---- /app

      def app_menu
        menu('app', app_page) do |key|
          id, on = key.split('!', 2)
          app_page(room.phone_app(id, on == '1'))
        end
      end

      def app_page(note = nil)
        apps = room.phone_apps
        lines = apps.map { |app| "#{app['on'] ? '• ' : ''}#{safe(app['name'])}: #{app['on'] ? 'đang bật' : 'tắt'}#{safe(", #{app['problem']}") if app['on'] && app['problem']}" }
        lines << 'Máy chưa cài app nào khung chat dùng được.' if apps.empty?
        { html: [bold('App bot được dùng'), 'SketchUp, 3ds Max, AutoCAD thì lúc nào cũng dùng được.', *lines, (safe(note) if note)].compact.join("\n"),
          choices: apps.map { |app| ["#{app['id']}!#{app['on'] ? 0 : 1}", "#{app['on'] ? 'Tắt' : 'Bật'} #{app['name']}"] }.to_h, wide: 2 }
      end

      # ---- /mo

      # words: tìm file có tên này. Bỏ trống thì đưa phần mềm và các file gần đây
      def open_menu(words)
        files = words.empty? ? recent_files : find_files(words)
        return say("Không thấy file nào tên có \"#{words}\" trong thư mục dự án và quanh các file đã làm. Để file trong thư mục dự án, hoặc nhắn tên khác.") if files.empty? && !words.empty?

        keys = files.each_with_index.map { |file, i| ["f#{i}", file] }.to_h
        choices = keys.transform_values { |file| "#{File.basename(file)} (#{File.basename(File.dirname(file))})" }
        room.phone_programs.each { |app| choices["p#{app}"] = "Mở #{ManHinh.label(app)}" } if words.empty?
        html = [bold(words.empty? ? 'Mở gì?' : "File có \"#{words}\""), ('Mở thẳng file thì khỏi vướng màn hình chào của SketchUp. Tìm file khác thì nhắn /mo rồi tên file.' if words.empty?)].compact.join("\n")
        menu('mo', html: html, choices: choices) do |key|
          key.start_with?('f') ? open_file(keys[key]) : open_program(key[1..-1])
        end
      end

      def recent_files
        found = room.phone_files.select { |file| FILES.key?(ending(file)) && File.file?(file) }
        found |= room.phone_folders.flat_map { |folder| Dir.glob(File.join(escape(folder), '*')).select { |file| FILES.key?(ending(file)) } }.sort_by { |file| -File.mtime(file).to_f }
        found.uniq(&:downcase).first(RECENT)
      rescue SystemCallError
        found.to_a.first(RECENT)
      end

      def find_files(words)
        parts = plain(words).split
        seen = 0
        near = room.phone_folders | room.phone_files.map { |file| File.dirname(file) }
        near.flat_map do |folder|
          (0..DEEP).flat_map { |deep| Dir.glob(File.join(escape(folder), *(['*'] * deep), '*.{skp,max,dwg,dxf,docx,xlsx,pptx,cdr,ai,psd,pln,layout}'), File::FNM_CASEFOLD).tap { |list| seen += list.size } unless seen > LOOK }.compact
        end.uniq(&:downcase).select { |file| parts.all? { |part| plain(File.basename(file)).include?(part) } }.sort_by { |file| -File.mtime(file).to_f }.first(RECENT)
      rescue SystemCallError
        []
      end

      # Gõ không dấu cũng tìm được
      def plain(text)
        text.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').tr('đĐ', 'dD').downcase
      end

      def escape(folder)
        folder.gsub(/[\[\]{}*?\\]/) { |mark| "\\#{mark}" }
      end

      def ending(file)
        File.extname(file).delete('.').downcase
      end

      def open_file(file)
        return 'File đó không còn' unless Places.open(file, false)

        wait_for_app(FILES[ending(file)], File.basename(file))
        "Đang mở #{File.basename(file)}"
      end

      def open_program(app)
        ManHinh.start(app) { |said| say("Chưa mở được #{ManHinh.label(app)}: #{said['loi']}") if said['loi'] }
        wait_for_app(app, nil)
        "Đang mở #{ManHinh.label(app)}"
      end

      # Chờ phần mềm lên rồi báo
      def wait_for_app(app, file, &after)
        # App khác thì khung chat không chờ nối, mở ra là dùng được
        return unless JobsRoom::BIG.include?(app)

        started, here = now, room
        # Trong lúc mở có hộp thoại chặn thì báo (phone_watch.rb)
        (@opening ||= []) << app
        timer = UI.start_timer(3, true) do
          ready = here.phone_ready(app, file)
          next if !ready && now - started < OPENING

          UI.stop_timer(timer)
          @opening.delete(app)
          next unless on?
          next after.call(ready) if after

          ready ? say("#{ManHinh.label(app)} đã mở#{" #{file}" if file}, nhắn việc được rồi.") : app_stuck(app)
        end
      end

      def app_stuck(app)
        say("#{ManHinh.label(app)} mở lâu quá mà chưa dùng được. Gửi ảnh cửa sổ để xem nó đang vướng gì.")
        shot([app])
      end

      # ---- /chup

      # Cửa sổ bot đang làm, hoặc cửa sổ người dùng vừa dùng; các cửa sổ khác thì có nút
      def shot(apps = ManHinh::NAMES.keys)
        here = room
        ManHinh.windows(apps) do |windows, locked|
          next say('Chưa thấy phần mềm nào đang mở. Mở thì nhắn /mo.') if windows.empty?

          first = windows.find { |window| window.pid == here.phone_window_pid } || windows.first
          shoot(first, here, locked)
          rest = windows - [first]
          next if rest.empty?

          keys = rest.each_with_index.map { |window, i| ["c#{i}", window] }.to_h
          menu('chup', html: 'Đang mở thêm:', choices: keys.transform_values { |window| "Chụp #{window.name}" }) do |key|
            shoot(keys[key], here, locked)
            nil
          end
        end
      end

      def shoot(window, here, locked = false)
        ManHinh.shoot(window.pid, *SHOT, true) do |data, why|
          next unless on?
          next send_shot(data, window.name, window) if data

          # Ba phần mềm chính tự vẽ được khung nhìn, dù cửa sổ đang bị khoá hay thu nhỏ
          here.phone_view(window.app, window.pid) do |view|
            next say("Chưa chụp được #{window.name}: #{why}.#{' Máy đang khoá màn hình.' if locked}") unless view

            send_shot(view, "Khung nhìn #{window.name} (cả cửa sổ thì chưa chụp được: #{why})", window)
          end
        end
      end

      def send_shot(data, words, _window = nil)
        kind = data.start_with?("\x89PNG".b) ? %w[anh.png image/png] : %w[anh.jpg image/jpeg]
        send_file(*kind, data, 'sendPhoto', 'photo', 'caption' => PhoneLink::Words.short(words, 900)) do |error|
          send_file(*kind, data) if error.is_a?(PhoneLink::Telegram::Refused)
        end
      end

      # ---- /doan

      def room_menu
        rooms = @rooms.talks
        return say("Chỉ có một đoạn chat đang mở: #{rooms.first.title}. Mở thêm thì /moi.") if rooms.size < 2

        here = room
        keys = rooms.map { |one| [one.id, one] }.to_h
        states = { 'work' => 'đang làm', 'ask' => 'đang hỏi', 'done' => 'vừa xong' }
        choices = keys.transform_values { |one| "#{'• ' if one.equal?(here)}#{PhoneLink::Words.short(one.title, 40)}#{" (#{states[one.state]})" if states[one.state]}" }
        menu('doan', html: "#{bold('Nói chuyện với đoạn nào?')}\nDấu • là đoạn đang nói. Các đoạn khác vẫn làm tiếp.", choices: choices) do |id|
          one = @rooms.find(id)
          next 'Đoạn đó đã đóng' unless one

          @room_id = one.id
          last = one.phone_last
          say(last) if last
          "Đang ở đoạn: #{one.title}"
        end
      end

      # ---- /nhatky

      def diary_menu
        menu('nhatky', diary_page) do |key|
          if %w[bat tat].include?(key)
            room.diary_turn(key == 'bat')
            diary_page
          else
            send_diary(key)
            nil
          end
        end
      end

      def diary_page
        list = Diary.list(RECENT)
        about = Diary.on? ? 'Đang bật: bot sửa gì trong phần mềm thì chụp lại, xong lượt thì ghép thành video.' : 'Đang tắt. Bật thì từ việc sau mới có.'
        { html: [bold('Nhật ký màn hình'), about, ('Bấm một cuốn để nhận video qua Telegram.' if list.any?)].compact.join("\n"),
          choices: { (Diary.on? ? 'tat' : 'bat') => (Diary.on? ? 'Tắt nhật ký' : 'Bật nhật ký') }.merge(list.map { |one| [one['ma'], "#{one['luc'][0, 5]} #{one['luc'][-5, 5]}, #{one['buoc']} bước: #{one['ten']}"] }.to_h) }
      end

      def send_diary(id)
        one = Diary.find(id) && Diary.about(Diary.find(id))
        return say('Nhật ký đó không còn.') unless one
        return say('Cuốn này đang ghi hoặc đang ghép, lát nữa bấm lại.') if one['dang']

        words = "#{one['luc']}, #{one['buoc']} bước, #{one['app'].join(', ')}"
        unless one['phim']
          say("Máy này chưa làm được video#{": #{one['loi']}" if one['loi']}. Các bước đã ghi:")
          return send_file('nhat_ky.txt', 'text/plain', one['dong'].join("\n"))
        end

        say("Đang gửi video #{Stash.human(File.size(one['phim']))}.", silent: true)
        send_file('nhat_ky.mp4', 'video/mp4', File.binread(one['phim']), 'sendVideo', 'video', 'caption' => words, 'supports_streaming' => 'true') do |error|
          say('Chưa gửi được video, mạng ở máy tính có thể đang yếu. Bấm lại để gửi lần nữa.') if error
        end
      end

      # ---- /bancu

      def kept_menu
        rows = Stash.list(60).select { |row| row['ban'] }.first(RECENT)
        return say('Chưa có bản cũ nào. Bật Toàn quyền thì file bị đè, xoá được cất lại trước.') if rows.empty?

        keys = rows.map { |row| [row['id'], row] }.to_h
        choices = keys.transform_values { |row| "#{File.basename(row['goc'])}, #{row['luc'][0, 5]} #{row['luc'][-8, 5]}" }
        menu('bancu', html: "#{bold('Lấy lại bản cũ nào?')}\nFile đang có ở chỗ đó cũng được cất trước khi thay. Đang chiếm #{Stash.human(Stash.total)}, xem hết ở máy tính, mục Bản cũ.", choices: choices) do |id|
          Stash.give_back(id).chomp('.')
        rescue StandardError => e
          e.message.chomp('.')
        end
      end
    end
  end
end
