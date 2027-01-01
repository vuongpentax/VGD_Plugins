# encoding: UTF-8
# SketchUp giả, hộp thoại giả và chương trình của hãng giả, dùng chung cho test_chat.rb và test_outside.rb.
# Nạp luôn mã thật của plugin, trừ main.rb.
require File.join(__dir__, 'fake_model.rb')

module Geom
  Point3d = Struct.new(:x, :y, :z)
end

module Sketchup
  Model = FakeModel

  class << self
    attr_accessor :active_model, :status_text, :tabs

    # SketchUp 2027: nhiều file mở cùng lúc bằng tab
    def mdi?
      tabs == true
    end

    def open_file(_path)
      self.active_model = Model.new('C:/moi mo.skp')
    end

    def undo
      active_model.undo
    end

    def send_action(action)
      active_model.redo if action == 'editRedo:'
    end
  end
end

MB_OKCANCEL = 1
IDOK = 1

module UI
  class HtmlDialog
    STYLE_DIALOG = 0
    attr_reader :events, :callbacks

    def initialize(**_options)
      @events = []
      @callbacks = {}
    end

    def add_action_callback(name, &block)
      @callbacks[name] = block
    end

    def set_file(_file); end

    def show
      @visible = true
    end

    def visible?
      @visible == true
    end

    def bring_to_front; end

    def set_on_closed(&block)
      @on_closed = block
    end

    def close
      @visible = false
      @on_closed&.call
    end

    def execute_script(script)
      @events << JSON.parse(script[/\Areceive\((.*)\)\z/m, 1])
    end
  end

  class << self
    attr_reader :opened
    attr_accessor :answer, :asked, :late

    def openURL(address)
      (@opened ||= []) << address
    end

    def messagebox(text, *_)
      (@asked ||= []) << text
      @answer
    end

    # Timer lặp là nhịp của lượt chat; timer một lần thì chạy ngay, riêng timer canh giờ (vài giây) để dành cho test gọi
    def start_timer(seconds, repeat = false, &block)
      if repeat
        (@timers ||= {})[@count = @count.to_i + 1] = block
        return @count
      end
      return (@late ||= []) << block if seconds.positive?

      block.call
    end

    def stop_timer(timer)
      (@timers ||= {}).delete(timer)
    end

    def timer_count
      @timers.to_h.size
    end

    # Một nhịp của mọi timer đang chạy, nil khi không còn timer nào
    def timer
      -> { @timers.values.each(&:call) } if @timers.to_h.any?
    end
  end
end

%w[version store shared guides win_process mcp_server teach rules experience plugin_commands risk consent stash full_access gate guard ruby_runner pins pin_view pin_panel own_undo turn_undo changes backup query models meter limits solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot voice office dxf layout_book attachments sent_files places notes note_view tools skills engines windows relay links megasu_tools outside_server mcpb outside peer desk turn setup tab win_window bubble dock chat].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb")
end

module VGD
  module AiChat
    # Không có cửa sổ thật nên khung chat ở kiểu tự do; test_dock.rb thử phần áp vào mép
    module WinWindow
      def self.usable?
        false
      end
    end

    # Lớp thật, vì WinProcess dưới đây bị thay. Ngoài Windows thì làm bằng ống của Ruby
    if Gem.win_platform?
      eval(File.read(File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', 'win_process.rb'), encoding: 'UTF-8').sub('class WinProcess', 'class RealProcess'), TOPLEVEL_BINDING) # rubocop:disable Security/Eval
    else
      class RealProcess
        def initialize(command, folder, _talk = false)
          from, @input = IO.pipe
          @pid = Process.spawn(command, in: from, chdir: folder)
          from.close
        end

        def write(text)
          @input.write(text)
          @input.flush
        end

        def running?
          Process.wait(@pid, Process::WNOHANG).nil?
        rescue Errno::ECHILD
          false
        end

        def close
          @input.close
          Process.detach(@pid)
        end
      end
    end

    # Thay chương trình của hãng: mỗi lượt lấy một kịch bản là các dòng sự kiện, :wait là còn đang chạy
    class WinProcess
      class << self
        # code: mã thoát của lệnh chạy rồi thôi, không ghi gì ra file
        attr_accessor :scripts, :prompts, :commands, :limits, :code
      end

      attr_reader :exit_code

      def initialize(command, _folder)
        self.class.commands << command
        @exit_code = self.class.code.to_i
        # Lệnh chạy rồi thôi: một nhịp sau là xong
        return @lines = [:wait, nil] unless command =~ /[<>] "/

        input, @output = command.scan(/[<>] "([^"]+)"/).flatten.first(2).map { |f| f.tr('\\', '/') }
        if command.include?(' < ')
          self.class.prompts << File.read(input, encoding: 'UTF-8')
          @lines = self.class.scripts.shift
        else
          # Lệnh hỏi hạn mức không có tin nhắn đi kèm
          @output = input
          @lines = [:wait, self.class.limits]
        end
        step
      end

      def running?
        return false unless @lines

        @lines.shift if @lines.first == :wait
        return !(@lines = nil).nil? if @output.nil?

        step
        !@lines.nil?
      end

      def stop
        @lines = nil
      end

      private

      def step
        File.open(@output, 'ab') { |f| f.write("#{JSON.generate(@lines.shift)}\n") } until @lines.empty? || @lines.first == :wait
        @lines = nil if @lines.empty?
      end
    end
  end
end
