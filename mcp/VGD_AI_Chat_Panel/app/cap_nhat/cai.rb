# encoding: UTF-8
# Trình cài bản mới (chay.rb mở), chạy bằng Ruby và mã nằm trong chính gói vừa tải (cap_nhat/goi_<bản>), vì khung chat đang chạy thì không tự thay mình được.
# Đọc việc trong cap_nhat/viec.json do khung chat ghi (cap_nhat.rb); không có tệp đó thì không làm gì.
#   1. Chờ khung chat tắt.  2. Cất bản đang có.  3. Chạy CAI_DAT.BAT của gói cho những phần thay được.
#   4. Mở khung chat mới, chờ nó báo đã hiện được trang.  5. Hỏng ở đâu cũng trả lại đúng bản đã cất rồi mở lại.
# Kết quả ghi ra cap_nhat/ket_qua.json, khung chat đọc và báo. Không bao giờ tắt SketchUp, 3ds Max, AutoCAD: phần nào đang mở thì để sau.
require 'fiddle'
require 'fileutils'
require 'json'

module VGD
  module AiChat
    module Updates
      # Cất và trả lại đúng những chỗ mà CAI_DAT.BAT thay
      class Keeper
        YEARS = (2022..2035).freeze
        TRIES = 20
        LIST = 'danh_sach.json'.freeze

        # local, roaming: LOCALAPPDATA, APPDATA
        def initialize(folder, local, roaming)
          @folder, @local, @roaming = folder, local, roaming
        end

        def places(part)
          case part
          when 'bb' then [File.join(@local, 'Programs/VGD_AI_Chat')]
          when 'su' then YEARS.flat_map { |year| %w[vgd_ai_chat vgd_ai_chat.rb].map { |name| File.join(@roaming, "SketchUp/SketchUp #{year}/SketchUp/Plugins", name) } }
          when 'max' then [File.join(@roaming, 'Autodesk/ApplicationPlugins/VGD_3dsMax_MCP')]
          # Cài đặt của phần nối AutoCAD nằm cạnh chương trình, nên chỉ cất đúng chương trình
          when 'cad' then [File.join(@local, 'VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe'), File.join(@roaming, 'Autodesk/ApplicationPlugins/VGD_AutoCAD_MCP.bundle')]
          end
        end

        def keep(parts)
          FileUtils.rm_rf(@folder)
          FileUtils.mkdir_p(@folder)
          list = parts.flat_map { |part| places(part) }.each_with_index.map do |place, i|
            has = File.exist?(place)
            FileUtils.cp_r(place, File.join(@folder, i.to_s)) if has
            raise "chưa cất đủ #{File.basename(place)}" if has && files(place) != files(File.join(@folder, i.to_s))

            [place, has]
          end
          File.write(File.join(@folder, LIST), JSON.generate(list), encoding: 'UTF-8')
        end

        def kept?
          File.file?(File.join(@folder, LIST))
        end

        def give_back
          JSON.parse(File.read(File.join(@folder, LIST), encoding: 'UTF-8')).each_with_index do |(place, has), i|
            has ? mirror(File.join(@folder, i.to_s), place) : again { remove(place) }
          end
        end

        def drop
          FileUtils.rm_rf(@folder)
        end

        private

        def files(place)
          return [File.size(place)] if File.file?(place)

          Dir.glob('**/*', File::FNM_DOTMATCH, base: place).select { |name| File.file?(File.join(place, name)) }.sort.map { |name| [name, File.size(File.join(place, name))] }
        end

        # Làm cho chỗ cũ y như bản cất: tệp thừa thì bỏ, tệp nào cũng chép lại
        def mirror(from, to)
          return again { replace(from, to) } if File.file?(from)

          again { remove(to) } if File.file?(to)
          FileUtils.mkdir_p(to)
          wanted = Dir.glob('**/*', File::FNM_DOTMATCH, base: from).select { |name| File.file?(File.join(from, name)) }
          (Dir.glob('**/*', File::FNM_DOTMATCH, base: to).select { |name| File.file?(File.join(to, name)) } - wanted).each { |name| again { FileUtils.rm(File.join(to, name)) } }
          wanted.each { |name| again { replace(File.join(from, name), File.join(to, name)) } }
        end

        # Tệp .exe đang có nơi khác chạy thì không đè được, nhưng đổi tên được; bộ cài lần sau dọn cu_*.exe
        def replace(from, to)
          FileUtils.mkdir_p(File.dirname(to))
          FileUtils.cp(from, to)
        rescue SystemCallError
          raise unless to.end_with?('.exe') && File.file?(to)

          File.rename(to, File.join(File.dirname(to), "cu_#{Process.pid}#{rand(10_000)}.exe"))
          FileUtils.cp(from, to)
        end

        def remove(place)
          FileUtils.rm_r(place) if File.exist?(place)
        end

        # Windows, phần mềm diệt virus có khi giữ tệp một lúc
        def again
          tries = 0
          begin
            yield
          rescue SystemCallError
            raise if (tries += 1) > TRIES

            sleep 0.5
            retry
          end
        end
      end

      class Installer
        # Lỗi có lời báo cho người dùng
        class Failed < StandardError; end

        NAMES = { 'su' => 'SketchUp', 'max' => '3ds Max', 'cad' => 'AutoCAD' }.freeze

        # folder: cap_nhat. box: những việc phải nhờ Windows (WindowsBox), bài test thay bằng cái giả
        def initialize(folder, box, keeper, gone: 40, alive: 120)
          @folder, @box, @keeper, @gone, @alive = folder, box, keeper, gone, alive
        end

        def run
          @order = JSON.parse(File.read(path('viec.json'), encoding: 'UTF-8'))
          note("Bắt đầu: #{@order['phan'] ? "phần #{@order['phan'].join(', ')}" : "từ #{@order['tu']} lên #{@order['len']}"}")
          FileUtils.touch(path('bat_dau'))
          @order['phan'] ? some_parts : everything
        ensure
          %w[viec.json song.json].each { |name| FileUtils.rm_f(path(name)) }
          note('Xong')
        end

        private

        def everything
          return finish(false, 'khung chat cũ chưa tắt được, nên chưa thay gì') unless closed?(@order['pid'].to_a)

          FileUtils.rm_f(path('song.json'))
          @box.busy(true)
          open = @box.running.keys
          put_in(['bb'] + NAMES.keys - open)
          @box.busy(false)
          pid = @box.start(@order['mo'])
          raise Failed, 'bản mới mở lên không chạy được' unless living?

          write('cho.json', 'ban' => @order['len'], 'phan' => open) if open.any?
          finish(true, nil, open)
          @keeper.drop
        rescue StandardError => e
          note("#{e.class}: #{e.message}")
          go_back(e, pid)
        end

        # Phần còn chờ, khung chat vẫn chạy
        def some_parts
          parts = @order['phan'] - @box.running.keys
          return finish(false, 'phần mềm vừa mở lại', @order['phan']) if parts.empty?

          put_in(parts)
          finish(true, nil, @order['phan'] - parts)
          @keeper.drop
        rescue StandardError => e
          note("#{e.class}: #{e.message}")
          @keeper.give_back if @touched
          finish(false, why(e), @order['phan'])
        end

        def put_in(parts)
          @keeper.keep(parts)
          @touched = true
          code = @box.install(parts, path('nhat_ky_cai.txt'))
          raise Failed, 'bộ cài báo lỗi' unless code == 0
        end

        def go_back(error, pid)
          if pid
            @box.quit
            closed?([pid], false)
          end
          @box.busy(true)
          @keeper.give_back if @touched
          @box.busy(false)
          finish(false, why(error))
          @box.start(@order['mo'])
          @keeper.drop
        rescue StandardError => e
          # Tới đây thì để nguyên bản đã cất, và nói rõ phải làm gì
          note("Trả lại bản cũ không được. #{e.class}: #{e.message}")
          @box.busy(false)
          finish(false, "#{why(error)}, và chưa trả lại đủ bản cũ (#{e.message}). Chạy CAI_DAT.BAT của gói cài gần nhất để cài lại")
          @box.start(@order['mo'])
        end

        def why(error)
          error.is_a?(Failed) ? error.message : "máy báo lỗi: #{error.message.to_s.lines.first.to_s.strip[0, 200]}"
        end

        # Không tự tắt sau chừng đó giây thì gọi nó tắt, như bộ cài vẫn làm
        def closed?(pids, ask = true)
          return true if within(@gone) { pids.none? { |pid| @box.alive?(pid) } }
          return false unless ask

          @box.quit
          within(@gone) { pids.none? { |pid| @box.alive?(pid) } }
        end

        def living?
          within(@alive) { (read('song.json') || {})['ban'] == @order['len'] }
        end

        def within(seconds)
          till = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
          loop do
            return true if yield
            return false if Process.clock_gettime(Process::CLOCK_MONOTONIC) > till

            sleep 0.2
          end
        end

        def finish(done, why = nil, waiting = [])
          write('ket_qua.json', @order.slice('tu', 'len', 'boi', 'nhap', 'phan').merge('xong' => done, 'ly_do' => why, 'cho' => waiting))
          note(done ? "Được. Còn chờ: #{waiting.join(', ')}" : "Hỏng: #{why}")
        end

        def path(name)
          File.join(@folder, name)
        end

        def read(name)
          JSON.parse(File.read(path(name), encoding: 'UTF-8'))
        rescue SystemCallError, JSON::ParserError
          nil
        end

        def write(name, data)
          File.write("#{path(name)}.moi", JSON.generate(data), encoding: 'UTF-8')
          File.rename("#{path(name)}.moi", path(name))
        end

        def note(line)
          File.write(path('nhat_ky.txt'), "#{Time.now.strftime('%d/%m/%Y %H:%M:%S')} #{line}\n", mode: 'a', encoding: 'UTF-8')
        end
      end

      # Phần phải nhờ Windows
      class WindowsBox
        SECONDS = 420
        PTR = Fiddle::TYPE_VOIDP
        INT = Fiddle::TYPE_INT

        def initialize(pack, program)
          @pack, @program = pack, program
        end

        def running
          Machine.running
        end

        def alive?(pid)
          Store.running?(pid)
        end

        # Mã trả về của CAI_DAT.BAT, nil là quá giờ
        def install(parts, log)
          ENV['VGD_PHAN'] = parts.join(' ')
          work = WinProcess.new(%(cmd.exe /d /s /c "CAI_DAT.BAT /im > "#{log.tr('/', '\\')}" 2>&1"), @pack)
          till = Process.clock_gettime(Process::CLOCK_MONOTONIC) + SECONDS
          sleep 0.2 while work.running? && Process.clock_gettime(Process::CLOCK_MONOTONIC) < till
          work.stop
          work.exit_code unless work.exit_code == WinProcess::STILL_ACTIVE
        ensure
          ENV.delete('VGD_PHAN')
        end

        def start(how)
          WinProcess.new(%("#{File.join(@program, 'VGD_AI_Chat.exe').tr('/', '\\')}" #{how == 'cung_windows' ? how : 'desktop'}), @program).tap(&:close).pid
        end

        # Đúng sự kiện mà CAI_DAT.BAT dùng để bảo bong bóng tắt
        def quit
          event = call('OpenEventW', [INT, INT, PTR], PTR, 2, 0, WinProcess.wide('VGD_AI_Chat_tat')).to_i
          return if event.zero?

          call('SetEvent', [PTR], INT, event)
          call('CloseHandle', [PTR], INT, event)
        end

        # Trong lúc thay tệp mà có ai bấm mở khung chat thì cửa sổ thấy sự kiện này và báo chờ (Khung.cs)
        def busy(on)
          return @busy ||= call('CreateEventW', [PTR, INT, INT, PTR], PTR, nil, 1, 0, WinProcess.wide('VGD_AI_Chat_cai')).to_i if on

          call('CloseHandle', [PTR], INT, @busy) if @busy && !@busy.zero?
          @busy = nil
        end

        private

        def call(name, types, result, *args)
          Fiddle::Function.new((@dll ||= Fiddle.dlopen('kernel32'))[name], types, result).call(*args)
        end
      end
    end
  end
end
