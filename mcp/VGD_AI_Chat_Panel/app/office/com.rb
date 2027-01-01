# encoding: UTF-8
require 'fileutils'
require 'win32ole'

# Nói chuyện với phần mềm đang mở (Word, Excel, PowerPoint, và Corel, Illustrator, Photoshop ở app/design) qua COM của Windows. Viết theo cách làm của dự án office-mcp, giấy phép MIT, xem GIAY_PHEP.txt.
module VGD
  module OfficeLink
    # Việc chưa làm được, lời ghi cho bot đọc
    class No < StandardError; end

    POINTS = 72 / 25.4
    TRUE = -1

    # Bọc một đối tượng COM. Phần mềm đang bận (ô đang gõ dở, hộp thoại đang mở, đang tính) thì từ chối cả lần gọi, chưa làm gì, nên gọi lại được
    class Com
      BUSY = /(?:0x|OLE error code:)(?:80010001|8001010a|800ac472)/i.freeze
      BUSY_WORDS = 'Office đang bận: có ô đang gõ dở, hoặc đang hiện một hộp thoại. Nhờ người dùng gõ xong hoặc đóng hộp thoại đó rồi gọi lại.'.freeze
      TRIES = 8
      WAIT = 0.25

      def initialize(object)
        @object = object
      end

      attr_reader :object

      def method_missing(name, *args)
        given = args.map { |arg| Com.bare(arg) }
        tries = 0
        begin
          Com.wrap(@object.public_send(name, *given))
        rescue WIN32OLERuntimeError => e
          raise unless e.message =~ BUSY
          raise No, Com.busy_words if (tries += 1) > TRIES

          sleep WAIT
          retry
        rescue NoMethodError
          # Lớp WIN32OLE báo kiểu này khi bản đang cài không có tên đó
          raise WIN32OLERuntimeError, "Bản đang cài không có lệnh #{name}"
        end
      end

      def respond_to_missing?(_name, _private = false)
        true
      end

      # Từng phần tử của một tập hợp (Workbooks, Paragraphs, Shapes...)
      def items
        (1..self.Count).map { |i| self.Item(i) }
      end

      class << self
        attr_writer :busy_words

        def busy_words
          @busy_words || BUSY_WORDS
        end

        def wrap(value)
          case value
          when WIN32OLE then new(value)
          when String then value.encode('UTF-8', invalid: :replace, undef: :replace)
          else value
          end
        end

        def bare(value)
          case value
          when Com then value.object
          when Hash then value.map { |key, inner| [key, bare(inner)] }.to_h
          else value
          end
        end
      end
    end

    # Phần chung của các phần mềm. Mỗi lần gọi thì nối lại từ đầu và buông ra ngay, để người dùng đóng phần mềm là nó tắt hẳn
    class Program
      # msoAutomationSecurityForceDisable: file mở ra thì macro không chạy
      NO_MACRO = 3
      # Tên công cụ mở file, để chỉ cho bot
      OPEN = 'office_open'.freeze

      def initialize
        WIN32OLE.codepage = WIN32OLE::CP_UTF8
        # Máy để ngôn ngữ khác tiếng Anh mà Office tiếng Anh thì Excel báo "Old format or invalid type library". Tên hàm, dấu phẩy cũng theo tiếng Anh
        WIN32OLE.locale = 1033
        @kept = {}
      end

      attr_reader :copied

      # turn: số của lượt chat. room: nơi cất bản trước khi sửa
      def call(name, args, turn, room)
        @turn, @room, @copied, @bare = turn, room, nil, false
        @app = connect(name == self.class::OPEN)
        result = run(name, args)
        result['ban_cu'] = bare_words if @bare
        { 'result' => result, 'sao' => @copied }
      ensure
        @app = nil
        GC.start
      end

      private

      def connect(start)
        Com.new(WIN32OLE.connect(self.class::ID))
      rescue WIN32OLERuntimeError => e
        raise No, Com.busy_words if e.message =~ Com::BUSY
        raise No, "Chưa nối được với #{label}: chưa mở file nào, hoặc vừa mở xong. Dùng #{self.class::OPEN} để mở file hoặc tạo mới. Người dùng nói #{label} đang mở sẵn thì nhờ họ bấm chuột ra ngoài cửa sổ đó một cái rồi gọi lại; vẫn không được thì #{label} đang chạy bằng quyền quản trị." unless start

        begin
          app = Com.new(WIN32OLE.new(self.class::ID))
        rescue WIN32OLERuntimeError => e
          raise No, "Không mở được #{label}: #{e.message.lines.first.to_s.strip}"
        end
        app.Visible = TRUE
        app
      end

      # File đang mở mà lần gọi này nhắm tới. change: sắp sửa, phải chắc là file nào
      def file(args, change)
        wanted = args['tep'].to_s.strip
        open = files
        raise No, "#{label} chưa mở file nào#{protected_view}. Dùng #{self.class::OPEN} để mở file hoặc tạo mới." if open.empty?

        found = if wanted.empty?
                  open.size == 1 ? open : (change ? [] : [active].compact)
                else
                  open.select { |one| [title(one), full(one), File.basename(title(one), '.*')].any? { |name| plain(name) == plain(wanted) } }
                end
        return found.first if found.size == 1

        raise No, "#{wanted.empty? ? 'Đang mở nhiều file' : "Không có file nào đang mở đúng tên \"#{wanted}\""}. Ghi tên file vào tep. Đang mở: #{open.map { |one| title(one) }.join(', ')}#{protected_view}. Chưa rõ file nào thì hỏi người dùng."
      end

      # Tên file và đường dẫn đầy đủ của một file đang mở. Mỗi hãng đặt tên thuộc tính một kiểu
      def title(doc)
        doc.Name.to_s
      end

      def full(doc)
        doc.FullName.to_s
      end

      def bare_words
        'chưa cất được bản cũ, vì file chưa lưu lần nào hoặc nằm trên OneDrive. Muốn lùi thì người dùng bấm Ctrl+Z'
      end

      def plain(name)
        name.to_s.tr('\\', '/').unicode_normalize(:nfc).downcase
      end

      def protected_view
        count = @app.ProtectedViewWindows.Count
        count.positive? ? " (có #{count} file đang ở Protected View, người dùng phải bấm Enable Editing thì mới đụng tới được)" : ''
      rescue WIN32OLERuntimeError
        ''
      end

      def editable(doc)
        raise No, "#{doc.Name} đang mở kiểu chỉ đọc, sửa cũng không lưu được. Nhờ người dùng mở lại bình thường, hoặc lưu ra file khác trước." if doc.ReadOnly == true || doc.ReadOnly == TRUE

        keep(doc)
        doc
      end

      # Trước lần sửa đầu tiên trong một lượt: cất bản đang có. Không cất được thì chưa sửa
      def keep(doc)
        key = full(doc)
        return if @kept[key] == @turn || @room.to_s.empty?

        name = title(doc)
        kind = File.extname(name)
        kind = self.class::KIND if kind.empty?
        start = File.join(@room, "#{File.basename(name, '.*')[0, 60].strip}_#{Time.now.strftime('%y%m%d_%H%M%S')}")
        target = "#{start}#{kind}"
        number = 1
        target = "#{start}_#{number += 1}#{kind}" while File.exist?(target)
        if copy(doc, target) then @copied = target
        else @bare = true
        end
        @kept[key] = @turn
      rescue WIN32OLERuntimeError, SystemCallError => e
        raise No, "Chưa sửa gì, vì không cất được bản đang có: #{e.message.lines.first.to_s.strip}"
      end

      def windows_path(path)
        path.tr('/', '\\')
      end

      def tidy(error)
        error.message.lines.map(&:strip).reject { |line| line.empty? || line =~ /\A(?:HRESULT|OLE error code|\(in |in )/ }.first(2).join(' ')
      end

      # Tắt hộp hỏi của Office trong lúc làm, xong trả lại như cũ. Phần nào phải hỏi thì khung chat đã hỏi rồi
      def quiet(name, value)
        before = @app.public_send(name)
        @app.public_send("#{name}=", value)
        yield
      ensure
        begin
          @app.public_send("#{name}=", before) unless before.nil?
        rescue WIN32OLERuntimeError, No
          nil
        end
      end

      # Chạy từng việc theo thứ tự, việc nào lỗi thì dừng và nói đã làm tới đâu
      def steps(list)
        raise No, 'cac_viec phải là danh sách, mỗi mục có viec.' unless list.is_a?(Array) && list.any? && list.all? { |one| one.is_a?(Hash) }

        done = []
        list.each_with_index do |one, i|
          done << (yield(one, i) || 'xong')
        rescue No, WIN32OLERuntimeError => e
          words = e.is_a?(No) ? e.message : tidy(e)
          raise No, "Việc #{i + 1} (#{one['viec']}) chưa làm được: #{words} #{i.zero? ? 'Chưa sửa gì.' : "Đã làm xong #{i} việc trước đó, đừng làm lại."}"
        end
        done
      end

      def need(one, *names)
        names.each { |name| raise No, "thiếu #{name}." if one[name].nil? || one[name].to_s.empty? }
      end

      # #RRGGBB sang số màu của Office
      def color(text)
        raise No, "màu phải viết kiểu #RRGGBB, không phải #{text}." unless text.to_s =~ /\A#?(\h{2})(\h{2})(\h{2})\z/

        $1.hex + $2.hex * 256 + $3.hex * 65_536
      end

      def saved?(doc)
        !doc.Path.to_s.empty?
      end

      def state(doc)
        { 'tep' => saved?(doc) ? doc.FullName.to_s.tr('\\', '/') : "#{doc.Name} (chưa lưu lần nào)", 'chua_luu' => !(doc.Saved == true || doc.Saved == TRUE), 'chi_doc' => (true if doc.ReadOnly == true || doc.ReadOnly == TRUE),
          'tu_luu' => ('đang bật AutoSave, sửa là lưu liền' if auto_save?(doc)), 'dang_mo' => (files.map(&:Name) if files.size > 1) }.compact
      end

      def auto_save?(doc)
        doc.AutoSaveOn == true || doc.AutoSaveOn == TRUE
      rescue WIN32OLERuntimeError
        # Office cũ không có AutoSave
        false
      end
    end
  end
end
