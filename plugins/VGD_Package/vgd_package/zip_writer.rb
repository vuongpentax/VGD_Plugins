# frozen_string_literal: true

require 'zlib'

module VGD
  module Pack
    # Ghi file .zip bằng thư viện chuẩn của Ruby (Zlib), không phụ thuộc gem hay lệnh ngoài.
    module ZipWriter
      module_function

      # entries: [[tên trong zip (dùng '/'), đường dẫn file], ...]; đọc từng file một để không giữ cả bộ trong bộ nhớ.
      def write(path, entries)
        central = String.new(encoding: Encoding::BINARY)
        File.open(path, 'wb') do |file|
          entries.each do |name, data|
            data = File.binread(data)
            name_bytes = name.encode('UTF-8').b
            crc = Zlib.crc32(data)
            deflater = Zlib::Deflate.new(Zlib::DEFAULT_COMPRESSION, -Zlib::MAX_WBITS)
            packed = deflater.deflate(data, Zlib::FINISH)
            deflater.close
            offset = file.pos
            file.write([0x04034b50, 20, 0x0800, 8, 0, 0x21, crc, packed.bytesize, data.bytesize, name_bytes.bytesize, 0].pack('VvvvvvVVVvv'))
            file.write(name_bytes, packed)
            central << [0x02014b50, 20, 20, 0x0800, 8, 0, 0x21, crc, packed.bytesize, data.bytesize,
                        name_bytes.bytesize, 0, 0, 0, 0, 0, offset].pack('VvvvvvvVVVvvvvvVV') << name_bytes
          end
          start = file.pos
          file.write(central)
          file.write([0x06054b50, 0, 0, entries.size, entries.size, central.bytesize, start, 0].pack('VvvvvVVv'))
        end
        path
      end
    end
  end
end
