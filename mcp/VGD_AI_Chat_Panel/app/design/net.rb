# encoding: UTF-8

module VGD
  module OfficeLink
    # Đọc đường vẽ viết kiểu path của SVG (M L H V C S Q A Z, chữ thường là tính từ điểm trước). Đơn vị mm, trục y hướng lên.
    module Paths
      COUNT = { 'M' => 2, 'L' => 2, 'H' => 1, 'V' => 1, 'C' => 6, 'S' => 4, 'Q' => 4, 'A' => 7, 'Z' => 0 }.freeze
      MOST = 5000

      # start: điểm đầu. steps: [x, y] là đoạn thẳng, [x1, y1, x2, y2, x, y] là đoạn cong
      Line = Struct.new(:start, :steps, :closed)

      # Trả về danh sách Line. Sai chỗ nào thì ném No
      def self.read(text)
        words = text.to_s.scan(/[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?/)
        raise No, "đường vẽ sai chỗ \"#{$&}\"." if text.to_s.gsub(/[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?/, '') =~ /[^\s,]+/
        raise No, 'đường vẽ phải bắt đầu bằng M, ví dụ "M 0 0 L 100 0 L 100 50 Z".' unless words.first =~ /\AM\z/i
        raise No, "đường vẽ dài quá #{MOST} số, chia ra nhiều hình." if words.size > MOST

        lines = []
        x = y = 0.0
        order = nil
        last = nil
        until words.empty?
          order = words.shift if words.first =~ /\A[A-Za-z]\z/
          kind = order.upcase
          raise No, "đường vẽ không nhận lệnh #{order}. Chỉ nhận M L H V C S Q A Z." unless COUNT.key?(kind)

          if kind == 'Z'
            raise No, 'đường vẽ có số thừa sau Z.' if words.first && words.first !~ /\A[A-Za-z]\z/

            lines.last.closed = true
            x, y = lines.last.start
            last = nil
            next
          end
          given = words.shift(COUNT[kind])
          raise No, "lệnh #{order} trong đường vẽ thiếu số." if given.size < COUNT[kind] || given.any? { |one| one =~ /\A[A-Za-z]\z/ }

          n = given.map(&:to_f)
          if order != kind
            n = case kind
                when 'H' then [n[0] + x]
                when 'V' then [n[0] + y]
                when 'A' then n[0, 5] + [n[5] + x, n[6] + y]
                else n.each_with_index.map { |value, i| value + (i.even? ? x : y) }
                end
          end
          # Vẽ tiếp sau Z mà không có M thì bắt đầu lại ở điểm đầu
          lines << Line.new([x, y], [], false) if kind != 'M' && lines.last.closed
          case kind
          when 'M'
            lines << Line.new(n, [], false)
            x, y = n
            order = order == 'M' ? 'L' : 'l'
            last = nil
          when 'L', 'H', 'V'
            x, y = { 'L' => n, 'H' => [n[0], y], 'V' => [x, n[0]] }[kind]
            lines.last.steps << [x, y]
            last = nil
          when 'A'
            lines.last.steps.concat(arc(x, y, *n))
            x, y = n[5, 2]
            last = nil
          else
            n = [last ? 2 * x - last[0] : x, last ? 2 * y - last[1] : y, *n] if kind == 'S'
            n = [x + (n[0] - x) * 2 / 3, y + (n[1] - y) * 2 / 3, n[2] + (n[0] - n[2]) * 2 / 3, n[3] + (n[1] - n[3]) * 2 / 3, n[2], n[3]] if kind == 'Q'
            lines.last.steps << n
            last = kind == 'Q' ? nil : n[2, 2]
            x, y = n[4, 2]
          end
        end
        lines.reject! { |line| line.steps.empty? }
        raise No, 'đường vẽ chưa có đoạn nào.' if lines.empty?

        lines
      end

      # Cung elip thành các đoạn cong, mỗi đoạn không quá 90 độ. Cách tính theo phụ lục F.6 của chuẩn SVG
      def self.arc(x1, y1, rx, ry, turn, large, sweep, x2, y2)
        return [] if x1 == x2 && y1 == y2

        rx, ry = rx.abs, ry.abs
        return [[x2, y2]] if rx.zero? || ry.zero?

        cos, sin = Math.cos(turn * Math::PI / 180), Math.sin(turn * Math::PI / 180)
        a, b = (x1 - x2) / 2, (y1 - y2) / 2
        u, v = cos * a + sin * b, cos * b - sin * a
        grow = Math.sqrt((u / rx)**2 + (v / ry)**2)
        rx, ry = rx * grow, ry * grow if grow > 1
        far = (rx * v)**2 + (ry * u)**2
        side = Math.sqrt([((rx * ry)**2 - far) / far, 0].max) * ((large != 0) == (sweep != 0) ? -1 : 1)
        cu, cv = side * rx * v / ry, -side * ry * u / rx
        from = Math.atan2((v - cv) / ry, (u - cu) / rx)
        by = Math.atan2((-v - cv) / ry, (-u - cu) / rx) - from
        by += 2 * Math::PI if sweep != 0 && by.negative?
        by -= 2 * Math::PI if sweep.zero? && by.positive?
        cx, cy = cos * cu - sin * cv + (x1 + x2) / 2, sin * cu + cos * cv + (y1 + y2) / 2
        at = ->(p, q) { [cx + cos * rx * p - sin * ry * q, cy + sin * rx * p + cos * ry * q] }
        count = [(by.abs / (Math::PI / 2) - 1e-9).ceil, 1].max
        part = by / count
        pull = 4.0 / 3 * Math.tan(part / 4)
        (0...count).flat_map do |i|
          s, e = from + part * i, from + part * (i + 1)
          first = at.call(Math.cos(s) - pull * Math.sin(s), Math.sin(s) + pull * Math.cos(s))
          second = at.call(Math.cos(e) + pull * Math.sin(e), Math.sin(e) - pull * Math.cos(e))
          [[*first, *second, *(i == count - 1 ? [x2, y2] : at.call(Math.cos(e), Math.sin(e)))]]
        end
      end
    end
  end
end
