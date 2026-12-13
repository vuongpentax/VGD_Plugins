# encoding: UTF-8
require 'json'
# Góc nhìn của chế độ Render (giai đoạn 1 kế hoạch VGD Render, như Views của D5):
# - Scene (trang) của SketchUp: chỉ đọc, mỗi Scene có lưu camera thành một góc nhìn bấm vào là nhảy tới.
# - Góc nhìn đã lưu trong Render: ghi vào thuộc tính model (mục VGD_Render, khóa render_views, chuỗi JSON) trong MỘT
#   thao tác (Ctrl+Z được), chỉ khi người dùng bấm lưu / đổi tên / xóa. Không tạo hay sửa Scene của SketchUp.
# Tọa độ góc nhìn đã lưu là tọa độ của khung render (mét, trục Y hướng lên), giống ModelExport.camera.
module VGD
  module Render
    module RenderViews
      extend self

      KEY = 'render_views'.freeze
      MAX_VIEWS = 200
      MAX_NAME = 60
      ID_PATTERN = /\A[A-Za-z0-9_-]{1,40}\z/.freeze
      FOV_RANGE = (1.0..179.0).freeze

      # Scene của SketchUp, theo thứ tự trong model. Scene không lưu vị trí camera thì camera nil (giao diện làm mờ).
      def pages(model)
        list = model.respond_to?(:pages) ? model.pages : nil
        return [] if list.nil?
        list.to_a.each_with_index.map do |page, index|
          camera = page.use_camera? ? ModelExport.camera_data(page.camera) : nil
          { 'id' => "su-#{index}", 'name' => page.name.to_s, 'camera' => camera }
        end
      end

      # Danh sách góc nhìn hợp lệ từ dữ liệu bất kỳ (giao diện gửi, hoặc đọc từ model). Mục sai bị bỏ, không đoán.
      def clean(raw)
        return [] unless raw.is_a?(Array)
        seen = {}
        raw.each_with_object([]) do |item, out|
          view = clean_view(item)
          next if view.nil? || seen[view['id']]
          seen[view['id']] = true
          out << view
          break out if out.size >= MAX_VIEWS
        end
      end

      def read(model)
        text = model.get_attribute(ModelIO::DICT, KEY)
        return [] unless text.is_a?(String) && !text.empty?
        clean(JSON.parse(text))
      rescue JSON::ParserError
        []
      end

      # Ghi cả danh sách (đã làm sạch) trong một thao tác; lỗi thì hủy thao tác và báo lên.
      def write(model, views)
        data = clean(views)
        model.start_operation('VGD Render: góc nhìn', true)
        begin
          if data.empty?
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

      def payload(model)
        { 'pages' => pages(model), 'saved' => read(model) }
      end

      private

      def clean_view(item)
        return nil unless item.is_a?(Hash)
        id = item['id'].to_s
        name = item['name'].to_s.strip
        eye = point(item['eye'])
        target = point(item['target'])
        fov = item['fov']
        return nil unless id.match?(ID_PATTERN) && !name.empty? && eye && target
        return nil unless fov.is_a?(Numeric) && fov.to_f.finite? && FOV_RANGE.cover?(fov.to_f)
        return nil if eye.zip(target).all? { |a, b| (a - b).abs < 1e-6 } # mắt trùng điểm nhìn: không có hướng
        { 'id' => id, 'name' => name[0, MAX_NAME], 'eye' => eye, 'target' => target,
          'fov' => fov.to_f.round(3), 'two_point' => item['two_point'] == true }
      end

      def point(value)
        return nil unless value.is_a?(Array) && value.size == 3
        return nil unless value.all? { |v| v.is_a?(Numeric) && v.to_f.finite? }
        value.map { |v| v.to_f.round(5) }
      end
    end
  end
end
