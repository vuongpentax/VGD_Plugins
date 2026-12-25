# encoding: UTF-8
require 'fiddle'

module VGD
  module ClaudeChat
    # Giữ một khoá trên máy, mã hoá bằng tài khoản Windows đang đăng nhập (DPAPI): chép file sang máy khác hay tài khoản khác thì không mở được.
    # Khoá không bao giờ được đưa vào nhật ký, khung chat, câu báo lỗi hay cho bot.
    module KeyBox
      NAME = 'khoa_kho.bin'
      # Không hiện hộp thoại nào của Windows
      SILENT = 1

      class << self
        def save(text)
          sealed = crypt('CryptProtectData', text.b)
          raise 'Windows không mã hoá được khoá.' unless sealed

          draft = "#{file}.#{Process.pid}.tmp"
          File.binwrite(draft, sealed)
          File.rename(draft, file)
        end

        # nil khi chưa có, hoặc không mở được (file từ máy khác)
        def read
          crypt('CryptUnprotectData', File.binread(file))&.force_encoding('UTF-8') if saved?
        rescue SystemCallError
          nil
        end

        def saved?
          File.file?(file)
        end

        def delete
          FileUtils.rm_f(file)
        end

        private

        def file
          File.join(Store.root, NAME)
        end

        # Hai hàm của Windows cùng một dạng tham số. Khối dữ liệu là [độ dài, địa chỉ]
        def crypt(name, bytes)
          pointer = Fiddle::TYPE_VOIDP
          source = Fiddle::Pointer[bytes]
          input = [bytes.bytesize, source.to_i].pack('Qj')
          output = "\0".b * 16
          call = Fiddle::Function.new(Fiddle.dlopen('crypt32')[name], [pointer, pointer, pointer, pointer, pointer, Fiddle::TYPE_INT, pointer], Fiddle::TYPE_INT)
          return if call.call(input, nil, nil, nil, nil, SILENT, output).zero?

          size, address = output.unpack('Qj')
          size &= 0xffffffff
          result = Fiddle::Pointer.new(address)[0, size]
          Fiddle::Function.new(Fiddle.dlopen('kernel32')['LocalFree'], [pointer], pointer).call(address)
          result
        end
      end
    end
  end
end
