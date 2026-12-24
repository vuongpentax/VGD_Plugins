# encoding: UTF-8

module VGD
  module ClaudeChat
    # Cài công cụ và đăng nhập bằng nút bấm.
    # Plugin chỉ gọi bộ cài và lệnh đăng nhập chính thức; việc đăng nhập diễn ra trên trình duyệt,
    # ở trang của hãng. Plugin không đọc, không giữ mật khẩu hay khoá đăng nhập.
    class Setup
      TICK = 0.5

      # state: missing, installing, checking, logged_out, logging_in, ready
      attr_reader :engine, :state, :account, :error

      def initialize(engine, &on_change)
        @on_change = on_change
        reset(engine)
      end

      # Đổi sang công cụ khác thì kiểm tra lại từ đầu
      def use(engine)
        return if engine.id == @engine.id

        shutdown
        reset(engine)
        check
      end

      # Xem đã cài, đã đăng nhập chưa
      def check
        return if busy?
        return change('missing') unless @engine.program

        run('checking', "#{program} #{@engine.status_args}") do |output, code|
          @account = @engine.account(output)
          change(@engine.logged_in?(output, code) ? 'ready' : 'logged_out')
        end
      end

      def install
        return if busy?

        run('installing', @engine.install_command) do |output, _code|
          @engine.program ? check : change('missing', "Chưa cài được. #{first_lines(output)}")
        end
      end

      def login
        return if busy?
        return change('missing') unless @engine.program

        run('logging_in', "#{program} #{@engine.login_args}") { |_output, _code| check }
      end

      def cancel
        shutdown
        check
      end

      def shutdown
        @process&.stop
        finish
      end

      private

      def reset(engine)
        @engine = engine
        @account = @error = nil
        @state = engine.program ? 'checking' : 'missing'
      end

      def busy?
        !@process.nil?
      end

      def program
        %("#{@engine.program.tr('/', '\\')}")
      end

      # Mỗi lần chạy một file riêng, vì chương trình vừa bị dừng có thể còn giữ file cũ
      def new_output_file
        @run_count = @run_count.to_i + 1
        File.join(Store.run_dir, "setup_#{@run_count}.txt")
      end

      def run(state, command, &done)
        @output = new_output_file
        File.write(@output, '')
        @done = done
        @process = WinProcess.new(%(cmd.exe /d /s /c "#{command} > "#{@output.tr('/', '\\')}" 2>&1"), Store.root)
        @timer = UI.start_timer(TICK, true) { tick }
        change(state)
      rescue StandardError => e
        finish
        change(@engine.program ? 'logged_out' : 'missing', e.message)
      end

      def tick
        return if @process.nil? || @process.running?

        output = File.read(@output, encoding: 'UTF-8').scrub
        code = @process.exit_code
        done = @done
        finish
        done.call(output, code)
      end

      def finish
        UI.stop_timer(@timer) if @timer
        @timer = @process = @done = nil
      end

      def first_lines(output)
        output.lines.map(&:strip).reject(&:empty?).first(2).join(' ')[0, 300]
      end

      def change(state, error = nil)
        @state = state
        @error = error
        @on_change.call
      end
    end
  end
end
