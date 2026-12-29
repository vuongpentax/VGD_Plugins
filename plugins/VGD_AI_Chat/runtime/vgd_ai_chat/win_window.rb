# encoding: UTF-8
require 'fiddle'

module VGD
  module AiChat
    # Hỏi Windows vị trí các cửa sổ của chính SketchUp này, và dời cửa sổ khung chat. Số đo là điểm ảnh trên màn hình.
    # Chỉ dời và cắt hình cửa sổ khung chat. Không đổi gì ở cửa sổ SketchUp, tray, registry; không gắn hàm gọi ngược vào Windows.
    module WinWindow
      INT = Fiddle::TYPE_INT
      PTR = Fiddle::TYPE_VOIDP
      LONG = Fiddle::TYPE_LONG_LONG
      ROOT_OWNER = 3
      OWNER = 4
      # SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER: không giành con trỏ, không đổi cửa sổ nào nằm trên
      QUIET = 0x0004 | 0x0010 | 0x0200
      MAX_WINDOWS = 3000
      STYLE = -16
      # WS_CAPTION | WS_THICKFRAME
      FRAME = 0x00C00000 | 0x00040000

      class << self
        # Cho chương trình khác đưa cửa sổ của nó lên trước, tới lần bấm chuột, gõ phím kế tiếp
        def let_front
          call('AllowSetForegroundWindow', [INT], INT, -1)
        end

        def usable?
          return @usable unless @usable.nil?

          @usable = call('IsWindow', [LONG], INT, 0).zero?
        rescue StandardError, LoadError
          @usable = false
        end

        # Cửa sổ đang hiện của tiến trình này, có đúng tiêu đề
        def find(title)
          each_child(0, title) { |window| return window if ours?(window) && shown?(window) }
          nil
        end

        # Cửa sổ chính mà khung chat thuộc về
        def main_of(window)
          root = call('GetAncestor', [LONG, INT], LONG, window, ROOT_OWNER)
          return root unless root.zero? || root == window

          # Bản SketchUp không ghi chủ của hộp thoại: lấy cửa sổ lớn nhất
          best = nil
          each_child(0) { |w| best = w if w != window && ours?(w) && shown?(w) && call('GetWindow', [LONG, INT], LONG, w, OWNER).zero? && (best.nil? || area(w) > area(best)) }
          best
        end

        # Cửa sổ con đang hiện có đúng một trong các cỡ [rộng, cao]
        def child_sized(parent, sizes)
          waiting = [parent]
          seen = 0
          until waiting.empty? || seen > MAX_WINDOWS
            each_child(waiting.shift) do |window|
              seen += 1
              next unless shown?(window)
              return window if fits?(rect(window), sizes)

              waiting << window
            end
          end
          nil
        end

        def fits?(box, sizes)
          !box.nil? && sizes.any? { |w, h| (box[2] - box[0] - w).abs <= 2 && (box[3] - box[1] - h).abs <= 2 }
        end

        def alive?(window)
          call('IsWindow', [LONG], INT, window) != 0
        end

        def shown?(window)
          call('IsWindowVisible', [LONG], INT, window) != 0
        end

        def minimized?(window)
          call('IsIconic', [LONG], INT, window) != 0
        end

        # Đang phóng to hay thu nhỏ thì trả về cỡ thường, không giành con trỏ
        def upright(window)
          return if %w[IsZoomed IsIconic].all? { |name| call(name, [LONG], INT, window).zero? }

          # SW_SHOWNOACTIVATE
          call('ShowWindow', [LONG, INT], INT, window, 4)
        end

        # [trái, trên, phải, dưới] kể cả khung viền
        def rect(window)
          box = "\0".b * 16
          call('GetWindowRect', [LONG, PTR], INT, window, box).zero? ? nil : box.unpack('l4')
        end

        # Phần bên trong khung viền
        def inside(window)
          box = "\0".b * 16
          corner = "\0".b * 8
          return if call('GetClientRect', [LONG, PTR], INT, window, box).zero? || call('ClientToScreen', [LONG, PTR], INT, window, corner).zero?

          left, top = corner.unpack('l2')
          _, _, width, height = box.unpack('l4')
          [left, top, left + width, top + height]
        end

        # 96 là cỡ hiển thị 100%
        def dpi(window)
          number = call('GetDpiForWindow', [LONG], INT, window)
          number.positive? ? number : 96
        rescue StandardError
          # Windows 10 đời đầu chưa có hàm này
          (96 * UI.scale_factor).round
        end

        def move(window, left, top, width, height)
          call('SetWindowPos', [LONG, LONG, INT, INT, INT, INT, INT], INT, window, 0, left, top, width, height, QUIET) != 0
        end

        # Chỉ để lộ một phần cửa sổ, phần còn lại không hiện và không nhận chuột. nil: lộ lại hết. box tính từ góc cửa sổ
        def clip(window, box)
          region = box ? call('CreateRectRgn', [INT] * 4, LONG, *box, library: 'gdi32') : 0
          return false if box && region.zero?
          return true unless call('SetWindowRgn', [LONG, LONG, INT], INT, window, region, 1).zero?

          # Đặt không được thì vùng vẫn là của mình, phải tự bỏ
          call('DeleteObject', [LONG], INT, region, library: 'gdi32') if box
          false
        end

        # Chỉ để lộ mấy hình bo góc [trái, trên, phải, dưới, bán kính], tính từ góc cửa sổ
        def cut(window, shapes)
          whole = nil
          shapes.each do |left, top, right, bottom, radius|
            # Windows bỏ một điểm ảnh cuối ở bên phải và bên dưới của hình bo góc
            part = call('CreateRoundRectRgn', [INT] * 6, LONG, left, top, right + 1, bottom + 1, radius * 2, radius * 2, library: 'gdi32')
            next whole = part if whole.nil?

            call('CombineRgn', [LONG, LONG, LONG, INT], INT, whole, whole, part, 2, library: 'gdi32')
            call('DeleteObject', [LONG], INT, part, library: 'gdi32')
          end
          return true unless whole.to_i.zero? || call('SetWindowRgn', [LONG, LONG, INT], INT, window, whole, 1).zero?

          call('DeleteObject', [LONG], INT, whole, library: 'gdi32') unless whole.to_i.zero?
          false
        end

        # Bỏ hoặc trả lại thanh tiêu đề và viền. Chỉ cắt hình thì chưa đủ: Windows vẽ hai thứ đó ở lớp riêng, hình cắt không tới
        def bare(window, wanted)
          @frames ||= {}
          style = call('GetWindowLongPtrW', [LONG, INT], LONG, window, STYLE)
          frame = wanted ? style & FRAME : @frames[window].to_i
          return if frame.zero? || (!wanted && (style & FRAME) == frame)

          @frames[window] = frame
          call('SetWindowLongPtrW', [LONG, INT, LONG], LONG, window, STYLE, wanted ? style & ~FRAME : style | frame)
          # SWP_NOSIZE | SWP_NOMOVE | SWP_FRAMECHANGED
          call('SetWindowPos', [LONG, LONG, INT, INT, INT, INT, INT], INT, window, 0, 0, 0, 0, 0, QUIET | 0x0001 | 0x0002 | 0x0020)
        end

        # Chỗ con trỏ chuột trên màn hình
        def pointer
          point = "\0".b * 8
          call('GetCursorPos', [PTR], INT, point)
          point.unpack('l2')
        end

        # Nút trái hoặc nút phải chuột (người thuận tay trái đổi nút)
        def mouse_down?
          [1, 2].any? { |key| call('GetAsyncKeyState', [INT], INT, key) & 0x8000 != 0 }
        end

        def on_screen?(box)
          !call('MonitorFromRect', [PTR, INT], LONG, box.pack('l4'), 0).zero?
        end

        private

        def each_child(parent, title = nil)
          name = title && "#{title}\0".encode('UTF-16LE').b
          window = 0
          MAX_WINDOWS.times do
            window = call('FindWindowExW', [LONG, LONG, PTR, PTR], LONG, parent, window, nil, name)
            break if window.zero?

            yield window
          end
        end

        def ours?(window)
          pid = "\0".b * 4
          call('GetWindowThreadProcessId', [LONG, PTR], INT, window, pid)
          pid.unpack1('L') == Process.pid
        end

        def area(window)
          left, top, right, bottom = rect(window)
          (right - left) * (bottom - top)
        end

        def call(name, types, result, *args, library: 'user32')
          @functions ||= {}
          @functions[name] ||= Fiddle::Function.new(Fiddle.dlopen(library)[name], types, result)
          @functions[name].call(*args)
        end
      end
    end
  end
end
