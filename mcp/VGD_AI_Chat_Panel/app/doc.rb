# encoding: UTF-8
%w[goi_tieng doc_chu].each { |name| require File.join(__dir__, "#{name}.rb") }

module VGD
  module AiChat
    # Đọc chữ thành tiếng ngay trên máy, cho khung chat (doc_room.rb). Chương trình đọc là doc/win/VGD_doc.exe, dựng từ vina-tts (chủ dự án chọn, 31/12/2026);
    # gói giọng của vina-tts tải một lần khi bật lần đầu. Chữ không ra khỏi máy.
    module Speak
      PACK = Sound::Pack.new('giong_doc_1', 'https://github.com',
                             'speech.vina' => ['/musknguyen-dev/vina-tts/releases/download/v0.2.0/speech.vina', 'bdc56bfc140705abae6137d903bd43f0b4a4cc586c0aa5401bfd93dbe0404c3c', 96_272_512])
      PROGRAM = %w[../doc/VGD_doc.exe ../doc/win/VGD_doc.exe].map { |path| File.expand_path(path, HERE) }.freeze
      # [tên trong gói giọng, tên hiện cho người dùng]. Giọng đầu là giọng mặc định
      VOICES = [['Ngọc Trân', 'Giọng nữ miền Trung'], ['Quang Sơn', 'Giọng nam miền Trung'], ['Thùy Dung', 'Giọng nữ miền Nam'],
                ['Adam', 'Giọng nam miền Nam'], ['Trúc Ly', 'Giọng nữ miền Bắc'], ['Hải Đăng', 'Giọng nam miền Bắc']].freeze
      SETTING = 'giong_doc'.freeze
      SECONDS = 60

      class << self
        # Chỉ bài test đổi: lệnh thay cho chương trình đọc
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

        def voice
          VOICES.map(&:first).find { |name| name == Store.settings[SETTING] } || VOICES[0][0]
        end

        # Khối nhận dữ liệu WAV, nil là không đọc được
        def say(text, &done)
          from = File.join(Store.run_dir, "doc_#{SecureRandom.hex(4)}.txt")
          to = from.sub(/txt\z/, 'wav')
          File.write(from, text, encoding: 'UTF-8')
          runner.run(command(PACK.folder, from, to, voice), SECONDS) do |well|
            sound = File.binread(to) if well && File.file?(to)
            FileUtils.rm_f([from, to])
            done.call(sound)
          end
        end

        private

        def runner
          @runner ||= Sound::Runner.new
        end

        def program
          @program ||= PROGRAM.find { |file| File.file?(file) }
        end

        def command(folder, from, to, voice)
          return "#{@tester} #{[folder, from, to, voice].map { |part| "\"#{part}\"" }.join(' ')}" if @tester

          [*[program, folder, from, to].map { |file| file.tr('/', '\\') }, voice].map { |part| "\"#{part}\"" }.join(' ')
        end
      end
    end
  end
end
