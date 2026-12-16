# encoding: UTF-8
require 'fileutils'
require 'rbconfig'
require 'securerandom'
require 'base64'
require 'tmpdir'

module VGD
  module Render
    # Ghép chuỗi ảnh PNG thành MP4 H.264 bằng ffmpeg tối giản đi kèm plugin (thư mục ffmpeg/, LGPL), dùng bộ mã hóa của hệ điều hành:
    # Windows h264_mf (Media Foundation), macOS h264_videotoolbox. Không qua shell: mỗi tham số là một phần tử mảng.
    module Mp4Export
      extend self

      ENCODERS = { windows: 'h264_mf', mac: 'h264_videotoolbox' }.freeze
      OUTPUT = 'out.mp4'.freeze
      PROGRESS = 'progress.txt'.freeze
      LOG = 'ffmpeg.log'.freeze
      PNG_PREFIX = %r{\Adata:image/png;base64,}

      def platform(host_os = RbConfig::CONFIG['host_os'])
        case host_os
        when /mswin|mingw|cygwin/ then :windows
        when /darwin/ then :mac
        else :other
        end
      end

      def encoder(platform_name)
        ENCODERS[platform_name]
      end

      # root: thư mục chứa mã của plugin (có thư mục ffmpeg/ bên cạnh các file .rb).
      def binary(platform_name, root)
        case platform_name
        when :windows then File.join(root, 'ffmpeg', 'win', 'ffmpeg.exe')
        when :mac then File.join(root, 'ffmpeg', 'mac', 'ffmpeg')
        end
      end

      def available?(platform_name, root)
        path = binary(platform_name, root)
        !path.nil? && File.file?(path)
      end

      # Thư mục làm việc phải toàn ký tự ASCII (đường dẫn có dấu, ví dụ tên người dùng tiếng Việt, làm một số bản Windows chạy lỗi).
      def work_root(candidates)
        candidates.compact.find do |dir|
          dir.ascii_only? && File.directory?(dir) && File.writable?(dir)
        end
      end

      def command(exe, fps:, bps:, encoder:)
        [exe, '-nostdin', '-hide_banner', '-loglevel', 'error', '-nostats', '-progress', PROGRESS, '-y',
         '-framerate', fps.to_s, '-i', 'f%05d.png',
         '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p',
         '-c:v', encoder, '-b:v', bps.to_s, '-movflags', '+faststart', OUTPUT]
      end

      # Tiến độ 0..1 từ nội dung file -progress (dòng "frame=N" cuối cùng).
      def progress(text, total)
        return 0.0 if text.nil? || total.to_i <= 0
        frames = text.scan(/^frame=(\d+)/).flatten
        return 0.0 if frames.empty?
        [frames.last.to_i.to_f / total, 1.0].min
      end

      # advice: câu gợi ý cuối (Sơ đồ gợi ý WebM; khung Render không có WebM nên gợi ý riêng).
      def hint(platform_name, log, advice = nil)
        tail = advice || 'Hãy xuất WebM, hoặc đổi WebM sang MP4 bằng công cụ khác.'
        if platform_name == :windows && log.to_s =~ /MFT|no encoder|Unknown encoder|0x8007/i
          return "Windows của bạn có thể thiếu bộ mã hóa H.264 (bản Windows N cần cài Media Feature Pack). #{tail}"
        end
        "Bộ mã hóa H.264 của máy không chạy được. #{tail}"
      end

      def new_job(width:, height:, fps:, bps:, total:, exe:, platform: self.platform, base: nil, encoder: nil, advice: nil)
        Job.new(width: width, height: height, fps: fps, bps: bps, total: total, exe: exe, platform: platform,
                base: base, encoder: encoder || self.encoder(platform), advice: advice)
      end

      # Một lần ghép: nhận từng khung PNG, chạy ffmpeg nền, báo tiến độ, cho Hủy. Mọi thứ nằm trong một thư mục tạm riêng, xóa bằng cleanup.
      class Job
        attr_reader :dir, :total

        def initialize(width:, height:, fps:, bps:, total:, exe:, platform:, base:, encoder:, advice: nil)
          raise ArgumentError, 'Số khung không hợp lệ.' unless total.is_a?(Integer) && total.positive?
          raise ArgumentError, 'Máy này không có bộ mã hóa H.264 đi kèm.' if encoder.nil?
          @width = width
          @height = height
          @fps = fps
          @bps = bps
          @total = total
          @platform = platform
          @encoder = encoder
          @advice = advice
          @received = {}
          @cancelled = false
          @pid = nil
          root = base || Mp4Export.work_root([Dir.tmpdir, ENV['PUBLIC'], ENV['ProgramData'], '/tmp'])
          raise ArgumentError, 'Không tìm thấy thư mục tạm chỉ có ký tự ASCII để ghép video.' if root.nil?
          @dir = File.join(root, "vgd_mp4_#{Time.now.to_i}_#{SecureRandom.hex(4)}")
          FileUtils.mkdir_p(@dir)
          # Chạy bản sao trong thư mục tạm: đường dẫn ASCII, có quyền chạy, không mang dấu "tải từ mạng" của macOS.
          @exe = File.join(@dir, platform == :windows ? 'ffmpeg.exe' : 'ffmpeg')
          FileUtils.cp(exe, @exe)
          File.chmod(0o755, @exe)
        end

        def output
          File.join(@dir, OUTPUT)
        end

        def write_frame(index, data_url)
          raise ArgumentError, 'Chỉ số khung không hợp lệ.' unless index.is_a?(Integer) && index >= 0 && index < @total
          raise ArgumentError, 'Khung không phải ảnh PNG.' unless data_url.is_a?(String) && data_url.match?(PNG_PREFIX)
          File.binwrite(File.join(@dir, format('f%05d.png', index)), Base64.decode64(data_url.sub(PNG_PREFIX, '')))
          @received[index] = true
        end

        def start
          missing = @total - @received.size
          raise ArgumentError, "Thiếu #{missing} khung ảnh, chưa thể ghép video." if missing.positive?
          args = Mp4Export.command(@exe, fps: @fps, bps: @bps, encoder: @encoder)
          @pid = Process.spawn(*args, chdir: @dir, in: File::NULL, out: File::NULL, err: File.join(@dir, LOG))
        end

        # => {status: :running|:done|:failed|:cancelled, progress:, message:}
        def poll
          return { status: :cancelled, progress: 0.0 } if @cancelled
          return @finished if @finished
          finished = Process.wait2(@pid, Process::WNOHANG)
          return { status: :running, progress: current_progress } if finished.nil?
          @finished = result(finished[1])
        end

        def cancel
          @cancelled = true
          stop_process
          cleanup
        end

        def cleanup
          stop_process
          FileUtils.rm_rf(@dir)
        end

        private

        def current_progress
          Mp4Export.progress(read('progress.txt'), @total)
        end

        def read(name)
          File.read(File.join(@dir, name))
        rescue SystemCallError
          nil
        end

        def stop_process
          return unless @pid && @finished.nil?
          Process.kill('KILL', @pid)
          Process.wait(@pid)
        rescue SystemCallError
          nil
        ensure
          @pid = nil if @cancelled
        end

        def result(status)
          if status.success? && File.size?(output)
            { status: :done, progress: 1.0 }
          else
            log = read(LOG).to_s.strip
            tail = log.lines.last(4).join.strip
            code = status.success? ? 'ffmpeg không tạo ra file video' : "ffmpeg thoát với mã #{status.exitstatus}"
            message = [code, (tail.empty? ? nil : tail), Mp4Export.hint(@platform, log, @advice)].compact.join("\n")
            { status: :failed, progress: 0.0, message: message }
          end
        end
      end
    end
  end
end
