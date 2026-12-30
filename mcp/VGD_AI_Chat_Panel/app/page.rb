# encoding: UTF-8
require 'json'
require 'digest'
require 'securerandom'

module VGD
  module AiChat
    # Đưa trang khung chat (ui/index.html) cho trình duyệt trong 3ds Max hoặc cửa sổ riêng, thay cho UI::HtmlDialog của SketchUp.
    # Chỉ nghe trong máy (127.0.0.1), cổng tự chọn, khoá mới mỗi lần mở. Trang web nào cũng gọi được tới 127.0.0.1,
    # nên xét tên máy, Origin rồi mới xét khoá; khoá nằm trong địa chỉ trang, chỉ khung chứa trang được biết.
    # Trang gọi sang: POST /goi. Khung chat gọi trang: trang chờ sẵn ở POST /doi, có gì thì trả lời ngay.
    class Page < McpServer
      TYPES = { '.html' => 'text/html; charset=utf-8', '.js' => 'text/javascript; charset=utf-8', '.css' => 'text/css; charset=utf-8', '.woff2' => 'font/woff2', '.svg' => 'image/svg+xml', '.txt' => 'text/plain; charset=utf-8' }.freeze
      # Trang chờ tối đa chừng này giây rồi hỏi lại
      HOLD = 20
      # Trang chỉ dùng đồ của chính nó, không gọi ra mạng
      SAFE = "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self' data:; " \
             "worker-src 'self' blob:; connect-src 'self' data: blob:; form-action 'none'; frame-ancestors 'none'; base-uri 'none'".freeze
      THEME = 'vgd.claude_chat.theme'.freeze

      # Khung chat đang hiện, nơi giữ các việc mà trang gọi sang
      attr_accessor :dialog

      def initialize(folder)
        @folder = folder
        super(nil)
        @events = []
        # Số thứ tự của tin cuối đã đưa cho trang
        @last = 0
        @held = nil
      end

      def address
        "http://127.0.0.1:#{@port}/?k=#{@token}"
      end

      # text: JSON của tin
      def push(text)
        @last += 1
        @events << [@last, text]
        answer_held
      end

      def tick
        super
        answer_held if @held && Time.now > @held[1]
      end

      # Có gì tới thì dậy ngay, không thì ngủ tối đa seconds giây
      def wait(seconds)
        IO.select([@server, *@clients.map(&:socket)], nil, nil, seconds)
      rescue IOError, SystemCallError
        nil
      end

      private

      def handle_request(socket, verb, path, headers, body)
        path, query = path.split('?', 2)
        here = "127.0.0.1:#{@port}"
        return respond(socket, 403) unless headers['host'] == here && [nil, "http://#{here}"].include?(headers['origin'])
        return open_page(socket, query) if verb == 'GET' && path == '/'
        return send_file(socket, path) if verb == 'GET'
        return respond(socket, 401) unless right?(headers['x-vgd'])
        return respond(socket, 405) unless verb == 'POST'

        message = JSON.parse(body)
        case path
        when '/doi' then hold(socket, message['toi'].to_i)
        when '/goi' then called(socket, message)
        else respond(socket, 404)
        end
      rescue JSON::ParserError
        respond(socket, 400)
      end

      def right?(sent)
        Digest::SHA256.digest(sent.to_s.b) == Digest::SHA256.digest(@token)
      end

      def open_page(socket, query)
        return respond(socket, 401) unless right?(query.to_s[/\Ak=(\h+)\z/, 1])

        # Trang mở lại từ đầu thì những tin cũ không còn đúng, nó sẽ hỏi lại bằng ready
        @events.clear
        drop_held
        start = JSON.generate('khoa' => @token, 'toi' => @last, 'theme' => Store.settings['giao_dien'])
        html = File.read(File.join(@folder, 'index.html'), encoding: 'UTF-8')
        bridge = File.read(File.join(__dir__, 'bridge.js'), encoding: 'UTF-8')
        html = html.sub('<head>') { "<head>\n<script>\n#{bridge.sub('__DAU__') { start }}\n</script>" }
        give(socket, TYPES['.html'], html)
      end

      def send_file(socket, path)
        file = File.expand_path(".#{path}", @folder)
        return respond(socket, 404) unless path =~ %r{\A/[\w.\-/]+\z} && file.start_with?("#{File.expand_path(@folder)}/") && TYPES.key?(File.extname(file)) && File.file?(file)

        give(socket, TYPES[File.extname(file)], File.binread(file))
      end

      def give(socket, type, body)
        body = body.b
        socket.write("HTTP/1.1 200 OK\r\nContent-Type: #{type}\r\nContent-Length: #{body.bytesize}\r\nContent-Security-Policy: #{SAFE}\r\n" \
                     "X-Content-Type-Options: nosniff\r\nReferrer-Policy: no-referrer\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n")
        socket.write(body)
      rescue SystemCallError, IOError
        nil
      ensure
        close_socket(socket)
      end

      # seen: số của tin cuối trang đã nhận, nên các tin tới số đó bỏ được
      def hold(socket, seen)
        @events.reject! { |number, _| number <= seen }
        drop_held
        @held = [socket, Time.now + HOLD]
        answer_held if @events.any?
      end

      def answer_held
        return unless @held

        socket, = @held
        @held = nil
        respond(socket, 200, %({"toi":#{@events.empty? ? @last : @events.last[0]},"tin":[#{@events.map(&:last).join(',')}]}))
      end

      def drop_held
        close_socket(@held[0]) if @held
        @held = nil
      end

      # Trả lời trang trước rồi mới làm, vì việc có thể mở hộp hỏi và đứng chờ
      def called(socket, message)
        respond(socket, 200, '{}')
        name = message['ten'].to_s
        return Store.save_setting('giao_dien', message['gui'].to_a.first.to_s[0, 10]) if name == 'theme'

        action = @dialog&.callbacks.to_h[name]
        action&.call(nil, *message['gui'].to_a)
      rescue StandardError => e
        # Như trong SketchUp: hỏng một nút thì các nút khác, và lượt đang chạy, vẫn còn
        UI.failed(e)
      end
    end
  end
end
