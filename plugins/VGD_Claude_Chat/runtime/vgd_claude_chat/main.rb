# encoding: UTF-8
require 'json'
require 'fileutils'

module VGD
  def self.menu
    @extensions_menu ||= ::UI.menu('Extensions').add_submenu('VGD')
  end unless respond_to?(:menu)
end

module VGD
  module ClaudeChat
    # Danh sách nạp dùng chung cho lúc khởi động và lúc tải lại
    CODE_FILES = %w[version store win_process mcp_server tools skills engines turn setup chat].freeze
    CODE_CLASSES = %i[Store WinProcess McpServer Tools Skills Engines Turn Setup Chat].freeze

    # Đổi file trong cùng cửa sổ thì khung chat chuyển sang đoạn chat của file đó
    class AppWatcher < Sketchup::AppObserver
      def onNewModel(_model)
        ClaudeChat.chat.switch_model
      end

      def onOpenModel(_model)
        ClaudeChat.chat.switch_model
      end

      def onQuit
        ClaudeChat.chat.shutdown
      end
    end

    def self.code_paths
      CODE_FILES.map { |f| File.join(__dir__.dup.force_encoding('UTF-8'), "#{f}.rb") }
    end

    def self.chat
      @chat ||= Chat.new
    end

    def self.reload
      busy = chat.busy_reason
      return UI.messagebox("#{busy} Hãy chờ xong rồi tải lại code.") if busy

      begin
        code_paths.each { |path| RubyVM::InstructionSequence.compile_file(path) }
      rescue SyntaxError, SystemCallError => e
        return UI.messagebox("Tải lại thất bại:\n#{e.message}\nBản đang chạy được giữ nguyên.")
      end
      load_new_code
    end

    def self.load_new_code
      reopen = chat.visible?
      chat.shutdown
      @chat = nil
      CODE_CLASSES.each { |name| remove_const(name) if const_defined?(name, false) }
      code_paths.each { |path| load path }
      chat.show if reopen
      UI.messagebox("Đã tải lại VGD Claude Chat #{VERSION}.")
    rescue StandardError, ScriptError => e
      UI.messagebox("Tải lại thất bại:\n#{e.message}\nHãy mở lại SketchUp nếu giao diện báo lỗi.")
    end

    def self.add_ui
      cmd = UI::Command.new('VGD Claude Chat') { chat.toggle }
      cmd.tooltip = 'Bật / tắt khung chat trong SketchUp'
      cmd.status_bar_text = 'VGD Claude Chat: gõ yêu cầu để model dựng và sửa hình trong file đang mở.'
      cmd.small_icon = cmd.large_icon = File.join(__dir__, 'icon.svg')
      menu = ::VGD.menu.add_submenu('VGD Claude Chat')
      menu.add_item(cmd)
      menu.add_item('Tải lại code') { reload }
      bar = UI::Toolbar.new('VGD CLD')
      bar.add_item(cmd)
      # Lần đầu cài thì hiện ngay, các lần sau theo trạng thái người dùng để lại
      bar.get_last_state == TB_NEVER_SHOWN ? bar.show : bar.restore
    end

    unless file_loaded?(__FILE__)
      code_paths.each { |path| load path }
      add_ui
      Sketchup.add_observer(AppWatcher.new)
      file_loaded(__FILE__)
    end
  end
end
