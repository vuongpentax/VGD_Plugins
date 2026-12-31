# encoding: UTF-8

module VGD
  module AiChat
    # Bot tự hoàn tác lần sửa gần nhất của chính nó (một lần gọi công cụ), qua cả các lượt chat trước.
    # SketchUp chỉ lùi theo thứ tự và không cho biết bước trên cùng là của ai, nên chỉ làm khi chứng minh được:
    # mọi thao tác từ đầu lần sửa đó tới giờ đều có dấu của nó. Lùi từng bước, sau mỗi bước soát lại dấu;
    # lỡ lùi trúng việc của người khác thì làm lại bước đó ngay rồi dừng.
    class OwnUndo
      LIMIT = 100
      WAIT = 3
      NOTHING = 'Chưa có lần sửa nào của mình để hoàn tác.'
      OTHERS = 'Sau lần sửa đó đã có thao tác của người dùng hoặc plugin khác, nên không tự lùi được. Nói người dùng biết; họ có thể tự bấm Ctrl+Z hoặc nút hoàn tác, hoặc mình sửa lại cho đúng bằng một lần sửa mới.'
      USER_UNDID = 'Người dùng vừa tự lùi hoặc làm lại. Xem lại model trước, đừng lùi thêm.'
      TOO_LONG = "Lần sửa đó nhiều hơn #{LIMIT} bước nên SketchUp không lùi hết được. Nhờ người dùng mở bản sao lưu."
      STUCK = 'SketchUp không báo đã lùi. Xem lại model trước khi làm tiếp.'
      WRONG = 'Bước vừa lùi không phải của mình nên đã làm lại bước đó. Không lùi nữa, xem lại model.'

      # Khối đọc dấu đang có trong model; model là model đang canh
      def initialize(&read)
        @read = read
        reset(nil)
      end

      attr_reader :model

      def reset(model)
        @model = model
        # Mỗi thao tác từ lần sửa đầu tiên: số lần gọi của bot, hoặc :other
        @trail = []
        @call = 0
        @pending = 0
        @facts = {}
        @touched = @borrowing = false
        @done = nil
      end

      def running?
        !@done.nil?
      end

      # Trước mỗi lần sửa. owner: phiên nào gọi, để chương trình này không lùi việc của chương trình kia
      def begin_call(owner = nil)
        @call += 1
        @facts[@call] = { owner: owner, before: @read.call }
        @facts.shift while @facts.size > LIMIT
      end

      # Từ đây tới lúc thôi, thao tác nào xong cũng là do plugin khác làm theo lời bot (megasu_tools.rb): không có dấu, nhưng nằm ngay trên một dấu của bot
      def borrow(on)
        @borrowing = on
        (@facts[@call] ||= { before: nil })[:borrowed] ||= 0 if on
      end

      # Lần gọi trước đã ghi dấu mà plugin kia rốt cuộc không sửa gì, và từ đó chưa có gì khác
      def unused?
        !@touched && @pending.zero? && @facts.dig(@call, :borrowed) == 0 && @trail.last == @call
      end

      # Thao tác của bot sắp đóng, value là dấu vừa ghi
      def marked(value)
        @pending += 1
        (@facts[@call] ||= { before: nil })[:after] = value
      end

      def committed
        @touched = false
        return if @trail.empty? && @pending.zero?

        borrowed = @borrowing && @pending.zero?
        @facts[@call][:borrowed] += 1 if borrowed
        @trail << (@pending.positive? || borrowed ? @call : :other)
        @trail.shift while @trail.size > LIMIT
        @pending -= 1 if @pending.positive?
      end

      def redone
        @touched = true
        @trail << :other
      end

      def undone
        entry = @trail.pop
        return @touched = true unless running?

        @waiting = false
        UI.start_timer(0, false) { after_step(entry) }
      end

      # Lý do không tự lùi được, nil là được
      def why_not(owner = nil)
        last = @trail.last
        return NOTHING if @trail.none? { |entry| entry != :other }
        return OTHERS if last == :other || @pending.positive?
        return USER_UNDID if @touched || @read.call != @facts.dig(last, :after)

        count = @trail.reverse.take_while { |entry| entry == last }.size
        return OTHERS if count != @trail.count(last) || @facts[last][:owner] != owner

        TOO_LONG if count >= LIMIT
      end

      # done nhận [lý do không xong hoặc nil, số bước đã lùi]
      def run(owner = nil, &done)
        reason = running? ? STUCK : why_not(owner)
        return done.call(reason, 0) if reason

        last = @trail.last
        @done = done
        @goal = @facts[last][:before]
        @left = @trail.count(last)
        @count = 0
        step
      end

      private

      def step
        return finish(STUCK) unless @model.equal?(Sketchup.active_model)

        @value = @read.call
        @waiting = true
        turn = @count
        UI.start_timer(WAIT, false) { finish(STUCK) if running? && @waiting && @count == turn }
        Sketchup.undo
      end

      def after_step(entry)
        return unless running?
        # Dấu không đổi: bước vừa lùi không phải của bot, trừ bước do plugin khác làm thay
        return put_back(entry) if @read.call == @value && @facts.dig(entry, :borrowed).to_i.zero?

        @count += 1
        @left -= 1
        return step if @left.positive?

        finish(@read.call == @goal ? nil : STUCK)
      end

      def put_back(entry)
        # Có người chen vào mà SketchUp không báo, nên từ đây coi như không biết chắc gì nữa
        @trail << entry << :other
        Sketchup.send_action('editRedo:')
        finish(WRONG)
      end

      def finish(problem)
        done = @done
        @done = nil
        done.call(problem, @count)
      end
    end
  end
end
