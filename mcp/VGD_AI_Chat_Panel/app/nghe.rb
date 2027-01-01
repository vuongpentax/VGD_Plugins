# encoding: UTF-8
require 'json'
%w[goi_tieng nghe_chu].each { |name| require File.join(__dir__, "#{name}.rb") }

module VGD
  module AiChat
    # Đổi giọng nói ra chữ ngay trên máy, cho nút micro trong khung chat và tin thoại Telegram. Chương trình nghe là nghe/win/VGD_nghe.exe, dựng từ TinyASR;
    # gói tiếng Việt của TinyASR tải một lần khi dùng lần đầu. Tiếng nói không ra khỏi máy, tệp tiếng xoá ngay khi nghe xong.
    # Chỉ người dùng bấm mới thu: bot không có công cụ nào gọi được phần này. Chữ nghe được không bao giờ tính là lời cho phép (Consent).
    module Listen
      # Đúng commit đã đọc mã, ghi cả ở .github/workflows/vgd-ai-chat-nghe.yml
      MODELS = '/dkaraush/tinyasr/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/models'.freeze
      PACK = Sound::Pack.new('tieng_viet_1', 'https://raw.githubusercontent.com',
                             'vi.tzf' => ["#{MODELS}/vi.tzf.gz", '3181dd5e2382c447fb09e204b90dd43f5cf93d44dab32ee20bb2b162cee139bb', 36_794_081],
                             'silero_vad.onnx' => ["#{MODELS}/silero_vad.onnx.gz", '4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13', 1_936_861])
      # Bản đã cài, rồi tới bản trong mã nguồn
      PROGRAM = %w[../nghe/VGD_nghe.exe ../nghe/win/VGD_nghe.exe].map { |path| File.expand_path(path, HERE) }.freeze
      SECONDS = 120
      # Chương trình nghe nhận tối đa chừng này giây tiếng
      LONGEST = 600

      class << self
        # Chỉ bài test đổi: lệnh thay cho chương trình nghe
        attr_writer :tester

        def able?
          !@tester.nil? || !program.nil?
        end

        def ready?
          PACK.ready?
        end

        def busy?
          PACK.loading? || runner.busy?
        end

        # sound: tệp OGG/Opus, hoặc số nguyên 16 bit một kênh 16 kHz. Khối nhận [chữ, lý do không nghe được]; chữ trống là không có lời nào
        def hear(sound, &done)
          PACK.fetch do |why|
            next done.call(nil, "Chưa tải được gói nghe tiếng Việt. #{why}") if why

            from = File.join(Store.run_dir, "nghe_#{SecureRandom.hex(4)}")
            to = "#{from}.json"
            File.binwrite(from, sound)
            runner.run(command(PACK.folder, from, to), SECONDS) do |well|
              said = well && File.file?(to) ? JSON.parse(File.read(to, encoding: 'UTF-8')) : { 'loi' => well ? 'chương trình nghe tắt ngang' : 'nghe lâu quá' }
              FileUtils.rm_f([from, to])
              said['loi'] ? done.call(nil, "Chưa nghe được: #{said['loi']}.") : done.call(Heard.fix(said['chu']), nil)
            end
          end
        end

        private

        def runner
          @runner ||= Sound::Runner.new
        end

        def program
          @program ||= PROGRAM.find { |file| File.file?(file) }
        end

        def command(*files)
          return "#{@tester} #{files.map { |file| "\"#{file}\"" }.join(' ')}" if @tester

          [program, *files].map { |file| "\"#{file.tr('/', '\\')}\"" }.join(' ')
        end
      end
    end
  end
end
