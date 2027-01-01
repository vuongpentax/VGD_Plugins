# encoding: UTF-8

module VGD
  module AiChat
    # Máy đang chạy mà không ai ngồi: việc dừng vì lỗi, hết hạn mức, phần mềm chưa mở, hộp thoại chặn, mất mạng thì báo qua điện thoại ngay, kèm nút gỡ.
    # Có người ở máy thì thôi: họ thấy trên màn hình rồi. Chỉ xem cửa sổ khi bot đang làm.
    class Phone
      # Bao lâu xem lại hộp thoại một lần, và thấy mấy lần liền mới báo, để hộp vừa mở vừa đóng thì khỏi réo
      LOOK_EVERY = 10
      SEEN = 2
      # Phần mềm không nhúc nhích quá chừng này lần xem
      HUNG = 18
      # Mất mạng lâu hơn chừng này giây thì có mạng lại sẽ kể
      OFFLINE = 300
      # Bảng tiến trình chỉ có nút huỷ, không phải câu hỏi
      ONLY_CANCEL = /\A(?:cancel|stop|pause|abort|huỷ|hủy|dừng)\b/i.freeze
      OPENED = '%s đã mở xong. Việc vừa rồi còn dở thì làm tiếp cho xong; không còn gì để làm thì chỉ báo là đã mở.'.freeze
      CONTINUE = 'Việc vừa rồi bị dừng giữa chừng. Xem lại đã làm tới đâu, làm nốt phần còn thiếu, đừng làm lại phần đã đúng.'.freeze

      # Lượt nhắn ở máy tính vừa xong hoặc vừa hỏng (phone_room.rb), hay bảng việc vừa hết (jobs_room.rb)
      def ending(room)
        @endings.reject! { |one| one[:room].equal?(room) }
        @endings << { room: room, at: now } if on?
      end

      # Sẽ tự làm tiếp (lam_tiep.rb)
      def later_again(room, words)
        return unless on? && (away? || room.phone_asked?)

        offer(PhoneLink::Words.safe(words), { '1' => 'Làm tiếp ngay', '0' => 'Đừng làm tiếp' }) do |key|
          key == '1' ? room.again_now : room.again_off
          key == '1' ? 'Đang làm tiếp' : 'Đã thôi'
        end
      end

      private

      # Người dùng đụng máy sau lúc xong thì đã thấy rồi
      def tell_endings
        return if @endings.empty?

        return if @endings.any? { |one| one[:room].planning? }

        @endings.reject! { |one| one[:room].busy? || one[:room].moving? || PhoneLink::Idle.seconds < now - one[:at] - 2 }
        return unless away?

        done, @endings = @endings, []
        done.each do |one|
          room = one[:room]
          talk_with(room)
          text = room.phone_last
          post_html("<i>Việc nhắn ở máy tính: #{PhoneLink::Words.safe(room.title)}</i>", 'disable_notification' => true)
          tell(room, text) if text
          say(room.phone_trouble[:why]) if room.phone_trouble
          offer_made(room)
          offer_fix(room)
        end
      end

      # Lượt vừa rồi dừng vì gì thì đưa nút gỡ đúng chuyện đó
      def offer_fix(room)
        trouble, app = room.phone_trouble, room.phone_closed_app
        return offer_open(room, app) if trouble.nil? && app
        # Khung chat tự hẹn làm tiếp rồi thì lời hẹn đã có nút
        return if trouble.nil? || room.again?

        choices = { 'lai' => ('Thử lại' if trouble[:again]), 'tiep' => 'Làm tiếp', 'hen' => (trouble[:resets] && "Tự làm tiếp lúc #{trouble[:resets].strftime('%H:%M')}"), 'model' => ('Đổi model' if trouble[:model]), '0' => 'Bỏ qua' }.compact
        choices.delete('tiep') if trouble[:login]
        offer("#{bold('Việc chưa xong. Làm gì tiếp?')}#{"\nĐăng nhập lại thì phải làm ở máy tính." if trouble[:login]}", choices, wide: 2) do |key|
          case key
          when 'lai' then room.phone_retry ? 'Đang thử lại' : 'Chưa thử lại được'
          when 'tiep' then go_on(room)
          when 'hen' then "Sẽ tự làm tiếp lúc #{room.again_at(trouble[:resets] + 60).strftime('%H:%M')}"
          when 'model'
            model_menu
            'Chọn model ở dưới, rồi nhắn "làm tiếp"'
          else 'Đã bỏ qua'
          end
        end
      end

      def go_on(room, words = CONTINUE)
        room.queue_from_phone(words, []) ? 'Đang làm tiếp' : 'Còn nhiều tin đang chờ quá'
      end

      # Bot dừng vì phần mềm chưa mở. Ở Toàn quyền thì tự mở rồi làm tiếp
      def offer_open(room, app)
        name, full, opening = ManHinh.label(app), room.phone_level_id == FullAccess::MODE, room.phone_opening?
        continue = -> { say("#{name} mở xong, đang làm tiếp.") && go_on(room, format(OPENED, name)) }
        start = lambda do
          ManHinh.start(app) { |said| say("Chưa mở được #{name}: #{said['loi']}") if said['loi'] } unless opening
          wait_for_app(app, nil) do |ready|
            next app_stuck(app) unless ready
            next continue.call if full || !opening

            offer(bold("#{name} mở xong. Làm tiếp việc vừa rồi?"), { '1' => 'Làm tiếp', '0' => 'Thôi' }) { |key| key == '1' ? go_on(room, format(OPENED, name)) : 'Đã thôi' }
          end
        end
        # Bot tự mở rồi thì chỉ chờ mở xong
        return start.call if opening

        if full
          start.call
          return say("#{name} chưa mở nên việc dừng lại. Đang mở, xong sẽ tự làm tiếp.")
        end

        offer("#{bold("#{name} chưa mở nên việc dừng lại.")}\nMở thẳng file cần làm thì /mo.", { '1' => "Mở #{name} rồi làm tiếp", '0' => 'Bỏ qua' }) do |key|
          next 'Đã bỏ qua' if key == '0'

          start.call
          "Đang mở #{name}"
        end
      end

      # ---- hộp thoại đang chặn

      def look_at_screen
        return if now - @looked.to_f < LOOK_EVERY || @looking || !ManHinh.able?

        @looked = now
        working = @rooms.phone_working
        working = [] unless away? || working.any?(&:phone_hears?)
        apps = working.flat_map(&:phone_programs) | @opening.to_a
        return @boxes = @hung = nil if apps.empty?

        look_at(apps) do |window|
          (@boxes ||= Hash.new(0))[window.box['cua_so']] += 1
          blocked(window) if @boxes[window.box['cua_so']] == SEEN
        end
      end

      # Khối nhận từng cửa sổ đang bị một hộp thoại chặn
      def look_at(apps)
        @looking = true
        ManHinh.windows(apps) do |windows, _|
          @looking = false
          next unless on?

          windows.each do |window|
            @hung = (@hung || Hash.new(0)).tap { |all| window.hung ? all[window.pid] += 1 : all.delete(window.pid) }
            say("#{window.name} đứng im hơn #{HUNG * LOOK_EVERY / 60} phút, có thể đang tính nặng hoặc bị treo. /chup để xem, /dung để dừng bot.") if @hung[window.pid] == HUNG
            yield window if question?(window.box)
          end
        end
      end

      def question?(box)
        return false if box.nil?

        keys = box['nut'].to_a.map { |key| key['chu'] }
        keys.empty? || !keys.all? { |key| key =~ ONLY_CANCEL }
      end

      def blocked(window)
        box = window.box
        shoot(window, room)
        keys = box['nut'].to_a.first(8).each_with_index.map { |key, i| ["n#{i}", key] }.to_h
        choices = keys.any? ? keys.transform_values { |key| "Bấm #{key['chu']}" } : { 'k13' => 'Bấm phím Enter', 'k27' => 'Bấm phím Esc' }
        words = [box['tua'], box['chu']].map { |text| PhoneLink::Words.short(text, 700) }.reject(&:empty?).join("\n")
        offer("#{bold("#{ManHinh.label(window.app)} đang có hộp thoại chờ bấm, bot phải đứng chờ")}\n#{safe(words)}", choices.merge('0' => 'Để yên'), wide: keys.size > 3 ? 2 : 1) do |key|
          next 'Để yên' if key == '0'

          ManHinh.press(box, keys[key] || key[1..-1].to_i) do |said|
            next say(said['loi']) if said['loi']

            say(said['con'] ? 'Bấm rồi mà hộp thoại vẫn còn. Xem ảnh mới:' : 'Bấm rồi, hộp thoại đã đóng.')
            shoot(window, room) if said['con']
          end
          keys.key?(key) ? "Đã bấm #{keys[key]['chu']}" : 'Đã bấm'
        end
      end

      # ---- mất mạng

      def back_online(state)
        return @lost_at ||= Time.now if state == 'mat_mang'

        lost, @lost_at = @lost_at, nil
        say("Máy tính vừa mất mạng từ #{lost.strftime('%H:%M')} tới #{Time.now.strftime('%H:%M')}. #{room.phone_doing}") if state == 'thong' && lost && Time.now - lost > OFFLINE && on?
      end
    end
  end
end
