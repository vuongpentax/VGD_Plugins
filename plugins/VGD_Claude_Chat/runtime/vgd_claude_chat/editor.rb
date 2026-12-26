# encoding: UTF-8

module VGD
  module ClaudeChat
    # Sửa món có sẵn: khoan lỗ, vát, bo cạnh, cộng trừ khối, dời, xoay, đổi tên, tag, vật liệu.
    # Một lần gọi là một thao tác: sai một bước thì huỷ hết, Ctrl+Z một lần là hết.
    # Cắt gọt làm trên một bản phóng to để SketchUp không bỏ mất cạnh nhỏ, kiểm khối kín và thể tích rồi mới đưa hình về lại đúng món đó,
    # nên món giữ nguyên id, tên, tag, vật liệu.
    class Editor
      WAYS = %w[lo vat bo cong tru dich xoay gan].freeze
      CUTS = %w[lo vat bo cong tru].freeze
      AXES = { 'x' => [1, 0, 0], 'y' => [0, 1, 0], 'z' => [0, 0, 1], '-x' => [-1, 0, 0], '-y' => [0, -1, 0], '-z' => [0, 0, -1] }.freeze
      EDGES = %w[tat_ca tren duoi dung].freeze
      MAX_STEPS = 40
      MAX_HOLES = 400
      MAX_EDGES = 60
      SIZE = (0.2..10_000).freeze
      FAR = (-10_000_000..10_000_000).freeze
      # Phóng to chừng này lần khi cắt, miễn món không quá to
      ZOOM = 100.0
      ZOOM_LIMIT = 200_000.0
      M = Solids

      class BadInput < StandardError; end

      # path: các nhóm từ ngoài vào món. scale: món bị kéo giãn bao nhiêu theo từng trục. low: góc nhỏ nhất trong định nghĩa
      Place = Struct.new(:path, :scale, :low) do
        def item
          path.last
        end
      end

      # ---- đọc và kiểm hết các bước trước khi đụng vào model

      class << self
        def read(list)
          raise BadInput, 'Chưa có bước nào trong viec.' unless list.is_a?(Array) && list.any?
          raise BadInput, "Có #{list.size} bước, mỗi lần tối đa #{MAX_STEPS}. Chia nhỏ ra." if list.size > MAX_STEPS

          list.each_with_index.map { |step, i| read_step(step, "Bước #{i + 1}") }
        end

        private

        def read_step(step, title)
          raise BadInput, "#{title} không đúng dạng {lam, id, ...}." unless step.is_a?(Hash)

          way = step['lam'].to_s
          raise BadInput, "#{title}: lam phải là một trong #{WAYS.join(', ')}." unless WAYS.include?(way)

          ids = texts(step['id'])
          raise BadInput, "#{title}: chưa có id món." if ids.empty?

          { way: way, ids: ids, title: "#{title} (#{way})" }.merge(send("read_#{way}", step, title))
        end

        def read_lo(step, title)
          centres = points(step['tam'])
          raise BadInput, "#{title}: tam phải là [x, y, z] mm, hoặc danh sách nhiều điểm." unless centres
          raise BadInput, "#{title}: huong phải là một trong #{AXES.keys.join(', ')}." unless AXES.key?(step['huong'])

          rows = (step['hang'].is_a?(Hash) ? [step['hang']] : Array(step['hang'])).map { |row| row.is_a?(Hash) ? row.values_at('so', 'buoc', 'truc') : [] }
          rows.each do |count, pitch, axis|
            next if count.to_i.between?(1, MAX_HOLES) && number(pitch) && AXES.key?(axis)

            raise BadInput, "#{title}: hang phải là [{so, buoc, truc}], ví dụ [{so: 5, buoc: 32, truc: \"x\"}]."
          end
          centres = rows.reduce(centres) { |all, (count, pitch, axis)| all.flat_map { |c| (0...count.to_i).map { |i| M.plus(c, AXES[axis].map { |v| v * number(pitch) * i }) } } }
          raise BadInput, "#{title}: có #{centres.size} lỗ, mỗi bước tối đa #{MAX_HOLES}." if centres.size > MAX_HOLES

          { centres: centres, along: AXES[step['huong']], size: size(step['phi'], "#{title}: phi"), depth: step['sau'].nil? ? nil : size(step['sau'], "#{title}: sau") }
        end

        def read_vat(step, title)
          edges = step['canh'].to_s if EDGES.include?(step['canh'].to_s)
          edges ||= points(step['diem'])
          raise BadInput, "#{title}: canh phải là #{EDGES.join(', ')}, hoặc diem là các điểm [x, y, z] mm nằm trên cạnh." unless edges

          { edges: edges, size: size(step['co'], "#{title}: co") }
        end
        alias read_bo read_vat

        def read_cong(step, title)
          others = texts(step['voi'])
          raise BadInput, "#{title}: voi là id các khối dùng để cộng hoặc trừ." if others.empty?

          { others: others, keep: step['giu'] == true }
        end
        alias read_tru read_cong

        def read_dich(step, title)
          way = points(step['dich'])
          raise BadInput, "#{title}: dich phải là [x, y, z] mm." unless way&.size == 1

          { by: way[0] }
        end

        def read_xoay(step, title)
          angle = number(step['goc'])
          raise BadInput, "#{title}: goc là số độ, truc là x, y hoặc z." unless angle && %w[x y z].include?(step['truc'])

          around = step['quanh'].nil? ? nil : points(step['quanh'])
          raise BadInput, "#{title}: quanh phải là [x, y, z] mm trong model." if step['quanh'] && around&.size != 1

          { angle: angle, axis: AXES[step['truc']], around: around && around[0] }
        end

        def read_gan(step, title)
          found = { name: step['ten'], tag: step['tag'], material: step['vat_lieu'] }.reject { |_, v| v.nil? }.map { |k, v| [k, v.to_s.strip[0, 80]] }.to_h
          raise BadInput, "#{title}: cần ít nhất một trong ten, tag, vat_lieu." if found.empty? || found[:name] == '' || found[:tag] == ''

          { set: found }
        end

        def texts(value)
          (value.is_a?(Array) ? value : [value]).map { |v| v.to_s.strip }.reject(&:empty?).uniq
        end

        # Một điểm hoặc nhiều điểm, luôn trả về danh sách; nil khi sai dạng
        def points(value)
          return unless value.is_a?(Array) && value.any?

          list = (value[0].is_a?(Array) ? value : [value]).map { |p| Builder.numbers(p) }
          list if list.all? { |p| p && p.all? { |v| FAR.cover?(v) } }
        end

        def number(value)
          value = Float(value, exception: false) if value.is_a?(String)
          value.to_f if value.is_a?(Numeric) && value.to_f.finite?
        end

        def size(value, title)
          found = number(value)
          raise BadInput, "#{title} phải từ #{SIZE.min} tới #{SIZE.max} mm." unless found && SIZE.cover?(found)

          found
        end
      end

      attr_reader :notes, :changed

      # copies: 'tat_ca' sửa cả component, 'rieng' tách món này ra thành bản riêng, nil thì từ chối khi gặp component nhiều bản
      def initialize(model, pins, copies)
        @model = model
        @pins = pins
        @copies = copies
        @notes = []
        @changed = []
      end

      # Khối được gọi ngay trước khi đóng thao tác
      def run(title, steps)
        @model.start_operation(title, true)
        steps.each do |step|
          @title = step[:title]
          @places = nil
          send("do_#{step[:way]}", step)
        end
        yield if block_given?
        @model.commit_operation
      rescue StandardError
        @model.abort_operation
        raise
      end

      private

      def bad(message)
        raise BadInput, "#{@title}: #{message}"
      end

      def note(text)
        @notes << text unless @notes.include?(text)
      end

      # ---- tìm món

      # exact: vị trí thật của món có ý nghĩa, nên id phải chỉ đúng một chỗ
      def find(id, exact)
        found = (@places ||= Solids.new(@model, @pins).places).select { |path| path.last.persistent_id.to_s == id || path.map(&:persistent_id).join('.') == id }
        bad("không thấy món id #{id}. Món đang ẩn hoặc tắt tag thì phải hiện lên trước.") if found.empty?
        bad("id #{id} nằm ở #{found.size} chỗ, ghi đủ đường dẫn như #{found[0].map(&:persistent_id).join('.')}.") if exact && found.size > 1
        path = found[0]
        locked = path.find { |e| e.respond_to?(:locked?) && e.locked? }
        bad("#{Pins.name_of(locked)} đang khoá, mở khoá trước.") if locked
        path
      end

      # Component dùng nhiều chỗ: sửa một bản là đổi mọi bản. inside: có đổi hình bên trong món không
      def owned(path, inside, ids = [])
        shared = (inside ? path : path[0...-1]).select { |e| e.definition.instances.size > 1 }
        shared.reject! { |e| e.equal?(path.last) && e.definition.instances.all? { |i| ids.include?(i.persistent_id.to_s) } }
        return path if shared.empty?

        named = shared.map { |e| "#{Pins.name_of(e)} có #{e.definition.instances.size} bản" }.join(', ')
        bad("#{named}, sửa là đổi mọi bản. Hỏi người dùng rồi gọi lại với ban là tat_ca (đổi hết) hoặc rieng (tách món này ra).") unless @copies
        if @copies == 'tat_ca'
          note("#{named}: bản nào cũng đổi theo.")
          return path
        end
        note("Đã tách riêng khỏi các bản khác: #{shared.map { |e| Pins.name_of(e) }.join(', ')}.")
        split(path, inside)
      end

      # Tách từ nhóm ngoài vào. Nhóm ngoài tách rồi thì món bên trong là đối tượng mới, tìm lại theo định nghĩa và chỗ đặt
      def split(path, inside)
        home = nil
        parted = false
        @places = nil
        path.each_with_index.map do |item, i|
          item = twin(home, item) if parted
          if (inside || i < path.size - 1) && item.definition.instances.size > 1
            item = item.make_unique
            parted = true
          end
          home = item
        end
      end

      # Khối kia nằm chung nhóm với món vừa tách riêng thì phải lấy bản nằm trong nhóm mới
      def follow(other, before, after)
        same = other.zip(before).take_while { |a, b| a.equal?(b) }.size
        return other if same.zero? || after[same - 1].equal?(before[same - 1])

        other.drop(same).reduce(after.first(same)) { |path, item| path + [twin(path.last, item)] }
      end

      def twin(home, item)
        near = home.definition.entities.select { |e| e.respond_to?(:definition) && e.definition == item.definition && same_place?(e, item) }
        near.first || bad("không tách riêng được #{Pins.name_of(item)}.")
      end

      def same_place?(one, other)
        [[0, 0, 0], [1, 0, 0], [0, 1, 0]].all? { |p| M.length(M.minus(moved(p, one.transformation), moved(p, other.transformation))) < 1e-4 }
      end

      # Trục riêng của món: gốc ở góc nhỏ nhất, đo bằng cỡ thật dù món bị kéo giãn
      def place(path)
        move = @pins.world_transform(path)
        zero = moved([0, 0, 0], move)
        ways = AXES.values.first(3).map { |a| M.minus(moved(a, move), zero) }
        crooked = ways.combination(2).any? { |a, b| M.dot(M.unit(a), M.unit(b)).abs > 1e-3 }
        bad("#{Pins.name_of(path.last)} bị kéo xéo nên không tính được số đo.") if crooked
        Place.new(path, ways.map { |w| M.length(w) }, path.last.definition.bounds.corner(0).to_a.map(&:to_f))
      end

      def moved(point, move)
        Geom::Point3d.new(*point).transform(move).to_a.map(&:to_f)
      end

      def solid!(item)
        bad("#{Pins.name_of(item)} không phải khối kín nên không cắt gọt được.") unless item.respond_to?(:manifold?) && item.manifold?
      end

      # ---- các bước

      # Nhiều id cùng một component: sửa bên trong một lần thôi
      def each_solid(step)
        done = []
        step[:ids].each do |id|
          path = find(id, false)
          next if done.include?(path.last.definition)

          solid!(path.last)
          path = owned(path, true, step[:ids])
          done << path.last.definition
          yield place(path)
          @changed |= [path.last.persistent_id]
        end
      end

      def do_lo(step)
        each_solid(step) do |place|
          shape = shape_of(place)
          radius = step[:size].mm / 2
          holes = step[:centres].map { |c| c.map(&:mm) }
          outside = holes.each_index.reject { |i| shape.inside?(M.plus(holes[i], step[:along].map { |v| v * 0.01 })) }
          bad("lỗ số #{outside.first(8).map { |i| i + 1 }.join(', ')} không nằm trên #{Pins.name_of(place.item)}. tam tính từ góc nhỏ nhất của món, nằm ngay mặt mũi khoan đi vào.") if outside.any?
          depth = step[:depth] ? step[:depth].mm : reach_of(shape)
          through = step[:depth] && holes.none? { |c| shape.inside?(M.plus(c, step[:along].map { |v| v * (depth + 0.01) })) }
          note("Lỗ sâu #{step[:depth]} mm là xuyên hết món.") if through
          spare = 1.mm
          lists = apart?(holes, step[:along], radius) ? [holes] : holes.map { |c| [c] }
          lengths = step[:depth] ? depth : depth + spare
          carve(place, lists.map { |list| ->(zoom) { drill(list, step[:along], radius, spare, lengths, zoom) } })
          soften(place, holes.map { |c| [c, step[:along], radius] })
        end
      end

      def do_vat(step)
        trim_edges(step, false)
      end

      def do_bo(step)
        trim_edges(step, true)
      end

      def trim_edges(step, round)
        each_solid(step) do |place|
          shape = shape_of(place)
          edges = chosen_edges(shape, step[:edges])
          bad("có #{edges.size} cạnh, mỗi bước tối đa #{MAX_EDGES}.") if edges.size > MAX_EDGES
          blades = edges.map { |edge| shape.blade(edge, step[:size].mm, round) }
          carve(place, blades.map { |points, way| ->(zoom) { bar(points, way, zoom) } })
          soften(place, edges.zip(blades).map { |edge, (points, _)| [points[0], M.unit(M.minus(edge.to, edge.from)), nil, points] }) if round
          note('Chỗ ba cạnh bo gặp nhau thì giao góc, không thành chỏm cầu.') if round && edges.size > 2
        end
      rescue Shape::BadSize => e
        bad(e.message)
      end

      def do_tru(step)
        combine(step) { |place, others| carve(place, others.map { |other| ->(zoom) { copy_of(other, place, zoom) } }) }
      end

      def do_cong(step)
        combine(step) { |place, others| carve(place, others.map { |other| ->(zoom) { copy_of(other, place, zoom) } }, true) }
      end

      def combine(step)
        bad('cộng trừ thì mỗi bước chỉ một món đích trong id.') if step[:ids].size > 1

        path = find(step[:ids][0], true)
        others = step[:others].map { |id| find(id, true) }
        [path, *others].each { |p| solid!(p.last) }
        bad('món đích cũng nằm trong voi.') if others.any? { |o| o.last.equal?(path.last) }
        mine = owned(path, true)
        others = others.map { |other| follow(other, path, mine) }.map { |other| step[:keep] ? other : owned(other, false) }
        path = mine
        yield place(path), others
        others.each { |other| other.last.erase! } unless step[:keep]
        @changed |= [path.last.persistent_id]
      end

      def do_dich(step)
        way = Geom::Transformation.translation(Geom::Vector3d.new(*step[:by].map(&:mm)))
        shift(step) { |_| way }
      end

      def do_xoay(step)
        shift(step) do |path|
          centre = step[:around] ? step[:around].map(&:mm) : middle(path)
          Geom::Transformation.rotation(Geom::Point3d.new(*centre), Geom::Vector3d.new(*step[:axis]), step[:angle] * Math::PI / 180)
        end
      end

      def middle(path)
        low, high = Solids.new(@model, @pins).reach(path)
        low.zip(high).map { |a, b| (a + b) / 2.0 }
      end

      # Khối trả về phép dời theo toạ độ model, đổi sang toạ độ của nhóm chứa món
      def shift(step)
        step[:ids].each do |id|
          path = owned(find(id, true), false)
          move = yield(path)
          home = path.size > 1 ? @pins.world_transform(path[0...-1]) : nil
          path.last.transform!(home ? home.inverse * move * home : move)
          @changed |= [path.last.persistent_id]
        end
      end

      def do_gan(step)
        tag = tag_named(step[:set][:tag]) if step[:set][:tag]
        material = material_named(step[:set][:material]) unless step[:set][:material].to_s.empty?
        step[:ids].each do |id|
          item = owned(find(id, false), false).last
          item.name = step[:set][:name] if step[:set][:name]
          item.layer = tag if tag
          item.material = material if step[:set].key?(:material)
          @changed |= [item.persistent_id]
        end
      end

      def tag_named(name)
        found = @model.layers[name]
        return found if found

        note("Tag #{name} chưa có nên đã tạo mới#{', đang hiện ở mọi scene cũ' if @model.pages.size.positive?}.")
        @model.layers.add(name)
      end

      def material_named(name)
        found = @model.materials[name]
        return found if found

        near = @model.materials.map(&:name).select { |n| n.downcase.include?(name.downcase) }.first(5)
        bad("không có vật liệu #{name} trong file#{". Tên gần giống: #{near.join(', ')}" if near.any?}.")
      end

      # ---- hình của món

      def faces_of(place)
        place.item.definition.entities.select { |e| e.respond_to?(:outer_loop) }
      end

      def shape_of(place)
        Shape.new(faces_of(place).map do |face|
          outer = face.outer_loop
          [outer, *face.loops.reject { |l| l == outer }].map { |loop| loop.vertices.map { |v| own(v.position.to_a, place) } }
        end)
      end

      # Điểm trong định nghĩa đổi ra trục riêng của món
      def own(point, place)
        3.times.map { |i| (point[i].to_f - place.low[i]) * place.scale[i] }
      end

      def reach_of(shape)
        low, high = M.limits(shape.points)
        M.length(M.minus(high, low))
      end

      def chosen_edges(shape, wanted)
        edges = shape.edges
        bad('không thấy cạnh thẳng, lồi nào để vát hay bo.') if edges.empty?
        return wanted.map { |p| nearest(edges, p.map(&:mm)) }.uniq if wanted.is_a?(Array)

        low, high = M.limits(shape.points).map { |p| p[2] }
        found = edges.select do |edge|
          ends = [edge.from[2], edge.to[2]]
          case wanted
          when 'tren' then ends.all? { |z| (z - high).abs < 1e-3 }
          when 'duoi' then ends.all? { |z| (z - low).abs < 1e-3 }
          when 'dung' then M.unit(M.minus(edge.to, edge.from))[2].abs > 0.999
          else true
          end
        end
        found.empty? ? bad("không có cạnh nào thuộc nhóm #{wanted}.") : found
      end

      def nearest(edges, point)
        edge, far = edges.map { |e| [e, distance(e, point)] }.min_by(&:last)
        return edge if far <= 2.mm

        bad("điểm #{point.map { |v| v.to_mm.round(1) }.join(', ')} không nằm trên cạnh nào vát, bo được (gần nhất cách #{far.to_mm.round(1)} mm). Cạnh cong và cạnh lõm thì chưa làm được.")
      end

      def distance(edge, point)
        way = M.minus(edge.to, edge.from)
        t = (M.dot(M.minus(point, edge.from), way) / M.dot(way, way)).clamp(0.0, 1.0)
        M.length(M.minus(point, M.plus(edge.from, way.map { |v| v * t })))
      end

      # Các lỗ song song không chạm nhau thì cắt một lần cho nhanh
      def apart?(holes, along, radius)
        flat = holes.map { |c| [0, 1, 2].reject { |i| along[i] != 0 }.map { |i| c[i] } }
        flat.combination(2).none? { |a, b| (a[0] - b[0])**2 + (a[1] - b[1])**2 < (2 * radius + 0.02)**2 }
      end

      # ---- cắt gọt trên bản phóng to

      # makers: mỗi khối nhận độ phóng, trả về một nhóm kín để trừ (hoặc cộng) lần lượt
      def carve(place, makers, join = false)
        size = place.item.definition.bounds
        longest = 3.times.map { |i| [size.width, size.height, size.depth][i].to_f * place.scale[i] }.max
        zoom = [ZOOM, [ZOOM_LIMIT / longest, 1.0].max].min
        work = working_copy(place, zoom)
        whole = work.volume.to_f
        makers.each { |maker| work = one_cut(work, maker.call(zoom), join) }
        bad(join ? 'khối cộng vào nằm trọn trong món, không thêm được gì.' : 'không cắt được gì, dao không chạm món.') if (work.volume.to_f - whole).abs < whole * 1e-9
        bring_back(place, work, zoom, work.volume.to_f / whole)
      end

      # Món theo trục riêng, đúng cỡ thật, nhân zoom
      def into_work(place, zoom)
        s = place.scale.map { |v| v * zoom }
        Geom::Transformation.scaling(Geom::Point3d.new(0, 0, 0), *s) * Geom::Transformation.translation(Geom::Vector3d.new(*place.low.map { |v| -v }))
      end

      def working_copy(place, zoom)
        group_of(place.item.definition, into_work(place, zoom))
      end

      # Nhóm tạm ở cấp ngoài cùng, chỉ có mặt và cạnh của một định nghĩa
      def group_of(definition, move)
        group = @model.entities.add_group
        copy = group.entities.add_instance(definition, move)
        copy.layer = @model.layers[0]
        copy.explode
        extra = group.entities.reject { |e| face_or_edge?(e) }
        group.entities.erase_entities(extra) if extra.any?
        bad('hình bên trong món có chỗ SketchUp không dựng lại được.') unless group.manifold?
        group
      end

      def face_or_edge?(entity)
        %w[Face Edge].include?(entity.typename)
      end

      def copy_of(other, place, zoom)
        home = @pins.world_transform(place.path)
        group_of(other.last.definition, into_work(place, zoom) * home.inverse * @pins.world_transform(other))
      end

      # Tài liệu Group#trim: a.trim(b) trả về b đã bị a cắt, a còn nguyên
      def one_cut(work, tool, join)
        before = work.volume.to_f
        extra = tool.volume.to_f.abs
        result = join ? work.union(tool) : tool.trim(work)
        bad('SketchUp không cộng trừ được hai khối này (hai khối không chạm nhau, hoặc mặt trùng khít nhau).') unless result&.valid? && result.manifold?

        change = result.volume.to_f - before
        fine = join ? change > -before * 1e-6 && change <= extra * 1.001 : change < before * 1e-6 && change >= -extra * 1.001
        bad('SketchUp cắt ra thể tích không khớp nên không nhận.') unless fine && result.volume.to_f.positive?
        tool.erase! if !join && tool.valid?
        result
      end

      # Thay hình trong định nghĩa bằng hình đã cắt. Đưa hình mới vào trước rồi mới xoá hình cũ, vì SketchUp tự bỏ nhóm rỗng
      # ratio: thể tích sau trên trước, đo ở bản phóng to
      def bring_back(place, work, zoom, ratio)
        definition = place.item.definition
        before = place.item.volume.to_f
        old = definition.entities.select { |e| face_or_edge?(e) }
        fresh = definition.entities.add_instance(work.definition, into_work(place, zoom).inverse * work.transformation)
        fresh.layer = @model.layers[0]
        definition.entities.erase_entities(old)
        fresh.explode
        work.erase! if work.valid?
        after = place.item.volume.to_f
        return if place.item.manifold? && (after / before - ratio).abs < 0.002

        bad("#{Pins.name_of(place.item)} không còn là khối kín sau khi cắt.")
      end

      # ---- dao cắt, theo trục riêng của món nhân zoom

      def tool_group
        @model.entities.add_group
      end

      def drill(centres, along, radius, spare, depth, zoom)
        group = tool_group
        centres.each do |centre|
          start = M.plus(centre, along.map { |v| -v * spare }).map { |v| v * zoom }
          sides = radius > 30.mm ? 48 : 24
          ring = group.entities.add_circle(Geom::Point3d.new(*start), Geom::Vector3d.new(*along), radius * zoom, sides)
          extrude(group.entities.add_face(ring), along, (depth + spare) * zoom)
        end
        plain(group)
      end

      def bar(points, way, zoom)
        group = tool_group
        face = group.entities.add_face(points.map { |p| Geom::Point3d.new(*p.map { |v| v * zoom }) })
        extrude(face, M.unit(way), M.length(way) * zoom)
        plain(group)
      end

      def extrude(face, way, length)
        face.pushpull(M.dot(face.normal.to_a.map(&:to_f), way).positive? ? length : -length)
      end

      # Hình mới vẽ nhận tag đang bật của người dùng, trả về tag gốc
      def plain(group)
        group.entities.each { |e| e.layer = @model.layers[0] if e.respond_to?(:layer=) }
        group
      end

      # Làm mượt các cạnh dọc trên thành lỗ và chỗ bo. rounds: [điểm trên trục hoặc trên cung, hướng, bán kính, các điểm của cung]
      def soften(place, rounds)
        place.item.definition.entities.each do |edge|
          next unless edge.typename == 'Edge'

          from, to = [edge.start, edge.end].map { |v| own(v.position.to_a, place) }
          way = M.unit(M.minus(to, from)) or next
          next unless rounds.any? { |round| on_round?(from, way, round) }

          edge.soft = edge.smooth = true
        end
      end

      def on_round?(point, way, (at, along, radius, arc))
        return false if M.dot(way, along).abs < 0.9999
        return (off_axis(point, at, along) - radius).abs < 0.004 if radius

        # Các điểm giữa cung, bỏ hai mép và phần lưỡi nằm ngoài món
        arc[1..-5].any? { |p| off_axis(point, p, along) < 0.004 }
      end

      def off_axis(point, at, along)
        way = M.minus(point, at)
        M.length(M.minus(way, along.map { |v| v * M.dot(way, along) }))
      end
    end
  end
end
