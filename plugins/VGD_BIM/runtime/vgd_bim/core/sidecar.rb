require 'fileutils'

module VGD
  module BIM
    # Thư mục cạnh file SketchUp (bep.skp -> bep_VGD_BIM, chứa settings.json và ảnh <mã model>/<mã đối tượng>.png) có tên theo file.
    # Save As sang tên khác thì tên thư mục đổi theo, nhưng thư mục cũ ở lại: thư mục mới chỉ có settings.json do plugin ghi lại,
    # ảnh nằm ở thư mục cũ nên món mất ảnh. Ở đây mỗi model nhớ thư mục lần truy cập trước; thấy đường dẫn đổi (Save As) thì chép
    # những file còn thiếu từ thư mục cũ sang thư mục mới. Chỉ chép, không xóa gì ở thư mục cũ, không đè file đã có ở thư mục mới.
    # Gọi qua ModelSettings.folder nên mọi chỗ đọc / ghi ảnh và cài đặt đều đi qua đây, không phụ thuộc cửa sổ nào đang mở.
    module Sidecar
      # File tạm, bản sao lưu và ảnh xem trước của plugin: không chép.
      SKIP = /(?:\.tmp|\.bak)\z|\.tmp\.png\z|\A\.preview_/.freeze

      @known = {}.compare_by_identity # model -> thư mục lần truy cập trước (nil nếu file chưa lưu); Ruby 2.7 của SketchUp 2022 chưa có WeakMap#delete

      # dir: thư mục hiện tại của model (nil nếu chưa lưu). Trả về số file đã chép (0 nếu không có gì).
      def self.arrive(model, dir)
        previous = @known[model]
        @known[model] = dir
        return 0 if previous.nil? || dir.nil? || same_folder?(previous, dir)
        copied = copy_missing(previous, dir)
        notify if copied > 0
        copied
      rescue StandardError => error
        BIM.log("Sidecar: không chép được thư mục dữ liệu của file (#{error.class}: #{error.message}).")
        0
      end

      # Chép mọi file của source còn thiếu ở target (kể cả thư mục con), bỏ file tạm. Không xóa, không đè. Source không có thì không làm gì.
      def self.copy_missing(source, target)
        return 0 unless File.directory?(source)
        copied = 0
        Dir.glob(File.join(source, '**', '*'), File::FNM_DOTMATCH).sort.each do |path|
          next unless File.file?(path)
          next if File.basename(path).match?(SKIP)
          destination = File.join(target, path.sub(File.join(source, ''), ''))
          next if File.exist?(destination)
          FileUtils.mkdir_p(File.dirname(destination))
          FileUtils.cp(path, destination)
          copied += 1
        end
        copied
      end

      # Windows không phân biệt hoa thường: đổi bep.skp thành BEP.skp vẫn là cùng một thư mục.
      def self.same_folder?(a, b)
        File.expand_path(a).casecmp?(File.expand_path(b))
      end

      # Bảng khối lượng đang mở đọc lại để hiện ảnh vừa chép (hàm này do loader định nghĩa).
      def self.notify
        BIM.model_edited if BIM.respond_to?(:model_edited)
      rescue StandardError => error
        BIM.log("Sidecar: không báo được cho bảng: #{error.message}")
      end
    end
  end
end
