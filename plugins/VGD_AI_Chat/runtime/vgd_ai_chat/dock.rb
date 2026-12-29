# encoding: UTF-8

module VGD
  module AiChat
    # Cho khung chat nằm như tray: áp vào mép phải hoặc trái của vùng vẽ, cao bằng vùng vẽ, đi theo khi cửa sổ SketchUp đổi chỗ hay đổi cỡ,
    # thu lại thành một dải mỏng được. SketchUp không cho plugin nằm trong tray thật, nên đây vẫn là hộp thoại riêng, chỉ được dời cho khớp.
    # Đi theo bằng cách nhìn lại vị trí vài lần mỗi giây, không can thiệp vào cửa sổ của SketchUp.
    # Kiểu bong bóng nổi nằm ở bubble.rb.
    class Dock
      include Bubble

      TICK = 0.1
      # Bề rộng, tính theo cỡ hiển thị 100%
      WIDTH = 400
      MIN_WIDTH = 320
      STRIP = 44
      # Không che quá chừng này phần bề ngang vùng vẽ
      MAX_PART = 0.6
      # Kéo khung ra xa mép quá chừng này thì thành khung tự do
      PULL = 60
      # Chưa thấy cửa sổ khung chat sau chừng này nhịp thì thôi, để khung tự do
      PATIENCE = 30
      # Chưa tìm ra vùng vẽ thì chừng này giây sau mới tìm lại
      LOOK = 2
      # Đang chạy tốt mà hỏng liền chừng này nhịp thì mới thôi
      ERRORS = 50
      STATUS_BAR = 26
      SIDES = %w[bubble right left free].freeze

      attr_reader :side

      # title: tiêu đề hộp thoại. on_change: vẽ lại nút trong trang. on_fail: máy này không áp vào mép được
      def initialize(title, on_change:, on_fail:)
        @title = title
        @on_change = on_change
        @on_fail = on_fail
        @side = SIDES.include?(saved['side']) ? saved['side'] : default_side
        @folded = false
      end

      def folded?
        @folded
      end

      # Máy có áp vào mép được không
      def able?
        !@failed && WinWindow.usable?
      end

      def value
        { 'able' => able?, 'side' => able? ? @side : 'free', 'folded' => @folded, 'corner' => corner, 'bubble' => !@flat, 'soft' => soft?, 'big' => big?, 'over' => (@over if bubble?) || [0, 0] }
      end

      # Hộp thoại vừa hiện ra
      def open
        @window = @view = @placed = @surplus = @page = @over = nil
        @misses = 0
        start if docked?
      end

      # Hộp thoại vừa đóng
      def close
        stop
        @window = nil
        @folded = @note = false
      end

      # Người dùng chọn chỗ cho khung
      def side=(wanted)
        return unless SIDES.include?(wanted) && able? && wanted != @side && !(wanted == 'bubble' && @flat)

        wanted == 'free' ? let_go : take(wanted)
        @on_change.call
      end

      # ratio: số điểm ảnh thật cho một điểm ảnh của trang, trang báo lên. Không cắt được cửa sổ thì khung giữ nguyên
      def fold(wanted, ratio = nil)
        @ratio = ratio.to_f if ratio.to_f.positive?
        @folded = wanted && docked? && !@window.nil?
        return fold_softly if bubble? && soft?

        @placed = nil
        if bubble?
          @on_change.call
          return replace
        end

        WinWindow.clip(@window, nil) if @window && !@folded
        tick if docked?
        @on_change.call
      end

      # Chuyển về khung tự do nhưng không nhớ, vì máy này không làm được
      def fail
        stop
        release
        @failed = true
        @on_fail.call
        @on_change.call
      end

      def tick
        return if @ticking

        @ticking = true
        return unless attached?
        # Thu SketchUp xuống thì Windows tự giấu khung chat theo
        return if WinWindow.minimized?(@main) || !WinWindow.shown?(@window)

        area = drawing_area
        follow(area) if area
        @errors = 0
      rescue StandardError
        # Cửa sổ đang đóng dở thì hỏi vị trí không ra, nhịp sau là hết. Lỗi hoài mới là máy không làm được; đã từng làm được thì chờ lâu hơn, vì khoá máy hay rút màn hình cũng hỏng một lúc
        fail if (@errors = @errors.to_i + 1) > (@area ? ERRORS : 5)
      ensure
        @ticking = false
      end

      private

      # Có bong bóng chung rồi thì khung riêng trong SketchUp áp mép phải như khay, để khỏi có hai bong bóng trên màn hình. Người dùng đã chọn chỗ thì theo họ
      def default_side
        defined?(Desk) && Desk.installed? ? 'right' : 'bubble'
      end

      def docked?
        able? && @side != 'free'
      end

      # Đọc file một lần: đi theo cửa sổ thì hỏi lại mỗi nhịp, kể cả lúc mã của bot đang chạy và file cài đặt đang bị khoá
      def saved
        @saved ||= Store.settings['tray'].to_h
      end

      def write(changes)
        Store.save_setting('tray', @saved = saved.merge(changes))
      end

      def start
        @timer ||= UI.start_timer(TICK, true) { tick }
        tick
      end

      def stop
        UI.stop_timer(@timer) if @timer
        @timer = nil
        let_loose
      end

      def release
        return @folded = false unless (@folded || bubble?) && @window

        WinWindow.bare(@window, false)
        WinWindow.clip(@window, nil)
        @folded = false
      rescue StandardError
        @folded = false
      end

      def take(wanted)
        if @side == 'free' && find_window
          WinWindow.upright(@window)
          remember_free
        end
        release
        @side = wanted
        write('side' => wanted)
        @placed = nil
        start
      end

      # Trả khung về chỗ cũ lúc còn tự do; chỗ đó không còn trên màn hình nào thì để nguyên chỗ đang đứng, chỉ thôi bám
      def let_go(stay = false)
        stop
        release
        @side = 'free'
        write('side' => 'free')
        box = saved['free']
        return if stay || @window.nil? || !box.is_a?(Array) || box.size != 4 || !WinWindow.on_screen?(box)

        WinWindow.move(@window, box[0], box[1], box[2] - box[0], box[3] - box[1])
      end

      def remember_free
        box = WinWindow.rect(@window)
        write('free' => box) if box
      end

      def find_window
        @window ||= WinWindow.find(@title)
      end

      # Hộp thoại có thể cần vài nhịp mới hiện ra
      def attached?
        return true if @window && WinWindow.alive?(@window) && WinWindow.alive?(@main)

        fresh = @window.nil?
        @window = @view = @placed = nil
        @main = find_window && WinWindow.main_of(@window)
        if @main
          # Lần đầu dùng: nhớ chỗ khung đang đứng để còn trả về
          remember_free if fresh && saved['free'].nil?
          @misses = 0
          return true
        end

        @window = nil
        @misses += 1
        fail if @misses > PATIENCE
        false
      end

      # ---- vùng vẽ của SketchUp, không tính tray và toolbar gắn ở mép

      def drawing_area
        view = Sketchup.active_model&.active_view
        return unless view

        sizes = [[view.vpwidth, view.vpheight]]
        sizes << sizes[0].map { |v| (v * UI.scale_factor).round }
        find_view(sizes)
        @view ? WinWindow.rect(@view) : guessed_area(sizes)
      end

      # Tab khác của SketchUp 2027 là cửa sổ con khác: cửa sổ cũ bị giấu thì tìm lại
      def find_view(sizes)
        now = Time.now
        @view = nil if @view && !(WinWindow.alive?(@view) && WinWindow.shown?(@view))
        return if @look_at && now < @look_at

        @look_at = now + LOOK
        @view = nil if @view && !WinWindow.fits?(WinWindow.rect(@view), sizes)
        @view ||= WinWindow.child_sized(@main, sizes)
      end

      # Không thấy riêng vùng vẽ: lấy phần trong của cửa sổ chính, chừa thanh trạng thái bên dưới và menu, toolbar bên trên
      def guessed_area(sizes)
        left, top, right, bottom = WinWindow.inside(@main)
        bottom -= scaled(STATUS_BAR)
        tall = sizes.map(&:last).select { |h| h <= bottom - top }.max
        [left, tall ? bottom - tall : top, right, bottom]
      end

      # ---- đi theo

      def follow(area)
        return follow_bubble(area) if bubble?

        now = WinWindow.rect(@window)
        moved = area != @area
        rescaled = @dpi != WinWindow.dpi(@window)
        @tries = 0 if moved || rescaled
        if @placed && now != @placed && !moved && !rescaled
          return @dragging = true if WinWindow.mouse_down?
          return dropped(now, area) if @dragging

          # Không phải người dùng kéo: Windows hoặc SketchUp vừa đổi cỡ. Đặt lại vài lần, vẫn vậy thì chịu cỡ đó
          @tries = 0 if @tried_at && Time.now - @tried_at > CALM
          @tried_at = Time.now
          if (@tries += 1) > 3
            show_strip if @folded
            return @placed = WinWindow.rect(@window)
          end
        elsif @placed && now == @placed && !moved && !rescaled
          return @dragging = false
        end
        place(area)
      end

      def scaled(value)
        (value * WinWindow.dpi(@window) / 96.0).round
      end

      def place(area)
        @dragging = false
        WinWindow.bare(@window, @folded)
        wide = area[2] - area[0]
        width = [scaled(saved['width'] || WIDTH), (wide * MAX_PART).round].min
        width = [width, scaled(MIN_WIDTH)].max
        put(area, width)
        real = WinWindow.rect(@window)
        # Cửa sổ có cỡ nhỏ nhất riêng, nên có thể rộng hơn cỡ vừa xin
        put(area, real[2] - real[0]) if @side == 'right' && real[2] != edge(area)
        @placed = WinWindow.rect(@window)
        @area = area
        @dpi = WinWindow.dpi(@window)
        show_strip if @folded
      end

      def put(area, width)
        left = @side == 'right' ? edge(area) - width : edge(area)
        WinWindow.move(@window, left, area[1], width, area[3] - area[1])
      end

      # Đang thu gọn thì phần trong của khung, chỗ có dải mỏng, sát mép vùng vẽ; viền khung nằm khuất
      def edge(area)
        near = @side == 'right' ? 2 : 0
        return area[near] unless @folded

        area[near] + WinWindow.rect(@window)[near] - WinWindow.inside(@window)[near]
      end

      def show_strip
        outer = WinWindow.rect(@window)
        inner = WinWindow.inside(@window)
        thick = (STRIP * (@ratio || WinWindow.dpi(@window) / 96.0)).round
        left = @side == 'right' ? inner[2] - thick : inner[0]
        box = [left - outer[0], inner[1] - outer[1], left + thick - outer[0], inner[3] - outer[1]]
        return if WinWindow.clip(@window, box)

        @folded = false
        @placed = nil
        @on_change.call
      end

      # Người dùng vừa thả chuột: kéo mép trong là đổi bề rộng, kéo cả khung sang mép kia là đổi bên, kéo ra giữa là thành khung tự do
      def dropped(now, area)
        @dragging = false
        near = @side == 'right' ? 2 : 0
        resized = ((now[2] - now[0]) - (@placed[2] - @placed[0])).abs > 2
        pull = scaled(PULL)
        if resized && (now[near] - @placed[near]).abs <= 2
          write('width' => ((now[2] - now[0]) * 96.0 / WinWindow.dpi(@window)).round)
        elsif !resized && (now[near] - @placed[near]).abs > pull
          other = @side == 'right' ? 'left' : 'right'
          if (now[2 - near] - area[2 - near]).abs <= pull
            write('side' => @side = other)
          else
            let_go(true)
            return @on_change.call
          end
          @on_change.call
        end
        place(area)
      end
    end
  end
end
