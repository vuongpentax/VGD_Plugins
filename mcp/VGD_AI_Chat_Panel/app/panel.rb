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

      def initialize(undo)
        super(nil)
        @undo = undo
        found = Shared.pointed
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
      # Đoạn chat ở nơi khác đưa vào danh sách
      OTHERS = 15
      BACKUPS = { 'max' => Links::Max::FOLDER, 'cad' => Links::Cad::FOLDER }.freeze
      LOOKING = { 'windows' => 'Đang xem các cửa sổ đang mở', 'open_app' => 'Đang mở phần mềm' }.freeze

      # dock: khối dựng phần chỗ đặt khung. on_open: báo đang mở mấy cửa sổ của ba phần mềm, để biết lúc nào tự tắt. on_quit: người dùng bấm tắt hẳn bong bóng
      def initialize(dock: nil, on_open: nil, on_quit: nil)
        @make_dock = dock
        @on_open = on_open
        @on_quit = on_quit
        super()
      end

      # Bong bóng sắp tắt
      def close
        shutdown
      end

      private

      def new_links
        @links = AppLinks.new
      end

      def new_dock(on_change, on_fail)
        @make_dock ? @make_dock.call(on_change, on_fail) : NoDock.new
      end

      def add_callbacks
        super
        @dialog.add_action_callback('quit_bubble') { |_| @on_quit&.call }
        @dialog.add_action_callback('craft') { |_| push_craft }
        @dialog.add_action_callback('craft_on') { |_, id, on| craft_on(id.to_s, on == true) }
        @dialog.add_action_callback('craft_folder') { |_| craft_folder && push_craft }
        @dialog.add_action_callback('note_view') { |_, app, pid| note_view(app.to_s, pid.to_i) }
        @dialog.add_action_callback('note_spot') { |_, id, key, x, y| note_spot(id.to_s, key, x.to_f, y.to_f) }
      end

      def new_tools
        PanelTools.new { |kinds, files, detail, place, &done| ask(kinds, files, detail, place, &done) }.tap do |tools|
          tools.turn_info = -> { turn_info }
          tools.front = -> { front }
          tools.on_change = ->(window, tool, can) { @work.undo.changed(window, tool, can) }
          tools.on_note = ->(line) { log_work('note', line) }
          tools.on_work = ->(window) { push_programs(window) }
          tools.on_craft = ->(id) { push_craft(id) }
          tools.on_open = ->(id) { push('type' => 'open_app', 'id' => id) }
        end
      end

      def own_tools
        PanelTools::OWN
      end

      def first_tab
        SharedTab.new(EveryUndo.new(@links)).tap { |tab| tab.name = talk_name }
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
        return unless @links.craft_value['list'].any? { |app| app['id'] == id }

        on = false if on && Craft.wrong_folder(Craft.folder) && !craft_folder
        @links.turn(id, on)
        push_craft
      end

      # Trả về true khi đã có thư mục dùng được
      def craft_folder
        return UI.messagebox('Bot đang làm dở. Chờ xong rồi đổi thư mục.') && false if @turn

        chosen = UI.select_directory(title: 'Chọn thư mục cho app Craft. Bot chỉ được dùng file trong thư mục này', directory: Craft.folder)
        return false unless chosen

        why = Craft.wrong_folder(chosen.tr('\\', '/'))
        return UI.messagebox("Chưa đổi được: #{why}.") && false if why

        Store.save_setting(Craft::FOLDER_SETTING, chosen.tr('\\', '/'))
        @links.close_crafts
        true
      end

      # ---- đoạn chat đang chung

      def look_around
        @on_open&.call(@turn ? 1 : @links.windows.size)
        return if @turn || @tab.undo.running?

        @links.look
        see_front
        push_programs
        follow
        super
      rescue SystemCallError
        nil
      end

      # Nhắn ở khung chat riêng trong SketchUp thì khung này đi theo đoạn đó
      def follow
        found = Shared.pointed
        return if found.nil? || found[:file] == @tab.file

        @tab.join(found[:file])
        other_chat
      end

      def offer; end

      def place_tab
        @tab.name = talk_name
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
        @front = found.pid if found
      end

      # Chỉ mở một cửa sổ thì là nó
      def front
        open = @links.windows
        open.find { |window| window.pid == @front } || (open.first if open.size == 1)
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
      end

      def place_line
        parts = %w[su max cad].map do |id|
          open = @links.of(id).windows
          "#{Links::NAMES[id]}: #{open.empty? ? 'chưa mở' : open.map { |window| opened(window) }.join(', ')}"
        end
        used = front
        "Nhắn ở bong bóng chung. #{parts.join('; ')}. Người dùng vừa dùng: #{used ? "#{Links::NAMES[used.app]}, #{used.name}" : 'chưa rõ'}#{". #{@links.craft_line}" if @links.craft_line}"
      end

      def opened(window)
        "#{window.path.empty? ? window.name : window.path}#{" (cửa sổ #{window.pid})" if @links.of(window.app).windows.size > 1}#{" đang chọn #{window.picked} đối tượng" if window.app == 'su'}"
      end

      # ---- một lượt

      def start_turn(text, images, spoken = false, files = [])
        @words = spoken ? '' : text.to_s
        @spoken = spoken
        @number = SecureRandom.hex(6)
        super
      end

      # Gửi kèm mỗi lần gọi vào SketchUp, để bên đó xét phép y như khung chat riêng (desk.rb)
      def turn_info
        { 'so' => @number, 'cap' => @gate.mode, 'thu_muc' => @gate.folder, 'loi' => @words, 'luu' => !@spoken && Store.settings['save_open'] == true }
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

        id = name[LINKED_TOOL, 1] || (name.start_with?('su_') || @links.of('su').find(name) ? 'su' : nil)
        return super unless id && !PanelTools::OWN.include?(name)

        window = @links.of(id).target
        place = "#{Links::NAMES[id]}#{" (#{window.name})" if window}"
        id == 'su' && TOOL_NAMES[name] ? "#{place}: #{TOOL_NAMES[name].sub('Đang', 'đang').sub(' trong SketchUp', '')}" : "#{place}: đang làm"
      end

      # ---- đoạn chat cũ: của đoạn đang mở, rồi tới các đoạn khác trên máy

      def old_list
        here = @tab.data['old'].map { |chat| old_title(chat) }
        here + other_chats.map { |entry| { 'at' => entry[:at], 'title' => "#{entry[:title]}#{" (#{entry[:place]})" if entry[:place]}" } }
      end

      def other_chats
        @others = Dir.children(Store.chats).grep(/\A\w+\.json\z/).map { |name| File.join(Store.chats, name) }.reject { |file| file == @tab.file }
                     .sort_by { |file| -Store.looks(file).to_a.first.to_f }.first(OTHERS * 2).map { |file| summary(file) }.compact.first(OTHERS)
      end

      # Đọc một lần, tới khi tệp đổi
      def summary(file)
        looks = Store.looks(file)
        kept = (@summaries ||= {})[file]
        return kept[1] if kept && kept[0] == looks

        data = Store.peek(file)
        first = data.is_a?(Hash) && data['log'].to_a.find { |m| m['role'] == 'user' }
        entry = first ? { file: file, title: first['text'].to_s[0, 80], place: data['ten'], at: Time.at(looks[0]).strftime('%d/%m/%Y %H:%M') } : nil
        @summaries[file] = [looks, entry]
        entry
      end

      def open_old(index)
        own = @tab.data['old'].size
        return super if index < own
        return unless !working_here? && (entry = @others.to_a[index - own])

        @tab.join(entry[:file])
        Shared.point(entry[:file], entry[:place] || talk_name)
        other_chat
      end

      def delete_old(index)
        own = @tab.data['old'].size
        return super if index < own
        return unless (entry = @others.to_a[index - own])

        unless Store.loose?(entry[:file])
          push('type' => 'message', 'role' => 'note', 'text' => "Đoạn này đi theo file #{entry[:place] || 'SketchUp'}. Muốn xoá thì mở file đó trong SketchUp rồi bấm Chat mới, xoá trong danh sách cũ.")
          return
        end
        FileUtils.rm_f(entry[:file])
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

      def push_outside; end

      def ask(kinds, files, detail, place = nil, &done)
        super
        UI::HtmlDialog.on_front&.call if @questions.any?
      end
    end
  end
end
