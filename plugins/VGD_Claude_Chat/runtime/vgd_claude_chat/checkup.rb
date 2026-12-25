# encoding: UTF-8

module VGD
  module ClaudeChat
    # Soát model, chỉ xem không sửa: lỗi trong file, đồ đụng nhau, cao độ. Mỗi mục là { title, items } để công cụ in ra.
    class Checkup
      MM = 1 / 25.4
      # Lấn dưới chừng này coi như khít, không báo
      CLASH = 10 * MM
      # Món hở hoặc lún so với sàn trong khoảng này mới là đặt sai; cao hơn là treo tường
      GAP = (3 * MM..100 * MM).freeze
      FAR = 1_000_000 * MM
      TINY = 1 * MM
      # Món nhiều mặt hơn thì không xét từng mặt, chỉ báo nghi theo hộp bao
      MAX_FACES = 20_000
      # Quá chừng này giây thì các cặp còn lại chỉ xét theo hộp bao, để SketchUp khỏi đứng lâu
      SECONDS = 8
      SOFT = /thảm|rug|carpet|rèm|curtain|chăn|gối/i.freeze

      # items: [câu, ...]
      Finding = Struct.new(:title, :items, keyword_init: true)

      def initialize(model, survey)
        @model = model
        @survey = survey
      end

      # ---- lỗi trong file

      def file
        @bare = { faces: 0, edges: 0 }
        @tiny = @bare_tagged = 0
        @open = []
        @turned = []
        @scaled = []
        tops = @model.entities.to_a
        tops.each { |e| @bare[:faces] += 1 if e.respond_to?(:outer_loop); @bare[:edges] += 1 if edge?(e) }
        @model.definitions.each { |d| read(d) unless d.image? || d.instances.empty? }
        tops.each { |e| loose(e) }
        [
          finding('Mặt, cạnh vẽ rời ở ngoài cùng, chưa gom nhóm', @bare.values.sum.zero? ? [] : ["#{@bare[:faces]} mặt, #{@bare[:edges]} cạnh"]),
          finding('Nhóm, component chưa gắn tag', untagged),
          finding('Mặt, cạnh bị gắn tag (nên để ở Untagged, chỉ gắn tag cho nhóm)', @bare_tagged.zero? ? [] : ["#{@bare_tagged} mặt, cạnh"]),
          finding('Khối hở, không kín (khó cắt, khó tính thể tích)', @open.map { |d| "#{named(d)}#{copies(d)}" }),
          finding('Có mặt bị lộn (mặt trái quay ra ngoài)', @turned.map { |d| "#{named(d)}#{copies(d)}" }),
          finding('Bị kéo giãn không đều (dễ sai cỡ, sai hatch)', @scaled),
          finding('Trùng khít lên nhau, có thể bị chép đúp', doubles),
          finding('Ở rất xa gốc toạ độ (dễ bị giật hình, cắt hình)', distant),
          finding('Cạnh ngắn dưới 1 mm', @tiny.zero? ? [] : ["#{@tiny} cạnh"]),
          finding('Có trong file mà không dùng tới', unused)
        ].select { |f| f.items.any? }
      end

      # ---- đồ đụng nhau

      def clashes
        movable = @survey.of('do', 'den').reject { |t| t.name =~ SOFT || flat?(t) }
        fixed = @survey.of('tuong', 'cot', 'dam', 'san', 'tran', 'cua', 'cua_so', 'cau_thang')
        @until = Time.now + SECONDS
        @hurried = false
        moves = movable.map { |t| [t, true] }.to_h
        sure = []
        doubt = []
        active = []
        # Quét theo trục X để chỉ so các món gần nhau
        (movable + fixed).each_with_index.sort_by { |t, i| [@survey.box(t).low[0], i] }.map(&:first).each do |thing|
          active.reject! { |other| @survey.box(other).high[0] < @survey.box(thing).low[0] }
          active.each do |other|
            next unless moves[thing] || moves[other]

            a, b = moves[other] ? [other, thing] : [thing, other]
            depth, certain = touch(a, b)
            (certain ? sure : doubt) << [depth, "#{label(a)} và #{label(b)}: lấn #{mm(depth)} mm#{room_of(a, b)}"] if depth
          end
          active << thing
        end
        [finding('Chắc chắn đụng nhau', sorted(sure)), finding('Nghi đụng, hình không phải hộp nên cần nhìn lại (ghế đút gầm bàn cũng rơi vào đây)', sorted(doubt)),
         finding('Model nhiều chi tiết quá nên một phần chỉ xét theo hộp bao', @hurried ? ['soát lại từng phòng, tắt bớt tag thì kỹ hơn'] : [])].select { |f| f.items.any? }
      end

      # ---- cao độ

      def levels(lowest)
        rooms = @survey.rooms.reject { |r| r.floors.empty? }
        table = rooms.map { |r| [r, @survey.floor_level(r), ceiling_of(r)] }
        base = table.map { |_, floor, _| floor }.min
        low = table.select { |_, floor, ceiling| ceiling && ceiling - floor < lowest * MM }
        [
          finding('Cao độ từng phòng (mm, so với sàn thấp nhất)', table.map { |r, floor, ceiling| "#{r.name}: sàn +#{mm(floor - base)}, #{ceiling ? "thông thuỷ chỗ thấp nhất #{mm(ceiling - floor)}" : 'không thấy trần'}" }),
          finding("Thông thuỷ dưới #{lowest.round} mm", low.map { |r, floor, ceiling| "#{r.name}: #{mm(ceiling - floor)}" }),
          finding('Sàn các phòng lệch nhau vài mm, có thể đặt nhầm', near_steps(table)),
          finding('Món đặt chưa sát sàn', standing)
        ].select { |f| f.items.any? }
      end

      private

      def finding(title, items)
        Finding.new(title: title, items: items)
      end

      def edge?(entity)
        entity.respond_to?(:start) && entity.respond_to?(:end) && !entity.respond_to?(:definition)
      end

      def base
        @model.layers[0]
      end

      def loose(entity)
        return if entity.respond_to?(:definition) || !entity.respond_to?(:layer)

        @bare_tagged += 1 if (edge?(entity) || entity.respond_to?(:outer_loop)) && !entity.layer.equal?(base)
      end

      def read(definition)
        faces = 0
        definition.entities.each do |e|
          loose(e)
          faces += 1 if e.respond_to?(:outer_loop)
          @tiny += 1 if edge?(e) && e.respond_to?(:length) && e.length < TINY
          @scaled << named(definition) + " > #{Pins.name_of(e)}" if e.respond_to?(:definition) && !e.definition.image? && stretched?(e)
        end
        @scaled.concat(definition.instances.select { |i| i.parent == @model && stretched?(i) }.map { |i| "#{Pins.name_of(i)} (id #{i.persistent_id})" })
        return if faces < 4 || faces > MAX_FACES

        # Đọc theo toạ độ riêng của định nghĩa
        shape = Survey.shape(Survey.own_sides(definition))
        @open << definition if shape == :open
        @turned << definition if shape == :inside_out
      end

      def named(definition)
        first = definition.instances.first
        "#{Pins.name_of(first)} (id #{first.persistent_id})"
      end

      def copies(definition)
        definition.instances.size > 1 ? ", #{definition.instances.size} bản" : ''
      end

      # Ba hướng dài khác nhau quá 0,1%
      def stretched?(instance)
        zero, *ends = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]].map { |p| Geom::Point3d.new(*p).transform(instance.transformation).to_a.map(&:to_f) }
        low, high = ends.map { |p| Solids.length(Solids.minus(p, zero)) }.minmax
        high - low > high * 0.001
      end

      def untagged
        @survey.things.select { |t| t.path.none? { |e| !e.layer.equal?(base) } }.map { |t| label(t) }
      end

      def doubles
        list = @model.entities.to_a + @model.definitions.reject(&:image?).flat_map { |d| d.instances.empty? ? [] : d.entities.to_a }
        list.select { |e| e.respond_to?(:definition) && !e.definition.image? }
            .group_by { |e| [e.parent, e.definition, [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]].map { |p| Geom::Point3d.new(*p).transform(e.transformation).to_a.map { |v| v.to_f.round(3) } }] }
            .values.select { |same| same.size > 1 }.map { |same| "#{Pins.name_of(same[0])}: #{same.size} cái cùng một chỗ (id #{same.map(&:persistent_id).join(', ')})" }
      end

      def distant
        @survey.things.select { |t| @survey.center(t).any? { |v| v.abs > FAR } }.map { |t| label(t) }
      end

      def unused
        definitions = @model.definitions.reject(&:image?).count { |d| d.instances.empty? }
        [("#{definitions} component" if definitions.positive?)].compact
      end

      # ---- đụng nhau

      # Tranh, thảm, tấm mỏng nằm sát mặt khác
      def flat?(thing)
        @survey.size(thing).min < 5 * MM
      end

      # [lấn sâu, chắc chắn] hoặc nil
      def touch(a, b)
        # Đèn âm trần, cánh trong tủ là cố ý
        return if [a.kind, b.kind].sort == %w[den tran] || a.path.first(b.path.size) == b.path || b.path.first(a.path.size) == a.path

        first = @survey.box(a)
        second = @survey.box(b)
        overlap = Solids.compare(first, second)
        return unless overlap && overlap.depth > CLASH
        return [overlap.depth, true] if [a, b].all? { |t| boxy?(t) }

        [overlap.depth, false] if enters?(a, second) && enters?(b, first)
      end

      # Cả món chỉ là một khối hộp
      def boxy?(thing)
        (@boxy ||= {})[thing] ||= [thing.homes.size == 1 && face_count(thing) == 6 && @survey.solid?(thing) && !Solids.box_axes(@survey.faces(thing).flat_map { |s| s.loops[0] }.uniq { |p| p.map { |v| v.round(3) } }).nil?]
        @boxy[thing][0]
      end

      def face_count(thing)
        (@counts ||= {})[thing] ||= thing.homes.sum { |path| path.last.definition.entities.count { |e| e.respond_to?(:outer_loop) } }
      end

      # Có mặt nào của món đi xuyên vào trong hộp (đã thu vào một chút) không
      def enters?(thing, box)
        return true if face_count(thing) > MAX_FACES
        return @hurried = true if Time.now > @until

        spans = box.axes.map { |axis| Solids.span(box.points, axis).then { |low, high| [axis, low + CLASH, high - CLASH] } }
        thing.homes.any? do |path|
          local = @survey.into(path, spans)
          (@own ||= {})[path.last.definition] ||= Survey.own_sides(path.last.definition)
          @own[path.last.definition].any? { |side| crosses?(side, local) }
        end
      end

      def crosses?(side, spans)
        return false if spans.any? { |axis, low, high| Solids.span(side.loops[0], axis).then { |a, b| b <= low || a >= high } }

        left = side.loops.map { |loop| spans.inject(loop) { |points, (axis, low, high)| cut(cut(points, axis, low, 1), axis, high, -1) } }
        areas = left.map { |loop| loop.size < 3 ? 0 : Solids.length(Survey.area_vector(loop)) }
        areas[0] - areas.drop(1).sum > 1
      end

      # Giữ phần đa giác nằm phía trong một mặt phẳng
      def cut(points, axis, limit, way)
        points.each_with_index.flat_map do |p, i|
          q = points[(i + 1) % points.size]
          a = (Solids.dot(p, axis) - limit) * way
          b = (Solids.dot(q, axis) - limit) * way
          crossing = 3.times.map { |k| p[k] + (q[k] - p[k]) * a / (a - b) } if (a >= 0) != (b >= 0)
          [(p if a >= 0), crossing].compact
        end
      end

      def sorted(list)
        list.sort_by { |depth, text| [-depth, text] }.map(&:last)
      end

      def room_of(a, b)
        name = (a.room || b.room)&.name
        name ? ", ở #{name}" : ''
      end

      # ---- cao độ

      def ceiling_of(room)
        @survey.ceilings(room).map { |t| @survey.level(t) }.min
      end

      def near_steps(table)
        table.combination(2).select { |a, b| (a[1] - b[1]).abs.between?(1 * MM, 15 * MM) }.map { |a, b| "#{a[0].name} và #{b[0].name}: lệch #{mm((a[1] - b[1]).abs)}" }
      end

      def standing
        @survey.of('do', 'cua', 'cau_thang').map do |t|
          next unless t.room && t.room.floors.any? && t.name !~ SOFT

          floor = @survey.floor_under(t.room, @survey.center(t))
          next unless floor

          gap = @survey.box(t).low[2] - floor
          next unless GAP.cover?(gap.abs)

          "#{label(t)} ở #{t.room.name}: #{gap.positive? ? 'hở' : 'lún'} #{mm(gap.abs)} mm"
        end.compact
      end

      def label(thing)
        "#{thing.name} (id #{thing.id})"
      end

      def mm(inches)
        (inches * 25.4).round(1).to_s.sub(/\.0\z/, '')
      end
    end
  end
end
