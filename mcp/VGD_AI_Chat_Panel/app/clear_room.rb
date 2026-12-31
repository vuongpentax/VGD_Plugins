# encoding: UTF-8

module VGD
  module AiChat
    # Xoá một lần mọi đoạn chat cũ, chỉ khi người dùng bấm trong khung chat. Đặt chồng lên Panel.
    # Giữ lại đoạn đang hiện, và đoạn nào mà xoá là đứt việc: đang chạy, đang hỏi, còn tin chờ, còn chữ gõ dở, còn bảng việc chưa xong, hoặc đang chạy ở chương trình khác.
    # Chỉ đụng tới tệp trong thư mục chats: file thiết kế, bản cũ đã cất (Stash), nhật ký, quy tắc, kinh nghiệm để nguyên.
    module ClearRoom
      def add_callbacks
        super
        @dialog.add_action_callback('clear_old') { |_, sure| sure == true ? clear_old : ask_clear }
      end

      # Đoạn này đang có việc, đừng xoá
      def unfinished?
        busy? || asking? || waiting? || writing? || planning? || again? || @tab.planned == true || (!board.nil? && !board.over?) ||
          !@tab.draft['text'].to_s.strip.empty? || %w[images files].any? { |kind| @tab.draft[kind].to_a.any? }
      end

      # Tên tệp giữ đoạn chat của từng việc trong bảng: bảng còn thì nút Xem của việc phải còn mở được
      def job_chats
        board ? board.list.map { |job| job['doan'] }.compact : []
      end

      def shelved_count
        @tab.data['old'].to_a.size
      end

      # Bỏ các đoạn đã cất trong tệp đang mở ở đây, đoạn đang nói còn nguyên
      def drop_shelved
        return if shelved_count.zero?

        @tab.data['old'] = []
        @tab.save
      end

      private

      def ask_clear
        plan = clear_plan
        push('type' => 'clear_old', 'count' => plan[:count], 'busy' => plan[:busy])
      end

      # Tính lại lúc bấm đồng ý, vì trong lúc chờ có thể đã có đoạn bắt đầu chạy
      def clear_old
        plan = clear_plan
        @rooms.drop(plan[:closing])
        plan[:rooms].each(&:drop_shelved)
        plan[:files].each { |file| FileUtils.rm_f(file) }
        push_state
        left = plan[:busy].positive? ? " Giữ lại #{plan[:busy]} đoạn đang làm dở." : ''
        push('type' => 'message', 'role' => 'note', 'text' => "Đã xoá #{plan[:count]} đoạn chat cũ.#{left}")
      rescue SystemCallError => e
        push_state
        push('type' => 'message', 'role' => 'note', 'text' => "Chưa xoá hết đoạn chat cũ, có tệp đang bị giữ: #{e.message}")
      end

      # rooms: ô còn mở. closing: ô rảnh sẽ đóng. files: tệp sẽ xoá. count: số đoạn mất. busy: số đoạn đang làm dở được giữ, không tính đoạn đang hiện
      def clear_plan
        closing, rooms = @rooms.talks.partition { |room| !room.equal?(main_room) && !room.unfinished? }
        rooms |= [self]
        kept = rooms.map(&:file).compact.map { |file| File.basename(file) } + rooms.flat_map(&:job_chats) + Shared.files_in_use
        all = Dir.children(Store.chats).grep(/\A\w+\.json\z/).to_h { |name| [name, Store.peek(File.join(Store.chats, name)).to_h] }
        # Tệp chỉ đường tới đoạn được giữ thì cũng giữ
        gone = all.reject { |name, data| kept.include?(name) || kept.include?(data['chuyen']) }
        away = Shared.files_in_use & all.keys
        { rooms: rooms, closing: closing, files: gone.keys.map { |name| File.join(Store.chats, name) }, busy: (rooms - [main_room, self]).size + (away - rooms.map { |room| File.basename(room.file.to_s) }).size,
          count: gone.values.sum { |data| (data['log'].to_a.any? ? 1 : 0) + data['old'].to_a.size } + rooms.sum(&:shelved_count) }
      end
    end

    class Rooms
      # Đóng nhiều ô rảnh một lần, kể cả đoạn làm việc của bảng thuộc ô đó
      def drop(rooms)
        rooms.each do |room|
          drop_jobs(room)
          remove(room)
        end
        push if rooms.any?
      end
    end

    Panel.prepend(ClearRoom)
  end
end
