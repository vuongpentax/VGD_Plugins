# encoding: UTF-8
require 'fileutils'
require 'json'
require 'securerandom'

module VGD
  module AiChat
    # Bản cũ cất lại ở cấp Toàn quyền (full_access.rb): file nào sắp bị đè, xoá, đổi tên thì chép ra đây trước.
    # Có hai chương trình cùng ghi (SketchUp và bong bóng), nên danh sách là một tệp chỉ thêm dòng vào cuối.
    # Không ghi đè, không tự xoá bản nào. Lấy lại là việc người dùng bấm, bot không có công cụ nào tới đây.
    module Stash
      LIST = 'danh_sach.jsonl'.freeze
      # Chừa lại chừng này chỗ trống trên ổ đĩa, để phần mềm đang mở còn chỗ lưu
      RESERVE = 2 * 1024**3
      SHOWN = 200
      BIG = 5 * 1024**3

      class NoRoom < StandardError; end

      class << self
        # what: :write, :delete, :rename. Trả dòng vừa ghi vào danh sách
        def keep(path, turn, what)
          path = File.expand_path(path)
          same = last_of(path)
          if same && File.file?(path) && twin?(path, copy_of(same))
            return add('luot' => turn, 'viec' => what.to_s, 'goc' => path, 'ban' => same['ban'], 'co' => same['co'], 'chung' => true)
          end

          size = weigh(path)
          free = free_space
          raise NoRoom, "ổ đĩa chỉ còn trống #{human(free)}, bản cũ nặng #{human(size)}" if free && free - size < RESERVE

          slot = File.join(Time.now.strftime('%y%m%d'), "#{Time.now.strftime('%H%M%S')}_#{SecureRandom.hex(3)}")
          target = File.join(room, slot, File.basename(path))
          FileUtils.mkdir_p(File.dirname(target))
          copy(path, target)
          add('luot' => turn, 'viec' => what.to_s, 'goc' => path, 'ban' => "#{slot}/#{File.basename(path)}", 'co' => size)
        rescue SystemCallError, IOError
          FileUtils.rm_rf(File.dirname(target)) if target
          raise
        end

        # Việc không cất bản nào mà người dùng cần biết. what: bo_qua (không làm, why là lý do), doi (dời thư mục), web (file trên OneDrive), mu (lệnh không soi được)
        def note(turn, what, path, why = nil)
          add({ 'luot' => turn, 'viec' => what, 'goc' => path, 'vi' => why }.compact)
        rescue SystemCallError
          nil
        end

        # Mới nhất đứng đầu
        def list(count = SHOWN)
          rows.reverse.first(count)
        end

        def of_turn(turn)
          rows.select { |row| row['luot'] == turn }
        end

        # Một, hai câu kể lượt vừa rồi, nil khi không đụng file nào có sẵn
        def told(turns)
          found = rows.select { |row| Array(turns).include?(row['luot']) }
          kept = found.select { |row| row['ban'] }
          missed = found.select { |row| row['viec'] == 'bo_qua' }.uniq { |row| [row['goc'], row['vi']] }
          web = found.select { |row| row['viec'] == 'web' }.map { |row| row['goc'] }.uniq
          blind = found.count { |row| row['viec'] == 'mu' }
          counts = [['write', 'đè'], ['delete', 'xoá'], ['rename', 'đổi tên']].map { |what, word| [kept.count { |row| row['viec'] == what }, word] }.reject { |n, _| n.zero? }
          said = []
          said << "Toàn quyền: đã #{counts.map { |n, word| "#{word} #{n} file" }.join(', ')}. Bản cũ cất đủ (#{human(kept.reject { |row| row['chung'] }.sum { |row| row['co'].to_i })}), lấy lại ở mục Bản cũ." if kept.any?
          said << "Bỏ qua #{missed.size} việc: #{missed.first(5).map { |row| "#{row['goc']} (#{row['vi']})" }.join('; ')}#{'...' if missed.size > 5}." if missed.any?
          said << "#{web.size} file trên OneDrive, SharePoint không cất bản cũ được, cần thì xem lịch sử phiên bản ở đó." if web.any?
          said << "Có #{blind} lệnh gọi thẳng vào Windows hoặc chạy chương trình khác, khung chat không biết nó đụng file nào." if blind.positive?
          said << "Các bản cũ đang chiếm #{human(total)} ổ đĩa, mở thư mục để dọn bớt." if kept.any? && total > BIG
          said.empty? ? nil : said.join(' ')
        end

        # Người dùng bấm Lấy lại. File đang có ở chỗ đó cũng được cất trước. Trả lời báo; lỗi thì nêu lên
        def give_back(id)
          row = rows.find { |one| one['id'] == id }
          raise 'Không còn bản này trong danh sách.' unless row && row['ban']

          from, to = copy_of(row), row['goc']
          raise 'Bản cũ này không còn trong máy.' unless File.exist?(from)

          keep(to, 'lay_lai', :write) if File.exist?(to)
          FileUtils.mkdir_p(File.dirname(to))
          copy(from, to)
          "Đã lấy lại #{to}."
        rescue NoRoom => e
          raise "Chưa lấy lại được: #{e.message}."
        rescue SystemCallError
          raise "Chưa lấy lại được #{File.basename(to.to_s)}: file đang mở trong phần mềm nào đó, hoặc thư mục cũ không ghi được. Đóng file đó rồi bấm lại."
        end

        def copy_of(row)
          File.join(room, row['ban'])
        end

        def room
          File.join(Store.root, 'sao_luu', 'toan_quyen')
        end

        def total
          rows.reject { |row| row['chung'] || row['ban'].nil? }.sum { |row| File.exist?(copy_of(row)) ? row['co'].to_i : 0 }
        end

        def human(bytes)
          bytes = bytes.to_f
          return "#{(bytes / 1024**3).round(1)} GB" if bytes >= 1024**3
          return "#{(bytes / 1024**2).round(1)} MB" if bytes >= 1024**2

          "#{(bytes / 1024).ceil} KB"
        end

        # Số byte còn trống ở ổ đĩa giữ bản cũ (hoặc giữ thư mục dir), nil khi không hỏi được
        def free_space(dir = room)
          return unless WinWindow.usable?

          FileUtils.mkdir_p(dir)
          wide = "#{dir.tr('/', '\\')}\0".encode('UTF-16LE')
          free = [0].pack('Q')
          @ask_free ||= Fiddle::Function.new(Fiddle.dlopen('kernel32')['GetDiskFreeSpaceExW'], [Fiddle::TYPE_VOIDP] * 4, Fiddle::TYPE_INT)
          @ask_free.call(wide, free, nil, nil).zero? ? nil : free.unpack1('Q')
        rescue StandardError, LoadError
          nil
        end

        private

        def add(row)
          row = { 'id' => SecureRandom.hex(5), 'luc' => Time.now.strftime('%d/%m/%Y %H:%M:%S') }.merge(row)
          FileUtils.mkdir_p(room)
          File.open(File.join(room, LIST), 'ab') do |file|
            file.flock(File::LOCK_EX)
            file.write("#{JSON.generate(row)}\n")
          end
          row
        end

        def rows
          file = File.join(room, LIST)
          return [] unless File.file?(file)

          File.read(file, encoding: 'UTF-8').each_line.map do |line|
            JSON.parse(line)
          rescue JSON::ParserError
            nil
          end.compact
        end

        def last_of(path)
          rows.reverse.find { |row| row['ban'] && row['goc'].casecmp?(path) }
        end

        # Cùng cỡ, cùng giờ ghi: file chưa đổi từ lần cất trước, khỏi chép thêm bản nữa
        def twin?(path, kept)
          File.file?(kept) && File.size(kept) == File.size(path) && (File.mtime(kept) - File.mtime(path)).abs < 0.01
        end

        def weigh(path)
          File.directory?(path) ? Dir.glob(File.join(path, '**', '*'), File::FNM_DOTMATCH).sum { |one| File.file?(one) ? File.size(one) : 0 } : File.size(path)
        end

        def copy(from, to)
          FileUtils.cp_r(from, File.directory?(from) ? File.dirname(to) : to, preserve: true)
          raise IOError, 'chép ra không đủ cỡ' if File.file?(from) && File.size(to) != File.size(from)
        end
      end
    end
  end
end
