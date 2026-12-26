# encoding: UTF-8
require 'json'
require 'digest'
require 'securerandom'

module VGD
  module ClaudeChat
    # Cổng riêng cho Claude Code và app Claude trên cùng máy (outside.rb), tách hẳn cổng của khung chat:
    # số cổng và khoá giữ nguyên qua các lần mở SketchUp, và chỉ đổi khi người dùng bấm.
    # Trang web nào cũng gọi được tới 127.0.0.1, nên có Origin là từ chối, tên máy lạ là từ chối, rồi mới xét khoá.
    class OutsideServer < McpServer
      # Kết nối mở ra mà không gửi gì thì đóng, để không ai chiếm chỗ
      SILENT = 30
      MAX_CLIENTS = 40
      # Bản giao thức mới nhất có bước bắt tay initialize. Bản sau đó thì trả 400 trống, chương trình tự lùi về bản này
      LAST_VERSION = '2025-11-25'
      PROTOCOL = 'io.modelcontextprotocol/protocolVersion'
      Held = Struct.new(:call, :session, :progress, :beats)

      def initialize(outside, port, key)
        @outside = outside
        @token = key
        @server = TCPServer.new('127.0.0.1', port)
        @port = port
        @clients = []
        @waiting = []
        @held = {}.compare_by_identity
      end

      def tick
        super
        drop_silent
      end

      private

      def max_request
        5_000_000
      end

      def disconnect
        @held.values.each { |held| @outside.drop(held.call) }
        @held.clear
        super
      end

      def drop_silent
        old = @clients.select { |client| Time.now - client.at > SILENT }
        (old + @clients.drop(MAX_CLIENTS)).uniq.each { |client| drop(client) }
      end

      def handle_request(socket, verb, path, headers, body)
        return respond(socket, 403) if headers.key?('origin') || !["127.0.0.1:#{@port}", "localhost:#{@port}"].include?(headers['host'].to_s.downcase)
        return respond(socket, 401) unless right_key?(headers['authorization'])
        return respond(socket, 404) unless path == '/mcp'
        return respond(socket, 405) unless verb == 'POST'

        message = JSON.parse(body)
        return respond(socket, 400) if !message.is_a?(Hash) || newer?(headers, message)

        @session = headers['mcp-session-id'].to_s[0, 80]
        return heard(socket, message) unless message.key?('id') && message['method']

        handle_message(socket, message)
      rescue JSON::ParserError
        respond(socket, 400)
      end

      # So bằng mã băm để thời gian so không lộ ra khoá đúng được mấy ký tự
      def right_key?(sent)
        Digest::SHA256.digest(sent.to_s.b) == Digest::SHA256.digest("Bearer #{@token}".b)
      end

      def newer?(headers, message)
        asked = [headers['mcp-protocol-version'], hash(hash(message['params'])['_meta'])[PROTOCOL]]
        message['method'] == 'server/discover' || asked.compact.any? { |version| version.to_s > LAST_VERSION }
      end

      def handle_message(socket, message)
        return super unless message['method'] == 'initialize'

        wanted = hash(message['params'])['protocolVersion'].to_s
        @session = SecureRandom.hex(12) if @session.empty?
        respond(socket, 200, rpc(message['id'], 'protocolVersion' => wanted.empty? || wanted > LAST_VERSION ? LAST_VERSION : wanted, 'capabilities' => { 'tools' => {} },
                                                'serverInfo' => { 'name' => 'vgd-sketchup', 'version' => VERSION }, 'instructions' => @outside.instructions),
                "Mcp-Session-Id: #{@session}\r\n")
      end

      # Tin không cần trả lời. Chương trình bên ngoài thôi chờ thì việc đó cũng phải thôi, kể cả câu đang hỏi người dùng
      def heard(socket, message)
        respond(socket, 202)
        return unless message['method'] == 'notifications/cancelled'

        waiting, = @held.find { |w, held| w.id == hash(message['params'])['requestId'] && held.session == @session }
        gave_up(waiting) if waiting
      end

      def list
        @outside.tools
      end

      def call_tool(socket, message)
        params = hash(message['params'])
        waiting = nil
        answered = false
        call = @outside.call(@session, params['name'].to_s, hash(params['arguments']), file_of(params)) do |result|
          answered = true
          waiting ? finish_waiting(waiting, result) : reply(socket, message['id'], result)
        end
        return if answered

        waiting = start_waiting(socket, message['id'])
        @held[waiting] = Held.new(call, @session, hash(params['_meta'])['progressToken'], 0)
      rescue SystemCallError, IOError
        @outside.drop(call) if call
        close_socket(socket)
      end

      # Chỉ cửa sổ SketchUp khác mới được nói rõ file (InsideServer)
      def file_of(_params); end

      def finish_waiting(waiting, result)
        @held.delete(waiting)
        super
      end

      # Báo đều là còn đang chờ, vì Claude Code tự bỏ khi lâu quá không nghe gì
      def ping(waiting)
        held = @held[waiting]
        return super if held.nil? || held.progress.nil?

        note = { 'progressToken' => held.progress, 'progress' => held.beats += 1, 'message' => 'Đang chờ trong SketchUp' }
        waiting.socket.write("event: message\ndata: #{JSON.generate('jsonrpc' => '2.0', 'method' => 'notifications/progress', 'params' => note)}\n\n")
      end

      def ping_waiting
        @waiting.select { |waiting| hung_up?(waiting.socket) }.each { |waiting| gave_up(waiting) }
        super
      end

      def hung_up?(socket)
        socket.read_nonblock(1024, exception: false).nil?
      rescue SystemCallError, IOError
        true
      end

      def gave_up(waiting)
        held = @held.delete(waiting)
        @waiting.delete(waiting)
        close_socket(waiting.socket)
        @outside.drop(held.call) if held
      end

      def hash(value)
        value.is_a?(Hash) ? value : {}
      end
    end

    # Cổng để cửa sổ SketchUp đang giữ đường nối chuyển việc sang cửa sổ này. Cổng và khoá đổi theo từng lần mở
    class InsideServer < OutsideServer
      attr_reader :secret

      def initialize(outside, secret)
        super(outside, 0, nil)
        @secret = secret
        @port = @server.addr[1]
        @token = Windows.key(secret, Process.pid, @port)
      end

      private

      def file_of(params)
        hash(params['_meta'])['file'].to_s
      end
    end
  end
end
