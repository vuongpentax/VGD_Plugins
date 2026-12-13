# encoding: UTF-8
require 'json'
# Môi trường của chế độ Render (giai đoạn 3 kế hoạch VGD Render, như Environment của D5): mặt trời theo ngày, giờ và
# vị trí địa lý của model. Thiết lập ghi vào thuộc tính model (mục VGD_Render, khóa render_env, chuỗi JSON) trong MỘT
# thao tác (Ctrl+Z được), chỉ khi người dùng chỉnh. Không sửa Shadows hay Geo-location của SketchUp (chỉ đọc).
# Giới hạn phải khớp anim/render_env.js (dữ liệu chung: dev/render_env_cases.json).
module VGD
  module Render
    module RenderEnv
      extend self

      KEY = 'render_env'.freeze
      # [nhỏ nhất, lớn nhất, bước, mặc định], như SUN của render_env.js.
      SUN = {
        'month' => [1, 12, 1, 6],
        'day' => [1, 31, 1, 21],
        'hour' => [0, 24, 0.25, 15],
        'intensity' => [0, 5, 0.05, 1]
      }.freeze
      DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

      def defaults
        { 'sun' => { 'follow' => true }.merge(SUN.transform_values { |range| range[3] }) }
      end

      # Thiết lập hợp lệ từ dữ liệu bất kỳ: giá trị sai về mặc định, ngày quá số ngày của tháng về ngày cuối tháng.
      def clean(raw)
        out = defaults
        sun = raw.is_a?(Hash) && raw['sun'].is_a?(Hash) ? raw['sun'] : {}
        out['sun']['follow'] = sun['follow'] != false
        SUN.each { |key, range| out['sun'][key] = clamp(range, sun[key]) }
        out['sun']['day'] = [out['sun']['day'], DAYS[out['sun']['month'] - 1]].min
        out
      end

      def read(model)
        text = model.get_attribute(ModelIO::DICT, KEY)
        return defaults unless text.is_a?(String) && !text.empty?
        clean(JSON.parse(text))
      rescue JSON::ParserError
        defaults
      end

      # Ghi thiết lập (đã làm sạch) trong một thao tác; lỗi thì hủy thao tác và báo lên. Bằng mặc định thì xóa thuộc tính.
      def write(model, settings)
        data = clean(settings)
        model.start_operation('VGD Render: môi trường', true)
        begin
          if data == defaults
            model.delete_attribute(ModelIO::DICT, KEY)
          else
            model.set_attribute(ModelIO::DICT, KEY, JSON.generate(data))
          end
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        data
      end

      # Vị trí địa lý và giờ đổ bóng của SketchUp (Window > Model Info > Geo-location, cửa sổ Shadows). Chỉ đọc.
      # ShadowTime của SketchUp là giờ tại chỗ ghi dưới dạng UTC (chưa xác minh trên mọi phiên bản), nên lấy .utc.
      def geo(model)
        info = model.respond_to?(:shadow_info) ? model.shadow_info : nil
        return { 'lat' => 0.0, 'lon' => 0.0, 'tz' => 0.0, 'north' => 0.0, 'located' => false } if info.nil?
        city = info['City'].to_s
        country = info['Country'].to_s
        {
          'lat' => number(info['Latitude']), 'lon' => number(info['Longitude']), 'tz' => number(info['TZOffset']),
          'north' => number(info['NorthAngle']), 'city' => city, 'country' => country,
          'located' => model.respond_to?(:georeferenced?) ? model.georeferenced? : !city.empty?
        }
      end

      def sketchup_sun(model)
        info = model.respond_to?(:shadow_info) ? model.shadow_info : nil
        return nil if info.nil?
        time = info['ShadowTime']
        direction = info['SunDirection']
        return nil unless time.respond_to?(:utc) && direction.respond_to?(:to_a)
        t = time.utc
        { 'month' => t.month, 'day' => t.day, 'hour' => (t.hour + t.min / 60.0).round(4),
          'direction' => ModelExport.direction(direction).map { |v| v.to_f.round(6) } }
      end

      def payload(model)
        { 'settings' => read(model), 'geo' => geo(model), 'sketchup' => sketchup_sun(model) }
      end

      private

      def clamp(range, value)
        return range[3] unless value.is_a?(Numeric) && value.to_f.finite?
        v = [[value.to_f, range[0]].max, range[1]].min
        stepped = (((v - range[0]) / range[2]).round * range[2]).round(6) + range[0]
        range[2] == range[2].to_i && range.all? { |r| r == r.to_i } ? stepped.round : stepped
      end

      def number(value)
        value.is_a?(Numeric) && value.to_f.finite? ? value.to_f : 0.0
      end
    end
  end
end
