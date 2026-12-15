# encoding: UTF-8
require 'json'
require_relative 'model_io'
require_relative 'render_output'
require_relative 'render_look'

module VGD
  module Render
    # Hàng chờ render giữ lại khi đóng cửa sổ (từ 0.20.0-beta.33): lưu trong model (thuộc tính VGD_Render/queue, JSON).
    # Đọc từ model (có thể là model người khác gửi) nên làm sạch từng việc; nơi lưu còn được kiểm lại lúc chạy
    # (Dialog#queued_path_problem). Việc đang xuất dở lúc đóng thì mở lại thành "chờ" kèm ghi chú chưa xong.
    module RenderQueue
      KEY = 'queue'.freeze
      MAX_ITEMS = 50
      MAX_BYTES = 1_000_000 # JSON cả hàng chờ; vượt thì báo lỗi, không ghi
      MAX_SIDE = 16_384
      MAX_NOTE = 300
      STATUSES = %w[wait run done error cancelled].freeze
      UNFINISHED = 'Chưa xong: cửa sổ đóng khi đang xuất.'.freeze

      def self.read(model)
        text = model.get_attribute(ModelIO::DICT, KEY)
        return [] unless text.is_a?(String) && !text.empty?
        clean(JSON.parse(text)).each_with_index.map do |item, i|
          item['id'] = i + 1
          item['status'] == 'run' ? item.merge('status' => 'wait', 'note' => UNFINISHED) : item
        end
      rescue JSON::ParserError
        []
      end

      # Ghi (đã làm sạch) trong một thao tác "trong suốt" (gộp vào thao tác trước, không thêm bước Ctrl+Z riêng).
      def self.write(model, items)
        data = clean(items)
        text = JSON.generate(data)
        raise ArgumentError, 'Hàng chờ quá lớn để lưu vào model.' if text.bytesize > MAX_BYTES
        model.start_operation('VGD Render: hàng chờ render', true, false, true)
        begin
          data.empty? ? model.delete_attribute(ModelIO::DICT, KEY) : model.set_attribute(ModelIO::DICT, KEY, text)
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        data
      end

      def self.clean(items)
        return [] unless items.is_a?(Array)
        items.first(MAX_ITEMS).map { |item| clean_item(item) }.compact
      end

      def self.clean_item(item)
        return nil unless item.is_a?(Hash)
        spec = RenderOutput::KINDS[item['kind']]
        file = item['file']
        return nil unless spec && file.is_a?(String) && !file.empty? && File.absolute_path?(file)
        format = File.extname(file).delete('.').downcase
        width = item['width']
        height = item['height']
        return nil unless spec[:formats].include?(format) && side?(width) && side?(height)
        return nil unless item['settings'].is_a?(Hash) && camera?(item['view'])
        out = { 'id' => item['id'].is_a?(Integer) ? item['id'] : 0, 'kind' => item['kind'], 'file' => file,
                'name' => File.basename(file), 'format' => format, 'width' => width, 'height' => height,
                'settings' => item['settings'], 'view' => item['view'],
                'status' => STATUSES.include?(item['status']) ? item['status'] : 'wait',
                'note' => item['note'].is_a?(String) ? item['note'][0, MAX_NOTE] : '' }
        look = RenderLook.clean(item['look']) # thiết lập lúc thêm (Lưu riêng, từ 0.20.0-beta.51); sai thì bỏ phần này
        out['look'] = look if look
        return out unless item['kind'] == 'video'
        cams = item['cams']
        seconds = item['seconds']
        return nil unless cams.is_a?(Array) && cams.size >= 2 && cams.all? { |cam| camera?(cam) } && seconds.is_a?(Numeric) && seconds > 0
        out.merge('cams' => cams.map { |cam| clean_cam(cam) }, 'seconds' => seconds)
      end

      # Góc bay của video: giữ thiết lập của Scene đó khi hợp lệ, bỏ khi sai.
      def self.clean_cam(cam)
        look = RenderLook.clean(cam['look'])
        out = cam.reject { |key, _| key == 'look' }
        look ? out.merge('look' => look) : out
      end

      def self.side?(value)
        value.is_a?(Integer) && value.between?(1, MAX_SIDE)
      end

      def self.camera?(cam)
        cam.is_a?(Hash) && point?(cam['eye']) && point?(cam['target']) && cam['fov'].is_a?(Numeric) && cam['fov'] > 0
      end

      def self.point?(value)
        value.is_a?(Array) && value.size == 3 && value.all? { |v| v.is_a?(Numeric) }
      end
    end
  end
end
