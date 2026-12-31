# encoding: UTF-8
require 'digest'
require 'fileutils'
require 'securerandom'
require 'zlib'

module VGD
  module AiChat
    # Đồ nghề chung của phần giọng nói: gói dữ liệu nặng thì tải về máy một lần, và chạy chương trình nhỏ đổi tiếng ra chữ.
    module Sound
      # Gói tải từ địa chỉ ghi sẵn trong mã, đúng từng byte (SHA-256) mới nhận, để trong thư mục dữ liệu nên cập nhật khung chat không phải tải lại.
      # Lời gọi đi không kèm gì của người dùng.
      class Pack
        WAIT = 60

        class << self
          # Chỉ bài test đổi
          attr_accessor :site
        end

        # files: tên tệp => [địa chỉ trong máy chủ, SHA-256 của tệp tải về, số byte]. Địa chỉ đuôi .gz thì giải nén
        def initialize(folder, site, files)
          @folder, @site, @files = folder, site, files
          @got, @asked = Queue.new, []
        end

        def folder
          File.join(Store.root, 'nghe', @folder)
        end

        def ready?
          @ready ||= @files.keys.all? { |name| File.file?(File.join(folder, name)) }
        end

        def loading?
          !@thread.nil?
        end

        def megabytes
          (@files.values.sum(&:last) / 1e6).ceil
        end

        # Khối nhận nil khi đã có đủ, hoặc lý do chưa tải được. Đang tải thì chờ chung
        def fetch(&done)
          return done.call(nil) if ready?

          @asked << done
          return if loading?

          @thread = Thread.new { @got << load }
          @thread.report_on_exception = false
          timer = UI.start_timer(0.2, true) do
            next if @got.empty? && @thread.alive?

            UI.stop_timer(timer)
            why = @got.empty? ? 'Tải bị ngắt ngang.' : @got.pop
            @thread = nil
            asked, @asked = @asked, []
            asked.each { |one| one.call(why) }
          end
        end

        private

        # Chạy ở luồng phụ: chỉ đụng tới mạng và thư mục của gói. Đủ hết mới đổi tên vào chỗ, nên tắt ngang thì lần sau tải lại từ đầu
        def load
          web = PhoneLink::Web.new(self.class.site || @site, follow: true)
          fresh = "#{folder}.dang_tai"
          FileUtils.rm_rf(fresh)
          FileUtils.mkdir_p(fresh)
          @files.each do |name, (path, sum, size)|
            code, bytes = web.request('GET', path, nil, nil, WAIT, size)
            return "Máy chủ trả lời lạ (mã #{code})." unless code == 200
            return 'Tệp tải về không đúng bản, có thể mạng chèn thứ khác vào.' unless Digest::SHA256.hexdigest(bytes) == sum

            File.binwrite(File.join(fresh, name), path.end_with?('.gz') ? Zlib.gunzip(bytes) : bytes)
          end
          FileUtils.rm_rf(folder)
          File.rename(fresh, folder)
          nil
        rescue PhoneLink::Web::Unreachable
          'Không tới được máy chủ. Xem máy có mạng không.'
        rescue StandardError => e
          "Máy báo lỗi: #{e.message.to_s[0, 150]}"
        end
      end

      # Chạy từng việc một, mỗi việc một tiến trình ngầm, quá giờ thì tắt. Khối nhận false khi chương trình không chạy xong
      class Runner
        TICK = 0.05

        def initialize
          @waiting = []
        end

        def busy?
          !@now.nil? || @waiting.any?
        end

        def run(command, seconds, &done)
          @waiting << [command, seconds, done]
          run_next
        end

        private

        def run_next
          return if @now || @waiting.empty?

          command, seconds, done = @now = @waiting.shift
          process, late = WinProcess.new(command, Store.run_dir), clock + seconds
          timer = UI.start_timer(TICK, true) do
            next if process.running? && clock < late

            UI.stop_timer(timer)
            over = clock < late
            process.stop unless over
            finish(done, over)
          end
        rescue StandardError
          finish(done, false)
        end

        def finish(done, well)
          @now = nil
          done.call(well)
        ensure
          run_next
        end

        def clock
          Process.clock_gettime(Process::CLOCK_MONOTONIC)
        end
      end
    end
  end
end
