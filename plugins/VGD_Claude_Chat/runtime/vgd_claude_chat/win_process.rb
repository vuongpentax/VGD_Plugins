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

      def initialize(command, folder)
        startup = [104].pack('L').ljust(104, "\0")
        info = "\0".b * 24
        create = self.class.kernel('CreateProcessW', [PTR, PTR, PTR, PTR, INT, INT, PTR, PTR, PTR, PTR])
        ok = create.call(nil, self.class.wide(command), nil, nil, 0, CREATE_NO_WINDOW, nil,
                         self.class.wide(folder.tr('/', '\\')), startup, info)
        raise "Không chạy được chương trình (mã #{Fiddle.win32_last_error})" if ok.zero?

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

      # Dừng cả chương trình con
      def stop
        return unless running?

        WinProcess.new("taskkill /F /T /PID #{@pid}", Dir.pwd).close
        close
      end

      def close
        self.class.kernel('CloseHandle', [PTR]).call(@handle) if @handle
        @handle = nil
      end
    end
  end
end
