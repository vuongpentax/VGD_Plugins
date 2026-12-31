# encoding: UTF-8
require 'json'
require 'fileutils'
%w[ban may].each { |name| require File.join(__dir__, 'cap_nhat', "#{name}.rb") }

module VGD
  module AiChat
    # Báo có bản mới và cập nhật khi người dùng bấm, ở trang (ui/update.js) hoặc trên Telegram. Không bao giờ tự cài khi chưa ai bấm, và bot không có công cụ nào gọi được phần này.
    # Việc thay tệp do trình cài nằm trong gói mới làm (cap_nhat/cai.rb), vì khung chat đang chạy thì không tự thay mình được. Ở đây: dò, tải, kiểm gói, chờ bot rảnh, giao việc rồi tắt; lúc mở lại thì báo kết quả.
    # Gọi GitHub không kèm gì của người dùng. Lời phát hành chỉ hiện cho người dùng đọc, không đưa cho bot.
    class Updater
      SETTING = 'cap_nhat'.freeze
      # Sau khi mở chừng này giây thì dò lần đầu, rồi cách chừng này giây dò lại
      FIRST = 15
      EVERY = 6 * 3600
      # Bấm Để sau thì chừng này giây mới nhắc lại đúng bản đó
      LATER = 24 * 3600
      # Bot rảnh liền chừng này giây rồi mới tắt để cài
      CALM = 3
      # Trình cài mở lên trong chừng này giây, không thì thôi, khung chat vẫn chạy
      OPENING = 40
      # Còn phần chờ phần mềm đóng: chừng này giây xem một lần
      LOOK = 2
      # Tệp giao việc để lâu hơn chừng này giây là của lần cài bị tắt ngang
      INSTALLING = 1200
      WAIT = 60
      DOWNLOAD = 180
      RESTART = { 'may' => 'desktop', 'dt' => 'cung_windows' }.freeze

      # Bản mới hơn đang có, nil là không có
      attr_reader :found

      # Khối: tắt khung chat
      def initialize(rooms, &quit)
        @rooms, @quit = rooms, quit
        @stage = 'cho'
        @got = Queue.new
        @next_check = now + (Updates.first || FIRST)
        @shown = {}
        FileUtils.rm_f(path('bat_dau'))
        look_for_waiting
      end

      def alive?
        @thread&.alive? == true
      end

      # ---- trang

      def value
        { 'type' => 'update', 'stage' => @stage, 'now' => VERSION, 'trial' => trial?, 'error' => @error, 'new' => (about(@found) if @found), 'quiet' => quiet?,
          'done' => @done, 'waiting' => names(@waiting.to_a), 'open' => names(@open_apps.to_a) }
      end

      # by_hand: người dùng bấm. Khối (nếu có) nhận kết quả khi dò xong
      def check(by_hand = false, &done)
        return done&.call if %w[tai hen cai].include?(@stage)

        @after = done if done
        @by_hand = by_hand || (@stage == 'do' && @by_hand)
        return if @stage == 'do'

        @stage, @error = 'do', nil
        show if by_hand
        work { [:list, JSON.parse(fetch(Updates.api, Updates::LIST, WAIT).force_encoding('UTF-8'))] }
      end

      # by: 'may' bấm ở máy tính, 'dt' bấm trên điện thoại. Trả lời để ghi vào nút trên điện thoại
      def start(by)
        return 'Đang cập nhật rồi' if %w[tai hen cai].include?(@stage)
        return 'Đang là bản mới nhất rồi' unless @found

        @by, @stage, @error = by, 'tai', nil
        release = @found
        show
        work { [:pack, get_pack(release)] }
        "Đang tải #{release.version}"
      end

      def cancel
        return unless %w[tai hen].include?(@stage)

        @stage = 'co'
        # Kết quả của lần tải dở tới sau thì bỏ
        @turn = @turn.to_i + 1
        show
      end

      def later
        return unless @found

        remember('de_sau' => { 'ban' => @found.version, 'toi' => Time.now.to_i + LATER })
        show
      end

      def trial=(on)
        remember('thu' => on)
        return show if %w[tai hen cai].include?(@stage)

        @found = nil
        @stage = 'cho'
        check(true)
      end

      # Người dùng đã đọc kết quả lần cập nhật
      def seen
        @done = nil
        show
      end

      # Trang của bản này hiện được rồi: trình cài đang chờ biết điều đó
      def page_ready
        Store.write_json(path('song.json'), 'ban' => VERSION) if File.file?(path('viec.json'))
      end

      # ---- vòng chạy chính

      def tick
        take(*@got.pop) until @got.empty?
        check if now > @next_check
        go_when_calm if @stage == 'hen'
        hand_over if @stage == 'cai'
        return if now < @look_at.to_f

        @look_at = now + LOOK
        read_result
        put_in_waiting if @waiting.to_a.any? && !%w[tai hen cai].include?(@stage)
      end

      private

      def now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def folder
        @folder ||= File.join(Store.root, 'cap_nhat').tap { |dir| FileUtils.mkdir_p(dir) }
      end

      def path(name)
        File.join(folder, name)
      end

      def saved
        Store.settings[SETTING].to_h
      end

      def remember(more)
        Store.save_setting(SETTING, saved.merge(more))
      end

      # Đang xài bản thử thì mặc định nhận bản thử
      def trial?
        saved.fetch('thu') { Updates.trial?(VERSION) } == true
      end

      def quiet?
        kept = saved['de_sau'].to_h
        !@found.nil? && kept['ban'] == @found.version && kept['toi'].to_i > Time.now.to_i
      end

      def about(release)
        { 'version' => release.version, 'notes' => release.notes, 'trial' => release.trial, 'size' => release.size }
      end

      def names(apps)
        apps.map { |app| Links::NAMES[app] }
      end

      def show
        @rooms.now&.tell(value)
      end

      # Việc chờ mạng, giải nén chạy ở luồng phụ; kết quả vào hàng đợi, luồng chính lấy ở tick
      def work
        turn, before = @turn = @turn.to_i + 1, @thread
        @thread = Thread.new do
          # Lần tải vừa bị bỏ còn đang chạy nốt thì chờ, để hai lần khỏi ghi chung một chỗ
          before&.join
          @got << begin
            [turn, *yield]
          rescue Updates::BadPack => e
            [turn, :fail, e.message]
          rescue PhoneLink::Web::Unreachable, JSON::ParserError
            [turn, :fail, 'Chưa tới được GitHub. Xem máy có mạng không rồi thử lại.']
          rescue StandardError => e
            [turn, :fail, "Máy báo lỗi: #{e.message.to_s[0, 200]}"]
          end
        end
        @thread.report_on_exception = false
      end

      def fetch(base, place, wait)
        code, body = PhoneLink::Web.new(base, follow: true).request('GET', place, nil, nil, wait)
        raise Updates::BadPack, 'GitHub đang bận hoặc giới hạn số lần hỏi. Chừng một giờ nữa thử lại.' if [403, 429].include?(code)
        raise Updates::BadPack, "GitHub trả lời lạ (mã #{code}). Lát nữa thử lại." unless code == 200

        body
      end

      def get_pack(release)
        file = path('goi.zip')
        File.binwrite(file, fetch(Updates.site, release.path, DOWNLOAD))
        Updates.unpack(file, release, pack(release.version))
        release
      ensure
        FileUtils.rm_f(file) if file
      end

      def take(turn, kind, what)
        return unless turn == @turn

        case kind
        when :list then listed(what)
        when :pack
          @stage, @calm_since = 'hen', nil
          show
        when :fail then failed(what)
        end
      end

      def listed(list)
        @next_check = now + EVERY
        @found = Updates.newest(list, VERSION, trial?)
        @stage = @found ? 'co' : 'moi'
        show
        tell_new if @found
        call_after
      end

      def failed(words)
        checking = @stage == 'do'
        @stage = @found ? 'co' : 'cho'
        # Tự dò mà không được thì thôi, lần sau dò lại
        if checking
          @next_check = now + EVERY / 6
          @error = words if @by_hand
        else
          @error = words
          phone&.update_said(words) if @by == 'dt'
        end
        show
        call_after
      end

      def call_after
        done, @after = @after, nil
        done&.call
      end

      # Mỗi bản báo một lần: thông báo của Windows và tin Telegram. Dòng nhắc trên trang thì còn đó tới khi cập nhật hoặc bấm Để sau
      def tell_new
        return if quiet? || saved['da_bao'] == @found.version

        remember('da_bao' => @found.version)
        return if @by_hand

        @rooms.now.notice_update(@found.version, @found.notes.first)
        phone&.offer_update(@found)
      end

      def phone
        @rooms.phone if @rooms.phone&.on?
      end

      # ---- tải xong rồi: chờ bot rảnh, mở trình cài, thấy nó chạy thì tắt

      def go_when_calm
        if @rooms.still_working?
          @calm_since = nil
          phone&.update_said('Đã tải xong. Bot đang làm dở nên xong việc, hết tin chờ thì tự cập nhật. Muốn liền thì /dung.') if @by == 'dt' && !@told_waiting
          return @told_waiting = true
        end
        return unless now - (@calm_since ||= now) > CALM

        @told_waiting = false
        why = order(@found.version, 'pid' => [Process.pid, Process.ppid], 'boi' => @by, 'mo' => RESTART[@by], 'nhap' => @rooms.now.draft_to_keep)
        return failed("Chưa mở được trình cài: #{why}") if why

        @stage, @until = 'cai', now + OPENING
        phone&.update_said("Đang cài #{@found.version}. Khung chat tắt chừng một phút rồi tự mở lại và báo ở đây.") if @by == 'dt'
        show
      end

      def hand_over
        return if @leaving

        if File.file?(path('bat_dau'))
          @leaving = true
          return @quit.call
        end
        return if now < @until

        FileUtils.rm_f(path('viec.json'))
        failed('Windows không cho mở trình cài. Xem phần mềm diệt virus có chặn không rồi thử lại.')
      end

      # Giao việc cho trình cài trong gói của bản này. Trả nil, hoặc lý do không giao được
      def order(version, more)
        %w[bat_dau song.json ket_qua.json].each { |name| FileUtils.rm_f(path(name)) }
        Store.write_json(path('viec.json'), { 'tu' => VERSION, 'len' => version }.merge(more))
        (Updates.launcher || method(:launch)).call(pack(version), folder)
        nil
      rescue StandardError => e
        FileUtils.rm_f(path('viec.json'))
        e.message
      end

      def launch(pack, folder)
        ruby, script = %w[ruby/bin/rubyw.exe app/cap_nhat/chay.rb].map { |name| File.join(pack, 'tep_cai/khung', name) }
        WinProcess.new(%("#{ruby.tr('/', '\\')}" --disable=gems "#{script}"), folder).close
      end

      def pack(version)
        path("goi_#{version}")
      end

      # ---- lần cập nhật vừa rồi ra sao

      def read_result
        found = Store.read_json(path('ket_qua.json')) if File.file?(path('ket_qua.json'))
        return unless found

        FileUtils.rm_f(path('ket_qua.json'))
        @ordered = false
        look_for_waiting
        @rooms.now.take_draft(found['nhap']) if found['nhap']
        found['phan'] ? part_result(found) : whole_result(found)
        show
      end

      def whole_result(found)
        words = if found['xong']
                  "Đã cập nhật lên #{found['len']}.#{waiting_words(found['cho'].to_a)}"
                else
                  "Chưa cập nhật được: #{found['ly_do']}. Đang dùng lại bản #{VERSION}, đoạn chat và cài đặt còn nguyên."
                end
        @done = { 'ok' => found['xong'], 'text' => words }
        phone&.update_said(words) if found['boi'] == 'dt'
      end

      # Phần chờ vừa cài xong. Hỏng thì thôi tới lần mở sau, khỏi thử hoài
      def part_result(found)
        put = found['phan'] - found['cho'].to_a
        if found['xong']
          @waiting -= put
          @waiting.any? ? Store.write_json(path('cho.json'), 'ban' => VERSION, 'phan' => @waiting) : forget_waiting
          @done = { 'ok' => true, 'text' => "#{names(put).join(', ')} cũng lên #{VERSION} rồi, mở lại là dùng được." }
        else
          @given_up = true
          @done = { 'ok' => false, 'text' => "Chưa thay được phần trong #{names(put).join(', ')}: #{found['ly_do']}. Phần đó còn bản cũ, vẫn dùng được; lần mở khung chat sau sẽ thử lại." }
        end
      end

      def waiting_words(apps)
        return '' if apps.empty?

        " #{names(apps).join(', ')} đang mở nên phần trong đó còn bản cũ: lưu bài, đóng rồi mở lại là xong."
      end

      # ---- phần của phần mềm đang mở thì chờ nó đóng

      def look_for_waiting
        found = Store.read_json(path('cho.json')) || {}
        # Đã cài bản khác bằng tay thì phần chờ của bản kia không còn đúng
        return forget_waiting unless found['ban'] == VERSION && Updates.version_in(pack(VERSION)) == VERSION

        @waiting = found['phan'].to_a & Updates::Machine::PROGRAMS.keys
        clean(pack(VERSION))
      end

      def forget_waiting
        @waiting = []
        FileUtils.rm_f(path('cho.json')) unless installing?
        clean
      end

      # Trình cài đang chạy từ trong gói thì để đó, lần mở sau dọn
      def clean(kept = nil)
        return if installing? || %w[tai hen cai].include?(@stage)

        FileUtils.rm_rf(Dir.children(folder).grep(/\Agoi_/).map { |name| path(name) } - [kept])
      end

      def installing?
        File.file?(path('viec.json')) && Time.now - File.mtime(path('viec.json')) < INSTALLING
      rescue SystemCallError
        false
      end

      def put_in_waiting
        return if @ordered || @given_up

        open = Updates::Machine.running.keys
        parts = @waiting - open
        show if open != @open_apps && (@open_apps = open)
        return if parts.empty?

        @ordered = true
        @given_up = !order(VERSION, 'phan' => parts).nil?
      end
    end

    class Rooms
      # Phần cập nhật (cap_nhat.rb)
      attr_accessor :updater

      # Còn việc gì mà tắt khung chat là mất hoặc đứt ngang: lượt đang chạy, tin chờ, bảng việc, hẹn làm tiếp, phiếu đang lập, tin đang nhận từ điện thoại, file đang gửi hay đang chép, tiếng đang nghe
      def still_working?
        @list.any? { |room| room.busy? || room.waiting? || room.board_moving? || room.again? || room.planning? || room.writing? } || @phone&.gathering? == true || @phone&.hearing? == true || Listen.busy? || Speak.busy? || Courier.busy? || Diary.running.any?
      end
    end

    # Phần dính vào từng đoạn chat: nút trên trang, thông báo của Windows, chữ đang gõ dở
    module UpdateRoom
      def notice_update(version, change)
        @on_notice&.call('loai' => 'moi', 'tua' => "VGD AI Chat có bản #{version}", 'chu' => [change, 'Bấm để mở khung chat rồi cập nhật.'].compact.join("\n"), 'doan' => @id, 'nhin' => shown? && !@dock.folded?)
      end

      def draft_to_keep
        @tab.draft unless @tab.draft['text'].to_s.strip.empty?
      end

      def take_draft(draft)
        return unless @tab.draft['text'].to_s.strip.empty?

        push('type' => 'take_back', 'value' => @tab.draft = Tab.blank_draft.merge(draft))
      end

      private

      def updater
        @rooms.updater
      end

      def push_state
        super
        push(updater.value) if updater
      end

      def add_callbacks
        super
        { 'update_check' => -> { updater.check(true) }, 'update_go' => -> { updater.start('may') }, 'update_cancel' => -> { updater.cancel }, 'update_later' => -> { updater.later }, 'update_seen' => -> { updater.seen } }
          .each { |name, run| @dialog.add_action_callback(name) { |_| run.call } }
        @dialog.add_action_callback('update_trial') { |_, on| updater.trial = on == true }
        # Trang vẽ được rồi mới nhắn dòng này
        @dialog.add_action_callback('update_page') { |_| updater.page_ready }
      end
    end

    Panel.prepend(UpdateRoom)

    # Phần trên Telegram: báo bản mới, lệnh /capnhat
    module UpdatePhone
      def offer_update(release)
        notes = release.notes.first(5).map { |note| "• #{PhoneLink::Words.safe(PhoneLink::Words.short(note, 200))}" }
        menu('capnhat', html: [bold("VGD AI Chat có bản #{release.version}#{' (bản thử)' if release.trial}"), "Đang dùng #{VERSION}.", *notes].join("\n"), choices: { '1' => 'Cập nhật', '0' => 'Để sau' }, wide: 2) do |key|
          next @rooms.updater.start('dt') if key == '1'

          @rooms.updater.later
          'Để sau, mai nhắc lại'
        end
      end

      def update_said(words)
        say(words)
      end

      # Vừa nhận tin, hoặc còn lời chưa gửi xong
      def gathering?
        on? && (!@heap.nil? || @finished.any? || sending?)
      end

      private

      def obey(command, words = '')
        return super unless command == 'capnhat'

        updater = @rooms.updater
        say('Đang xem có bản mới không.')
        updater.check(true) do
          seen = updater.value
          next say('Đang cập nhật rồi, xong sẽ báo.') if %w[tai hen cai].include?(seen['stage'])
          next say(seen['error']) if seen['error']

          updater.found ? offer_update(updater.found) : say("Đang là bản mới nhất, #{VERSION}.")
        end
      end
    end

    Phone.prepend(UpdatePhone)
  end
end
