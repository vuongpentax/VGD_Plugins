# encoding: UTF-8
require 'sketchup.rb'
require 'json'
require_relative 'code_files'
VGD::Render::CODE_FILES.each { |name| require_relative name unless name == 'main' }

# Menu Extensions > VGD dùng chung: mọi plugin VGD lấy cùng một menu (SketchUp không gộp các menu trùng tên).
module VGD
  def self.menu
    @extensions_menu ||= ::UI.menu('Extensions').add_submenu('VGD')
  end unless respond_to?(:menu)
end

module VGD
  module Render
    extend self

    def show_dialog
      Dialog.show
    end

    # Nút toolbar là nút bật / tắt (quy tắc chung của repo): đang mở thì đóng, đang đóng thì mở. Mục menu chỉ mở.
    def toggle_dialog
      Dialog.visible? ? Dialog.close : Dialog.show
    end

    # reload.rb kiểm tra cú pháp cả bộ file trước khi nạp nên lỗi cú pháp không làm hỏng bản đang chạy.
    def reload_extension
      if Dialog.busy?
        UI.messagebox("Đang ghi thứ tự lắp vào model.\nHãy chờ xong rồi tải lại code.")
        return false
      end
      load File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'reload.rb')
      UI.messagebox("Đã tải lại VGD Render #{VERSION}.")
      true
    rescue ScriptError, StandardError => error
      tail = error.is_a?(SyntaxError) ? 'Bản đang chạy được giữ nguyên.' : 'Hãy mở lại SketchUp nếu giao diện báo lỗi.'
      UI.messagebox("Tải lại thất bại:\n#{error.class}: #{error.message}\n\n#{tail}")
      false
    end

    unless @registered
      ui_dir = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'ui')
      new_command = lambda do |title, svg, tip, &action|
        command = UI::Command.new(title, &action)
        command.small_icon = command.large_icon = File.join(ui_dir, svg)
        command.tooltip = title
        command.status_bar_text = tip
        command
      end
      window_tip = 'Mở cửa sổ VGD Render: render thời gian thực và sơ đồ lắp ráp.'
      @command = new_command.call('VGD Render', 'render.svg', window_tip) { show_dialog }
      @toolbar_command = new_command.call('VGD Render', 'render.svg', window_tip) { toggle_dialog }
      # Bộ nút đồng bộ như D5 trên toolbar SketchUp: đồng bộ một lần, LiveSync, đồng bộ góc nhìn.
      @sync_command = new_command.call('Đồng bộ sang Render', 'sync.svg',
                                       'Gửi phần model vừa đổi sang khung Render (cửa sổ đang đóng thì mở ở chế độ Render).') { Dialog.sync_now }
      @live_command = new_command.call('LiveSync', 'live_sync.svg',
                                       'Bật / tắt tự cập nhật khung Render mỗi khi sửa model.') { Dialog.toggle_live }
      @live_command.set_validation_proc { Dialog.live? ? MF_CHECKED : MF_UNCHECKED }
      @view_command = new_command.call('Đồng bộ góc nhìn', 'view_sync.svg',
                                       'Bật / tắt: khung Render đi theo góc nhìn của SketchUp.') { Dialog.toggle_view_sync }
      @view_command.set_validation_proc { Dialog.view_sync? ? MF_CHECKED : MF_UNCHECKED }
      # Công cụ Đặt đèn (như Light của D5): bấm lên mặt trong khung nhìn SketchUp, khung Render hiện đèn ngay.
      @light_command = new_command.call('Đặt đèn', 'light.svg',
                                        'Đặt đèn cho Render: bấm lên một mặt trong model (gõ 1, 2, 3 rồi Enter để đổi loại đèn).') do
        Sketchup.active_model.select_tool(LightTool.new)
      end
      menu = ::VGD.menu.add_submenu('VGD Render')
      menu.add_item(@command)
      menu.add_item(@sync_command)
      menu.add_item(@live_command)
      menu.add_item(@view_command)
      menu.add_item(@light_command)
      menu.add_item('Tải lại code') { reload_extension }
      @toolbar = UI::Toolbar.new('VGD RND')
      [@toolbar_command, @sync_command, @live_command, @view_command, @light_command].each { |command| @toolbar.add_item(command) }
      # Lần đầu cài thì hiện thanh công cụ; các lần sau giữ trạng thái người dùng đã chọn.
      @toolbar.get_last_state == TB_NEVER_SHOWN ? @toolbar.show : @toolbar.restore
      @registered = true
    end
  end
end
