# encoding: UTF-8
require 'json'
require 'securerandom'

module VGD
  module ClaudeChat
    # Một lượt hỏi đáp: chạy công cụ đã chọn ngầm, đọc dần kết quả
    class Turn
      # on_event nhận từng sự kiện dạng chung (xem engines.rb)
      def initialize(engine, request, &on_event)
        @engine = engine
        @on_event = on_event
        @dir = request.dir
        # Lượt vừa bị dừng có thể còn giữ file cũ một lúc, nên mỗi lượt một bộ file riêng
        @name = "luot_#{SecureRandom.hex(4)}"
        remove_old_files
        @offset = 0
        @rest = ''.b
        line = "\"#{engine.program.tr('/', '\\')}\" #{engine.command(request)}"
        write('in.txt', engine.input(request))
        %w[out.jsonl err.txt].each { |f| write(f, '') }
        files = %w[in.txt out.jsonl err.txt].map { |f| path(f).tr('/', '\\') }
        shell = format('cmd.exe /d /s /c "%s < "%s" > "%s" 2> "%s""', line, *files)
        @process = with_environment(engine.environment(request)) { WinProcess.new(shell, engine.work_dir(request)) }
      end

      # Trả về true khi lượt đã xong
      def finished?
        running = @process.running?
        read_events
        !running
      end

      def stop
        @process.stop
      end

      def error_text
        File.read(path('err.txt'), encoding: 'UTF-8').scrub.strip
      end

      def remove_files
        remove_old_files
      end

      private

      def path(name)
        File.join(@dir, "#{@name}_#{name}")
      end

      def remove_old_files
        Dir.children(@dir).grep(/\Aluot_/).each do |name|
          begin
            File.delete(File.join(@dir, name))
          rescue SystemCallError
            next
          end
        end
      end

      def write(name, content)
        File.binwrite(path(name), content)
      end

      def with_environment(values)
        values.each { |name, value| ENV[name] = value }
        yield
      ensure
        values.each_key { |name| ENV.delete(name) }
      end

      def read_events
        data = File.binread(path('out.jsonl'), nil, @offset).to_s
        @offset += data.bytesize
        @rest << data
        while (cut = @rest.index("\n"))
          event = parse(@rest.slice!(0..cut).force_encoding('UTF-8').strip)
          @engine.translate(event).each { |e| @on_event.call(e) } if event.is_a?(Hash)
        end
      end

      def parse(line)
        JSON.parse(line)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
