# encoding: UTF-8
# Chương trình con nối một phần mềm với khung chat: rubyw --disable=gems noi.rb excel|word|ppt|corel|illus|ps|arch
# Chạy riêng để phần mềm đó có đứng chờ hộp thoại thì khung chat vẫn không đứng theo. Mỗi dòng một tin JSON theo kiểu MCP, qua stdin và stdout. Bên kia đóng stdin là thoát.
# Quyền, đường dẫn đã xét ở office.rb, design.rb và panel_tools.rb trước khi tới đây.
require 'json'
require File.join(__dir__, 'com.rb')

module VGD
  module OfficeLink
    # Mã => [tệp, tên lớp]. Chỉ nạp phần mềm được gọi
    PROGRAMS = { 'excel' => ['excel.rb', :Excel], 'word' => ['word.rb', :Word], 'ppt' => ['ppt.rb', :PowerPoint], 'corel' => ['../design/corel.rb', :Corel],
                 'illus' => ['../design/adobe.rb', :Illustrator], 'ps' => ['../design/adobe.rb', :Photoshop], 'arch' => ['../design/archicad.rb', :Archicad] }.freeze

    class << self
      def load_program(id)
        file, name = PROGRAMS.fetch(id)
        require File.expand_path(file, __dir__)
        const_get(name)
      end

      def serve(id)
        $stdin.set_encoding('UTF-8')
        $stdout.binmode
        $stdout.sync = true
        program = load_program(id).new
        while (line = $stdin.gets)
          message = JSON.parse(line)
          next unless message['id']

          result = message['method'] == 'tools/call' ? answer(program, message['params']) : {}
          $stdout.write("#{JSON.generate('jsonrpc' => '2.0', 'id' => message['id'], 'result' => result)}\n".b)
        end
      end

      def answer(program, params)
        meta = params['_meta'].to_h
        done = program.call(params['name'], params['arguments'].to_h, meta['luot'], meta['kho'])
        found = done['result']
        content = found['anh'] ? { 'type' => 'image', 'data' => found['anh'], 'mimeType' => found['kieu'] } : { 'type' => 'text', 'text' => JSON.generate(found) }
        { 'content' => [content], 'isError' => false, '_meta' => { 'sao' => done['sao'] }.compact }
      rescue No => e
        said(e.message, program)
      rescue WIN32OLERuntimeError => e
        said("#{program.label} báo lỗi: #{program.send(:tidy, e)}", program)
      rescue StandardError => e
        said("Phần nối #{program.label} lỗi: #{e.class}: #{e.message}\n#{Array(e.backtrace).first}", program)
      end

      # Sửa dở rồi mới lỗi thì bản cũ đã cất, vẫn phải nói ra
      def said(words, program)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true, '_meta' => { 'sao' => program.copied }.compact }
      end
    end
  end
end

VGD::OfficeLink.serve(ARGV.first) if $PROGRAM_NAME == __FILE__
