# encoding: UTF-8
require File.expand_path('../office/com.rb', __dir__)
require File.join(__dir__, 'bang_ma.rb')
require File.join(__dir__, 'net.rb')

module VGD
  module OfficeLink
    # Phần chung của Corel, Illustrator, Photoshop: tìm đúng bản đang mở, cất bản cũ, màu, chữ.
    # Không khoá vào một bản nào: tên chung (CorelDRAW.Application) trước, rồi tới tên có số bản (CorelDRAW.Application.25).
    class Drawing < Program
      OPEN = 'app_open'.freeze
      # File lớn hơn chừng này thì mỗi lượt không chép lại, kẻo đầy ổ đĩa
      BIG = 300 * 1024 * 1024
      # Mỗi file giữ mấy bản cất gần nhất
      COPIES = 5
      BUSY_WORDS = 'đang bận: có lệnh làm dở, đang gõ chữ, hoặc đang hiện một hộp thoại. Nhờ người dùng làm xong hoặc đóng hộp thoại đó rồi gọi lại.'.freeze

      def initialize
        super
        Com.busy_words = "#{label} #{BUSY_WORDS}"
      end

      private

      # Nối vào cửa sổ đang mở. start: chưa mở thì mở bản mới nhất
      def connect(start)
        found = nil
        ids.each do |id|
          found = Com.new(WIN32OLE.connect(id))
          break
        rescue WIN32OLERuntimeError => e
          raise No, Com.busy_words if e.message =~ Com::BUSY
        end
        return found if found

        # Có bản không tự ghi tên vào bảng chung của Windows: thấy nó đang chạy thì gọi thẳng, Windows đưa đúng cửa sổ đó
        exe = running
        raise No, "#{label} chưa mở. Dùng #{OPEN} để mở, hoặc nhờ người dùng mở #{label} rồi gọi lại." unless exe || start

        begin
          app = Com.new(WIN32OLE.new(id_of(exe) || ids.first))
        rescue WIN32OLERuntimeError => e
          raise No, "Không nối được với #{label}: #{e.message.lines.first.to_s.strip}. #{label} đang chạy bằng quyền quản trị (Run as administrator) thì nhờ người dùng mở lại bình thường."
        end
        show(app)
        app
      end

      def show(app)
        app.Visible = true
      rescue WIN32OLERuntimeError
        nil
      end

      # Tên COM có đăng ký trên máy, bản mới trước
      def ids
        @ids ||= begin
          numbered = self.class::NUMBERS.to_a.reverse.map { |n| "#{self.class::ID}.#{n}" }.select { |id| registry("#{id}\\CLSID") }
          [self.class::ID] + numbered
        end
      end

      # Tên COM của đúng chương trình đang chạy
      def id_of(exe)
        return unless exe

        ids.find do |id|
          clsid = registry("#{id}\\CLSID")
          clsid && registry("CLSID\\#{clsid}\\LocalServer32").to_s.tr('/', '\\').downcase.include?(exe.tr('/', '\\').downcase)
        end
      end

      def registry(path)
        require 'win32/registry'
        Win32::Registry::HKEY_CLASSES_ROOT.open(path) { |key| key.read('')[1].to_s }
      rescue LoadError, StandardError
        nil
      end

      # Đường dẫn chương trình đang chạy, nil là không chạy
      def running
        found = nil
        WIN32OLE.connect('winmgmts:').ExecQuery("select ExecutablePath from Win32_Process where Name='#{self.class::EXE}'").each { |one| found ||= one.ExecutablePath.to_s }
        found
      rescue WIN32OLERuntimeError, NoMethodError
        nil
      end

      def protected_view
        ''
      end

      def bare_words
        if @too_big
          "file lớn hơn #{BIG / 1024 / 1024} MB nên không chép bản cũ. Muốn lùi thì người dùng bấm Ctrl+Z"
        else
          'chưa cất được bản cũ, vì file chưa lưu lần nào. Muốn lùi thì người dùng bấm Ctrl+Z'
        end
      end

      # Chép file trên đĩa, không nhờ phần mềm: lệnh "lưu một bản" của Corel, Illustrator có bản làm cửa sổ nhảy qua file vừa chép.
      # Phần vừa sửa mà chưa lưu thì lùi bằng Ctrl+Z
      def copy(doc, target)
        path = full(doc).tr('\\', '/')
        return false unless saved?(doc) && File.file?(path)

        @too_big = File.size(path) > BIG
        return false if @too_big

        FileUtils.cp(path, target)
        prune(target)
        true
      end

      # Bỏ bớt bản cất cũ của cùng file này, chỉ trong chỗ cất và chỉ đúng tên do keep đặt
      def prune(target)
        kind = File.extname(target)
        name = File.basename(target, kind)[/\A(.+)_\d{6}_\d{6}(?:_\d+)?\z/, 1]
        return unless name

        same = Dir.children(File.dirname(target), encoding: 'UTF-8').select { |one| one =~ /\A#{Regexp.escape(name)}_\d{6}_\d{6}(?:_\d+)?#{Regexp.escape(kind)}\z/ }
        same.sort[0...-COPIES].each { |one| File.delete(File.join(File.dirname(target), one)) }
      rescue SystemCallError
        nil
      end

      def saved?(doc)
        !full(doc).empty?
      end

      # "#RRGGBB", "C,M,Y,K" (0 tới 100), hoặc none
      def paint(text)
        text = text.to_s.strip
        return if text.downcase == 'none'
        return [:rgb, $1.hex, $2.hex, $3.hex] if text =~ /\A#?(\h{2})(\h{2})(\h{2})\z/

        parts = text.split(/[,\s]+/)
        raise No, "màu viết kiểu #RRGGBB, hoặc C,M,Y,K từ 0 tới 100 (ví dụ 0,100,100,0), hoặc none; không phải #{text}." unless parts.size == 4 && parts.all? { |one| one =~ /\A\d+(?:\.\d+)?\z/ && one.to_f <= 100 }

        [:cmyk, *parts.map(&:to_f)]
      end

      def round(value)
        short = value.to_f.round(2)
        short == short.to_i ? short.to_i : short
      end

      def number(one, name, least = nil)
        value = one[name]
        raise No, "#{name} phải là số." unless value.is_a?(Numeric)
        raise No, "#{name} phải lớn hơn #{least}." if least && value <= least

        value.to_f
      end

      # Ảnh vừa xuất ra tệp tạm: [chữ base64, loại]
      def picture_of(kind = 'png')
        require 'tmpdir'
        path = File.join(Dir.tmpdir, "vgd_#{Process.pid}_#{Time.now.to_i}_#{rand(100_000)}.#{kind}").tr('\\', '/')
        yield path
        raise No, "#{label} không xuất được ảnh để xem." unless File.size?(path)

        [File.binread(path)].pack('m0')
      ensure
        File.delete(path) if path && File.exist?(path)
      end

      # Xuất ra tên tạm cùng thư mục, có tệp mới thật rồi mới thay tệp cũ
      def swapped(path)
        fresh = File.join(File.dirname(path), "vgd_tam_#{Process.pid}_#{rand(100_000)}#{File.extname(path)}")
        yield fresh
        there(fresh)
        File.rename(fresh, path)
      rescue SystemCallError
        raise No, "không ghi được #{path}: file đang mở ở phần mềm khác, hoặc thư mục không cho ghi. File cũ còn nguyên."
      ensure
        File.delete(fresh) if fresh && File.exist?(fresh)
      end

      def there(path)
        raise No, "#{label} không tạo được #{path}. Kiểm tra ổ đĩa còn chỗ, file có đang mở ở nơi khác không." unless File.size?(path)

        path
      end
    end
  end
end
