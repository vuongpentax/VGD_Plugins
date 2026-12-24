# encoding: UTF-8
require 'json'

module VGD
  module ClaudeChat
    # Các công cụ Claude dùng trong SketchUp
    class Tools
      MAX_TEXT = 30_000
      # Lệnh Ruby đụng tới file, chương trình khác, mạng, hoặc mở/đóng model: phải hỏi người dùng
      RISKY = /
        \bFile\.(delete|unlink|rename|write|binwrite|truncate|symlink)\b | \bIO\.(write|binwrite|popen|copy_stream)\b |
        \bFile\.(open|new)\s*\(?[^)\n]*['"][rwa]?b?[wa+] | \bFileUtils\b | \bDir\.(rmdir|delete|unlink)\b |
        \b(system|exec|spawn|fork)\b\s*[('"] | ` | %x[\W] | \bOpen3\b | \bpopen\b | \bWIN32OLE\b | \bFiddle\b |
        \bNet::HTTP\b | \bopen-uri\b | \bURI\.open\b | \b(TCP|UDP)Socket\b | \bHttp::Request\b | \bUI\.openURL\b |
        \.save_as\b | \bSketchup\.(open_file|file_new|quit|undo|send_action)\b | \binstance_eval\b | \bENV\b
      /x.freeze

      # ask: gọi khi cần hỏi, nhận (tiêu đề, nội dung) và khối nhận true hoặc false
      def initialize(&ask)
        @ask = ask
      end

      def list
        [
          tool('run_ruby', 'Chạy Ruby trong cửa sổ SketchUp đang chat và trả về giá trị của biểu thức cuối. ' \
                           'Đơn vị nội bộ là inch, dùng .mm. Bọc mọi thay đổi trong start_operation và commit_operation.',
               { 'code' => { 'type' => 'string' } }, ['code']),
          tool('model_info', 'Tên file, tag, scene, đối tượng cấp ngoài và phần đang chọn, kích thước mm.', {}, []),
          tool('screenshot', 'Ảnh khung nhìn hiện tại của SketchUp để kiểm tra kết quả.', {}, []),
          tool('user_image', 'Xem ảnh người dùng dán vào khung chat.', { 'name' => { 'type' => 'string' } }, ['name']),
          tool('approve', 'Hỏi người dùng cho phép một thao tác. Hệ thống tự gọi.',
               { 'tool_name' => { 'type' => 'string' }, 'input' => { 'type' => 'object' }, 'tool_use_id' => { 'type' => 'string' } },
               %w[tool_name input])
        ]
      end

      def call(name, args, &done)
        case name
        when 'run_ruby' then run_ruby(args['code'].to_s, &done)
        when 'model_info' then done.call(text(model_info))
        when 'screenshot' then done.call(screenshot)
        when 'user_image' then done.call(user_image(args['name'].to_s))
        when 'approve' then approve(args, &done)
        else done.call(text("Không có công cụ #{name}", true))
        end
      end

      private

      def tool(name, description, properties, required)
        { 'name' => name, 'description' => description,
          'inputSchema' => { 'type' => 'object', 'properties' => properties, 'required' => required } }
      end

      def text(value, error = false)
        value = value.to_s.dup
        value = value.encode('UTF-8', invalid: :replace, undef: :replace).scrub
        value = "#{value[0, MAX_TEXT]}\n[đã cắt bớt]" if value.size > MAX_TEXT
        { 'content' => [{ 'type' => 'text', 'text' => value }], 'isError' => error }
      end

      def run_ruby(code, &done)
        return done.call(evaluate(code)) unless code =~ RISKY

        @ask.call('Lệnh này đụng tới file hoặc chương trình ngoài model', code) do |allowed|
          done.call(allowed ? evaluate(code) : text('Người dùng không cho phép chạy lệnh này.', true))
        end
      end

      # Đoạn code hỏng nào cũng chỉ trả lỗi về cho Claude, không làm tắt SketchUp
      def evaluate(code)
        text(eval(code, TOPLEVEL_BINDING.dup, 'claude_chat')) # rubocop:disable Security/Eval
      rescue Exception => e # rubocop:disable Lint/RescueException
        text("#{e.class}: #{e.message}\n#{Array(e.backtrace).first(4).join("\n")}", true)
      end

      def approve(args)
        input = args['input'] || {}
        detail = input['command'] || input['file_path'] || input['url'] || JSON.pretty_generate(input)
        @ask.call("Claude muốn dùng #{args['tool_name']}", detail.to_s) do |allowed|
          answer = allowed ? { 'behavior' => 'allow', 'updatedInput' => input } : { 'behavior' => 'deny', 'message' => 'Người dùng không cho phép.' }
          yield text(JSON.generate(answer))
        end
      end

      def model_info
        model = Sketchup.active_model
        return 'Chưa mở model nào' unless model

        items = ->(list) { list.first(100).map { |e| describe(e) } }
        JSON.pretty_generate(
          'file' => model.path, 'chua_luu' => model.modified?, 'tag' => model.layers.map(&:name),
          'scene' => model.pages.map(&:name), 'so_doi_tuong_ngoai' => model.entities.size,
          'doi_tuong' => items.call(model.entities.select { |e| e.respond_to?(:definition) }),
          'dang_chon' => items.call(model.selection.to_a)
        )
      end

      def describe(entity)
        info = { 'loai' => entity.class.name.split('::').last, 'id' => entity.persistent_id, 'tag' => entity.layer.name }
        info['ten'] = [entity.name, entity.definition.name].reject(&:empty?).join(' / ') if entity.respond_to?(:definition)
        box = entity.bounds
        info['min_mm'] = box.min.to_a.map { |v| v.to_mm.round(1) }
        info['max_mm'] = box.max.to_a.map { |v| v.to_mm.round(1) }
        info
      end

      def user_image(name)
        file = File.join(Store.run_dir, File.basename(name))
        return text('Không có ảnh này', true) unless name.start_with?('anh_') && File.file?(file)

        image(file, 'image/png')
      end

      def screenshot
        view = Sketchup.active_model&.active_view
        return text('Chưa mở model nào', true) unless view

        file = File.join(Store.run_dir, 'view.jpg')
        width = [view.vpwidth, 1400].min
        view.write_image(filename: file, width: width, height: (width * view.vpheight / view.vpwidth.to_f).round,
                         antialias: true, compression: 0.85)
        image(file, 'image/jpeg')
      end

      def image(file, type)
        { 'content' => [{ 'type' => 'image', 'mimeType' => type, 'data' => [File.binread(file)].pack('m0') }], 'isError' => false }
      end
    end
  end
end
