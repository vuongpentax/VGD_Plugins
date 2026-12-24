# encoding: UTF-8
require 'json'

module VGD
  module ClaudeChat
    # Các công cụ Claude dùng trong SketchUp
    class Tools
      # Mỗi lần trả tối đa chừng này ký tự, phần còn lại xem bằng read_more
      PAGE_TEXT = 8_000
      # Số đối tượng, số tag và scene mỗi lần xem gọn; xem đủ thì 80 đối tượng, mọi tag và scene
      PAGE_ITEMS = 40
      FULL_ITEMS = 80
      # Bề rộng ảnh khung nhìn (px): mặc định nhỏ cho đỡ token, cần nét thì xin thêm
      SHOT_WIDTH = 800
      SHOT_RANGE = (200..1400).freeze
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
        @long_text = ''
      end

      def list
        [
          tool('run_ruby', 'Chạy Ruby trong cửa sổ SketchUp đang chat và trả về giá trị của biểu thức cuối. ' \
                           'Đơn vị nội bộ là inch, dùng .mm. Bọc mọi thay đổi trong start_operation và commit_operation.',
               { 'code' => { 'type' => 'string' } }, ['code']),
          tool('model_info', "Tên file, tag, scene, đối tượng cấp ngoài và phần đang chọn (mm). Mỗi lần #{PAGE_ITEMS} đối tượng. " \
                             'bat_dau: xem tiếp từ số thứ tự đó. ten, tag: chỉ lấy đối tượng có tên chứa chữ đó, thuộc tag đó. ' \
                             "day_du: #{FULL_ITEMS} đối tượng và mọi tag, scene.",
               { 'bat_dau' => { 'type' => 'integer' }, 'ten' => { 'type' => 'string' }, 'tag' => { 'type' => 'string' },
                 'day_du' => { 'type' => 'boolean' } }, []),
          tool('screenshot', "Ảnh khung nhìn hiện tại của SketchUp để kiểm tra kết quả, rộng #{SHOT_WIDTH} px. " \
                             "Cần đọc chữ hoặc soi chi tiết thì đặt rong tới #{SHOT_RANGE.max}.",
               { 'rong' => { 'type' => 'integer' } }, []),
          tool('read_more', 'Xem tiếp kết quả dài gần nhất đã bị ngắt, từ ký tự bat_dau. Không chạy lại lệnh.',
               { 'bat_dau' => { 'type' => 'integer' } }, ['bat_dau']),
          tool('user_image', 'Xem ảnh người dùng dán vào khung chat.', { 'name' => { 'type' => 'string' } }, ['name']),
          tool('approve', 'Hỏi người dùng cho phép một thao tác. Hệ thống tự gọi.',
               { 'tool_name' => { 'type' => 'string' }, 'input' => { 'type' => 'object' }, 'tool_use_id' => { 'type' => 'string' } },
               %w[tool_name input])
        ]
      end

      def call(name, args, &done)
        case name
        when 'run_ruby' then run_ruby(args['code'].to_s, &done)
        when 'model_info' then done.call(paged(model_info(args)))
        when 'screenshot' then done.call(screenshot(args['rong']))
        when 'read_more' then done.call(read_more(args['bat_dau'].to_i))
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
        { 'content' => [{ 'type' => 'text', 'text' => clean(value) }], 'isError' => error }
      end

      def clean(value)
        value.to_s.encode('UTF-8', invalid: :replace, undef: :replace).scrub
      end

      # Kết quả dài: trả trang đầu và nói còn bao nhiêu, giữ lại cả bài để xem tiếp
      def paged(value, error = false)
        value = clean(value)
        return text(value, error) if value.size <= PAGE_TEXT

        @long_text = value
        text(text_page(0), error)
      end

      def text_page(start)
        stop = start + PAGE_TEXT
        page = @long_text[start, PAGE_TEXT]
        return page if stop >= @long_text.size

        "#{page}\n[Mới hiện tới ký tự #{stop} trong #{@long_text.size}. Cần phần sau thì gọi read_more bat_dau=#{stop}.]"
      end

      def read_more(start)
        return text("Không có phần nào từ ký tự #{start}, kết quả dài gần nhất có #{@long_text.size} ký tự.", true) unless (0...@long_text.size).cover?(start)

        text(text_page(start))
      end

      def run_ruby(code, &done)
        return done.call(evaluate(code)) unless code =~ RISKY

        @ask.call('Lệnh này đụng tới file hoặc chương trình ngoài model', code) do |allowed|
          done.call(allowed ? evaluate(code) : text('Người dùng không cho phép chạy lệnh này.', true))
        end
      end

      # Đoạn code hỏng nào cũng chỉ trả lỗi về cho Claude, không làm tắt SketchUp
      def evaluate(code)
        paged(eval(code, TOPLEVEL_BINDING.dup, 'claude_chat')) # rubocop:disable Security/Eval
      rescue Exception => e # rubocop:disable Lint/RescueException
        paged("#{e.class}: #{e.message}\n#{Array(e.backtrace).first(4).join("\n")}", true)
      end

      def approve(args)
        input = args['input'] || {}
        detail = input['command'] || input['file_path'] || input['url'] || JSON.pretty_generate(input)
        @ask.call("Claude muốn dùng #{args['tool_name']}", detail.to_s) do |allowed|
          answer = allowed ? { 'behavior' => 'allow', 'updatedInput' => input } : { 'behavior' => 'deny', 'message' => 'Người dùng không cho phép.' }
          yield text(JSON.generate(answer))
        end
      end

      # Mỗi đối tượng một dòng. Phần đang chọn đứng đầu, có dấu *
      def model_info(args)
        model = Sketchup.active_model
        return 'Chưa mở model nào' unless model

        full = args['day_du'] == true
        start = [args['bat_dau'].to_i, 1].max
        selected = model.selection.to_a
        outer = model.entities.select { |e| e.respond_to?(:definition) }
        chosen = selected.map { |e| [e.persistent_id, true] }.to_h
        items = filter(selected + outer.reject { |e| chosen[e.persistent_id] }, args['ten'].to_s, args['tag'].to_s)
        page = items[start - 1, full ? FULL_ITEMS : PAGE_ITEMS] || []
        lines = start > 1 ? [] : summary(model, outer.size, selected.size, full)
        lines << "Đối tượng #{start} tới #{start - 1 + page.size} trong #{items.size}: id | loại | tên | tag | cỡ X x Y x Z | góc nhỏ nhất x, y, z" unless page.empty?
        lines += page.map { |e| "#{'*' if chosen[e.persistent_id]}#{describe(e)}" }
        lines << rest_note(start + page.size, items.size)
        lines.compact.join("\n")
      end

      def filter(items, name, tag)
        items = items.select { |e| label(e).downcase.include?(name.downcase) } unless name.empty?
        items = items.select { |e| e.layer.name.casecmp?(tag) } unless tag.empty?
        items
      end

      def summary(model, outer, selected, full)
        ["File: #{model.path.empty? ? 'chưa lưu' : model.path}#{' (có thay đổi chưa lưu)' if model.modified?}",
         name_list('Tag', model.layers, full), name_list('Scene', model.pages, full),
         "Cấp ngoài: #{outer} group/component, #{model.entities.size - outer} phần tử khác. Đang chọn: #{selected} (dấu *)"]
      end

      def name_list(title, items, full)
        names = items.map(&:name)
        shown = full ? names : names.first(PAGE_ITEMS)
        rest = names.size - shown.size
        "#{title} (#{names.size}): #{shown.join(', ')}#{"… còn #{rest}, xem đủ bằng day_du" if rest.positive?}"
      end

      def rest_note(following, total)
        return 'Không có đối tượng nào khớp.' if total.zero?
        return if following > total

        "Còn #{total - following + 1} đối tượng chưa hiện. Xem tiếp: bat_dau=#{following}. Tìm nhanh: lọc theo ten hoặc tag."
      end

      def label(entity)
        return '' unless entity.respond_to?(:definition)

        [entity.name, entity.definition.name].reject(&:empty?).uniq.join(' / ').gsub(/\s+/, ' ')
      end

      def describe(entity)
        low = entity.bounds.min.to_a.map(&:to_mm)
        size = entity.bounds.max.to_a.map(&:to_mm).zip(low).map { |high, l| high - l }
        [entity.persistent_id, entity.class.name.split('::').last, label(entity), entity.layer.name,
         size.map { |v| short(v) }.join('x'), low.map { |v| short(v) }.join(', ')].join(' | ')
      end

      # 600.0 thành 600, 17.5 giữ nguyên
      def short(value)
        (value.round(1) + 0.0).to_s.sub(/\.0\z/, '')
      end

      def user_image(name)
        file = File.join(Store.run_dir, File.basename(name))
        return text('Không có ảnh này', true) unless name.start_with?('anh_') && File.file?(file)

        image(file, 'image/png')
      end

      def screenshot(wanted)
        view = Sketchup.active_model&.active_view
        return text('Chưa mở model nào', true) unless view

        file = File.join(Store.run_dir, 'view.jpg')
        wanted = wanted.nil? ? SHOT_WIDTH : wanted.to_i.clamp(SHOT_RANGE.min, SHOT_RANGE.max)
        width = [view.vpwidth, wanted].min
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
