# encoding: UTF-8
require 'json'
require 'fileutils'

module VGD
  module AiChat
    # Hoàn tác cả lượt ở mọi cửa sổ bot vừa sửa. Mỗi bên tự đếm và tự lùi phần của mình (own_undo, desk.rb), chỉ khi chứng minh được là của bot
    class EveryUndo
      TOOLS = { 'max' => 'max_undo_last', 'cad' => 'cad_undo_last' }.freeze

      def initialize(links)
        @links = links
        clear
      end

      # done: các cửa sổ đã lùi xong [cửa sổ, số bước]. reason: vì sao có chỗ chưa lùi được. last: cửa sổ vừa sửa gần nhất
      attr_reader :done, :reason, :last

      def start(_model)
        clear
      end

      def clear
        # Cửa sổ => số lần sửa. SketchUp tự nhớ nên ở đây chỉ cần biết là có
        @counts = {}
        @done = []
        @running = false
        @reason = @last = nil
      end

      # Vừa sửa xong một lần. can: lần đó lùi được
      def changed(window, tool, can)
        key = @counts.keys.find { |known| known.pid == window.pid } || window
        @last = key
        return @counts[key] = 1 if window.app == 'su'

        if tool == 'undo_last' then @counts[key] = [@counts[key].to_i - 1, 0].max
        elsif can then @counts[key] = @counts[key].to_i + 1
        end
      end

      def touched?(window)
        @counts.any? { |known, count| known.pid == window.pid && count.positive? }
      end

      def ready?
        !@running && @counts.values.any?(&:positive?)
      end

      def running?
        @running
      end

      def others
        0
      end

      # Khối nhận [tổng số bước đã lùi, đã lùi hết chưa]
      def run(&over)
        return unless ready?

        @running = true
        @done = []
        problems = []
        step(@counts.select { |_, count| count.positive? }.to_a.reverse, problems) do
          done = @done
          clear
          @done = done
          @reason = problems.join(' ') if problems.any?
          over.call(done.sum(&:last), problems.empty?)
        end
      end

      def mark; end
      def outcome; end

      private

      def step(left, problems, &over)
        window, count = left.shift
        return over.call unless window

        after = lambda do |result, steps|
          if result['isError'] == true then problems << result['content'].to_a.map { |part| part['text'] }.compact.first.to_s
          else @done << [window, steps || count]
          end
          step(left, problems, &over)
        end
        window.app == 'su' ? in_sketchup(window, false, &after) : by_tool(window, count, &after)
      end

      def in_sketchup(window, sure, &after)
        @links.order(window, 'vgd/hoan_tac', 'chac' => sure) do |result|
          others = result.dig('_meta', 'khac').to_i
          next after.call(result, result.dig('_meta', 'buoc')) unless others.positive?

          warning = "Từ lúc bot bắt đầu sửa trong SketchUp có #{others} thao tác khác xen vào (anh/chị tự sửa, hoặc plugin khác). " \
                    "SketchUp chỉ lùi theo thứ tự, nên hoàn tác cả lượt sẽ bỏ luôn các thao tác đó.\n\nVẫn hoàn tác? Muốn lấy lại thì bấm Ctrl+Y."
          next in_sketchup(window, true, &after) if UI.messagebox(warning, MB_OKCANCEL) == IDOK

          after.call({ 'isError' => true, 'content' => [{ 'text' => 'SketchUp giữ nguyên theo lựa chọn vừa rồi.' }] }, nil)
        end
      end

      # Người dùng bấm nút là cho phép, nên không qua gate.rb
      def by_tool(window, count, ticket = nil, &after)
        link, tool = @links.find(TOOLS[window.app])
        return after.call({ 'isError' => true, 'content' => [{ 'text' => 'Chưa nối được.' }] }, nil) unless link

        meta = { 'cua_so' => window.pid }
        meta[Links::TICKET] = ticket if ticket
        @links.call(link, tool, { 'so' => count }, meta) do |result|
          given = result.dig('_meta', Links::TICKET)
          given.is_a?(Hash) && ticket.nil? ? by_tool(window, count, given['ve'].to_s, &after) : after.call(result, nil)
        end
      end
    end

    # Đoạn chat đang chung. Không gắn với file nào nên path luôn trống
    class SharedTab < Tab
      attr_writer :name

      # fresh: đoạn mới, không nối tiếp đoạn vừa nhắn gần nhất
      def initialize(undo, fresh: false)
        super(nil)
        @undo = undo
        found = Shared.pointed unless fresh
        join(found[:file]) if found
      end

      def path=(_path); end

      def own?
        true
      end

      def name
        @name || Shared.name
      end
    end

    # Không có cửa sổ riêng, chỉ khi test
    class NoDock
      def value
        { 'able' => false, 'side' => 'free', 'folded' => false }
      end

      def folded?
        false
      end

      def open; end
      def close; end
      def side=(_side); end
      def fold(*); end
      def grab(*); end
      def stretch(*); end
      def page_size(*); end
      def big=(_wanted); end
      def note=(_shown); end
      def wide=(_wanted); end
    end

    # Bong bóng chung: một khung chat cho cả ba phần mềm. Phần chat, cấp độ quyền, model, quy tắc đều là của Chat; ở đây chỉ đổi những chỗ gắn với SketchUp
    class Panel < Chat
      # Đọc chừng này tệp đoạn chat mới nhất cho danh sách đoạn cũ
      OTHERS = 60
      # Chừng này giây mà vẫn chưa ghi được đoạn chat ra đĩa thì báo
      UNSAVED = 10
      # Một đoạn chat nhớ chừng này file đã làm trong đó
      FILES = 8
      BACKUPS = { 'max' => Links::Max::FOLDER, 'cad' => Links::Cad::FOLDER }.freeze
      LOOKING = { 'windows' => 'Đang xem các cửa sổ đang mở', 'open_app' => 'Đang mở phần mềm' }.freeze

      # Việc nhờ chính trang làm, đoạn nào đang hiện cũng làm được
      ANYWHERE = %w[draw_page pdf_data open_app].freeze

      attr_reader :id

      # rooms: các đoạn chat đang mở (rooms.rb). dock: khối dựng phần chỗ đặt khung. on_quit: người dùng bấm tắt hẳn bong bóng. on_type: đưa bong bóng lên trước để gõ. on_notice: hiện một thông báo của Windows (notice.rb)
      def initialize(rooms, first: true, dock: nil, on_quit: nil, on_type: nil, on_notice: nil)
        @rooms = rooms
        @first = first
        @id = SecureRandom.hex(4)
        @make_dock = dock
        @on_quit = on_quit
        @on_type = on_type
        @on_notice = on_notice
        super()
      end

      # ---- cho rooms.rb

      def busy?
        !@turn.nil? || @tab.undo.running?
      end

      def asking?
        @questions.any?
      end

      def file
        @tab.file
      end

      # Đã nhắn, hoặc đang gõ dở
      def talked?
        @tab.data['log'].any? || !@tab.draft['text'].to_s.strip.empty? || %w[images files].any? { |kind| @tab.draft[kind].to_a.any? }
      end

      def title
        first = @tab.data['log'].find { |line| line['role'] == 'user' }
        first ? first['text'].to_s.strip.lines.first.to_s.strip[0, Rooms::TITLE] : 'Chat mới'
      end

      def state
        return 'ask' if asking?
        return 'work' if busy?

        @unseen ? 'done' : ''
      end

      # Hiện đoạn này lên trang
      def redraw
        @dialog.to_page
        @unseen = false
        push_state
      end

      def redraw_tray
        push_tray
      end

      def tell(event)
        push(event)
      end

      def tab_named(id)
        @tab if @tab.id == id
      end

      def halt(reason)
        stop(reason)
      end

      def drawing?(id)
        pages_waiting.key?(id)
      end

      def forget_undo(window)
        return unless @tab.undo.touched?(window) && !@tab.undo.running?

        @tab.undo.clear
        push_undo
      end

      def close_crafts
        @links.close_crafts
      end

      # Trang PDF vẽ xong thì trả về đúng đoạn đã nhờ
      def page_drawn(id, data, reason)
        owner = drawing?(id) ? self : @rooms.drawing(id)
        owner.equal?(self) ? super : owner&.page_drawn(id, data, reason)
      end

      # Mở đoạn cũ ở đây: nối tiếp một tệp, hoặc nhận một đoạn đã cất trong đoạn khác
      def continue(file: nil, chat: nil, place: nil)
        file ? @tab.join(file) : @tab.data = Store.new_chat.merge(chat.reject { |key, _| key == 'at' })
        @tab.save if chat
        Shared.point(@tab.file, place || talk_name) if @tab.file
        other_chat
      end

      # Mở một đoạn đã cất trong chính tệp đang mở ở đây
      def open_kept(entry)
        kept = @tab.data['old'][entry[:i]] if entry[:i]
        return if kept.nil? || busy? || occupied?

        rest = @tab.data['old'].reject.with_index { |_, i| i == entry[:i] }
        @tab.data = Store.start_over(@tab.data.merge('old' => rest)).merge(kept.reject { |key, _| key == 'at' })
        @tab.save
        push_state
      end

      # Xoá một đoạn đã cất trong tệp đang mở ở đây
      def drop_kept(entry)
        @tab.data['old'].delete_at(entry[:i]) if entry[:i]
        @tab.save
        nil
      end

      # Bỏ đoạn này, bong bóng và các đoạn khác vẫn chạy
      def leave
        stop
        @pins.close
        [@setup, @limits, @models].each(&:shutdown)
        @links.shutdown
        stop_watching
        stop_looking
        @server&.close
        FileUtils.rm_rf(turn_dir)
      end

      private

      def shown?
        @dialog&.front?
      end

      def push(event)
        return super if shown? || !ANYWHERE.include?(event['type'])

        UI::HtmlDialog.page.push(JSON.generate(event))
      end

      # Mỗi đoạn một bản riêng, vì các lớp này nhớ câu đang trả lời dở
      def engine_for(choice)
        engine, model = super
        @engines ||= {}
        [@engines[engine.id] ||= engine.class.new, model]
      end

      def turn_dir
        File.join(Store.run_dir, "doan_#{@id}").tap { |dir| FileUtils.mkdir_p(dir) }
      end

      def tab_with(id)
        super || @rooms.tab(id)
      end

      def waiting
        super
        @rooms.push
      end

      # Bên kia nhờ dừng là nhờ cả bong bóng dừng
      def told_to_stop?
        Shared.beat(@rooms.asking? ? 'ask' : 'work')
        asked = Shared.stop_asked
        return false unless asked

        @rooms.stop_all("Đã dừng theo lời nhờ từ khung chat trong #{asked}.")
        true
      end

      def over
        @work.working = false
        Shared.release unless @rooms.others_busy?(self)
        @unseen = !shown?
        @rooms.release(self)
        @rooms.push
        tell_kept
      end

      # Đoạn đang làm thì để nó làm tiếp, mở thêm một đoạn. Đoạn của riêng một file SketchUp (khung chat các bản trước) thì để yên ở file đó
      def reset_chat
        return occupied? ? @rooms.open_new || say_full : super if @tab.file.nil? || Store.loose?(@tab.file) || occupied?

        @tab.join(nil)
        other_chat
      end

      # Đoạn đang hiện còn việc dở, không được thay bằng đoạn khác (queue_room.rb thêm phần tin đang chờ)
      def occupied?
        working_here?
      end

      def say_full
        push('type' => 'message', 'role' => 'note', 'text' => "Đang mở #{Rooms::MOST} đoạn chat rồi. Bỏ bớt một đoạn ở hàng trên đầu khung rồi mở thêm.")
      end

      def close_room(id)
        room = @rooms.find(id)
        return if room.nil?
        return @rooms.close(id) if room.job?

        lost = [('Việc đang làm dở dừng lại, phần đã làm vẫn còn.' if room.busy?), ('Các tin đang chờ sẽ mất.' if room.waiting?), ('Các bot trong bảng việc dừng lại.' if room.board_moving?)].compact
        return if lost.any? && UI.messagebox("Bỏ đoạn chat \"#{room.title}\"?\n\n#{lost.join(' ')}", MB_OKCANCEL) != IDOK

        @rooms.close(id)
      end

      def new_links
        @links = AppLinks.new
      end

      # Comment ghim và đường nối cho Claude bên ngoài nằm trong SketchUp (su_side.rb)
      def new_pins
        @side = SuSide.new(@links, ->(event) { push(event) }, -> { front }, -> { come_front }, ->(what) { notice_outside(what) })
      end

      # Người dùng vừa bấm trên model và sắp gõ comment
      def come_front
        @dock.fold(false) if @dock.folded?
        @on_type&.call
      end

      def new_dock(on_change, on_fail)
        @make_dock ? @make_dock.call(on_change, on_fail) : NoDock.new
      end

      def add_callbacks
        super
        @dialog.add_action_callback('quit_bubble') { |_| @on_quit&.call }
        @dialog.add_action_callback('outside') { |_, open| @side.outside = open == true }
        @dialog.add_action_callback('outside_on') { |_, on| @side.outside('bat', on == true) }
        @dialog.add_action_callback('outside_take') { |_| @side.outside('gianh') }
        @dialog.add_action_callback('outside_level') { |_, level| @side.outside('cap', level.to_s) }
        @dialog.add_action_callback('outside_key') { |_| new_outside_key }
        @dialog.add_action_callback('outside_code') { |_, add| @side.outside('code', add == true) }
        @dialog.add_action_callback('outside_app') { |_| @side.outside('app') }
        @dialog.add_action_callback('outside_copy') { |_| @side.copy }
        @dialog.add_action_callback('outside_answer') { |_, id, allowed, free| @side.answer(id.to_s, allowed == true, free == true) }
        @dialog.add_action_callback('outside_undo') { |_| @side.undo }
        @dialog.add_action_callback('room') { |_, id| @rooms.switch(id.to_s) }
        @dialog.add_action_callback('room_close') { |_, id| close_room(id.to_s) }
        @dialog.add_action_callback('craft') { |_| push_craft }
        @dialog.add_action_callback('craft_on') { |_, id, on| craft_on(id.to_s, on == true) }
        @dialog.add_action_callback('craft_folder') { |_| craft_folder && push_craft }
        @dialog.add_action_callback('note_view') { |_, app, pid| note_view(app.to_s, pid.to_i) }
        @dialog.add_action_callback('note_spot') { |_, id, key, x, y| note_spot(id.to_s, key, x.to_f, y.to_f) }
      end

      def new_outside_key
        warning = "Đổi khoá kết nối?\n\nChương trình đang nối bằng khoá cũ sẽ mất kết nối ngay. Claude Code thì phải bấm Nối với Claude Code lần nữa."
        @side.outside('khoa') if UI.messagebox(warning, MB_OKCANCEL) == IDOK
      end

      def new_tools
        PanelTools.new { |kinds, files, detail, place, &done| ask(kinds, files, detail, place, &done) }.tap do |tools|
          tools.turn_info = -> { turn_info }
          tools.front = -> { front }
          tools.claim = lambda do |key, name, &run|
            waited = false
            waited = @rooms.claim(self, key) do |problem|
              push_activity('Đang làm tiếp') if waited
              run.call(problem)
            end
            push_activity("Chờ đoạn chat khác làm xong trong #{name}") if waited
          end
          tools.on_change = ->(window, tool, can) do
            about(@work, window)
            @work.undo.changed(window, tool, can)
            @rooms.touched(self, window)
          end
          tools.on_note = ->(line) { log_work('note', line) }
          tools.on_work = ->(window) { push_programs(window); at_window(window) }
          tools.on_craft = ->(id) { push_craft(id) }
          tools.on_open = ->(id) { open_program(id) }
        end
      end

      # Trang ở máy tính lo việc mở (có người xem thì báo lỗi ở đó); phone_room.rb thay khi không có ai ở máy
      def open_program(id)
        push('type' => 'open_app', 'id' => id)
      end

      # Bot sắp làm ở cửa sổ này
      def at_window(window)
        @at_window = window&.pid
        @closed_app = nil
      end

      def own_tools
        PanelTools::OWN
      end

      def first_tab
        SharedTab.new(EveryUndo.new(@links), fresh: !@first).tap { |tab| tab.name = talk_name }
      end

      # ---- ghi chú lên khung nhìn: cả ba phần mềm trả lời cùng một kiểu, bot không dính vô (ui/notes.js)

      def note_view(app, pid)
        back = { 'type' => 'note_view', 'app' => app, 'pid' => pid }
        window = @links.windows.find { |one| one.app == app && one.pid == pid }
        return push(back.merge('error' => 'Cửa sổ đó vừa đóng.')) unless window

        @links.order(window, 'vgd/goc_nhin', {}) do |result|
          next push(back.merge('error' => result['content'].to_a.map { |part| part['text'] }.compact.first.to_s)) if result['isError'] == true || result['anh'].to_s.empty?

          id = SecureRandom.hex(4)
          # Không có góc nhìn thì vẫn ghi lên hình được, chỉ là không dò ra món
          (@views ||= {})[id] = [window, result['goc']] if result['goc']
          push(back.merge('id' => (id if result['goc']), 'ten' => "Khung nhìn #{Links::NAMES[app]}, #{window.name}", 'src' => "data:#{result['kieu']};base64,#{result['anh']}"))
        end
      end

      def note_spot(id, key, x, y)
        window, look = @views.to_h[id]
        return unless window

        @links.order(window, 'vgd/cho', 'goc' => look, 'x' => x, 'y' => y) do |result|
          push('type' => 'note_spot', 'key' => key, 'cho' => result['cho'], 'tai' => result['tai']) if result['cho']
        end
      end

      # ---- app Craft: công tắc từng app và một thư mục chung (craft.rb)

      # working: app bot đang làm
      def push_craft(working = nil)
        push(@links.craft_value.merge('type' => 'craft', 'working' => working))
      end

      # Bật lần đầu thì chọn thư mục luôn
      def craft_on(id, on)
        value = @links.craft_value
        office = (value['office'] + value['design']).any? { |app| app['id'] == id }
        return unless office || value['list'].any? { |app| app['id'] == id }

        on = false if on && !office && Craft.wrong_folder(Craft.folder) && !craft_folder
        @links.turn(id, on)
        push_craft
      end

      # Trả về true khi đã có thư mục dùng được
      def craft_folder
        return UI.messagebox('Bot đang làm dở. Chờ xong rồi đổi thư mục.') && false if @rooms.busy?

        chosen = UI.select_directory(title: 'Chọn thư mục cho app Craft. Bot chỉ được dùng file trong thư mục này', directory: Craft.folder)
        return false unless chosen

        why = Craft.wrong_folder(chosen.tr('\\', '/'))
        return UI.messagebox("Chưa đổi được: #{why}.") && false if why

        Store.save_setting(Craft::FOLDER_SETTING, chosen.tr('\\', '/'))
        @rooms.close_crafts
        true
      end

      # ---- đoạn chat đang chung

      def look_around
        why = @tab.save_again(UNSAVED)
        push('type' => 'message', 'role' => 'note', 'text' => "Chưa lưu được đoạn chat này vào máy, tắt bong bóng là mất phần mới. Xem ổ đĩa còn chỗ không. (#{why})") if why
        return unless shown?

        @rooms.opened(@links.windows.size)
        see_front
        @side.look
        follow_saved
        return if @turn || @tab.undo.running?

        @links.look
        push_programs
        super
      rescue SystemCallError
        nil
      end

      # ---- đoạn chat của từng file: mở file nào thì mời mở đoạn đã nhắn về file đó

      # File đang dùng có đoạn riêng mà đoạn đang hiện không nói gì về file đó
      def offer
        window = front
        return if window.nil? || !window.path.include?('/') || about?(@tab.file, @tab.data, window)

        key = [window.path, @tab.file, File.mtime(Store.chats).to_f]
        @offer_for, @offered = key, chats_in_files.find { |entry| entry[:here] } if key != @offer_for
        { 'file' => window.name, 'title' => @offered[:title] } if @offered
      end

      def join_shared
        open_entry(@offered) if @offered
      end

      # Đoạn này có làm với file đang mở ở cửa sổ đó. Đoạn từ khung chat trong SketchUp ở các bản trước thì nằm ở tệp đặt theo đường dẫn file
      def about?(file, data, window)
        return true if data['log'].to_a.any? && data['cac_tep'].to_a.any? { |path| same?(path, window.path) }

        window.app == 'su' && file == Store.chat_file(window.path)
      end

      def same?(one, other)
        one.to_s.downcase.tr('\\', '/') == other.downcase.tr('\\', '/')
      end

      def about(tab, window)
        return unless window&.path.to_s.include?('/')

        tab.data['cac_tep'] = ([window.path] + tab.data['cac_tep'].to_a.reject { |path| same?(path, window.path) }).first(FILES)
      end

      # Model chưa lưu mà đã nhắn, giờ vừa lưu thành file: đoạn này đi theo file đó
      def follow_saved
        now = @links.of('su').windows.map { |window| [window.pid, window] }.to_h
        @unsaved, before = now.select { |_, window| window.path.empty? }, @unsaved.to_h
        return if @tab.data['log'].empty? || @talked_with.nil? || !before.key?(@talked_with)

        window = now[@talked_with]
        return if window.nil? || window.path.empty?

        @talked_with = nil
        return unless same?(window.more.to_h['luu'], window.path)

        about(@tab, window)
        @tab.save
      end

      def place_tab
        @tab.name = talk_name
        window = front
        about(@tab, window)
        @talked_with = window&.app == 'su' && window.path.empty? ? window.pid : nil
      end

      # Thư mục của cuộc trò chuyện đang dở được giữ, vì Claude Code tìm cuộc trò chuyện cũ theo thư mục
      def work_folder(tab = @tab)
        kept = tab.data['thu_muc'] if tab.data['sessions'].to_h['claude']
        here = front&.path.to_s
        [Store.settings['folder'], kept, (File.dirname(here) if here.include?('/')), File.join(ENV['USERPROFILE'].to_s, 'Documents')]
          .compact.find { |f| f != '.' && File.directory?(f) } || Dir.pwd
      end

      def place_folders
        [work_folder, *@links.windows.map { |window| File.dirname(window.path) if window.path.include?('/') }, Craft.folder].compact.uniq
      end

      # ---- ba phần mềm: đang mở gì, người dùng vừa dùng cửa sổ nào

      # Bấm vào bong bóng thì nó lên trước, nên phải nhớ cửa sổ trước đó
      def see_front
        pid = WinWindow.usable? ? WinWindow.front_process : 0
        found = @links.windows.find { |window| window.pid == pid }
        @rooms.front = found.pid if found
      end

      # Chỉ mở một cửa sổ thì là nó
      def front
        open = @links.windows
        open.find { |window| window.pid == @rooms.front } || (open.first if open.size == 1)
      end

      def talk_name
        window = front
        window ? "#{window.name} (#{Links::NAMES[window.app]})" : 'Bong bóng chung'
      end

      # working: cửa sổ bot đang làm. Mỗi phần mềm một ô trên đầu khung chat
      def push_programs(working = nil)
        used = front
        list = %w[su max cad].map do |id|
          open = @links.of(id).windows
          shown = [working, used, @links.of(id).target].compact.find { |window| window.app == id } || (open.first if open.size == 1)
          unsaved = open.select(&:changed)
          state = if open.empty? then 'dong'
                  elsif working&.app == id then 'lam'
                  elsif working.nil? && used&.app == id then 'dung'
                  else 'mo'
                  end
          { 'id' => id, 'name' => Links::NAMES[id], 'state' => state, 'file' => shown&.name, 'path' => shown&.path.to_s, 'count' => open.size, 'windows' => open.map { |window| { 'pid' => window.pid, 'name' => window.name } }, 'unsaved' => unsaved.map(&:name) }
        end
        now = { 'type' => 'programs', 'list' => list, 'folder' => work_folder }
        return if now == @programs && @programs_dialog.equal?(@dialog)

        @programs = now
        @programs_dialog = @dialog
        push(now)
      end

      def push_state
        super
        @programs = nil
        push_programs
        push_craft
        @rooms.push
      end

      def place_line
        parts = %w[su max cad].map do |id|
          open = @links.of(id).windows
          "#{Links::NAMES[id]}: #{open.empty? ? 'chưa mở' : open.map { |window| opened(window) }.join(', ')}"
        end
        used = front
        "Nhắn ở bong bóng chung. #{parts.join('; ')}. Người dùng vừa dùng: #{used ? "#{Links::NAMES[used.app]}, #{used.name}" : 'chưa rõ'}#{[@links.office_line, @links.craft_line].compact.map { |line| ". #{line}" }.join}"
      end

      def opened(window)
        "#{window.path.empty? ? window.name : window.path}#{" (cửa sổ #{window.pid})" if @links.of(window.app).windows.size > 1}#{" đang chọn #{window.picked} đối tượng#{", #{@side.waiting(window)} comment chưa xong" if @side.waiting(window).positive?}" if window.app == 'su'}"
      end

      # ---- một lượt

      def start_turn(text, images, spoken = false, files = [])
        @words = spoken ? '' : text.to_s
        @spoken = spoken
        @number = SecureRandom.hex(6)
        super
        @rooms.push
      end

      # Gửi kèm mỗi lần gọi vào SketchUp, để bên đó xét phép (desk.rb)
      def turn_info
        { 'so' => @number, 'cap' => @gate.mode, 'thu_muc' => @gate.folder, 'loi' => @words, 'luu' => !@spoken && Store.settings['save_open'] == true }
      end

      # Hướng dẫn chia theo phần mềm (parts.rb). Mở thêm phần mềm giữa cuộc trò chuyện thì gửi thêm đúng phần đó trong tin nhắn, với cả ba hãng:
      # Claude Code bản mới ghi lại lời dẫn ở lượt đầu rồi dùng nguyên, đưa bản khác ở lượt sau thì nó không đọc
      def guide_part(session)
        told = @work.data['huong_dan'].to_h
        known = Parts.known(told[@engine.id], session, @engine.guide_every_turn?)
        needed = parts_needed
        fresh = needed - known
        @links.kept = @parts = known | needed
        @guided = told
        @work.data['huong_dan'] = told.merge(@engine.id => @parts)
        return '' if session.nil? || fresh.empty?

        "<huong_dan>\n#{fresh.include?(Parts::COMMON) ? "Từ tin này, người dùng nhắn trong #{Shared.name}. Hướng dẫn cho khung chat ở đây" : 'Từ tin này có thêm'}:\n#{Parts.text(fresh)}\n</huong_dan>\n\n"
      end

      def parts_needed
        Parts.needed(@links)
      end

      def guide
        Parts.text(@parts)
      end

      # Lượt hỏng thì không chắc hãng đã nhận, lượt sau gửi lại. Riêng lượt đầu với hãng nhận hướng dẫn qua tệp thì đã có cuộc trò chuyện là đã nhận
      def doubt_guide
        @work.data['huong_dan'] = @guided unless @engine.guide_every_turn? && @guided[@engine.id].nil?
      end

      def turn_over
        super
        @links.of('su').windows.each { |window| @links.order(window, 'vgd/xong', 'so' => @number) {} }
        push_programs
        push_craft
      end

      # Ghi rõ đang làm ở phần mềm, file nào
      def activity(tool)
        name = tool.split(/__|\./).last.to_s
        return LOOKING[name] if LOOKING.key?(name)
        return "#{Links::NAMES[$1]}: đang làm" if name =~ /\A(grid|pdf)_/
        return 'App Craft: đang làm' if name.start_with?('craft_')
        return "#{Links::NAMES[$1]}: #{name =~ /_(?:info|read|view|help)\z/ ? 'đang xem' : 'đang làm'}" if name =~ /\A(excel|word|ppt|corel|illus|ps|arch)_/
        return { 'office_open' => 'Đang mở file Office', 'office_save' => 'Đang lưu file Office', 'app_open' => 'Đang mở file', 'app_save' => 'Đang lưu, xuất file' }[name] if name.start_with?('office_', 'app_')

        id = name[LINKED_TOOL, 1] || (name.start_with?('su_') || @links.of('su').find(name) ? 'su' : nil)
        return super unless id && !PanelTools::OWN.include?(name)

        window = @links.of(id).target
        place = "#{Links::NAMES[id]}#{" (#{window.name})" if window}"
        id == 'su' && TOOL_NAMES[name] ? "#{place}: #{TOOL_NAMES[name].sub('Đang', 'đang').sub(' trong SketchUp', '')}" : "#{place}: đang làm"
      end

      # ---- đoạn chat cũ: của file đang dùng trước, rồi tới các đoạn khác trên máy

      def old_list
        window = front
        @old = chats_in_files
        @old.map { |entry| { 'at' => entry[:at], 'title' => "#{entry[:title]}#{" (#{entry[:place]})" if entry[:place] && !entry[:here]}", 'cua' => (window.name if entry[:here]) }.compact }
      end

      # Mỗi tệp có một đoạn đang nói và mấy đoạn đã cất. Đoạn đang hiện thì bỏ ra
      def chats_in_files
        window = front
        window = nil unless window&.path.to_s.include?('/')
        files = Dir.children(Store.chats).grep(/\A\w+\.json\z/).map { |name| File.join(Store.chats, name) }.sort_by { |file| -Store.looks(file).to_a.first.to_f }.first(OTHERS)
        own = window && window.app == 'su' ? Store.chat_file(window.path) : nil
        files |= [own] if own && File.file?(own)
        files |= [@tab.file] if @tab.file && File.file?(@tab.file)
        found = files.flat_map { |file| file == @tab.file ? [] : summary(file) } + kept_chats(@tab.file, @tab.data['old'], @tab.data)
        found = found.map { |entry| window && about?(entry[:file], entry[:data], window) ? entry.merge(here: true) : entry }
        here, rest = found.partition { |entry| entry[:here] }
        here + rest
      end

      # Đọc một lần, tới khi tệp đổi
      def summary(file)
        looks = Store.looks(file)
        kept = (@summaries ||= {})[file]
        return kept[1] if kept && kept[0] == looks

        data = Store.peek(file)
        list = data.is_a?(Hash) && data['log'].is_a?(Array) ? [chat_entry(file, nil, data, Time.at(looks[0]).strftime('%d/%m/%Y %H:%M'))].compact + kept_chats(file, data['old'], data) : []
        @summaries[file] = [looks, list]
        list
      end

      def kept_chats(file, old, data)
        old.to_a.each_with_index.map { |chat, i| chat_entry(file, i, { 'ten' => data['ten'] }.merge(chat), chat['at']) }.compact
      end

      # i: số thứ tự trong các đoạn đã cất của tệp đó, nil là đoạn đang nói
      def chat_entry(file, i, data, at)
        first = data['log'].to_a.find { |m| m['role'] == 'user' } || data['log'].to_a.first
        # Phần nội dung không giữ lại, chỉ cần biết có nhắn gì chưa
        { file: file, i: i, title: first['text'].to_s[0, 80], place: data['ten'], at: at, data: { 'log' => [true], 'cac_tep' => data['cac_tep'] } } if first
      end

      def open_old(index)
        entry = @old.to_a[index]
        open_entry(entry) if entry
      end

      def open_entry(entry)
        mine = entry[:file] == @tab.file
        return open_kept(entry) if mine && !occupied?

        held = @rooms.with_file(entry[:file])
        if held && !mine
          @rooms.switch(held.id)
          return entry[:i] ? held.open_kept(entry) : nil
        end
        # Đoạn đang mở còn làm dở thì mở đoạn cũ ở một ô riêng
        room = occupied? ? @rooms.open_new : self
        return say_full unless room
        return room.continue(chat: take_kept(entry), place: entry[:place]) if mine

        room.continue(file: entry[:file], place: entry[:place])
        room.open_kept(entry) if entry[:i]
      end

      # Lấy hẳn một đoạn đã cất ra khỏi tệp đang mở, để làm tiếp ở ô khác
      def take_kept(entry)
        chat = @tab.data['old'][entry[:i]]
        @tab.data['old'].delete_at(entry[:i])
        @tab.save
        chat
      end

      def delete_old(index)
        entry = @old.to_a[index]
        return if entry.nil?

        room = @rooms.with_file(entry[:file])
        return room.drop_kept(entry) || push_state if room

        data = Store.load_file(entry[:file])
        rest = data['old'].to_a.dup
        entry[:i] ? rest.delete_at(entry[:i]) : data = nil
        # Bỏ đoạn đang nói của một tệp thì đoạn cất gần nhất lên thay, các đoạn kia còn nguyên
        data ||= rest.empty? ? nil : Store.new_chat.merge(rest.shift.reject { |key, _| key == 'at' })
        data ? Store.save_file(entry[:file], data.merge('old' => rest)) : FileUtils.rm_f(entry[:file])
        push_state
      end

      # ---- hoàn tác, bản sao lưu

      def push_undo
        push('type' => 'undo', 'ready' => !working_here? && @tab.undo.ready?, 'backup' => Dir.exist?(backups))
      end

      def open_backups
        UI.openURL(backups.tr('/', '\\')) if Dir.exist?(backups)
      end

      # Bản sao lưu của phần mềm vừa sửa gần nhất, không thì của phần mềm vừa dùng
      def backups
        ids = [@tab.undo.last&.app, front&.app, 'su', 'max', 'cad'].compact.uniq
        folders = ids.map { |id| id == 'su' ? File.join(Store.root, 'sao_luu') : File.join(File.dirname(Store.root), BACKUPS[id], 'sao_luu') }
        folders.find { |folder| Dir.exist?(folder) } || folders.first
      end

      def undone_line(_count, complete)
        undo = @tab.undo
        done = undo.done.map { |window, steps| "#{Links::NAMES[window.app]} #{steps} bước" }.join(', ')
        return "Đã hoàn tác cả lượt vừa rồi (#{done}). Muốn lấy lại thì bấm Ctrl+Y trong phần mềm đó." if complete

        done.empty? ? "Chưa lùi được. #{undo.reason}".strip : "Đã hoàn tác #{done}. Phần còn lại chưa lùi được. #{undo.reason}".strip
      end

      # ---- khung

      def ask(kinds, files, detail, place = nil, &done)
        super
        UI::HtmlDialog.on_front&.call if @questions.any?
      end
    end
  end
end
