# encoding: UTF-8
require 'fiddle'

module VGD
  module AiChat
    module PhoneLink
      # Gọi HTTPS bằng WinHTTP có sẵn trong Windows: dùng đúng kho chứng chỉ và proxy của máy, nên gói cài không phải kèm OpenSSL.
      # Hàm của WinHTTP đứng chờ, nên chỉ gọi ở luồng phụ. Fiddle nhả khoá của Ruby trong lúc chờ, khung chat vẫn chạy.
      class Web
        # Không tới được máy chủ. Không bao giờ ghi địa chỉ vào lỗi, vì mã bot nằm trong địa chỉ
        class Unreachable < StandardError; end

        PTR = Fiddle::TYPE_VOIDP
        INT = Fiddle::TYPE_INT
        AUTOMATIC_PROXY = 4
        SECURE = 0x00800000
        STATUS_AS_NUMBER = 19 | 0x20000000
        REDIRECT_POLICY = 88
        NEVER = 0
        # Theo địa chỉ chuyển tiếp, trừ khi nó bỏ https
        SAFE_ONLY = 1
        CONNECT_MS = 15_000
        # Gửi video lên thì chờ theo cỡ, mạng chậm tới chừng này byte mỗi mili giây vẫn kịp
        UPLOAD = 50
        # Trả lời dài hơn chừng này thì bỏ
        MOST = 25_000_000

        # base: "https://tên máy", hoặc kèm cổng. follow: theo địa chỉ chuyển tiếp, chỉ dùng khi trong lời gọi không có gì bí mật (GitHub đưa tệp qua máy khác)
        def initialize(base, follow: false)
          @follow = follow
          @secure = base.start_with?('https://')
          @host, port = base.sub(%r{\Ahttps?://}, '').split(':')
          @port = (port || (@secure ? 443 : 80)).to_i
        end

        # wait: chờ trả lời tối đa chừng này giây. most: nhận tối đa chừng này byte. Trả [mã, nội dung]
        def request(verb, path, type, body, wait, most = MOST)
          session = keep(call('WinHttpOpen', [PTR, INT, PTR, PTR, INT], PTR, wide('VGD-AI-Chat'), AUTOMATIC_PROXY, nil, nil, 0))
          call('WinHttpSetTimeouts', [PTR, INT, INT, INT, INT], INT, session, CONNECT_MS, CONNECT_MS, [CONNECT_MS * 4, body.to_s.bytesize / UPLOAD].max, (wait * 1000).to_i)
          server = keep(call('WinHttpConnect', [PTR, PTR, INT, INT], PTR, session, wide(@host), @port, 0))
          asked = keep(call('WinHttpOpenRequest', [PTR, PTR, PTR, PTR, PTR, PTR, INT], PTR, server, wide(verb), wide(path), nil, nil, nil, @secure ? SECURE : 0))
          good(call('WinHttpSetOption', [PTR, INT, PTR, INT], INT, asked, REDIRECT_POLICY, [@follow ? SAFE_ONLY : NEVER].pack('L'), 4))
          heads = type ? "Content-Type: #{type}\r\n" : ''
          body = body.to_s.b
          good(call('WinHttpSendRequest', [PTR, PTR, INT, PTR, INT, INT, Fiddle::TYPE_LONG_LONG], INT, asked, wide(heads), heads.size, body, body.bytesize, body.bytesize, 0))
          good(call('WinHttpReceiveResponse', [PTR, PTR], INT, asked, nil))
          [status(asked), read(asked, most)]
        ensure
          # Chỉ đóng ở đúng luồng đã mở: Microsoft dặn đừng đóng tay cầm khi luồng khác còn đang chờ trên nó
          [asked, server, session].compact.each { |handle| call('WinHttpCloseHandle', [PTR], INT, handle) }
        end

        private

        def status(asked)
          number = "\0".b * 4
          size = [4].pack('L')
          good(call('WinHttpQueryHeaders', [PTR, INT, PTR, PTR, PTR, PTR], INT, asked, STATUS_AS_NUMBER, nil, number, size, nil))
          number.unpack1('L')
        end

        def read(asked, most)
          whole = ''.b
          part = "\0".b * 65_536
          loop do
            got = "\0".b * 4
            good(call('WinHttpReadData', [PTR, PTR, INT, PTR], INT, asked, part, part.bytesize, got))
            count = got.unpack1('L')
            return whole if count.zero?

            whole << part.byteslice(0, count)
            raise Unreachable, 'Trả lời quá dài' if whole.bytesize > most
          end
        end

        def keep(handle)
          raise Unreachable, "Lỗi mạng #{Fiddle.win32_last_error}" if handle.to_i.zero?

          handle.to_i
        end

        def good(result)
          raise Unreachable, "Lỗi mạng #{Fiddle.win32_last_error}" if result.zero?
        end

        def call(name, types, result, *args)
          self.class.function(name, types, result).call(*args)
        end

        def wide(text)
          "#{text}\0".encode('UTF-16LE').b
        end

        class << self
          def function(name, types, result)
            (@functions ||= {})[name] ||= Fiddle::Function.new((@dll ||= Fiddle.dlopen('winhttp'))[name], types, result)
          end
        end
      end

      # Bao nhiêu giây rồi không ai đụng chuột, bàn phím của máy này
      module Idle
        class << self
          def seconds
            info = [8, 0].pack('L2')
            raise "Windows không cho biết (#{Fiddle.win32_last_error})" if function('user32', 'GetLastInputInfo', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT).call(info).zero?

            # Đồng hồ 32 bit của Windows quay về 0 sau 49 ngày
            ((function('kernel32', 'GetTickCount', [], Fiddle::TYPE_INT).call - info.unpack('L2')[1]) % 2**32) / 1000.0
          end

          private

          def function(dll, name, types, result)
            (@functions ||= {})[name] ||= Fiddle::Function.new(Fiddle.dlopen(dll)[name], types, result)
          end
        end
      end

      # Khoá dữ liệu bằng DPAPI: chỉ đúng tài khoản Windows này trên máy này mở ra được, chép tệp qua máy khác là vô dụng
      module Secret
        NO_WINDOW = 1

        class << self
          def lock(text)
            [crypt('CryptProtectData', text.b)].pack('m0')
          end

          # nil là không mở được
          def unlock(text)
            crypt('CryptUnprotectData', text.to_s.unpack1('m'))
          rescue StandardError
            nil
          end

          private

          def crypt(name, bytes)
            type = Fiddle::TYPE_VOIDP
            made = "\0".b * 16
            done = Fiddle::Function.new(Fiddle.dlopen('crypt32')[name], [type, type, type, type, type, Fiddle::TYPE_INT, type], Fiddle::TYPE_INT)
                                   .call(blob(bytes), nil, blob('VGD AI Chat dien thoai'.b), nil, nil, NO_WINDOW, made)
            raise "Windows không khoá được dữ liệu (#{Fiddle.win32_last_error})" if done.zero?

            size, place = made.unpack('Lx4Q')
            found = Fiddle::Pointer.new(place)[0, size]
            Fiddle::Function.new(Fiddle.dlopen('kernel32')['LocalFree'], [type], type).call(place)
            found
          end

          # DATA_BLOB. Giữ lại chuỗi để bộ dọn rác không lấy mất trong lúc gọi
          def blob(bytes)
            (@held ||= []).push(bytes).shift(@held.size > 8 ? 1 : 0)
            [bytes.bytesize, Fiddle::Pointer[bytes].to_i].pack('Lx4Q')
          end
        end
      end
    end
  end
end
