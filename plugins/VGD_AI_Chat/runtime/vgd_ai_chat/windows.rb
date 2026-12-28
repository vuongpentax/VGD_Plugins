# encoding: UTF-8
require 'digest'

module VGD
  module AiChat
    # Các cửa sổ SketchUp đang mở trên máy này, cho Claude bên ngoài chọn theo tên file (outside.rb).
    # Mỗi cửa sổ ghi một tệp nhỏ: số tiến trình, cổng, file đang mở. Không có khoá trong đó.
    class Windows
      Window = Struct.new(:pid, :port, :path, :changed) do
        def name
          path.empty? ? 'model chưa lưu' : File.basename(path)
        end
      end

      def self.path(model)
        model ? model.path.to_s.tr('\\', '/') : ''
      end

      # Khoá riêng cho từng cửa sổ, tính từ khoá chính, để cửa sổ này không phải gửi khoá chính tới một cổng ghi trong tệp
      def self.key(secret, pid, port)
        hmac(secret, "cua so #{pid} #{port}")
      end

      # HMAC-SHA256 (RFC 2104), ra đúng như OpenSSL. Không dùng OpenSSL vì chỉ một phép tính này mà gói cài phải kèm thêm gần 3 MB
      def self.hmac(secret, words)
        secret = secret.b
        secret = Digest::SHA256.digest(secret) if secret.bytesize > 64
        pad = ->(byte) { secret.ljust(64, "\0".b).each_byte.map { |b| b ^ byte }.pack('C*') }
        Digest::SHA256.hexdigest(pad.call(0x5c) + Digest::SHA256.digest(pad.call(0x36) + words.b))
      end

      def show(port)
        now = mine(port).to_h.transform_keys(&:to_s)
        return if now == @shown

        FileUtils.mkdir_p(folder)
        Store.write_json(file(Process.pid), now)
        @shown = now
      end

      def hide
        FileUtils.rm_f(file(Process.pid)) if @shown
        @shown = nil
      end

      def mine(port = 0)
        model = Sketchup.active_model || nil
        Window.new(Process.pid, port, Windows.path(model), !model.nil? && model.modified?)
      end

      # Cửa sổ bị tắt ngang thì tệp còn sót, gặp là dọn
      def others
        return [] unless File.directory?(folder)

        Dir.children(folder, encoding: 'UTF-8').grep(/\A\d+\.json\z/).map(&:to_i).sort.map do |pid|
          next if pid == Process.pid
          next forget(pid) unless Store.running?(pid)

          read(pid)
        end.compact
      end

      def forget(pid)
        FileUtils.rm_f(file(pid))
        nil
      end

      # Đúng số cửa sổ, đúng đường dẫn hoặc đúng tên file; gần giống thì không nhận, để khỏi làm nhầm file
      def find(list, wanted)
        wanted = plain(wanted)
        exact = list.select { |w| w.pid.to_s == wanted || plain(w.path) == wanted }
        exact.any? ? exact : list.select { |w| [plain(w.name), plain(w.name).delete_suffix('.skp')].include?(wanted) }
      end

      private

      def folder
        File.join(Store.root, 'cua_so')
      end

      def file(pid)
        File.join(folder, "#{pid}.json")
      end

      def read(pid)
        data = JSON.parse(File.read(file(pid), encoding: 'UTF-8'))
        Window.new(pid, data['port'].to_i, data['path'].to_s, data['changed'] == true)
      rescue JSON::ParserError, SystemCallError
        # Cửa sổ kia đang ghi dở hoặc vừa đóng
        nil
      end

      # Tên tiếng Việt có thể viết bằng hai kiểu ghép dấu khác nhau mà nhìn như một
      def plain(text)
        text.to_s.strip.tr('\\', '/').unicode_normalize(:nfc).downcase
      end
    end
  end
end
