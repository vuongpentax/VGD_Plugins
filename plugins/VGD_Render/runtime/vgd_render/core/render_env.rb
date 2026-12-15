# encoding: UTF-8
require 'json'
# Môi trường của chế độ Render (giai đoạn 3 kế hoạch VGD Render, như Environment của D5): mặt trời theo ngày, giờ và
# vị trí địa lý của model; bầu trời dựng sẵn hoặc ảnh HDRI, sương mù (từ 0.20.0-beta.13). Thiết lập ghi vào thuộc tính
# model (mục VGD_Render, khóa render_env, chuỗi JSON) trong MỘT thao tác (Ctrl+Z được), chỉ khi người dùng chỉnh. Ảnh
# HDRI đang dùng lưu ở mục VGD_RenderEnvImages (khóa = mã ảnh, data URL), chỉ giữ ảnh đang dùng. Không sửa Shadows
# hay Geo-location của SketchUp (chỉ đọc).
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
      SKY_MODES = %w[studio clear sunset overcast hdri].freeze
      SKY = { 'rotation' => [0, 360, 1, 0], 'strength' => [0, 3, 0.05, 1] }.freeze
      FOG = { 'distance' => [5, 5000, 5, 300] }.freeze
      # Hậu kỳ (từ 0.20.0-beta.16): che khuất môi trường (AO), tỏa sáng (bloom).
      AO = { 'intensity' => [0, 1, 0.05, 0.8], 'radius' => [0.05, 2, 0.05, 0.5] }.freeze
      BLOOM = { 'strength' => [0, 3, 0.05, 0.3], 'threshold' => [0, 2, 0.05, 0.85], 'radius' => [0, 1, 0.05, 0.4] }.freeze
      # Phản chiếu màn hình (SSR) và khử răng cưa cao (SMAA, chỉ bật / tắt), từ 0.20.0-beta.17.
      SSR = { 'opacity' => [0, 1, 0.05, 0.5], 'distance' => [0.5, 50, 0.5, 10], 'thickness' => [0.005, 0.5, 0.005, 0.02] }.freeze
      # Ánh sáng hắt trong phòng (từ 0.20.0-beta.39, chỉ mức Cao), mặc định bật.
      BOUNCE = { 'strength' => [0, 2, 0.05, 1] }.freeze
      # Độ sâu trường ảnh và tối viền, từ 0.20.0-beta.18.
      DOF = { 'focus' => [0.2, 200, 0.1, 5], 'blur' => [0, 1, 0.05, 0.3] }.freeze
      VIGNETTE = { 'darkness' => [0, 1.5, 0.05, 0.6], 'offset' => [0.5, 2, 0.05, 1] }.freeze
      # Tự phơi sáng (chỉ bật / tắt), lóa ống kính, lệch màu viền, từ 0.20.0-beta.54 (mặc định tắt).
      FLARE = { 'strength' => [0, 2, 0.05, 1] }.freeze
      CHROMA = { 'strength' => [0, 10, 0.1, 2.5] }.freeze
      # Chỉnh màu (từ 0.20.0-beta.19, theo D5 2.9 từ 0.20.0-beta.53): mặc định là không đổi, không có công tắc. kelvin: cân
      # bằng trắng (6500 K giữ nguyên). Model cũ lưu 'temperature' (-1..1): đổi sang kelvin như JS (legacy_kelvin).
      GRADE = { 'contrast' => [-1, 1, 0.05, 0], 'saturation' => [-1, 1, 0.05, 0], 'highlights' => [-1, 1, 0.05, 0], 'shadows' => [-1, 1, 0.05, 0],
                'kelvin' => [2000, 12000, 50, 6500], 'tint' => [-1, 1, 0.05, 0], 'sharpen' => [0, 1, 0.05, 0] }.freeze
      LEGACY_TEMPERATURE = [-1, 1, 0.05, 0].freeze
      DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
      IMAGE_DICT = 'VGD_RenderEnvImages'.freeze
      IMAGE_ID = /\Ai[a-z0-9]{1,24}\z/.freeze
      # Ảnh HDR (Radiance) dạng data URL; dữ liệu bắt đầu bằng "#?R" (base64 "Iz9").
      HDR_PATTERN = %r{\Adata:image/vnd\.radiance;base64,Iz9[A-Za-z0-9+/=]*\z}.freeze
      HDR_MAX_BYTES = 40_000_000

      def defaults
        {
          'sun' => { 'follow' => true }.merge(SUN.transform_values { |range| range[3] }),
          'sky' => { 'mode' => 'studio', 'hdri' => nil, 'hdriName' => '' }.merge(SKY.transform_values { |range| range[3] }).merge('background' => true),
          'fog' => { 'on' => false, 'distance' => FOG['distance'][3] },
          'ao' => { 'on' => false }.merge(AO.transform_values { |range| range[3] }),
          'bloom' => { 'on' => false }.merge(BLOOM.transform_values { |range| range[3] }),
          'ssr' => { 'on' => false }.merge(SSR.transform_values { |range| range[3] }),
          'smaa' => { 'on' => false },
          'bounce' => { 'on' => true, 'strength' => BOUNCE['strength'][3] },
          'dof' => { 'on' => false }.merge(DOF.transform_values { |range| range[3] }),
          'vignette' => { 'on' => false }.merge(VIGNETTE.transform_values { |range| range[3] }),
          'grade' => GRADE.transform_values { |range| range[3] },
          'autoexp' => { 'on' => false },
          'flare' => { 'on' => false, 'strength' => FLARE['strength'][3] },
          'chroma' => { 'on' => false, 'strength' => CHROMA['strength'][3] }
        }
      end

      # Thiết lập hợp lệ từ dữ liệu bất kỳ: giá trị sai về mặc định, ngày quá số ngày của tháng về ngày cuối tháng.
      def clean(raw)
        out = defaults
        sun = part(raw, 'sun')
        out['sun']['follow'] = sun['follow'] != false
        SUN.each { |key, range| out['sun'][key] = clamp(range, sun[key]) }
        out['sun']['day'] = [out['sun']['day'], DAYS[out['sun']['month'] - 1]].min
        sky = part(raw, 'sky')
        hdri = sky['hdri'].is_a?(String) && sky['hdri'].match?(IMAGE_ID) ? sky['hdri'] : nil
        out['sky']['hdri'] = hdri
        out['sky']['hdriName'] = hdri && sky['hdriName'].is_a?(String) ? sky['hdriName'][0, 80] : ''
        out['sky']['mode'] = SKY_MODES.include?(sky['mode']) && (sky['mode'] != 'hdri' || hdri) ? sky['mode'] : 'studio'
        SKY.each { |key, range| out['sky'][key] = clamp(range, sky[key]) }
        out['sky']['background'] = sky['background'] != false
        fog = part(raw, 'fog')
        out['fog']['on'] = fog['on'] == true
        out['fog']['distance'] = clamp(FOG['distance'], fog['distance'])
        ao = part(raw, 'ao')
        out['ao']['on'] = ao['on'] == true
        AO.each { |key, range| out['ao'][key] = clamp(range, ao[key]) }
        bloom = part(raw, 'bloom')
        out['bloom']['on'] = bloom['on'] == true
        BLOOM.each { |key, range| out['bloom'][key] = clamp(range, bloom[key]) }
        ssr = part(raw, 'ssr')
        out['ssr']['on'] = ssr['on'] == true
        SSR.each { |key, range| out['ssr'][key] = clamp(range, ssr[key]) }
        out['smaa']['on'] = part(raw, 'smaa')['on'] == true
        bounce = part(raw, 'bounce')
        out['bounce']['on'] = bounce['on'] != false
        out['bounce']['strength'] = clamp(BOUNCE['strength'], bounce['strength'])
        { 'dof' => DOF, 'vignette' => VIGNETTE }.each do |group, ranges|
          values = part(raw, group)
          out[group]['on'] = values['on'] == true
          ranges.each { |key, range| out[group][key] = clamp(range, values[key]) }
        end
        out['autoexp']['on'] = part(raw, 'autoexp')['on'] == true
        { 'flare' => FLARE, 'chroma' => CHROMA }.each do |group, ranges|
          values = part(raw, group)
          out[group]['on'] = values['on'] == true
          out[group]['strength'] = clamp(ranges['strength'], values['strength'])
        end
        grade = part(raw, 'grade')
        GRADE.each { |key, range| out['grade'][key] = clamp(range, grade[key]) }
        old = grade['temperature']
        if !grade['kelvin'].is_a?(Numeric) && old.is_a?(Numeric) && old.to_f.finite?
          out['grade']['kelvin'] = clamp(GRADE['kelvin'], legacy_kelvin(clamp(LEGACY_TEMPERATURE, old)))
        end
        out
      end

      # Màu của nhiệt độ màu K (chưa làm tròn), như kelvinRgb trong anim/render_env.js.
      def kelvin_rgb(kelvin)
        t = kelvin / 100.0
        r = t <= 66 ? 255.0 : 329.698727446 * ((t - 60)**-0.1332047592)
        g = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * ((t - 60)**-0.0755148492)
        b = if t >= 66 then 255.0
            elsif t <= 19 then 0.0
            else 138.5177312231 * Math.log(t - 10) - 305.0447927307
            end
        [r, g, b].map { |v| v.clamp(1.0, 255.0) }
      end

      # Độ K có cùng tỉ lệ đỏ / xanh dương với "Nhiệt độ màu" cũ, chia đôi giống hệt legacyKelvin của JS (chỉ cần R / B
      # của cân bằng trắng, Tint 0; chia theo độ sáng không đổi tỉ lệ nên bỏ).
      def legacy_kelvin(temperature)
        target = (1 + 0.12 * temperature) / (1 - 0.12 * temperature)
        ref = kelvin_rgb(6500)
        lo = GRADE['kelvin'][0].to_f
        hi = GRADE['kelvin'][1].to_f
        40.times do
          mid = (lo + hi) / 2
          cur = kelvin_rgb(mid)
          (ref[0] / cur[0]) / (ref[2] / cur[2]) < target ? lo = mid : hi = mid
        end
        (lo + hi) / 2
      end

      # Ảnh HDRI đã lưu (data URL) theo mã, nil nếu không có / sai khuôn.
      def hdri(model, id)
        return nil unless id.is_a?(String) && id.match?(IMAGE_ID)
        url = model.get_attribute(IMAGE_DICT, id)
        hdr_url?(url) ? url : nil
      end

      def hdr_url?(url)
        url.is_a?(String) && url.bytesize <= HDR_MAX_BYTES && url.match?(HDR_PATTERN)
      end

      def read(model)
        text = model.get_attribute(ModelIO::DICT, KEY)
        return defaults unless text.is_a?(String) && !text.empty?
        clean(JSON.parse(text))
      rescue JSON::ParserError
        defaults
      end

      # Ghi thiết lập (đã làm sạch) trong một thao tác; lỗi thì hủy thao tác và báo lên. Bằng mặc định thì xóa thuộc tính.
      # uploads {mã => data URL}: ảnh HDRI mới gửi lên; ảnh đang dùng phải có trong uploads hoặc đã có trong model.
      # Ảnh HDRI không còn dùng bị xóa trong cùng thao tác, trừ mã trong keep (ảnh mà thiết lập theo Scene còn dùng,
      # RenderLook.hdri_ids, từ 0.20.0-beta.51).
      def write(model, settings, uploads = {}, keep = [])
        data = clean(settings)
        id = data['sky']['hdri']
        fresh = id && uploads[id]
        raise ArgumentError, 'Ảnh HDRI không hợp lệ (cần file .hdr).' if fresh && !hdr_url?(fresh)
        raise ArgumentError, 'Thiếu ảnh HDRI, hãy chọn lại ảnh.' if id && !fresh && !hdri(model, id)
        model.start_operation('VGD Render: môi trường', true)
        begin
          if data == defaults
            model.delete_attribute(ModelIO::DICT, KEY)
          else
            model.set_attribute(ModelIO::DICT, KEY, JSON.generate(data))
          end
          model.set_attribute(IMAGE_DICT, id, fresh) if fresh
          dict = model.attribute_dictionary(IMAGE_DICT)
          (dict ? dict.keys : []).each { |key| model.delete_attribute(IMAGE_DICT, key) unless key == id || keep.include?(key) }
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

      def part(raw, key)
        raw.is_a?(Hash) && raw[key].is_a?(Hash) ? raw[key] : {}
      end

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
