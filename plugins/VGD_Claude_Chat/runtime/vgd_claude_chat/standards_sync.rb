# encoding: UTF-8
require 'json'
require 'digest'

module VGD
  module ClaudeChat
    # Xem repo quy chuẩn trên GitHub có bản mới không, có thì tải về. Chỉ đọc nhánh main, chỉ nhận tệp chữ (Standards.wanted?).
    # Repo riêng tư nên cần khoá chỉ đọc do người dùng tự dán (key_box.rb). Khoá chỉ gửi tới api.github.com.
    module StandardsSync
      REPO = 'vuongpentax/VGD_Claude_Chat_Skills'
      API = 'https://api.github.com/repos/'
      REPO_SHAPE = %r{\A[A-Za-z0-9-]{1,39}/[A-Za-z0-9._-]{1,100}\z}.freeze
      # Chỉ nhận loại khoá giới hạn được từng repo. Loại cũ (ghp_) mở mọi repo của chủ nên không nhận
      KEY_SHAPE = /\Agithub_pat_[A-Za-z0-9_]{20,300}\z/.freeze
      SECONDS = 30
      MAX_BODY = 2_000_000
      MAX_TREE = 5_000
      PLAIN = %w[100644 100755].freeze

      class << self
        attr_reader :error, :checked_at, :alert
        attr_writer :on_change

        def repo
          chosen = Store.settings['quy_chuan_repo'].to_s
          chosen =~ REPO_SHAPE ? chosen : REPO
        end

        def busy?
          !@step.nil?
        end

        # Lưu khoá và repo rồi xem thử ngay. Trả về lý do khi không nhận
        def connect(repo, key)
          repo = repo.to_s.strip.sub(%r{\Ahttps://github\.com/}i, '').sub(%r{(?:\.git)?/*\z}, '')
          key = key.to_s.strip
          return 'Tên repo phải có dạng chủ/tên, ví dụ vuongpentax/VGD_Claude_Chat_Skills.' unless repo =~ REPO_SHAPE
          return 'Đang kiểm tra dở, chờ chút rồi thử lại.' if busy?
          return 'Khoá này là loại cũ, mở được mọi repo. Tạo loại Fine-grained, chỉ cho đọc đúng một repo.' if key =~ /\Agh[a-z]_/
          return 'Khoá phải bắt đầu bằng github_pat_.' unless key =~ KEY_SHAPE || (key.empty? && KeyBox.saved?)

          KeyBox.save(key) unless key.empty?
          Store.save_setting('quy_chuan_repo', repo)
          check
          nil
        rescue StandardError => e
          "Chưa lưu được khoá: #{e.message}"
        end

        def disconnect
          stop
          KeyBox.delete
          @error = nil
          @alert = false
          changed
        end

        def check
          return if busy?

          @key = KeyBox.read
          return fail_with(KeyBox.saved? ? 'Không mở được khoá đã lưu, có thể do đổi máy hoặc đổi tài khoản Windows. Dán lại khoá.' : nil, true) unless @key

          @error = nil
          @run = Object.new
          get('git/ref/heads/main') { |data| found(data.dig('object', 'sha').to_s) }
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

          get("git/trees/#{commit}?recursive=1") do |data|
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

          get("git/blobs/#{file['sha']}") do |data|
            text = data['content'].to_s.unpack1('m')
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
          fail_with("Bản mới trên GitHub chưa dùng được: #{e.message} Bot vẫn theo bản cũ.", true)
        end

        def done
          @checked_at = Time.now.to_i
          @error = nil
          @alert = false
          finish
          changed
        end

        # loud: cần người dùng làm gì đó thì hiện cả ở khung chat; mất mạng thì chỉ ghi trong mục Quy chuẩn
        def fail_with(message, loud = false)
          @error = message
          @alert = loud && !message.nil?
          finish
          changed
        end

        # Lượt đã xong thì bỏ luôn khoá khỏi bộ nhớ
        def finish
          @step = @request = @key = @run = nil
        end

        def changed
          @on_change&.call
        end

        def get(path, &use)
          run = @run
          step = @step = Object.new
          @request = Sketchup::Http::Request.new("#{API}#{repo}/#{path}", Sketchup::Http::GET)
          @request.headers = { 'Authorization' => "Bearer #{@key}", 'Accept' => 'application/vnd.github+json', 'X-GitHub-Api-Version' => '2022-11-28', 'User-Agent' => 'VGD-Claude-Chat' }
          UI.start_timer(SECONDS, false) { late(step) }
          @request.start do |_request, response|
            # Trả lời của lượt đã bỏ thì thôi
            next unless run && @run.equal?(run) && @step.equal?(step)

            answer(response, &use)
          end
        end

        def answer(response)
          status = response.status_code.to_i
          body = response.body.to_s
          return fail_with(reason(status), [401, 403, 404, 409].include?(status)) unless status == 200
          return fail_with('GitHub gửi về quá nặng.') if body.bytesize > MAX_BODY

          data = JSON.parse(body.dup.force_encoding('UTF-8'))
          data.is_a?(Hash) ? yield(data) : fail_with('GitHub trả lời lạ, thử lại sau.')
        rescue JSON::ParserError
          fail_with('GitHub trả lời lạ, thử lại sau.')
        rescue StandardError => e
          # Không đưa nguyên văn lỗi ra, vì có thể kèm địa chỉ và đầu thư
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
          when 401 then 'Khoá sai hoặc đã hết hạn. Tạo khoá mới trên GitHub rồi dán lại.'
          when 403, 429 then 'GitHub từ chối khoá này, hoặc hỏi quá nhiều lần. Xem lại quyền đọc của khoá.'
          when 404 then "Không thấy repo #{repo} hoặc nhánh main. Xem lại tên repo, và khoá đã được chọn đúng repo này chưa."
          when 409 then "Repo #{repo} còn trống."
          when 301, 302, 307, 308 then "Repo #{repo} đã đổi tên hoặc dời chỗ. Ghi lại tên mới."
          when 0 then 'Không nối được GitHub. Đang dùng bản đã có trên máy.'
          else "GitHub đang lỗi (mã #{status}). Đang dùng bản đã có trên máy."
          end
        end
      end
    end
  end
end
