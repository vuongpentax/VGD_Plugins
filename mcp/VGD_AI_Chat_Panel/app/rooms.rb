# encoding: UTF-8

module VGD
  module AiChat
    # Nhiều đoạn chat cùng làm việc trong một bong bóng. Mỗi đoạn là một Panel đủ bộ (bot, công cụ, quyền, hoàn tác riêng), lúc nào cũng chỉ một đoạn hiện lên trang.
    # Đoạn đang làm mà người dùng mở chat mới thì nó chạy tiếp phía sau, hiện thành một ô ở hàng đoạn chat.
    # Bot điều phối (jobs_room.rb) mở thêm đoạn cho từng việc của bảng: chạy phía sau, không tính vào số đoạn, chỉ hiện ô khi người dùng đang xem nó.
    # Hai bot không được sửa cùng một cửa sổ một lúc: đoạn nào dùng cửa sổ trước thì giữ tới hết lượt, đoạn sau chờ.
    class Rooms
      MOST = 4
      TITLE = 40
      Waiting = Struct.new(:room, :key, :run)

      # Đoạn đang hiện
      attr_reader :now
      # Số tiến trình của cửa sổ người dùng vừa dùng, các đoạn cùng biết
      attr_accessor :front
      # Điện thoại nối qua Telegram (phone.rb)
      attr_accessor :phone

      # make: khối dựng một Panel, nhận Rooms và đoạn đầu tiên hay không. on_open: báo đang mở mấy cửa sổ
      def initialize(on_open: nil, &make)
        @make = make
        @on_open = on_open
        @list = []
        @held = {}
        @waiting = []
        @open = {}
        add(true)
      end

      def show
        @now.show
      end

      def add(first = false)
        room = @make.call(self, first)
        @list << room
        @now = room
        room
      end

      def full?
        @list.count { |room| !room.job? } >= MOST
      end

      # Mở thêm một đoạn trống và hiện nó. Trả nil khi đã đủ số đoạn
      def open_new
        return if full?

        add
        @now.show
        @now.redraw
        @now
      end

      # ---- các đoạn làm việc của bot điều phối (jobs_room.rb)

      # Khối nhận đoạn vừa dựng, để giao việc trước khi nó chạy
      def open_job
        room = @make.call(self, false)
        yield room
        @list << room
        UI::HtmlDialog.behind { room.show }
        room
      end

      def job_room(boss, number)
        @list.find { |room| room.job_of?(boss, number) }
      end

      # Các đoạn điều phối có bảng đang chờ người dùng mà điện thoại chưa thấy
      def boards_waiting
        @list.select(&:board_waits?)
      end

      # Khối chọn đoạn nào bỏ; không có khối thì bỏ hết của đoạn điều phối đó
      def drop_jobs(boss)
        gone = @list.select { |room| room.job_of?(boss) && (!block_given? || yield(room)) }
        return if gone.empty?

        back = gone.any? { |room| room.equal?(@now) }
        gone.each { |room| remove(room) }
        return unless back

        @now = @list.include?(boss) ? boss : @list.first
        @now&.redraw
      end

      def switch(id)
        room = find(id)
        return if room.nil? || room.equal?(@now)

        empty = @now unless @now.busy? || @now.talked?
        @now = room
        remove(empty) if empty
        @now.redraw
      end

      # Bỏ ô của một đoạn. Đoạn vẫn nằm trong danh sách chat cũ
      def close(id)
        room = find(id)
        return if room.nil?
        # Đoạn đang làm một việc của bảng: chỉ thôi xem, bot vẫn làm tiếp
        return switch(room.main_room.id) if room.job?

        rest = @list.reject { |one| one.equal?(room) || one.job? }
        return if rest.empty?

        @now = rest[[@list.reject(&:job?).index(room) - 1, 0].max] if room.equal?(@now) || @now.job_of?(room)
        remove(room)
        @now.redraw
      end

      def find(id)
        @list.find { |room| room.id == id }
      end

      # Đoạn đang giữ tệp này
      def with_file(file)
        file && @list.find { |room| room.file == file }
      end

      # Nháp của trang gửi trễ, khi trang đã qua đoạn khác
      def tab(id)
        @list.map { |room| room.tab_named(id) }.compact.first
      end

      # Trang vẽ xong một trang PDF cho đoạn đang chạy phía sau
      def drawing(id)
        @list.find { |room| room.drawing?(id) }
      end

      def others(room)
        @list.reject { |one| one.equal?(room) }
      end

      def others_busy?(room)
        others(room).any?(&:busy?)
      end

      # Đoạn này vừa sửa cửa sổ mà đoạn khác sửa trước đó: nút hoàn tác của đoạn kia không còn khớp nữa
      def touched(room, window)
        others(room).each { |one| one.forget_undo(window) }
        @list.dup.each { |one| one.window_touched(window, room) }
      end

      # Đổi thư mục thì đoạn nào cũng phải mở lại app với thư mục mới
      def close_crafts
        @list.each(&:close_crafts)
      end

      # Các đoạn người dùng nói chuyện được, không tính đoạn làm một việc của bảng
      def talks
        @list.reject(&:job?)
      end

      # Các đoạn đang làm, không phải đang chờ bấm
      def phone_working
        @list.select { |room| room.busy? && !room.asking? }
      end

      def busy?
        @list.any?(&:busy?)
      end

      def asking?
        @list.any?(&:asking?)
      end

      def stop_all(reason)
        @list.select { |room| room.busy? || room.board_moving? }.each { |room| room.halt(reason) }
      end

      def drop_from_phone
        @list.each(&:drop_from_phone)
      end

      # Chỉ đoạn đang hiện mới xem bên ngoài có gì mới; số cửa sổ đang mở thì đang làm việc, còn tin chưa làm, hoặc đang chờ tin từ điện thoại, cũng tính là có
      def opened(count)
        @on_open&.call(busy? || @list.any?(&:waiting?) || @list.any?(&:board_moving?) || @phone&.on? ? [count, 1].max : count)
      end

      # Một đoạn thì khỏi hiện hàng này
      def push
        shown = @list.select { |room| !room.job? || room.equal?(@now) }
        @now.tell('type' => 'rooms', 'now' => @now.id, 'full' => full?, 'list' => shown.size < 2 ? [] : shown.map { |room| { 'id' => room.id, 'title' => room.title, 'state' => room.state } })
      end

      # ---- mỗi cửa sổ phần mềm một đoạn một lúc

      # Khối nhận nil khi được làm, hoặc lý do không chờ được. Trả true khi phải chờ
      def claim(room, key, &run)
        owner = @held[key]
        if owner.nil? || owner.equal?(room)
          @held[key] = room
          run.call(nil)
          return false
        end
        if stuck?(owner, room)
          run.call("Đoạn chat \"#{owner.title}\" đang giữ cửa sổ này và cũng đang chờ cửa sổ mà đoạn này giữ. Chưa làm gì. Dừng ở đây, báo người dùng chờ đoạn kia xong rồi nhắn lại.")
          return false
        end
        @waiting << Waiting.new(room, key, run)
        true
      end

      # Đoạn này xong lượt, hoặc vừa dừng
      def release(room)
        @waiting.reject! { |one| one.room.equal?(room) }
        @held.delete_if { |_, owner| owner.equal?(room) }
        loop do
          found = @waiting.find { |one| @held[one.key].nil? || @held[one.key].equal?(one.room) }
          break unless found

          @waiting.delete(found)
          @held[found.key] = found.room
          found.run.call(nil)
        end
      end

      # Tắt cả bong bóng
      def shutdown
        @list.each(&:shutdown)
      end

      private

      # owner có đang chờ, trực tiếp hay qua đoạn khác, thứ mà room giữ không
      def stuck?(owner, room, seen = [])
        return false if seen.any? { |one| one.equal?(owner) }

        @waiting.select { |one| one.room.equal?(owner) }.any? do |one|
          next_owner = @held[one.key]
          next_owner.equal?(room) || (next_owner && stuck?(next_owner, room, seen + [owner]))
        end
      end

      def remove(room)
        @list.delete(room)
        room.leave
        release(room)
      end
    end
  end
end
