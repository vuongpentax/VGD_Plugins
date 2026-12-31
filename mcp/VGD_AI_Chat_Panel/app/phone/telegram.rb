# encoding: UTF-8
require 'json'
require 'securerandom'

module VGD
  module AiChat
    module PhoneLink
      # Nói chuyện với máy chủ Telegram bằng mã bot của chính người dùng (https://core.telegram.org/bots/api).
      # Máy này tự hỏi Telegram xem có tin mới không, nên không mở cổng nào ra mạng, và không có máy chủ nào của mình ở giữa.
      class Telegram
        BASE = 'https://api.telegram.org'
        TOKEN = /\d{6,}:[\w-]{30,}/.freeze
        # Telegram giữ câu hỏi chừng này giây khi chưa có tin mới
        HOLD = 25
        KINDS = %w[message callback_query].freeze

        # Telegram trả lời là không được
        class Refused < StandardError
          attr_reader :code, :wait

          def initialize(code, words, wait = nil)
            super(words)
            @code = code
            @wait = wait
          end
        end

        class << self
          # Chỉ bài test đổi
          attr_writer :base

          def base
            @base || BASE
          end
        end

        def initialize(token)
          @token = token
          @web = Web.new(self.class.base)
        end

        # files: { tên ô => [tên tệp, loại, dữ liệu] }. Dữ liệu có thể là một khối đọc file, chỉ chạy lúc gửi
        def call(name, params = {}, files = {}, wait: 30)
          type, body = files.empty? ? ['application/json', JSON.generate(params)] : form(params, files)
          code, answer = @web.request('POST', "/bot#{@token}/#{name}", type, body, wait)
          found = JSON.parse(answer.force_encoding('UTF-8').scrub)
          return found['result'] if found.is_a?(Hash) && found['ok'] == true

          raise Refused.new(code, found.to_h['description'].to_s.gsub(@token, '…'), found.to_h.dig('parameters', 'retry_after'))
        rescue JSON::ParserError
          raise Web::Unreachable, 'Trả lời lạ, có thể mạng đang chặn Telegram'
        end

        def download(id)
          path = call('getFile', { 'file_id' => id })['file_path'].to_s
          raise Refused.new(404, 'Không tải được') unless path =~ %r{\A[\w./-]+\z} && !path.include?('..')

          code, bytes = @web.request('GET', "/file/bot#{@token}/#{path}", nil, nil, 60)
          raise Refused.new(code, 'Không tải được') unless code == 200

          bytes
        end

        private

        def form(params, files)
          mark = "vgd#{SecureRandom.hex(16)}"
          body = ''.b
          params.each { |name, value| body << "--#{mark}\r\nContent-Disposition: form-data; name=\"#{name}\"\r\n\r\n#{value.is_a?(String) ? value : JSON.generate(value)}\r\n".b }
          files.each { |name, (file, kind, bytes)| body << "--#{mark}\r\nContent-Disposition: form-data; name=\"#{name}\"; filename=\"#{file.tr("\"\r\n", '_')}\"\r\nContent-Type: #{kind}\r\n\r\n".b << (bytes.respond_to?(:call) ? bytes.call : bytes).b << "\r\n".b }
          ["multipart/form-data; boundary=#{mark}", body << "--#{mark}--\r\n".b]
        end
      end

      # Hai luồng phụ: một luồng chờ tin mới, một luồng gửi đi lần lượt. Mọi kết quả nằm trong hàng đợi, luồng chính lấy ra bằng take,
      # nên không có mã nào của khung chat chạy ngoài luồng chính.
      class Line
        # Lâu hơn chừng này giây không hỏi được Telegram (máy tắt, ngủ, mất mạng) thì những tin nhận đợt đầu là tin cũ
        GAP = 120
        # Mất mạng thì chờ dần tới chừng này giây rồi hỏi lại
        SLOWEST = 60
        TRIES = 4
        # Mất mạng thì lời gửi đi được giữ và thử lại tới chừng này giây
        PATIENT = 900
        LISTEN = { 'allowed_updates' => Telegram::KINDS, 'limit' => 100 }.freeze

        def initialize(token)
          @poller, @sender = Telegram.new(token), Telegram.new(token)
          @got, @jobs = Queue.new, Queue.new
          @threads = [quiet { deliver }]
        end

        # Bắt đầu nhận tin. Tách riêng vì phải xem bot có đang dùng cho việc khác không đã
        def open
          @threads << quiet { listen } if @threads.size == 1
        end

        # Khối nhận [kết quả, lỗi] ở luồng chính. quick: không tới được thì báo ngay, khỏi thử lại lâu
        def post(name, params = {}, files = {}, quick = false, &done)
          @jobs << [name, params, files, done, quick]
        end

        def download(id, &done)
          @jobs << [:download, id, nil, done, false]
        end

        def waiting?
          !@jobs.empty?
        end

        def any?
          !@got.empty?
        end

        # Việc vừa xong: [:tin, danh sách, có phải tin cũ không], [:mang, trạng thái], hoặc [:xong, khối, kết quả, lỗi]. nil là hết
        def take
          @got.pop(true)
        rescue ThreadError
          nil
        end

        # last: chờ gửi nốt những lời đang xếp hàng, tối đa chừng này giây. Luồng đang chờ Telegram thì không cắt ngang được,
        # nó tự thôi trong nửa phút và bỏ kết quả; tin nhận dở không mất, vì Telegram chưa được báo là đã nhận
        def close(last = 0)
          @over = true
          @jobs << nil
          @threads.first.join(last) if last.positive?
        end

        def alive?
          @threads.any?(&:alive?)
        end

        private

        def quiet(&work)
          Thread.new(&work).tap { |thread| thread.report_on_exception = false }
        end

        def now
          Process.clock_gettime(Process::CLOCK_MONOTONIC)
        end

        def listen
          offset, heard, slow, clash, state = nil, nil, 0, 0, nil
          tell = ->(word) { @got << [:mang, state = word] unless state == word }
          until @over
            # Đợt đầu, hoặc sau một quãng dài: hỏi cho hết phần tồn trước, không chờ
            stale = heard.nil? || now - heard > GAP
            asked = now
            begin
              found = @poller.call('getUpdates', LISTEN.merge({ 'timeout' => stale ? 0 : Telegram::HOLD, 'offset' => offset }.compact), wait: Telegram::HOLD + 15)
              slow = clash = 0
              break if @over

              tell.call('thong')
              # Máy ngủ giữa lúc đang chờ thì tin nhận được cũng là tin cũ
              stale ||= now - asked > GAP
              offset = found.last['update_id'] + 1 if found.any?
              @got << [:tin, found, stale] if found.any?
              # Còn tồn quá trăm tin thì đợt sau vẫn là tin cũ
              heard = now unless stale && found.size >= LISTEN['limit']
            rescue Telegram::Refused => e
              case e.code
              when 401, 404 then tell.call('sai_ma')
                                 return
              # Vừa tắt mở lại thì lần hỏi trước còn treo bên kia một chút, nên lần đầu chưa kêu
              when 409 then (clash += 1) > 2 && tell.call('may_khac')
                            rest(5)
              else rest(e.wait || (slow = longer(slow)))
              end
            rescue StandardError
              break if @over

              tell.call('mat_mang')
              rest(slow = longer(slow))
            end
          end
        end

        def longer(slow)
          [[slow * 2, 2].max, SLOWEST].min
        end

        def rest(seconds)
          till = now + seconds
          sleep 0.2 while !@over && now < till
        end

        def deliver
          while (job = @jobs.pop)
            name, params, files, done, quick = job
            result, error = attempt(quick) { name == :download ? @sender.download(params) : @sender.call(name, params, files, wait: files.to_h.empty? ? 30 : 120) }
            @got << [:xong, done, result, error] if done
          end
        end

        # Bị từ chối thì thôi, trừ khi Telegram bảo chờ. Mất mạng thì chờ rồi thử lại, các lời sau xếp hàng nên vẫn đúng thứ tự
        def attempt(quick)
          tries, slow, start = 0, 0, now
          begin
            [yield, nil]
          rescue Telegram::Refused => e
            return [nil, e] unless e.code == 429 && (tries += 1) < TRIES && !@over

            rest([e.wait.to_i, 1].max)
            retry
          rescue Web::Unreachable => e
            return [nil, e] if quick || @over || now - start > PATIENT

            rest(slow = [longer(slow), 30].min)
            retry
          rescue StandardError => e
            [nil, e]
          end
        end
      end
    end
  end
end
