# encoding: UTF-8
require 'stringio'

module VGD
  module ClaudeChat
    # Chạy code của bot trong SketchUp. Code hỏng thì trả lỗi về cho bot và huỷ thao tác đang vẽ dở.
    module RubyRunner
      # Theo dõi start_operation trong lúc chạy một đoạn code. Không dùng ModelObserver được:
      # từ SketchUp 2016 các sự kiện đó chỉ tới sau khi thao tác đã đóng.
      class Operation
        METHODS = %i[start_operation commit_operation abort_operation].freeze

        def initialize(model)
          @model = model
          watch if model
        end

        def change(name, args)
          @open = name == :start_operation
          @transparent = @open && args[3] == true
        end

        # Đóng thao tác còn mở, trả về lời nhắn cho bot
        def finish(failed)
          METHODS.each { |name| @model.singleton_class.send(:remove_method, name) } if @model
          return unless @open

          # Tài liệu SketchUp: không được huỷ thao tác nối tiếp, chỉ được đóng
          if failed && !@transparent
            @model.abort_operation
            return 'Đã huỷ thao tác dở, model trở lại như trước start_operation.'
          end
          @model.commit_operation
          failed ? 'Thao tác nối tiếp không huỷ được, hình dở còn trong model, cần tự dọn.' : 'Thao tác chưa đóng, đã tự commit_operation.'
        end

        private

        def watch
          operation = self
          METHODS.each do |name|
            @model.define_singleton_method(name) do |*args|
              super(*args).tap { operation.change(name, args) }
            end
          end
        end
      end

      # Trả về [chữ, có lỗi không]: phần in ra, rồi giá trị của biểu thức cuối
      def self.run(code)
        printed = StringIO.new
        operation = Operation.new(Sketchup.active_model)
        value, error = evaluate(code, printed)
        note = operation.finish(!error.nil?)
        output = printed.string.dup.force_encoding('UTF-8').chomp
        value = "=> #{value}" unless output.empty? || value.empty?
        [[output, error || value, note].reject { |part| part.to_s.empty? }.join("\n"), !error.nil?]
      end

      # Đoạn code hỏng nào cũng chỉ trả lỗi về cho bot, không làm tắt SketchUp
      def self.evaluate(code, printed)
        console = $stdout
        $stdout = printed
        [eval(code, TOPLEVEL_BINDING.dup, 'claude_chat').to_s, nil] # rubocop:disable Security/Eval
      rescue Exception => e # rubocop:disable Lint/RescueException
        ['', "#{e.class}: #{e.message}\n#{Array(e.backtrace).first(4).join("\n")}"]
      ensure
        $stdout = console
      end

      private_class_method :evaluate
    end
  end
end
