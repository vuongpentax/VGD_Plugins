# encoding: UTF-8
require 'json'
require 'digest'
require 'fileutils'
require 'securerandom'

module VGD
  module AiChat
    # Cài đặt và lịch sử chat, lưu trên máy của từng người. Không lưu mật khẩu hay khoá đăng nhập.
    module Store
      MAX_LOG = 200
      # Số đoạn chat cũ giữ lại cho mỗi file SketchUp
      MAX_OLD = 10

      # Plugin từng tên VGD Claude Chat. Máy đã có thư mục cũ thì dùng tiếp thư mục đó, nên không mất đoạn chat, quy tắc, đường nối nào
      FOLDERS = %w[VGD_AI_Chat VGD_Claude_Chat].freeze

      def self.root
        dirs = FOLDERS.map { |name| File.join(ENV['LOCALAPPDATA'].to_s.dup.force_encoding('UTF-8').tr('\\', '/'), name) }
        dir = dirs.find { |d| File.directory?(d) } || dirs.first
        FileUtils.mkdir_p(dir)
        dir
      end

      # Thư mục tạm riêng của cửa sổ SketchUp này
      def self.run_dir
        dir = File.join(root, "run_#{Process.pid}")
        FileUtils.mkdir_p(dir)
        dir
      end

      def self.remove_run_dir
        FileUtils.rm_rf(File.join(root, "run_#{Process.pid}"))
      end

      # Thư mục tạm sót lại khi SketchUp bị tắt ngang. Chỉ dọn khi tiến trình đó không còn chạy
      def self.remove_old_runs
        Dir.children(root).grep(/\Arun_\d+\z/).each do |name|
          FileUtils.rm_rf(File.join(root, name)) unless running?(name[/\d+/].to_i)
        end
      end

      def self.running?(pid)
        return windows_running?(pid) if Gem.win_platform?

        Process.kill(0, pid)
        true
      rescue Errno::ESRCH, Errno::EINVAL, RangeError
        false
      rescue SystemCallError
        true
      end

      # Process.kill(0) trên Windows vẫn báo còn chạy khi chương trình đã đóng mà nơi khác còn giữ mã của nó
      def self.windows_running?(pid)
        require 'fiddle'
        @kernel ||= Fiddle.dlopen('kernel32')
        call = ->(name, args, result, values) { Fiddle::Function.new(@kernel[name], args, result).call(*values) }
        int = Fiddle::TYPE_INT
        pointer = Fiddle::TYPE_VOIDP
        handle = call.call('OpenProcess', [int, int, int], pointer, [0x1000, 0, pid])
        # 5: có chạy nhưng không cho xem
        return Fiddle.win32_last_error == 5 if handle.to_i.zero?

        code = "\0".b * 4
        call.call('GetExitCodeProcess', [pointer, pointer], int, [handle, code])
        call.call('CloseHandle', [pointer], int, [handle])
        code.unpack1('L') == 259
      rescue RangeError
        false
      end
      private_class_method :windows_running?

      def self.settings
        read_json(File.join(root, 'settings.json')) || {}
      end

      def self.save_setting(key, value)
        write_json(File.join(root, 'settings.json'), settings.merge(key => value))
      end

      def self.load_chat(model_path)
        return new_chat if model_path.empty?

        file = chat_file(model_path)
        data = read_json(file) || new_chat
        remember(file, data)
        data
      end

      # Hai cửa sổ SketchUp mở cùng một file .skp thì cùng ghi một đoạn chat, nên trước khi ghi phải gộp phần cửa sổ kia vừa ghi
      def self.save_chat(model_path, data)
        return if model_path.empty?

        file = chat_file(model_path)
        merge(file, data) if stamp(file) != seen(file)[:stamp]
        data['log'] = data['log'].last(MAX_LOG)
        write_json(file, data)
        remember(file, data)
      end

      # Cùng một đoạn chat thì nối tin mới của mình vào sau tin của cửa sổ kia; khác đoạn thì cất đoạn kia vào danh sách cũ
      def self.merge(file, data)
        other = read_json(file)
        return if other.nil? || other['log'].to_a.empty? || other['log'] == data['log']

        if !data['id'].nil? && other['id'] == data['id']
          data['log'] = other['log'] + data['log'].drop(seen(file)[:count].to_i)
        else
          data['old'] = ([shelved(other)] + data['old'].to_a + other['old'].to_a).uniq.first(MAX_OLD)
        end
      end

      def self.seen(file)
        (@seen ||= {})[file] || {}
      end

      def self.remember(file, data)
        (@seen ||= {})[file] = { stamp: stamp(file), count: data['log'].size }
      end

      def self.stamp(file)
        Digest::MD5.file(file).hexdigest if File.file?(file)
      end

      def self.new_chat
        { 'id' => SecureRandom.hex(6), 'sessions' => {}, 'log' => [], 'old' => [] }
      end

      # Mở đoạn chat trống, cất đoạn đang có vào danh sách đoạn cũ
      def self.start_over(data)
        old = data['old'] || []
        old = [shelved(data)] + old unless data['log'].empty?
        new_chat.merge('old' => old.first(MAX_OLD))
      end

      def self.shelved(data)
        data.reject { |k, _| k == 'old' }.merge('at' => Time.now.strftime('%d/%m/%Y %H:%M'))
      end

      def self.chat_file(model_path)
        dir = File.join(root, 'chats')
        FileUtils.mkdir_p(dir)
        File.join(dir, "#{Digest::MD5.hexdigest(model_path.downcase.tr('\\', '/'))}.json")
      end

      def self.read_json(file)
        JSON.parse(File.read(file, encoding: 'UTF-8')) if File.file?(file)
      rescue JSON::ParserError
        # Giữ lại bản hỏng để còn cứu được, không ghi đè lên
        FileUtils.cp(file, "#{file}.hong")
        nil
      end

      # Ghi ra file tạm rồi mới thay, để mất điện giữa chừng không làm hỏng file đang có
      def self.write_json(file, data)
        draft = "#{file}.#{Process.pid}.tmp"
        File.write(draft, JSON.pretty_generate(data), encoding: 'UTF-8')
        File.rename(draft, file)
      rescue Errno::EACCES
        # Chương trình khác đang giữ file cũ thì ghi thẳng như trước
        File.write(file, JSON.pretty_generate(data), encoding: 'UTF-8')
        FileUtils.rm_f(draft)
      end
    end
  end
end
