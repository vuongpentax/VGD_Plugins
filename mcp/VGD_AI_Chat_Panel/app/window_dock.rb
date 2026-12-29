# encoding: UTF-8

module VGD
  module AiChat
    class << WinWindow
      # Số tiến trình của cửa sổ đang ở trước mặt người dùng, 0 là không có
      def front_process
        window = call('GetForegroundWindow', [], WinWindow::LONG)
        return 0 if window.zero?

        pid = "\0".b * 4
        call('GetWindowThreadProcessId', [WinWindow::LONG, WinWindow::PTR], WinWindow::INT, window, pid)
        pid.unpack1('L')
      end

      # Phần dùng được, không kể thanh tác vụ, của màn hình có điểm này; điểm nằm ngoài thì màn hình gần nhất
      def work_area(x, y)
        # MONITOR_DEFAULTTONEAREST; điểm truyền nguyên trong một số 64 bit
        monitor = call('MonitorFromPoint', [WinWindow::LONG, WinWindow::INT], WinWindow::LONG, [x, y].pack('l2').unpack1('q'), 2)
        info = [40].pack('L').ljust(40, "\0")
        call('GetMonitorInfoW', [WinWindow::LONG, WinWindow::PTR], WinWindow::INT, monitor, info).zero? ? nil : info[20, 16].unpack('l4')
      end

      # Hỏi vị trí theo điểm ảnh thật; không khai thì Windows trả số đã co theo tỉ lệ màn hình
      def sharp!
        call('SetProcessDpiAwarenessContext', [WinWindow::LONG], WinWindow::INT, -4)
      rescue StandardError
        call('SetProcessDPIAware', [], WinWindow::INT)
      end
    end

    # Bong bóng chung nổi trên màn hình, không theo phần mềm nào: mọi chỗ đặt trong dock.rb, bubble.rb tính theo màn hình thay cho vùng vẽ
    class ScreenDock < Dock
      KEY = 'tray_chung'.freeze

      # window: số cửa sổ khung chat (window/Khung.cs)
      def initialize(window, on_change, on_fail)
        @own = window
        super('', on_change: on_change, on_fail: on_fail)
      end

      def soft?
        true
      end

      private

      def default_side
        'bubble'
      end

      def saved
        @saved ||= Store.settings[KEY].to_h
      end

      def write(changes)
        Store.save_setting(KEY, @saved = saved.merge(changes))
      end

      def find_window
        @window ||= (@own if WinWindow.alive?(@own))
      end

      def attached?
        fresh = @window.nil?
        @main = find_window
        return @misses = 0 unless @main

        remember_free if fresh && saved['free'].nil?
        true
      end

      # Điểm cho biết đang ở màn hình nào
      def drawing_area
        @point ||= saved['man'] || middle(WinWindow.rect(@window))
        WinWindow.work_area(*@point)
      end

      def middle(box)
        [(box[0] + box[2]) / 2, (box[1] + box[3]) / 2]
      end

      # Thả bong bóng ở màn hình nào thì từ đó tính theo màn hình đó
      def remember_spot(box, _area)
        write('man' => @point = middle(box))
        super(box, WinWindow.work_area(*@point))
      end

      def take(wanted)
        write('man' => @point = middle(WinWindow.rect(@window))) if @side == 'free' && find_window
        super
      end
    end
  end
end
