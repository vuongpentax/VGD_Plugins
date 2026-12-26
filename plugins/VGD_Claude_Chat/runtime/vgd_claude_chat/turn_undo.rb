# encoding: UTF-8
require 'securerandom'

module VGD
  module ClaudeChat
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
        clear
      end

      # Đầu mỗi lượt chat
      def start(model)
        clear
        @model = model
        @id = SecureRandom.hex(4)
        @before = value
      end

      def clear
        @model = @done = nil
        @marks = @pending = 0
        # Thứ tự thao tác từ khi bot bắt đầu sửa: :bot hoặc :other; phần vừa Undo nằm ở @back
        @trail = []
        @back = []
        @waiting = false
      end

      # Gọi khi thao tác của bot sắp đóng
      def mark
        return unless @model

        @marks += 1
        @pending += 1
        @model.set_attribute(TABLE, @key, "#{@id}-#{@marks}")
      end

      # ---- SketchUp báo

      def committed
        return if @marks.zero?

        @back.clear
        @trail << (@pending.positive? ? :bot : :other)
        @pending -= 1 if @pending.positive?
      end

      def redone
        @trail << @back.pop if @back.any?
      end

      def undone
        @back << @trail.pop if @trail.any?
        return unless running?

        @waiting = false
        UI.start_timer(0, false) { step }
      end

      # ---- hỏi trạng thái

      # Số thao tác không phải của bot, xảy ra sau khi bot bắt đầu sửa
      def others
        @trail.count(:other)
      end

      def running?
        !@done.nil?
      end

      def ready?
        !running? && @marks.positive? && !@id.nil? && value.to_s.start_with?("#{@id}-")
      end

      # Phần bot làm trong lượt: :kept còn nguyên, :part bị lùi một phần, :gone bị lùi hết. nil: lượt đó không sửa gì
      def outcome
        return if @marks.zero? || !@model.valid?
        return :kept if value == "#{@id}-#{@marks}"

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

      def value
        @model.get_attribute(TABLE, @key) if @model&.valid?
      end

      def step
        return unless running?
        # Sketchup.undo lùi ở tab đang mở, nên đổi tab giữa chừng thì phải thôi
        return finish if value == @before || @count >= LIMIT || (Tab.multi? && !@model.equal?(Sketchup.active_model))

        @waiting = true
        @count += 1
        turn = @count
        # SketchUp không báo lại là đã hết bước để lùi
        UI.start_timer(WAIT, false) { finish if running? && @waiting && @count == turn }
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
