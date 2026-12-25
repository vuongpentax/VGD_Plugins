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
      # Giới hạn khi tìm món nằm trong nhóm, để model nặng không làm SketchUp đứng lâu
      SCAN_LIMIT = 200_000
      IMAGE_TYPES = { '.png' => 'image/png', '.jpg' => 'image/jpeg', '.gif' => 'image/gif', '.webp' => 'image/webp' }.freeze

      # gate: cổng quyền của tin nhắn đang chạy (gate.rb). on_plan: nhận kế hoạch Claude viết ở cấp Plan
      attr_writer :gate, :on_plan

      # ask: gọi khi cần hỏi, nhận (các loại việc, tên file, nội dung đầy đủ) và khối nhận true hoặc false
      def initialize(&ask)
        @ask = ask
        @long_text = ''
      end

      def list
        [
          tool('run_ruby', 'Chạy Ruby trong cửa sổ SketchUp đang chat và trả về giá trị của biểu thức cuối. ' \
                           'Đơn vị nội bộ là inch, dùng .mm. Bọc mọi thay đổi trong start_operation và commit_operation. ' \
                           'xoa: đường dẫn đầy đủ các file, thư mục sẽ xoá, đổi tên, dời. ghi_de: đường dẫn đầy đủ các file đang có sẽ bị ghi đè ' \
                           '(kể cả lưu model), và file mới nằm ngoài thư mục dự án. Không khai thì bị chặn.',
               { 'code' => { 'type' => 'string' }, 'xoa' => { 'type' => 'array', 'items' => { 'type' => 'string' } },
                 'ghi_de' => { 'type' => 'array', 'items' => { 'type' => 'string' } } }, ['code']),
          tool('model_info', "Tên file, tag, scene, đối tượng cấp ngoài và phần đang chọn (mm). Mỗi lần #{PAGE_ITEMS} đối tượng. " \
                             'bat_dau: xem tiếp từ số thứ tự đó. ten, tag: tìm theo tên hoặc tag, kể cả món nằm trong nhóm. ' \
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
        when 'run_ruby' then run_ruby(args['code'].to_s, paths(args['xoa']), paths(args['ghi_de']), &done)
        when 'model_info' then done.call(paged(model_info(args)))
        when 'screenshot' then done.call(screenshot(args['rong']))
        when 'read_more' then done.call(read_more(args['bat_dau'].to_i))
        when 'user_image' then done.call(user_image(args['name'].to_s))
        when 'approve' then approve(args, &done)
        else done.call(text("Không có công cụ #{name}", true))
        end
      end

      # Claude Code báo trước mỗi lần chạy lệnh hoặc ghi file, ở mọi cấp độ. Đụng luật cứng thì bắt nó dừng lại hỏi (qua approve)
      def check(event)
        tool = event['tool_name'].to_s
        input = event['tool_input'] || {}
        if @gate.nil? || @gate.hard_native(tool, input)
          return { 'hookSpecificOutput' => { 'hookEventName' => 'PreToolUse', 'permissionDecision' => 'ask',
                                             'permissionDecisionReason' => 'Luật cứng về xoá và ghi đè file: phải hỏi người dùng.' } }
        end
        note_new_file(tool, input)
        {}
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

      def paths(value)
        Array(value).map(&:to_s).reject(&:empty?)
      end

      def run_ruby(code, deletes, writes, &done)
        gate = @gate ||= Gate.new(mode: Gate::DEFAULT, folder: '')
        verdict = gate.ruby(code, deletes, writes)
        run = lambda do |approved|
          permit = Permit.new(gate, deletes: deletes, writes: writes, approved: approved, programs: approved || gate.mode == 'bypassPermissions')
          done.call(paged(*RubyRunner.run(code, permit)))
        end
        case verdict.answer
        when :run then run.call(false)
        when :refuse then done.call(text(verdict.message, true))
        else
          files = verdict.files.empty? ? Risk.files(code) : verdict.files
          @ask.call(verdict.kinds, files.map { |f| described(f) }, code) do |allowed|
            allowed ? run.call(true) : done.call(text(REFUSED, true))
          end
        end
      end

      REFUSED = 'Người dùng không cho phép. Dừng việc này, đừng tìm cách khác.'

      # Claude Code dừng lại hỏi trước một việc của nó. Cách trả lời theo tài liệu --permission-prompt-tool
      def approve(args)
        input = args['input'] || {}
        tool = args['tool_name'].to_s
        reply = lambda do |allowed, message = REFUSED|
          text(JSON.generate(allowed ? { 'behavior' => 'allow', 'updatedInput' => input } : { 'behavior' => 'deny', 'message' => message }))
        end
        # Lệnh SketchUp đi qua cổng quyền ở run_ruby rồi
        return yield(reply.call(true)) if tool.start_with?('mcp__sketchup__')
        return yield(plan_ready(input, reply)) if tool == 'ExitPlanMode'

        gate = @gate ||= Gate.new(mode: Gate::DEFAULT, folder: '')
        verdict = gate.native(tool, input)
        return yield(reply.call(false, verdict.message)) if verdict.answer == :refuse

        accept = lambda do
          note_new_file(tool, input)
          reply.call(true)
        end
        return yield(accept.call) if verdict.answer == :run

        @ask.call(verdict.kinds, verdict.files.map { |f| described(f) }, detail_of(input)) { |allowed| yield(allowed ? accept.call : reply.call(false)) }
      end

      def plan_ready(input, reply)
        @on_plan&.call(input['plan'].to_s)
        reply.call(false, 'Kế hoạch đã hiện cho người dùng xem. Dừng ở đây, chờ người dùng bấm.')
      end

      def note_new_file(tool, input)
        file = @gate ? @gate.full_path(@gate.native_file(input)) : ''
        @gate.made(file) if tool == 'Write' && !file.empty? && !File.exist?(file)
      end

      # Thư mục thì nói rõ có bao nhiêu file bên trong
      def described(file)
        return file unless File.directory?(file)

        "#{file} (cả thư mục, #{Dir.glob(File.join(file.tr('\\', '/'), '**', '*'), File::FNM_DOTMATCH).count { |f| File.file?(f) }} file)"
      end

      def detail_of(input)
        (input['command'] || input['content'] || input['new_string'] || input['url'] || JSON.pretty_generate(input)).to_s
      end

      # Mỗi đối tượng một dòng. Phần đang chọn đứng đầu, có dấu *. Tìm theo tên hoặc tag thì tìm cả trong nhóm
      def model_info(args)
        model = Sketchup.active_model
        return 'Chưa mở model nào' unless model

        full = args['day_du'] == true
        start = [args['bat_dau'].to_i, 1].max
        selected = model.selection.to_a
        outer = model.entities.select { |e| e.respond_to?(:definition) }
        chosen = selected.map { |e| [e.persistent_id, true] }.to_h
        items = selected + outer.reject { |e| chosen[e.persistent_id] }
        inside, complete = find_inside(model, items, args)
        items = filter(items, args) + inside
        page = items[start - 1, full ? FULL_ITEMS : PAGE_ITEMS] || []
        lines = start > 1 ? [] : summary(model, outer.size, selected.size, full)
        lines << "Đối tượng #{start} tới #{start - 1 + page.size} trong #{items.size}: id | loại | tên | tag | cỡ X x Y x Z | góc nhỏ nhất x, y, z" unless page.empty?
        lines += page.map { |e| "#{'*' if chosen[e.persistent_id]}#{describe(e)}#{@homes[e.persistent_id]}" }
        lines << rest_note(start + page.size, items.size)
        lines << 'Model lớn, chưa tìm hết trong các nhóm. Cần chắc thì dò bằng run_ruby.' unless complete
        lines.compact.join("\n")
      end

      # Món nằm trong nhóm khớp với bộ lọc. Mỗi món tính một lần dù nhóm cha có nhiều bản. Trả về [các món, đã tìm hết chưa]
      def find_inside(model, known, args)
        @homes = {}
        return [[], true] if args['ten'].to_s.empty? && args['tag'].to_s.empty?

        seen = known.map { |e| [e.persistent_id, true] }.to_h
        scanned = 0
        found = model.definitions.flat_map do |definition|
          next [] if definition.image? || definition.instances.empty? || scanned > SCAN_LIMIT

          scanned += definition.entities.size
          inside = definition.entities.select { |e| e.respond_to?(:definition) && !seen[e.persistent_id] }
          filter(inside, args).each { |e| @homes[e.persistent_id] = home_note(definition) }
        end
        [found, scanned <= SCAN_LIMIT]
      end

      def home_note(definition)
        copies = definition.instances.size
        " | trong nhóm #{label(definition.instances.first)}#{" (#{copies} bản)" if copies > 1}, vị trí tính theo nhóm đó"
      end

      def filter(items, args)
        name = args['ten'].to_s
        tag = args['tag'].to_s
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
        return 'Không có đối tượng nào khớp, kể cả trong nhóm.' if total.zero?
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

        image(file, IMAGE_TYPES.fetch(File.extname(file), 'image/png'))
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
