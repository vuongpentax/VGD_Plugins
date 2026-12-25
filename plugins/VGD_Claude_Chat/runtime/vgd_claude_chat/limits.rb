# encoding: UTF-8

module VGD
  module ClaudeChat
    # Hạn mức 5 giờ và hạn mức tuần của tài khoản, chỉ lấy số do chính công cụ của hãng báo.
    # Plugin không đọc khoá đăng nhập, không tự gọi máy chủ của hãng. Hãng không báo thì nói là chưa có số.
    class Limits
      TICK = 0.5
      TIMEOUT = 20
      # Tự hỏi lại sau mỗi lượt chat thì cách nhau ít nhất chừng này giây
      EVERY = 60
      TEXT = 1500

      def initialize(&on_change)
        @on_change = on_change
        @count = 0
      end

      # Số lấy được trong lúc chat. Mỗi khung: minutes (dài bao nhiêu phút), used (% đã dùng), resets (giờ mở lại, giây Unix)
      def keep(engine, windows)
        return if windows.to_a.empty?

        save(engine, 'windows' => windows.sort_by { |w| w['minutes'].to_i })
      end

      # Đăng nhập lại có thể là tài khoản khác, nên bỏ số cũ
      def forget(engine)
        Store.save_setting('limits', saved.reject { |id, _| id == engine.id })
        @on_change.call
      end

      def value(engine)
        (saved[engine.id] || {}).merge('name' => engine.label, 'can_read' => !engine.limits_args.nil?, 'busy' => busy?, 'failed' => @failed == engine.id)
      end

      def read_after_turn(engine)
        last = saved.dig(engine.id, 'at').to_i
        read(engine) if engine.limits_after_turn? && Time.now.to_i - last >= EVERY
      end

      # Hỏi công cụ của hãng, không tốn token
      def read(engine)
        return if busy? || engine.limits_args.nil? || engine.program.nil?

        @engine = engine
        @failed = nil
        @count += 1
        @output = File.join(Store.run_dir, "han_muc_#{@count}.txt")
        File.write(@output, '')
        @started = Time.now
        @process = WinProcess.new(command, Store.run_dir)
        @timer = UI.start_timer(TICK, true) { tick }
        @on_change.call
      rescue StandardError
        done(nil)
      end

      def shutdown
        @process&.stop
        finish
      end

      private

      def saved
        Store.settings['limits'].to_h
      end

      def save(engine, number)
        @failed = nil
        Store.save_setting('limits', saved.merge(engine.id => number.merge('at' => Time.now.to_i)))
        @on_change.call
      end

      def busy?
        !@process.nil?
      end

      # Codex đóng ngay khi hết đầu vào, chưa kịp trả lời; ping giữ đầu vào mở thêm vài giây, có số rồi thì dừng luôn
      def command
        program = "\"#{@engine.program.tr('/', '\\')}\" #{@engine.limits_args}"
        if @engine.limits_input
          input = @output.sub(/txt\z/, 'jsonl')
          File.binwrite(input, @engine.limits_input)
          program = "(type \"#{input.tr('/', '\\')}\" & ping -n #{TIMEOUT} 127.0.0.1 >nul) | #{program}"
        end
        %(cmd.exe /d /s /c "#{program} > "#{@output.tr('/', '\\')}" 2>&1")
      end

      def tick
        return if @process.nil?

        running = @process.running?
        output = File.read(@output, encoding: 'UTF-8').scrub
        found = @engine.limits_from(output, !running)
        return if found.nil? && running && Time.now - @started < TIMEOUT

        @process.stop if running
        done(found)
      end

      def done(found)
        engine = @engine
        finish
        return save(engine, found) if found

        @failed = engine.id
        @on_change.call
      end

      def finish
        UI.stop_timer(@timer) if @timer
        @timer = @process = nil
      end
    end
  end
end
