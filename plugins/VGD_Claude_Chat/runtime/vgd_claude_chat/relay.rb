# encoding: UTF-8
require 'json'
require 'socket'

module VGD
  module ClaudeChat
    # Chuyển một lần gọi công cụ sang cửa sổ SketchUp khác rồi đợi trả lời. Chạy từng nhịp, không chặn SketchUp.
    class Relay
      GONE = 'Không nối được với cửa sổ SketchUp đã chọn, có thể đã đóng. Gọi windows để xem lại.'
      CUT = 'Cửa sổ SketchUp đã chọn ngắt giữa chừng nên chưa biết đã làm tới đâu. Gọi windows, rồi model_info xem lại model trước khi làm tiếp.'
      LOCKED = 'Vừa đổi khoá kết nối. Chờ vài giây rồi gọi lại.'
      attr_reader :answer

      def initialize(window, secret, session, name, args)
        body = JSON.generate('jsonrpc' => '2.0', 'id' => 1, 'method' => 'tools/call', 'params' => { 'name' => name, 'arguments' => args, '_meta' => { 'file' => window.path } })
        @out = "POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:#{window.port}\r\nAuthorization: Bearer #{Windows.key(secret, window.pid, window.port)}\r\n" \
               "Mcp-Session-Id: #{session}\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\n\r\n#{body}".b
        @in = ''.b
        @socket = Socket.tcp('127.0.0.1', window.port, connect_timeout: 1)
      rescue SystemCallError
        @answer = refused(GONE)
      end

      def tick
        return if @answer

        send_more
        loop do
          data = @socket.read_nonblock(65_536, exception: false)
          return if data == :wait_readable
          return finish if data.nil?

          @in << data
        end
      rescue SystemCallError, IOError
        finish
      end

      # Đóng kết nối là cửa sổ kia thôi việc đó, kể cả câu đang hỏi người dùng
      def close
        @socket&.close unless @socket&.closed?
      rescue SystemCallError, IOError
        nil
      end

      private

      def send_more
        until @out.empty?
          sent = @socket.write_nonblock(@out, exception: false)
          return if sent == :wait_writable

          @out = @out.byteslice(sent..-1)
        end
      end

      def finish
        close
        head, body = @in.split("\r\n\r\n", 2)
        lines = body.to_s.dup.force_encoding('UTF-8').lines.map { |line| line.delete_prefix('data: ').strip }.select { |line| line.start_with?('{') }
        result = lines.map { |line| JSON.parse(line)['result'] }.compact.last
        @answer = result || refused(head.to_s =~ %r{\AHTTP/1\.1 401} ? LOCKED : CUT)
      rescue JSON::ParserError
        @answer = refused(CUT)
      end

      def refused(words)
        { 'content' => [{ 'type' => 'text', 'text' => words }], 'isError' => true }
      end
    end
  end
end
