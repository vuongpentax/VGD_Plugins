# encoding: UTF-8
# Phần nối giả của 3ds Max và AutoCAD cho test_links.rb: nói đúng giao thức, không có phần mềm thật.
#   ruby dev/noi_gia.rb cad <tệp ghi>          mỗi dòng một tin ở stdin, stdout
#   ruby dev/noi_gia.rb max <tệp ghi> <khoá>   máy chủ HTTP, in ra số cổng
require 'json'
require 'socket'

$log = ARGV[1]
TEXT = { 'type' => 'string' }.freeze
TOOLS = [
  { 'name' => ARGV[0] == 'cad' ? 'cad_info' : 'scene_info', 'description' => 'Xem', 'inputSchema' => { 'type' => 'object', 'properties' => {}, 'required' => [] }, 'annotations' => { 'readOnlyHint' => true } },
  { 'name' => 'draw', 'description' => 'Vẽ', 'annotations' => { 'readOnlyHint' => false }, 'inputSchema' => { 'type' => 'object', 'required' => ['hinh'], 'properties' => {
    'hinh' => { 'type' => 'array', 'items' => { 'type' => 'object', 'properties' => { 'ten' => TEXT, 'thuoc_tinh' => { 'type' => 'object' } } } } } } },
  { 'name' => 'cho', 'description' => 'Chờ người dùng bấm', 'inputSchema' => { 'type' => 'object', 'properties' => { 'viec' => TEXT } }, 'annotations' => { 'readOnlyHint' => false } },
  { 'name' => 'chet', 'description' => 'Tắt ngang', 'inputSchema' => { 'type' => 'object', 'properties' => { 'viec' => TEXT } }, 'annotations' => { 'readOnlyHint' => true } }
].freeze

def note(*what)
  File.open($log, 'a:UTF-8') { |f| f.puts(JSON.generate(what)) }
end

# Khối nhận nil khi không trả lời
def answer(message, session)
  params = message['params'].to_h
  case message['method']
  when 'initialize' then { 'serverInfo' => { 'name' => 'gia' } }
  when 'tools/list' then { 'tools' => TOOLS }
  when 'tools/call'
    note('goi', params['name'], params['arguments'], session)
    exit!(1) if params['name'] == 'chet'
    return if params['name'] == 'cho'

    { 'content' => [{ 'type' => 'text', 'text' => "Đã làm #{params['name']}" }], 'isError' => false }
  end
end

if ARGV[0] == 'cad'
  $stdin.set_encoding('UTF-8')
  $stdout.set_encoding('UTF-8')
  note('mo')
  $stdin.each_line do |line|
    message = JSON.parse(line)
    note('huy', message['params']) if message['method'] == 'notifications/cancelled'
    result = message['id'] && answer(message, nil)
    $stdout.puts(JSON.generate('jsonrpc' => '2.0', 'id' => message['id'], 'result' => result)) if result
    $stdout.flush
  end
  note('dong')
else
  server = TCPServer.new('127.0.0.1', 0)
  $stdout.puts(server.addr[1])
  $stdout.flush
  loop do
    Thread.new(server.accept) do |socket|
      headers = {}
      socket.gets
      while (line = socket.gets.to_s.strip) != ''
        name, value = line.split(':', 2)
        headers[name.downcase] = value.strip
      end
      body = socket.read(headers['content-length'].to_i).force_encoding('UTF-8')
      if headers['authorization'] == "Bearer #{ARGV[2]}"
        result = answer(JSON.parse(body), headers['mcp-session-id'])
        if result
          body = JSON.generate('jsonrpc' => '2.0', 'id' => 1, 'result' => result)
          socket.write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
        else
          socket.write("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n: cho\n\n")
          note('huy') if socket.read(1).nil?
        end
      else
        note('sai khoa')
        socket.write("HTTP/1.1 401 Error\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
      end
      socket.close
    rescue SystemCallError
      note('huy')
    end
  end
end
