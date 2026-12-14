# encoding: UTF-8
require 'json'
require 'tmpdir'
# Thiết lập vật liệu của chế độ Render (giai đoạn 2 kế hoạch VGD Render, như bảng Material của D5).
# - Mỗi vật liệu SketchUp có một khóa (key): persistent_id (không đổi khi đổi tên vật liệu), không có thì theo tên.
# - Thiết lập (mẫu + thông số, xem anim/render_materials.js) ghi vào thuộc tính model (mục VGD_Render, khóa
#   render_materials, chuỗi JSON {khóa: thiết lập}) trong MỘT thao tác (Ctrl+Z được), chỉ khi người dùng sửa trên bảng.
#   Không sửa vật liệu SketchUp, nên không làm LiveSync đọc lại hình (trừ write_back, khi người dùng bấm Ghi vào vật liệu SketchUp).
# - Ảnh PBR (từ 0.20.0-beta.8) là data URL người dùng chọn (giao diện đã thu nhỏ), mỗi ảnh một thuộc tính ở mục
#   VGD_RenderImages (khóa = id ảnh), ghi cùng thao tác với thiết lập; ảnh không còn vật liệu nào dùng thì xóa luôn.
# Giới hạn ở đây phải khớp anim/render_materials.js (dev/render_material_cases.json là bộ dữ liệu chung cho hai test).
module VGD
  module Render
    module RenderMaterials
      extend self

      KEY = 'render_materials'.freeze
      KEY_PATTERN = /\A[A-Za-z0-9:_-]{1,80}\z/.freeze
      COLOR_PATTERN = /\A#[0-9a-f]{6}\z/.freeze
      MAX_MATERIALS = 2000
      IMAGE_DICT = 'VGD_RenderImages'.freeze
      IMAGE_ID = /\Ai[a-z0-9]{1,24}\z/.freeze
      IMAGE_PATTERN = %r{\Adata:image/(png|jpeg);base64,[A-Za-z0-9+/=]+\z}.freeze
      IMAGE_MAX_BYTES = 16_000_000 # mỗi ảnh (giao diện thu về cạnh dài 2048 px; JPEG thường 1 đến 3 MB, PNG có nền trong lớn hơn)
      MAX_IMAGES = 300
      MAP_SLOTS = %w[color normal roughness metalness ao emissive opacity].freeze
      # Thông số chung của mọi mẫu: khoảng và mặc định (khớp COMMON của render_materials.js). Chỉ lưu khi khác mặc định.
      COMMON = {
        'uvScale' => [0.01..100.0, 1.0], 'uvRotate' => [-180.0..180.0, 0.0], 'uvOffsetX' => [-10.0..10.0, 0.0],
        'uvOffsetY' => [-10.0..10.0, 0.0], 'boxSize' => [10.0..100_000.0, 1000.0], 'normalScale' => [0.0..5.0, 1.0]
      }.freeze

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
      # Thông số chung và ảnh chỉ giữ khi đúng và khác mặc định.
      def clean(raw)
        return nil unless raw.is_a?(Hash) && TEMPLATES.key?(raw['template'])
        defaults = TEMPLATES[raw['template']]
        out = { 'template' => raw['template'] }
        defaults.each do |name, fallback|
          value = raw.key?(name) ? clean_field(name, raw[name]) : :bad
          out[name] = value == :bad ? fallback : value
        end
        COMMON.each do |name, (range, fallback)|
          value = raw[name]
          next unless value.is_a?(Numeric) && value.to_f.finite? && range.cover?(value.to_f)
          value = value.to_f.round(3)
          out[name] = value unless value == fallback
        end
        maps = clean_maps(raw['maps'])
        out['maps'] = maps if maps
        out['normalDx'] = true if raw['normalDx'] == true && maps && maps['normal']
        out
      end

      def clean_maps(raw)
        return nil unless raw.is_a?(Hash)
        maps = MAP_SLOTS.each_with_object({}) do |slot, out|
          out[slot] = raw[slot] if raw[slot].is_a?(String) && raw[slot].match?(IMAGE_ID)
        end
        maps.empty? ? nil : maps
      end

      # Id các ảnh bảng thiết lập đang dùng (không trùng, theo thứ tự).
      def image_ids(map)
        map.values.flat_map { |settings| (settings['maps'] || {}).values }.uniq.sort
      end

      # Ảnh đã lưu: {id => data URL} của các id hỏi (id sai hoặc không có thì bỏ).
      def images(model, ids)
        Array(ids).each_with_object({}) do |id, out|
          next unless id.is_a?(String) && id.match?(IMAGE_ID)
          url = model.get_attribute(IMAGE_DICT, id)
          out[id] = url if url.is_a?(String) && url.match?(IMAGE_PATTERN)
        end
      end

      def valid_image?(url)
        url.is_a?(String) && url.bytesize <= IMAGE_MAX_BYTES && url.match?(IMAGE_PATTERN)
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
      # và báo lên. new_images: {id => data URL} ảnh mới mà thiết lập dùng. Ảnh không còn vật liệu nào dùng bị xóa cùng
      # thao tác (Ctrl+Z trả lại). Trả về bảng thiết lập sau khi ghi.
      def write(model, key, settings, new_images = {})
        plan = prepare(model, key, settings, new_images)
        model.start_operation('VGD Render: vật liệu', true)
        begin
          store(model, plan)
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        plan[:map]
      end

      TRANSFORM = %w[uvScale uvRotate uvOffsetX uvOffsetY boxSize].freeze
      MM_PER_INCH = 25.4

      # Ghi màu và ảnh màu của thiết lập Render vào CHÍNH vật liệu SketchUp (từ 0.20.0-beta.9, theo yêu cầu): ảnh màu
      # thành texture (cỡ ô = cỡ texture cũ hoặc Cỡ ô chiếu hộp, nhân Cỡ ảnh), màu đặt thì thành màu vật liệu. Thiết lập
      # Render bỏ màu, ảnh màu và trải ảnh đã ghi (nay theo SketchUp, không nhân đôi). Một thao tác: Ctrl+Z trả lại cả
      # vật liệu SketchUp và thiết lập. Trả về [bảng thiết lập, vật liệu SketchUp, lời báo].
      def write_back(model, key)
        raise ArgumentError, 'Khóa vật liệu không hợp lệ.' unless key.is_a?(String) && key.match?(KEY_PATTERN)
        settings = read(model)[key]
        raise ArgumentError, 'Vật liệu này chưa chỉnh trong Render.' unless settings
        material = model.materials.to_a.find { |m| key(m) == key }
        raise ArgumentError, 'Không tìm thấy vật liệu SketchUp (đã xóa?).' unless material
        color = settings['color']
        image_id = (settings['maps'] || {})['color']
        raise ArgumentError, 'Chưa có màu hay ảnh màu để ghi (màu đang Theo SketchUp).' if color.nil? && image_id.nil?
        url = image_id && model.get_attribute(IMAGE_DICT, image_id)
        raise ArgumentError, 'Thiếu ảnh màu trong model, hãy chọn lại ảnh.' if image_id && !valid_image?(url)
        rest = settings.merge('maps' => (settings['maps'] || {}).reject { |slot, _| slot == 'color' })
        rest['color'] = nil if rest.key?('color')
        rest.delete('maps') if rest['maps'].empty?
        notes = []
        if url
          notes << 'xoay và dời ảnh không ghi được vào SketchUp (đã bỏ)' if %w[uvRotate uvOffsetX uvOffsetY].any? { |f| settings.key?(f) }
          TRANSFORM.each { |f| rest.delete(f) }
          tile = (material.texture ? material.texture.width.to_f * MM_PER_INCH : settings.fetch('boxSize', COMMON['boxSize'][1])) *
                 settings.fetch('uvScale', 1.0)
        end
        plan = prepare(model, key, rest, {})
        path = url && temp_image(url)
        model.start_operation('VGD Render: ghi vào vật liệu SketchUp', true)
        begin
          apply_texture(material, path, tile) if path
          material.color = Sketchup::Color.new(*color[1..-1].scan(/../).map { |h| h.to_i(16) }) if color
          store(model, plan)
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        ensure
          File.delete(path) if path && File.exist?(path)
        end
        [plan[:map], material, notes]
      end

      # Danh sách vật liệu của model (theo tên) và bảng thiết lập, gửi cho bảng Vật liệu.
      def payload(model)
        list = model.materials.to_a.map do |material|
          color = material.color
          { 'key' => key(material), 'name' => material.display_name.to_s,
            'color' => format('#%02x%02x%02x', color.red, color.green, color.blue),
            'alpha' => material.alpha.to_f, 'texture' => !material.texture.nil? }
        end
        settings = read(model)
        dict = model.attribute_dictionary(IMAGE_DICT)
        stored = dict ? dict.keys : [] # chỉ tên ảnh, không đọc dữ liệu ảnh (gửi kèm mỗi lần LiveSync)
        { 'materials' => list.sort_by { |m| m['name'].downcase }, 'settings' => settings,
          'images' => image_ids(settings) & stored }
      end

      private

      # Kiểm tra trước khi mở thao tác: bảng sau khi ghi, ảnh đang dùng, ảnh đã có trong model.
      def prepare(model, key, settings, new_images)
        raise ArgumentError, 'Khóa vật liệu không hợp lệ.' unless key.is_a?(String) && key.match?(KEY_PATTERN)
        new_images ||= {}
        unless new_images.is_a?(Hash) && new_images.all? { |id, url| id.is_a?(String) && id.match?(IMAGE_ID) && valid_image?(url) }
          raise ArgumentError, 'Ảnh không hợp lệ (chỉ nhận PNG, JPEG dưới 16 MB).'
        end
        before = read(model)
        map = before.dup
        if settings.nil?
          map.delete(key)
        else
          value = clean(settings)
          raise ArgumentError, 'Thiết lập vật liệu không hợp lệ.' if value.nil?
          map.delete(key)
          raise ArgumentError, "Đã đủ #{MAX_MATERIALS} vật liệu có thiết lập." if map.size >= MAX_MATERIALS
          map[key] = value
        end
        used = image_ids(map)
        stored = images(model, used)
        missing = used.reject { |id| stored.key?(id) || new_images.key?(id) }
        raise ArgumentError, "Thiếu #{missing.size} ảnh của vật liệu, hãy chọn lại ảnh." unless missing.empty?
        raise ArgumentError, "Đã đủ #{MAX_IMAGES} ảnh vật liệu trong model." if used.size > MAX_IMAGES
        { before: before, map: map, used: used, stored: stored, new_images: new_images }
      end

      # Ghi (trong thao tác đang mở): bảng thiết lập, ảnh mới đang dùng; xóa ảnh không còn ai dùng.
      def store(model, plan)
        if plan[:map].empty?
          model.delete_attribute(ModelIO::DICT, KEY)
        else
          model.set_attribute(ModelIO::DICT, KEY, JSON.generate(plan[:map]))
        end
        plan[:new_images].each { |id, url| model.set_attribute(IMAGE_DICT, id, url) if plan[:used].include?(id) && !plan[:stored].key?(id) }
        (image_ids(plan[:before]) - plan[:used]).each { |id| model.delete_attribute(IMAGE_DICT, id) }
      end

      def temp_image(url)
        ext = url.start_with?('data:image/png') ? '.png' : '.jpg'
        path = File.join(Dir.tmpdir, "vgd_render_writeback_#{Process.pid}_#{rand(1_000_000)}#{ext}")
        File.binwrite(path, url.split(',', 2)[1].unpack1('m'))
        path
      end

      # Texture từ file, cỡ ô tile mm theo chiều ngang, chiều dọc giữ tỉ lệ ảnh.
      def apply_texture(material, path, tile)
        material.texture = path
        texture = material.texture
        raise ArgumentError, 'SketchUp không nhận ảnh màu.' unless texture
        width = tile / MM_PER_INCH
        height = texture.image_width.to_i > 0 ? width * texture.image_height.to_f / texture.image_width : width
        texture.size = [width, height]
      end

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
