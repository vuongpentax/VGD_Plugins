# encoding: UTF-8
require 'fileutils'

module VGD
  module ClaudeChat
    # Luật cứng lúc chạy: trong khi một đoạn Ruby của bot đang chạy, mọi lần xoá, đổi tên, ghi đè file, lưu model và chạy chương trình
    # đều đi qua đây với đường dẫn thật. Lần nào chưa được phép thì dừng ngay, trước khi file bị đụng tới.
    # Chỉ bọc các hàm trong lúc đoạn code chạy và chỉ xét lời gọi từ code của bot; chạy xong trả lại nguyên hàm gốc, không ảnh hưởng plugin khác.
    module Guard
      # Không thuộc StandardError, để rescue trong code của bot (và trong FileUtils.rm_rf) không nuốt mất
      class Refused < Exception; end # rubocop:disable Lint/InheritException

      # Tên file gắn cho code của bot khi eval, để nhận ra lời gọi từ bot
      SOURCE = 'claude_chat'
      WRITE_FLAGS = File::WRONLY | File::RDWR | File::TRUNC
      MOVED = 'SketchUp đã chuyển sang tab khác. Bot chỉ làm ở tab người dùng gửi tin, nên dừng ở đây. ' \
              'Bảo người dùng qua tab đó rồi nhắn tiếp, tab đó có đoạn chat riêng.'
      NO_TIMER = 'Không hẹn giờ chạy sau (UI.start_timer): lúc đó người dùng có thể đang ở tab khác. Làm xong ngay trong lệnh này.'
      # Lệnh menu của SketchUp mà bot được gọi: đổi góc nhìn, chọn công cụ, kiểu hiển thị, scene, ẩn hiện, Undo, Redo
      MENU = /\A(?:view|select|render|page|fixNonPlanar|edit(?:Hide|Unhide|Undo|Redo))\w*:\z/.freeze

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
          swap(Sketchup.singleton_class, :send_action) { |_, args| refuse(@permit.menu_refusal) unless args[0].to_s =~ MENU }
          swap(Sketchup.singleton_class, :save_thumbnail) { |_, args| touch(:write, args[1]) }
          swap(constant('Sketchup::Model'), :close) { |*_| close }
          swap(constant('UI')&.singleton_class, :start_timer) { |*_| refuse(NO_TIMER) if Tab.multi? && direct_call? }
          swap(constant('Sketchup::Model'), :save) { |model, args| touch(:write, args.find { |a| path?(a) } || model.path) }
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

        def constant(name)
          name.split('::').reduce(Object) { |place, part| place && place.const_defined?(part, false) ? place.const_get(part, false) : nil }
        end

        def swap(place, *names, &check)
          names.each do |name|
            hidden = !place.nil? && place.private_method_defined?(name)
            next unless hidden || place&.method_defined?(name)

            original = place.instance_method(name)
            @swaps << [place, name, original, hidden]
            wrap(place, name, original, check)
            place.send(:private, name) if hidden
          end
        end

        def wrap(place, name, original, check)
          guard = self
          place.send(:define_method, name) do |*args, **options, &block|
            by_bot = guard.send(:bot_call?)
            check.call(self, args, options) if by_bot
            original.bind(self).call(*args, **options, &block).tap { guard.send(:stay) if by_bot }
          end
        end

        def uninstall
          @swaps.to_a.reverse_each do |place, name, original, hidden|
            original.owner == place ? place.send(:define_method, name, original) : place.send(:remove_method, name)
            place.send(:private, name) if hidden && original.owner == place
          end
          @swaps = []
        end

        # Lời gọi do code của bot (kể cả đi vòng qua thư viện Ruby như FileUtils), không phải của plugin khác hay của luồng khác
        def bot_call?
          return false unless @permit && Thread.current == @thread

          caller_locations(2).each do |place|
            file = place.path.to_s.tr('\\', '/')
            next if file == own_file || file.start_with?('<internal')
            return true if file == SOURCE || file.start_with?('(eval')

            root = library_roots.find { |dir| file.downcase.start_with?(dir) }
            return root.nil? || false if root.nil? || root.include?('/plugins/')
          end
          false
        end

        # Bộ theo dõi của khung chat và plugin khác cũng hẹn giờ trong lúc code của bot đang chạy, nên chỉ xét dòng gọi thẳng từ code đó
        def direct_call?
          place = caller_locations(1).find { |l| l.path.to_s.tr('\\', '/') != own_file }
          !place.nil? && (place.path == SOURCE || place.path.to_s.start_with?('(eval'))
        end

        def own_file
          @own_file ||= __FILE__.dup.force_encoding('UTF-8').tr('\\', '/')
        end

        def library_roots
          $LOAD_PATH.map { |dir| "#{dir.to_s.dup.force_encoding('UTF-8').tr('\\', '/').downcase.chomp('/')}/" }.select { |dir| dir =~ %r{\A(?:[a-z]:)?/.} }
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
          refuse(@permit.refusal(action, file)) unless file.empty?
          true
        end

        def shell(command)
          refuse(@permit.shell_refusal(Array(command).flatten.grep(String).join(' ')))
        end

        def close
          refuse(@permit.close_refusal)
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
      # fresh: được tạo file mới chưa khai ở đâu: :any (đã thấy đúng đoạn code này), :inside (đã bấm Cho phép hết lượt cho việc ghi file), :none
      def initialize(gate, deletes: [], writes: [], approved: false, programs: false, fresh: approved ? :any : :none)
        @gate = gate
        @deletes = deletes.map { |f| gate.real_path(f) }
        @writes = writes.map { |f| gate.real_path(f) }
        @approved = approved
        @fresh = fresh
        @programs = programs
      end

      def refusal(action, file)
        real = @gate.real_path(file)
        return OWN_FILES if private_place?(action, real)
        return if action == :read
        return 'Đang ở cấp Plan: không ghi, không xoá file.' if @gate.plan?

        case action
        when :write
          return if own_place?(real) || @writes.include?(real)
          return @gate.made(file) && nil if !File.exist?(file) && (fresh?(file) || temporary?(real) || @gate.free_to_write?(file))
          return if just_made?(file, real) || @gate.free_to_write?(file)

          told(File.exist?(file) ? 'lưu đè lên' : "ghi file#{' ngoài thư mục dự án' unless @gate.inside?(file)}", file, 'ghi_de')
        else
          return if own_place?(real) || just_made?(file, real) || @deletes.any? { |d| real == d || real.start_with?("#{d}/") } || @gate.free_to_delete?(action, file)

          told(action == :rename ? 'đổi tên hoặc dời' : 'xoá', file, 'xoa')
        end
      end

      OWN_FILES = 'Luật cứng: cài đặt, đoạn chat và bản sao lưu của khung chat chỉ người dùng được đụng vào.'

      def menu_refusal
        return if @approved && !@gate.plan?

        'Luật cứng: lệnh menu này có thể lưu, mở hoặc đóng file. Lưu thì dùng model.save và khai đường dẫn ở ghi_de.'
      end

      def shell_refusal(command)
        return 'Đang ở cấp Plan: không chạy chương trình.' if @gate.plan?
        return if @programs && command !~ Gate::SHELL_TOUCH && command !~ Gate::REDIRECT

        'Luật cứng: không xoá, dời hay ghi file bằng lệnh của máy, và chưa được phép thì không chạy chương trình. ' \
          'Muốn xoá hoặc ghi file thì dùng File.delete, File.write và khai đường dẫn ở xoa, ghi_de.'
      end

      def close_refusal
        return if @approved || !@gate.unsaved?

        'Luật cứng: model đang có thay đổi chưa lưu, không tự đóng hay mở model khác. Hỏi người dùng muốn lưu không.'
      end

      private

      def fresh?(file)
        @fresh == :any || (@fresh == :inside && @gate.inside?(file))
      end

      # File bot tạo từ tin nhắn này: lệnh đã được phép thì sửa, xoá tiếp được, file tạm thì lúc nào cũng được
      def just_made?(file, real)
        @gate.made?(file) && (@fresh != :none || temporary?(real))
      end

      # Dữ liệu của khung chat, có khoá ký comment và công tắc quyền: không ghi được chỗ nào ngoài thư mục tạm; không đọc được cài đặt và đoạn chat
      def private_place?(action, real)
        root = @gate.real_path(Store.root)
        return false if own_place?(real) || !(real == root || real.start_with?("#{root}/"))

        action != :read || !(real =~ %r{\A#{Regexp.escape(root)}/(?:settings\.json|chats/)}).nil?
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
