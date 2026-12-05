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
        @dialog.add_action_callback('collect') { |_context, zip, relink| collect(zip.to_s == 'true', relink.to_s == 'true') }
        @dialog.add_action_callback('resolve') { |_context, subfolders| resolve_missing(subfolders.to_s == 'true') }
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

      # Gom texture vào <thư mục chọn>/maps (+ maps.zip nếu chọn). Có chọn relink thì đổi đường dẫn map Enscape trong model thành maps/<tên> (Ctrl+Z được).
      def collect(zip, relink)
        model = Sketchup.active_model
        plan = Collector.plan(model)
        return notify(plan, 'Không có texture nào để gom.') if plan[:items].empty?
        start = model.path.to_s.empty? ? nil : File.dirname(model.path)
        dir = ::UI.select_directory(title: 'Chọn thư mục để gom texture (sẽ tạo thư mục maps trong đó)', directory: start)
        return Collector.discard(plan) unless dir
        sketch = format('%.1f', plan[:total_bytes] / 1_048_576.0)
        question = "Gom #{plan[:items].size - plan[:missing].size} file (#{sketch} MB) vào:\n#{File.join(dir, Collector::FOLDER)}" \
                   "#{zip ? "\nvà tạo #{Collector::FOLDER}.zip" : ''}\n\n#{plan[:missing].size} file bị thiếu trên máy này sẽ được bỏ qua." \
                   "\nFile cùng tên trong thư mục maps sẽ bị ghi đè." \
                   "#{relink ? "\n\nĐường dẫn map Enscape trong model sẽ đổi thành maps/<tên file> (hoàn tác bằng Ctrl+Z). Chưa kiểm chứng với Enscape thật; nên thử trên bản sao model." : ''}" \
                   "#{relink && start && File.expand_path(dir) != File.expand_path(start) ? "\n\nLƯU Ý: thư mục này khác thư mục chứa file .skp, nên trên máy này Enscape sẽ không thấy maps/. Bản zip thì đúng." : ''}"
        return Collector.discard(plan) unless ::UI.messagebox(question, ::MB_OKCANCEL) == ::IDOK
        mode = conflict_mode(plan)
        return Collector.discard(plan) unless mode
        result = Collector.run(plan, dir, on_conflict: mode, zip: zip, relink: relink ? model : nil)
        @dialog.execute_script("window.VGDPack.showCollect(#{JSON.generate(result)})")
      rescue StandardError => e
        Collector.discard(plan)
        show_error(e)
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

      def conflict_mode(plan)
        return :overwrite if plan[:conflicts].empty?
        names = plan[:conflicts].first(8).map { |c| "• #{c[:name]} (#{c[:materials].join(', ')})" }.join("\n")
        text = "Có #{plan[:conflicts].size} tên file trùng nhưng nội dung KHÁC nhau:\n#{names}\n\n" \
               "Có: ghi đè (file sau đè file trước, một vật liệu sẽ hiện sai texture)\n" \
               "Không: thêm số thứ tự vào tên (wood.jpg, wood_2.jpg)\nHủy: dừng, không gom."
        case ::UI.messagebox(text, ::MB_YESNOCANCEL)
        when ::IDYES then :overwrite
        when ::IDNO then :rename
        end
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
