# encoding: UTF-8
require 'json'
require 'zlib'
require 'fileutils'

module VGD
  module ClaudeChat
    # Gói cài cho app Claude trên máy tính (.mcpb, là tệp zip có manifest.json và một chương trình Node nhỏ).
    # App Claude chỉ chạy được máy chủ công cụ dạng này trên máy, không nối thẳng vào địa chỉ 127.0.0.1.
    # Gói không chứa khoá: cầu nối (outside/bridge.js) tự đọc địa chỉ và khoá trong cài đặt của plugin mỗi lần gọi.
    module Mcpb
      class << self
        # Trả về đường dẫn gói vừa tạo
        def write(folder, tools, instructions)
          FileUtils.mkdir_p(folder)
          file = File.join(folder, "VGD_SketchUp_#{VERSION}.mcpb")
          File.binwrite(file, zip(files(tools, instructions)))
          file
        end

        def files(tools, instructions)
          { 'manifest.json' => JSON.pretty_generate(manifest(tools)),
            'server/index.js' => File.read(File.join(__dir__, 'outside', 'bridge.js'), encoding: 'UTF-8'),
            'server/tools.json' => JSON.generate('version' => VERSION, 'instructions' => instructions, 'tools' => tools) }
        end

        private

        def manifest(tools)
          { 'manifest_version' => '0.3', 'name' => Outside::NAME, 'display_name' => 'SketchUp (VGD Claude Chat)', 'version' => VERSION,
            'description' => 'Xem, đo, dựng và sửa model trong SketchUp đang mở trên máy này, qua plugin VGD Claude Chat.',
            'author' => { 'name' => 'VGD' },
            'server' => { 'type' => 'node', 'entry_point' => 'server/index.js',
                          'mcp_config' => { 'command' => 'node', 'args' => ['${__dirname}/server/index.js'], 'env' => {} } },
            'tools' => tools.map { |tool| { 'name' => tool['name'], 'description' => tool['description'] } }, 'tools_generated' => true,
            'compatibility' => { 'platforms' => ['win32'], 'runtimes' => { 'node' => '>=16.0.0' } } }
        end

        # Tệp zip không nén: vài chục KB nên khỏi cần. Theo đặc tả ZIP của PKWARE, tên tệp là UTF-8
        def zip(files)
          body = ''.b
          list = ''.b
          files.each do |name, text|
            data = text.dup.force_encoding('BINARY')
            facts = [20, 0x0800, 0, 0, 0x21, Zlib.crc32(data), data.bytesize, data.bytesize, name.bytesize, 0].pack('v5V3v2')
            list << ['PK', 1, 2, 20].pack('a2C2v') << facts << [0, 0, 0, 0, body.bytesize].pack('v3V2') << name.b
            body << ['PK', 3, 4].pack('a2C2') << facts << name.b << data
          end
          body + list + ['PK', 5, 6, 0, 0, files.size, files.size, list.bytesize, body.bytesize, 0].pack('a2C2v4V2v')
        end
      end
    end
  end
end
