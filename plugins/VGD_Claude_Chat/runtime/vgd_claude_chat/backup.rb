# encoding: UTF-8
require 'digest'
require 'fileutils'

module VGD
  module ClaudeChat
    # Chép một bản .skp trước khi bot sửa model. Bản chép nằm riêng trên máy, tên không trùng nhau.
    # Không ghi đè, không tự xoá bản nào: dọn là việc của người dùng, khung chat chỉ nhắc khi chiếm nhiều chỗ.
    module Backup
      # Bản gần nhất chưa quá chừng này giây thì khỏi chép lại
      EVERY = 600
      # Model nặng chép lâu thì giãn ra: khoảng cách ít nhất gấp chừng này lần thời gian chép
      SLOWNESS = 100
      BIG = 5 * 1024**3

      class << self
        # Trả về tên file vừa chép, :failed khi không chép được, nil khi chưa cần
        def before_change(model)
          return if model.nil? || model.entities.size.zero?

          key = model.path.to_s.empty? ? model.object_id : model.path
          @last ||= {}
          now = Time.now
          return if @last[key] && now - @last[key][0] < [EVERY, @last[key][1] * SLOWNESS].max

          file = new_name(folder(model.path), model.path, now)
          saved = model.save_copy(file) && File.file?(file)
          @last[key] = [Time.now, Time.now - now]
          saved ? file : :failed
        rescue StandardError
          :failed
        end

        def folder(model_path)
          name = model_path.to_s.empty? ? 'Model chưa lưu' : "#{base(model_path)}_#{Digest::MD5.hexdigest(model_path.downcase.tr('\\', '/'))[0, 6]}"
          File.join(Store.root, 'sao_luu', name)
        end

        def any?(model_path)
          Dir.exist?(folder(model_path)) && !Dir.empty?(folder(model_path))
        end

        # Tổng dung lượng, chỉ trả về khi đã nhiều và chưa nhắc trong phiên này
        def too_big
          return if @told

          total = Dir.glob(File.join(Store.root, 'sao_luu', '**', '*.skp')).sum { |f| File.size(f) }
          @told = total if total > BIG
        end

        private

        def base(path)
          File.basename(path.tr('\\', '/'), '.*')[0, 60].strip
        end

        def new_name(folder, path, time)
          FileUtils.mkdir_p(folder)
          start = File.join(folder, "#{path.to_s.empty? ? 'Model' : base(path)}_#{time.strftime('%y%m%d_%H%M%S')}")
          number = 1
          file = "#{start}.skp"
          file = "#{start}_#{number += 1}.skp" while File.exist?(file)
          file
        end
      end
    end
  end
end
