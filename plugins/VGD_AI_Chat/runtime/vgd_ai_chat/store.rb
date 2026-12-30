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

      # Tệp đang có bên khác giữ thì thử lại chừng này lần, cách nhau PAUSE giây
      TRIES = 6
      PAUSE = 0.04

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

      # Ảnh, tệp gửi kèm ở khung chat khác (3ds Max, AutoCAD) thì nằm trong thư mục tạm của khung đó
      def self.run_file(name)
        here = File.join(run_dir, name)
        return here if File.file?(here)

        there = Dir.children(root).grep(/\Arun_\d+\z/).map { |dir| File.join(root, dir, name) }.select { |file| File.file?(file) }
        there.size == 1 ? there.first : here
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
        return windows_running?(pid) if RUBY_PLATFORM.match?(/mingw|mswin/)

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
        model_path.empty? ? new_chat : load_file(chat_file(model_path))
      end

      def self.load_file(file)
        reload(file) || new_chat.tap { |data| remember(file, data, stamp(file), nil) }
      end

      # nil khi tệp không có, hoặc không đọc được. Lấy dấu của tệp trước rồi mới đọc: bên kia ghi chen vào giữa thì lần sau thấy là đã đổi, và đọc lại
      def self.reload(file)
        seen_looks, mark = looks(file), stamp(file)
        data = read_json(file)
        return unless data.is_a?(Hash)

        remember(file, data, mark, seen_looks)
        data
      end

      def self.save_chat(model_path, data)
        save_file(chat_file(model_path), data) unless model_path.empty?
      end

      # Hai cửa sổ cùng mở một đoạn chat thì cùng ghi một tệp, nên trước khi ghi phải gộp phần cửa sổ kia vừa ghi.
      # own: khung này đang trả lời, nên phiên với hãng lấy theo bên này
      def self.save_file(file, data, own: true)
        merge(file, data, own) if changed?(file)
        data['log'] = data['log'].last(MAX_LOG)
        mark = Digest::MD5.hexdigest(write_json(file, data))
        seen_looks = looks(file)
        # Bên kia vừa ghi đè ngay sau đó thì không nhận tệp này là của mình
        remember(file, data, mark, stamp(file) == mark ? seen_looks : nil)
      end

      # Những gì đi theo cuộc trò chuyện với hãng: bên nào trả lời sau cùng thì lấy của bên đó
      TALK = %w[sessions rules quy_chuan huong_dan noi totals usage app model thu_muc phieu nang luot kem bo_phieu].freeze

      # Cùng một đoạn chat thì nối tin mới của mình vào sau tin của cửa sổ kia; khác đoạn thì cất đoạn kia vào danh sách cũ
      def self.merge(file, data, own = true)
        other = read_json(file)
        return if other.nil? || other['log'].to_a.empty? || other['log'] == data['log']

        if !data['id'].nil? && other['id'] == data['id']
          data['log'] = other['log'] + data['log'].drop(seen(file)[:count].to_i)
          data.merge!(other.slice(*TALK)) unless own
        else
          data['old'] = ([shelved(other)] + data['old'].to_a + other['old'].to_a).uniq.first(MAX_OLD)
        end
      end

      # Cửa sổ khác vừa ghi tệp này từ lần mình đọc hoặc ghi gần nhất. Hỏi đều mỗi giây, nên xem giờ ghi trước rồi mới đọc cả tệp
      def self.changed?(file)
        now = looks(file)
        return false if now && now == seen(file)[:looks]

        stamp(file) != seen(file)[:stamp]
      end

      def self.looks(file)
        stat = File.stat(file)
        [stat.mtime.to_f, stat.size, stat.ino]
      rescue SystemCallError
        nil
      end

      def self.seen(file)
        (@seen ||= {})[file] || {}
      end

      def self.remember(file, data, mark, seen_looks)
        (@seen ||= {})[file] = { stamp: mark, count: data['log'].to_a.size, looks: seen_looks }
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

      def self.chats
        File.join(root, 'chats').tap { |dir| FileUtils.mkdir_p(dir) }
      end

      # Chữ của mọi đoạn chat trên máy. Đọc không được đoạn nào thì báo lỗi, để nơi dùng không dọn nhầm
      def self.every_chat
        Dir.glob('*.json*', base: chats).map { |name| File.read(File.join(chats, name), encoding: 'UTF-8').scrub }
      end

      def self.chat_file(model_path)
        File.join(chats, "#{Digest::MD5.hexdigest(model_path.downcase.tr('\\', '/'))}.json")
      end

      # Đoạn chat chưa gắn với file SketchUp nào: model chưa lưu, hoặc bắt đầu ở 3ds Max, AutoCAD
      LOOSE = 'doan_'
      MAX_LOOSE = 40

      def self.loose_file(id)
        File.join(chats, "#{LOOSE}#{id}.json")
      end

      def self.loose?(file)
        File.basename(file).start_with?(LOOSE)
      end

      # Đoạn chat đã theo file vừa lưu, tệp cũ chỉ còn chỉ đường cho bên đang mở nó
      def self.forward(from, to)
        write_json(from, 'chuyen' => File.basename(to))
      end

      def self.follow(file)
        next_name = peek(file).to_h['chuyen'].to_s
        next_name =~ /\A\w+\.json\z/ ? File.join(chats, next_name) : file
      end

      # Đoạn chat rời thì không ai dọn, nên chỉ giữ chừng này đoạn mới nhất
      def self.remove_old_loose
        Dir.children(chats).select { |name| name.start_with?(LOOSE) }.map { |name| File.join(chats, name) }
           .sort_by { |file| looks(file).to_a.first.to_f }.reverse.drop(MAX_LOOSE).each { |file| FileUtils.rm_f(file) }
      end

      # Đọc tệp mà bên khác có thể đang ghi dở: chưa đọc được thì thôi, lần sau đọc lại
      def self.peek(file)
        JSON.parse(File.read(file, encoding: 'UTF-8'))
      rescue JSON::ParserError, SystemCallError
        nil
      end

      # Khung chat khác có thể đang ghi đúng lúc này, nên đọc hỏng thì chờ một chút rồi đọc lại
      def self.read_json(file)
        tries = 0
        begin
          JSON.parse(File.read(file, encoding: 'UTF-8')) if File.file?(file)
        rescue JSON::ParserError, SystemCallError
          raise if (tries += 1) > TRIES

          sleep PAUSE
          retry
        end
      rescue JSON::ParserError
        # Giữ lại bản hỏng để còn cứu được, không ghi đè lên
        FileUtils.cp(file, "#{file}.hong")
        nil
      end

      # Ghi ra file tạm rồi mới thay, để mất điện giữa chừng không làm hỏng file đang có
      # Trả về đúng chữ đã ghi
      def self.write_json(file, data)
        draft = "#{file}.#{Process.pid}.tmp"
        text = JSON.pretty_generate(data)
        tries = 0
        begin
          File.binwrite(draft, text)
          # Bên kia đang đọc file cũ thì chưa thay được. Chờ hết các lần rồi mới ghi thẳng lên file, vì lúc ghi thẳng bên kia có thể đọc trúng nửa chừng
          tries < TRIES ? File.rename(draft, file) : File.binwrite(file, text)
        rescue Errno::EACCES
          raise if (tries += 1) > TRIES * 2

          sleep PAUSE
          retry
        ensure
          FileUtils.rm_f(draft)
        end
        text
      end
    end
  end
end
