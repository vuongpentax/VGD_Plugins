# encoding: UTF-8
# Mở chương trình con ở máy không phải Windows, thay cho win_process.rb của khung chat. Chỉ dùng khi test.
module VGD
  module AiChat
    class WinProcess
      attr_reader :pid, :exit_code

      def initialize(command, folder, talk = false)
        inner = command[%r{\Acmd\.exe /d /s /c "(.*)"\z}m, 1] || command
        # Phần nối AutoCAD là chương trình Windows: bài test đưa lệnh khác
        inner = inner.sub(/"[^"]*VGD_AutoCAD_MCP\.exe" khung \S+/) { ENV.fetch('VGD_TEST_CAD') }
        inner = inner.tr('\\', '/').gsub(/(>|2>) nul\b/, '\1 /dev/null').sub('(type ', '(cat ').sub(/& ping .*?\)/, '; sleep 1)')
        from, @input = IO.pipe if talk
        @pid = Process.spawn('sh', '-c', "exec 3>&-; #{inner}", chdir: folder, in: talk ? from : '/dev/null', pgroup: true)
        from&.close
      end

      def running?
        return false unless @pid

        done, status = Process.wait2(@pid, Process::WNOHANG)
        return true unless done

        @exit_code = status.exitstatus
        @pid = nil
        false
      end

      def write(text)
        @input.write(text)
        @input.flush
      end

      def close_input
        @input&.close
        @input = nil
      end

      def stop
        Process.kill('KILL', -@pid) if running?
        running?
      rescue Errno::ESRCH
        nil
      end

      def close
        close_input
      end
    end
  end
end
