# encoding: UTF-8
# Chương trình con nối một phần mềm Office với khung chat: rubyw --disable=gems noi.rb excel|word|ppt
# Chạy riêng để Office có đứng chờ hộp thoại thì khung chat vẫn không đứng theo. Mỗi dòng một tin JSON theo kiểu MCP, qua stdin và stdout. Bên kia đóng stdin là thoát.
# Quyền, đường dẫn đã xét ở office.rb và panel_tools.rb trước khi tới đây.
require 'json'
require File.join(__dir__, 'com.rb')
%w[excel word ppt].each { |name| require File.join(__dir__, "#{name}.rb") }

module VGD
  module OfficeLink
    PROGRAMS = { 'excel' => Excel, 'word' => Word, 'ppt' => PowerPoint }.freeze

    class << self
      def serve(id)
        $stdin.set_encoding('UTF-8')
        $stdout.binmode
        $stdout.sync = true
        program = PROGRAMS.fetch(id).new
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
        said("Office báo lỗi: #{program.send(:tidy, e)}", program)
      rescue StandardError => e
        said("Phần nối Office lỗi: #{e.class}: #{e.message}\n#{Array(e.backtrace).first}", program)
      end

      # Sửa dở rồi mới lỗi thì bản cũ đã cất, vẫn phải nói ra
      def said(words, program)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true, '_meta' => { 'sao' => program.copied }.compact }
      end
    end
  end
end

VGD::OfficeLink.serve(ARGV.first) if $PROGRAM_NAME == __FILE__
