# encoding: UTF-8
require 'fiddle'

module VGD
  module ClaudeChat
    # Chạy một chương trình dòng lệnh mà không hiện cửa sổ đen
    class WinProcess
      CREATE_NO_WINDOW = 0x08000000
      STILL_ACTIVE = 259
      PTR = Fiddle::TYPE_VOIDP
      INT = Fiddle::TYPE_INT

      def self.kernel(name, args)
        @dll ||= Fiddle.dlopen('kernel32')
        (@functions ||= {})[name] ||= Fiddle::Function.new(@dll[name], args, INT)
      end

      def self.wide(text)
        "#{text}\0".encode('UTF-16LE').b
      end

      attr_reader :pid, :exit_code

      # talk: giữ đầu vào để ghi dần bằng write, tới close_input
      def initialize(command, folder, talk = false)
        startup = [104].pack('L').ljust(104, "\0")
        from = open_input(startup) if talk
        info = "\0".b * 24
        create = self.class.kernel('CreateProcessW', [PTR, PTR, PTR, PTR, INT, INT, PTR, PTR, PTR, PTR])
        ok = create.call(nil, self.class.wide(command), nil, nil, talk ? 1 : 0, CREATE_NO_WINDOW, nil,
                         self.class.wide(folder.tr('/', '\\')), startup, info)
        failed = Fiddle.win32_last_error if ok.zero?
        shut(from) if from
        if failed
          close_input
          raise "Không chạy được chương trình (mã #{failed})"
        end

        @handle, thread, @pid = info.unpack('QQL')
        self.class.kernel('CloseHandle', [PTR]).call(thread)
      end

      def running?
        return false unless @handle

        code = "\0".b * 4
        self.class.kernel('GetExitCodeProcess', [PTR, PTR]).call(@handle, code)
        @exit_code = code.unpack1('L')
        return true if @exit_code == STILL_ACTIVE

        close
        false
      end

      def write(text)
        raise Errno::EPIPE unless @input

        ok = self.class.kernel('WriteFile', [PTR, PTR, INT, PTR, PTR]).call(@input, text.b, text.bytesize, "\0".b * 4, nil)
        raise Errno::EPIPE if ok.zero?
      end

      def close_input
        shut(@input) if @input
        @input = nil
      end

      # Dừng cả chương trình con
      def stop
        return unless running?

        WinProcess.new("taskkill /F /T /PID #{@pid}", Dir.pwd).close
        close
      end

      def close
        close_input
        shut(@handle) if @handle
        @handle = nil
      end

      private

      # Không dùng IO.pipe: ống của Ruby trên Windows là loại chồng lệnh, chương trình .NET đọc vài tin rồi đứng chờ mãi
      def open_input(startup)
        ends = "\0".b * 16
        # SECURITY_ATTRIBUTES: chương trình con được thừa hưởng. Ống chứa 1 MB để ghi khỏi phải chờ
        inherit = [24, 0, 0, 0, 1, 0].pack('LLLLLL')
        place = Fiddle::Pointer[ends]
        raise "Không mở được ống (mã #{Fiddle.win32_last_error})" if self.class.kernel('CreatePipe', [PTR, PTR, PTR, INT]).call(place, place + 8, inherit, 1 << 20).zero?

        from, @input = place[0, 16].unpack('QQ')
        # Đầu ghi chỉ mình giữ, để đóng là chương trình con biết hết
        self.class.kernel('SetHandleInformation', [PTR, INT, INT]).call(@input, 1, 0)
        startup[60, 4] = [0x100].pack('L')
        startup[80, 8] = [from].pack('Q')
        from
      end

      def shut(handle)
        self.class.kernel('CloseHandle', [PTR]).call(handle)
      end
    end
  end
end
