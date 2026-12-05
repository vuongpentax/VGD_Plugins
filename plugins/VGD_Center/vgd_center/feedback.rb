# encoding: UTF-8
require 'sketchup.rb'
require 'json'

module VGD
  module Center
    # Hòm thư góp ý / báo lỗi: kiểm tra dữ liệu người dùng nhập rồi gửi lên VGD Web (POST JSON).
    # Hợp đồng API (VGD Web phải nhận đúng định dạng này): xem shared/VGD_CENTER_ARCHITECTURE.md, mục "Hòm thư góp ý".
    module Feedback
      ENDPOINT = 'https://vgdtools.vercel.app/api/feedback'.freeze
      TYPES = %w[bug idea other].freeze
      MAX_TITLE = 120
      MAX_MESSAGE = 4000
      MAX_CONTACT = 120
      TIMEOUT = 15.0
      # Ảnh đính kèm: PNG hoặc JPEG, tối đa 3 ảnh, tổng 3 MB (mã hóa base64 thành khoảng 4 MB, dưới giới hạn 4,5 MB của Vercel).
      MAX_IMAGES = 3
      MAX_IMAGES_BYTES = 3 * 1024 * 1024
      IMAGE_TYPES = { 'png' => ['image/png', "\x89PNG".b], 'jpg' => ['image/jpeg', "\xFF\xD8\xFF".b],
                      'jpeg' => ['image/jpeg', "\xFF\xD8\xFF".b] }.freeze
      PLUGIN_ID_PATTERN = /\A[a-z][a-z0-9_]{1,39}\z/

      # Trả về [payload, lỗi]. Dữ liệu từ giao diện là dữ liệu không tin cậy: chỉ nhận đúng các trường đã khai báo.
      def self.build_payload(input, app, images = [])
        data = input.is_a?(Hash) ? input : {}
        type = data['type'].to_s
        title = data['title'].to_s.strip
        message = data['message'].to_s.strip
        contact = data['contact'].to_s.strip
        plugin = data['plugin'].to_s.strip
        return [nil, 'Loại góp ý không hợp lệ.'] unless TYPES.include?(type)
        return [nil, 'Hãy nhập tiêu đề.'] if title.empty?
        return [nil, "Tiêu đề tối đa #{MAX_TITLE} ký tự."] if title.length > MAX_TITLE
        return [nil, 'Hãy mô tả nội dung góp ý.'] if message.empty?
        return [nil, "Nội dung tối đa #{MAX_MESSAGE} ký tự."] if message.length > MAX_MESSAGE
        return [nil, "Thông tin liên hệ tối đa #{MAX_CONTACT} ký tự."] if contact.length > MAX_CONTACT
        return [nil, 'Plugin không hợp lệ.'] unless plugin.empty? || plugin.match?(PLUGIN_ID_PATTERN)

        payload = { 'type' => type, 'title' => title, 'message' => message, 'app' => app }
        payload['contact'] = contact unless contact.empty?
        payload['plugin'] = plugin unless plugin.empty?
        payload['images'] = images.map { |image| image.reject { |key, _| key == 'size' } } unless images.empty?
        [payload, nil]
      end

      # Đọc một ảnh người dùng chọn. Trả về [ảnh, lỗi].
      def self.read_image(path, current = [])
        path = path.to_s
        return [nil, 'Chỉ nhận ảnh PNG hoặc JPG.'] unless IMAGE_TYPES.key?(File.extname(path).delete('.').downcase)
        return [nil, "Tối đa #{MAX_IMAGES} ảnh."] if current.size >= MAX_IMAGES
        return [nil, 'Không đọc được file ảnh.'] unless File.file?(path)
        return [nil, 'Tổng dung lượng ảnh tối đa 3 MB.'] if current.sum { |image| image['size'] } + File.size(path) > MAX_IMAGES_BYTES

        image_from_bytes(File.binread(path), File.basename(path), current)
      rescue SystemCallError => error
        [nil, "Không đọc được file ảnh: #{error.message}"]
      end

      # Ảnh từ dữ liệu thô (file hoặc dán bằng Ctrl+V). Loại ảnh lấy theo đầu file, không tin đuôi hay loại do người gửi khai.
      def self.image_from_bytes(bytes, name, current = [])
        bytes = bytes.b
        return [nil, "Tối đa #{MAX_IMAGES} ảnh."] if current.size >= MAX_IMAGES
        return [nil, 'Ảnh rỗng.'] if bytes.empty?
        return [nil, 'Tổng dung lượng ảnh tối đa 3 MB.'] if current.sum { |image| image['size'] } + bytes.bytesize > MAX_IMAGES_BYTES

        type, = IMAGE_TYPES.values.find { |_mime, magic| bytes.start_with?(magic) }
        return [nil, 'File không phải ảnh PNG hoặc JPG hợp lệ.'] unless type

        [{ 'name' => name.to_s[0, 80], 'type' => type, 'size' => bytes.bytesize, 'data' => [bytes].pack('m0') }, nil]
      end

      # Gọi khối đúng một lần với [true, nil] hoặc [false, lý do].
      def self.submit(payload, &done)
        finished = false
        finish = lambda do |ok, reason|
          next if finished
          finished = true
          done.call(ok, reason)
        end
        request = Sketchup::Http::Request.new(ENDPOINT, Sketchup::Http::POST)
        request.headers = { 'Content-Type' => 'application/json' }
        request.body = JSON.generate(payload)
        started = request.start do |_request, response|
          status = response && response.status_code
          if status && status >= 200 && status < 300
            finish.call(true, nil)
          else
            finish.call(false, status ? "Máy chủ trả về mã #{status}." : 'Không kết nối được máy chủ.')
          end
        end
        return finish.call(false, 'Không kết nối được máy chủ.') unless started

        UI.start_timer(TIMEOUT, false) { finish.call(false, 'Hết thời gian chờ máy chủ.') }
      rescue StandardError => error
        finish.call(false, error.message)
      end
    end
  end
end
