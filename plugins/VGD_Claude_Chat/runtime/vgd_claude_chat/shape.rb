# encoding: UTF-8

module VGD
  module ClaudeChat
    # Hình của một món kín, đọc thành danh sách mặt để tính: điểm nằm trong hay ngoài khối, cạnh nào vát hay bo được, dao cắt cho cạnh đó.
    # Chỉ có phép tính, không gọi SketchUp. Toạ độ là inch, theo trục riêng của món.
    class Shape
      M = Solids
      NEAR = 1e-4
      # Hai mặt lệch nhau dưới góc này thì coi là mặt cong hoặc mặt phẳng bị chia, không phải cạnh để vát
      BEND = Math.cos(30 * Math::PI / 180)
      # Hai đoạn liền nhau lệch dưới góc này là một đường cong (miệng lỗ, góc lượn)
      CURVE = Math.cos(35 * Math::PI / 180)

      # loops: vòng ngoài và các lỗ. normal: hướng mặt, chưa chắc quay ra ngoài
      Side = Struct.new(:loops, :normal)
      # into: hai hướng nằm trong mặt, đi từ cạnh vào giữa mặt
      Edge = Struct.new(:from, :to, :sides, :into) do
        def middle
          from.zip(to).map { |a, b| (a + b) / 2.0 }
        end
      end

      class BadSize < StandardError; end

      # list: mỗi mặt là danh sách vòng, mỗi vòng là danh sách điểm
      def initialize(list)
        @sides = list.map { |loops| Side.new(loops, self.class.normal(loops[0])) }.reject { |s| s.normal.nil? }
      end

      def points
        @sides.flat_map { |side| side.loops.flatten(1) }
      end

      # Bắn một tia rồi đếm số mặt nó đi qua. Tia lệch để không trúng cạnh; trúng sát cạnh thì đổi hướng
      RAYS = [[0.5377, 0.2713, 0.7983], [-0.3119, 0.8641, 0.3951], [0.2237, -0.6173, 0.7542], [0.8713, 0.1129, -0.4777]].freeze

      def inside?(point)
        RAYS.each do |ray|
          hits = @sides.map { |side| cross_side(side, point, ray) }
          return hits.count(true).odd? unless hits.include?(:edge)
        end
        false
      end

      # Cạnh thẳng, lồi, nằm giữa hai mặt lệch nhau đủ góc
      def edges
        @edges ||= shared_segments.map { |segment, pair| read_edge(segment, pair) }.compact
      end

      # Lưỡi vát hoặc bo cho một cạnh: [các điểm của mặt cắt ngang ở đầu cạnh, đoạn phải đùn]. round: bo tròn, không thì vát phẳng
      def blade(edge, size, round, steps = 8)
        along = M.unit(M.minus(edge.to, edge.from))
        first, second = edge.into
        half = Math.acos(M.dot(first, second).clamp(-1.0, 1.0)) / 2
        reach = round ? size / Math.tan(half) : size
        edge.sides.zip([first, second]).each do |side, into|
          next if within(side, step(edge.middle, into, reach)) == true

          raise BadSize, 'cỡ lớn hơn bề rộng của mặt cạnh đó'
        end
        spare = reach + 1 / 25.4
        head = open_end?(edge, edge.from, along, -1) ? spare : 0
        tail = open_end?(edge, edge.to, along, 1) ? spare : 0
        base = step(edge.from, along, -head)
        # Hướng ra ngoài hai mặt, để lưỡi không trùng mặt với món
        out = [first, second].zip([second, first]).map { |mine, other| M.unit(M.minus(scaled(mine, M.dot(mine, other)), other)) }
        ends = [step(base, first, reach), step(base, second, reach)]
        curve = round ? arc(base, first, second, size, half, steps) : ends
        [[*curve, step(ends[1], out[1], spare), step(step(base, out[0], spare), out[1], spare), step(ends[0], out[0], spare)], scaled(along, M.length(M.minus(edge.to, edge.from)) + head + tail)]
      end

      class << self
        # Hướng vuông góc của một vòng điểm (Newell), nil khi vòng dẹt
        def normal(points)
          sum = [0.0, 0.0, 0.0]
          points.each_index do |i|
            a = points[i]
            b = points[(i + 1) % points.size]
            sum = [sum[0] + (a[1] - b[1]) * (a[2] + b[2]), sum[1] + (a[2] - b[2]) * (a[0] + b[0]), sum[2] + (a[0] - b[0]) * (a[1] + b[1])]
          end
          M.unit(sum)
        end
      end

      private

      def step(point, way, length)
        M.plus(point, scaled(way, length))
      end

      def scaled(way, length)
        way.map { |v| v * length }
      end

      def cross_side(side, point, ray)
        slope = M.dot(side.normal, ray)
        return false if slope.abs < 1e-9

        far = M.dot(side.normal, M.minus(side.loops[0][0], point)) / slope
        return false if far < -NEAR
        return :edge if far.abs <= NEAR && on_side?(side, point) # điểm nằm ngay trên mặt

        far.negative? ? false : within(side, step(point, ray, far))
      end

      # Điểm nằm trên mặt phẳng của mặt: true trong mặt, false ngoài, :edge sát mép
      def within(side, point)
        flat = side.normal.each_with_index.max_by { |v, _| v.abs }[1]
        u, v = [0, 1, 2] - [flat]
        odd = false
        side.loops.each do |loop|
          loop.each_index do |i|
            a = loop[i]
            b = loop[(i + 1) % loop.size]
            return :edge if near_segment?(point, a, b)
            next unless (a[v] > point[v]) != (b[v] > point[v])

            odd = !odd if point[u] < (b[u] - a[u]) * (point[v] - a[v]) / (b[v] - a[v]) + a[u]
          end
        end
        odd
      end

      def on_side?(side, point)
        within(side, point) != false
      end

      def near_segment?(point, a, b)
        way = M.minus(b, a)
        size = M.dot(way, way)
        return false if size < 1e-12

        t = (M.dot(M.minus(point, a), way) / size).clamp(0.0, 1.0)
        M.length(M.minus(point, step(a, way, t))) < NEAR
      end

      # Mỗi đoạn dùng chung bởi đúng hai mặt: { [đầu, cuối] => [[mặt, vòng, thứ tự], ...] }
      def shared_segments
        found = Hash.new { |all, key| all[key] = [] }
        @sides.each do |side|
          side.loops.each { |loop| loop.each_index { |i| found[[key(loop[i]), key(loop[(i + 1) % loop.size])].sort] << [side, loop, i] } }
        end
        found.select { |_, uses| uses.size == 2 }
      end

      def key(point)
        point.map { |v| (v / NEAR).round }
      end

      def read_edge(_segment, uses)
        _, loop, i = uses[0]
        sides = uses.map(&:first)
        from = loop[i]
        to = loop[(i + 1) % loop.size]
        way = M.unit(M.minus(to, from))
        return if way.nil? || M.dot(sides[0].normal, sides[1].normal).abs > BEND || uses.any? { |_, l, n| curved?(l, n) }

        middle = from.zip(to).map { |a, b| (a + b) / 2.0 }
        into = sides.map { |s| inward(s, middle, way) }
        return if into.any?(&:nil?)

        # Đi vào giữa hai mặt mà vẫn ở trong khối thì cạnh lồi; cạnh lõm thì điểm đó ở ngoài
        inner = M.unit(M.plus(into[0], into[1]))
        Edge.new(from, to, sides, into) if inner && inside?(step(middle, inner, 0.002))
      end

      def curved?(loop, i)
        ways = [-1, 0, 1].map { |k| M.minus(loop[(i + k + 1) % loop.size], loop[(i + k) % loop.size]) }
        units = ways.map { |way| M.unit(way) }
        return true if units.any?(&:nil?)

        # Đoạn thẳng dài nối vào một góc lượn thì vẫn là cạnh thẳng, nên chỉ tính đoạn liền kề dài xấp xỉ nó
        [0, 2].any? { |k| (turn = M.dot(units[k], units[1])) > CURVE && turn < 1 - 1e-6 && M.length(ways[1]) < 3 * M.length(ways[k]) }
      end

      def inward(side, middle, way)
        across = M.unit(M.cross(side.normal, way))
        [across, scaled(across, -1)].find { |a| within(side, step(middle, a, 0.002)) == true }
      end

      # Khối dừng lại ở đầu cạnh này thì cắt lố ra được; khối còn đi tiếp (góc lõm) thì phải dừng đúng đầu cạnh
      def open_end?(edge, point, along, sign)
        inner = M.unit(M.plus(*edge.into))
        !inside?(step(step(point, along, 0.004 * sign), inner, 0.002))
      end

      # Cung tròn tiếp xúc hai mặt, từ mặt thứ nhất sang mặt thứ hai
      def arc(base, first, second, radius, half, steps)
        inner = M.unit(M.plus(first, second))
        centre = step(base, inner, radius / Math.sin(half))
        reach = radius / Math.tan(half)
        a = M.unit(M.minus(step(base, first, reach), centre))
        b = M.unit(M.minus(step(base, second, reach), centre))
        whole = Math.acos(M.dot(a, b).clamp(-1.0, 1.0))
        (0..steps).map do |i|
          t = i / steps.to_f
          way = M.plus(scaled(a, Math.sin((1 - t) * whole) / Math.sin(whole)), scaled(b, Math.sin(t * whole) / Math.sin(whole)))
          step(centre, way, radius)
        end
      end
    end
  end
end
