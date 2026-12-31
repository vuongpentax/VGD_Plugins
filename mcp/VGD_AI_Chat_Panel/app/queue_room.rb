# encoding: UTF-8

module VGD
  module AiChat
    # Tin gửi lúc bot đang làm dở: xếp hàng, xong việc trước thì tự làm tới, mỗi tin một lượt, theo đúng thứ tự gửi. Đặt chồng lên Panel, sau PhoneRoom,
    # nên tin gõ ở máy tính và tin từ điện thoại chung một hàng chờ của đoạn chat đó.
    # Tới lượt mới được coi là đã gửi: lúc đó mới vào đoạn chat, mới xét cấp độ quyền và lời cho phép. Tin còn trong hàng không trả lời câu xin phép nào.
    # Bấm Dừng, hoặc lượt đang chạy bị lỗi, thì các tin còn lại bị giữ (held) tới khi người dùng bấm Làm tiếp. Tin gửi sau đó không bị giữ theo.
    module QueueRoom
      MOST = 10
      PUMP = 0.2
      NOTE = '[Tin này gửi lúc bot còn đang làm việc trước, người dùng chưa đọc câu trả lời vừa rồi. Đừng coi nó là lời đáp cho câu hỏi ở cuối câu trả lời đó]'.freeze

      # boss: lời của bot điều phối (jobs_room.rb), không phải của người dùng
      # sent: như tin trong ô nhắn (Chat#message). seen: người dùng đã có dịp đọc câu trả lời trước. watched: người bấm Làm tiếp đang cầm điện thoại
      Item = Struct.new(:id, :sent, :small, :drawn, :phone, :held, :seen, :watched, :boss, keyword_init: true)

      # ---- cho rooms.rb, phone.rb

      def waiting?
        queue.any?
      end

      # Đang lập phiếu tóm tắt (brief_room.rb): bot đã trả lời xong, tin gửi lúc này chờ một chút rồi đi như thường
      def writing?
        false
      end

      # Còn tin sẽ tự làm tới, không phải chờ bấm
      def moving?
        queue.any? { |item| !item.held }
      end

      def phone_waiting?
        queue.any?(&:phone)
      end

      # Chữ của các tin đang bị giữ, để điện thoại hỏi làm tiếp hay bỏ
      def held_words
        queue.select(&:held).map { |item| item.sent['text'].strip.empty? ? 'ảnh' : item.sent['text'] }
      end

      # Đoạn khác hiện "xong" thì người dùng tưởng đã hết việc
      def state
        now = super
        now != 'ask' && moving? ? 'work' : now
      end

      # Trả false khi hàng đã đầy
      def queue_from_phone(text, images)
        put(message(text, images, true, []), nil, nil, true)
      end

      # Ngắt điện thoại thì tin từ điện thoại chưa làm cũng bỏ
      def drop_from_phone
        queue.reject!(&:phone) && push_queue
      end

      # watched: bấm từ điện thoại, nên kết quả báo về đó
      def queue_go(watched = false)
        queue.each { |item| item.watched ||= watched if item.held }
        queue.each { |item| item.held = false }
        run_queue
        push_queue
      end

      def queue_clear
        queue.reject!(&:held)
        push_queue
      end

      def leave
        queue.clear
        super
      end

      private

      def queue
        @queue ||= []
      end

      def add_callbacks
        super
        @dialog.add_action_callback('queue_go') { |_| queue_go }
        @dialog.add_action_callback('queue_clear') { |_| tell_phone(queue.select(&:held)) { queue_clear } }
        @dialog.add_action_callback('queue_drop') { |_, id| take_out(id.to_s) }
        @dialog.add_action_callback('queue_edit') { |_, id| (item = take_out(id.to_s)) && push('type' => 'take_back', 'value' => @tab.draft = item.sent) }
      end

      def push_state
        super
        push_queue
      end

      # why: vì sao đang giữ, dung hoặc loi
      def push_queue
        push('type' => 'queue', 'why' => @held_why, 'list' => queue.map { |item| { 'id' => item.id, 'text' => item.sent['text'], 'more' => things(item), 'held' => item.held == true } })
      end

      def things(item)
        notes = item.sent['notes'].to_a.compact.sum { |note| note['pins'].to_a.size }
        [("#{item.sent['images'].size} ảnh" if item.sent['images'].any?), ("#{notes} ghi chú" if notes.positive?), *item.sent['files'].map { |file| file['ten'] }, ('từ điện thoại' if item.phone), ('từ bot điều phối' if item.boss)].compact.join(', ')
      end

      # Bot đang làm, hoặc còn tin trước chưa tới lượt, thì xếp hàng. Rảnh thì gửi như thường
      def send_message(sent, id, small = nil, drawn = nil)
        sync
        return super unless tab_with(id).equal?(@tab) && (busy? || moving? || writing?)
        return if sent['text'].strip.empty? && sent['images'].empty? && sent['files'].empty?

        if put(sent, small, drawn)
          @tab.draft = Tab.blank_draft
        else
          @tab.draft = sent
          push_state
          push('type' => 'message', 'role' => 'note', 'text' => "Đang có #{MOST} tin chờ rồi. Tin còn trong ô nhắn, chờ bot làm bớt rồi gửi.")
        end
      end

      def put(sent, small, drawn, phone = false, boss = false)
        return false if queue.size >= MOST

        queue << Item.new(id: SecureRandom.hex(4), sent: sent, small: Array(small), drawn: Array(drawn), phone: phone, boss: boss, seen: writing? || nil)
        run_queue
        push_queue
        true
      end

      def take_out(id)
        item = queue.find { |one| one.id == id }
        # Vừa tới lượt đúng lúc bấm: vẽ lại cho đúng
        return push_queue && nil unless item

        tell_phone([item]) { queue.delete(item) }
        push_queue
        item
      end

      # Người nhắn từ điện thoại phải biết tin của mình không được làm nữa
      def tell_phone(items)
        yield
        items.select(&:phone).each { |item| phone&.dropped(item.sent['text']) }
      end

      def run_queue
        @pump ||= UI.start_timer(PUMP, true) { next_in_queue }
      end

      def next_in_queue
        unless moving?
          UI.stop_timer(@pump)
          return @pump = nil
        end
        return if busy_reason_for_turn? || writing? || Shared.rival || phone&.finishing?(self)
        # Chưa đăng nhập, hoặc vừa hết phiên
        return hold('loi') unless %w[ready checking].include?(@setup.state)

        begin_item(@next = queue.delete(queue.find { |item| !item.held }))
      ensure
        @next = nil
      end

      def begin_item(item)
        catch_up if @tab.behind?
        item.boss ? boss_item(item) : item.phone ? phone_item(item) : pc_item(item)
        # Báo sau khi lượt đã bắt đầu, để trang khỏi tưởng là đã hết việc trong chốc lát
        push_queue
        phone_takes if item.watched && @turn
        hold('loi') if @turn.nil? && !queue.include?(item)
      end

      def pc_item(item)
        sent = item.sent
        @small = item.small
        @notes = Notes.clean(sent['notes'], sent['images'].size)
        @drawn = item.drawn
        start_turn(sent['text'], sent['images'], sent['spoken'], sent['files'])
      end

      def phone_item(item)
        phone&.begins(self)
        by_phone { start_turn(item.sent['text'], item.sent['images'], true) }
      end

      # Phần mềm khác vừa giành chỗ: tin về lại đầu hàng, không đè lên chữ đang gõ dở
      def wait_for(rival, sent)
        return super unless @next

        queue.unshift(@next)
      end

      def build_prompt(*)
        @next && !@next.seen && !@next.boss ? "#{super}\n#{NOTE}" : super
      end

      def start_turn(*)
        @failed = false
        super
      end

      def add_log(role, text, tab = @tab, sent = [], more = {})
        @failed = true if role == 'error' && tab.equal?(@work)
        super
      end

      def stop(*)
        hold('dung')
        super
      end

      # Lượt hỏng, như hết hạn mức hay mất mạng, mà cứ làm tới thì các tin sau hỏng theo hết
      def over
        hold('loi') if @failed
        super
      end

      def hold(why)
        return unless moving?

        @held_why = why
        queue.each { |item| item.held = item.seen = true }
        phone&.held(self) if phone_waiting? || phone_hears?
        push_queue
      end

      # Còn tin chưa làm thì đoạn này chưa xong, chat mới và đoạn cũ phải mở ở ô khác
      def occupied?
        super || waiting?
      end
    end

    Panel.prepend(QueueRoom)
  end
end
