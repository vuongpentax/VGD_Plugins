# encoding: UTF-8
require 'json'

# Thay cho phần của SketchUp mà mã khung chat gọi tới: timer, hộp thoại, hộp hỏi của Windows.
# Chỉ có những hàm khung chat dùng. Khung chat không biết là mình đang chạy ngoài SketchUp.

MB_OKCANCEL = 1
IDOK = 1

module Sketchup
  class << self
    # Không có model SketchUp nào ở đây
    def active_model
      nil
    end

    def version
      '0'
    end

    def status_text=(_text); end
  end
end

module UI
  Timer = Struct.new(:every, :at, :repeat, :run)

  class << self
    # log: nơi ghi lỗi của timer, để một lỗi không làm tắt cả khung chat
    attr_writer :log

    def failed(error)
      @log&.call(error)
    end

    def start_timer(seconds, repeat = false, &block)
      @count = @count.to_i + 1
      timers[@count] = Timer.new(seconds, now + seconds, repeat, block)
      @count
    end

    def stop_timer(id)
      timers.delete(id)
    end

    # Chạy những timer đã tới giờ
    def run_timers
      timers.select { |_, timer| timer.at <= now }.each do |id, timer|
        next unless timers.key?(id)

        timer.repeat ? timer.at = now + timer.every : timers.delete(id)
        begin
          timer.run.call
        rescue StandardError => e
          @log&.call(e)
        end
      end
    end

    # Còn bao nhiêu giây tới timer gần nhất
    def next_timer
      soon = timers.values.map(&:at).min
      soon ? [soon - now, 0].max : 1
    end

    def messagebox(text, kind = 0)
      Windows.message(text.to_s, kind)
    end

    def openURL(address)
      Windows.open(address.to_s)
    end

    def openpanel(title, _folder = '', filter = '')
      Windows.pick_file(title, filter)
    end

    def select_directory(title: '', directory: '')
      Windows.pick_folder(title, directory)
    end

    def scale_factor
      1.0
    end

    private

    def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    def timers
      @timers ||= {}
    end
  end

  # Trang khung chat, do page.rb đưa ra cho trình duyệt trong 3ds Max hoặc cửa sổ riêng.
  # Đóng khung chỉ là giấu đi, phần chat vẫn chạy như trong SketchUp, nên trang luôn được coi là đang mở
  class HtmlDialog
    STYLE_DIALOG = 0

    class << self
      # page: nơi gửi tới trang. on_front: đưa khung ra trước mặt người dùng
      attr_accessor :page, :on_front

      # Dựng một đoạn chat chạy phía sau: trang vẫn ở đoạn đang hiện
      def behind
        @behind = true
        yield
      ensure
        @behind = false
      end

      def behind?
        @behind == true
      end
    end

    attr_reader :callbacks

    def initialize(**_options)
      @callbacks = {}
      @visible = false
    end

    def add_action_callback(name, &block)
      @callbacks[name] = block
    end

    def set_file(_file); end

    def show
      @visible = true
      self.class.page.dialog = self unless self.class.behind?
    end

    def visible?
      @visible
    end

    def bring_to_front
      self.class.on_front&.call
    end

    def set_on_closed(&block)
      @on_closed = block
    end

    def close
      @visible = false
      @on_closed&.call
    end

    # Khung chat chỉ gọi receive({...})
    def execute_script(script)
      self.class.page.push(script[/\Areceive\((.*)\)\z/m, 1]) if @visible && front?
    end

    # Nhiều đoạn chat, một trang: đoạn nào đang ở trước thì trang nói với đoạn đó
    def front?
      equal?(self.class.page.dialog)
    end

    def to_page
      self.class.page.dialog = self
    end
  end

  # Hộp thoại của Windows
  module Windows
    # MB_TASKMODAL | MB_SETFOREGROUND | MB_TOPMOST
    ON_TOP = 0x2000 | 0x10000 | 0x40000
    NAME = 'VGD AI Chat'

    class << self
      def message(text, kind)
        call('user32', 'MessageBoxW', 0, wide(text), wide(NAME), kind | ON_TOP)
      end

      def open(address)
        call('shell32', 'ShellExecuteW', 0, wide('open'), wide(address), 0, 0, 1)
      end

      # filter dạng của SketchUp: "Tên|*.a;*.b||"
      def pick_file(title, filter)
        names = wide("#{filter.to_s.split('|').reject(&:empty?).join("\0")}\0")
        file = "\0".b * 2 * 1024
        heading = wide(title)
        # OPENFILENAMEW trên Windows 64 bit: cỡ, bộ lọc, mục lọc đầu tiên, chỗ ghi tên tệp, tiêu đề,
        # OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR
        info = "\0".b * 152
        { 0 => 152, 44 => 1, 56 => 1024, 96 => 0x81808 }.each { |at, value| info[at, 4] = [value].pack('L') }
        info[8, 8] = [owner].pack('Q')
        { 24 => names, 48 => file, 88 => heading }.each { |at, buffer| info[at, 8] = [address(buffer)].pack('Q') }
        call('comdlg32', 'GetOpenFileNameW', info).zero? ? nil : text(file)
      end

      # Cửa sổ khung chat: hộp thoại mở ra thì nằm trên nó, vì bong bóng nổi trên mọi cửa sổ
      attr_writer :owner

      # Bảng của Explorer, có thanh địa chỉ để dán đường dẫn. Máy không mở được thì dùng bảng cây thư mục kiểu cũ
      def pick_folder(title, start)
        call('ole32', 'OleInitialize', 0)
        explorer_folder(title, start)
      rescue StandardError
        old_folder(title)
      end

      private

      def owner
        @owner.to_i
      end

      # IFileOpenDialog của Windows. Số là thứ tự hàm trong giao diện COM đó
      def explorer_folder(title, start)
        dialog = object('ole32', 'CoCreateInstance', guid('DC1C5A9C-E88A-4DDE-A5A1-60F82A20AEF7'), 0, 1, guid('D57C7288-D4AD-4768-BE02-9D969532D960'))
        options = "\0".b * 4
        ask(dialog, 10, options)
        # FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM | FOS_NOCHANGEDIR
        ask(dialog, 9, options.unpack1('L') | 0x20 | 0x40 | 0x8)
        ask(dialog, 17, wide(title))
        open_at(dialog, start)
        shown = ask(dialog, 3, owner, strict: false)
        # Người dùng bấm Huỷ
        return if shown & 0xFFFFFFFF == 0x800704C7
        raise "Hộp thoại lỗi #{shown}" unless shown.zero?

        chosen = pointer { |out| ask(dialog, 20, out) }
        # SIGDN_FILESYSPATH
        name = pointer { |out| ask(chosen, 5, 0x80058000 - 0x100000000, out) }
        path = Fiddle::Pointer.new(name)
        size = 0
        size += 2 until path[size, 2] == "\0\0".b
        path[0, size].force_encoding('UTF-16LE').encode('UTF-8')
      ensure
        call('ole32', 'CoTaskMemFree', name) if name
        [chosen, dialog].compact.each { |one| ask(one, 2, strict: false) }
      end

      def open_at(dialog, start)
        return if start.to_s.empty? || !File.directory?(start)

        item = object('shell32', 'SHCreateItemFromParsingName', wide(start.tr('/', '\\')), 0, guid('43826D1E-E718-42EE-BC55-A1E261C37BFE'))
        ask(dialog, 12, item)
      rescue RuntimeError
        nil
      ensure
        ask(item, 2, strict: false) if item
      end

      def guid(text)
        parts = text.split('-')
        [parts[0].hex, parts[1].hex, parts[2].hex].pack('LSS') + [parts[3] + parts[4]].pack('H*')
      end

      # Hàm của Windows trả một đối tượng COM ở tham số cuối
      def object(library, name, *args)
        pointer { |out| call(library, name, *args, out).zero? || raise("#{name} không chạy được") }
      end

      def pointer
        out = "\0".b * 8
        yield out
        out.unpack1('Q')
      end

      # Gọi hàm thứ number của một đối tượng COM. strict: lỗi thì dừng
      def ask(object, number, *args, strict: true)
        table = Fiddle::Pointer.new(object)[0, 8].unpack1('Q')
        code = Fiddle::Pointer.new(table + number * 8)[0, 8].unpack1('Q')
        types = args.map { |arg| arg.is_a?(String) ? Fiddle::TYPE_VOIDP : Fiddle::TYPE_LONG_LONG }
        result = Fiddle::Function.new(code, [Fiddle::TYPE_LONG_LONG, *types], Fiddle::TYPE_INT).call(object, *args)
        raise "Hàm #{number} trả #{result}" if strict && result.negative?

        result
      end

      def old_folder(title)
        name = "\0".b * 520
        heading = wide(title)
        # BROWSEINFOW: BIF_RETURNONLYFSDIRS | BIF_NEWDIALOGSTYLE
        info = [0, 0, address(name), address(heading), 0x41, 0, 0, 0].pack('QQQQLx4QQL').ljust(64, "\0")
        list = call('shell32', 'SHBrowseForFolderW', info, result: :pointer)
        return if list.to_i.zero?

        path = "\0".b * 2 * 1024
        found = call('shell32', 'SHGetPathFromIDListW', list.to_i, path)
        call('ole32', 'CoTaskMemFree', list.to_i)
        found.zero? ? nil : text(path)
      end

      def wide(text)
        "#{text}\0".encode('UTF-16LE').b
      end

      def text(buffer)
        buffer.dup.force_encoding('UTF-16LE').encode('UTF-8').split("\0").first.to_s
      end

      def address(buffer)
        Fiddle::Pointer[buffer].to_i
      end

      def call(library, name, *args, result: :int)
        require 'fiddle'
        types = args.map { |arg| arg.is_a?(String) ? Fiddle::TYPE_VOIDP : Fiddle::TYPE_LONG_LONG }
        # Số nguyên dài truyền được cho cả tham số 32 bit trên Windows 64 bit
        Fiddle::Function.new(Fiddle.dlopen(library)[name], types, result == :int ? Fiddle::TYPE_INT : Fiddle::TYPE_VOIDP).call(*args)
      end
    end
  end
end
