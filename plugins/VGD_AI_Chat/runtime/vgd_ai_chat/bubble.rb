# encoding: UTF-8

module VGD
  module AiChat
    # Khung chat kiểu bong bóng nổi: một nút tròn nổi trên vùng vẽ, kéo đi được, bấm thì bung khung chat ra cạnh nó, bấm nữa thì thu lại.
    # Vẫn là một cửa sổ khung chat: Windows chỉ để lộ hình tròn và khung bo góc, thanh tiêu đề và viền được bỏ. Trang vẽ hai phần đó
    # đúng chỗ (ui/index.html, body.bubble), cỡ dưới đây phải khớp với CSS ở đó. Dùng trong Dock.
    module Bubble
      # Cỡ theo điểm của trang
      ROUND = 56
      GAP = 10
      CORNER = 16
      TALL = 620
      SHORT = 420
      NOTE = [196, 38].freeze
      # Chừa mép vùng vẽ khi bung khung ra
      MARGIN = 8
      # Chỗ bong bóng lúc chưa kéo lần nào: cách góc dưới bên phải vùng vẽ
      SPOT = { 'x' => 24, 'y' => 24, 'right' => true, 'bottom' => true }.freeze
      # Kéo quá chừng này mới là dời, còn lại là bấm
      SHAKE = 5
      DRAG = 0.015
      # Trang vẽ lại rồi mới cắt hình theo, cho khỏi nháy
      SETTLE = 0.05
      # Cửa sổ trong suốt (soft?): trang tự vẽ mép mịn và bóng đổ, hình cắt nới ra chừng này điểm nên không chạm vào mép nào nhìn thấy được
      PAD = 14
      # Trang thu khung lại xong (180 ms trong ui/index.html) rồi mới cắt hình
      SHRINK = 0.26
      # Đang xem ảnh, tệp thì khung rộng ra tới cỡ này, không quá chừng này phần màn hình
      LOOK = [920, 860].freeze
      LOOK_PART = 0.85
      # Bảng hỏi tắt bong bóng: không cho lộ quá cỡ này
      CARD = [340, 300].freeze

      def bubble?
        able? && @side == 'bubble'
      end

      # Bong bóng nằm góc nào của cửa sổ khung chat: khung bung về phía rộng chỗ
      def corner
        spot = saved['spot'] || SPOT
        (spot['bottom'] ? 'b' : 't') + (spot['right'] ? 'r' : 'l')
      end

      # Cửa sổ có nền trong suốt không: chỉ cửa sổ của mình (window/Khung.cs) mới có, hộp thoại của SketchUp thì không
      def soft?
        false
      end

      # Khung xem ảnh, tệp đang mở: khung chat rộng ra, đóng thì về cỡ cũ. Bong bóng đứng nguyên
      def wide=(wanted)
        return if (@wide || false) == wanted

        @wide = wanted
        replace if bubble? && !@folded
      end

      # Ô cạnh bong bóng trang đang hiện: true là lời nhắn (chỉ lúc thu gọn), [rộng, cao] là bảng hỏi tắt bong bóng
      def note=(shown)
        shown = shown.zip(CARD).map { |v, most| v.to_i.clamp(1, most) } if shown.is_a?(Array)
        return if @note == shown

        card = @note.is_a?(Array) || shown.is_a?(Array)
        @note = shown
        replace if bubble? && (@folded || card)
      end

      # Vừa nhấn chuột xuống bong bóng: chuột chạy thì cửa sổ chạy theo, thả ra tại chỗ là bấm
      def grab(ratio)
        return unless bubble? && @window && @grab.nil?

        @ratio = ratio.to_f if ratio.to_f.positive?
        @grab = { at: WinWindow.pointer, box: WinWindow.rect(@window), moved: false }
        @puller = UI.start_timer(DRAG, true) { pull }
      end

      private

      def pull
        return drop unless WinWindow.mouse_down?

        x, y = WinWindow.pointer.zip(@grab[:at]).map { |now, start| now - start }
        @grab[:moved] ||= [x.abs, y.abs].max > pixels(SHAKE)
        left, top, right, bottom = @grab[:box]
        # Cửa sổ trong suốt tự chạy theo chuột (Khung.cs), ở đây chỉ chờ thả ra
        WinWindow.move(@window, left + x, top + y, right - left, bottom - top) if @grab[:moved] && !soft?
      rescue StandardError
        let_loose
      end

      def let_loose
        UI.stop_timer(@puller) if @puller
        @puller = @grab = nil
      end

      def drop
        moved = @grab[:moved] || soft?
        let_loose
        return fold(!@folded) unless moved

        remember_spot(round_box, @area) if @area
        @on_change.call
        replace
      end

      # Nhớ theo góc gần nhất, để vùng vẽ đổi cỡ thì bong bóng vẫn ở góc đó
      def remember_spot(box, area)
        right = box[0] + box[2] > area[0] + area[2]
        bottom = box[1] + box[3] > area[1] + area[3]
        x = right ? area[2] - box[2] : box[0] - area[0]
        y = bottom ? area[3] - box[3] : box[1] - area[1]
        scale = WinWindow.dpi(@window) / 96.0
        write('spot' => { 'x' => [x / scale, 0].max.round, 'y' => [y / scale, 0].max.round, 'right' => right, 'bottom' => bottom })
      end

      def replace
        return if @shrinking

        @placed = nil
        UI.start_timer(soft? ? SETTLE * 2 : SETTLE, false) { tick }
      end

      # Trang tự làm chuyển động: bung thì lộ hết cửa sổ trước, thu thì chờ trang thu xong mới cắt
      def fold_softly
        UI.stop_timer(@shrinking) if @shrinking
        @shrinking = nil
        if @folded
          @on_change.call
          @shrinking = UI.start_timer(SHRINK, false) do
            @shrinking = @placed = nil
            tick
          end
        else
          @placed = nil
          tick
          @on_change.call
        end
      end

      def follow_bubble(area)
        return if @grab

        now = WinWindow.rect(@window)
        # Vừa bắt đầu kéo, trang chưa kịp báo
        return if soft? && @placed && now != @placed && WinWindow.mouse_down?

        same = area == @area && @dpi == WinWindow.dpi(@window)
        @tries = 0 unless same && @placed
        return if same && now == @placed
        # Windows hoặc phần mềm cứ đổi cỡ thì đặt lại vài lần rồi chịu cỡ đó
        return @placed = now if (@tries += 1) > 3

        place_bubble(area)
      end

      def place_bubble(area)
        WinWindow.bare(@window, true)
        outer = WinWindow.rect(@window)
        inner = WinWindow.inside(@window)
        frame = [inner[0] - outer[0], inner[1] - outer[1], outer[2] - inner[2], outer[3] - inner[3]].map { |v| v + pad }
        width, height = bubble_size(area)
        size = [width + frame[0] + frame[2], height + frame[1] + frame[3]]
        put_bubble(area, size, frame)
        real = WinWindow.rect(@window)
        # Cửa sổ có cỡ nhỏ nhất riêng, nên có thể lớn hơn cỡ vừa xin
        real = [real[2] - real[0], real[3] - real[1]]
        put_bubble(area, real, frame) unless real == size
        return no_bubble unless WinWindow.cut(@window, bubble_shapes)

        @placed = WinWindow.rect(@window)
        @area = area
        @dpi = WinWindow.dpi(@window)
      end

      def put_bubble(area, size, frame)
        WinWindow.move(@window, *bubble_place(area, *size, frame), *size)
      end

      # Cỡ phần trong của cửa sổ: khung chat, khoảng hở, bong bóng
      def bubble_size(area)
        wide = area[2] - area[0]
        width = [[scaled(saved['width'] || Dock::WIDTH), (wide * Dock::MAX_PART).round].min, scaled(Dock::MIN_WIDTH)].max
        # Khung cao vừa chỗ trống tính từ bong bóng, để lúc bung ra bong bóng khỏi phải dời
        room = area[3] - area[1] - scaled(MARGIN)
        # Rộng tới chỗ trống tính từ bong bóng thôi, để bong bóng khỏi phải dời
        width = [width, [pixels(LOOK[0]), (wide * LOOK_PART).round, wide - scaled(MARGIN) - scaled((saved['spot'] || SPOT)['x'])].min].max if @wide
        height = [pixels((@wide ? LOOK[1] : TALL) + GAP + ROUND), room - scaled((saved['spot'] || SPOT)['y'])].min
        [width, [[height, pixels(SHORT + GAP + ROUND)].max, room - scaled(MARGIN)].min]
      end

      # Thu gọn thì bong bóng đứng đúng chỗ đã nhớ. Đang bung mà không đủ chỗ thì dời cả khung vào trong vùng vẽ
      def bubble_place(area, width, height, frame)
        spot = saved['spot'] || SPOT
        round = pixels(ROUND)
        x = keep(spot['right'] ? area[2] - scaled(spot['x']) - round : area[0] + scaled(spot['x']), area[0], area[2] - round)
        y = keep(spot['bottom'] ? area[3] - scaled(spot['y']) - round : area[1] + scaled(spot['y']), area[1], area[3] - round)
        left = spot['right'] ? x + round + frame[2] - width : x - frame[0]
        top = spot['bottom'] ? y + round + frame[3] - height : y - frame[1]
        return [left, top] if @folded

        edge = scaled(MARGIN)
        [keep(left, area[0] + edge - frame[0], area[2] - edge + frame[2] - width),
         keep(top, area[1] + edge - frame[1], area[3] - edge + frame[3] - height)]
      end

      # Không đủ chỗ cho cả hai đầu thì ưu tiên đầu dưới
      def keep(value, least, most)
        [[value, least].max, most].min
      end

      # Các hình được lộ ra, tính từ góc cửa sổ: [trái, trên, phải, dưới, bán kính góc]
      def bubble_shapes
        outer = WinWindow.rect(@window)
        round = round_box.each_with_index.map { |v, i| v - outer[i % 2] }
        # Cửa sổ trong suốt thì chỉ cần vuông bo góc: nút tắt nhỏ, chấm báo, bóng đổ ở góc khỏi bị cắt
        shapes = [[*round, soft? ? pixels(CORNER) - pad : pixels(ROUND) / 2]]
        box = content.each_with_index.map { |v, i| v - outer[i % 2] }
        room = pixels(ROUND + GAP)
        if @note.is_a?(Array)
          shapes << card_box(round)
        elsif @folded && @note
          shapes << note_box(round)
        end
        unless @folded
          corner[0] == 'b' ? box[3] -= room : box[1] += room
          shapes << [*box, pixels(CORNER)]
        end
        shapes.map { |left, top, right, bottom, radius| [left - pad, top - pad, right + pad, bottom + pad, radius + pad] }
      end

      # Bảng hỏi nằm cạnh bong bóng, ngang đáy (hoặc đỉnh) với nó
      def card_box(round)
        width, height = @note.map { |v| pixels(v) }
        top = corner[0] == 'b' ? round[3] - height : round[1]
        left = corner[1] == 'r' ? round[0] - pixels(GAP) - width : round[2] + pixels(GAP)
        [left, top, left + width, top + height, pixels(CORNER)]
      end

      def note_box(round)
        width, height = NOTE.map { |v| pixels(v) }
        top = (round[1] + round[3] - height) / 2
        left = corner[1] == 'r' ? round[0] - pixels(GAP) - width : round[2] + pixels(GAP)
        [left, top, left + width, top + height, height / 2]
      end

      # Bong bóng trên màn hình
      def round_box
        inner = content
        size = pixels(ROUND)
        left = corner[1] == 'r' ? inner[2] - size : inner[0]
        top = corner[0] == 'b' ? inner[3] - size : inner[1]
        [left, top, left + size, top + size]
      end

      # Phần trang vẽ, không kể khoảng nới cho bóng đổ
      def content
        left, top, right, bottom = WinWindow.inside(@window)
        [left + pad, top + pad, right - pad, bottom - pad]
      end

      def pad
        soft? ? pixels(PAD) : 0
      end

      # Điểm của trang ra điểm ảnh thật
      def pixels(value)
        (value * (@ratio || WinWindow.dpi(@window) / 96.0)).round
      end

      # Máy không cắt hình cửa sổ được: áp mép phải, không ghi nhớ
      def no_bubble
        WinWindow.bare(@window, false)
        @flat = true
        @folded = false
        @side = 'right'
        @placed = nil
        @on_fail.call('Máy này không làm được bong bóng nổi, nên khung chat áp mép phải.')
        @on_change.call
      end
    end
  end
end
