# encoding: UTF-8
require 'json'
require 'fileutils'

module VGD
  module AiChat
    # Hoàn tác cả lượt trong 3ds Max, AutoCAD: phần nối đếm từng lần sửa và tự lùi, chỉ khi không có thao tác của người dùng xen vào
    class ThereUndo
      # links: đường nối. tool: tên công cụ hoàn tác của phần nối
      def initialize(links, tool)
        @links = links
        @tool = tool
        clear
      end

      attr_reader :reason

      def start(_model)
        clear
      end

      def clear
        @count = 0
        @running = false
        @reason = nil
      end

      # Vừa sửa xong một lần. can: lần đó lùi được
      def changed(tool, can)
        if tool == 'undo_last' then @count -= 1 if @count.positive?
        elsif can then @count += 1
        end
      end

      def ready?
        !@running && @count.positive?
      end

      def running?
        @running
      end

      def others
        0
      end

      # done nhận [số bước đã lùi, đã lùi hết chưa]
      def run(&done)
        return unless ready?

        @running = true
        call(nil) do |result|
          ticket = result.dig('_meta', Links::TICKET)
          next finish(result, &done) unless ticket.is_a?(Hash)

          call(ticket['ve']) { |answer| finish(answer, &done) }
        end
      end

      def mark; end
      def outcome; end

      private

      # Người dùng bấm nút là cho phép, nên không qua gate.rb
      def call(ticket, &done)
        link, tool = @links.find(@tool)
        return done.call('isError' => true, 'content' => [{ 'type' => 'text', 'text' => 'Chưa nối được.' }]) unless link

        @links.call(link, tool, { 'so' => @count }, ticket, &done)
      end

      def finish(result)
        good = result['isError'] != true
        count = @count
        clear
        @reason = result['content'].to_a.map { |part| part['text'] }.compact.first unless good
        yield(good ? count : 0, good)
      end
    end

    # Đoạn chat đang chung. Không gắn với file .skp nào nên path luôn trống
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

    # Khung tự do trong 3ds Max: chỗ đứng do khung dock của 3ds Max lo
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
    end

    # Khung chat trong 3ds Max, AutoCAD. Phần chat, cấp độ quyền, model, quy tắc đều là của Chat; ở đây chỉ đổi những chỗ gắn với SketchUp
    class Panel < Chat
      # Hỏi phần mềm đang mở file nào, mỗi chừng này giây
      ASK_FILE = 3
      UNSAVED = { 'max' => 'Cảnh chưa lưu', 'cad' => 'Bản vẽ chưa lưu' }.freeze
      BACKUPS = { 'max' => Links::Max::FOLDER, 'cad' => Links::Cad::FOLDER }.freeze
      # Đoạn chat ở nơi khác đưa vào danh sách
      OTHERS = 15

      # home: đường nối tới phần mềm đang chứa khung (home.rb). dock: khối dựng phần áp mép, nil là để phần mềm lo
      def initialize(home, others, dock: nil)
        @home = home
        @all_links = [home, *others]
        @make_dock = dock
        @opened = ''
        @asked_at = Time.at(0)
        super()
      end

      # Phần chat sắp tắt theo phần mềm
      def close
        shutdown
      end

      private

      def new_links
        @links = Links.new(@all_links)
      end

      def new_dock(on_change, on_fail)
        @make_dock ? @make_dock.call(on_change, on_fail) : NoDock.new
      end

      def new_tools
        PanelTools.new { |kinds, files, detail, &done| ask(kinds, files, detail, &done) }.tap do |tools|
          tools.changed_there = ->(_link, tool, result) { @work.undo.changed(tool, result.dig('_meta', 'hoan_tac') == true) }
        end
      end

      def own_tools
        PanelTools::OWN
      end

      def first_tab
        SharedTab.new(ThereUndo.new(@links, @home.id == 'max' ? 'max_undo_last' : 'cad_undo_last')).tap { |tab| tab.name = file_name }
      end

      # ---- đoạn chat đang chung

      def look_around
        return if @turn || @tab.undo.running?

        follow
        super
        ask_file if Time.now - @asked_at > ASK_FILE
      rescue SystemCallError
        nil
      end

      # Nhắn ở SketchUp hay phần mềm kia thì khung này đi theo đoạn đó
      def follow
        found = Shared.pointed
        return if found.nil? || found[:file] == @tab.file

        @tab.join(found[:file])
        other_chat
      end

      def offer; end

      def place_tab
        @tab.name = file_name
      end

      # Thư mục của cuộc trò chuyện đang dở được giữ, vì Claude Code tìm cuộc trò chuyện cũ theo thư mục
      def work_folder(tab = @tab)
        kept = tab.data['thu_muc'] if tab.data['sessions'].to_h['claude']
        [Store.settings['folder'], kept, (File.dirname(@opened) unless @opened.empty?), File.join(ENV['USERPROFILE'].to_s, 'Documents')]
          .compact.find { |f| f != '.' && File.directory?(f) } || Dir.pwd
      end

      # ---- file đang mở trong phần mềm

      def file_name
        @opened.empty? ? UNSAVED[@home.id] : File.basename(@opened)
      end

      def ask_file
        @asked_at = Time.now
        @links.ask_home('vgd/tep') do |result|
          path = result['tep']
          next if path.nil? || @turn || path.to_s.tr('\\', '/') == @opened

          @opened = path.to_s.tr('\\', '/')
          @tab.name = file_name
          push('type' => 'file', 'file' => @tab.name, 'folder' => work_folder)
          push_mode
        end
      end

      def place_line
        "#{Shared.name}: file #{@opened.empty? ? 'chưa lưu' : @opened}"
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
        Shared.point(entry[:file], entry[:place] || file_name)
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

      def backups
        File.join(File.dirname(Store.root), BACKUPS[@home.id], 'sao_luu')
      end

      def undone_line(count, complete)
        return super if complete

        "Chưa lùi được. #{@tab.undo.reason}".strip
      end

      # ---- khung

      def push_outside; end

      def ask(kinds, files, detail, &done)
        super
        UI::HtmlDialog.on_front&.call if @questions.any?
      end
    end
  end
end
