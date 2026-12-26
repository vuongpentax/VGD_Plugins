# encoding: UTF-8
require 'socket'
require 'json'
require 'securerandom'

module VGD
  module ClaudeChat
    # Cổng nối giữa Claude Code và cửa sổ SketchUp này (MCP qua HTTP).
    # Chỉ nghe trong máy (127.0.0.1), cổng tự chọn, mỗi lượt chat một mã bí mật mới.
    # Chạy bằng tick trên luồng chính, vì API SketchUp không gọi được từ luồng khác.
    class McpServer
      PING_SECONDS = 10
      MAX_REQUEST = 50_000_000
      Client = Struct.new(:socket, :buffer, :at)
      Waiting = Struct.new(:socket, :id, :ping_at)

      attr_reader :port, :token

      # tools: đối tượng có list và call(name, args) { |content| ... }
      def initialize(tools)
        @tools = tools
        @token = new_token
        @server = TCPServer.new('127.0.0.1', 0)
        @port = @server.addr[1]
        @clients = []
        @waiting = []
      end

      def url
        "http://127.0.0.1:#{@port}/mcp"
      end

      # Chỗ Claude Code báo trước mỗi lần chạy lệnh hoặc ghi file
      def hook_url
        "http://127.0.0.1:#{@port}/hook"
      end

      def tick
        accept_clients
        @clients.dup.each { |client| read_client(client) }
        ping_waiting
      end

      # Mỗi lượt chat một mã mới: lệnh còn sót của lượt đã dừng sẽ bị từ chối
      def renew
        disconnect
        @token = new_token
      end

      def close
        disconnect
        @server.close unless @server.closed?
      end

      private

      def max_request
        MAX_REQUEST
      end

      def new_token
        SecureRandom.hex(24)
      end

      def disconnect
        (@clients + @waiting).each { |c| close_socket(c.socket) }
        @clients.clear
        @waiting.clear
      end

      def accept_clients
        loop do
          socket = @server.accept_nonblock(exception: false)
          break if socket == :wait_readable

          @clients << Client.new(socket, ''.b, Time.now)
        end
      end

      def read_client(client)
        loop do
          data = client.socket.read_nonblock(65_536, exception: false)
          break if data == :wait_readable
          return drop(client) if data.nil?

          client.buffer << data
          return drop(client) if client.buffer.bytesize > max_request
        end
        request = parse_request(client.buffer)
        return unless request

        @clients.delete(client)
        handle_request(client.socket, *request)
      rescue SystemCallError, IOError
        drop(client)
      end

      def drop(client)
        @clients.delete(client)
        close_socket(client.socket)
      end

      def parse_request(buffer)
        split = buffer.index("\r\n\r\n")
        return unless split

        lines = buffer[0...split].split("\r\n")
        headers = lines.drop(1).map { |l| l.split(':', 2) }.select { |p| p.size == 2 }
                       .map { |k, v| [k.downcase, v.strip] }.to_h
        body = buffer[(split + 4)..-1]
        length = headers['content-length'].to_i
        return if body.bytesize < length

        [*lines[0].split(' ').first(2), headers, body[0, length].force_encoding('UTF-8')]
      end

      def handle_request(socket, verb, path, headers, body)
        return respond(socket, 403) unless headers['authorization'] == "Bearer #{@token}"
        return respond(socket, 405) unless verb == 'POST'

        message = JSON.parse(body)
        return respond(socket, 200, JSON.generate(@tools.check(message))) if path == '/hook'
        return respond(socket, 202) unless message['id']

        handle_message(socket, message)
      rescue JSON::ParserError
        respond(socket, 400)
      end

      def handle_message(socket, message)
        case message['method']
        when 'initialize'
          version = message.dig('params', 'protocolVersion') || '2025-03-26'
          reply(socket, message['id'], 'protocolVersion' => version, 'capabilities' => { 'tools' => {} },
                                       'serverInfo' => { 'name' => 'vgd-claude-chat', 'version' => VERSION })
        when 'ping' then reply(socket, message['id'], {})
        when 'tools/list' then reply(socket, message['id'], 'tools' => list)
        when 'tools/call' then call_tool(socket, message)
        else
          respond(socket, 200, JSON.generate('jsonrpc' => '2.0', 'id' => message['id'],
                                             'error' => { 'code' => -32_601, 'message' => 'Method not found' }))
        end
      end

      def list
        @tools.list
      end

      # Công cụ trả lời ngay, hoặc trả lời sau khi người dùng bấm nút trong khung chat
      def call_tool(socket, message)
        waiting = nil
        answered = false
        params = message['params'] || {}
        @tools.call(params['name'], params['arguments'] || {}) do |result|
          answered = true
          waiting ? finish_waiting(waiting, result) : reply(socket, message['id'], result)
        end
        waiting = start_waiting(socket, message['id']) unless answered
      end

      def start_waiting(socket, id)
        socket.write("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-cache\r\nConnection: close\r\n\r\n: cho\n\n")
        waiting = Waiting.new(socket, id, Time.now + PING_SECONDS)
        @waiting << waiting
        waiting
      end

      def finish_waiting(waiting, result)
        @waiting.delete(waiting)
        waiting.socket.write("event: message\ndata: #{rpc(waiting.id, result)}\n\n")
      rescue SystemCallError, IOError
        nil
      ensure
        close_socket(waiting.socket)
      end

      def ping_waiting
        @waiting.dup.each do |w|
          next if Time.now < w.ping_at

          begin
            ping(w)
            w.ping_at = Time.now + PING_SECONDS
          rescue SystemCallError, IOError
            gave_up(w)
          end
        end
      end

      def ping(waiting)
        waiting.socket.write(": cho\n\n")
      end

      def gave_up(waiting)
        @waiting.delete(waiting)
      end

      def rpc(id, result)
        JSON.generate('jsonrpc' => '2.0', 'id' => id, 'result' => result)
      end

      def reply(socket, id, result)
        respond(socket, 200, rpc(id, result))
      end

      def respond(socket, status, body = '', headers = '')
        socket.write("HTTP/1.1 #{status} #{status < 300 ? 'OK' : 'Error'}\r\nContent-Type: application/json\r\n" \
                     "Content-Length: #{body.bytesize}\r\n#{headers}Connection: close\r\n\r\n")
        socket.write(body)
      rescue SystemCallError, IOError
        nil
      ensure
        close_socket(socket)
      end

      def close_socket(socket)
        socket.close unless socket.closed?
      rescue SystemCallError, IOError
        nil
      end
    end
  end
end
