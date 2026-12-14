# encoding: UTF-8
require 'json'
# Mô hình thư viện của chế độ Render (giai đoạn 6 kế hoạch VGD Render, như Asset Library của D5, từ 0.20.0-beta.24):
# mô hình glTF CC0 của Poly Haven. Trong SketchUp chỉ đặt một hộp thay thế nhẹ (định nghĩa đánh dấu, mục
# VGD_RenderAsset, mỗi mô hình một định nghĩa, cỡ đúng hộp bao của mô hình, gốc ở giữa đáy); khung render không vẽ hộp
# mà vẽ mô hình thật tại bản đặt (theo vị trí, hướng, tỉ lệ của bản đặt). Dời, xoay, chép, xóa hộp trong SketchUp như
# đối tượng thường. Thêm là MỘT thao tác (Ctrl+Z được).
module VGD
  module Render
    module RenderAssets
      extend self

      DICT = 'VGD_RenderAsset'.freeze
      SOURCE = 'polyhaven_model'.freeze
      ID_PATTERN = /\A[A-Za-z0-9_-]{1,80}\z/.freeze
      INCH_TO_M = 0.0254
      SIZE_MAX = 1000.0 # m

      # Mô hình của một bản đặt: {source, id, name, size [x, y, z] mét theo trục khung render} hoặc nil.
      def asset_of(entity)
        return nil unless entity.respond_to?(:definition)
        defn = entity.definition
        id = defn.get_attribute(DICT, 'id')
        return nil unless id.is_a?(String) && id.match?(ID_PATTERN)
        size = parse_size(defn.get_attribute(DICT, 'size'))
        return nil unless size
        name = defn.get_attribute(DICT, 'name')
        { 'source' => SOURCE, 'id' => id, 'name' => name.is_a?(String) ? name[0, 80] : id, 'size' => size }
      end

      # Thêm mô hình tại điểm bấm trên khung render (mét, Y hướng lên): đứng thẳng, gốc hộp tại điểm, ở cấp ngoài cùng
      # của model. asset: {id, name, size}. Trả về bản đặt.
      def place(model, asset, point)
        data = asset.is_a?(Hash) ? asset : {}
        id = data['id']
        raise ArgumentError, 'Mã mô hình không hợp lệ.' unless id.is_a?(String) && id.match?(ID_PATTERN)
        size = parse_size(data['size'])
        raise ArgumentError, 'Cỡ mô hình không hợp lệ.' unless size
        p = vector3(point)
        raise ArgumentError, 'Vị trí đặt không hợp lệ.' unless p
        name = data['name'].is_a?(String) && !data['name'].strip.empty? ? data['name'].strip[0, 80] : id
        origin = Geom::Point3d.new(p[0] / INCH_TO_M, -p[2] / INCH_TO_M, p[1] / INCH_TO_M)
        model.start_operation('VGD Render: thêm mô hình', true)
        begin
          instance = model.entities.add_instance(definition(model, id, name, size), Geom::Transformation.new(origin))
          model.commit_operation
          instance
        rescue StandardError
          model.abort_operation
          raise
        end
      end

      # Định nghĩa hộp thay thế của mô hình id: dùng lại nếu đã có, không thì tạo. Hộp (inch): rộng theo X, sâu theo Y
      # (trục Z của khung render, đổi dấu), cao theo Z; gốc ở giữa đáy.
      def definition(model, id, name, size)
        found = model.definitions.find { |d| !d.deleted? && d.get_attribute(DICT, 'id') == id }
        return found if found
        defn = model.definitions.add("VGD Mô hình: #{name}")
        defn.set_attribute(DICT, 'id', id)
        defn.set_attribute(DICT, 'name', name)
        defn.set_attribute(DICT, 'size', JSON.generate(size))
        box(size).each { |points| defn.entities.add_face(points.map { |pt| Geom::Point3d.new(*pt) }) }
        defn
      end

      # Sáu mặt của hộp (inch) cho cỡ [x, y, z] mét theo trục khung render.
      def box(size)
        w = size[0] / INCH_TO_M / 2
        d = size[2] / INCH_TO_M / 2
        h = size[1] / INCH_TO_M
        b = [[-w, -d, 0], [w, -d, 0], [w, d, 0], [-w, d, 0]]
        t = b.map { |x, y, _z| [x, y, h] }
        [b.reverse, t] + (0...4).map { |i| [b[i], b[(i + 1) % 4], t[(i + 1) % 4], t[i]] }
      end

      private

      def parse_size(value)
        value = JSON.parse(value) if value.is_a?(String)
        v = vector3(value)
        v && v.all? { |x| x > 1e-4 && x <= SIZE_MAX } ? v.map { |x| x.round(4) } : nil
      rescue JSON::ParserError
        nil
      end

      def vector3(value)
        return nil unless value.is_a?(Array) && value.size == 3 && value.all? { |v| v.is_a?(Numeric) && v.to_f.finite? }
        value.map(&:to_f)
      end
    end
  end
end
