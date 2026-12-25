# encoding: UTF-8
require 'stringio'
require 'timeout'

module VGD
  module ClaudeChat
    # Chạy code của bot trong SketchUp. Code hỏng thì trả lỗi về cho bot và huỷ thao tác đang vẽ dở.
    module RubyRunner
      # Quá chừng này giây thì ngắt, để vòng lặp không dứt không làm SketchUp đứng mãi. Một lệnh API đang tính dở thì phải chờ nó xong
      SECONDS = 120

      # Theo dõi start_operation trong lúc chạy một đoạn code. Không dùng ModelObserver được:
      # từ SketchUp 2016 các sự kiện đó chỉ tới sau khi thao tác đã đóng.
      class Operation
        METHODS = %i[start_operation commit_operation abort_operation].freeze

        # mark: gọi ngay trước khi một thao tác đóng lại, để ghi dấu cho nút hoàn tác cả lượt
        def initialize(model, &mark)
          @model = model
          @mark = mark
          watch if model
        end

        # Code của bot quên bọc thao tác: bọc giúp, để Ctrl+Z một lần là hết và code hỏng thì huỷ được
        def wrap
          @model.start_operation('Claude Chat', true)
          @own = true
        end

        def before(name)
          @mark&.call if @open && name != :abort_operation
        end

        def change(name, args)
          @open = name == :start_operation
          @transparent = @open && args[3] == true
        end

        # Đóng thao tác còn mở, trả về lời nhắn cho bot
        def finish(failed)
          METHODS.each { |name| @model.singleton_class.send(:remove_method, name) } if @model
          # Code vừa đóng chính tab đó thì không còn gì để đóng hay huỷ
          return if !@open || Tab.multi? && !@model.valid?

          # Tài liệu SketchUp: không được huỷ thao tác nối tiếp, chỉ được đóng
          if failed && !@transparent
            @model.abort_operation
            return 'Đã huỷ thao tác dở, model trở lại như trước start_operation.'
          end
          before(:commit_operation)
          @model.commit_operation
          return if @own

          failed ? 'Thao tác nối tiếp không huỷ được, hình dở còn trong model, cần tự dọn.' : 'Thao tác chưa đóng, đã tự commit_operation.'
        end

        private

        def watch
          operation = self
          METHODS.each do |name|
            @model.define_singleton_method(name) do |*args|
              operation.before(name)
              super(*args).tap { operation.change(name, args) }
            end
          end
        end
      end

      # Trả về [chữ, có lỗi không]: phần in ra, rồi giá trị của biểu thức cuối
      def self.run(code, permit, wrap: false, &mark)
        printed = StringIO.new
        model = Sketchup.active_model
        operation = Operation.new(model, &mark)
        operation.wrap if wrap && model
        value, error = evaluate(code, printed, permit)
        # Code tự rescue lời chặn thì bot vẫn phải biết là chưa làm
        error ||= Guard.refused.join("\n") if Guard.refused.any?
        note = operation.finish(!error.nil?)
        output = printed.string.dup.force_encoding('UTF-8').chomp
        value = "=> #{value}" unless output.empty? || value.empty?
        [[output, error || value, note].reject { |part| part.to_s.empty? }.join("\n"), !error.nil?]
      end

      # Hàm và hằng số bot đặt ra nằm trong một chỗ riêng, dùng lại được trong cùng một tin nhắn, không lẫn vào SketchUp hay plugin khác
      def self.reset
        @place = Object.new
      end

      # Đoạn code hỏng nào cũng chỉ trả lỗi về cho bot, không làm tắt SketchUp
      def self.evaluate(code, printed, permit)
        console = $stdout
        $stdout = printed
        place = @place || reset
        value = Guard.run(permit) { Timeout.timeout(SECONDS) { place.instance_eval(code, Guard::SOURCE) } }
        [value.to_s, nil]
      rescue Guard::Refused => e
        ['', "#{e.message}\nPhần trước dòng này đã chạy. (#{Array(e.backtrace).grep(/\A#{Guard::SOURCE}/).first})"]
      rescue Timeout::Error
        ['', "Đã ngắt vì chạy quá #{SECONDS} giây. Chia nhỏ việc, hoặc xem lại vòng lặp có dứt không."]
      rescue Exception => e # rubocop:disable Lint/RescueException
        ['', "#{e.class}: #{e.message}\n#{Array(e.backtrace).first(4).join("\n")}"]
      ensure
        $stdout = console
      end

      private_class_method :evaluate
    end
  end
end
