# encoding: UTF-8

module VGD
  module ClaudeChat
    # Bóc khối lượng từ các món của Survey: sàn, trần theo m²; tường theo m² một mặt; len, lan can theo mét dài; cột, dầm theo m³; còn lại đếm món.
    # Số nào phải ước tính thì ghi rõ, không trộn lẫn với số đo thật.
    class Takeoff
      M = 1000 / 25.4
      UNITS = { area: 'm²', length: 'm', volume: 'm³', count: 'cái' }.freeze
      WAYS = { 'san' => :floor, 'tran' => :ceiling, 'tuong' => :wall, 'len' => :run, 'lan_can' => :run, 'cot' => :bulk, 'dam' => :bulk }.freeze
      EXPLAIN = {
        floor: 'sàn: diện tích mặt trên, đã trừ lỗ', ceiling: 'trần: diện tích mặt dưới, chưa tính thành đứng của trần giật cấp',
        wall: 'tường: diện tích một mặt (trung bình mặt trong và mặt ngoài), đã trừ ô cửa, chưa tính má cửa', run: 'len, lan can: mét dài theo tim', bulk: 'cột, dầm: thể tích'
      }.freeze
      # Cửa cách mặt tường xa hơn chừng này (inch) thì không phải cửa của tường đó
      NEAR = 500 / 25.4

      # value: theo UNITS. rough: lý do phải ước tính, nil là đo thật
      Line = Struct.new(:thing, :unit, :value, :rough, :extra, keyword_init: true)

      attr_reader :uncut

      def initialize(survey)
        @survey = survey
        @uncut = []
        openings = survey.of('cua', 'cua_so')
        @openings = openings.map { |t| [t, survey.center(t), survey.size(t).sort.last(2).inject(:*), survey.thin_axis(t)] }
      end

      def lines
        @lines ||= @survey.things.map { |thing| send(WAYS.fetch(thing.kind, :count), thing) }
      end

      def ways
        lines.map { |l| WAYS[l.thing.kind] }.compact.uniq.map { |way| EXPLAIN[way] }
      end

      private

      def count(thing)
        Line.new(thing: thing, unit: :count, value: 1)
      end

      def floor(thing)
        flat(thing, @survey.top_faces(thing))
      end

      def ceiling(thing)
        level = @survey.faces(thing).select { |s| s.normal[2].abs > 0.98 }
        return flat(thing, level.select { |s| s.normal[2].negative? }) if @survey.solid?(thing)

        # Mặt rời: một lớp thì lấy hết; vỏ hở có cả mặt trên lẫn mặt dưới thì lấy một nửa
        heights = level.map { |s| (s.loops[0][0][2] * 5).round }.uniq
        doubled = heights.size > 1 && level.any? { |s| s.normal[2].positive? } && level.any? { |s| s.normal[2].negative? }
        line = flat(thing, level)
        line.value /= 2.0 if doubled
        line.rough ||= 'khối hở, lấy nửa tổng mặt trên và dưới' if doubled
        line
      end

      def flat(thing, sides)
        return boxed(thing) if sides.empty?

        Line.new(thing: thing, unit: :area, value: sides.sum(&:area) / M**2, extra: { low: @survey.box(thing).low[2], high: @survey.box(thing).high[2] })
      end

      # Không có mặt nào đúng hướng (mặt nghiêng, hình lạ): tính theo hộp bao
      def boxed(thing)
        sizes = @survey.size(thing).sort
        Line.new(thing: thing, unit: :area, value: sizes.last(2).inject(:*) / M**2, rough: 'theo hộp bao')
      end

      def wall(thing)
        found = upright(thing)
        return boxed(thing) unless found

        missing = uncut_area(thing, found[:sides])
        Line.new(thing: thing, unit: :area, value: [found[:area] - missing, 0].max / M**2, rough: found[:rough], extra: { height: found[:height], missing: missing / M**2 })
      end

      # Mét dài: diện tích một mặt đứng chia chiều cao. Đúng cả khi len chạy nhiều đoạn trong một nhóm
      def run(thing)
        found = upright(thing)
        return Line.new(thing: thing, unit: :length, value: found[:area] / found[:height] / M, rough: found[:rough]) if found && found[:height] > 0.01

        Line.new(thing: thing, unit: :length, value: @survey.size(thing).max / M, rough: 'theo hộp bao')
      end

      # Diện tích một mặt của tấm đứng, bỏ các mặt mép (đầu tường, má cửa) là mặt hẹp cỡ bề dày
      def upright(thing)
        sides = @survey.faces(thing).select { |s| s.normal[2].abs < 0.02 }
        return if sides.empty?

        total = sides.sum(&:area)
        solid = @survey.solid?(thing)
        single = !solid && sheet?(sides)
        thick = solid ? 2 * @survey.volume(thing) / total : gap(sides) || @survey.size(thing).min
        wide = single ? sides : sides.reject { |s| width(s) <= thick * 1.6 }
        wide = sides if wide.empty?
        zs = sides.flat_map { |s| s.loops[0].map { |p| p[2] } }
        { sides: wide, area: wide.sum(&:area) / (single ? 1.0 : 2.0), height: zs.max - zs.min, rough: solid || single ? nil : 'khối hở, lấy nửa tổng hai mặt' }
      end

      # Bề dày tấm: từ mặt lớn nhất tới mặt song song gần nhất
      def gap(sides)
        big = sides.max_by(&:area)
        sides.select { |s| Solids.dot(s.normal, big.normal).abs > 0.999 }.map { |s| Solids.dot(big.normal, Solids.minus(s.loops[0][0], big.loops[0][0])).abs }.select { |d| d > 0.2 }.min
      end

      # Tường chỉ là một lớp mặt, không có mặt đối diện
      def sheet?(sides)
        sides.none? do |a|
          sides.any? { |b| !a.equal?(b) && Solids.dot(a.normal, b.normal).abs > 0.999 && Solids.dot(a.normal, Solids.minus(b.loops[0][0], a.loops[0][0])).abs.between?(0.2, 24) }
        end
      end

      def width(side)
        axis = [-side.normal[1], side.normal[0], 0]
        Solids.span(side.loops[0], axis).then { |low, high| high - low }
      end

      # Cửa đặt vào mà tường chưa khoét: phần đó phải trừ thêm
      def uncut_area(thing, sides)
        @openings.sum do |opening, center, area, facing|
          covered = sides.any? do |side|
            Solids.dot(side.normal, facing).abs > 0.95 && Solids.dot(side.normal, Solids.minus(center, side.loops[0][0])).abs < NEAR && over?(side, center)
          end
          next 0 unless covered

          @uncut << [opening, thing]
          area
        end
      end

      def over?(side, point)
        axis = [-side.normal[1], side.normal[0], 0]
        flat = ->(p) { [Solids.dot(p, axis), p[2]] }
        Survey.within?(flat[point], side.loops.map { |loop| loop.map(&flat) })
      end

      def bulk(thing)
        return Line.new(thing: thing, unit: :volume, value: @survey.volume(thing) / M**3) if @survey.solid?(thing)

        Line.new(thing: thing, unit: :volume, value: @survey.size(thing).inject(:*) / M**3, rough: 'khối hở, theo hộp bao')
      end
    end
  end
end
