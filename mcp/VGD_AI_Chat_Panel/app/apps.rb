# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Đường từ bong bóng chung tới SketchUp, 3ds Max, AutoCAD đang mở trên máy này.
    # Mỗi bên có một đường riêng cho bong bóng, khỏi bật công tắc của đường nối ngoài: SketchUp ở desk.rb, 3ds Max ở vgd_max_mcp/ve.py, AutoCAD ở src/Khung.cs.
    # Bên đó không tự hỏi người dùng mà trả việc cần phép về đây để bong bóng hỏi.
    module Apps
      UNSAVED = { 'su' => 'model chưa lưu', 'max' => 'cảnh chưa lưu', 'cad' => 'bản vẽ chưa lưu' }.freeze

      # picked: số món đang chọn, chỉ SketchUp báo. more: mấy mục SketchUp ghi thêm cho su_side.rb, panel.rb
      Window = Struct.new(:app, :pid, :path, :changed, :picked, :port, :key, :more) do
        def name
          path.empty? ? UNSAVED[app] : File.basename(path)
        end
      end

      # Một phần mềm có thể mở nhiều cửa sổ: chọn cửa sổ nào để làm. Lớp dùng nó phải có windows
      module Choice
        # Bao lâu xem lại một lần cửa sổ nào đang mở
        FRESH = 0.5

        def problem
          'chưa mở' if windows.empty?
        end

        # Cửa sổ sẽ làm. Chỉ mở một cửa sổ thì là nó; nhiều cửa sổ mà chưa chọn, hoặc cửa sổ đã chọn vừa đóng, thì nil
        def target
          @chosen ||= windows.first.pid if windows.size == 1 && @chosen.nil?
          windows.find { |window| window.pid == @chosen }
        end

        def choose(pid)
          @chosen = pid
          @by_name = true
        end

        # Đầu mỗi lượt: cửa sổ đã đóng, hoặc mới mở thêm cửa sổ mà bot chưa chọn rõ lần nào, thì phải chọn lại
        def begin_turn
          return if windows.any? { |window| window.pid == @chosen } && (@by_name || windows.size == 1)

          @chosen = nil
          @by_name = false
        end

        private

        # Danh sách công cụ của đường này khác đường nối ngoài
        def cache
          File.join(Store.root, "chung_#{id}.json")
        end

        # Cửa sổ mà lần gọi này nhắm tới. Hỏi danh sách công cụ thì cửa sổ nào cũng được
        def aimed(params)
          pid = params.dig('_meta', 'cua_so')
          pid ? windows.find { |window| window.pid == pid } : windows.first
        end
      end

      # SketchUp, 3ds Max: mỗi cửa sổ ghi một tệp noi_khung/<số tiến trình>.json, trong đó có cổng, khoá và file đang mở
      module ByFile
        include Choice

        def windows
          return @windows if @read_at && Time.now - @read_at < FRESH

          @read_at = Time.now
          @windows = names.map { |name| read(name) }.compact.sort_by(&:pid)
        end

        def start(job, method, params, session)
          window = aimed(params)
          # Cửa sổ vừa đóng thì cổng 0 không nối được, trả lời đúng câu đó
          job.relay = Relay.new(window ? window.port : 0, window ? window.key : '', "chung-#{session}", method, params, self.class::WORDS)
        end

        def tick(job)
          job.relay.tick
          job.relay.answer
        end

        def drop(job)
          job.relay&.close
        end

        def close; end

        private

        def names
          Dir.exist?(place) ? Dir.children(place).grep(/\A\d+\.json\z/) : []
        rescue SystemCallError
          []
        end

        def read(name)
          pid = name.to_i
          return unless Store.running?(pid)

          data = Store.peek(File.join(place, name))
          Window.new(id, pid, data['tep'].to_s, data['chua_luu'] == true, data['chon'].to_i, data['port'].to_i, data['key'].to_s, data.slice('dem', 'ghim', 'cho', 'luu', 'sua')) if data.is_a?(Hash)
        end
      end

      class SketchUp < Links::Link
        include ByFile

        WORDS = { gone: 'Không nối được với SketchUp, có thể vừa đóng. Nhờ người dùng mở lại SketchUp rồi gọi lại.',
                  cut: 'SketchUp ngắt giữa chừng nên chưa biết đã làm tới đâu. Gọi model_info xem lại model trước khi làm tiếp.',
                  locked: 'SketchUp vừa mở lại. Chờ vài giây rồi gọi lại.' }.freeze
        # Trùng tên với công cụ của khung chat. Còn lại giữ tên như khung chat trong SketchUp ở các bản trước, để đoạn chat cũ nói tiếp khỏi lẫn
        RENAMED = { 'read_more' => 'su_read_more' }.freeze

        def id; 'su'; end
        def label; 'SketchUp'; end

        def named(tool)
          RENAMED.fetch(tool['name'], tool['name'])
        end

        private

        def place
          File.join(Store.root, Links::KEYS)
        end
      end

      class Max < Links::Max
        include ByFile

        # max_window do chính khung chat làm (max_window.rb), 3ds Max không biết
        def tools
          found = super
          found.empty? || !ManHinh.able? ? found : found + [MaxWindow::TOOL]
        end

        def keep(list)
          super unless list == tools - [MaxWindow::TOOL]
        end

        def start(job, method, params, session)
          super
          (@running ||= {}.compare_by_identity)[job] = aimed(params)&.pid if method == 'tools/call'
        end

        def tick(job)
          super.tap { |answer| @running&.delete(job) if answer }
        end

        # MAXScript chạy trên luồng chính, đóng đường nối thì nó vẫn chạy: đặt tệp dừng cho nó tự thấy (vgd_max_mcp/chay.py)
        def drop(job)
          pid = @running&.delete(job)
          File.write(File.join(place, "#{pid}.dung"), '') if pid
          super
        rescue SystemCallError
          super
        end

        private

        def place
          File.join(folder, Links::KEYS)
        end
      end

      # AutoCAD: phần nối chạy thành tiến trình con, tự tìm các cửa sổ AutoCAD đang mở
      class Cad < Links::Cad
        include Choice

        LIST = 'vgd/cua_so'.freeze

        def windows
          @windows.to_a
        end

        def installed?
          File.file?(program)
        end

        # list: phần nối vừa trả lời LIST
        def windows=(list)
          @windows = list.map { |one| Window.new(id, one['so'].to_i, one['tep'].to_s.tr('\\', '/'), one['chua_luu'] == true, 0) }
        end

        # Danh sách đã có sẵn ở đoạn chat khác, khỏi phải mở phần nối ra hỏi
        def known=(list)
          @windows = list
        end

        # Hỏi cửa sổ thì không mở phiên mới, để bot khỏi phải xem lại bản vẽ từ đầu. Phiên mở ra chỉ để hỏi thì cuộc trò chuyện đầu tiên dùng luôn
        def start(job, method, params, session)
          @session = session if @session == '' && method == 'tools/call'
          super(job, method, params, method == 'tools/call' ? session : @session || '')
        end

        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" khung > "#{file.tr('/', '\\')}" 2> nul"), Store.run_dir, true)
        end
      end
    end

    # Ba đường trên cùng một lúc. Không có công tắc: người dùng mở bong bóng là đang dùng. App Craft (craft.rb), Office (office.rb), phần mềm thiết kế (design.rb) thì tắt sẵn, bật từng app
    class AppLinks < Links
      ASK_CAD = 2
      # Bot điều phối chỉ xem: công cụ có tên như vầy thì không đưa. gate.rb vẫn chặn mọi chỗ sửa, đây chỉ để đỡ phải đọc
      EDITING = /(?:\A|_)(?:build|modify|undo_last|macro|make_scenes|reply_pin|layout_edit|megasu(?:_doc)?)\z|_(?:write|edit|format|save|undo|table|chart|command|run|combine|split)\z/.freeze

      # Các phần hướng dẫn đã gửi trong cuộc trò chuyện đang làm
      attr_writer :kept
      # only: đoạn này chỉ làm trong một phần mềm (mã). look_only: chỉ xem. Xem jobs_room.rb
      attr_writer :only, :look_only

      def initialize
        @craft = [Craft::Grid.new, Craft::Pdf.new] + Craft::KITS.map(&:new)
        # Word, Excel, PowerPoint (office.rb), phần mềm thiết kế (design.rb): cũng tắt sẵn, bật từng phần mềm
        @office = [OfficeApps::Excel.new, OfficeApps::Word.new, OfficeApps::PowerPoint.new] + DesignApps::ALL.map(&:new)
        super([Apps::SketchUp.new, Apps::Max.new, Apps::Cad.new] + @craft + @office)
        @asked_at = Time.at(0)
      end

      def on
        mine(@all - @craft - @office) + crafts + offices
      end

      def offices
        mine(@office).select { |app| craft_on?(app) && app.problem.nil? }
      end

      # App Craft đang bật và dùng được ngay
      def crafts
        mine(@craft).select { |app| craft_on?(app) && app.problem.nil? }
      end

      # App có trên máy, để hiện công tắc. Không có app nào thì trang nói cách cài
      def craft_value
        show = ->(apps) { apps.select(&:found?).map { |app| { 'id' => app.id, 'name' => app.label, 'about' => app.about, 'on' => craft_on?(app), 'problem' => app.problem } } }
        design, office = @office.partition { |app| app.is_a?(DesignApps::App) }
        { 'folder' => Craft.folder, 'list' => show[@craft], 'office' => show[office], 'design' => show[design] }
      end

      # Đổi thư mục thì đóng app, vì nó đang mở với thư mục cũ
      def close_crafts
        @craft.each(&:close)
      end

      # Ghi kèm tin nhắn, để bot biết dùng được chi
      def craft_line
        here = mine(@craft).select(&:found?)
        return if here.empty?

        usable = crafts
        return "App Craft có trên máy nhưng đang tắt: #{here.map(&:label).join(', ')}. Cần thì nhờ người dùng bấm nút App để bật" if usable.empty?

        "App Craft đang bật: #{usable.map { |app| "#{app.label} (công cụ #{app.sample})" }.join(', ')}, chỉ dùng file trong #{Craft.folder}"
      end

      def office_line
        here = mine(@office).select(&:found?)
        return if here.empty?

        usable = offices
        return "#{here.map(&:label).join(', ')} có trên máy nhưng đang tắt với khung chat. Cần thì nhờ người dùng bấm nút App để bật" if usable.empty?

        usable.map(&:open_line).join('; ')
      end

      # Đang mở file nào thì khung chat tự ghi vào tin (panel.rb)
      def line; end

      def begin_turn(session)
        @all.each(&:begin_turn)
        super
        # Phần mềm vừa đóng thì vẫn giữ công cụ của nó trong cuộc trò chuyện này (parts.rb), gọi tới thì nó báo chưa mở
        apps = mine(@all - @craft - @office)
        @offered = (apps.select { |app| @ready.include?(app) || @kept.to_a.include?("phan_#{app.id}") } + @ready.grep(Craft::App)).flat_map(&:offered)
        # Tám app đi chung một bộ công cụ, chọn bằng tham số app
        kits = @ready.grep(Craft::Kit)
        @offered += Craft::Kit.shared(kits) if kits.any?
        office = @ready.grep(OfficeApps::App)
        @offered += office.flat_map(&:offered) + office.group_by(&:family).flat_map { |family, apps| family.shared(apps) }
        @offered = @offered.reject { |tool| tool['name'] =~ EDITING && tool['name'] !~ /\A(?:max|cad)_run_/ } if @look_only
        @offered
      end

      def find(name, args = {})
        return super(name) unless name.start_with?('craft_', 'office_', 'app_')

        link = (name.start_with?('craft_') ? crafts.grep(Craft::Kit) : offices).find { |app| app.id == args['app'].to_s.downcase }
        tool = link&.tools&.find { |one| one['name'] == name }
        # office_save cho Corel, app_save cho Word thì không có
        [link, tool] if tool || link.is_a?(Craft::Kit)
      end

      def windows
        mine(@all).flat_map(&:windows)
      end

      def of(id)
        @all.find { |link| link.id == id }
      end

      # AutoCAD không tự báo được nên phải hỏi. Hai phần mềm kia thì đọc tệp
      def look
        cad = of('cad')
        return if Time.now - @asked_at < ASK_CAD || !cad.installed? || @jobs.any? { |job| job.link.equal?(cad) }

        @asked_at = Time.now
        ask(cad, Apps::Cad::LIST, {}) { |result| cad.windows = result['cua_so'].to_a if result['cua_so'] }
      end

      # meta['cua_so']: làm ở cửa sổ nào
      def call(link, tool, args, meta, &done)
        super
      end

      # Việc riêng của bong bóng, không phải công cụ của bot
      def order(window, method, params, &done)
        ask(of(window.app), method, params.merge('_meta' => { 'cua_so' => window.pid }), &done)
      end

      # Lý do chưa biết làm ở cửa sổ nào
      def unclear(link)
        return "Chưa làm gì. #{link.label} chưa mở. Nhờ người dùng mở #{link.label} có file cần làm rồi nhắn lại." if link.windows.empty?

        "Chưa làm gì. #{list(link.windows, nil)}\nGọi windows với chon là đúng file người dùng nói tới. Chưa rõ file nào thì hỏi họ, đừng đoán."
      end

      # front: cửa sổ người dùng vừa dùng
      def list(windows, front)
        return 'Chưa mở phần mềm nào trong ba phần mềm.' if windows.empty?

        lines = windows.map do |w|
          marks = [('có sửa đổi chưa lưu' if w.changed), ('đang chọn để làm' if of(w.app).target&.pid == w.pid), ('người dùng vừa dùng' if front && front.pid == w.pid)].compact
          "- #{of(w.app).label}, cửa sổ #{w.pid}: #{w.name}#{" (#{marks.join(', ')})" unless marks.empty?}#{" #{w.path}" if w.path.include?('/')}"
        end
        "Đang mở #{lines.size} cửa sổ:\n#{lines.join("\n")}"
      end

      private

      def mine(apps)
        @only ? apps.select { |app| app.id == @only } : apps
      end

      def craft_on?(app)
        Store.settings['noi'].to_h[app.id] == true
      end
    end
  end
end
