# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Công cụ của Megasu cho bot, qua chương trình MCP đi kèm Megasu (%LOCALAPPDATA%\Megasu\mcp\megasu_mcp.exe). Chạy từ chính cửa sổ SketchUp này
    # (desk.rb), không khai thẳng cho hãng: nhờ vậy cả ba hãng dùng được, và cấp độ quyền, sao lưu, hoàn tác vẫn là của khung chat.
    # Megasu có gần hai chục công cụ, khai báo dài mà phải gửi kèm mọi tin nhắn, nên bot chỉ thấy hai: megasu (gọi) và megasu_doc (xem cách dùng).
    class MegasuTools < Links
      # Chỉ xem
      LOOKS = %w[get_model list_objects get_objects describe_types how_to_build search_library find_commands view measure_photo].freeze
      # Đổi phần đang chọn, không sửa model
      PICKS = %w[select_objects].freeze
      # Vẽ và sửa model
      EDITS = %w[build update_objects edit_objects delete_objects combine_objects].freeze
      COMMAND = 'run_command'.freeze
      # Chọn cửa sổ thì khung chat tự làm. Lùi thì dùng undo_last: Megasu báo model_changed cả khi không có bước nào để lùi, nên lùi theo nó là lùi lố
      WINDOW = 'sketchup_windows'.freeze
      HIDDEN = [WINDOW, 'undo'].freeze
      # Nghỉ chừng này giây thì tắt chương trình, để Megasu còn tự cập nhật được
      IDLE = 120
      DOC = 6_000

      # Chương trình MCP của Megasu: mỗi dòng một tin, cùng cách nói chuyện với phần nối AutoCAD
      class Program < Links::Cad
        FOLDER = 'Megasu'.freeze
        CUT = 'Phần nối Megasu vừa tắt giữa chừng nên chưa biết đã làm tới đâu. Gọi model_info xem lại model trước khi làm tiếp.'.freeze
        # Bản giao thức đã chạy thử được với Megasu 2.1.3
        PROTOCOL = '2024-11-05'.freeze

        def id; 'megasu'; end
        def label; 'Megasu'; end

        def problem
          'Megasu trên máy này chưa có phần nối MCP' unless File.file?(program)
        end

        def alive
          !@process.nil? && alive?
        end

        # Lời hướng dẫn chương trình gửi lúc bắt tay
        def welcome
          read if @process
          @answers.to_h[0].to_h['instructions'].to_s
        end

        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" > "#{file.tr('/', '\\')}" 2> nul"), Store.run_dir, true)
        end

        def program
          File.join(folder, 'mcp', 'megasu_mcp.exe')
        end
      end

      def initialize(program = Program.new)
        @program = program
        @waiting = []
        super([program])
      end

      # Megasu đang chạy trong cửa sổ này và có chương trình MCP
      def here?
        PluginCommands.loaded? && @program.problem.nil?
      end

      def busy?
        @busy == true
      end

      # Loại của một công cụ; :command thì xét theo mã lệnh, công cụ lạ của bản mới thì :unknown
      def kind(name)
        return :look if LOOKS.include?(name)
        return :pick if PICKS.include?(name)
        return :edit if EDITS.include?(name)

        name == COMMAND ? :command : :unknown
      end

      # Khối nhận lý do chưa dùng được, hoặc nil. Mở chương trình, lấy danh sách công cụ, chỉ cho nó đúng cửa sổ này
      def ready(&done)
        return done.call(nil) if @live && @program.alive

        @live = false
        ask(@program, 'tools/list', {}) do |result|
          @list = result['tools'].to_a.select { |tool| tool['name'].is_a?(String) && tool['inputSchema'].is_a?(Hash) }
          next done.call("Chưa dùng được công cụ Megasu: #{words(result)[0, 300]}") if @list.empty?

          choose_window do |problem|
            @live = problem.nil?
            done.call(problem)
          end
        end
      end

      def names
        @list.to_a.map { |tool| tool['name'] } - HIDDEN
      end

      def find(name)
        @list.to_a.find { |tool| tool['name'] == name } unless HIDDEN.include?(name)
      end

      # Khai báo đầy đủ của các công cụ được hỏi, viết gọn
      def doc(wanted)
        found = wanted.map { |name| find(name) }.compact
        return "Megasu có: #{names.join(', ')}.\n#{@program.welcome[0, DOC]}".strip if found.empty?

        found.map { |tool| "#{tool['name']}: #{tool['description']}\ntham_so: #{JSON.generate(slim(tool['inputSchema']))}" }.join("\n\n")
      end

      # Mã các lệnh mà lần gọi run_command này sẽ chạy; rỗng là không đọc ra được
      def commands(args)
        keys = find(COMMAND).to_h.dig('inputSchema', 'properties').to_h.keys
        key = (%w[command name id command_id key commands] & keys).first || find(COMMAND).to_h.dig('inputSchema', 'required').to_a.first
        Array(args[key]).map { |one| one.is_a?(Hash) ? (one['command'] || one['name'] || one['id']) : one }.map(&:to_s)
      end

      # Mỗi lúc một việc, việc sau đứng chờ. Khối nhận kết quả MCP
      def use(name, args, &done)
        return @waiting << [name, args, done] if @busy

        @busy = true
        ask(@program, 'tools/call', { 'name' => name, 'arguments' => args }) do |result|
          # Các thông báo thao tác của SketchUp có thể tới ngay sau câu trả lời
          UI.start_timer(0, false) do
            @busy = false
            rest_later
            done.call(result)
            use(*@waiting.first.first(2), &@waiting.shift.last) if @waiting.any? && !@busy
          end
        end
      end

      def shutdown
        @live = @busy = false
        @waiting.clear
        super
      end

      private

      def choose_window(&done)
        tool = @list.find { |one| one['name'] == WINDOW }
        return done.call(nil) unless tool

        key, about = tool['inputSchema']['properties'].to_h.find { |name, _| name =~ /pid|process/i }
        others = Windows.new.others.any?
        return done.call(others ? 'Đang mở nhiều cửa sổ SketchUp mà bản Megasu này không cho chọn cửa sổ theo số tiến trình. Nhờ người dùng đóng bớt, hoặc dùng công cụ khác.' : nil) unless key

        ask(@program, 'tools/call', { 'name' => WINDOW, 'arguments' => { key => about.to_h['type'] == 'string' ? Process.pid.to_s : Process.pid } }) do |result|
          done.call(result['isError'] == true ? "Megasu chưa nhận cửa sổ SketchUp này: #{words(result)[0, 300]}" : nil)
        end
      end

      def rest_later
        turn = (@uses = @uses.to_i + 1)
        UI.start_timer(IDLE, false) do
          next if turn != @uses || @busy

          @live = false
          @program.close
        end
      end

      # Bỏ phần khai báo không giúp gì cho bot
      def slim(schema)
        case schema
        when Hash then schema.reject { |key, value| %w[$schema title additionalProperties].include?(key) && !value.is_a?(Hash) }.map { |key, value| [key, slim(value)] }.to_h
        when Array then schema.map { |one| slim(one) }
        else schema
        end
      end

      def words(result)
        result['content'].to_a.map { |part| part['text'] }.compact.join(' ')
      end
    end
  end
end
