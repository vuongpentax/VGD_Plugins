# encoding: UTF-8

module VGD
  module ClaudeChat
    # Đọc model thành các món (sàn, tường, đèn, tủ...) và các phòng, chỉ xem, không sửa. Dùng chung cho bóc khối lượng, soát model và tạo scene.
    # Món là nhóm ngoài cùng đoán được loại theo tag (tag trước, tên sau). Nhóm chỉ để gom thì đi vào trong.
    # Mọi toạ độ là inch theo model.
    class Survey
      # kind: mã trong TagKinds. by: tag hoặc ten. path: các nhóm từ ngoài vào. homes: các nhóm chứa mặt của riêng món này
      Thing = Struct.new(:path, :kind, :tag, :by, :holders, :homes, :room, keyword_init: true) do
        def entity
          path.last
        end

        def id
          path.map(&:persistent_id).join('.')
        end

        def name
          Pins.name_of(entity)
        end
      end
      # floors: các sàn của phòng. home: nhóm chứa phòng, nil khi phòng suy ra từ tấm sàn
      Room = Struct.new(:name, :home, :floors, :things, keyword_init: true)
      # Mặt theo toạ độ model. loops[0] là viền ngoài, còn lại là lỗ
      Side = Struct.new(:loops, :normal, :area, keyword_init: true)

      FLOOR_NAMES = /(?:\A|\s)(?:tầng|lầu|nhà|căn|công trình|floor|level|storey|house|building|apartment)(?:\s|\z)/i.freeze
      # Hai sàn chênh cao hơn chừng này là hai tầng
      STOREY = 1800 / 25.4
      MAX_DEPTH = 40
      FIT_IN = %w[tuong tran san].freeze
      ROOM_PARTS = %w[san tuong tran ten:san ten:tuong ten:tran].freeze

      attr_reader :things, :rooms, :unknown, :skipped, :ignored, :notes

      # given: người dùng nói tag nào là loại gì, { tên tag => mã loại }
      def initialize(model, pins, given = {})
        @model = model
        @pins = pins
        @given = given.to_h.map { |tag, kind| [TagKinds.key(tag), kind] }.to_h
        @things = []
        @unknown = Hash.new(0)
        @skipped = 0
        @ignored = 0
        @notes = []
        @inside = {}
        @boxes = {}
        @faces = {}
        scan(model.entities, [], nil, [])
        @rooms = find_rooms
        place_the_rest
      end

      def of(*kinds)
        @things.select { |t| kinds.include?(t.kind) }
      end

      # Hộp theo trục riêng của món (inch)
      def box(thing)
        @boxes[thing] ||= begin
          bounds = thing.entity.definition.bounds
          move = @pins.world_transform(thing.path)
          points = 8.times.map { |i| moved(bounds.corner(i), move) }
          low, high = Solids.limits(points)
          axes = Solids.box_axes(points)
          Solids::Solid.new(path: thing.path, points: points, axes: axes || [[1, 0, 0], [0, 1, 0], [0, 0, 1]], box: true, low: low, high: high)
        end
      end

      # Ba cỡ theo trục riêng của món
      def size(thing)
        solid = box(thing)
        solid.axes.map { |axis| Solids.span(solid.points, axis).then { |low, high| high - low } }
      end

      # Hướng của cạnh mỏng nhất: cửa quay mặt về hướng này
      def thin_axis(thing)
        size(thing).each_with_index.min_by(&:first).then { |_, i| box(thing).axes[i] }
      end

      def center(thing)
        solid = box(thing)
        3.times.map { |i| (solid.low[i] + solid.high[i]) / 2.0 }
      end

      # Mọi mặt của riêng món, không kể món loại khác nằm trong nó
      def faces(thing)
        @faces[thing] ||= thing.homes.flat_map { |path| sides(path) }
      end

      # Khối kín, mặt quay đúng chiều thì tính được thể tích và biết mặt nào ở trên
      def solid?(thing)
        full = thing.homes.map { |path| sides(path) }.reject(&:empty?)
        full.any? && full.all? { |sides| Survey.shape(sides) == :solid }
      end

      def volume(thing)
        thing.homes.sum { |path| Survey.volume(sides(path)) }
      end

      # Mặt trên của sàn, mặt dưới của trần
      def level(thing)
        thing.kind == 'tran' ? box(thing).low[2] : box(thing).high[2]
      end

      def floor_level(room)
        room.floors.map { |f| level(f) }.max || room.things.map { |t| box(t).low[2] }.min
      end

      # Trần nằm trên phòng, kể cả tấm trần chung cho nhiều phòng: [món, ...]
      def ceilings(room)
        (@ceilings ||= {})[room] ||= begin
          spots = spots(room)
          floor = floor_level(room)
          of('tran').select { |t| level(t).between?(floor, floor + STOREY * 3) && spots.any? { |p| 2.times.all? { |i| p[i].between?(box(t).low[i], box(t).high[i]) } } }
        end
      end

      # Sàn ngay dưới một điểm, nil khi không có
      def floor_under(room, point)
        room.floors.select { |f| top_faces(f).any? { |side| Survey.within?(point, side.loops) } }.map { |f| level(f) }.max
      end

      # Món của phòng và tường, cửa, cột chung quanh nó, kể cả khi tường không nằm trong nhóm phòng
      def around(room)
        floor = floor_level(room)
        low, high = Solids.limits(outline(room).flat_map { |loops| loops[0].map { |p| p + [floor] } } + room.things.flat_map { |t| [box(t).low, box(t).high] })
        near = of('tuong', 'cua', 'cua_so', 'cot', 'dam', 'len').select do |t|
          2.times.all? { |i| box(t).low[i] < high[i] + 1 && box(t).high[i] > low[i] - 1 } && box(t).low[2].between?(floor - STOREY / 2, floor + STOREY)
        end
        (room.things + near + ceilings(room)).uniq
      end

      # Các vòng ngoài của mặt sàn nhìn từ trên xuống
      def outline(room)
        room.floors.flat_map { |f| top_faces(f).map { |side| side.loops.map { |loop| loop.map { |p| p.first(2) } } } }
      end

      def inside?(room, point)
        outline(room).any? { |loops| Survey.within?(point, loops) }
      end

      # Trong một khối kín thì lấy mặt quay lên; không thì lấy các mặt nằm ngang ở mức cao nhất
      def top_faces(thing)
        flat = faces(thing).select { |s| s.normal[2].abs > 0.98 }
        return flat.select { |s| s.normal[2].positive? } if solid?(thing)

        top = flat.map { |s| s.loops[0][0][2] }.max
        flat.select { |s| (s.loops[0][0][2] - top).abs < 0.2 }
      end

      # Vài điểm rải trong lòng phòng
      def spots(room)
        points = outline(room).flat_map { |loops| loops[0].map { |p| p + [0] } }
        return [] if points.empty?

        low, high = Solids.limits(points)
        steps = [0.1, 0.3, 0.5, 0.7, 0.9]
        steps.product(steps).map { |s, t| [low[0] + (high[0] - low[0]) * s, low[1] + (high[1] - low[1]) * t] }.select { |p| inside?(room, p) }
      end

      # ---- phép tính thuần

      class << self
        def area_vector(loop)
          loop.each_with_index.inject([0, 0, 0]) do |sum, (p, i)|
            q = loop[(i + 1) % loop.size]
            Solids.plus(sum, Solids.cross(Solids.minus(p, loop[0]), Solids.minus(q, loop[0])))
          end.map { |v| v / 2.0 }
        end

        # loops: vòng ngoài rồi các lỗ
        def side(loops)
          vector = area_vector(loops[0])
          size = Solids.length(vector)
          return if size < 1e-6

          Side.new(loops: loops, normal: vector.map { |v| v / size }, area: size - loops.drop(1).sum { |l| Solids.length(area_vector(l)) })
        end

        # Mặt nằm ngay trong định nghĩa; khối đi kèm đổi toạ độ từng đỉnh
        def own_sides(definition)
          definition.entities.select { |e| e.respond_to?(:outer_loop) }.map do |face|
            outer = face.outer_loop
            loops = [outer] + face.loops.reject { |l| l == outer }
            side(loops.map { |l| l.vertices.map { |v| block_given? ? yield(v.position) : v.position.to_a.map(&:to_f) } })
          end.compact
        end

        def volume(sides)
          signed(sides).abs / 3.0
        end

        # Âm khi mặt phải quay vào trong
        def signed(sides)
          sides.sum { |s| Solids.dot(s.normal, s.loops[0][0]) * s.area }
        end

        # :solid khối kín; :inside_out kín mà có mặt lộn; :open hở. Khối kín thì mỗi cạnh đúng hai mặt, đi ngược chiều nhau.
        # Không dùng manifold? vì SketchUp trả về false cho cả khối kín có nhóm con bên trong
        def shape(sides)
          one_way = Hash.new(0)
          any_way = Hash.new(0)
          sides.each do |side|
            side.loops.each_with_index do |loop, i|
              loop = loop.reverse if i.positive? && Solids.dot(area_vector(loop), side.normal).positive?
              keys = loop.map { |p| p.map { |v| (v * 1000).round } }
              keys.each_with_index do |a, k|
                b = keys[(k + 1) % keys.size]
                one_way[[a, b]] += 1
                any_way[[a, b].sort] += 1
              end
            end
          end
          return :open if sides.size < 4 || any_way.values.any? { |n| n != 2 }

          one_way.values.all? { |n| n == 1 } && signed(sides).positive? ? :solid : :inside_out
        end

        # Điểm nằm trong vòng ngoài và không nằm trong lỗ nào (toạ độ hai chiều)
        def within?(point, loops)
          loops.each_with_index.all? { |loop, i| crossed?(point, loop) == i.zero? }
        end

        def crossed?(point, loop)
          x, y = point
          loop.each_with_index.count do |(x1, y1), i|
            x2, y2 = loop[(i + 1) % loop.size]
            (y1 > y) != (y2 > y) && x < (x2 - x1) * (y - y1) / (y2 - y1) + x1
          end.odd?
        end
      end

      # Đổi các khoảng [hướng, thấp, cao] từ toạ độ model về toạ độ riêng của món, để khỏi dời từng đỉnh ra ngoài
      def into(path, spans)
        move = @pins.world_transform(path)
        zero, *ends = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]].map { |p| moved(Geom::Point3d.new(*p), move) }
        steps = ends.map { |p| Solids.minus(p, zero) }
        spans.map { |axis, low, high| [steps.map { |step| Solids.dot(axis, step) }, low - Solids.dot(axis, zero), high - Solids.dot(axis, zero)] }
      end

      private

      def shown?(entity)
        return false if entity.hidden? || !entity.layer.visible?

        folder = entity.layer.respond_to?(:folder) ? entity.layer.folder : nil
        while folder
          return false if folder.respond_to?(:visible?) && !folder.visible?

          folder = folder.respond_to?(:folder) ? folder.folder : nil
        end
        true
      end

      def items(entities)
        entities.select { |e| e.respond_to?(:definition) && !e.definition.image? }
      end

      def tagged?(entity)
        !entity.layer.equal?(@model.layers[0])
      end

      def tag_kind(layer)
        return if layer.equal?(@model.layers[0])

        (@kinds ||= {})[layer] ||= begin
          folder = layer.respond_to?(:folder) ? layer.folder : nil
          @given[TagKinds.key(layer.name)] || TagKinds.of(layer.name) || (folder && TagKinds.of(folder.name)) || 'khac'
        end
      end

      def known(entity)
        kind = tag_kind(entity.layer)
        kind unless kind == 'khac'
      end

      # Theo tên món, không ra thì theo tên component
      def name_kind(entity)
        TagKinds.of(Pins.name_of(entity)) || TagKinds.of(entity.definition.name)
      end

      # Bên trong có loại nào: theo tag thì là mã loại, chỉ theo tên thì thêm 'ten:' đằng trước
      def holds(definition, depth = 0)
        return [] if depth > MAX_DEPTH

        @inside[definition] ||= items(definition.entities).flat_map { |e| [known(e) || name_kind(e)&.then { |kind| "ten:#{kind}" }] + holds(e.definition, depth + 1) }.compact.uniq
      end

      def scan(entities, above, owner, holders)
        items(entities).each do |entity|
          next @skipped += 1 unless shown?(entity)

          path = above + [entity]
          kind = known(entity)
          kind ||= fitted(entity) if owner && FIT_IN.include?(owner.kind)
          if owner && (kind.nil? || kind == owner.kind || (owner.kind == 'do' && kind != 'den'))
            owner.homes << path
            scan(entity.definition.entities, path, owner, holders)
          elsif kind == 'bo_qua'
            @ignored += 1
          else
            start(entity, path, kind, holders, owner)
          end
        end
      end

      # Cửa, đèn không gắn tag mà nằm trong nhóm tường, trần: tính riêng, không để lẫn vào diện tích tường
      def fitted(entity)
        name_kind(entity).then { |kind| kind if %w[cua cua_so den].include?(kind) }
      end

      # Có mặt vẽ ngay trong nhóm
      def bare?(entity)
        entity.definition.entities.any? { |e| e.respond_to?(:outer_loop) }
      end

      def start(entity, path, kind, holders, owner)
        by = known(entity) ? 'tag' : 'ten'
        inside = holds(entity.definition)
        if kind.nil?
          named = name_kind(entity)
          # Nhóm tên "Tủ áo" có đèn gắn tag bên trong vẫn là cái tủ; nhóm "Bếp" có sàn, tường bên trong, nhóm "Sàn tầng 1" chứa cả phòng thì chỉ là nhóm gom
          whole = named && named != 'bo_qua' && (named == 'do' ? (inside & ROOM_PARTS).empty? : bare?(entity) || inside.all? { |k| k == "ten:#{named}" })
          return scan(entity.definition.entities, path, nil, holders + [path]) if !whole && (inside - ['bo_qua']).any?

          kind = whole ? named : 'khac'
          by = whole ? 'ten' : 'khong'
        end
        thing = Thing.new(path: path, kind: kind, tag: entity.layer.name, by: by, holders: owner ? owner.holders : holders, homes: [path])
        @things << thing
        @unknown[entity.layer.name] += 1 if kind == 'khac' && tagged?(entity)
        scan(entity.definition.entities, path, thing, thing.holders)
      end

      # ---- phòng

      # Nhóm gom có sàn bên trong là phòng. Gom nhiều nhóm có sàn, hoặc tên là tầng, căn thì là tầng, đi tiếp vào trong
      def find_rooms
        key = %w[san tuong].find { |kind| of(kind).any? { |t| t.holders.any? } }
        homes = key ? rooms_under([], of(key)) : []
        return floors_as_rooms if homes.empty?

        used = Hash.new(0)
        homes.map do |home|
          mine = @things.select { |t| t.holders.include?(home) }
          name = Pins.name_of(home.last)
          name = home.last.layer.name if home.last.name.to_s.empty? && tagged?(home.last)
          name = "#{Pins.name_of(home[-2])} - #{name}" if home.size > 1 && homes.count { |h| Pins.name_of(h.last) == name } > 1
          used[name] += 1
          name = "#{name} (#{used[name]})" if used[name] > 1
          Room.new(name: name, home: home, floors: mine.select { |t| t.kind == 'san' }, things: mine).tap { |room| mine.each { |t| t.room = room } }
        end
      end

      def rooms_under(home, floors)
        below = floors.group_by { |t| t.holders.find { |h| h.size > home.size && h.first(home.size) == home } }
        direct = below.delete(nil).to_a
        homes = below.keys
        whole = home.any? && (direct.any? || homes.empty? || (homes.size == 1 && Pins.name_of(home.last) !~ FLOOR_NAMES))
        return [home] if whole && homes.size < 2

        homes.flat_map { |h| rooms_under(h, below[h]) }
      end

      # Model không gom theo phòng: mỗi tấm sàn là một khu. Hai lớp sàn chồng lên nhau chỉ tính một khu, lấy lớp trên
      def floors_as_rooms
        kept = []
        of('san').sort_by { |t| -level(t) }.each do |floor|
          double = kept.any? { |other| (level(other) - level(floor)).abs < STOREY / 3 && covered(box(other), box(floor)) > 0.8 }
          kept << floor unless double
        end
        @notes << 'Model không gom nhóm theo phòng, nên mỗi tấm sàn được coi là một khu.' if kept.any?
        kept.reverse.each_with_index.map do |floor, i|
          room = Room.new(name: floor.name =~ /\A(?:Group|Component|Nhóm)?[#\d\s]*\z/i ? "Khu #{i + 1}" : floor.name, floors: [floor], things: [floor])
          floor.room = room
        end
      end

      # Phần của hộp nhỏ hơn bị hộp kia phủ, nhìn từ trên xuống
      def covered(a, b)
        common = 2.times.map { |i| [[a.high[i], b.high[i]].min - [a.low[i], b.low[i]].max, 0].max }.inject(:*)
        common / [[a, b].map { |s| (s.high[0] - s.low[0]) * (s.high[1] - s.low[1]) }.min, 1e-6].max
      end

      # Món nằm ngoài các nhóm phòng thì xếp vào phòng có sàn nằm ngay dưới nó
      def place_the_rest
        @things.each do |thing|
          next if thing.room

          point = center(thing)
          room = @rooms.find { |r| r.floors.any? && point[2] > floor_level(r) - 20 && point[2] < floor_level(r) + STOREY * 2 && inside?(r, point) }
          next unless room

          thing.room = room
          room.things << thing
        end
      end

      # ---- mặt

      def sides(path)
        (@sides ||= {})[path] ||= begin
          move = @pins.world_transform(path)
          turned = mirrored?(move)
          Survey.own_sides(path.last.definition) do |point|
            moved(point, move)
          end.map { |side| turned ? Survey.side(side.loops.map(&:reverse)) : side }
        end
      end

      # Nhóm bị lật gương thì chiều mặt đảo ngược
      def mirrored?(move)
        zero, x, y, z = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1]].map { |p| moved(Geom::Point3d.new(*p), move) }
        a, b, c = [x, y, z].map { |p| Solids.minus(p, zero) }
        Solids.dot(Solids.cross(a, b), c).negative?
      end

      def moved(point, move)
        point.transform(move).to_a.map(&:to_f)
      end
    end
  end
end
