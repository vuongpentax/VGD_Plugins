# encoding: UTF-8
require 'fiddle'

module VGD
  module AiChat
    # Xem chương trình nào đang gọi vào một cổng trên máy này. Cổng cho bong bóng chung (desk.rb) chỉ nhận đúng chương trình đã cài của nó,
    # vì đường đó không tự hỏi người dùng mà để bong bóng hỏi; chương trình khác thì đi đường cho Claude bên ngoài, có ô hỏi.
    module Peer
      INT = Fiddle::TYPE_INT
      PTR = Fiddle::TYPE_VOIDP
      LONG = Fiddle::TYPE_LONG_LONG
      IPV4 = 2
      TABLE_WITH_PID = 5

      class << self
        # Chỗ cài bong bóng chung (mcp/VGD_AI_Chat_Panel)
        def folder
          File.join(ENV['LOCALAPPDATA'].to_s.dup.force_encoding('UTF-8').tr('\\', '/'), Links::PROGRAM)
        end

        def window_program
          File.join(folder, 'VGD_AI_Chat.exe')
        end

        # Phần chat của bong bóng chạy bằng Ruby đi kèm
        def chat_program
          File.join(folder, 'ruby', 'bin', 'rubyw.exe')
        end

        # socket: kết nối vừa nhận ở cổng port
        def panel?(socket, port)
          file = path_of(owner(socket.peeraddr(false)[1], port))
          !file.nil? && File.identical?(file, chat_program)
        rescue StandardError, LoadError
          false
        end

        private

        # Số tiến trình giữ đầu gọi của kết nối: cổng của nó là from, nối tới cổng to
        def owner(from, to)
          table = connections
          count = table.unpack1('L')
          count.times do |i|
            _, _, mine, _, other, pid = table[4 + i * 24, 24].unpack('L6')
            return pid if port_of(mine) == from && port_of(other) == to
          end
          nil
        end

        # Windows ghi số cổng theo thứ tự byte của mạng
        def port_of(value)
          [value & 0xFFFF].pack('S').unpack1('n')
        end

        def connections
          size = [65_536].pack('L')
          5.times do
            table = "\0".b * size.unpack1('L')
            code = call('iphlpapi', 'GetExtendedTcpTable', [PTR, PTR, INT, INT, INT, INT], INT, table, size, 0, IPV4, TABLE_WITH_PID, 0)
            return table if code.zero?
          end
          raise 'Không hỏi được danh sách kết nối'
        end

        def path_of(pid)
          return if pid.nil?

          # PROCESS_QUERY_LIMITED_INFORMATION
          handle = call('kernel32', 'OpenProcess', [INT, INT, INT], LONG, 0x1000, 0, pid)
          return if handle.zero?

          begin
            name = "\0".b * 2 * 32_768
            size = [32_768].pack('L')
            return if call('kernel32', 'QueryFullProcessImageNameW', [LONG, INT, PTR, PTR], INT, handle, 0, name, size).zero?

            name[0, size.unpack1('L') * 2].force_encoding('UTF-16LE').encode('UTF-8')
          ensure
            call('kernel32', 'CloseHandle', [LONG], INT, handle)
          end
        end

        def call(library, name, types, result, *args)
          (@functions ||= {})[name] ||= Fiddle::Function.new(Fiddle.dlopen(library)[name], types, result)
          @functions[name].call(*args)
        end
      end
    end
  end
end
