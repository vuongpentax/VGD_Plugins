# encoding: UTF-8
require 'json'
# Thiết lập vật liệu của chế độ Render (giai đoạn 2 kế hoạch VGD Render, như bảng Material của D5).
# - Mỗi vật liệu SketchUp có một khóa (key): persistent_id (không đổi khi đổi tên vật liệu), không có thì theo tên.
# - Thiết lập (mẫu + thông số, xem anim/render_materials.js) ghi vào thuộc tính model (mục VGD_Render, khóa
#   render_materials, chuỗi JSON {khóa: thiết lập}) trong MỘT thao tác (Ctrl+Z được), chỉ khi người dùng sửa trên bảng.
#   Không sửa vật liệu SketchUp, nên không làm LiveSync đọc lại hình.
# Giới hạn ở đây phải khớp anim/render_materials.js (dev/render_material_cases.json là bộ dữ liệu chung cho hai test).
module VGD
  module Render
    module RenderMaterials
      extend self

      KEY = 'render_materials'.freeze
      KEY_PATTERN = /\A[A-Za-z0-9:_-]{1,80}\z/.freeze
      COLOR_PATTERN = /\A#[0-9a-f]{6}\z/.freeze
      MAX_MATERIALS = 2000

      # Khoảng của thông số số (khớp FIELDS của render_materials.js).
      RANGES = {
        'roughness' => 0.0..1.0, 'metalness' => 0.0..1.0, 'specular' => 0.0..1.0, 'opacity' => 0.0..1.0,
        'transmission' => 0.0..1.0, 'ior' => 1.0..2.5, 'sheen' => 0.0..1.0, 'emissiveIntensity' => 0.0..100.0,
        'alphaCut' => 0.0..1.0
      }.freeze
      COLORS = %w[color sheenColor emissive].freeze

      # Mẫu: thông số theo thứ tự và giá trị mặc định (khớp TEMPLATES của render_materials.js).
      TEMPLATES = {
        'generic' => { 'color' => nil, 'roughness' => 0.6, 'metalness' => 0.0, 'specular' => 0.5, 'opacity' => 1.0 },
        'glass' => { 'color' => '#ffffff', 'roughness' => 0.0, 'transmission' => 1.0, 'ior' => 1.5 },
        'metal' => { 'color' => nil, 'roughness' => 0.3, 'metalness' => 1.0 },
        'water' => { 'color' => '#a9d2dc', 'roughness' => 0.03, 'transmission' => 0.9, 'ior' => 1.33 },
        'fabric' => { 'color' => nil, 'roughness' => 0.9, 'sheen' => 0.6, 'sheenColor' => nil },
        'emissive' => { 'color' => nil, 'emissive' => nil, 'emissiveIntensity' => 5.0 },
        'foliage' => { 'color' => nil, 'roughness' => 0.7, 'alphaCut' => 0.5 }
      }.freeze

      # Khóa của một vật liệu SketchUp. persistent_id có từ SketchUp 2020; thiếu (hoặc 0) thì dùng tên.
      def key(material)
        pid = material.respond_to?(:persistent_id) ? material.persistent_id.to_i : 0
        return "p#{pid}" if pid > 0
        name = material.respond_to?(:name) ? material.name.to_s : material.display_name.to_s
        "n:#{name.gsub(/[^A-Za-z0-9_-]/) { |c| format('%04x', c.ord) }}"[0, 80]
      end

      # Một thiết lập sạch, hoặc nil khi mẫu sai. Thông số thiếu / sai lấy mặc định của mẫu, chỉ giữ thông số của mẫu.
      def clean(raw)
        return nil unless raw.is_a?(Hash) && TEMPLATES.key?(raw['template'])
        defaults = TEMPLATES[raw['template']]
        out = { 'template' => raw['template'] }
        defaults.each do |name, fallback|
          value = raw.key?(name) ? clean_field(name, raw[name]) : :bad
          out[name] = value == :bad ? fallback : value
        end
        out
      end

      def clean_map(raw)
        return {} unless raw.is_a?(Hash)
        raw.each_with_object({}) do |(name, settings), out|
          break out if out.size >= MAX_MATERIALS
          next unless name.is_a?(String) && name.match?(KEY_PATTERN)
          value = clean(settings)
          out[name] = value if value
        end
      end

      def read(model)
        text = model.get_attribute(ModelIO::DICT, KEY)
        return {} unless text.is_a?(String) && !text.empty?
        clean_map(JSON.parse(text))
      rescue JSON::ParserError
        {}
      end

      # Ghi thiết lập của MỘT vật liệu (settings nil = bỏ, về như SketchUp) trong một thao tác; lỗi thì hủy thao tác
      # và báo lên. Trả về bảng thiết lập sau khi ghi.
      def write(model, key, settings)
        raise ArgumentError, 'Khóa vật liệu không hợp lệ.' unless key.is_a?(String) && key.match?(KEY_PATTERN)
        map = read(model)
        if settings.nil?
          map.delete(key)
        else
          value = clean(settings)
          raise ArgumentError, 'Thiết lập vật liệu không hợp lệ.' if value.nil?
          map.delete(key)
          raise ArgumentError, "Đã đủ #{MAX_MATERIALS} vật liệu có thiết lập." if map.size >= MAX_MATERIALS
          map[key] = value
        end
        model.start_operation('VGD Render: vật liệu', true)
        begin
          if map.empty?
            model.delete_attribute(ModelIO::DICT, KEY)
          else
            model.set_attribute(ModelIO::DICT, KEY, JSON.generate(map))
          end
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        map
      end

      # Danh sách vật liệu của model (theo tên) và bảng thiết lập, gửi cho bảng Vật liệu.
      def payload(model)
        list = model.materials.to_a.map do |material|
          color = material.color
          { 'key' => key(material), 'name' => material.display_name.to_s,
            'color' => format('#%02x%02x%02x', color.red, color.green, color.blue),
            'alpha' => material.alpha.to_f, 'texture' => !material.texture.nil? }
        end
        { 'materials' => list.sort_by { |m| m['name'].downcase }, 'settings' => read(model) }
      end

      private

      def clean_field(name, value)
        if COLORS.include?(name)
          return nil if value.nil?
          text = value.to_s.downcase
          return text.match?(COLOR_PATTERN) ? text : :bad
        end
        range = RANGES[name]
        return :bad unless value.is_a?(Numeric) && value.to_f.finite? && range.cover?(value.to_f)
        value.to_f.round(3)
      end
    end
  end
end
