# encoding: UTF-8
require 'fileutils'

module VGD
  module AiChat
    # Luật cứng lúc chạy: trong khi một đoạn Ruby của bot đang chạy, mọi lần xoá, đổi tên, ghi đè file, lưu model và chạy chương trình
    # đều đi qua đây với đường dẫn thật. Lần nào chưa được phép thì dừng ngay, trước khi file bị đụng tới.
    # Chỉ bọc các hàm trong lúc đoạn code chạy; chạy xong trả lại nguyên hàm gốc. Xét lời gọi từ code của bot, và từ plugin khác khi chính bot
    # gọi plugin đó. Plugin khác tự làm việc của nó (theo dõi model, hẹn giờ) thì không đụng tới.
    module Guard
      # Không thuộc StandardError, để rescue trong code của bot (và trong FileUtils.rm_rf) không nuốt mất
      class Refused < Exception; end # rubocop:disable Lint/InheritException

      # Tên file gắn cho code của bot khi eval, để nhận ra lời gọi từ bot
      SOURCE = 'ai_chat'
      WRITE_FLAGS = File::WRONLY | File::RDWR | File::TRUNC
      MOVED = 'SketchUp đã chuyển sang tab khác. Bot chỉ làm ở tab người dùng gửi tin, nên dừng ở đây. ' \
              'Bảo người dùng qua tab đó rồi nhắn tiếp, tab đó có đoạn chat riêng.'
      NO_TIMER = 'Không hẹn giờ chạy sau (UI.start_timer): lúc đó người dùng có thể đang ở tab khác. Làm xong ngay trong lệnh này.'
      # Lệnh menu của SketchUp mà bot được gọi: đổi góc nhìn, chọn công cụ, kiểu hiển thị, scene, ẩn hiện, Undo, Redo
      MENU = /\A(?:view|select|render|page|fixNonPlanar|edit(?:Hide|Unhide|Undo|Redo))\w*:\z/.freeze

      # Hàm SketchUp tự gọi khi model đổi: plugin theo dõi model, không phải bot nhờ. Chuột, phím thì không tính
      REACTION = /\Aon(?!Mouse|[LMR]Button|Key|Cancel|Return|UserText)[A-Z]/.freeze

      # Lệnh Megasu: đứng trước Megasu::Commands.run một lần duy nhất rồi để đó, không định nghĩa lại hàm của Megasu mỗi lượt.
      # Người dùng bấm tay thì đi thẳng vào Megasu; chỉ lúc bot gọi mới xét. Tải lại code thì lớp cũ vẫn dùng, nó gọi Guard mới
      module CommandHook
        def run(*args, &block)
          return super unless Guard.watching?

          Guard.command(args[0]) { super }
        end
        ruby2_keywords(:run) if respond_to?(:ruby2_keywords, true)
      end

      class << self
        # permit trả lời refusal(việc, đường dẫn), shell_refusal(lệnh), close_refusal, menu_refusal: nil là được, chữ là lý do không cho
        def run(permit)
          raise 'Đang chạy dở một lệnh khác.' if @permit

          @permit = permit
          @thread = Thread.current
          @refused = []
          @swaps = []
          @home = Sketchup.active_model if defined?(Sketchup)
          begin
            install
            yield
          ensure
            uninstall
            @permit = nil
          end
        end

        # Khung chat tự cất bản cũ giữa lúc lệnh của bot đang chạy: phần đó không soi
        def aside
          kept = @permit
          @permit = nil
          yield
        ensure
          @permit = kept
        end

        # Đang chạy lệnh của bot, ở đúng luồng này
        def watching?
          !@permit.nil? && Thread.current == @thread
        end

        # Một lệnh Megasu sắp chạy trong lúc code của bot đang chạy
        def command(name)
          before = [@known, @inside]
          by_bot = watched?
          refuse(@permit.command_refusal(name)) if by_bot
          # Lệnh nằm trong danh sách chỉ vẽ thì lệnh menu của SketchUp mà nó dùng cũng biết là gì rồi
          @known = PluginCommands.safe?(name) if by_bot
          @inside = true
          yield.tap { stay if by_bot }
        ensure
          @known, @inside = before
        end

        # Những lần bị chặn trong lần chạy vừa rồi, kể cả khi code của bot đã rescue
        def refused
          @refused.to_a
        end

        private

        def install
          files
          folders
          programs
          sketchup if defined?(Sketchup)
          plugin_commands
        end

        def files
          swap(File.singleton_class, :delete, :unlink) { |_, args| args.each { |f| touch(:delete, f) } }
          swap(File.singleton_class, :rename) { |_, args| touch(:rename, args[0]) && touch(:write, args[1]) }
          swap(File.singleton_class, :truncate) { |_, args| touch(:write, args[0]) }
          swap(File.singleton_class, :symlink, :link) { |_, args| touch(:write, args[1]) }
          swap(File.singleton_class, :open, :new) { |_, args, options| touch(writes?(args[1] || options[:mode]) ? :write : :read, args[0]) }
          # IO.read("|lệnh") là chạy một chương trình, không phải đọc file
          swap(IO.singleton_class, :read, :binread, :readlines, :foreach) { |_, args| piped?(args[0]) ? shell(args[0][1..-1]) : touch(:read, args[0]) }
          swap(IO.singleton_class, :write, :binwrite) { |_, args| piped?(args[0]) ? shell(args[0][1..-1]) : touch(:write, args[0]) }
          swap(IO, :reopen) { |_, args, options| touch(writes?(args[1] || options[:mode]) ? :write : :read, args[0]) if path?(args[0]) }
          swap(IO.singleton_class, :sysopen) { |_, args| touch(:write, args[0]) if writes?(args[1]) }
          swap(IO.singleton_class, :copy_stream) { |_, args| touch(:write, args[1]) if path?(args[1]) }
          [Kernel, Kernel.singleton_class].each do |place|
            swap(place, :open) do |_, args, options|
              next shell(args[0][1..-1]) if piped?(args[0])

              touch(writes?(args[1] || options[:mode]) ? :write : :read, args[0])
            end
          end
        end

        def folders
          swap(Dir.singleton_class, :delete, :rmdir, :unlink) { |_, args| touch(:delete, args[0]) }
          # Không có câu hỏi nào đứng trước, nên soi cả thư mục trước khi xoá file đầu tiên, không đợi gặp file cấm ở giữa chừng
          swap(FileUtils.singleton_class, :remove_entry, :remove_entry_secure) { |_, args| touch(:delete, args[0]) } if @permit.nobody?
        end

        def programs
          [Kernel, Kernel.singleton_class].each do |place|
            swap(place, :system, :spawn, :exec, :`) { |_, args| shell(args) }
          end
          swap(Process.singleton_class, :spawn, :exec) { |_, args| shell(args) }
          swap(IO.singleton_class, :popen) { |_, args| shell(args) }
        end

        def sketchup
          swap(Sketchup.singleton_class, :open_file, :file_new, :quit) { |*_| close }
          swap(Sketchup.singleton_class, :send_action) { |_, args| refuse(plugin? ? @permit.plugin_menu_refusal : @permit.menu_refusal) unless @known || args[0].to_s =~ MENU }
          swap(Sketchup.singleton_class, :save_thumbnail) { |_, args| touch(:write, args[1]) }
          swap(constant('Sketchup::Model'), :close) { |*_| close }
          swap(constant('UI')&.singleton_class, :openURL) { |*_| refuse(@permit.link_refusal(plugin?)) }
          boxes
          swap(constant('UI')&.singleton_class, :start_timer) { |*_| refuse(NO_TIMER) if Tab.multi? && direct_call? }
          swap(constant('Sketchup::Model'), :save) { |model, args, options| touch(in_place?(model, args, options) ? :save : :write, args.find { |a| path?(a) } || model.path) }
          swap(constant('Layout::Document'), :save) { |doc, args| touch(:write, args.find { |a| path?(a) } || doc.path) }
          [['Sketchup::Model', :save_copy, :export, :save_thumbnail], ['Sketchup::View', :write_image], ['Sketchup::Material', :save_as, :write_thumbnail],
           ['Sketchup::ComponentDefinition', :save_as, :save_copy, :save_thumbnail], ['Sketchup::ImageRep', :save_file], ['Sketchup::Texture', :write],
           ['Sketchup::TextureWriter', :write, :write_all], ['Layout::Document', :export]].each do |name, *methods|
            swap(constant(name), *methods) do |_, args, options|
              table = args.find { |a| a.is_a?(Hash) } || options
              touch(:write, args.find { |a| path?(a) } || table[:filename])
            end
          end
        end

        # Cấp Toàn quyền: hộp thoại đứng chờ người bấm thì SketchUp treo tới sáng. Hộp chỉ có nút OK thì bấm giúp và kể lại cho bot, còn lại không cho mở
        def boxes
          return unless @permit.nobody?

          place = constant('UI')&.singleton_class
          swap(place, :messagebox, around: ->(words) { puts("[Hộp thoại đã tự đóng: #{words}]") || 1 }) { |_, args| refuse("#{FullAccess::NO_BOX} Hộp thoại định hỏi: #{args[0]}") unless args[1].to_i.zero? }
          swap(place, :inputbox, :openpanel, :savepanel, :select_directory) { |*_| refuse(FullAccess::NO_BOX) }
          swap(constant('UI::HtmlDialog'), :show_modal) { |*_| refuse(FullAccess::NO_BOX) }
        end

        # model.save, hoặc save vào đúng đường dẫn đang có, không đổi phiên bản file
        def in_place?(model, args, options)
          model.equal?(Sketchup.active_model) && options.empty? && (args.empty? || args.size == 1 && path?(args[0]) && @permit.same_file?(args[0].to_s, model.path))
        end

        # Mã lệnh thật chỉ biết chắc lúc này, dù bot viết thẳng hay ghép ra
        def plugin_commands
          PluginCommands.places.each { |place| place.singleton_class.prepend(CommandHook) unless place.frozen? || place.singleton_class.ancestors.any? { |one| one.name == CommandHook.name } }
        end

        def constant(name)
          name.split('::').reduce(Object) { |place, part| place && place.const_defined?(part, false) ? place.const_get(part, false) : nil }
        end

        def swap(place, *names, around: nil, &check)
          names.each do |name|
            hidden = !place.nil? && place.private_method_defined?(name)
            next unless hidden || place&.method_defined?(name)

            original = beneath(place, name)
            next unless original

            @swaps << [place, name, original, hidden]
            wrap(place, name, original, check, around)
            place.send(:private, name) if hidden
          end
        end

        # Hàm đang nằm ở chính chỗ này, hoặc chỗ này thừa hưởng. Plugin khác có thể đã đặt một lớp lên trước (prepend): instance_method trả về lớp đó,
        # lấy nhầm nó làm hàm gốc thì gọi vòng tới tràn, và lúc trả lại sẽ xoá mất hàm thật
        def beneath(place, name)
          front = place.ancestors.take_while { |one| !one.equal?(place) }
          found = place.instance_method(name)
          found = found.super_method while found && front.include?(found.owner)
          found
        end

        def wrap(place, name, original, check, around)
          guard = self
          place.send(:define_method, name) do |*args, **options, &block|
            by_bot = guard.send(:watched?)
            check.call(self, args, options) if by_bot
            run = -> { original.bind(self).call(*args, **options, &block) }
            (by_bot && around ? around.call(args[0], &run) : run.call).tap { guard.send(:stay) if by_bot }
          end
        end

        def uninstall
          @swaps.to_a.reverse_each do |place, name, original, hidden|
            original.owner == place ? place.send(:define_method, name, original) : place.send(:remove_method, name)
            place.send(:private, name) if hidden && original.owner == place
          end
          @swaps = []
        end

        # Lời gọi này có phải soi không: do code của bot (kể cả đi vòng qua thư viện Ruby như FileUtils), hoặc do plugin khác mà bot vừa gọi tới.
        # @plugin là file của plugin đó, nil khi chính code của bot gọi. Việc của luồng khác, và plugin tự làm việc của nó, thì không soi
        def watched?
          return false unless watching?

          @plugin = @odd = nearest = outer = nil
          caller_locations(2).each do |place|
            file = path_of(place)
            next if file == own_file || file.start_with?('<internal')
            break if file == SOURCE
            next if outer.nil? && library?(file)
            # Chỗ lạ: cứ đi tiếp ra ngoài, plugin gọi nó thì là việc của plugin, code của bot gọi nó thì là của bot
            next @odd ||= file if outer.nil? && !plugin_file?(file) && !encoded?(file)

            nearest ||= file
            outer = place
          end
          return true unless outer
          return false if itself?(outer)

          @plugin = nearest
          true
        end

        def plugin?
          !@plugin.nil?
        end

        # Hàm mà bot (hay SketchUp, trong lúc bot chạy) gọi vào plugin: plugin tự theo dõi model, hoặc khung chat ghi dấu thao tác và chạy nhịp của nó
        def itself?(place)
          return true if place.base_label =~ REACTION

          file = path_of(place)
          own?(file) && (File.basename(file) == 'ruby_runner.rb' || place.label.start_with?('block'))
        end

        def own?(file)
          file.start_with?("#{File.dirname(own_file)}/")
        end

        def plugin_file?(file)
          own?(file) || library_roots.any? { |dir| dir.include?('/plugins/') && file.downcase.start_with?(dir) }
        end

        # Mã đã mã hoá của Megasu: đường dẫn ghi trong đó là của máy hãng, không có trên máy này, hoặc nằm ngoài Plugins.
        # Code bot tự eval thì không tính, file bot viết ra rồi nạp thì có thật trên đĩa
        def encoded?(file)
          return false if file.start_with?('(eval') || !PluginCommands.loaded?
          return true if @inside

          (@encoded ||= {}).fetch(file) { @encoded[file] = file.downcase.split('/').any? { |part| part =~ /\Amegasu(?:\.\w+)?\z/ } || !File.exist?(file) }
        end

        # Thư viện của Ruby và của SketchUp
        def library?(file)
          !plugin_file?(file) && library_roots.any? { |dir| file.downcase.start_with?(dir) }
        end

        # Bộ theo dõi của khung chat và plugin khác cũng hẹn giờ trong lúc code của bot đang chạy, nên chỉ xét dòng gọi thẳng từ code đó
        def direct_call?
          place = caller_locations(1).find { |l| l.path.to_s.tr('\\', '/') != own_file }
          !place.nil? && (place.path == SOURCE || place.path.to_s.start_with?('(eval'))
        end

        def path_of(place)
          place.path.to_s.dup.force_encoding('UTF-8').scrub.tr('\\', '/')
        end

        def own_file
          @own_file ||= __FILE__.dup.force_encoding('UTF-8').tr('\\', '/')
        end

        def library_roots
          return @roots if @roots_of == $LOAD_PATH.size

          @roots_of = $LOAD_PATH.size
          @roots = $LOAD_PATH.map { |dir| "#{dir.to_s.dup.force_encoding('UTF-8').tr('\\', '/').downcase.chomp('/')}/" }.select { |dir| dir =~ %r{\A(?:[a-z]:)?/.} }
        end

        def path?(value)
          value.is_a?(String) || value.respond_to?(:to_path)
        end

        def piped?(value)
          value.is_a?(String) && value.start_with?('|')
        end

        def writes?(mode)
          return (mode & WRITE_FLAGS) != 0 if mode.is_a?(Integer)

          !(mode.to_s.split(':').first.to_s =~ /[wa+]/).nil?
        end

        def touch(action, file)
          return true unless path?(file)

          file = file.respond_to?(:to_path) ? file.to_path : file
          return true if file.empty?

          reason = plugin? ? @permit.plugin_refusal(action, file, plugin_folder) : @permit.refusal(action, file)
          refuse(reason && !plugin? && @odd ? "#{reason} (Gọi từ #{@odd})" : reason)
          true
        end

        # Thư mục riêng của plugin đang làm: Plugins/ten và mọi thứ trong đó
        def plugin_folder
          return if @plugin.empty?

          root = library_roots.find { |dir| dir.include?('/plugins/') && @plugin.downcase.start_with?(dir) }
          root && @plugin[0, root.size] + @plugin[root.size..-1].split('/').first.sub(/\.\w+\z/, '')
        end

        def shell(command)
          refuse(@permit.shell_refusal(Array(command).flatten.grep(String).join(' '), plugin?))
        end

        def close
          refuse(@permit.close_refusal(plugin?))
        end

        # SketchUp 2027 mở file vào tab mới và chuyển sang đó: phần còn lại của lệnh không được chạy vào tab ấy
        def stay
          refuse(MOVED) if moved?
        end

        def moved?
          defined?(Sketchup) && Tab.multi? && !@home.equal?(Sketchup.active_model)
        end

        def refuse(reason)
          return unless reason

          @refused << reason
          raise Refused, reason
        end
      end
    end

    # Những gì một lần chạy Ruby được phép làm: bot đã khai và người dùng đã bấm cho phép, hoặc cổng quyền cho sẵn
    class Permit
      # approved: người dùng vừa bấm Cho phép cho đúng đoạn code này
      # plugins: loại việc người dùng vừa đồng ý cho lệnh của plugin khác, đúng như câu hỏi đã ghi
      # fresh: được tạo file mới chưa khai ở đâu: :any (đã thấy đúng đoạn code này), :inside (đã bấm Cho phép hết lượt cho việc ghi file), :none
      def initialize(gate, deletes: [], writes: [], approved: false, programs: false, plugins: [], code: '', fresh: approved ? :any : :none)
        @gate = gate
        @code = code
        @plugins = plugins.include?(Risk::PLUGIN)
        @closes = plugins.include?(Risk::CLOSE)
        @deletes = deletes.map { |f| gate.real_path(f) }
        @writes = writes.map { |f| gate.real_path(f) }
        @approved = approved
        @fresh = fresh
        @programs = programs
      end

      def same_file?(one, other)
        @gate.same?(one, other)
      end

      # Cấp Toàn quyền: không có ai ở máy
      def nobody?
        @gate.full?
      end

      def refusal(action, file)
        real = @gate.real_path(file)
        return OWN_FILES if private_place?(action, real)
        return if @gate.full? && (action == :read || own_place?(real))
        return Guard.aside { @gate.full.way(action == :save ? :write : action, file) } if @gate.full?
        return if action == :read || action == :save && @gate.saves_open?(file)
        return 'Đang ở cấp Plan: không ghi, không xoá file.' if @gate.plan?

        case action
        when :write, :save
          return if own_place?(real) || @writes.include?(real)
          return @gate.made(file) && nil if !File.exist?(file) && (fresh?(file) || temporary?(real) || @gate.free_to_write?(file))
          return if just_made?(file, real) || @gate.free_to_write?(file)

          # Khai đường dẫn này trong ghi_de cũng không đủ, vì ô cho phép chỉ dành cho model.save
          return ask_again("ghi thẳng vào file đang mở, không phải model.save", :write, file, plugin: false) if @gate.saves_open?(file)

          told(File.exist?(file) ? 'lưu đè lên' : "ghi file#{' ngoài thư mục dự án' unless @gate.inside?(file)}", file, 'ghi_de')
        else
          return if own_place?(real) || just_made?(file, real) || @deletes.any? { |d| real == d || real.start_with?("#{d}/") } || @gate.free_to_delete?(action, file)

          told(action == :rename ? 'đổi tên hoặc dời' : 'xoá', file, 'xoa')
        end
      end

      # Plugin khác đụng file theo lệnh của bot: như bot tự làm, trừ cài đặt và file tạm của chính plugin đó
      def plugin_refusal(action, file, folder)
        action = :write if action == :save
        return if @gate.full? && plugins_own?(@gate.real_path(file), folder) && !private_place?(action, @gate.real_path(file))

        reason = refusal(action, file)
        return reason if reason.nil? || reason == OWN_FILES || @gate.plan?
        return if plugins_own?(@gate.real_path(file), folder)

        ask_again("#{action == :write ? 'ghi vào' : action == :rename ? 'đổi tên hoặc dời' : 'xoá'} \"#{file}\"", action, file)
      end

      # Mã lệnh Megasu đang được gọi. Lệnh chỉ vẽ thì theo cấp độ như mọi lệnh vẽ, còn lại phải được đồng ý
      def command_refusal(name)
        return PluginCommands::STUCK if PluginCommands::HANGS.include?(name.to_s)
        return if @plugins || @gate.full? || PluginCommands.safe?(name)

        ask_again("chạy lệnh #{name}")
      end

      def plugin_menu_refusal
        # Lệnh menu lưu file bằng mã riêng của SketchUp, không qua chỗ soi nào, nên cất file đang mở trước
        return refusal(:write, Sketchup.active_model.path) if @gate.full? && File.file?(Sketchup.active_model&.path.to_s)
        return if @gate.full?

        ask_again('gọi lệnh menu có thể lưu, mở hoặc đóng file') unless @plugins
      end

      def link_refusal(plugin)
        return if @gate.full?
        return if plugin ? @plugins || bypass? : @programs

        ask_again('mở một địa chỉ ra ngoài SketchUp')
      end

      OWN_FILES = 'Luật cứng: cài đặt, đoạn chat và bản sao lưu của khung chat chỉ người dùng được đụng vào.'

      def menu_refusal
        return if @approved && !@gate.plan?

        'Luật cứng: lệnh menu này có thể lưu, mở hoặc đóng file. Lưu thì dùng model.save và khai đường dẫn ở ghi_de.'
      end

      def shell_refusal(command, plugin = false)
        return 'Đang ở cấp Plan: không chạy chương trình.' if @gate.plan?
        return Guard.aside { @gate.full.shell(command) } if @gate.full?
        return ask_again('chạy chương trình trên máy') if plugin && !@plugins && !bypass?
        return if @programs && command !~ Gate::SHELL_TOUCH && command !~ Gate::REDIRECT

        'Luật cứng: không xoá, dời hay ghi file bằng lệnh của máy, và chưa được phép thì không chạy chương trình. ' \
          'Muốn xoá hoặc ghi file thì dùng File.delete, File.write và khai đường dẫn ở xoa, ghi_de.'
      end

      def close_refusal(plugin = false)
        return if !@gate.unsaved? || (plugin ? @closes : @approved)
        return FullAccess::SAVE_FIRST if @gate.full?
        return ask_again('bỏ model đang có thay đổi chưa lưu', :close) if plugin

        'Luật cứng: model đang có thay đổi chưa lưu, không tự đóng hay mở model khác. Hỏi người dùng muốn lưu không.'
      end

      private

      def bypass?
        @gate.mode == 'bypassPermissions'
      end

      # Bot không biết trước plugin khác làm gì nên không khai được: nhớ lại đoạn code này, lần sau thì khung chat hỏi người dùng
      def ask_again(what, action = nil, file = nil, plugin: true)
        return 'Đang ở cấp Plan: không chạy lệnh của plugin khác.' if @gate.plan?

        @gate.hold(@code, action, file, plugin: plugin)
        "Luật cứng: lệnh này định #{what}, chưa được phép. Cần làm thật thì gọi lại run_ruby y nguyên đoạn code này, khung chat sẽ hỏi người dùng. Đừng tìm cách khác."
      end

      # Trong thư mục của plugin đó thì trừ file mã; trong thư mục cài đặt của Windows thì trừ file thiết kế
      def plugins_own?(real, folder)
        within = ->(dir) { !dir.to_s.empty? && real.start_with?("#{@gate.real_path(dir)}/") }
        return true if within[ENV['TEMP']]
        return real !~ /\.(?:rb|rbe|rbs)\z/ if within[folder]
        return false if real.include?('/plugins/')

        !Gate::DESIGN_FILES.include?(File.extname(real)) && %w[APPDATA LOCALAPPDATA ProgramData].any? { |name| within[ENV[name]] }
      end

      def fresh?(file)
        @fresh == :any || (@fresh == :inside && @gate.inside?(file))
      end

      # File bot tạo từ tin nhắn này: lệnh đã được phép thì sửa, xoá tiếp được, file tạm thì lúc nào cũng được
      def just_made?(file, real)
        @gate.made?(file) && (@fresh != :none || temporary?(real))
      end

      # Dữ liệu của khung chat, có khoá ký comment và công tắc quyền: không ghi được chỗ nào ngoài thư mục tạm; không đọc được cài đặt và đoạn chat
      def private_place?(action, real)
        root = @gate.own_roots.find { |dir| real == dir || real.start_with?("#{dir}/") }
        return false if own_place?(real) || root.nil?

        action != :read || !(real =~ %r{\A#{Regexp.escape(root)}/(?:settings\.json|cai_dat\.json|dien_thoai\.json|chats/|#{Links::KEYS}/)}).nil?
      end

      # Thư mục tạm riêng của khung chat
      def own_place?(real)
        real.start_with?("#{@gate.real_path(Store.run_dir)}/")
      end

      # File mới trong thư mục tạm của Windows, do thư viện Ruby tự tạo
      def temporary?(real)
        folder = ENV['TEMP'].to_s
        !folder.empty? && real.start_with?("#{@gate.real_path(folder)}/")
      end

      def told(action, file, name)
        "Luật cứng: chưa được phép #{action} \"#{file}\". Gọi lại run_ruby và khai đường dẫn đầy đủ trong #{name}, khung chat sẽ hỏi người dùng. Đừng tìm cách khác."
      end
    end
  end
end
