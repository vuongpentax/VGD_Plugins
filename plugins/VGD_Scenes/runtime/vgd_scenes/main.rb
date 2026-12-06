# frozen_string_literal: true
require 'sketchup.rb'
require 'uri'
require_relative 'utils'
require_relative 'dim_bridge'
require_relative 'section_set'
require_relative 'sheet_layout'
require_relative 'auto_dim'
require_relative 'layout_doc'
require_relative 'designer_scene'
require_relative 'designer'
require_relative 'title_block'
require_relative 'sheet_builder'
require_relative 'geometry'
require_relative 'scenes'
require_relative 'frame'
require_relative 'export'
require_relative 'transfer'
require_relative 'camera'
# Menu Extensions > VGD dùng chung: mọi plugin VGD lấy cùng một menu (SketchUp không gộp các menu trùng tên).
module VGD
  def self.menu
    @extensions_menu ||= ::UI.menu('Extensions').add_submenu('VGD')
  end unless respond_to?(:menu)
end

module VGD
  module Scenes
    VERSION = '1.6.3-beta.1'.freeze unless const_defined?(:VERSION, false)
    # Danh sách file nạp lại khi "Tải lại code" (trùng các require_relative ở đầu file, main nạp cuối).
    CODE_FILES = %w[utils dim_bridge section_set sheet_layout auto_dim layout_doc title_block sheet_builder geometry scenes frame export
                    transfer camera designer_scene designer main].freeze unless const_defined?(:CODE_FILES, false)
    # Clears the section preview before SketchUp saves, so Ctrl+S never writes it.
    class SaveGuard < Sketchup::ModelObserver
      def onPreSaveModel(model)
        SectionPreview.before_save(model)
      rescue StandardError => error
        Sketchup.status_text = "VGD Scenes: chưa tắt được xem trước mặt cắt trước khi lưu: #{error.message}"
      end
    end
    class << self
      def state
        model = Sketchup.active_model
        SectionPreview.clear_if_stale(model)
        { model: model.object_id.to_s, title: model.title.empty? ? 'Model chưa lưu' : model.title,
          selection: model.selection.count { |e| Geometry.instance?(e) }, editing: !model.active_path.nil?,
          scenes: SceneStore.list(model), native_order_supported: model.pages.respond_to?(:reorder), native_order_dirty: SceneStore.ordered(model) != model.pages.to_a,
          section_sets: SectionSet.presets, dim_available: DimBridge.available?, presets: SceneFrame.presets(model), settings: settings(model), camera: CameraControl.state(model), frame_cleanup: SceneFrame.cleanup_state(model),
          current_frame: live_frame(model) || (model.pages.selected_page ? SceneFrame.read(model.pages.selected_page, settings(model)) : SceneFrame.from_camera(model.active_view.camera, settings(model))),
          frame_active: model.active_view.camera.aspect_ratio > 0, grid_active: FrameTool.active?, busy: !@job.nil?,
          transfer: @transfer_pending && @transfer_pending[:model].equal?(model) ? @transfer_pending[:preview] : nil }
      end

      def live_frame(model)
        preview = @live_frame
        unless preview && preview[:model].equal?(model) && preview[:page] == model.pages.selected_page
          @live_frame = nil
          return
        end
        preview[:frame]
      end

      def preview_frame(model, frame)
        @live_frame = { model: model, page: model.pages.selected_page, frame: frame }
      end

      def send_event(event, data)
        return unless @dialog && @dialog.visible?
        @dialog.execute_script("window.VGDScenes && window.VGDScenes.receive(#{event.to_json}, #{data.to_json});")
      rescue StandardError => e
        puts "[VGD Scenes] Dialog: #{e.message}"
      end

      def sync_frame
        send_event('frame', { frame_active: Sketchup.active_model.active_view.camera.aspect_ratio > 0, grid_active: FrameTool.active? })
      end

      def checked_model(data)
        model = Sketchup.active_model
        raise ArgumentError, 'Model đã đổi. Làm mới trước khi thao tác.' unless data['model'].to_s == model.object_id.to_s
        model
      end

      def dispatch(action, data)
        raise ArgumentError, 'Dữ liệu giao diện không hợp lệ.' unless data.is_a?(Hash)
        model = checked_model(data)
        raise 'Đang xuất. Hủy hoặc chờ hoàn tất trước khi đổi scene.' if @job && !%w[cancel refresh].include?(action)
        SectionPreview.clear unless %w[sectionPreview refresh].include?(action)
        result = case action
                 when 'refresh' then nil
                 when 'generate' then SceneStore.generate(model, data.fetch('settings'))
                 when 'section' then SceneStore.generate(model, data.fetch('settings'), true)
                 when 'rename' then SceneStore.rename(model, data['id'], data['name'])
                 when 'capture' then SceneStore.capture(model, data['id'])
                 when 'update' then SceneStore.update_sources(model, data['ids'])
                 when 'delete' then SceneStore.delete(model, data['ids'])
                 when 'reorder' then SceneStore.reorder(model, data['ids'] || data['id'], data['before'], data['order'])
                 when 'syncOrder' then SceneStore.sync_order(model, data['order'])
                 when 'renameMany' then SceneStore.rename_many(model, data)
                 when 'sectionSet' then SectionSet.apply(model, data.fetch('settings'))
                 when 'sheetTitleBlock' then sheet_title_block
                 when 'sheetPlan' then sheet_plan(model, data)
                 when 'sheetExport' then sheet_export(model, data)
                 when 'sheetOpen' then sheet_open(data['what'])
                 when 'openDesigner' then Designer.open && nil
                 when 'sectionPreview' then SectionPreview.update(model, data.fetch('settings'))
                 when 'sectionCancel' then { success: true, message: 'Đã tắt xem trước mặt cắt.' }
                 when 'copyView' then SceneTransfer.copy_view(model)
                 when 'pasteView' then SceneTransfer.paste_view(model)
                 when 'cameraElevation' then CameraControl.elevation(model, data['camera'])
                 when 'cameraPreview' then CameraControl.preview(model, data['camera'])
                 when 'saveFrames' then SceneFrame.apply(model, data)
                 when 'framePreset' then SceneFrame.preset(model, data)
                 when 'removeAllFrames' then SceneFrame.cleanup(model)
                 when 'restoreAllFrames' then SceneFrame.cleanup(model, true)
                 when 'copyScenes', 'saveScenes' then transfer_export(model, data, action == 'copyScenes')
                 when 'pasteScenes', 'loadScenes' then transfer_load(model, action == 'pasteScenes')
                 when 'cancelTransfer'
                   @transfer_pending = nil
                   { success: true, cancelled: true, message: 'Đã hủy nhập scene.' }
                 when 'applyTransfer'
                   pending = @transfer_pending
                   raise 'Bộ scene đã đổi hoặc model đã đổi. Paste/Nhập lại.' unless pending && pending[:model].equal?(model) && pending[:token] == data['token']
                   expected = pending[:preview][:scenes].each_with_object({}) { |entry, hash| hash[entry[:id]] = entry[:target_id] }
                   result = SceneTransfer.apply(model, pending[:data], data['ids'], data['mode'], expected)
                   @transfer_pending = nil
                   result
                 when 'visit'
                   raise 'Đóng edit Group/Component trước khi mở scene.' if model.active_path
                   model.pages.selected_page = SceneStore.find(model, data['id'])
                   { success: true, message: 'Đã mở scene.' }
                 when 'frame', 'fit', 'preview', 'toggle_frame', 'grid'
                   opts = options(data.fetch('settings'))
                   if action == 'grid'
                     FrameTool.toggle(model, opts)
                     { success: true, message: FrameTool.active? ? 'Đã bật lưới. Dùng chuột giữa để Orbit; Esc để tắt lưới.' : 'Đã tắt lưới; khung canh view giữ nguyên.' }
                   elsif action == 'toggle_frame'
                     toggle_frame(model, opts)
                   else
                     apply_frame(model, opts, action == 'fit', action == 'frame')
                   end
                 when 'cancel'
                   @job.cancel if @job
                   { success: true, message: 'Đang hủy sau ảnh hiện tại…' }
                 when 'openOutput'
                   raise 'Chưa có thư mục kết quả từ lượt xuất này.' unless @output_folder && File.directory?(@output_folder)
                   ::UI.openURL('file:///' + URI::DEFAULT_PARSER.escape(@output_folder.tr('\\', '/')))
                   nil
                 when 'export'
                   export_selected(model, data)
                   nil
                 else raise ArgumentError, 'Lệnh không được hỗ trợ.'
                 end
        @live_frame = nil if %w[visit generate section sectionSet capture saveFrames update delete removeAllFrames restoreAllFrames].include?(action)
        send_event(%w[sectionPreview sectionCancel].include?(action) ? 'preview' : 'result', result) if result
        send_event('state', state) unless %w[sectionPreview sectionCancel].include?(action)
        result
      rescue StandardError => e
        puts "[VGD Scenes] #{action}: #{e.message}\n#{Array(e.backtrace).first(5).join("\n")}"
        send_event(%w[sectionPreview sectionCancel].include?(action) ? 'preview' : 'result', { success: false, message: e.message })
        send_event('state', state)
        { success: false, message: e.message }
      end

      def export_selected(model, data)
        opts = options(data.fetch('settings'))
        ids = Array(data['ids']).uniq
        raise ArgumentError, 'Đánh dấu ít nhất một scene để xuất.' if ids.empty?
        raise ArgumentError, 'Đóng chế độ edit Group/Component trước khi xuất.' if model.active_path
        # VGD order is independent of native scene tabs and checkbox click order.
        pages = SceneStore.ordered(model).select { |p| ids.include?(p.persistent_id.to_s) }
        raise ArgumentError, 'Danh sách scene đã thay đổi. Làm mới và chọn lại.' unless pages.length == ids.length
        pages.each do |page|
          export_dimensions(SceneFrame.read(page, opts), opts['export_scale'])
        rescue StandardError => e
          raise ArgumentError, "#{page.name}: #{e.message}"
        end
        destination = if opts['format'] == 'pdf'
                        ::UI.savepanel('VGD · Lưu PDF nhiều trang', '', "#{clean_filename(opts['project'].empty? ? 'VGD_Scenes' : opts['project'])}.pdf")
                      else
                        ::UI.select_directory(title: 'VGD · Chọn thư mục xuất ảnh')
                      end
        unless destination
          send_event('result', { success: false, cancelled: true, message: 'Đã hủy chọn nơi lưu.' })
          return
        end
        raise ArgumentError, 'Thư mục đích không tồn tại.' unless File.directory?(opts['format'] == 'pdf' ? File.dirname(destination) : destination)
        if opts['format'] == 'pdf'
          directory = output_directory(File.dirname(destination), opts)
          filename = File.basename(destination).sub(/\.pdf\z/i, '')
          destination = available_path(directory, filename, 'pdf')
        else
          destination = output_directory(destination, opts)
        end
        @job = ExportJob.new(model, pages, opts, destination, lambda do |event, result|
          @job = nil if event == :complete
          @output_folder = opts['format'] == 'pdf' ? File.dirname(result[:path]) : result[:path] if event == :complete && result[:path]
          send_event(event == :complete ? 'exported' : 'progress', result)
          send_event('state', state) if event == :complete
        end)
        send_event('started', { total: pages.length })
        @job.start
      end

      def sheet_title_block
        path = ::UI.openpanel('VGD · Chọn PDF khung tên', '', 'PDF|*.pdf||')
        return { success: false, cancelled: true, message: 'Đã hủy chọn khung tên.' } unless path
        @title_block = TitleBlock.import(path)
        info = @title_block.slice('width_mm', 'height_mm', 'paper').merge('name' => File.basename(path))
        paper = info['paper'] ? "khổ #{info['paper']}" : "kích thước #{info['width_mm']}×#{info['height_mm']} mm (không phải A4–A1)"
        { success: true, title_block: info, message: "Đã nhập khung tên #{info['name']} · #{paper}." }
      end

      def sheet_plan(model, data)
        ids = Array(data['ids']).map(&:to_s).uniq
        opts = options(data.fetch('settings'))
        paper = @title_block && @title_block['paper']
        opts = opts.merge('paper' => paper) if paper && data['use_title_block']
        items = SheetLayout.items(model, ids)
        free = %w[top bottom left right].to_h { |side| ["reserve_#{side}_mm", data["reserve_#{side}_mm"].to_f] }
        plan = SheetLayout.plan(items, opts.merge(free).merge('one_per_sheet' => data['one_per_sheet'] == true))
        { success: true, plan: plan, message: plan['warnings'].empty? ? "Đã dàn #{items.length} view lên #{plan['sheets'].length} trang, #{data['one_per_sheet'] == true ? 'mỗi view một trang' : "tỷ lệ 1:#{SheetLayout.format_scale(plan['denominator'])}"}." : plan['warnings'].join(' ') }
      end

      def sheet_export(model, data)
        raise ArgumentError, 'Đóng chế độ edit Group/Component trước khi xuất.' if model.active_path
        raise 'SketchUp này không có LayOut API (cần SketchUp Pro).' unless SheetBuilder.available?
        plan = SheetLayout.sanitize(model, data['plan'])
        folder = ::UI.select_directory(title: 'VGD · Chọn thư mục lưu bản vẽ')
        return { success: false, cancelled: true, message: 'Đã hủy chọn nơi lưu.' } unless folder
        raise ArgumentError, 'Thư mục đích không tồn tại.' unless File.directory?(folder)
        name = clean_filename(data['name'].to_s.strip.empty? ? (model.title.empty? ? 'VGD_Sheets' : model.title) : data['name'].to_s)
        folder = output_directory(folder, DEFAULTS.merge('date_folder' => false))
        built = SheetBuilder.build(model, plan, folder, 'name' => name, 'title_block' => data['use_title_block'] ? @title_block : nil, 'pdf' => data['pdf'] != false, 'dims' => data['dims'] == true, 'render' => data['render'])
        @sheet_result = built
        @output_folder = folder
        detail = built['warnings'].empty? ? '' : " Lưu ý: #{built['warnings'].join(' ')}"
        { success: true, sheet: built.slice('layout', 'pdf', 'sheets'), message: "Đã xuất #{built['sheets']} trang: #{built['pdf'] || built['layout']}.#{detail}" }
      end

      def sheet_open(what)
        raise 'Chưa có bản vẽ nào vừa xuất.' unless @sheet_result
        path = what == 'layout' ? @sheet_result['layout'] : (@sheet_result['pdf'] || @sheet_result['layout'])
        raise 'Không thấy file đã xuất.' unless path && File.file?(path)
        ::UI.openURL('file:///' + URI::DEFAULT_PARSER.escape(path.tr('\\', '/')))
        nil
      end

      def transfer_export(model, data, clipboard)
        SceneTransfer.guard(model)
        ids = Array(data['ids']).map(&:to_s)
        if clipboard && ids.empty?
          page = model.pages.selected_page
          raise 'Chọn scene cần copy trước. Lưu view nếu vừa chỉnh camera.' unless page && page.valid?
          ids = [page.persistent_id.to_s]
        end
        ids = nil if !clipboard && data['scope'] == 'all'
        destination = clipboard ? SceneTransfer.clipboard_path : ::UI.savepanel('VGD · Xuất bộ góc scene', '', 'VGD_Scenes.vgdscenes.json')
        return { success: false, cancelled: true, message: 'Đã hủy chọn tệp.' } unless destination
        unless clipboard
          destination += '.vgdscenes.json' unless destination.downcase.end_with?('.vgdscenes.json')
          destination = available_path(File.dirname(destination), File.basename(destination, '.vgdscenes.json'), 'vgdscenes.json')
        end
        bundle = SceneTransfer.bundle(model, ids)
        FileUtils.mkdir_p(File.dirname(destination)) if clipboard
        SceneTransfer.write(destination, bundle, clipboard)
        { success: true, message: clipboard ? "Đã copy #{bundle['scenes'].length} scene đã lưu. Mở file B và Paste scenes." : "Đã xuất #{bundle['scenes'].length} scene: #{destination}" }
      end

      def transfer_load(model, clipboard)
        SceneTransfer.guard(model)
        source = clipboard ? SceneTransfer.clipboard_path : ::UI.openpanel('VGD · Nhập bộ góc scene', '', 'JSON|*.vgdscenes.json;*.json||')
        return { success: false, cancelled: true, message: 'Đã hủy chọn tệp.' } unless source
        bundle = SceneTransfer.read(source)
        token = SecureRandom.hex(16)
        @transfer_pending = { model: model, data: bundle, token: token, preview: SceneTransfer.preview(model, bundle, token) }
        { success: true, message: "Chọn scene và cách xử lý trùng trước khi nhập #{bundle['scenes'].length} góc nhìn." }
      end

      def transfer_command(action)
        raise 'Đang xuất, hãy chờ hoàn tất.' if @job
        SectionPreview.clear
        result = case action
                 when 'copyView' then SceneTransfer.copy_view(Sketchup.active_model)
                 when 'pasteView' then SceneTransfer.paste_view(Sketchup.active_model)
                 when 'copyScenes' then transfer_export(Sketchup.active_model, { 'ids' => [] }, true)
                 when 'saveScenes' then transfer_export(Sketchup.active_model, { 'scope' => 'all' }, false)
                 else transfer_load(Sketchup.active_model, action == 'pasteScenes')
                 end
        open if @transfer_pending && %w[pasteScenes loadScenes].include?(action)
        Sketchup.status_text = "[VGD] #{result[:message]}"
        send_event('result', result)
        send_event('state', state)
        result
      rescue StandardError => e
        ::UI.messagebox("VGD Scenes\n#{e.message}")
        { success: false, message: e.message }
      end

      def open
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          send_event('state', state)
          return
        end
        @dialog = ::UI::HtmlDialog.new(dialog_title: "VGD Scenes · #{VERSION}", preferences_key: 'VGD.Scenes.Dialog.v1',
          scrollable: false, resizable: true, width: 800, height: 760, min_width: 620, min_height: 540,
          style: ::UI::HtmlDialog::STYLE_DIALOG)
        @dialog.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'dialog.html'))
        @dialog.add_action_callback('ready') { |_context, _payload| send_event('state', state) }
        @dialog.add_action_callback('action') do |_context, payload|
          begin
            data = JSON.parse(payload)
            dispatch(data.fetch('action'), data)
          rescue StandardError => e
            send_event('result', { success: false, message: "Dữ liệu không hợp lệ: #{e.message}" })
          end
        end
        @save_guard ||= SaveGuard.new
        @guarded_model = Sketchup.active_model
        @guarded_model.add_observer(@save_guard)
        @dialog.set_on_closed do
          SectionPreview.clear
          @guarded_model.remove_observer(@save_guard) if @guarded_model && @guarded_model.valid?
          @guarded_model = nil
          @dialog = nil; @transfer_pending = nil; @job.cancel if @job
        end
        @dialog.show
      end

      def quick_views
        raise 'Đang xuất, hãy chờ hoàn tất.' if @job
        SectionPreview.clear
        model = Sketchup.active_model
        result = SceneStore.generate(model, settings(model).merge('views' => %w[ISO TOP FRONT RIGHT]))
        send_event('state', state)
        Sketchup.status_text = "[VGD] #{result[:message]}"
      rescue StandardError => e
        ::UI.messagebox("VGD Scenes\n#{e.message}")
      end

      def capture_current_view
        raise 'Đang xuất, hãy chờ hoàn tất trước khi cập nhật scene.' if @job
        model = Sketchup.active_model
        raise 'Đóng edit Group/Component trước khi cập nhật view.' if model.active_path
        page = model.pages.selected_page
        raise 'Chọn một scene trước, chỉnh góc nhìn rồi bấm Lưu view.' unless page && page.valid?
        SectionPreview.clear
        result = SceneStore.capture(model, page.persistent_id.to_s)
        @live_frame = nil
        Sketchup.status_text = "[VGD] #{result[:message]}"
        send_event('result', result)
        send_event('state', state)
        result
      rescue StandardError => e
        ::UI.messagebox("VGD Scenes\n#{e.message}")
        { success: false, message: e.message }
      end

      def cleanup_frames_command(restore = false)
        raise 'Đang xuất, hãy chờ hoàn tất trước khi đổi khung scene.' if @job
        model = Sketchup.active_model
        raise 'Đóng edit Group/Component trước khi đổi khung scene.' if model.active_path
        if !restore
          count = SceneFrame.cleanup_state(model)[:count]
          question = "Bỏ khung xám của tất cả #{count} scene có khung trong model và view hiện tại?\nÁp dụng cả scene ngoài VGD. Giữ kích thước xuất VGD đã lưu; khung nhìn sẽ theo cửa sổ SketchUp.\nSau đó lưu SKP để gửi. Có lệnh Khôi phục khung nếu cần."
          return { success: false, cancelled: true, message: 'Đã hủy bỏ khung scene.' } unless ::UI.messagebox(question, MB_YESNO) == IDYES
        end
        result = SceneFrame.cleanup(model, restore)
        Sketchup.status_text = "[VGD] #{result[:message]}"
        send_event('result', result); send_event('state', state)
        result
      rescue StandardError => error
        ::UI.messagebox("VGD Scenes\n#{error.message}")
        { success: false, message: error.message }
      end

      # Nạp lại mã mà không cần mở lại SketchUp. Kiểm tra cú pháp cả bộ file trước: có lỗi thì giữ nguyên bản đang chạy.
      def reload
        if @job
          ::UI.messagebox('VGD Scenes đang xử lý (xuất hoặc tạo trang). Hãy chờ xong rồi tải lại code.')
          return false
        end
        dir = __dir__.dup.force_encoding(Encoding::UTF_8)
        files = [File.join(File.dirname(dir), 'vgd_scenes.rb')] + CODE_FILES.map { |name| File.join(dir, "#{name}.rb") }
        files.each { |file| RubyVM::InstructionSequence.compile_file(file) }
        loading = true # từ đây lỗi nghĩa là đã nạp dở, không còn "giữ nguyên bản đang chạy"
        reopen = @dialog && @dialog.visible?
        @dialog.close if reopen # set_on_closed gỡ observer và hủy việc đang chờ
        old_version = VERSION
        old_files = CODE_FILES
        verbose = $VERBOSE
        $VERBOSE = nil # tránh cảnh báo "hằng số đã khai báo" khi nạp lại
        begin
          Scenes.send(:remove_const, :VERSION)
          Scenes.send(:remove_const, :CODE_FILES)
          files.each { |file| load file }
        rescue ScriptError, StandardError
          Scenes.const_set(:VERSION, old_version) unless Scenes.const_defined?(:VERSION, false)
          Scenes.const_set(:CODE_FILES, old_files) unless Scenes.const_defined?(:CODE_FILES, false)
          raise
        ensure
          $VERBOSE = verbose
        end
        Scenes.open if reopen
        ::UI.messagebox("Đã tải lại VGD Scenes #{Scenes::VERSION}.")
        true
      rescue ScriptError, StandardError => error
        ::UI.messagebox("Tải lại thất bại:\n#{error.class}: #{error.message}\n\n#{loading ? 'Hãy mở lại SketchUp nếu giao diện báo lỗi.' : 'Bản đang chạy được giữ nguyên.'}")
        false
      end

      def initialize_ui
        return if @initialized
        menu = ::VGD.menu.add_submenu('VGD Scenes')
        open_command = ::UI::Command.new('VGD Scenes · Bảng điều khiển') { open }
        quick_command = ::UI::Command.new('VGD · Tạo/cập nhật 4 view nhanh') { quick_views }
        capture_command = ::UI::Command.new('VGD · Lưu view') { capture_current_view }
        copy_command = ::UI::Command.new('VGD · Copy camera và khung') { transfer_command('copyView') }
        paste_command = ::UI::Command.new('VGD · Paste camera và khung') { transfer_command('pasteView') }
        [open_command, quick_command].each do |command|
          command.small_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'icon.svg')
          command.large_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'icon.svg')
        end
        quick_command.small_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'quick_views.svg')
        quick_command.large_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'quick_views.svg')
        capture_command.small_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'update_view.svg')
        capture_command.large_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'update_view.svg')
        open_command.tooltip = 'VGD Scenes · Bảng điều khiển'
        quick_command.tooltip = 'VGD · Tạo/cập nhật 4 view nhanh'
        capture_command.tooltip = 'VGD · Lưu view'
        open_command.status_bar_text = 'Mở bảng điều khiển VGD Scenes để tạo, quản lý và xuất các góc nhìn.'
        quick_command.status_bar_text = 'Tạo hoặc cập nhật nhanh 4 góc nhìn cho đối tượng đang chọn.'
        capture_command.status_bar_text = 'Lưu view, hiển thị, mặt cắt và khung hiện tại vào scene đang chọn.'
        [[copy_command, 'copy_scene.svg'], [paste_command, 'paste_scene.svg']].each do |command, icon|
          command.small_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), icon)
          command.large_icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), icon)
        end
        copy_command.tooltip = 'VGD · Copy camera và khung'
        paste_command.tooltip = 'VGD · Paste camera và khung'
        copy_command.status_bar_text = 'Sao chép camera và khung hiện tại để dán vào view khác.'
        paste_command.status_bar_text = 'Dán camera và khung vào view đang hoạt động.'
        menu.add_item(open_command); menu.add_item(quick_command); menu.add_item(capture_command)
        @toolbar = ::UI::Toolbar.new('VGD SCN')
        @toolbar.add_item(open_command); @toolbar.add_item(quick_command); @toolbar.add_item(capture_command)
        @toolbar.add_item(copy_command); @toolbar.add_item(paste_command)
        menu.add_item(copy_command); menu.add_item(paste_command)
        menu.add_item('VGD · Layout') { Designer.open }
        menu.add_item('VGD · Xuất toàn bộ góc scene ra JSON') { transfer_command('saveScenes') }
        menu.add_item('VGD · Nhập góc scene từ JSON') { transfer_command('loadScenes') }
        menu.add_item('VGD · Bỏ khung xám tất cả scene để gửi SKP') { cleanup_frames_command }
        menu.add_item('VGD · Khôi phục khung scene đã bỏ') { cleanup_frames_command(true) }
        # Lần đầu cài (SketchUp chưa từng hiện thanh này) thì hiện ngay; các lần sau giữ trạng thái người dùng đã chọn.
        @toolbar.get_last_state == TB_NEVER_SHOWN ? @toolbar.show : @toolbar.restore
        menu.add_item('Hiện thanh công cụ VGD Scenes') { @toolbar.show }
        menu.add_item('Tải lại code') { reload }
        @initialized = true
      end
    end
    initialize_ui
  end
end
