# encoding: UTF-8

module VGD
  module AiChat
    # Tự làm tiếp sau khi dừng vì hết hạn mức (tới giờ mở lại) hoặc lỗi mạng, máy chủ quá tải (vài phút sau). Đặt chồng lên Panel sau JobsRoom.
    # Tự hẹn chỉ ở cấp Toàn quyền, vì cấp đó là để bot làm tới xong khi không có ai; cấp khác thì người dùng bấm hẹn trên điện thoại.
    # Nhắn tin mới, bấm Dừng, hoặc tắt Toàn quyền là hết hẹn.
    module KeepGoing
      # Lỗi mạng: lần thứ n chờ n lần chừng này giây, quá chừng này lần liền thì thôi
      WAIT = 120
      TRIES = 6
      SHORT = /đang quá tải|Không kết nối được/.freeze
      LIMIT = /chạm giới hạn/.freeze

      # Vừa xong lượt, chưa biết có lỗi hay không, có tự làm tiếp không
      def planning?
        @planning == true
      end

      def again?
        !@again.nil?
      end

      # Trả về giờ sẽ làm
      def again_at(time)
        again_off
        @again = UI.start_timer([time - Time.now, 1].max, false) { again_now }
        time
      end

      def again_off
        UI.stop_timer(@again) if @again
        @again = nil
      end

      def again_now
        again_off
        return if busy? || moving? || writing?
        # Máy khác đang dùng chỗ thì lát nữa thử lại
        return again_at(Time.now + WAIT) if Shared.rival
        return go_board(board.stamp) if board && !board.over? && can_go?

        put(message(Phone::CONTINUE, [], true, []), nil, nil, @again_phone == true)
      end

      # Giờ mở lại của khung hạn mức đang hết, nil là hãng không báo
      def opens_at
        full = @limits.value(@engine)['windows'].to_a.select { |window| window['used'].to_i >= 99 && window['resets'].to_i > Time.now.to_i }
        at = full.map { |window| window['resets'].to_i }.max
        at && Time.at(at)
      end

      private

      def start_turn(*)
        again_off
        super
      end

      def over
        failed_by_phone = @by_phone
        super
        # Lỗi được ghi ngay sau chỗ này
        return if @stopped || job?

        @planning = true
        UI.start_timer(0, false) do
          @planning = false
          plan_again(failed_by_phone)
        end
      end

      def stop(*)
        again_off
        super
      end

      def pause_board(why)
        super
        @trouble = why
        plan_again(board&.data.to_h['dt'] == true)
      end

      def plan_again(by_phone)
        return if @turn
        return @tries = 0 if @trouble.nil?
        return unless mode == FullAccess::MODE

        at = opens_at&.+(60) if @trouble =~ LIMIT
        at ||= Time.now + WAIT * @tries if @trouble =~ SHORT && (@tries = @tries.to_i + 1) <= TRIES
        return unless at

        @again_phone = by_phone
        again_at(at)
        said = "#{@trouble.lines.first.to_s.strip} Đang ở Toàn quyền nên sẽ tự làm tiếp lúc #{at.strftime('%H:%M')}."
        add_log('note', "#{said} Nhắn tin mới là hết hẹn.")
        phone&.later_again(self, said)
      end
    end

    Panel.prepend(KeepGoing)
  end
end
