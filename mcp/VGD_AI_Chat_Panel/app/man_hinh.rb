# encoding: UTF-8

module VGD
  module AiChat
    # Nhờ chương trình cửa sổ (window/ManHinh.cs) làm việc với màn hình: xem cửa sổ nào đang mở, hộp thoại nào đang chặn, chụp, bấm nút, mở phần mềm.
    # Mỗi việc một tiến trình riêng, chạy ngầm, quá giờ thì tắt: phần mềm kia có treo thì khung chat và bot không phải chờ.
    # Người dùng (điện thoại) và nhật ký dùng. Bot chỉ tới được cửa sổ 3ds Max, qua cổng quyền (max_window.rb).
    module ManHinh
      TICK = 0.1
      SECONDS = 12
      # Cùng lúc tối đa chừng này việc, phần còn lại xếp hàng
      MANY = 2
      # Mã của khung chat => tên chương trình đang chạy (không có .exe)
      NAMES = { 'su' => %w[SketchUp], 'max' => %w[3dsmax], 'cad' => %w[acad acadlt], 'word' => %w[WINWORD], 'excel' => %w[EXCEL], 'ppt' => %w[POWERPNT],
                'corel' => %w[CorelDRW], 'illus' => %w[Illustrator], 'ps' => %w[Photoshop], 'arch' => %w[Archicad] }.freeze
      # Ba phần mềm chính thì cửa sổ tự tìm bản đã cài; phần còn lại Windows biết chỗ
      STARTS = { 'word' => 'WINWORD.EXE', 'excel' => 'EXCEL.EXE', 'ppt' => 'POWERPNT.EXE', 'corel' => 'CorelDRW.exe', 'illus' => 'Illustrator.exe', 'ps' => 'Photoshop.exe', 'arch' => 'Archicad.exe' }.freeze

      Window = Struct.new(:app, :pid, :title, :minimized, :hung, :box, keyword_init: true) do
        def name
          "#{ManHinh.label(app)}#{": #{title}" unless title.to_s.empty?}"
        end
      end

      class << self
        # Chỉ bài test đổi: lệnh thay cho chương trình cửa sổ
        attr_writer :tester

        def label(app)
          Links::NAMES[app] || app
        end

        def program
          @program ||= File.expand_path('../VGD_AI_Chat.exe', HERE)
        end

        def able?
          !@tester.nil? || File.file?(program)
        end

        # Khối nhận bảng kết quả, có 'loi' là không làm được
        def ask(work, order = {}, seconds = SECONDS, &done)
          return UI.start_timer(0, false) { done.call('loi' => 'Chưa cài đủ chương trình cửa sổ') } unless able?

          waiting << [order.merge('viec' => work), seconds, done]
          run_next
        end

        # Cửa sổ chính của các phần mềm mà khung chat biết. apps: chỉ những mã này. Khối nhận danh sách Window, màn hình có đang khoá không
        def windows(apps = NAMES.keys, &done)
          names = NAMES.slice(*apps)
          ask('xem', 'ten' => names.values.flatten) do |found|
            list = found['cua_so'].to_a.map do |one|
              app = names.find { |_, programs| programs.any? { |name| name.casecmp?(one['ten'].to_s) } }.to_a.first
              Window.new(app: app, pid: one['pid'], title: one['tua'], minimized: one['nho'], hung: one['treo'], box: one['hop']) if app
            end.compact
            done.call(list, found['khoa'] == true)
          end
        end

        # Khối nhận [dữ liệu JPEG, lý do không chụp được]
        def shoot(pid, longest, quality, show = false, &done)
          file = File.join(Store.run_dir, "chup_#{SecureRandom.hex(4)}.jpg")
          save(pid, file, longest, quality, show) do |why|
            data = File.binread(file) unless why
            FileUtils.rm_f(file)
            done.call(data, why)
          end
        end

        # who: số tiến trình, { 'cua_so' => đúng cửa sổ đó }, hoặc mã phần mềm (cửa sổ đầu tiên thấy). Khối nhận lý do không chụp được, nil là xong
        def save(who, file, longest, quality, show = false, &done)
          from = who.is_a?(Hash) ? who : who.is_a?(Integer) ? { 'pid' => who } : { 'ten' => NAMES[who] }
          ask('chup', from.merge('tep' => file, 'rong' => longest, 'net' => quality, 'mo_ra' => show)) do |said|
            done.call(said['loi'] || ('không có ảnh' unless File.file?(file)))
          end
        end

        # box: Window#box. key: một nút trong đó, hoặc 13, 27 là phím Enter, Esc. once: không tự gửi lại khi hộp còn mở
        def press(box, key, once: false, &done)
          ask('bam', { 'hop' => box['cua_so'] }.merge(once ? { 'mot_lan' => true } : {}, key.is_a?(Hash) ? { 'nut' => key['cua_so'] } : { 'phim' => key }), &done)
        end

        # Khối nhận mã các phần mềm chính (su, max, cad) đã cài trên máy, nil là hỏi không được
        def installed
          ask('cai') { |found| yield(found['co'].is_a?(Array) ? found['co'] : nil) }
        end

        # program: đường dẫn chương trình khi đã biết chỗ (app Craft)
        def start(app, program = nil, &done)
          return ask('mo', { 'tep' => program }, 30, &done) if program

          ask('mo', STARTS.key?(app) ? { 'chuong_trinh' => STARTS[app] } : { 'app' => app }, 30, &done)
        end

        private

        def waiting
          @waiting ||= []
        end

        def run_next
          @running = @running.to_i
          while @running < MANY && (order, seconds, done = waiting.shift)
            @running += 1
            begin
              launch(order, seconds, done)
            rescue StandardError => e
              over(done, 'loi' => e.message)
            end
          end
        end

        def launch(order, seconds, done)
          from = File.join(Store.run_dir, "viec_#{SecureRandom.hex(4)}.json")
          to = from.sub(/json\z/, 'ra')
          File.write(from, JSON.generate(order), encoding: 'UTF-8')
          process = WinProcess.new(command(from, to), Store.run_dir)
          started = clock
          timer = UI.start_timer(TICK, true) do
            late = clock - started > seconds
            next if process.running? && !late

            UI.stop_timer(timer)
            process.stop if late
            said = File.file?(to) ? JSON.parse(File.read(to, encoding: 'UTF-8')) : { 'loi' => late ? 'Phần mềm không trả lời' : 'Chương trình cửa sổ tắt ngang' }
            FileUtils.rm_f([from, to])
            over(done, said)
          end
        end

        def command(from, to)
          return "#{@tester} \"#{from}\" \"#{to}\"" if @tester

          "\"#{program.tr('/', '\\')}\" viec \"#{from.tr('/', '\\')}\" \"#{to.tr('/', '\\')}\""
        end

        # Nhường chỗ trước khi báo, để khối nhận có nhờ việc nữa thì chạy được ngay
        def over(done, said)
          @running -= 1
          done.call(said)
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
