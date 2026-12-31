# encoding: UTF-8
require 'io/wait'
require 'json'
require 'socket'
require File.join(__dir__, 'chung.rb')

module VGD
  module OfficeLink
    # Archicad đang mở. Không đi qua COM: Archicad tự nghe lệnh JSON ở máy này, mỗi cửa sổ một cổng từ 19723 (có từ bản 25).
    # Lệnh có sẵn của hãng ít, nên phần vẽ và sửa nhờ add-on mở Tapir (ENZYME-APD, giấy phép MIT), người dùng tự cài.
    # Bot chỉ gọi được các lệnh có trong archicad_lenh.json, là bảng chọn sẵn: không có lệnh ghi file, đóng, mở dự án hay chạy lệnh menu.
    class Archicad < Drawing
      EXE = 'Archicad.exe'.freeze
      KIND = '.pln'.freeze
      PORTS = (19_723..19_743).freeze
      COMMANDS = File.join(__dir__, 'archicad_lenh.json').freeze
      # Gộp nhiều lệnh thành một bước lùi, lỗi thì Archicad tự trả lại như cũ
      BATCH = '2.2.0'.freeze
      PICTURE = '1.7.2'.freeze
      SAVE_SINCE = { '.pln' => '1.3.1', '.pla' => '1.6.0', '.ifc' => '1.2.6' }.freeze
      # Mở dự án rồi chờ bao lâu, giây
      START = 100
      NEED = 'Archicad này chưa có add-on Tapir nên bot chỉ xem được số bản, chưa đọc, vẽ, sửa được. Nhờ người dùng tự cài một lần: tải TapirInstaller_Win.exe (miễn phí, mã mở, cho Archicad 25 tới 30) ở trang github.com/ENZYME-APD/tapir-archicad-automation, mục Releases, đóng Archicad, chạy file đó rồi mở lại Archicad.'.freeze
      PICTURE_LIMIT = 3_500_000

      # Một cửa sổ Archicad, ở một cổng
      class Door
        CONNECT = 0.6
        ANSWER = 300
        # Archicad từ chối vì người dùng đang vẽ dở hoặc đang mở hộp thoại
        BUSY = 4001

        attr_reader :port

        def initialize(port, answer = ANSWER)
          @port, @answer = port, answer
        end

        # Có Archicad ở cổng này không
        def alive?
          ask('API.IsAlive')['isAlive'] == true
        rescue No, SystemCallError, IOError
          false
        end

        def product
          @product ||= ask('API.GetProductInfo')
        end

        # nil là chưa cài Tapir
        def tapir
          return @tapir if defined?(@tapir)

          there = ask('API.IsAddOnCommandAvailable', 'addOnCommandId' => id('GetAddOnVersion'))['available']
          @tapir = there ? run('GetAddOnVersion')['version'].to_s : nil
        end

        def since?(version)
          tapir && (parts(tapir) <=> parts(version)) >= 0
        end

        def project
          @project ||= tapir ? run('GetProjectInfo') : {}
        end

        def forget
          @project = nil
        end

        # Một lệnh của Tapir
        def run(name, params = {})
          said = ask('API.ExecuteAddOnCommand', 'addOnCommandId' => id(name), 'addOnCommandParameters' => params)['addOnCommandResponse'].to_h
          error = said['error']
          raise No, "Archicad báo: #{error.is_a?(Hash) ? "#{error['message']} (mã #{error['code']})" : error}" if error
          raise No, 'Archicad báo lệnh này không làm được.' if said == { 'success' => false }

          said
        end

        # Lệnh của hãng
        def ask(command, params = nil)
          said = JSON.parse(post(JSON.generate({ 'command' => command, 'parameters' => params }.compact)))
          return said['result'].to_h if said['succeeded']

          error = said['error'].to_h
          raise No, "Archicad #{Drawing::BUSY_WORDS}" if error['code'] == BUSY

          raise No, "Archicad báo: #{error['message'] || 'lệnh không chạy được'} (mã #{error['code']})"
        rescue JSON::ParserError
          raise No, 'Archicad trả lời không đúng dạng.'
        end

        private

        def id(name)
          { 'commandNamespace' => 'TapirCommand', 'commandName' => name }
        end

        def parts(version)
          version.to_s.scan(/\d+/).first(3).map(&:to_i)
        end

        def post(body)
          Socket.tcp('127.0.0.1', @port, connect_timeout: CONNECT) do |socket|
            socket.write("POST / HTTP/1.1\r\nHost: 127.0.0.1:#{@port}\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n".b + body.b)
            read(socket, Process.clock_gettime(Process::CLOCK_MONOTONIC) + @answer)
          end
        end

        def read(socket, limit)
          got = +''.b
          while (more = piece(socket, limit))
            got << more
            break if whole?(got)
          end
          head, body = got.split("\r\n\r\n".b, 2)
          body = unchunk(body) if chunked?(head.to_s)
          body.to_s.force_encoding('UTF-8')
        end

        def piece(socket, limit)
          left = limit - Process.clock_gettime(Process::CLOCK_MONOTONIC)
          raise No, "Archicad không trả lời sau #{@answer} giây: thường là đang hiện một hộp thoại. Nhờ người dùng coi cửa sổ Archicad. Chưa biết việc vừa gửi đã xong chưa, xem lại trước khi làm tiếp." unless left.positive? && socket.wait_readable(left)

          socket.readpartial(1 << 16)
        rescue EOFError
          nil
        end

        def whole?(got)
          split = got.index("\r\n\r\n".b)
          return false unless split

          head = got[0, split]
          return got.end_with?("0\r\n\r\n".b) if chunked?(head)

          size = head[/^content-length:\s*(\d+)/i, 1]
          size && got.bytesize >= split + 4 + size.to_i
        end

        def chunked?(head)
          head.match?(/^transfer-encoding:.*chunked/i)
        end

        def unchunk(body)
          whole = +''.b
          while (line = body.index("\r\n".b))
            size = body[0, line].to_i(16)
            break if size.zero?

            whole << body[line + 2, size]
            body = body[(line + 4 + size)..-1].to_s
          end
          whole
        end
      end

      def label
        'Archicad'
      end

      # Tra lệnh thì khỏi cần Archicad đang mở
      def call(name, args, turn, room)
        name == 'arch_help' ? { 'result' => help(args), 'sao' => nil } : super
      end

      private

      def connect(start)
        doors = found
        return doors if doors.any? || start

        raise No, 'Archicad đang chạy nhưng chưa nghe lệnh: đang mở dở, đang hiện hộp thoại, hoặc là bản 24 trở xuống (bản cũ không có đường nối này). Chờ mở xong rồi gọi lại.' if running

        raise No, "Archicad chưa mở. Dùng #{OPEN} để mở file, hoặc nhờ người dùng mở Archicad rồi gọi lại."
      end

      # Các Archicad đang mở. Hỏi mọi cổng cùng lúc, vì Windows chờ khá lâu mới báo một cổng trống
      def found
        PORTS.map { |port| Thread.new { Door.new(port) if Door.new(port, 5).alive? } }.map(&:value).compact
      end

      def run(name, args)
        case name
        when 'app_open' then opened(args['duong_dan'])
        when 'app_path' then { 'tep' => full(mine(file(args, true))), 'chua_luu' => nil }
        when 'app_save' then args['duong_dan'] ? saved_as(file(args, true), args['duong_dan']) : saved(mine(file(args, true)))
        when 'arch_info' then info(file(args, false))
        when 'arch_read', 'arch_edit' then commands(name, args)
        when 'arch_view' then view(file(args, false), args)
        when 'arch_publish' then publish(file(args, true), args)
        end
      end

      def files
        @app
      end

      # Không biết cửa sổ nào nằm trên cùng, nên mở nhiều thì phải ghi tên
      def active; end

      def title(door)
        name = door.project['projectName'].to_s
        return "Archicad cổng #{door.port}" if name.empty?

        name =~ /\.pl[nap]\z/i ? name : "#{name}#{KIND}"
      end

      # Dự án Teamwork nằm trên máy chủ, không phải file trên đĩa
      def full(door)
        at = door.project
        return '' if at['isUntitled'] || at['isTeamwork']

        (at['projectLocation'] || at['projectPath']).to_s.sub(%r{\Afile:/+(?=[a-z]:)}i, '').tr('\\', '/')
      end

      # Archicad có khi giữ file không cho chép: bản trên đĩa vẫn còn nguyên cho tới lúc lưu, mà lưu đè thì khung chat hỏi riêng
      def copy(door, target)
        @team = door.project['isTeamwork']
        super
      rescue Errno::EACCES
        @held = true
        false
      end

      def bare_words
        return 'dự án Teamwork nằm trên máy chủ nên không chép bản cũ. Muốn lùi thì người dùng bấm Ctrl+Z' if @team
        return 'Archicad đang giữ file nên chưa chép được bản cũ. Muốn lùi thì người dùng bấm Ctrl+Z' if @held

        super
      end

      def list
        @list ||= JSON.parse(File.read(COMMANDS, encoding: 'UTF-8'))
      end

      # ---- xem

      def info(door)
        about = door.product
        base = { 'ban' => "Archicad #{about['version']} (bản dựng #{about['buildNumber']}, #{about['languageCode']})", 'tapir' => door.tapir || 'chưa cài', 'tep' => name_of(door), 'dang_mo' => (files.map { |one| title(one) } if files.size > 1) }.compact
        return base.merge('can_lam' => NEED) unless door.tapir

        base.merge(tried('tang') { stories(door) }, tried('phan_tu') { counts(door) }, tried('dang_chon') { door.run('GetSelectedElements')['elements'].to_a.size }, tried('cua_so') { door.run('GetCurrentWindowType')['currentWindowType'] })
      end

      def name_of(door)
        return "#{title(door)} (Teamwork)" if door.project['isTeamwork']

        path = full(door)
        path.empty? ? "#{title(door)} (chưa lưu lần nào)" : path
      end

      # Tapir cũ thiếu một lệnh thì các phần khác vẫn xem được
      def tried(key)
        { key => yield }.compact
      rescue No
        {}
      end

      def stories(door)
        told = door.run('GetStories')
        told['stories'].to_a.map { |one| { 'so' => one['index'], 'ten' => one['name'], 'cao_do_m' => one['level']&.round(3), 'dang_xem' => (true if one['index'] == told['actStory']) }.compact }
      end

      def counts(door)
        return { 'tong' => door.run('GetAllElements')['elements'].to_a.size } unless door.since?(BATCH)

        told = door.run('GetModelSummary')
        told['byType'].to_a.map { |one| one.values_at('elementType', 'count') }.to_h.merge('tong' => told['elementCount'])
      end

      def view(door, args)
        needs(door, PICTURE, 'Xem ảnh')
        deep = door.run('GetCurrentWindowType')['currentWindowType'] == '3DModel'
        kind = deep ? 'jpg' : 'png'
        want = args['ca_ban'] && !deep ? { 'width' => 2000 } : {}
        shot = picture(door, kind, want)
        shot, kind = picture(door, 'jpg', want), 'jpg' if shot.size > PICTURE_LIMIT && kind == 'png'
        { 'anh' => shot, 'kieu' => kind == 'png' ? 'image/png' : 'image/jpeg' }
      end

      def picture(door, kind, want)
        picture_of(kind) { |path| door.run('SaveCurrentWindowAsImage', { 'imageFilePath' => windows_path(path) }.merge(want)) }
      end

      # ---- lệnh

      def help(args)
        names = Array(args['lenh']).map(&:to_s)
        words = args['tim'].to_s.downcase.split(/[^a-z0-9]+/).reject(&:empty?)
        return { 'xem' => list.reject { |_, one| one['sua'] }.keys.join(' '), 'sua' => list.select { |_, one| one['sua'] }.keys.join(' ') } if names.empty? && words.empty?

        near = names.empty? ? matching(words) : []
        shown = names.empty? ? (near.size <= 3 ? near : []) : names
        missing = shown - list.keys
        raise No, "Không có lệnh #{missing.join(', ')}. Tìm bằng tim (từ tiếng Anh), hoặc bỏ trống cả hai để xem tên các lệnh." if missing.any?
        raise No, 'Không thấy lệnh nào. Thử từ tiếng Anh khác, hoặc bỏ trống cả hai để xem tên các lệnh.' if shown.empty? && near.empty?
        return { 'lenh' => near.map { |name| "#{name}: #{list[name]['mo_ta']}" }, 'ghi_chu' => 'Gọi lại với lenh để xem tham số.' } if shown.empty?

        { 'lenh' => shown.first(8).map { |name| { 'ten' => name, 'loai' => list[name]['sua'] ? 'sua' : 'xem', 'tapir_tu' => list[name]['moi'], 'mo_ta' => list[name]['mo_ta'], 'tham_so' => list[name]['vao'] } } }
      end

      # Trúng tên thì đứng trước, trúng mô tả đứng sau
      def matching(words)
        scored = list.map do |name, one|
          [words.sum { |word| (name.downcase.include?(word) ? 3 : 0) + (one['mo_ta'].downcase.include?(word) ? 1 : 0) }, name]
        end
        best = scored.map(&:first).max
        scored.select { |score, _| score.positive? && score >= best - 2 }.sort_by { |score, name| [-score, name] }.first(12).map(&:last)
      end

      def commands(tool, args)
        door = file(args, tool == 'arch_edit')
        raise No, NEED unless door.tapir

        jobs = Array(args['cac_viec']).map.with_index { |one, i| checked(door, tool, one, i) }
        raise No, 'cac_viec phải là danh sách, mỗi mục có viec là tên lệnh và tham_so là JSON.' if jobs.empty?

        keep(door) if jobs.any? { |name, _| list[name]['sua'] }
        door.forget
        { 'ket_qua' => together?(door, jobs) ? batch(door, jobs) : one_by_one(door, jobs) }
      end

      def checked(door, tool, one, i)
        name = one.is_a?(Hash) ? one['viec'].to_s : ''
        about = list[name]
        raise No, "Chưa sửa gì. Việc #{i + 1}: không có lệnh #{name.empty? ? '(trống)' : name}. Tra tên bằng arch_help." unless about
        raise No, "Chưa sửa gì. Việc #{i + 1}: #{name} là lệnh sửa, gọi bằng arch_edit." if tool == 'arch_read' && about['sua']

        needs(door, about['moi'], "Chưa sửa gì. Lệnh #{name}")
        [name, params(one['tham_so'], i)]
      end

      def params(given, i)
        given = JSON.parse(given) if given.is_a?(String) && !given.strip.empty?
        given = {} if given.nil? || given == ''
        raise JSON::ParserError unless given.is_a?(Hash)

        given
      rescue JSON::ParserError
        raise No, "Chưa sửa gì. Việc #{i + 1}: tham_so phải là một đối tượng JSON viết đúng, ví dụ {\"elements\":[]}."
      end

      def needs(door, version, what)
        raise No, NEED unless door.tapir
        raise No, "#{what} cần Tapir #{version} trở lên, Archicad này đang có Tapir #{door.tapir}. Nhờ người dùng chạy lại TapirInstaller_Win.exe để lên bản mới, hoặc tìm lệnh khác." unless door.since?(version)
      end

      def together?(door, jobs)
        door.since?(BATCH) && jobs.any? { |name, _| list[name]['sua'] } && jobs.all? { |name, given| list[name]['gop'] && !given.key?('databaseId') }
      end

      def batch(door, jobs)
        said = door.run('ExecuteCommands', 'undoName' => 'VGD AI Chat', 'commands' => jobs.map { |name, given| { 'command' => name, 'parameters' => given } })
        return said['results'].to_a.map { |one| one['response'] } if said['success']

        failed = said['failure'].to_h
        back = said['rolledBack'] == false ? 'Archicad chưa trả lại được như cũ, xem lại bản vẽ trước khi làm tiếp.' : 'Chưa đổi gì trong bản vẽ.'
        raise No, "Việc #{failed['commandIndex'].to_i + 1} (#{failed['command'] || jobs.dig(failed['commandIndex'].to_i, 0)}) chưa làm được: #{failed['message']} #{back}"
      end

      def one_by_one(door, jobs)
        done = []
        steps(jobs.map { |name, given| { 'viec' => name, 'cho' => given } }) do |one, _|
          done << door.run(one['viec'], filled(one['cho'], done))
          done.last
        end
      end

      # {"resultOf": {"commandIndex": 0, "path": "elements[0].elementId"}} là lấy từ kết quả việc trước. Cùng cách viết với ExecuteCommands của Tapir
      def filled(value, done)
        case value
        when Array then value.map { |one| filled(one, done) }
        when Hash
          from = value['resultOf']
          return value.transform_values { |one| filled(one, done) } unless from.is_a?(Hash) && value.size == 1

          found = done[from['commandIndex'].to_i] if from['commandIndex'].to_i.between?(0, done.size - 1)
          found = from['path'].to_s.scan(/[^.\[\]]+/).inject(found) { |now, key| now.is_a?(Array) ? now[key.to_i] : (now[key] if now.is_a?(Hash)) }
          raise No, "resultOf chỉ vào chỗ không có: việc #{from['commandIndex']}, #{from['path']}." if found.nil?

          found
        else value
        end
      end

      # ---- mở, lưu, xuất

      def opened(path)
        raise No, 'Dự án mới thì nhờ người dùng tự tạo trong Archicad (File, New) để chọn đúng file mẫu.' if path.to_s.empty?

        here = holding(path)
        return info(here).merge('ghi_chu' => 'File này đang mở sẵn.') if here

        launch(path)
        limit = Process.clock_gettime(Process::CLOCK_MONOTONIC) + START
        while Process.clock_gettime(Process::CLOCK_MONOTONIC) < limit
          pause
          @app = found
          here = holding(path)
          return info(here) if here
        end
        { 'ghi_chu' => 'Đã bảo Windows mở file này bằng Archicad, nhưng chưa thấy mở xong. Chờ người dùng thấy bản vẽ hiện ra rồi gọi arch_info.' }
      end

      def holding(path)
        files.find { |door| plain(full(door)) == plain(path) }
      rescue No
        nil
      end

      # Như bấm đúp vào file: Archicad mở thêm một cửa sổ, không đụng dự án đang mở
      def launch(path)
        WIN32OLE.new('Shell.Application').ShellExecute(windows_path(path))
      rescue WIN32OLERuntimeError => e
        raise No, "Windows không mở được #{path}: #{tidy(e)}"
      end

      def pause
        sleep 2
      end

      # Dự án chung trên máy chủ thì lưu là gửi cho cả nhóm, để người dùng tự bấm
      def mine(door)
        raise No, 'Đây là dự án Teamwork chung với người khác, nhờ người dùng tự bấm gửi thay đổi (Teamwork, Send). Bot chỉ lưu ra file khác được.' if door.project['isTeamwork']

        door
      end

      def saved(door)
        needs(door, SAVE_SINCE['.pln'], 'Lưu')
        door.run('SaveProject')
        { 'da_luu' => name_of(door) }
      end

      def saved_as(door, path)
        kind = File.extname(path).downcase
        needs(door, SAVE_SINCE.fetch(kind, PICTURE), "Lưu ra #{kind}")
        before = full(door)
        write(door, path, kind)
        door.forget
        there(path)
        { 'da_luu' => path, 'dang_mo' => (full(door) unless plain(full(door)) == plain(before)) }.compact
      end

      def write(door, path, kind)
        at = windows_path(path)
        case kind
        when '.pln' then door.run('SaveProject', 'projectPath' => at)
        when '.pla' then door.run('SaveProjectAsArchive', 'archiveFilePath' => at)
        when '.ifc' then swapped(path) { |fresh| door.run('IFCFileOperation', 'method' => 'save', 'ifcFilePath' => windows_path(fresh), 'fileType' => 'ifc') }
        else swapped(path) { |fresh| door.run('SaveCurrentWindowAsImage', 'imageFilePath' => windows_path(fresh)) }
        end
      end

      # Xuất một bộ của Publisher (PDF, DWG... theo cài đặt sẵn của người dùng) vào thư mục mới, nên không đè file nào
      def publish(door, args)
        raise No, NEED unless door.tapir

        sets = door.ask('API.GetPublisherSetNames')['publisherSetNames'].to_a
        name = sets.find { |one| plain(one) == plain(args['bo']) }
        raise No, "Không có bộ xuất tên \"#{args['bo']}\". Đang có: #{sets.empty? ? 'chưa có bộ nào, người dùng tạo trong Publisher' : sets.join(', ')}." unless name

        FileUtils.mkdir_p(args['thu_muc'])
        door.run('PublishPublisherSet', 'publisherSetName' => name, 'outputPath' => windows_path(args['thu_muc']))
        made = Dir.glob('**/*', base: args['thu_muc']).select { |one| File.file?(File.join(args['thu_muc'], one)) }
        raise No, "Archicad báo xong nhưng chưa thấy file nào trong #{args['thu_muc']}. Bộ này có thể đang đặt xuất ra chỗ khác." if made.empty?

        { 'thu_muc' => args['thu_muc'], 'so_file' => made.size, 'file' => made.first(60) }
      end
    end
  end
end
