# encoding: UTF-8
require 'json'

# Thay cho phần của SketchUp mà mã khung chat gọi tới: timer, hộp thoại, hộp hỏi của Windows, tải tệp từ mạng.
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

  # Tải bằng curl.exe có sẵn trong Windows 10, 11. Chỉ dùng để xem bản quy chuẩn mới (standards_sync.rb)
  module Http
    GET = 'GET'
    Response = Struct.new(:status_code, :body)

    class Request
      attr_writer :headers

      def initialize(url, _method = GET)
        @url = url
        @headers = {}
      end

      def start(&done)
        raise ArgumentError, 'Địa chỉ lạ' unless @url =~ %r{\Ahttps://[\w.\-]+/[^\s"%]*\z}

        @file = File.join(VGD::AiChat::Store.run_dir, "tai_#{object_id}")
        head = @headers.map { |name, value| %(-H "#{name}: #{value}") }.join(' ')
        out = @file.tr('/', '\\')
        # Mã trả lời ghi ra tệp riêng, nội dung một tệp
        @process = VGD::AiChat::WinProcess.new(%(cmd.exe /d /s /c "curl.exe -sSL --max-time 60 --max-filesize 20000000 #{head} -o "#{out}" -w "%{http_code}" "#{@url}" > "#{out}.ma" 2> nul"), VGD::AiChat::Store.run_dir)
        @timer = UI.start_timer(0.2, true) { check(&done) }
        true
      end

      def cancel
        UI.stop_timer(@timer) if @timer
        @timer = nil
        @process&.stop
      end

      private

      def check
        return if @process.running?

        UI.stop_timer(@timer)
        @timer = nil
        status = File.file?("#{@file}.ma") ? File.read("#{@file}.ma").to_i : 0
        yield(self, Response.new(status, File.file?(@file) ? File.binread(@file) : ''))
      end
    end
  end
end

module UI
  Timer = Struct.new(:every, :at, :repeat, :run)

  class << self
    # log: nơi ghi lỗi của timer, để một lỗi không làm tắt cả khung chat
    attr_writer :log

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
      self.class.page.dialog = self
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
      self.class.page.push(script[/\Areceive\((.*)\)\z/m, 1]) if @visible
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
        { 24 => names, 48 => file, 88 => heading }.each { |at, buffer| info[at, 8] = [address(buffer)].pack('Q') }
        call('comdlg32', 'GetOpenFileNameW', info).zero? ? nil : text(file)
      end

      def pick_folder(title, _start)
        call('ole32', 'OleInitialize', 0)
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

      private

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
