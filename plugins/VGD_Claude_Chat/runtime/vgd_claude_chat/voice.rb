# encoding: UTF-8
require 'fiddle'

module VGD
  module ClaudeChat
    # Mở bảng nhập giọng nói của Windows (Win + H). Windows nghe và gõ chữ vào ô đang có con trỏ;
    # plugin không thu âm, không nhận âm thanh, không gửi gì đi.
    class Voice
      # Windows 11 bắt đầu từ bản dựng này. Tiếng Việt chỉ có trong giọng nói của Windows 11
      WINDOWS_11 = 22_000
      VIETNAMESE = 0x2A
      PRIMARY_LANGUAGE = 0x3FF
      # [mã phím, mã quét, phím mở rộng]
      WIN = [0x5B, 0x5B, 1].freeze
      KEY_H = [0x48, 0x23, 0].freeze
      KEY_UP = 2
      INPUT_KEYBOARD = 1
      INPUT_SIZE = 40

      PTR = Fiddle::TYPE_VOIDP
      INT = Fiddle::TYPE_INT
      LONG = Fiddle::TYPE_LONG_LONG

      class << self
        # state: ask (chưa đồng ý lần đầu), old (Windows cũ), on (đã gửi Win + H), manual (người dùng tự bấm Win + H)
        # language: vi, other (đã cài tiếng Việt nhưng đang chọn tiếng khác), missing (chưa cài), nil là không đọc được
        def start(agreed)
          return { 'state' => 'old' } if (number = build) && number < WINDOWS_11
          return { 'state' => 'ask' } unless agreed

          { 'state' => press ? 'on' : 'manual', 'language' => language }
        end

        # Số bản dựng của Windows, nil khi không đọc được
        def build
          info = [276].pack('L').ljust(276, "\0")
          call('ntdll', 'RtlGetVersion', [PTR], INT, info).zero? ? info.unpack('L4')[3] : nil
        rescue StandardError, LoadError
          nil
        end

        def language
          thread = call('user32', 'GetWindowThreadProcessId', [PTR, PTR], INT, call('user32', 'GetForegroundWindow', [], LONG), nil)
          return 'vi' if vietnamese?(call('user32', 'GetKeyboardLayout', [INT], LONG, thread))

          list = "\0".b * 8 * 64
          count = call('user32', 'GetKeyboardLayoutList', [INT, PTR], INT, 64, list)
          list.unpack("q#{count}").any? { |layout| vietnamese?(layout) } ? 'other' : 'missing'
        rescue StandardError, LoadError
          nil
        end

        def press
          send_keys([[WIN, 0], [KEY_H, 0], [KEY_H, KEY_UP], [WIN, KEY_UP]])
        rescue StandardError, LoadError
          false
        end

        # true khi Windows nhận đủ các phím
        def send_keys(keys)
          call('user32', 'SendInput', [INT, PTR, INT], INT, keys.size, keys.map { |key, up| input(key, up) }.join, INPUT_SIZE) == keys.size
        end

        # Một mục INPUT của Windows 64 bit
        def input(key, up)
          code, scan, extended = key
          [INPUT_KEYBOARD, code, scan, extended | up, 0, 0].pack('Lx4SSLLx4Qx8')
        end

        private

        def vietnamese?(layout)
          layout & PRIMARY_LANGUAGE == VIETNAMESE
        end

        def call(library, name, types, result, *args)
          @functions ||= {}
          @functions[name] ||= Fiddle::Function.new(Fiddle.dlopen(library)[name], types, result)
          @functions[name].call(*args)
        end
      end
    end
  end
end
