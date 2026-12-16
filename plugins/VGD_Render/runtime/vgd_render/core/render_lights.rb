# encoding: UTF-8
require 'json'
# Đèn của chế độ Render (giai đoạn 3 kế hoạch VGD Render, như Light của D5, từ 0.20.0-beta.14): đèn điểm, đèn rọi,
# đèn mảng, đèn dải (từ 0.20.0-beta.29). Mỗi đèn là một bản đặt của định nghĩa đánh dấu (mục VGD_RenderLight, khóa type ở định nghĩa) có hình nhỏ để
# thấy trong SketchUp; khung render không vẽ hình đó mà đặt đèn tại bản đặt, chiếu theo trục -Z của bản đặt. Thiết lập
# của từng đèn ghi ở thuộc tính của bản đặt (mục VGD_RenderLight, khóa light, chuỗi JSON), chép bản đặt thì chép cả đèn.
# Ẩn bản đặt hay tag của nó thì tắt đèn. Mọi lần thêm, sửa, xóa là MỘT thao tác (Ctrl+Z được).
# Giới hạn phải khớp anim/render_lights.js (dữ liệu chung: dev/render_lights_cases.json).
module VGD
  module Render
    module RenderLights
      extend self

      DICT = 'VGD_RenderLight'.freeze
      KEY = 'light'.freeze
      TYPE_KEY = 'type'.freeze
      TYPES = %w[point spot rect strip].freeze
      NAMES = { 'point' => 'VGD Đèn điểm', 'spot' => 'VGD Đèn rọi', 'rect' => 'VGD Đèn mảng', 'strip' => 'VGD Đèn dải' }.freeze
      # [nhỏ nhất, lớn nhất, bước, mặc định], như COMMON / FIELDS / POWER của render_lights.js.
      COMMON = { 'power' => [0, 20000, 10, 800], 'temperature' => [1500, 12000, 100, 4000] }.freeze
      FIELDS = {
        'point' => {},
        'spot' => { 'angle' => [5, 170, 1, 60], 'softness' => [0, 1, 0.05, 0.3] },
        'rect' => { 'width' => [0.05, 10, 0.05, 1], 'height' => [0.05, 10, 0.05, 0.2] },
        'strip' => { 'length' => [0.1, 20, 0.05, 1] }
      }.freeze
      POWER = { 'point' => 800, 'spot' => 600, 'rect' => 1500, 'strip' => 1000 }.freeze
      INCH_TO_M = 0.0254
      # Đặt đèn cách mặt được bấm (m): đèn điểm ra xa cho sáng đều, đèn rọi / mảng / dải sát mặt.
      OFFSET = { 'point' => 0.25, 'spot' => 0.02, 'rect' => 0.01, 'strip' => 0.01 }.freeze

      def ranges(type)
        COMMON.merge(FIELDS[type]).merge('power' => COMMON['power'][0, 3] + [POWER[type]])
      end

      def defaults(type)
        t = TYPES.include?(type) ? type : 'point'
        { 'type' => t, 'on' => true }.merge(ranges(t).transform_values { |range| range[3] })
      end

      # Thiết lập hợp lệ của một đèn loại type (loại theo định nghĩa, không theo dữ liệu): giá trị sai về mặc định.
      def clean(raw, type)
        out = defaults(type)
        src = raw.is_a?(Hash) ? raw : {}
        out['on'] = src['on'] != false
        ranges(out['type']).each { |key, range| out[key] = clamp(range, src[key]) }
        out
      end

      # Loại đèn của một bản đặt (theo định nghĩa đánh dấu), nil nếu không phải đèn.
      def type_of(entity)
        return nil unless entity.respond_to?(:definition)
        type = entity.definition.get_attribute(DICT, TYPE_KEY)
        TYPES.include?(type) ? type : nil
      end

      def settings(entity)
        type = type_of(entity)
        return nil unless type
        text = entity.get_attribute(DICT, KEY)
        clean(text.is_a?(String) && !text.empty? ? JSON.parse(text) : {}, type)
      rescue JSON::ParserError
        defaults(type)
      end

      # Thêm đèn tại điểm bấm trên khung render: point, normal theo hệ khung render (mét, Y hướng lên). Đổi về SketchUp
      # rồi đặt như place_at.
      def place(model, type, point, normal)
        p = vector3(point)
        n = vector3(normal)
        raise ArgumentError, 'Vị trí đặt đèn không hợp lệ.' unless p && n
        place_at(model, type, [p[0] / INCH_TO_M, -p[2] / INCH_TO_M, p[1] / INCH_TO_M], [n[0], -n[2], n[1]])
      end

      # Thêm đèn tại điểm trên mặt (inch, hệ SketchUp; công cụ Đặt đèn trong SketchUp dùng thẳng). Đèn chiếu theo pháp
      # tuyến của mặt (trục -Z của bản đặt = normal), cách mặt OFFSET, đặt ở cấp ngoài cùng của model. Trả về bản đặt.
      def place_at(model, type, point, normal)
        raise ArgumentError, 'Loại đèn không hợp lệ.' unless TYPES.include?(type)
        p = vector3(point.respond_to?(:to_a) ? point.to_a : point)
        n = vector3(normal.respond_to?(:to_a) ? normal.to_a : normal)
        raise ArgumentError, 'Vị trí đặt đèn không hợp lệ.' unless p && n && n.map(&:abs).max > 1e-9
        length = Math.sqrt(n.sum { |v| v * v })
        n = n.map { |v| v / length }
        origin = Geom::Point3d.new(*p.zip(n).map { |a, b| a + b * OFFSET[type] / INCH_TO_M })
        zaxis = Geom::Vector3d.new(*n.map(&:-@))
        model.start_operation('VGD Render: thêm đèn', true)
        begin
          instance = model.entities.add_instance(definition(model, type), Geom::Transformation.new(origin, zaxis))
          model.commit_operation
          instance
        rescue StandardError
          model.abort_operation
          raise
        end
      end

      # Sửa thiết lập của đèn theo persistent_id; bằng mặc định thì xóa thuộc tính. Trả về thiết lập đã làm sạch.
      def write(model, pid, raw)
        entity = find(model, pid)
        data = clean(raw, type_of(entity))
        model.start_operation('VGD Render: sửa đèn', true)
        begin
          if data == defaults(data['type'])
            entity.delete_attribute(DICT, KEY)
          else
            entity.set_attribute(DICT, KEY, JSON.generate(data))
          end
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        data
      end

      def delete(model, pid)
        entity = find(model, pid)
        model.start_operation('VGD Render: xóa đèn', true)
        begin
          entity.erase!
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
      end

      def find(model, pid)
        entity = pid.is_a?(Integer) ? model.find_entity_by_persistent_id(pid) : nil
        raise ArgumentError, 'Không thấy đèn này trong model (có thể đã bị xóa).' unless entity && !entity.deleted? && type_of(entity)
        entity
      end

      # Định nghĩa đánh dấu của loại đèn: dùng lại nếu đã có, không thì tạo (hình nhỏ để thấy trong SketchUp; khung
      # render không vẽ). Tạo trong thao tác đang mở của place.
      def definition(model, type)
        found = model.definitions.find { |d| d.get_attribute(DICT, TYPE_KEY) == type && !d.deleted? }
        return found if found
        defn = model.definitions.add(NAMES[type])
        defn.set_attribute(DICT, TYPE_KEY, type)
        marker(type).each { |points| defn.entities.add_face(points.map { |pt| Geom::Point3d.new(*pt) }) }
        defn
      end

      # Mặt của hình đánh dấu (inch): đèn điểm = khối tám mặt; đèn rọi = chóp nhọn ở gốc, loe theo -Z; đèn mảng = tấm
      # vuông ở gốc và chóp nhỏ chỉ chiều chiếu; đèn dải = thanh dài theo trục đỏ và chóp nhỏ chỉ chiều chiếu.
      def marker(type)
        r = 2.0
        case type
        when 'point'
          tips = [[r, 0, 0], [0, r, 0], [-r, 0, 0], [0, -r, 0]]
          (0...4).flat_map { |i| [[tips[i], tips[(i + 1) % 4], [0, 0, r]], [tips[(i + 1) % 4], tips[i], [0, 0, -r]]] }
        when 'spot'
          base = [[-r, -r, -3.0], [r, -r, -3.0], [r, r, -3.0], [-r, r, -3.0]]
          (0...4).map { |i| [[0, 0, 0], base[(i + 1) % 4], base[i]] } + [base]
        when 'strip'
          [[[-12.0, -0.5, 0], [12.0, -0.5, 0], [12.0, 0.5, 0], [-12.0, 0.5, 0]], [[0, 0, -2.0], [1.0, 0, 0], [-1.0, 0, 0]]]
        else
          s = 4.0
          [[[-s, -s, 0], [s, -s, 0], [s, s, 0], [-s, s, 0]], [[0, 0, -2.0], [1.0, 0, 0], [-1.0, 0, 0]]]
        end
      end

      private

      def vector3(value)
        return nil unless value.is_a?(Array) && value.size == 3 && value.all? { |v| v.is_a?(Numeric) && v.to_f.finite? }
        value.map(&:to_f)
      end

      def clamp(range, value)
        return range[3] unless value.is_a?(Numeric) && value.to_f.finite?
        v = [[value.to_f, range[0]].max, range[1]].min
        stepped = (((v - range[0]) / range[2]).round * range[2]).round(6) + range[0]
        range[2] == range[2].to_i && range.all? { |r| r == r.to_i } ? stepped.round : stepped
      end
    end
  end
end
