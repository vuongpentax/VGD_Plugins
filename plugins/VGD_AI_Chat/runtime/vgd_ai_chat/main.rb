# encoding: UTF-8
require 'json'
require 'fileutils'

module VGD
  def self.menu
    @extensions_menu ||= ::UI.menu('Extensions').add_submenu('VGD')
  end unless respond_to?(:menu)
end

module VGD
  module AiChat
    # Danh sách nạp dùng chung cho lúc khởi động và lúc tải lại
    CODE_FILES = %w[version store shared guides win_process mcp_server teach rules experience plugin_commands risk consent stash full_access gate guard ruby_runner pins pin_view pin_panel own_undo turn_undo changes backup query models meter limits solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot voice office dxf layout_book attachments sent_files places notes note_view tools skills engines windows relay links megasu_tools outside_server mcpb outside peer desk turn setup tab win_window bubble dock chat].freeze
    CODE_CLASSES = %i[Store Shared Guides WinProcess McpServer Teach Rules Experience PluginCommands Risk Consent Stash FullAccess Gate Guard Permit RubyRunner Pins PinDrawing PinOverlay PinView PinTool PinPanel
                      OwnUndo TurnUndo Changes Backup Query Models Meter Limits Solids Shape Builder Editor TagKinds Survey Takeoff Checkup ViewState Scenes Shot Voice Office Dxf LayoutZip LayoutBook Attachments SentFiles Places Notes NoteView Tools Skills Engines Windows Relay Links MegasuTools InsideServer OutsideServer Mcpb Outside Peer DeskServer Desk Turn Setup Tab WinWindow Bubble Dock Chat].freeze

    # Mở file khác, đổi tab (SketchUp 2027): việc đang nhắm file cũ thì phải xem lại model
    class AppWatcher < Sketchup::AppObserver
      def expectsStartupModelNotifications
        true
      end

      def onNewModel(model)
        AiChat.watch(model)
        AiChat.doors.each { |door| door.model_opened(model) }
      end

      def onOpenModel(model)
        onNewModel(model)
      end

      def onActivateModel(model)
        AiChat.watch_once(model)
      end

      # Có từ SketchUp 2027
      def onCloseModel(model)
        AiChat.unwatch(model)
      end

      def onQuit
        AiChat.doors.each(&:shutdown)
      end
    end

    # Lưu lần đầu hoặc lưu sang tên mới thì đoạn chat nhớ tên mới. Model đổi, Undo, Redo thì ghim comment được đọc lại
    class SaveWatcher < Sketchup::ModelObserver
      def onPostSaveModel(model)
        Desk.current.model_saved(model)
      end

      def onTransactionCommit(model)
        AiChat.model_changed(:committed, model)
      end

      def onTransactionUndo(model)
        AiChat.model_changed(:undone, model)
      end

      def onTransactionRedo(model)
        AiChat.model_changed(:redone, model)
      end

      def onTransactionAbort(model)
        AiChat.model_changed(nil, model)
      end
    end

    # Chỉ ghi nhận rồi đọc lại sau, không đọc hay sửa model ngay trong lúc SketchUp đang báo
    def self.model_changed(what, model)
      Pins.refresh
      doors.each { |door| door.model_changed(what, model) }
    end

    # Hai đường nhận việc từ ngoài SketchUp: Claude bên ngoài, và bong bóng chung là khung chat của plugin
    def self.doors
      [Outside.current, Desk.current]
    end

    def self.watch(model)
      return unless model

      @save_watcher ||= SaveWatcher.new
      model.remove_observer(@save_watcher)
      model.add_observer(@save_watcher)
      # Bản cũ chỉ mở một file, và có thể dùng lại chính model đó cho file mới
      watched.clear unless Tab.multi?
      watched[model] = true
      Pins.forget(Tab.multi? ? model : nil)
      PinView.show(model)
    end

    # Các model đang mở mà plugin đã gắn bộ theo dõi
    def self.watched
      @watched ||= {}.compare_by_identity
    end

    # Tab mà SketchUp không báo lúc mở thì gắn khi thấy nó lần đầu
    def self.watch_once(model)
      watch(model) unless model.nil? || watched.key?(model)
    end

    def self.unwatch(model)
      watched.delete(model)
      Pins.forget(model)
    end

    def self.open_models
      watched.keys.select(&:valid?) | [Sketchup.active_model || nil].compact
    end

    def self.code_paths
      CODE_FILES.map { |f| File.join(__dir__.dup.force_encoding('UTF-8'), "#{f}.rb") }
    end

    def self.reload
      return UI.messagebox(OLD_VERSION) if old_version?

      busy = doors.map(&:busy_reason).compact.first
      return UI.messagebox("#{busy} Hãy chờ xong rồi tải lại code.") if busy

      begin
        code_paths.each { |path| RubyVM::InstructionSequence.compile_file(path) }
      rescue SyntaxError, SystemCallError => e
        return UI.messagebox("Tải lại thất bại:\n#{e.message}\nBản đang chạy được giữ nguyên.")
      end
      load_new_code
    end

    def self.load_new_code
      doors.each(&:shutdown)
      open_models.each { |model| PinView.hide(model) }
      CODE_CLASSES.each { |name| remove_const(name) if const_defined?(name, false) }
      code_paths.each { |path| load path }
      open_models.each { |model| PinView.show(model) }
      doors.each(&:start)
      UI.messagebox("Đã tải lại VGD AI Chat #{VERSION}.")
    rescue StandardError, ScriptError => e
      UI.messagebox("Tải lại thất bại:\n#{e.message}\nHãy mở lại SketchUp nếu giao diện báo lỗi.")
    end

    # Bản tên cũ (VGD Claude Chat) còn cài thì hai khung chat cùng sửa một model và ghi chung thư mục dữ liệu, nên bản này đứng chờ gỡ xong
    def self.old_version?
      return @old_version unless @old_version.nil?

      @old_version = !defined?(ClaudeChat).nil? || File.file?(File.join(File.dirname(__dir__.dup.force_encoding('UTF-8')), 'vgd_claude_chat.rb'))
    end

    OLD_VERSION = "Bản cũ VGD Claude Chat còn cài trong SketchUp.\n\nVào Extensions > Extension Manager gỡ VGD Claude Chat, rồi đóng và mở lại SketchUp. " \
                  'Đoạn chat, quy tắc, comment cũ vẫn còn nguyên.'.freeze

    NO_BUBBLE = 'Máy này chưa có bong bóng chat. Đóng SketchUp, giải nén gói cài VGD AI Chat rồi bấm CAI_DAT.BAT.'.freeze

    # Bật, tắt bong bóng chung (mcp/VGD_AI_Chat_Panel). SketchUp không có khung chat riêng
    def self.toggle
      return UI.messagebox(OLD_VERSION) if old_version?
      return UI.messagebox(NO_BUBBLE) unless Desk.installed?

      Desk.toggle_bubble
    rescue StandardError => e
      UI.messagebox("Không mở được bong bóng chat: #{e.message}\n#{NO_BUBBLE}")
    end

    def self.add_ui
      cmd = UI::Command.new('VGD AI Chat') { toggle }
      cmd.tooltip = 'Bật / tắt khung chat'
      cmd.status_bar_text = 'VGD AI Chat: gõ yêu cầu để model dựng và sửa hình trong file đang mở.'
      cmd.small_icon = cmd.large_icon = File.join(__dir__, 'icon.svg')
      menu = ::VGD.menu.add_submenu('VGD AI Chat')
      menu.add_item(cmd)
      menu.add_item('Tải lại code') { reload }
      bar = UI::Toolbar.new('VGD AIC')
      bar.add_item(cmd)
      # Lần đầu cài thì hiện ngay, các lần sau theo trạng thái người dùng để lại
      bar.get_last_state == TB_NEVER_SHOWN ? bar.show : bar.restore
    end

    unless file_loaded?(__FILE__)
      code_paths.each { |path| load path }
      add_ui
      unless old_version?
        Sketchup.add_observer(AppWatcher.new)
        watch(Sketchup.active_model)
        doors.each(&:start)
      end
      file_loaded(__FILE__)
    end
  end
end
