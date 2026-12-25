# encoding: UTF-8

module VGD
  module ClaudeChat
    # Hỏi công cụ của hãng một câu ngoài lượt chat (hạn mức, danh sách model), không tốn token
    class Query
      TICK = 0.5
      TIMEOUT = 20

      # Khối nhận chữ công cụ in ra và công cụ đã chạy xong chưa; trả nil là chưa có câu trả lời.
      # on_done nhận câu trả lời, nil là không hỏi được
      def initialize(engine, args, input, on_done, &read)
        @on_done = on_done
        @read = read
        @output = File.join(Store.run_dir, "hoi_#{SecureRandom.hex(4)}.txt")
        File.write(@output, '')
        @started = Time.now
        @process = WinProcess.new(command(engine, args, input), Store.run_dir)
        @timer = UI.start_timer(TICK, true) { tick }
      end

      def stop
        @process&.stop
        finish
      end

      private

      # Codex đóng ngay khi hết đầu vào, chưa kịp trả lời; ping giữ đầu vào mở thêm vài giây, có số rồi thì dừng luôn
      def command(engine, args, input)
        program = "\"#{engine.program.tr('/', '\\')}\" #{args}"
        if input
          file = @output.sub(/txt\z/, 'jsonl')
          File.binwrite(file, input)
          program = "(type \"#{file.tr('/', '\\')}\" & ping -n #{TIMEOUT} 127.0.0.1 >nul) | #{program}"
        end
        %(cmd.exe /d /s /c "#{program} > "#{@output.tr('/', '\\')}" 2>&1")
      end

      def tick
        return if @process.nil?

        running = @process.running?
        found = @read.call(File.read(@output, encoding: 'UTF-8').scrub, !running)
        return if found.nil? && running && Time.now - @started < TIMEOUT

        @process.stop if running
        finish
        @on_done.call(found)
      end

      def finish
        UI.stop_timer(@timer) if @timer
        @timer = @process = nil
      end
    end
  end
end
