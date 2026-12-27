# encoding: UTF-8

module VGD
  module AiChat
    class << WinWindow
      # Cửa sổ chính của tiến trình khác: cái lớn nhất đang hiện, không thuộc về cửa sổ nào
      def biggest_of(pid)
        best = nil
        each_child(0) { |w| best = w if process_of(w) == pid && shown?(w) && call('GetWindow', [WinWindow::LONG, WinWindow::INT], WinWindow::LONG, w, WinWindow::OWNER).zero? && (best.nil? || area(w) > area(best)) }
        best
      end

      # Cửa sổ con đang hiện, đúng tên loại của Windows, tìm qua mọi lớp
      def child_named(parent, wanted)
        waiting = [parent]
        seen = 0
        until waiting.empty? || seen > WinWindow::MAX_WINDOWS
          each_child(waiting.shift) do |window|
            seen += 1
            next unless shown?(window)
            return window if class_of(window).casecmp?(wanted)

            waiting << window
          end
        end
        nil
      end

      # Hỏi vị trí theo điểm ảnh thật, như SketchUp; không khai thì Windows trả số đã co theo tỉ lệ màn hình
      def sharp!
        call('SetProcessDpiAwarenessContext', [WinWindow::LONG], WinWindow::INT, -4)
      rescue StandardError
        call('SetProcessDPIAware', [], WinWindow::INT)
      end

      private

      def process_of(window)
        pid = "\0".b * 4
        call('GetWindowThreadProcessId', [WinWindow::LONG, WinWindow::PTR], WinWindow::INT, window, pid)
        pid.unpack1('L')
      end

      def class_of(window)
        name = "\0".b * 160
        size = call('GetClassNameW', [WinWindow::LONG, WinWindow::PTR, WinWindow::INT], WinWindow::INT, window, name, 80)
        name[0, size * 2].force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace)
      end
    end

    # Khung là một cửa sổ riêng (window/): áp vào mép vùng vẽ của AutoCAD, vùng nhìn của 3ds Max như khung trong SketchUp áp vào vùng vẽ (dock.rb)
    class WindowDock < Dock
      class << self
        # Chỗ của vùng nhìn trong cửa sổ 3ds Max [trái, trên, rộng, cao], do 3ds Max báo qua stdin
        attr_accessor :area
      end

      # app: phần mềm. pid: tiến trình của nó. window: số cửa sổ khung chat, 0 là khung nằm trong phần mềm rồi
      def self.maker(app, pid, window)
        return if window.zero?

        ->(on_change, on_fail) { new(app, pid, window, on_change, on_fail) }
      end

      def initialize(app, pid, window, on_change, on_fail)
        @key = "tray_#{app}"
        @pid = pid
        @own = window
        super('', on_change: on_change, on_fail: on_fail)
      end

      private

      def saved
        @saved ||= Store.settings[@key].to_h
      end

      def write(changes)
        Store.save_setting(@key, @saved = saved.merge(changes))
      end

      def find_window
        @window ||= (@own if WinWindow.alive?(@own))
      end

      # Khung và phần mềm là hai tiến trình khác nhau, nên biết trước cả hai cửa sổ, khỏi tìm theo tiêu đề
      def attached?
        fresh = @window.nil?
        @main = WinWindow.biggest_of(@pid) unless @main && WinWindow.alive?(@main)
        find_window
        unless @main && @window
          @misses += 1
          fail if @misses > PATIENCE
          return false
        end
        remember_free if fresh && saved['free'].nil?
        @misses = 0
        true
      end

      # Vùng vẽ của AutoCAD là cửa sổ con MDIClient; thanh thẻ và dòng lệnh nằm ngoài nó
      def drawing_area
        return views(WindowDock.area) if WindowDock.area

        now = Time.now
        if @view.nil? || !WinWindow.alive?(@view) || @look_at.nil? || now > @look_at
          @look_at = now + LOOK
          @view = WinWindow.child_named(@main, 'MDIClient')
        end
        @view ? WinWindow.rect(@view) : WinWindow.inside(@main)
      end

      def views(area)
        left, top = WinWindow.inside(@main)
        [left + area[0], top + area[1], left + area[0] + area[2], top + area[1] + area[3]]
      end
    end
  end
end
