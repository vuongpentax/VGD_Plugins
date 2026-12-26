# encoding: UTF-8
require 'fileutils'
require 'zlib'

module VGD
  module ClaudeChat
    # Một file LayOut: đọc trang, khung hình, kích thước, nhãn; sửa trên một bản chép rồi ghi ra file mới; xuất PDF.
    # File gốc chỉ được đọc. Toạ độ giấy của LayOut là inch, gốc góc trên trái, Y đi xuống; ở đây nhận và trả mm.
    # Dùng API có từ LayOut 2020.1, nên chạy được từ SketchUp 2022. Phần mới hơn thì hỏi respond_to? trước.
    class LayoutBook
      MM = 25.4
      POINT = 72 / 25.4
      ARROWS = { 'gach' => :ARROW_SLASH_RIGHT, 'cham' => :ARROW_FILLED_CIRCLE, 'tam_giac' => :ARROW_FILLED_TRIANGLE, 'mui_mo' => :ARROW_OPEN_ARROW_90, 'khong' => :ARROW_NONE }.freeze
      DIMENSION_KEYS = %w[trang doi_tuong nho ho co_chu font net mui_ten co_mui].freeze
      # Số chữ đọc được của một dòng nhãn
      LONG = 80

      class BadInput < StandardError; end

      # ref: "trang.số thứ tự" lúc đọc. pages: các trang có đối tượng này (layer dùng chung thì nhiều trang)
      Item = Struct.new(:ref, :page, :entity)

      class << self
        def ready?
          !defined?(::Layout::Document).nil?
        end

        # "1,3-5" thành [1, 3, 4, 5]; bỏ trống là mọi trang
        def pages(value, count)
          return (1..count).to_a if value.nil? || value == true || value.to_s.strip.empty?

          list = value.to_s.split(',').flat_map do |part|
            from, to = part.strip.match(/\A(\d+)(?:\s*-\s*(\d+))?\z/)&.captures
            raise BadInput, "Trang ghi dạng 1,3-5, không hiểu \"#{value}\"." unless from

            (from.to_i..(to || from).to_i).first(count + 1)
          end.uniq.sort
          wrong = list.reject { |n| n.between?(1, count) }
          raise BadInput, "File có #{count} trang, không có trang #{(wrong + [value]).first}." if list.empty? || wrong.any?

          list
        end

        # Tên bản kế tiếp chưa có file nào dùng, cả .layout lẫn .pdf: A.layout, A_V2, A_V3
        def next_name(file)
          folder = File.dirname(file)
          name = File.basename(file, '.*')
          base = name.sub(/_V(\d+)\z/i, '')
          number = [name[/_V(\d+)\z/i, 1].to_i, 1].max + 1
          number += 1 while taken?(File.join(folder, "#{base}_V#{number}"))
          File.join(folder, "#{base}_V#{number}")
        end

        def taken?(stem)
          %w[.layout .pdf].any? { |ending| File.exist?("#{stem}#{ending}") }
        end
      end

      attr_reader :notes, :file

      # model: [tên file nhúng trong gói, đường dẫn .skp mới], để cập nhật hình
      def initialize(file, model = nil)
        @file = file
        @notes = []
        @wanted = []
        @folder = File.join(Store.run_dir, "layout_#{Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)}")
        FileUtils.mkdir_p(@folder)
        copy = File.join(@folder, File.basename(file))
        FileUtils.cp(file, copy)
        scenes = model ? open(copy).then { all_frames.map { |frame| scene(frame) } } : nil
        LayoutZip.swap(copy, *model) if model
        open(copy)
        renew(scenes) if model
      rescue StandardError => e
        close
        raise e unless e.is_a?(SystemCallError)

        raise BadInput, "Không đọc được file: #{e.message}"
      end

      def close
        @doc = nil
        FileUtils.rm_rf(@folder)
      rescue SystemCallError
        nil # LayOut còn giữ bản chép: dọn cùng thư mục tạm khi đóng SketchUp
      end

      def page_count
        @doc.pages.length
      end

      # ---- đọc

      def summary
        info = @doc.page_info
        lines = ["#{File.basename(@file)} | #{page_count} trang | giấy #{mm(info.width)} x #{mm(info.height)} mm"]
        used = LayoutZip.models(@file)
        lines << "Model nhúng trong file: #{used.empty? ? 'không thấy' : used.join(', ')}"
        (1..page_count).each do |number|
          list = items(number)
          counts = { 'khung' => ::Layout::SketchUpModel, 'kích thước' => nil, 'nhãn' => ::Layout::Label, 'chữ' => ::Layout::FormattedText }.map do |name, type|
            found = list.count { |item| type ? item.entity.is_a?(type) : dimension?(item.entity) }
            "#{found} #{name}" if found.positive?
          end.compact
          scenes = list.select { |i| frame?(i.entity) }.map { |i| "#{scene(i.entity) || 'mất scene'} #{scale(i.entity)}" }
          lines << "Trang #{number}: #{page(number).name} | #{counts.join(', ')}#{" | #{scenes.join('; ')}" if scenes.any?}"
        end
        lines
      end

      def details(numbers)
        numbers.flat_map do |number|
          list = items(number)
          known, others = list.partition { |i| frame?(i.entity) || dimension?(i.entity) || label?(i.entity) || words?(i.entity) }
          rest = others.group_by { |i| i.entity.class.name.split('::').last }.map { |name, all| "#{all.size} #{name}" }
          ["Trang #{number}: #{page(number).name}", *known.map { |item| line(item) }, ("Hình khác: #{rest.join(', ')}" if rest.any?)].compact
        end
      end

      # ---- sửa, theo danh sách đã đọc bằng details

      # Kiểu kích thước. trang hoặc doi_tuong chọn chỗ, bỏ cả hai là cả file
      def dimensions(set)
        raise BadInput, 'kich_thuoc phải là {trang, nho, co_chu, ...}.' unless set.is_a?(Hash) && (set.keys - DIMENSION_KEYS).empty?

        chosen = set['doi_tuong'] ? Array(set['doi_tuong']).map { |ref| find(ref) } : self.class.pages(set['trang'], page_count).flat_map { |n| items(n) }.select { |i| dimension?(i.entity) }
        wrong = chosen.reject { |i| dimension?(i.entity) }
        raise BadInput, "#{wrong.map(&:ref).join(', ')} không phải kích thước." if wrong.any?
        raise BadInput, 'Không thấy kích thước nào ở chỗ đã chọn.' if chosen.empty?

        want = dimension_values(set)
        chosen = distinct(chosen, &:entity)
        chosen.each { |item| edit(item) { restyle(item.entity, want) } }
        @wanted << [chosen.map(&:page).tally, want]
        "Đổi kiểu #{chosen.size} kích thước"
      end

      # Nhãn hoặc chữ: thay nội dung, dời [phải, xuống] mm. ca_mui_ten: dời luôn đầu mũi tên
      def words(change)
        item = find(change['doi_tuong'])
        raise BadInput, "#{item.ref} là kích thước, chữ lấy theo số đo nên không thay tay." if dimension?(item.entity)
        raise BadInput, "#{item.ref} không phải nhãn hay chữ." unless label?(item.entity) || words?(item.entity)

        fresh = change['noi_dung']
        way = change['doi'] && numbers(change['doi'], 2, "#{item.ref}: doi phải là [phải, xuống] mm.")
        raise BadInput, "#{item.ref}: cần noi_dung hoặc doi." unless fresh || way
        raise BadInput, "#{item.ref}: LayOut không nhận chữ rỗng." if fresh && fresh.to_s.strip.empty?

        edit(item) do
          rewrite(item, fresh.to_s) if fresh
          shift(item, way, change['ca_mui_ten'] == true) if way
        end
        "#{fresh ? 'Thay chữ' : 'Dời'} #{item.ref}"
      end

      # Khung hình: đổi scene, tỉ lệ (50 là 1:50)
      def frame(change)
        item = find(change['doi_tuong'])
        raise BadInput, "#{item.ref} không phải khung hình." unless frame?(item.entity)

        view = item.entity
        name, scale = change.values_at('scene', 'ti_le')
        raise BadInput, "#{item.ref}: cần scene hoặc ti_le." unless name || scale
        raise BadInput, "#{item.ref}: không có scene #{name}. Có: #{view.scenes.join(', ')}." if name && !view.scenes.include?(name)
        raise BadInput, "#{item.ref}: ti_le là số, 50 nghĩa là 1:50." if scale && !(scale.is_a?(Numeric) && scale.positive?)

        edit(item) do
          view.current_scene = view.scenes.index(name) if name
          raise BadInput, "#{item.ref} đang là phối cảnh nên không đặt tỉ lệ được." if scale && view.perspective?

          view.scale = 1.0 / scale if scale
          view.render
        end
        "Đổi khung #{item.ref}"
      end

      # ---- ghi ra

      def save(target)
        before = (1..page_count).map { |n| signature(n) }
        @doc.save(target)
        saved = @doc
        open(target)
        broken = (1..before.size).reject { |n| page_count == before.size && signature(n) == before[n - 1] }
        raise BadInput, "Ghi ra rồi đọc lại thì trang #{broken.join(', ')} không đúng như vừa sửa." if broken.any?

        missed = @wanted.sum { |places, want| places.sum { |number, count| [count - items(number).count { |i| dimension?(i.entity) && styled?(i.entity, want) }, 0].max } }
        @notes << "Có #{missed} kích thước LayOut không nhận kiểu mới, mở ra xem lại." if missed.positive?
        @doc = saved
        @items = {}
      end

      # Khung vẽ dạng ảnh thì đổi sang ảnh kèm nét cho rõ, chỉ trong bản xuất. Khung nào cũng phải render, không thì PDF mất nét viền
      def pdf(target, numbers)
        info = @doc.page_info
        %i[output_resolution= display_resolution= image_output_resolution= image_display_resolution=].each { |set| info.send(set, ::Layout::PageInfo::RESOLUTION_HIGH) if info.respond_to?(set) }
        raster = ::Layout::SketchUpModel::RASTER_RENDER
        distinct(numbers.flat_map { |n| items(n) }.map(&:entity).select { |e| frame?(e) }).each do |view|
          unlocked(view) do
            view.render_mode = ::Layout::SketchUpModel::HYBRID_RENDER if view.render_mode == raster
            view.render
          end
        end
        @doc.export(target, { compress_images: false }.merge(range(numbers)))
        raise BadInput, 'LayOut không xuất ra file PDF.' unless File.size?(target)
      end

      # Trang liền nhau thì dùng start_page, end_page đếm từ 0; trang rời nhau thì cần LayOut 2024
      def range(numbers)
        return {} if numbers.size == page_count
        return { start_page: numbers[0] - 1, end_page: numbers[-1] - 1 } if numbers[-1] - numbers[0] == numbers.size - 1
        raise BadInput, 'SketchUp trước bản 2024 chỉ xuất được các trang liền nhau. Xuất từng đoạn một.' if Sketchup.version.to_i < 24

        { page_range: numbers.join(',') }
      end

      private

      def open(path)
        @doc = ::Layout::Document.open(path)
        @items = {}
        @doc
      end

      def page(number)
        @doc.pages[number - 1]
      end

      # Đối tượng của một trang, mở hết các nhóm, đánh số từ 1
      def items(number)
        @items[number] ||= flat(page(number).entities).each_with_index.map { |entity, i| Item.new("#{number}.#{i + 1}", number, entity) }
      end

      def flat(entities)
        entities.to_a.flat_map { |e| e.is_a?(::Layout::Group) ? flat(e.entities) : [e] }
      end

      def find(ref)
        number, index = ref.to_s.match(/\A(\d+)\.(\d+)\z/)&.captures&.map(&:to_i)
        found = items(number)[index - 1] if number&.between?(1, page_count) && index.positive?
        found || raise(BadInput, "Không có đối tượng #{ref}. Mã lấy từ layout_info của đúng trang đó, dạng 3.12.")
      end

      def all_frames
        distinct((1..page_count).flat_map { |n| items(n) }.map(&:entity).select { |e| frame?(e) })
      end

      # Đối tượng trên layer dùng chung gặp lại ở nhiều trang. Hai lần đọc là hai đối tượng Ruby, chỉ so được bằng ==
      def distinct(list)
        seen = []
        list.select do |one|
          entity = block_given? ? yield(one) : one
          next true unless entity.on_shared_layer?

          seen.none? { |e| e == entity } && seen << entity
        end
      end

      def frame?(entity)
        entity.is_a?(::Layout::SketchUpModel)
      end

      def dimension?(entity)
        entity.is_a?(::Layout::LinearDimension) || entity.is_a?(::Layout::AngularDimension)
      end

      def label?(entity)
        entity.is_a?(::Layout::Label)
      end

      def words?(entity)
        entity.is_a?(::Layout::FormattedText)
      end

      def line(item)
        entity = item.entity
        box = entity.bounds
        at = "#{mm(box.upper_left.x)}, #{mm(box.upper_left.y)} | #{mm(box.width)} x #{mm(box.height)}"
        said = if frame?(entity)
                 "khung | #{scene(entity) || 'scene đã mất'}#{' (góc nhìn đã chỉnh tay)' if entity.camera_modified?} | #{scale(entity)}"
               elsif dimension?(entity)
                 look = dimension_look(entity)
                 "kích thước | #{shown(entity, item.page)} | nhô #{look['nho'] ? (look['nho'] / POINT).round(2) : '?'} mm, chữ #{look['co_chu']} pt #{look['font']}, nét #{look['net']} pt"
               else
                 "#{label?(entity) ? 'nhãn' : 'chữ'} | #{shown(entity, item.page)}"
               end
        flags = [('khoá' if entity.locked? || layer_of(entity)&.locked?), ('layer dùng chung' if entity.on_shared_layer?)].compact
        "#{item.ref} | #{said} | #{at}#{" | #{flags.join(', ')}" if flags.any?}"
      end

      # Chữ người đọc thấy, kể cả chữ tự động
      def shown(entity, number)
        text = words?(entity) ? entity : entity.text
        words = begin
          text.display_text(page(number))
        rescue ArgumentError
          text.plain_text
        end
        words = words.gsub(/\s+/, ' ').strip
        words.size > LONG ? "#{words[0, LONG]}…" : words
      end

      def plain(entity)
        (words?(entity) ? entity : entity.text).plain_text
      end

      def scene(view)
        view.scenes[view.current_scene]
      rescue ArgumentError
        nil
      end

      def scale(view)
        view.perspective? ? 'phối cảnh' : "1:#{(1 / view.scale).round(2).to_s.sub(/\.0\z/, '')}"
      end

      # Dấu nhận ra một trang có đổi hay không, không kể thứ tự. Chữ tự động lấy nguyên mã, vì tên file đổi là chữ hiện ra đổi
      def signature(number)
        [page(number).name, items(number).map { |i| [i.entity.class.name, frame?(i.entity) ? scene(i.entity).to_s : (plain(i.entity) if label?(i.entity) || words?(i.entity) || dimension?(i.entity)).to_s] }.sort]
      end

      # ---- sửa

      def edit(item, &change)
        unlocked(item.entity, &change)
        @notes << "#{item.ref} nằm trên layer dùng chung nên đổi ở mọi trang có layer đó." if item.entity.on_shared_layer?
      end

      # Mở khoá đối tượng, nhóm chứa nó và layer, làm xong khoá lại
      def unlocked(entity)
        groups = []
        around = entity
        groups << around while (around = around.group)
        shut = [entity, *groups, layer_of(entity)].compact.select(&:locked?)
        shut.reverse_each { |e| e.locked = false }
        yield
      ensure
        shut.to_a.each { |e| e.locked = true }
      end

      def layer_of(entity)
        entity.layer_instance&.definition
      end

      def dimension_values(set)
        want = {}
        want['nho'] = size(set['nho'], 'nho', 0.1..50) * POINT if set.key?('nho')
        want['ho'] = size(set['ho'], 'ho', 0..100) / MM if set.key?('ho')
        want['co_chu'] = size(set['co_chu'], 'co_chu', 1..200) if set.key?('co_chu')
        want['net'] = size(set['net'], 'net', 0.01..20) if set.key?('net')
        want['co_mui'] = size(set['co_mui'], 'co_mui', 0.25..50) if set.key?('co_mui')
        want['font'] = set['font'].to_s if set.key?('font') && !set['font'].to_s.strip.empty?
        if set.key?('mui_ten')
          raise BadInput, "mui_ten là một trong #{ARROWS.keys.join(', ')}." unless ARROWS.key?(set['mui_ten'])

          want['mui_ten'] = ::Layout::Style.const_get(ARROWS[set['mui_ten']])
        end
        raise BadInput, 'kich_thuoc chưa nói đổi gì (nho, ho, co_chu, font, net, mui_ten, co_mui).' if want.empty?

        want
      end

      def size(value, name, range)
        return value.to_f if value.is_a?(Numeric) && range.cover?(value)

        raise BadInput, "#{name} phải là số từ #{range.min} tới #{range.max}."
      end

      def numbers(value, count, message)
        return value.map(&:to_f) if value.is_a?(Array) && value.size == count && value.all? { |v| v.is_a?(Numeric) && v.to_f.finite? && v.abs < 10_000 }

        raise BadInput, message
      end

      # Đoạn đường gióng nhô qua đường kích thước là cỡ mũi tên ở đầu cuối của hai đường gióng
      def restyle(dimension, want)
        kinds = ::Layout::Style
        style = dimension.style
        extensions = [kinds::DIMENSION_START_EXTENSION_LINE, kinds::DIMENSION_END_EXTENSION_LINE]
        change = lambda do |type, &set|
          part = style.get_sub_style(type) or next
          set.call(part)
          style.set_sub_style(type, part)
        end
        extensions.each { |type| change.call(type) { |part| part.end_arrow_size = want['nho'] } } if want['nho']
        [kinds::DIMENSION_LINE, *extensions].each { |type| change.call(type) { |part| part.stroke_width = want['net'] } } if want['net']
        if want['co_chu'] || want['font']
          change.call(kinds::DIMENSION_TEXT) do |part|
            part.font_size = want['co_chu'] if want['co_chu']
            part.font_family = want['font'] if want['font']
          end
        end
        if want['mui_ten'] || want['co_mui']
          change.call(kinds::DIMENSION_LINE) do |part|
            part.start_arrow_type = part.end_arrow_type = want['mui_ten'] if want['mui_ten']
            part.start_arrow_size = part.end_arrow_size = want['co_mui'] if want['co_mui']
          end
        end
        dimension.style = style
        return unless want['ho']

        dimension.start_offset_length = want['ho']
        dimension.end_offset_length = want['ho']
      end

      def dimension_look(dimension)
        kinds = ::Layout::Style
        style = dimension.style
        extension, line, text = [kinds::DIMENSION_END_EXTENSION_LINE, kinds::DIMENSION_LINE, kinds::DIMENSION_TEXT].map { |type| style.get_sub_style(type) || style }
        { 'nho' => extension.end_arrow_size, 'net' => line.stroke_width&.round(2), 'mui_ten' => line.end_arrow_type, 'co_mui' => line.end_arrow_size,
          'co_chu' => text.font_size&.round(1), 'font' => text.font_family }
      end

      def styled?(dimension, want)
        look = dimension_look(dimension)
        want.reject { |key, _| key == 'ho' }.all? { |key, value| value.is_a?(Float) ? look[key] && (look[key] - value).abs <= 0.05 + value * 0.02 : look[key] == value }
      end

      # Thay chữ bằng API làm chữ về cỡ mặc định, nên lấy kiểu trước rồi gán lại
      def rewrite(item, fresh)
        entity = item.entity
        text = words?(entity) ? entity : entity.text
        @notes << "#{item.ref} vốn là chữ tự động (#{text.plain_text.strip}), giờ thành chữ thường." if text.plain_text =~ /<[^<>]+>/
        style = text.style(0)
        text.plain_text = fresh
        text.apply_style(style)
        entity.text = text if label?(entity)
      end

      def shift(item, way, whole)
        move = ::Geom::Transformation2d.translation(::Geom::Vector2d.new(way[0] / MM, way[1] / MM))
        entity = item.entity
        return entity.transform!(move) if whole || !label?(entity)

        # Dời riêng phần chữ, đầu mũi tên vẫn chỉ đúng chỗ cũ
        before = ends(entity)
        text = entity.text
        text.transform!(move)
        entity.text = text
        near, tip = before
        after = ends(entity, tip)
        joined = gap(after[0], near) > 0.5 / MM || Math.hypot(*way) < 0.5
        unless joined
          entity.leader_line = ::Layout::Path.new(*order(entity, tip, near, way))
          after = ends(entity, tip)
        end
        @notes << "Đầu mũi tên của #{item.ref} có xê dịch theo, mở ra xem lại." if gap(after[1], tip) > 0.5 / MM
      end

      # Hai đầu đường dẫn của nhãn: [đầu dính chữ, đầu mũi tên]. tip: đầu mũi tên đã biết từ trước
      def ends(label, tip = nil)
        line = label.leader_line
        two = [line.start_point, line.end_point]
        middle = label.text.bounds.then { |b| ::Geom::Point2d.new(b.upper_left.x + b.width / 2, b.upper_left.y + b.height / 2) }
        tip ? two.sort_by { |p| -gap(p, tip) } : two.sort_by { |p| gap(p, middle) }
      end

      # Hai đầu mới của đường dẫn, giữ đúng chiều cũ
      def order(label, tip, near, way)
        fresh = ::Geom::Point2d.new(near.x + way[0] / MM, near.y + way[1] / MM)
        gap(label.leader_line.start_point, tip) < 0.5 / MM ? [tip, fresh] : [fresh, tip]
      end

      def gap(a, b)
        Math.hypot(a.x - b.x, a.y - b.y)
      end

      # Sau khi thay model nhúng: giữ đúng scene theo tên, dựng lại mọi khung
      def renew(scenes)
        lost = []
        all_frames.zip(scenes).each do |view, name|
          unlocked(view) do
            if name && !view.scenes.include?(name)
              lost << name
            elsif name && scene(view) != name
              view.current_scene = view.scenes.index(name)
            end
            view.render
          end
        end
        @notes << "Model mới không còn scene: #{lost.uniq.join(', ')}. Các khung dùng scene đó cần chọn lại." if lost.any?
      end

      def mm(value)
        (value.to_f * MM).round(1).to_s.sub(/\.0\z/, '')
      end
    end

    # File .layout là một gói zip, bên trong có bản .skp đã nhúng. Thay đúng file đó, các phần khác chép nguyên từng byte.
    module LayoutZip
      class << self
        # Tên các model nhúng, theo tên file gốc ghi trong gói nếu có
        def models(file)
          zip = Office::Zip.new(file)
          (mentioned(zip) + embedded(zip).map { |n| File.basename(n) }).uniq { |n| n.downcase }.first(20)
        rescue Office::BadFile
          []
        end

        # Phần trong gói ứng với model này. sure: người dùng đã nói đích danh file .skp nên khỏi cần trùng tên
        def entry(file, model_name, sure)
          zip = Office::Zip.new(file)
          inside = embedded(zip)
          raise LayoutBook::BadInput, 'File LayOut này không nhúng model nào, nên không cập nhật được từ đây.' if inside.empty?

          same = inside.select { |n| File.basename(n).casecmp?(model_name) }
          return same[0] if same.size == 1
          return inside[0] if inside.size == 1 && (sure || mentioned(zip).any? { |n| n.casecmp?(model_name) })

          raise LayoutBook::BadInput, "Không chắc #{model_name} là model của file LayOut này (trong file ghi: #{models(file).join(', ')}). " \
                                      "#{inside.size == 1 ? 'Đúng là nó thì gọi lại với cap_nhat là đường dẫn file .skp.' : 'File dùng nhiều model, nhờ người dùng cập nhật trong LayOut: Document Setup > References > Update.'}"
        rescue Office::BadFile => e
          raise LayoutBook::BadInput, e.message
        end

        # Ghi lại gói với nội dung mới cho một phần
        def swap(file, name, source)
          data = File.binread(file)
          tail = data.rindex("PK\x05\x06".b)
          count, size, start = data[tail + 10, 10].unpack('vVV')
          heads = []
          at = start
          count.times do
            lengths = data[at + 28, 6].unpack('v3')
            heads << data[at, 46 + lengths.sum]
            at += 46 + lengths.sum
          end
          raise LayoutBook::BadInput, 'Gói .layout quá lớn hoặc bị hỏng nên không cập nhật được model.' if at != start + size || heads.any? { |h| h[20, 8].include?("\xFF\xFF\xFF\xFF".b) }

          starts = heads.map { |h| h[42, 4].unpack1('V') }
          body = ''.b
          heads.each_with_index do |head, i|
            fresh_start = body.bytesize
            if head[46, head[28, 2].unpack1('v')] == name.b
              fresh_entry(body, head, File.binread(source))
            else
              stop = (starts.select { |s| s > starts[i] } + [start]).min
              body << data[starts[i]...stop]
            end
            head[42, 4] = [fresh_start].pack('V')
          end
          list = heads.join
          tail_part = data[tail..-1]
          tail_part[12, 8] = [list.bytesize, body.bytesize].pack('VV')
          File.binwrite(file, body << list << tail_part)
        end

        private

        def fresh_entry(body, head, bytes)
          stream = Zlib::Deflate.new(Zlib::BEST_SPEED, -Zlib::MAX_WBITS)
          packed = stream.deflate(bytes, Zlib::FINISH)
          stream.close
          title = head[46, head[28, 2].unpack1('v')]
          flags = head[8, 2].unpack1('v') & 0x0800
          facts = [flags, 8].pack('vv') + head[12, 4] + [Zlib.crc32(bytes), packed.bytesize, bytes.bytesize].pack('V3')
          head[8, 20] = facts
          body << ['PK', 3, 4, 20].pack('a2C2v') << facts << [title.bytesize, 0].pack('vv') << title << packed
        end

        def embedded(zip)
          zip.names.select { |n| n =~ /\.skp\z/i }
        end

        # Tên file .skp gốc mà phần XML trong gói có ghi
        def mentioned(zip)
          zip.names.select { |n| n =~ /\.(?:xml|rels)\z/i }.flat_map { |n| zip.xml(n).to_s.scan(%r{([^"'<>\\/|:*?]+\.skp)}i).flatten.map(&:strip) }.uniq { |n| n.downcase }
        end
      end
    end
  end
end
