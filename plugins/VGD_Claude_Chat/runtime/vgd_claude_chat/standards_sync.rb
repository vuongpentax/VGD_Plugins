# encoding: UTF-8
require 'json'
require 'digest'

module VGD
  module ClaudeChat
    # Xem repo quy chuẩn trên GitHub có bản mới không, có thì tải về. Chỉ đọc nhánh main, chỉ nhận tệp chữ (Standards.wanted?).
    # Repo công khai nên không cần khoá hay đăng nhập. GitHub chỉ cho mỗi mạng 60 lượt hỏi API một giờ, nên API chỉ dùng để xem
    # có bản mới không và có những tệp nào, còn chữ trong tệp lấy ở raw.githubusercontent.com.
    module StandardsSync
      REPO = 'vuongpentax/VGD_Claude_Chat_Skills'
      API = "https://api.github.com/repos/#{REPO}/"
      RAW = "https://raw.githubusercontent.com/#{REPO}/"
      SECONDS = 30
      MAX_BODY = 2_000_000
      MAX_TREE = 5_000
      PLAIN = %w[100644 100755].freeze

      class << self
        attr_reader :error, :checked_at
        attr_writer :on_change

        def busy?
          !@step.nil?
        end

        def check
          return if busy?

          @error = nil
          @run = Object.new
          ask('git/ref/heads/main') { |data| found(data.dig('object', 'sha').to_s) }
          changed
        end

        def stop
          @request&.cancel
          finish
        end

        # Bản mới mà người dùng chưa xem lời báo; nil là không có
        def news
          set = Standards.current
          set if set.commit && Store.settings['quy_chuan_da_xem'] != set.commit
        end

        def seen
          commit = Standards.current.commit
          Store.save_setting('quy_chuan_da_xem', commit) if commit
        end

        private

        def found(commit)
          return fail_with('GitHub trả lời lạ, thử lại sau.') unless commit =~ /\A\h{40}\z/
          return done if commit == Standards.current.commit

          ask("git/trees/#{commit}?recursive=1") do |data|
            list = data['tree'].to_a
            next fail_with('Repo có quá nhiều tệp, không giống repo quy chuẩn.') if data['truncated'] || list.size > MAX_TREE

            wanted = list.select { |f| f['type'] == 'blob' && PLAIN.include?(f['mode']) && Standards.wanted?(f['path'].to_s) && f['sha'] =~ /\A\h{40}\z/ && f['size'].to_i < MAX_BODY / 2 }
            next fail_with("Repo có nhiều hơn #{Standards::MAX_TOPICS} việc.") if wanted.size > Standards::MAX_TOPICS + 2

            load_files(commit, wanted, {})
          end
        end

        def load_files(commit, left, files)
          file = left.first
          return install(commit, files) unless file

          get("#{RAW}#{commit}/#{file['path']}") do |text|
            # Đúng mã mà git ghi cho tệp này mới nhận
            next fail_with('Tải về bị sai, thử lại sau.') unless Digest::SHA1.hexdigest("blob #{text.bytesize}\0".b + text) == file['sha']

            files[file['path']] = text.force_encoding('UTF-8')
            load_files(commit, left.drop(1), files)
          end
        end

        def install(commit, files)
          Standards.install(files, commit)
          done
        rescue Standards::BadSet => e
          fail_with("Bản mới trên GitHub chưa dùng được: #{e.message} Bot vẫn theo bản cũ.")
        end

        def done
          @checked_at = Time.now.to_i
          @error = nil
          finish
          changed
        end

        def fail_with(message)
          @error = message
          finish
          changed
        end

        def finish
          @step = @request = @run = nil
        end

        def changed
          @on_change&.call
        end

        # Hỏi API, trả về dữ liệu JSON
        def ask(path)
          get("#{API}#{path}") do |body|
            data = JSON.parse(body.force_encoding('UTF-8'))
            data.is_a?(Hash) ? yield(data) : fail_with('GitHub trả lời lạ, thử lại sau.')
          end
        end

        def get(url, &use)
          run = @run
          step = @step = Object.new
          @request = Sketchup::Http::Request.new(url, Sketchup::Http::GET)
          @request.headers = { 'User-Agent' => 'VGD-Claude-Chat' }
          @request.start do |_request, response|
            # Trả lời của lượt đã bỏ thì thôi
            next unless run && @run.equal?(run) && @step.equal?(step)

            answer(response, &use)
          end
          UI.start_timer(SECONDS, false) { late(step) }
        end

        def answer(response)
          status = response.status_code.to_i
          body = response.body.to_s.b
          return fail_with(reason(status)) unless status == 200
          return fail_with('GitHub gửi về quá nặng.') if body.bytesize > MAX_BODY

          yield(body)
        rescue JSON::ParserError
          fail_with('GitHub trả lời lạ, thử lại sau.')
        rescue StandardError => e
          fail_with("Chưa cập nhật được (#{e.class}).")
        end

        def late(step)
          return unless @step.equal?(step)

          request = @request
          fail_with('GitHub không trả lời, thử lại sau.')
          request&.cancel
        end

        def reason(status)
          case status
          when 403, 429 then 'GitHub đang giới hạn lượt hỏi từ mạng này, khoảng một giờ nữa sẽ được. Đang dùng bản đã có trên máy.'
          when 404 then 'Chưa đọc được repo quy chuẩn trên GitHub. Đang dùng bản đã có trên máy.'
          when 0 then 'Không nối được GitHub. Đang dùng bản đã có trên máy.'
          else "GitHub đang lỗi (mã #{status}). Đang dùng bản đã có trên máy."
          end
        end
      end
    end
  end
end
