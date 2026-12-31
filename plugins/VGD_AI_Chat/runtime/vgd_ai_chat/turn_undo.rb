# encoding: UTF-8
require 'securerandom'

module VGD
  module AiChat
    # Hoàn tác mọi thứ bot sửa trong một lượt chat bằng một nút.
    # Mỗi thao tác của bot ghi một dấu vào model ngay trong chính thao tác đó, nên Undo thì dấu cũng lùi theo: lùi tới khi
    # dấu trở về như lúc đầu lượt là vừa đủ, không lố sang việc trước đó. Các thao tác xen giữa (người dùng sửa tay) được đếm riêng
    # để hỏi trước khi lùi, vì SketchUp chỉ lùi theo thứ tự, không bỏ riêng được thao tác nằm giữa.
    class TurnUndo
      TABLE = 'VGD_ClaudeChat_Luot'
      KEY = 'dau'
      OUTSIDE = 'dau_ngoai'
      # SketchUp giữ tối đa 100 bước Undo
      LIMIT = 100
      WAIT = 3

      # key: chỗ ghi dấu, để việc của Claude bên ngoài (outside.rb) không lẫn với lượt trong khung chat
      def initialize(key = KEY)
        @key = key
        # Bot tự lùi lần sửa gần nhất: nhớ xuyên qua các lượt, tới khi đổi model
        @own = OwnUndo.new { value }
        clear
      end

      # Đầu mỗi lượt chat
      def start(model)
        @own.reset(model) unless model.equal?(@own.model)
        clear_turn
        @model = model
        @id = SecureRandom.hex(4)
        @before = value
      end

      # Mở file khác, đóng tab: quên hết
      def clear
        @own.reset(nil)
        clear_turn
      end

      def clear_turn
        @model = @done = nil
        @marks = @pending = 0
        # Thứ tự thao tác từ khi bot bắt đầu sửa: :bot hoặc :other; phần vừa Undo nằm ở @back
        @trail = []
        @back = []
        @borrowed = nil
        @waiting = @borrowing = false
      end

      # Gọi khi thao tác của bot sắp đóng
      def mark
        return unless @model

        @marks += 1
        @pending += 1
        @model.set_attribute(TABLE, @key, "#{@id}-#{@marks}")
        @own.marked("#{@id}-#{@marks}")
      end

      # Nhờ plugin khác sửa model (megasu_tools.rb): thao tác của nó không mang dấu, nên phải có một dấu nằm sẵn ngay dưới. Trả về số thao tác nó đã làm
      def borrow
        @own.borrow(true)
        @borrowing = true
        @borrowed = 0
      end

      def give_back
        @own.borrow(false)
        @borrowing = false
        @borrowed
      end

      # Dấu ghi sẵn cho lần nhờ trước còn dùng được, khỏi ghi thêm một bước Undo trống
      def unused?
        !@borrowing && @borrowed == 0 && @own.unused? && value == "#{@id}-#{@marks}"
      end

      # ---- SketchUp báo

      def committed
        @own.committed
        return if @marks.zero?

        @back.clear
        borrowed = @borrowing && @pending.zero?
        @borrowed += 1 if borrowed
        @trail << (@pending.positive? ? :bot : borrowed ? :borrowed : :other)
        @pending -= 1 if @pending.positive?
      end

      def redone
        @own.redone
        @trail << @back.pop if @back.any?
      end

      def undone
        @back << @trail.pop if @trail.any?
        unless @done.nil?
          @waiting = false
          UI.start_timer(0, false) { step }
        end
        @own.undone
      end

      # ---- bot tự lùi (own_undo.rb)

      def begin_call(owner = nil)
        @own.begin_call(owner) if @model
      end

      def why_not(owner = nil)
        running? ? OwnUndo::STUCK : @own.why_not(owner)
      end

      # done nhận [lý do không xong hoặc nil, số bước đã lùi]
      def step_back(owner = nil, &done)
        return done.call(OwnUndo::STUCK, 0) if running?

        @own.run(owner) do |problem, count|
          settle
          done.call(problem, count)
        end
      end

      # ---- hỏi trạng thái

      # Số thao tác không phải của bot, xảy ra sau khi bot bắt đầu sửa
      def others
        @trail.count(:other)
      end

      def running?
        !@done.nil? || @own.running?
      end

      def ready?
        !running? && @marks.positive? && !@id.nil? && value.to_s.start_with?("#{@id}-")
      end

      # Phần bot làm trong lượt: :kept còn nguyên, :part bị lùi một phần, :gone bị lùi hết. nil: lượt đó không sửa gì
      def outcome
        return if @marks.zero? || !@model.valid?
        return :kept if value == "#{@id}-#{@marks}" && !@back.include?(:borrowed)

        ready? ? :part : :gone
      end

      # done nhận [số bước đã lùi, đã lùi hết chưa]
      def run(&done)
        return unless ready?

        @done = done
        @count = 0
        step
      end

      private

      # Bot vừa tự lùi: tính lại xem lượt này còn mấy dấu. Lùi quá đầu lượt thì đầu lượt là chỗ đang đứng
      def settle
        kept = value.to_s[/\A#{@id}-(\d+)\z/, 1]
        @back.delete(:borrowed)
        return @marks = kept.to_i if kept

        @before = value
        @marks = @pending = 0
        @trail.clear
        @back.clear
      end

      def value
        @model.get_attribute(TABLE, @key) if @model&.valid?
      end

      def step
        return if @done.nil?
        # Sketchup.undo lùi ở tab đang mở, nên đổi tab giữa chừng thì phải thôi
        return finish if value == @before || @count >= LIMIT || (Tab.multi? && !@model.equal?(Sketchup.active_model))

        @waiting = true
        @count += 1
        turn = @count
        # SketchUp không báo lại là đã hết bước để lùi
        UI.start_timer(WAIT, false) { finish if @done && @waiting && @count == turn }
        Sketchup.undo
      end

      def finish
        done = @done
        @done = nil
        done.call(@count, value == @before)
      end
    end
  end
end
