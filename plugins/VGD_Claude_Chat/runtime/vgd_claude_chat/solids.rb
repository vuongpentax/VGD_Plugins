# encoding: UTF-8

module VGD
  module ClaudeChat
    # Đo món theo toạ độ thật của model và tìm khối chồng nhau, kể cả món nằm trong nhóm lồng nhau.
    # Hai hộp chữ nhật thì tính chắc chắn, xoay kiểu nào cũng vậy. Khối hình khác thì chỉ loại được khi có mặt phẳng tách rời hai khối,
    # còn lại báo là nghi, không khẳng định.
    class Solids
      # Lấn dưới 0,1 mm coi như chạm nhau
      TOUCH = 0.1 / 25.4
      MAX_SOLIDS = 4_000
      # Khối nhiều đỉnh hơn thì xét theo hộp bao của nó cho nhanh
      MAX_POINTS = 400
      MAX_AXES = 40

      # path: các nhóm từ ngoài vào món. points: các đỉnh theo toạ độ model. axes: hướng để thử tách. box: đúng là hộp chữ nhật
      Solid = Struct.new(:path, :points, :axes, :box, :low, :high, keyword_init: true) do
        def id
          path.map(&:persistent_id).join('.')
        end

        def entity
          path.last
        end
      end
      # depth: chỗ lấn sâu bao nhiêu. sure: chắc chắn chồng. same: hai khối trùng khít
      Overlap = Struct.new(:a, :b, :depth, :sure, :same, keyword_init: true)

      attr_reader :skipped, :open_shapes, :complete

      def initialize(model, pins)
        @model = model
        @pins = pins
        @shapes = {}
      end

      # Mọi nhóm, component đang hiện: [đường dẫn, phép dời ra toạ độ model]
      def places
        @skipped = 0
        @complete = true
        found = []
        walk(@model.entities, [], found)
        found
      end

      # Các khối kín đang hiện
      def all
        @open_shapes = 0
        list = []
        places.each do |path|
          shape = shape_of(path.last.definition)
          next unless shape

          solid?(path.last) ? list << solid(path, shape) : @open_shapes += 1
          break @complete = false if list.size >= MAX_SOLIDS
        end
        list
      end

      # only: chỉ xét cặp có ít nhất một món có id trong danh sách này (món đó hoặc món nằm trong nó)
      def overlaps(only = nil)
        # Kèm số thứ tự để hai khối bằng nhau luôn ra cùng một thứ tự trên mọi máy
        list = all.each_with_index.sort_by { |s, i| [s.low[0], i] }.map(&:first)
        wanted = only && list.map { |s| [s, (s.path.map(&:persistent_id) & only).any?] }.to_h
        found = []
        active = []
        list.each do |solid|
          active.reject! { |other| other.high[0] - solid.low[0] <= TOUCH }
          active.each do |other|
            next if wanted && !wanted[solid] && !wanted[other]

            overlap = self.class.compare(other, solid)
            found << overlap if overlap
          end
          active << solid
        end
        found.each_with_index.sort_by { |o, i| [o.sure ? 0 : 1, -o.depth, i] }.map(&:first)
      end

      # Kích thước theo trục riêng của món (inch), đúng cả khi món bị xoay hoặc kéo giãn
      def own_size(path)
        box = path.last.definition.bounds
        move = @pins.world_transform(path)
        return unless move

        zero = [0, 0, 0]
        reach = [box.width, box.height, box.depth]
        3.times.map do |i|
          step = zero.dup.tap { |p| p[i] = 1 }
          self.class.length(self.class.minus(moved(step, move), moved(zero, move))) * reach[i]
        end
      end

      # Góc nhỏ nhất và lớn nhất theo toạ độ model
      def reach(path)
        move = @pins.world_transform(path)
        return unless move

        box = path.last.definition.bounds
        self.class.limits(8.times.map { |i| moved(box.corner(i).to_a, move) })
      end

      # ---- phép tính thuần, không cần SketchUp

      class << self
        def compare(a, b)
          return if 3.times.any? { |i| [a.high[i], b.high[i]].min - [a.low[i], b.low[i]].max <= TOUCH }

          axes = a.axes + b.axes
          axes += a.axes.product(b.axes).map { |u, v| unit(cross(u, v)) }.compact if a.box && b.box
          depth = nil
          axes.each do |axis|
            low_a, high_a = span(a.points, axis)
            low_b, high_b = span(b.points, axis)
            common = [high_a - low_b, high_b - low_a].min
            return if common <= TOUCH

            depth = common if depth.nil? || common < depth
          end
          same = 3.times.all? { |i| (a.low[i] - b.low[i]).abs <= TOUCH && (a.high[i] - b.high[i]).abs <= TOUCH }
          Overlap.new(a: a, b: b, depth: depth, sure: a.box && b.box, same: same)
        end

        # Ba cạnh của hộp nếu 8 điểm đúng là một hộp chữ nhật, không thì nil
        def box_axes(points)
          return unless points.size == 8

          first = points[0]
          edges = points.drop(1).map { |p| minus(p, first) }
          edges.combination(3).each do |three|
            u, v, w = three.map { |e| unit(e) }
            next if [u, v, w].any?(&:nil?) || [dot(u, v), dot(v, w), dot(u, w)].any? { |d| d.abs > 1e-4 }

            sums = [three[0], three[1], three[2], plus(three[0], three[1]), plus(three[1], three[2]), plus(three[0], three[2]), plus(plus(three[0], three[1]), three[2])]
            return [u, v, w] if sums.all? { |s| edges.any? { |e| length(minus(e, s)) <= TOUCH } }
          end
          nil
        end

        def limits(points)
          [3.times.map { |i| points.map { |p| p[i] }.min }, 3.times.map { |i| points.map { |p| p[i] }.max }]
        end

        def span(points, axis)
          points.map { |p| dot(p, axis) }.minmax
        end

        def dot(a, b)
          a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
        end

        def cross(a, b)
          [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
        end

        def minus(a, b)
          [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
        end

        def plus(a, b)
          [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
        end

        def length(a)
          Math.sqrt(dot(a, a))
        end

        def unit(a)
          size = length(a)
          a.map { |v| v / size } if size > 1e-6
        end
      end

      private

      def walk(entities, above, found)
        entities.each do |entity|
          next unless entity.respond_to?(:definition) && !entity.definition.image?
          next @skipped += 1 if entity.hidden? || !entity.layer.visible?

          path = above + [entity]
          found << path
          walk(entity.definition.entities, path, found)
        end
      end

      def solid?(entity)
        entity.manifold?
      end

      # Đỉnh và hướng mặt của phần hình nằm ngay trong món, theo toạ độ riêng. Nhiều bản dùng chung một định nghĩa thì đọc một lần
      def shape_of(definition)
        @shapes.fetch(definition) do
          faces = definition.entities.select { |e| e.respond_to?(:outer_loop) }
          @shapes[definition] = faces.empty? ? nil : read_shape(definition, faces)
        end
      end

      def read_shape(definition, faces)
        points = faces.flat_map(&:vertices).uniq.map { |v| v.position.to_a.map(&:to_f) }
        return [8.times.map { |i| definition.bounds.corner(i).to_a.map(&:to_f) }, nil, false] if points.size > MAX_POINTS
        return [points, nil, true] if faces.size == 6 && self.class.box_axes(points)

        # Mỗi mặt lấy ba đỉnh không thẳng hàng, để tính lại hướng mặt sau khi món bị kéo giãn
        corners = faces.first(MAX_AXES).map { |face| corner_of(face.outer_loop.vertices.map { |v| v.position.to_a.map(&:to_f) }) }.compact
        [points, corners, false]
      end

      def corner_of(points)
        points.each_cons(3).find { |a, b, c| self.class.length(self.class.cross(self.class.minus(b, a), self.class.minus(c, a))) > 1e-4 }
      end

      def solid(path, shape)
        move = @pins.world_transform(path)
        points = shape[0].map { |p| moved(p, move) }
        axes = self.class.box_axes(points)
        box = shape[2] && !axes.nil?
        axes ||= shape[1].to_a.map do |corner|
          a, b, c = corner.map { |p| moved(p, move) }
          self.class.unit(self.class.cross(self.class.minus(b, a), self.class.minus(c, a)))
        end.compact
        low, high = self.class.limits(points)
        Solid.new(path: path, points: points, axes: axes, box: box, low: low, high: high)
      end

      def moved(point, move)
        Geom::Point3d.new(*point).transform(move).to_a.map(&:to_f)
      end
    end
  end
end
