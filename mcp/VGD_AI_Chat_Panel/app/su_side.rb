# encoding: UTF-8

module VGD
  module AiChat
    # Hai phần có trang ở bong bóng mà việc nằm trong SketchUp (desk.rb): comment ghim trên model, và đường nối cho Claude bên ngoài.
    # SketchUp không gọi sang đây được, nó chỉ ghi vào tệp của mình là vừa đổi (dem) và mấy câu đang chờ bấm (cho). Ở đây xem tệp đó, có đổi thì hỏi lại.
    class SuSide
      # Đang đặt comment thì người dùng bấm trên model rồi gõ ngay, nên xem dày hơn nhịp của khung chat
      QUICK = 0.3
      # Hỏi mà chừng này giây chưa thấy trả lời thì hỏi lại
      AGAIN = 5
      OFF = { 'on' => false, 'where' => 'off', 'level' => Outside::LEVEL, 'levels' => Outside::LEVELS, 'said' => nil, 'busy' => false, 'recent' => [], 'undo' => false, 'asks' => [] }.freeze

      # push: gửi một sự kiện sang trang. front: cửa sổ người dùng vừa dùng. raise_up: đưa bong bóng lên trước để gõ chữ. notice: có câu mới đang chờ cho phép
      def initialize(links, push, front, raise_up, notice = nil)
        @links = links
        @push = push
        @front = front
        @raise = raise_up
        @notice = notice
        # Số tiến trình của cửa sổ SketchUp => trả lời gần nhất của nó
        @told = {}
        @asking = {}
      end

      def windows
        @links.of('su').windows
      end

      # Comment là của file đang làm, nên theo cửa sổ người dùng vừa dùng. Đang mở ngăn mà qua phần mềm khác thì vẫn là cửa sổ đó
      def window
        now = @front.call
        now = nil unless now&.app == 'su'
        now || windows.find { |one| one.pid == @pid } || windows.first
      end

      # Số comment chưa xong của file đang làm, không phải hỏi SketchUp
      def waiting(one)
        one.more.to_h['ghim'].to_i
      end

      # Mỗi nhịp của khung chat, và mỗi QUICK giây khi đang mở ngăn Comment
      def look
        list = windows
        @told.keep_if { |pid, _| list.any? { |one| one.pid == pid } }
        here = window
        changed = here&.pid != @pid
        @pid = here&.pid
        list.each { |one| ask(one) if stale?(one, here) }
        push_pins if changed || here && waiting(here) != @shown
        push_outside if @asked != asks || @open != list.map(&:pid)
      end

      # ---- comment ghim (pin_panel.rb)

      def add_callbacks(dialog)
        PinPanel::ACTS.each { |what| dialog.add_action_callback(what) { |_, *kept| press(what, *kept) } }
      end

      def push_state
        look_again
        push_pins
      end

      # Khung chat đóng: trả lại công cụ chọn trong SketchUp
      def close
        press('pins_open', false) if @pins_open
      end

      # ---- đường nối cho Claude bên ngoài (outside.rb)

      def outside=(open)
        @outside_open = open
        look_again
        look
        push_outside
      end

      # Nút trên trang, trừ trả lời, hoàn tác và chép lệnh
      def outside(what, *kept)
        one = holder
        order(one, 'vgd/ngoai', what, *kept) if one
      end

      def answer(id, allowed, free)
        pid, number = id.split(':').map(&:to_i)
        one = windows.find { |window| window.pid == pid }
        order(one, 'vgd/ngoai', 'tra_loi', number, allowed, free) if one
      end

      # Cửa sổ nào Claude bên ngoài vừa sửa thì lùi ở cửa sổ đó
      def undo
        windows.each { |one| undo_in(one, false) if outside_of(one)['undo'] }
      end

      def copy
        one = holder
        return unless one

        @links.order(one, 'vgd/ngoai', 'viec' => 'chep') { |result| @push.call('type' => 'copy', 'text' => result['lenh']) if result['lenh'] }
      end

      def push_outside
        one = holder
        @asked = asks
        @open = windows.map(&:pid)
        list = windows.flat_map { |w| outside_of(w)['asks'].to_a.map { |ask| ask.merge('id' => "#{w.pid}:#{ask['id']}") } }
        value = one ? outside_of(one) : OFF
        @push.call({ 'type' => 'outside' }.merge(value).merge('asks' => list, 'undo' => windows.any? { |w| outside_of(w)['undo'] }, 'file' => one&.name, 'open' => !one.nil?))
      end

      private

      # Hỏi lại từ đầu, trong lúc chờ thì trang vẫn hiện phần đã biết
      def look_again
        @told.each_value { |told| told.delete('dem') }
      end

      # Cửa sổ đang giữ đường nối; không có thì cửa sổ đang làm
      def holder
        windows.find { |one| outside_of(one)['where'] == 'here' } || window
      end

      def outside_of(one)
        @told[one.pid].to_h['ngoai'] || OFF
      end

      # Mỗi cửa sổ có bao nhiêu câu đang chờ bấm
      def asks
        windows.map { |one| [one.pid, one.more.to_h['cho'].to_i, outside_of(one)['asks'].size] }
      end

      # Ngăn đang đóng và không có câu nào chờ thì khỏi hỏi, vì vẽ một nét là SketchUp đã báo đổi
      def stale?(one, here)
        more = one.more.to_h
        return false if more['dem'].nil? || more['dem'] == @told[one.pid].to_h['dem'] || Time.now - (@asking[one.pid] || Time.at(0)) < AGAIN

        @outside_open || (@pins_open && one.pid == here&.pid) || more['cho'].to_i.positive? || outside_of(one)['asks'].any?
      end

      def ask(one)
        send_to(one, 'vgd/khung', {})
      end

      def order(one, method, what, *kept)
        send_to(one, method, 'viec' => what, 'kem' => kept)
      end

      def send_to(one, method, args)
        @asking[one.pid] = Time.now
        @links.order(one, method, args) do |result|
          @asking.delete(one.pid)
          hear(one, result)
        end
      end

      def hear(one, result)
        return @push.call('type' => 'message', 'role' => 'note', 'text' => result['content'].to_a.map { |part| part['text'] }.compact.first.to_s) if result['isError'] == true
        return unless result['dem']

        known = outside_of(one)['asks'].map { |ask| ask['id'] }
        @told[one.pid] = result
        outside_of(one)['asks'].reject { |ask| known.include?(ask['id']) }.each { |ask| @notice&.call("#{ask['kinds'].to_a.join(', ')}. SketchUp, #{one.name}") }
        push_pins
        push_outside
        @raise.call if result['len'] == true
        @push.call('type' => 'pin_focus', 'uid' => result['toi']) if result['toi']
        UI::HtmlDialog.on_front&.call if result.dig('ngoai', 'asks').to_a.any?
      end

      def press(what, *kept)
        @pins_open = kept.first == true if what == 'pins_open'
        @pins_open ||= what == 'pin_tool' && kept.first == true
        quicken(@pins_open)
        one = window
        order(one, 'vgd/ghim', what, *kept) if one
      end

      def quicken(on)
        return @quick ||= UI.start_timer(QUICK, true) { look } if on

        UI.stop_timer(@quick) if @quick
        @quick = nil
      end

      # Chưa mở ngăn thì trang chỉ cần biết có bao nhiêu comment chưa xong
      def push_pins
        one = window
        @shown = one ? waiting(one) : 0
        known = @told[one&.pid].to_h['ghim']
        @push.call((known || { 'type' => 'pins', 'tool' => false, 'draft' => nil, 'unsaved' => false, 'always' => true, 'list' => [] })
                     .merge('file' => one&.name, 'waiting' => @shown, 'known' => !known.nil?))
      end

      def undo_in(one, sure)
        @links.order(one, 'vgd/ngoai', 'viec' => 'hoan_tac', 'kem' => [sure]) do |result|
          others = result['khac'].to_i
          next hear(one, result) unless others.positive?

          warning = "Từ lúc Claude bên ngoài bắt đầu sửa #{one.name} có #{others} thao tác khác xen vào (anh/chị tự sửa, khung chat, hoặc plugin khác). " \
                    "SketchUp chỉ lùi theo thứ tự, nên hoàn tác sẽ bỏ luôn các thao tác đó.\n\nVẫn hoàn tác? Muốn lấy lại thì bấm Ctrl+Y."
          undo_in(one, true) if UI.messagebox(warning, MB_OKCANCEL) == IDOK
        end
      end
    end
  end
end
