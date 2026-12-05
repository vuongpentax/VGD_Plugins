# frozen_string_literal: true

module VGD
  module Pack
    module UI
      extend self

      def show
        return unless Compatibility.supported?
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return
        end
        @dialog = ::UI::HtmlDialog.new(
          dialog_title: 'VGD Package', preferences_key: 'VGD_Package_Main',
          scrollable: true, resizable: true, width: 900, height: 640,
          min_width: 720, min_height: 480, style: ::UI::HtmlDialog::STYLE_DIALOG
        )
        @dialog.set_file(File.join(ROOT, 'ui', 'dialog.html'))
        @dialog.add_action_callback('scan') { |_context| scan_project }
        @dialog.add_action_callback('inspectEnscape') { |_context| inspect_enscape }
        @dialog.add_action_callback('collect') { |_context, zip, relink, selected, skp| collect(zip.to_s == 'true', relink.to_s == 'true', selected.to_s == 'true', skp.to_s == 'true') }
        @dialog.add_action_callback('openLog') { |_context| open_log }
        @dialog.add_action_callback('resolve') { |_context, subfolders| resolve_missing(subfolders.to_s == 'true') }
        @dialog.add_action_callback('exportList') { |_context| export_list }
        @dialog.add_action_callback('bulk') { |_context, mode| bulk(mode.to_s) }
        @dialog.add_action_callback('close') { |_context| @dialog.close }
        @dialog.show
      rescue StandardError => e
        ::UI.messagebox("VGD Package không thể mở giao diện.\n#{e.message}")
      end

      # Nút toolbar: đang đóng thì mở, đang mở thì đóng.
      def toggle
        dialog_open? ? close_dialog : show
      end

      def dialog_open?
        !!(@dialog && @dialog.visible?)
      end

      def close_dialog
        @dialog.close if dialog_open?
      end

      def scan_project
        model = Sketchup.active_model
        data = Scanner.new.report(model)
        @dialog.execute_script("window.VGDPack.showScan(#{JSON.generate(data)})")
      rescue StandardError => e
        show_error(e)
      end

      # Xuất danh sách tài nguyên (cả map Enscape) ra file CSV.
      def export_list
        model = Sketchup.active_model
        path = ::UI.savepanel('Xuất danh sách tài nguyên', model.path.to_s.empty? ? nil : File.dirname(model.path), 'VGD_Package_assets.csv')
        return unless path
        File.write(path, Scanner.to_csv(Scanner.new.report(model)), encoding: 'UTF-8')
        @dialog.execute_script("window.VGDPack.showMessage('Đã xuất danh sách: #{path.gsub('\\', '/').gsub("'", "\\\\'")}')")
      rescue StandardError => e
        show_error(e)
      end

      BULK_MODES = {
        'set_path' => [:set_path, 'đổi MỌI đường dẫn map Enscape sang thư mục đã chọn'],
        'strip' => [:strip, 'chỉ giữ TÊN FILE trong đường dẫn map Enscape (Enscape có tìm lại được hay không chưa kiểm chứng)'],
        'delete_missing' => [:delete_missing, 'XÓA đường dẫn của các map Enscape không còn file']
      }.freeze

      # Sửa hàng loạt đường dẫn Enscape: xem trước số lượng, xác nhận, rồi làm trong một bước Ctrl+Z.
      def bulk(key)
        mode, description = BULK_MODES[key]
        return unless mode
        model = Sketchup.active_model
        folder = nil
        if mode == :set_path
          start = model.path.to_s.empty? ? nil : File.dirname(model.path)
          folder = ::UI.select_directory(title: 'Chọn thư mục đặt đường dẫn map Enscape', directory: start)
          return unless folder
        end
        count = Collector.bulk_paths(model, mode, folder: folder)[:count]
        return notify(nil, 'Không có đường dẫn nào cần đổi.') if count.zero?
        question = "Sẽ #{description}: #{count} đường dẫn.\nHoàn tác bằng Ctrl+Z. Nên làm trên bản sao model."
        return unless ::UI.messagebox(question, ::MB_OKCANCEL) == ::IDOK
        done = Collector.bulk_paths(model, mode, folder: folder, apply: true)[:count]
        @dialog.execute_script("window.VGDPack.showMessage('Đã sửa #{done} đường dẫn map Enscape. Nhớ lưu model (Ctrl+S).')")
      rescue StandardError => e
        show_error(e)
      end

      def inspect_enscape
        model = Sketchup.active_model
        path = ::UI.savepanel('Xuất báo cáo kiểm tra Enscape (chỉ đọc)', model.path.to_s.empty? ? nil : File.dirname(model.path),
                              'VGD_Package_Enscape_Research.json')
        return unless path
        data = Research::EnscapeInspector.inspect(model)
        File.open(path, 'wb') { |file| file.write(JSON.pretty_generate(data).encode('UTF-8')) }
        @dialog.execute_script("window.VGDPack.showResearch(#{JSON.generate({ 'path' => path, 'entries' => data['dictionary_entries'] })})")
      rescue StandardError => e
        show_error(e)
      end

      # Gom texture vào <thư mục chọn>/maps (+ maps.zip, + bản sao .skp nếu chọn). Có chọn relink thì đổi đường dẫn map Enscape
      # trong model thành maps/<tên> (Ctrl+Z được). selected: chỉ gom vật liệu của đối tượng đang chọn.
      def collect(zip, relink, selected, copy_skp)
        model = Sketchup.active_model
        only = nil
        if selected
          only = Collector.materials_of(model.selection)
          return notify(nil, 'Chưa chọn đối tượng nào có vật liệu để gom.') if only.empty?
        end
        plan = Collector.plan(model, only: only)
        return notify(plan, 'Không có texture nào để gom.') if plan[:items].empty?
        start = model.path.to_s.empty? ? nil : File.dirname(model.path)
        dir = ::UI.select_directory(title: 'Chọn thư mục để gom texture (sẽ tạo thư mục maps trong đó)', directory: start)
        return Collector.discard(plan) unless dir
        return Collector.discard(plan) unless confirm_collect(plan, dir, start, zip, relink, copy_skp)
        resolver = conflict_resolver(plan[:conflicts].size + Collector.existing_conflicts(plan, dir))
        progress = ->(done, total, name) { Sketchup.status_text = "VGD Package: gom #{done}/#{total} #{name}" }
        result = Collector.run(plan, dir, on_conflict: resolver, zip: zip, relink: relink ? model : nil, model: model,
                               copy_skp: copy_skp, progress: progress)
        @last_log = result[:log_file]
        Sketchup.status_text = 'VGD Package: gom xong'
        @dialog.execute_script("window.VGDPack.showCollect(#{JSON.generate(result.reject { |k, _| k == :log })})")
      rescue StandardError => e
        Collector.discard(plan)
        show_error(e)
      end

      def confirm_collect(plan, dir, start, zip, relink, copy_skp)
        sketch = format('%.1f', plan[:total_bytes] / 1_048_576.0)
        question = "Gom #{plan[:items].size - plan[:missing].size} file (#{sketch} MB) vào:\n#{File.join(dir, Collector::FOLDER)}" \
                   "#{zip ? "\nvà tạo #{Collector::FOLDER}.zip (kèm file .skp)" : ''}#{copy_skp ? "\nvà copy file .skp vào #{dir}" : ''}" \
                   "\n\n#{plan[:missing].size} file bị thiếu trên máy này sẽ được bỏ qua." \
                   "#{relink ? "\n\nĐường dẫn map Enscape trong model sẽ đổi thành maps/<tên file> (hoàn tác bằng Ctrl+Z). Chưa kiểm chứng với Enscape thật; nên thử trên bản sao model." : ''}" \
                   "#{relink && start && File.expand_path(dir) != File.expand_path(start) ? "\n\nLƯU Ý: thư mục này khác thư mục chứa file .skp, nên trên máy này Enscape sẽ không thấy maps/. Bản zip thì đúng." : ''}"
        ::UI.messagebox(question, ::MB_OKCANCEL) == ::IDOK
      end

      # Mỗi file trùng tên khác nội dung hỏi một lần; nếu còn nhiều file trùng thì hỏi thêm "áp dụng cho tất cả".
      def conflict_resolver(total_conflicts)
        remembered = nil
        lambda do |info|
          next remembered if remembered
          text = "File \"#{info[:name]}\" (vật liệu: #{info[:material]}) trùng tên với một file KHÁC nội dung.\n\n" \
                 "Có: ghi đè\nKhông: đổi tên (thêm số thứ tự)\nHủy: giữ file cũ, không chép"
          choice = case ::UI.messagebox(text, ::MB_YESNOCANCEL)
                   when ::IDYES then :overwrite
                   when ::IDNO then :rename
                   else :keep
                   end
          if total_conflicts > 1 && ::UI.messagebox('Áp dụng lựa chọn này cho các file trùng tên còn lại?', ::MB_YESNO) == ::IDYES
            remembered = choice
          end
          choice
        end
      end

      def open_log
        return ::UI.messagebox('Chưa có nhật ký. Hãy chạy Collect trước.') unless @last_log && File.file?(@last_log)
        ::UI.openURL("file:///#{@last_log.tr('\\', '/')}")
      end

      # Tìm map Enscape thiếu trong thư mục người dùng chọn (thường là thư mục maps vừa giải nén) và nối lại.
      def resolve_missing(subfolders)
        model = Sketchup.active_model
        start = model.path.to_s.empty? ? nil : File.dirname(model.path)
        dir = ::UI.select_directory(title: 'Chọn thư mục chứa map (ví dụ thư mục maps) để tìm map Enscape bị thiếu', directory: start)
        return unless dir
        preview = Collector.resolve(model, dir, subfolders: subfolders)
        return notify(nil, 'Không có map Enscape nào bị thiếu.') if preview[:found].zero? && preview[:still_missing].zero?
        return notify(nil, "Không tìm thấy file nào trong thư mục đã chọn (còn thiếu #{preview[:still_missing]}).") if preview[:found].zero?
        question = "Tìm thấy #{preview[:found]} map thiếu trong:\n#{dir}\n(còn #{preview[:still_missing]} chưa thấy).\n\nĐổi đường dẫn trong model sang các file này? Hoàn tác bằng Ctrl+Z."
        return unless ::UI.messagebox(question, ::MB_OKCANCEL) == ::IDOK
        result = Collector.resolve(model, dir, subfolders: subfolders, apply: true)
        @dialog.execute_script("window.VGDPack.showMessage('Đã nối lại #{result[:relinked]} đường dẫn map Enscape; còn thiếu #{result[:still_missing]}. Nhớ lưu model (Ctrl+S).')")
      rescue StandardError => e
        show_error(e)
      end

      def notify(plan, message)
        Collector.discard(plan)
        @dialog.execute_script("window.VGDPack.showMessage('#{message}')")
      end

      private

      def show_error(error)
        message = error.message.to_s.gsub('\\', '\\\\').gsub("'", "\\'").gsub("\n", '\\n')
        @dialog.execute_script("window.VGDPack.showError('#{message}')") if @dialog
      rescue StandardError
        ::UI.messagebox("VGD Package: #{error.message}")
      end
    end
  end
end
