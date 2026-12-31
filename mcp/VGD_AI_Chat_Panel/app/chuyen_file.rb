# encoding: UTF-8
require 'fileutils'
require 'securerandom'

module VGD
  module AiChat
    # File gửi về điện thoại (phone_file.rb): file nào gửi được, file nào việc vừa làm ra, và chép file nặng vào thư mục GUI KHACH trong Google Drive trên máy.
    # Chỉ chép thêm: không dời, không đè, không xoá, không đụng chuyện chia sẻ của Drive. Bot không có công cụ nào dẫn tới đây.
    module Courier
      # Bot Telegram gửi được file tối đa 50 MB (core.telegram.org/bots/api, sendDocument)
      TELEGRAM = 50_000_000
      FOLDER = 'GUI KHACH'.freeze
      SETTING = 'thu_muc_gui'.freeze
      # Chép xong ổ đĩa phải còn chừng này
      RESERVE = 1024**3
      PIECE = 4 * 1024**2
      # File gửi khách xem được ngay, và file gốc (sửa được, nên hỏi có xuất ra không)
      FINAL = %w[pdf png jpg jpeg webp gif tif tiff bmp svg eps mp4 mov docx xlsx pptx csv txt md zip].freeze
      SOURCE = %w[skp layout dwg dxf max psd ai cdr pln rvt rfa ifc fbx obj 3ds stl dae kmz].freeze
      KINDS = (FINAL + SOURCE).freeze
      # Tên Google đặt cho Drive của mình khi chọn kiểu chép về máy (Mirror); có thể kèm địa chỉ mail phía sau
      MIRRORS = /\A(?:my drive|google drive|drive của tôi)(?: ?\(.+\))?\z/i.freeze
      ROOTS = ['My Drive', 'Drive của tôi'].freeze
      LABEL = 'Google Drive'.freeze
      # Nhớ chỗ Drive chừng này giây, khỏi hỏi ổ đĩa hoài
      LOOK = 60
      # Tìm file vừa làm ra: xem tối đa chừng này tên, đưa tối đa chừng này file
      NAMES = 6000
      MANY = 8
      PATH = %r{(?:[A-Za-z]:[\\/]|(?<![\w/:.])/)[^"`<>|?*\n]*?\.(?:#{KINDS.join('|')})(?![\w])}i.freeze
      BARE = /[^\s"`<>|?*:\\\/()]+\.(?:#{KINDS.join('|')})(?![\w])/i.freeze

      class << self
        # Chỉ bài test đổi: khối trả [[gốc ổ đĩa, nhãn]], và khối trả số byte còn trống của một thư mục
        attr_writer :volumes, :space

        def kind(file)
          File.extname(file.to_s).delete('.').downcase
        end

        def source?(file)
          SOURCE.include?(kind(file))
        end

        def heavy?(file)
          File.size?(file).to_i > TELEGRAM
        end

        # nil là gửi được
        def refuse(file)
          return 'File đó không còn' unless File.file?(file)
          return 'Loại file này không gửi qua đây' unless KINDS.include?(kind(file))
          return 'File trống' if File.zero?(file)

          'Đó là file của chính khung chat, không gửi' if own?(file)
        end

        # ---- file việc vừa làm ra

        # texts: các câu bot đã viết trong lượt. since: lúc lượt bắt đầu. Chữ của bot chỉ để biết chỗ mà tìm:
        # file phải thật sự được ghi trong lúc làm thì mới tính, nên chữ trong một trang web hay một file không kéo được file cũ nào vào đây
        def fresh(texts, folders, since)
          named = texts.flat_map { |text| text.scan(PATH) + (text.scan(/`([^`\n]+)`/).flatten + text.scan(BARE)).select { |word| word !~ %r{[\\/]} } }.uniq.first(Places::MANY)
          found = named.map { |name| Places.find(name, folders) }.compact.reject { |place| place['folder'] }.map { |place| place['path'] }
          found |= near(folders)
          sorted(found.select { |file| File.mtime(file) >= since - 2 && refuse(file).nil? })
        rescue SystemCallError
          sorted(found.to_a.select { |file| File.file?(file) && File.mtime(file) >= since - 2 && refuse(file).nil? })
        end

        # File đưa khách đứng trước file gốc, mới đứng trước cũ
        def sorted(files)
          files.uniq(&:downcase).sort_by { |file| [source?(file) ? 1 : 0, -File.mtime(file).to_f] }.first(MANY)
        end

        # Trong các thư mục và một bậc dưới
        def near(folders)
          left = NAMES
          folders.flat_map do |folder|
            %w[* */*].flat_map do |deep|
              next [] if left <= 0

              list = Dir.glob(deep, base: folder)
              left -= list.size
              list.select { |name| KINDS.include?(kind(name)) && !File.basename(name).start_with?('~$', '.') }.map { |name| File.join(folder, name) }.select { |file| File.file?(file) }
            end
          end
        end

        # ---- Google Drive trên máy

        # Thư mục sẽ chép vào, nil là chưa biết: không thấy Drive, hoặc thấy hơn một
        def drive
          chosen = Store.settings[SETTING].to_s
          return chosen if !chosen.empty? && File.directory?(chosen)

          sure.size == 1 ? sure.first : nil
        end

        def chosen?
          !Store.settings[SETTING].to_s.empty? && drive == Store.settings[SETTING]
        end

        def choose(folder)
          Store.save_setting(SETTING, folder.to_s.tr('\\', '/').sub(%r{(?<=[^:])/+\z}, ''))
        end

        # Các chỗ để người dùng chọn: chắc là Drive đứng trước, rồi tới thư mục có tên giống
        def choices
          (sure + @maybe.to_a).uniq(&:downcase)
        end

        # Chắc chắn là Drive: ổ ảo mang nhãn Google Drive (kiểu Stream), hoặc thư mục có dấu của Drive trong desktop.ini (kiểu Mirror)
        def sure
          return @sure if @sure && Time.now - @looked < LOOK

          @looked = Time.now
          disks = drives
          virtual, plain = disks.partition { |_, label| label == LABEL }
          found = virtual.map { |root, _| ROOTS.map { |name| File.join(root, name) }.find { |dir| File.directory?(dir) } }.compact
          alike = ([ENV['USERPROFILE'].to_s] + plain.map(&:first)).reject(&:empty?).uniq.flat_map { |root| under(root) }
          marked, @maybe = alike.partition { |dir| marked?(dir) }
          @sure = (found + marked).uniq(&:downcase)
        end

        def forget
          @sure = nil
        end

        # ---- chép

        def busy?
          @running.to_i.positive?
        end

        # Khối nhận {'tep' => chỗ đã chép, 'san' => đã có sẵn đúng bản này} hoặc {'loi' => lý do}. Chép ở luồng phụ, luồng đó không đụng gì tới khung chat
        def copy(file, base, &done)
          into = inside(base)
          size = File.size(file)
          FileUtils.mkdir_p(into)
          same = twin(file, into)
          return UI.start_timer(0, false) { done.call('tep' => same, 'san' => true) } if same

          left = [into, ENV['LOCALAPPDATA'].to_s].reject(&:empty?).map { |dir| free(dir) }.compact.min
          return UI.start_timer(0, false) { done.call('loi' => "ổ đĩa chỉ còn trống #{Stash.human(left)}, file nặng #{Stash.human(size)}") } if left && left - size < RESERVE

          @running = @running.to_i + 1
          said = nil
          thread = Thread.new do
            said = { 'tep' => carry(file, into) }
          rescue StandardError => e
            said = { 'loi' => e.message.lines.first.to_s.strip }
          end
          thread.report_on_exception = false
          timer = UI.start_timer(0.3, true) do
            next if thread.alive?

            UI.stop_timer(timer)
            @running -= 1
            done.call(said || { 'loi' => 'việc chép bị ngắt' })
          end
        rescue SystemCallError => e
          UI.start_timer(0, false) { done.call('loi' => e.message.lines.first.to_s.strip) }
        end

        def inside(base)
          File.basename(base).casecmp?(FOLDER) ? base : File.join(base, FOLDER)
        end

        private

        def own?(file)
          @gate ||= Gate.new(mode: Gate::DEFAULT, folder: '')
          real = @gate.real_path(file)
          @gate.own_roots.any? { |root| real.start_with?("#{root}/") }
        end

        # Ghi ra tên tạm, đủ cỡ rồi mới đổi về tên thật, để Drive không đẩy lên bản dở và không bao giờ đè file có sẵn
        def carry(file, into)
          before = File.stat(file)
          part = File.join(into, "~vgd_#{SecureRandom.hex(4)}.tmp")
          File.open(file, 'rb') { |from| File.open(part, 'wb') { |to| while (piece = from.read(PIECE)) do to.write(piece) end } }
          after = File.stat(file)
          raise 'file đang được ghi dở, chờ phần mềm lưu xong rồi gửi lại' unless [after.size, after.mtime] == [before.size, before.mtime] && File.size(part) == before.size

          File.utime(before.mtime, before.mtime, part)
          target = free_name(file, into)
          File.rename(part, target)
          target
        ensure
          FileUtils.rm_f(part) if part && File.exist?(part)
        end

        # Giữ chỗ bằng một tệp trống tạo mới, nên hai lần chép cùng lúc cũng không trùng tên
        def free_name(file, into)
          tail = File.extname(file)
          head = File.basename(file, tail)
          number = 1
          begin
            target = File.join(into, number == 1 ? "#{head}#{tail}" : "#{head} (#{number})#{tail}")
            File.open(target, File::WRONLY | File::CREAT | File::EXCL) { nil }
            target
          rescue Errno::EEXIST
            number += 1
            retry
          end
        end

        # Đúng bản này đã nằm ở đó rồi
        def twin(file, into)
          tail = File.extname(file)
          head = File.basename(file, tail)
          names = Dir.children(into).select { |name| name == "#{head}#{tail}" || name =~ /\A#{Regexp.escape(head)} \(\d+\)#{Regexp.escape(tail)}\z/ }
          names.map { |name| File.join(into, name) }.find { |copy| File.size(copy) == File.size(file) && (File.mtime(copy) - File.mtime(file)).abs < 2 }
        end

        def under(root)
          Dir.children(root).select { |name| name.unicode_normalize(:nfc) =~ MIRRORS }.map { |name| File.join(root, name) }.select { |dir| File.directory?(dir) }
        rescue SystemCallError, ArgumentError
          []
        end

        def marked?(dir)
          File.binread(File.join(dir, 'desktop.ini'), 20_000).to_s.delete("\0").match?(/DriveFS/i)
        rescue SystemCallError
          false
        end

        def free(dir)
          @space ? @space.call(dir) : Stash.free_space(dir)
        end

        # [[gốc, nhãn]], bỏ ổ mạng và ổ đĩa quang vì hỏi tới có thể đứng rất lâu
        def drives
          return @volumes.call if @volumes
          return [] unless WinWindow.usable?

          @ask ||= { 'GetLogicalDrives' => [], 'GetDriveTypeW' => [Fiddle::TYPE_VOIDP], 'GetVolumeInformationW' => [Fiddle::TYPE_VOIDP] * 2 + [Fiddle::TYPE_INT] + [Fiddle::TYPE_VOIDP] * 4 + [Fiddle::TYPE_INT] }
                   .map { |name, types| [name, Fiddle::Function.new(Fiddle.dlopen('kernel32')[name], types, Fiddle::TYPE_INT)] }.to_h
          mask = @ask['GetLogicalDrives'].call
          ('A'..'Z').each_with_index.select { |_, i| mask[i] == 1 }.map(&:first).map do |letter|
            root = "#{letter}:\\\0".encode('UTF-16LE')
            next if [4, 5].include?(@ask['GetDriveTypeW'].call(root))

            label = "\0".b * 522
            ok = @ask['GetVolumeInformationW'].call(root, label, 260, nil, nil, nil, nil, 0)
            ["#{letter}:/", ok.zero? ? '' : label.force_encoding('UTF-16LE').encode('UTF-8', invalid: :replace, undef: :replace)[/\A[^\0]*/]]
          end.compact
        rescue Fiddle::DLError
          []
        end
      end
    end
  end
end
