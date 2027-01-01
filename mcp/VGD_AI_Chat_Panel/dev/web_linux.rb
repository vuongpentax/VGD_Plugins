# encoding: UTF-8
# Thay phần gọi mạng và khoá dữ liệu của Windows (app/phone/web.rb) khi test ở máy khác. Trên Windows bản thật được thử ở test_dien_thoai_windows.rb.
require 'net/http'

module VGD
  module AiChat
    module PhoneLink
      class Web
        def initialize(base, follow: false)
          @uri = URI(base)
          @follow = follow
        end

        def request(verb, path, type, body, wait, most = 25_000_000)
          http = Net::HTTP.new(@uri.host, @uri.port, nil)
          http.read_timeout = wait
          http.max_retries = 0
          asked = verb == 'GET' ? Net::HTTP::Get.new(path) : Net::HTTP::Post.new(path)
          asked['Content-Type'] = type if type
          asked.body = body if verb == 'POST'
          answer = http.request(asked)
          if @follow && answer.is_a?(Net::HTTPRedirection)
            to = URI(answer['location'])
            return self.class.new("#{to.scheme}://#{to.host}:#{to.port}", follow: true).request(verb, to.request_uri, type, body, wait, most)
          end
          raise Unreachable, 'Trả lời quá dài' if answer.body.to_s.bytesize > most

          [answer.code.to_i, answer.body.to_s.b]
        rescue SystemCallError, IOError, Timeout::Error, SocketError
          raise Unreachable, 'Lỗi mạng'
        end
      end

      module Secret
        class << self
          def lock(text)
            [text.b.reverse].pack('m0')
          end

          def unlock(text)
            text.to_s.unpack1('m').reverse
          end
        end
      end
    end
  end
end
