# encoding: UTF-8

module VGD
  module AiChat
    # Nhật ký màn hình: mỗi lần bot sửa gì trong một phần mềm thì chụp cửa sổ phần mềm đó và ghi một dòng (giờ, phần mềm, việc, file). Xong lượt thì ghép thành video tua nhanh.
    # Tắt sẵn. Chụp và ghép bằng tiến trình riêng (man_hinh.rb), bot không chờ, không biết, không nhận ảnh nào, nên không tốn token. Ảnh và video chỉ nằm trên máy này.
    # Chụp không được thì ghi lý do vào đúng dòng đó rồi thôi, không bao giờ làm chậm hay dừng việc của bot.
    module Diary
      SETTING = 'nhat_ky'.freeze
      # Tất cả nhật ký chiếm tối đa chừng này, quá thì bỏ cái cũ nhất
      MOST = 1024**3
      # Một file video tối đa chừng này: bot Telegram không gửi được file quá 50 MB
      FILM = 45 * 1024**2
      # Mỗi bước hiện chừng này giây; nhiều bước quá thì rút lại để cả video không dài hơn LONGEST
      EACH = 1.5
      LONGEST = 600
      STITCH = 900
      # Nhiều bước hơn thì chỉ ghi chữ, thôi chụp
      PICTURES = 2000
      # [cạnh dài nhất, độ nét JPEG], một cửa sổ cách nhau ít nhất chừng này giây mới chụp nữa
      SHOT = [1600, 80].freeze
      EVERY = 2
      # Cửa sổ không chụp được thì nhờ chính phần mềm vẽ khung nhìn. Việc này chiếm chỗ của bot trong phần mềm chừng nửa giây, nên thưa thôi
      VIEW_EVERY = 20
      LIST = 'buoc.json'.freeze
      VIDEO = 'nhat_ky.mp4'.freeze
      PAGE = 'xem_anh.html'.freeze
      SHOWN = 60
      # Công cụ chỉ xem, không ghi
      LOOKS = /(?:\A|_)(?:info|read|view|look|find|text|commands|tools|help|measure|takeoff|checkup|screenshot|guide|windows?|more|pins?|skill|experience|image|user_file)\z/.freeze
      WORKS = { 'build' => 'Dựng hình', 'modify' => 'Sửa món', 'run_ruby' => 'Chạy lệnh', 'run_maxscript' => 'Chạy lệnh', 'run_lisp' => 'Chạy lệnh', 'macro' => 'Chạy lệnh đã cài', 'window' => 'Bấm hộp thoại', 'make_scenes' => 'Tạo scene', 'undo_last' => 'Hoàn tác', 'undo' => 'Hoàn tác', 'megasu' => 'Megasu',
                'layout_edit' => 'Sửa file LayOut', 'draw' => 'Vẽ', 'edit' => 'Sửa', 'write' => 'Ghi ô', 'format' => 'Định dạng', 'chart' => 'Vẽ biểu đồ', 'table' => 'Kẻ bảng', 'save' => 'Lưu, xuất file', 'open' => 'Mở file',
                'publish' => 'Xuất bản vẽ', 'combine' => 'Ghép file', 'split' => 'Tách file' }.freeze

      class << self
        def on?
          Store.settings[SETTING] == true
        end

        def turn(on)
          Store.save_setting(SETTING, on == true)
        end

        def room
          File.join(Store.root, 'nhat_ky')
        end

        # Mới nhất đứng đầu. Đang ghi, đang ghép thì chưa có 'phim'
        def list(count = SHOWN)
          folders.reverse.first(count).map { |folder| about(folder) }.compact
        end

        def about(folder)
          data = Store.read_json(File.join(folder, LIST))
          return unless data.is_a?(Hash) && data['buoc'].is_a?(Array)

          film = File.join(folder, VIDEO)
          { 'ma' => File.basename(folder), 'luc' => data['luc'], 'ten' => data['ten'], 'buoc' => data['buoc'].size, 'app' => data['buoc'].map { |step| step['app'] }.uniq, 'giay' => data['giay'],
            'phim' => (film if data['xong'] && File.file?(film)), 'dang' => !data['xong'] && running.include?(folder), 'loi' => data['loi'], 'co' => weigh(folder), 'dong' => data['buoc'].last(300).map { |step| line(step) } }
        end

        def find(id)
          folder = File.join(room, File.basename(id.to_s))
          folder if File.file?(File.join(folder, LIST))
        end

        def total
          folders.sum { |folder| weigh(folder) }
        end

        # Quá mức thì bỏ cái cũ nhất, chừa cái đang ghi
        def tidy
          sizes = folders.map { |folder| [folder, weigh(folder)] }
          whole = sizes.sum(&:last)
          sizes.each do |folder, size|
            break if whole <= MOST
            next if running.include?(folder)

            FileUtils.rm_rf(folder)
            whole -= size
          end
        end

        # Xem: có video thì mở video, không thì trang lật từng ảnh
        def show(id)
          folder = find(id)
          file = folder && [VIDEO, PAGE].map { |name| File.join(folder, name) }.find { |path| File.file?(path) }
          file ? Places.open(file, false) : false
        end

        def line(step)
          [step['luc'], step['app'], step['viec'], step['file'], step['thieu'] && "(không có ảnh: #{step['thieu']})"].map(&:to_s).reject(&:empty?).join(' · ')
        end

        # Công cụ này có đáng ghi một bước không
        def step?(tool)
          tool['name'] !~ LOOKS && tool.dig('annotations', 'readOnlyHint') != true
        end

        # Bot vừa làm gì, gọn trong một dòng: tên việc bot tự đặt, tên bước Undo, chú thích đầu của lệnh, hoặc tên công cụ
        def work(name, args)
          said = args['viec'] if args['viec'].is_a?(String)
          said ||= args['cong_cu'] if name == 'megasu'
          said ||= args['bam'] if name == 'window'
          said ||= File.basename(args['tep'].to_s.tr('\\', '/')) if name == 'run_maxscript' && args['tep']
          code = args['code'].to_s
          said ||= code[/start_operation\(\s*(['"])(.+?)\1/, 2] || code[/\bundo\s+"([^"]+)"\s+on/i, 1] || code[/^\s*(?:#|--|;+)\s*(\S.{2,})$/, 1]
          parts = %w[viec cac_viec].map { |key| args[key] }.grep(Array).flatten.grep(Hash).map { |part| part['lam'] || part['viec'] }.compact.uniq.first(6)
          kind = WORKS[name] || WORKS.find { |key, _| name.end_with?("_#{key}") }&.last || name
          said = [kind, (said || parts.join(', ')).to_s.strip].reject(&:empty?).join(': ')
          PhoneLink::Words.short(said, 140)
        end

        # Khung chat tắt ngang lúc đang ghi: ghép nốt, một lần mỗi lần mở
        def mend
          return if @mended || !ManHinh.able?

          @mended = true
          folders.each { |folder| Book.new('', folder).close unless running.include?(folder) || Store.read_json(File.join(folder, LIST)).to_h['xong'] }
        end

        def running
          @running ||= []
        end

        private

        def folders
          Dir.glob(File.join(room, '*', LIST)).map { |file| File.dirname(file) }.sort
        end

        def weigh(folder)
          Dir.glob(File.join(folder, '*')).sum { |file| File.size?(file).to_i }
        rescue SystemCallError
          0
        end
      end

      # Nhật ký của một lượt, hoặc của cả bảng việc
      class Book
        # left: cuốn ghi dở của lần chạy trước, chỉ để ghép cho xong
        def initialize(title, left = nil)
          @folder = left || File.join(Diary.room, "#{Time.now.strftime('%y%m%d_%H%M%S')}_#{SecureRandom.hex(2)}")
          FileUtils.mkdir_p(@folder)
          Diary.running << @folder
          @data = (Store.read_json(File.join(@folder, LIST)) if left) || { 'luc' => Time.now.strftime('%d/%m/%Y %H:%M'), 'ten' => PhoneLink::Words.short(title, 80), 'xong' => false, 'buoc' => [] }
          @wait = {}
          @how = {}
          @shot = {}
          @busy = {}
          @pictures = 0
          save
        end

        # who: số tiến trình của cửa sổ, nil thì tìm theo mã phần mềm. alone: không có ai ở máy, được mở cửa sổ đang thu nhỏ ra. view: khối nhờ phần mềm tự vẽ khung nhìn
        def step(app, who, file, work, alone, view = nil)
          one = { 'so' => @data['buoc'].size + 1, 'luc' => Time.now.strftime('%H:%M:%S'), 'app' => ManHinh.label(app), 'viec' => work, 'file' => file.to_s }
          @data['buoc'] << one
          return miss([one], 'nhật ký này đã đủ ảnh') if @pictures >= PICTURES
          return miss([one], 'app này chưa chụp được') unless who || ManHinh::NAMES.key?(app)

          key = who || app
          (@wait[key] ||= []) << one
          @how[key] = [alone, view]
          take(key)
        rescue SystemCallError
          nil
        end

        # Chờ ảnh cuối về rồi ghép. Khối nhận thông tin cuốn nhật ký
        def close(&done)
          return if @closed

          @closed = true
          timer = UI.start_timer(0.5, true) do
            next if @busy.any? || @wait.any?

            UI.stop_timer(timer)
            @data['buoc'].empty? ? drop : stitch(&done)
          end
        end

        private

        # Nhiều bước sát nhau trong một cửa sổ thì chung một ảnh
        def take(key)
          return if @busy[key]

          @busy[key] = true
          UI.start_timer([@shot[key].to_f + EVERY - clock, 0].max, false) do
            steps = @wait.delete(key).to_a
            alone, view = @how[key]
            name = format('%04d.jpg', @pictures += 1)
            ManHinh.save(key, File.join(@folder, name), *SHOT, alone) do |why|
              next got(key, steps, name) if why.nil?

              look(key, steps, name, why, view)
            end
            @shot[key] = clock
          end
        end

        def got(key, steps, name)
          steps.each { |one| one['anh'] = name }
          rest(key)
        end

        def look(key, steps, name, why, view)
          if view.nil? || clock - @viewed.to_f < VIEW_EVERY
            miss(steps, why)
            return rest(key)
          end
          @viewed = clock
          view.call do |data|
            File.binwrite(File.join(@folder, name), data) if data
            data ? steps.each { |one| one.merge!('anh' => name, 'khung' => true) } : miss(steps, why)
            rest(key)
          end
        end

        def rest(key)
          @busy.delete(key)
          save
          # Bước tới trong lúc đang chụp thì chụp thêm một tấm
          take(key) if @wait.key?(key)
        end

        def miss(steps, why)
          steps.each { |one| one['thieu'] = why }
          save
        end

        def save
          Store.write_json(File.join(@folder, LIST), @data)
        rescue SystemCallError
          nil
        end

        def stitch(&done)
          steps = @data['buoc']
          each = [EACH, LONGEST.to_f / steps.size].min
          frames = steps.map do |one|
            { 'tep' => one['anh'] ? File.join(@folder, one['anh']) : '', 'tren' => [one['luc'], one['app'], one['file']].reject(&:empty?).join('  ·  '), 'duoi' => one['viec'], 'dem' => "#{one['so']}/#{steps.size}",
              'thieu' => one['thieu'] ? "Không có ảnh bước này: #{one['thieu']}" : '' }
          end
          film = File.join(@folder, VIDEO)
          ManHinh.ask('ghep', { 'tep' => film, 'giay' => each, 'to_da' => FILM, 'anh' => frames }, STITCH) do |said|
            if said['loi'] || File.size?(film).to_i.zero?
              FileUtils.rm_f(film)
              @data['loi'] = said['loi'] || 'Không có video'
              File.write(File.join(@folder, PAGE), page, encoding: 'UTF-8')
            else
              @data['giay'] = said['giay']
              # Video có đủ rồi, ảnh rời chỉ tốn chỗ
              FileUtils.rm_f(Dir.glob(File.join(@folder, '*.jpg')))
            end
            @data['xong'] = true
            save
            Diary.running.delete(@folder)
            Diary.tidy
            done&.call(Diary.about(@folder))
          end
        end

        def drop
          FileUtils.rm_rf(@folder)
          Diary.running.delete(@folder)
        end

        # Máy không làm được video thì xem bằng trình duyệt, lật từng ảnh
        def page
          rows = @data['buoc'].map { |one| [one['anh'], Diary.line(one)] }
          "<!doctype html><meta charset=\"utf-8\"><title>Nhật ký #{PhoneLink::Words.safe(@data['luc'])}</title><style>body{margin:0;background:#101113;color:#eee;font:16px 'Segoe UI',sans-serif;text-align:center}img{max-width:100vw;height:calc(100vh - 90px);object-fit:contain}p{margin:6px}</style>" \
            "<img id=\"a\" alt=\"\"><p id=\"c\"></p><p>Phím trái, phải để lật. Phím cách để chạy, dừng.</p><script>const b=#{JSON.generate(rows).gsub('</', '<\\/')};let i=0,t=null;const v=()=>{a.src=b[i][0]||'';c.textContent=(i+1)+'/'+b.length+'  '+b[i][1]};" \
            "const g=n=>{i=(i+n+b.length)%b.length;v()};const r=()=>{t=t?clearInterval(t):setInterval(()=>g(1),1500)};onkeydown=e=>{if(e.key==='ArrowRight')g(1);if(e.key==='ArrowLeft')g(-1);if(e.key===' ')r()};v();r()</script>"
        end

        def clock
          Process.clock_gettime(Process::CLOCK_MONOTONIC)
        end
      end
    end

    # Chỗ dính vào từng đoạn chat, đặt chồng lên Panel. Bảng điều phối thì mọi việc ghi chung một cuốn, của đoạn điều phối
    module DiaryRoom
      # Đoạn làm việc của bảng gọi sang đây
      def diary_step(app, pid, file, work)
        return unless Diary.on? && ManHinh.able?

        Diary.mend
        @book ||= Diary::Book.new(diary_title)
        view = ->(&done) { phone_view(app, pid, &done) } if pid && JobsRoom::BIG.include?(app)
        @book.step(app, pid, file, work, PhoneLink::Idle.seconds >= Phone::AWAY, view)
      rescue StandardError => e
        # Nhật ký hỏng thì bỏ qua, việc của bot vẫn chạy
        UI.failed(e)
      end

      # Hết việc thì đóng cuốn đang ghi
      def diary_rest
        return if @book.nil? || busy? || board_moving? || @rooms.phone_working.any? { |room| room.job_of?(self) }

        book, @book = @book, nil
        book.close { |_| @rooms.now&.push_diary }
        push_diary
      end

      def push_diary(said = nil)
        push('type' => 'diary', 'on' => Diary.on?, 'list' => Diary.list.map { |one| one.merge('co' => Stash.human(one['co']), 'phim' => !one['phim'].nil?) }, 'total' => Stash.human(Diary.total), 'most' => Stash.human(Diary::MOST), 'said' => said)
      end

      def diary_turn(on)
        Diary.turn(on)
        push_diary
      end

      private

      # Tin vừa nhờ, để tìm lại cho dễ
      def diary_title
        asked = @tab.data['log'].to_a.reverse.find { |line| line['role'] == 'user' }
        asked ? asked['text'].to_s.strip.lines.first.to_s.strip : title
      end

      def add_callbacks
        super
        @dialog.add_action_callback('diary') do |_|
          Diary.mend
          push_diary
        end
        @dialog.add_action_callback('diary_on') { |_, on| diary_turn(on == true) }
        @dialog.add_action_callback('diary_show') { |_, id| Diary.show(id) || push_diary('Nhật ký đó không còn.') }
        @dialog.add_action_callback('diary_folder') { |_| UI.openURL("file:///#{Diary.room}") if Dir.exist?(Diary.room) }
      end

      def new_tools(*)
        super.tap { |tools| tools.on_step = ->(app, pid, file, work) { main_room.diary_step(app, pid, file, work) } }
      end

      def over
        super
        UI.start_timer(1, false) { main_room.diary_rest }
      end
    end

    Panel.prepend(DiaryRoom)
  end
end
