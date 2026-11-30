# encoding: UTF-8
require 'base64'
require_relative 'version'
module VGD
  module Diagram
    module Dialog
      extend self

      def visible?
        @dlg && @dlg.visible?
      end

      def busy?
        @busy ? true : false
      end

      def close
        @dlg.close if @dlg
        @dlg = nil
      end

      def show
        if visible?
          @dlg.bring_to_front
          return
        end
        @dlg = UI::HtmlDialog.new(dialog_title: 'VGD Diagram', preferences_key: 'VGDDiagram',
                                  width: 1040, height: 780, min_width: 800, min_height: 640,
                                  resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
        @dlg.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'dialog.html'))
        callback('ready') do
          refresh_scope
          push_tree
          send_js('onVersion', 'version' => VERSION)
        end
        callback('refresh') { refresh_scope && push_tree }
        callback('select') { |json| select_group(JSON.parse(json).fetch('key')) }
        callback('save_orders') { |json| save_orders(JSON.parse(json).fetch('changes')) }
        callback('save_segments') { |json| save_segments(JSON.parse(json).fetch('segments')) }
        callback('suggest_orders') { suggest_orders }
        callback('export') { export_svg }
        callback('export_views') { |json| start_export(JSON.parse(json || '{}')) }
        callback('save_image') { |json| save_image(JSON.parse(json)) }
        callback('export_done') { finish_export }
        callback('export_video') { |json| start_video(JSON.parse(json || '{}')) }
        callback('save_video') { |json| save_video(JSON.parse(json)) }
        @dlg.show
      end

      def callback(name, &block)
        @dlg.add_action_callback(name) do |_context, payload|
          begin
            block.call(payload)
          rescue StandardError => error
            send_js('onError', 'message' => error.message)
          end
        end
      end

      def send_js(fn, data)
        @dlg.execute_script("VGD.#{fn}(#{JSON.generate(data)})") if @dlg
      end

      # Phạm vi = các đối tượng đang chọn trong model lúc bấm Làm mới.
      # Đổi lựa chọn trong model thì phải bấm Làm mới để cập nhật.
      def refresh_scope
        @scope_model = Sketchup.active_model
        @scope_ids = @scope_model.selection.to_a.map(&:entityID)
        true
      end

      # entityID chỉ có nghĩa trong đúng model lúc bấm Làm mới. Đã đổi sang file SketchUp khác thì phạm vi cũ bị bỏ
      # (không tìm theo số trong model mới, vì có thể trùng số với đối tượng khác).
      def scope_entities(model)
        return [] unless @scope_model.equal?(model)
        (@scope_ids || []).map { |id| model.find_entity_by_id(id) }.compact
      end

      def scope_tree(model)
        ModelIO.read_entities(scope_entities(model))
      end

      # Đơn vị chiều dài của file SketchUp đang mở (cài đặt Model Info > Units), để giao diện hiện khoảng cách đúng đơn vị đó.
      # Không đọc được thì dùng mm (đơn vị trong dữ liệu 3D).
      LENGTH_UNITS = { 0 => 'in', 1 => 'ft', 2 => 'mm', 3 => 'cm', 4 => 'm' }.freeze

      def length_unit(model)
        LENGTH_UNITS.fetch(model.options['UnitsOptions']['LengthUnit'], 'mm')
      rescue StandardError
        'mm'
      end

      def push_tree
        model = Sketchup.active_model
        entities = scope_entities(model)
        scene = Scene.build_from(entities)
        tree = numbered_tree(model, entities, scene)
        send_js('onTree', 'nodes' => tree, 'message' => scope_message(entities, tree))
        send_js('onScene', scene)
        send_js('onUnits', 'unit' => length_unit(model))
        push_segments(model, entities)
      end

      # Segment chuyển động đọc từ model. Lỗi đọc thì báo, không làm hỏng sơ đồ (model giữ nguyên).
      def push_segments(model, entities)
        keys = node_keys_by_entity(ModelIO.read_entities(entities))
        resolve = lambda do |pid|
          entity = model.find_entity_by_persistent_id(pid)
          entity && [entity.entityID, keys[entity.entityID]]
        end
        raw = Phasing.read(model)
        decoded = Phasing.decode(raw, resolve)
        # Chỉ hiện segment của món đang chọn; segment của món khác giữ lại để ghi lại khi lưu (không mất, không lẫn vào timeline này).
        shown, @hidden_segments = Phasing.partition(decoded['segments'])
        send_js('onSegments', 'segments' => shown, 'missing' => decoded['missing'], 'stored' => !raw.nil? && !shown.empty?)
      rescue ArgumentError => error
        @hidden_segments = []
        send_js('onSegmentsError', 'message' => error.message)
      end

      # Ghi segment vào model: khóa nhóm -> persistent_id của từng bản trong phạm vi đang chọn.
      def save_segments(segments)
        model = Sketchup.active_model
        entities = scope_entities(model)
        tree = ModelIO.read_entities(entities)
        pids_for = lambda do |key|
          node = Tree.find(tree, key)
          node ? node['ids'].map { |id| model.find_entity_by_id(id) }.compact.map(&:persistent_id) : []
        end
        data = Phasing.encode(Phasing.merge_hidden(segments, @hidden_segments || []), pids_for)
        busy { Phasing.write(model, data) }
        send_js('onToast', 'message' => segments_message(segments.size, data['missing']))
      end

      def segments_message(count, missing)
        return "Đã lưu #{count} segment chuyển động. Dùng Ctrl+Z để hoàn tác." if missing.zero?
        "Đã lưu #{count} segment. Bỏ qua #{missing} cấu kiện không còn trong model."
      end

      def node_keys_by_entity(nodes, keys = {})
        nodes.each do |node|
          node['ids'].each { |id| keys[id] = node['key'] }
          node_keys_by_entity(node['children'], keys)
        end
        keys
      end

      def scope_message(entities, tree)
        return 'Hãy chọn đối tượng trong model rồi bấm Làm mới.' if entities.empty?
        return 'Vùng chọn không có nhóm hoặc component nào.' if tree.empty?
        nil
      end

      # Cây có số nhãn cho các nhóm có hình học; khớp với số hiện trên mô hình 3D.
      def numbered_tree(model, entities = scope_entities(model), scene = Scene.build_from(entities))
        ids = scene['parts'].map { |part| part['id'] }.compact
        Tree.number(ModelIO.read_entities(entities), ids)
      end

      def suggest_orders
        model = Sketchup.active_model
        tree = numbered_tree(model)
        suggested = Tree.suggest(tree, ModelIO.node_positions(model, tree))
        send_js('onSuggested', 'changes' => suggested.map { |key, order| { 'key' => key, 'order' => order } })
      end

      def base_name(model)
        model.path.to_s.empty? ? 'so-do' : File.basename(model.path, '.skp')
      end

      def select_group(key)
        model = Sketchup.active_model
        node = Tree.find(scope_tree(model), key)
        raise ArgumentError, 'Không tìm thấy cấu kiện, hãy làm mới sơ đồ.' unless node
        count = ModelIO.select(model, node['ids'])
        send_js('onToast', 'message' => "Đã chọn #{count} bản \"#{node['name']}\" trong model.")
      end

      def save_orders(items)
        model = Sketchup.active_model
        changes = items.to_h { |item| [item.fetch('key'), item.fetch('order')] }
        tree = scope_tree(model)
        normalized = Tree.plan(tree, changes)
        result = busy { ModelIO.apply_orders(model, tree, normalized) }
        push_tree
        send_js('onToast', 'message' => save_message(result))
      end

      def save_message(result)
        return 'Đã lưu thứ tự lắp. Dùng Ctrl+Z để hoàn tác.' if result[:skipped].zero?
        "Đã lưu thứ tự lắp. Bỏ qua #{result[:skipped]} đối tượng bị khóa (mở khóa rồi lưu lại). Dùng Ctrl+Z để hoàn tác."
      end

      def export_svg
        path = UI.savepanel('Xuất sơ đồ lắp ráp', '', 'so-do-lap-rap.svg')
        return unless path
        path += '.svg' unless path.downcase.end_with?('.svg')
        busy { File.write(path, Tree.svg(scope_tree(Sketchup.active_model)), mode: 'wb') }
        send_js('onToast', 'message' => "Đã xuất sơ đồ: #{path}")
      end

      # Xuất ảnh các góc: giao diện vẽ bằng three.js (style mặc định SketchUp giả lập), rồi gửi từng ảnh về đây ghi ra file.
      IMAGE_FORMATS = %w[png jpg].freeze
      VIDEO_FORMATS = %w[webm mp4].freeze

      # Đuôi file người dùng gõ trong hộp lưu quyết định định dạng; không gõ thì dùng định dạng đã chọn.
      # Trả về [đường dẫn đã chuẩn hóa, định dạng].
      def resolve_format(path, allowed, fallback)
        ext = File.extname(path).delete('.').downcase
        return ["#{path}.#{fallback}", fallback] if ext.empty?
        raise ArgumentError, "Định dạng .#{ext} không được hỗ trợ. Chọn: #{allowed.join(', ')}." unless allowed.include?(ext)
        [path, ext]
      end

      def start_export(payload)
        model = Sketchup.active_model
        fallback = IMAGE_FORMATS.include?(payload['format']) ? payload['format'] : 'png'
        chosen = UI.savepanel('Lưu ảnh các góc, cụm và bước', '', "#{base_name(model)}.#{fallback}")
        return unless chosen
        path, format = resolve_format(chosen, IMAGE_FORMATS, fallback)
        @export = {
          'folder' => File.dirname(path),
          'base' => File.basename(path, File.extname(path)),
          'format' => format,
          'files' => []
        }
        send_js('onExport', 'format' => format)
      end

      # Video lắp ráp: chọn nơi lưu, giao diện quay bằng MediaRecorder rồi gửi file về đây (MP4 chỉ khi máy hỗ trợ).
      VIDEO_EXT = %w[webm mp4].freeze

      def start_video(payload)
        model = Sketchup.active_model
        fallback = VIDEO_FORMATS.include?(payload['format']) ? payload['format'] : 'webm'
        chosen = UI.savepanel('Lưu video lắp ráp', '', "#{base_name(model)}-lap-rap.#{fallback}")
        return unless chosen
        path, format = resolve_format(chosen, VIDEO_FORMATS, fallback)
        @video = { 'path' => path, 'format' => format }
        send_js('onVideo', 'format' => format)
      end

      # Video quay trong giao diện (WebM hoặc MP4): ghi file vào đường dẫn người dùng đã chọn khi bắt đầu xuất.
      def save_video(payload)
        raise 'Chưa chọn nơi lưu video.' unless @video && @video['path']
        ext = payload.fetch('ext')
        raise ArgumentError, "Định dạng video không khớp: #{ext}" unless VIDEO_EXT.include?(ext) && ext == @video['format']
        path = @video['path']
        data = payload.fetch('data').sub(%r{\Adata:video/[a-z0-9.+-]+;base64,}, '')
        busy { File.binwrite(path, Base64.decode64(data)) }
        @video = nil
        send_js('onToast', 'message' => "Đã lưu video: #{path}")
      end

      # Tên ảnh chỉ gồm chữ thường, số và dấu gạch ngang (ví dụ truoc, cum-01, buoc-02).
      IMAGE_KEY = /\A[a-z]+(-\d+)?\z/

      def save_image(payload)
        raise 'Chưa chọn nơi lưu ảnh.' unless @export
        key = payload.fetch('key')
        raise ArgumentError, "Tên ảnh không hợp lệ: #{key}" unless IMAGE_KEY.match?(key)
        ext = @export['format']
        path = File.join(@export['folder'], "#{@export['base']}-#{key}.#{ext}")
        data = payload.fetch('data').sub(%r{\Adata:image/[a-z]+;base64,}, '')
        busy { File.binwrite(path, Base64.decode64(data)) }
        @export['files'] << path
      end

      def finish_export
        export = @export
        @export = nil
        return unless export
        csv_path = File.join(export['folder'], "#{export['base']}-danh-sach.csv")
        busy { File.write(csv_path, Tree.csv(numbered_tree(Sketchup.active_model)), mode: 'wb') }
        send_js('onToast', 'message' => "Đã xuất #{export['files'].size} ảnh và danh sách vào #{export['folder']}.")
      end

      # Đánh dấu đang ghi model hoặc file để việc tải lại code không chạy giữa chừng.
      def busy
        @busy = true
        yield
      ensure
        @busy = false
      end
    end
  end
end
