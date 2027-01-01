# encoding: UTF-8
# Kiểm tra cấp Toàn quyền: không câu hỏi nào, file có sẵn được cất bản cũ trước khi đè, xoá, đổi tên, chỗ cấm thì từ chối (full_access.rb, stash.rb).
#   ruby dev/test_toan_quyen.rb           (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# File bị đè, xoá trong test là file thật trong thư mục tạm.
require 'json'
require 'socket'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
Encoding.default_external = 'UTF-8'
BOX = File.realpath(Dir.mktmpdir('vgd_tq')).dup.force_encoding('UTF-8').tr('\\', '/')
ENV['LOCALAPPDATA'] = "#{BOX}/nha/AppData/Local"
ENV['APPDATA'] = "#{BOX}/nha/AppData/Roaming"
ENV['USERPROFILE'] = "#{BOX}/nha"
ENV['SystemRoot'] = "#{BOX}/Windows"
ENV['TEMP'] = ENV['TMP'] = ENV['TMPDIR'] = "#{BOX}/tam"
require File.join(__dir__, 'fake_sketchup.rb')

# SketchUp thật ghi file bằng mã riêng, không qua File của Ruby
class FakeModel
  WRITES = File.method(:write)
  def save(path = @path, *)
    WRITES.call(path, 'mới')
    true
  end
end

module UI
  class << self
    def inputbox(*)
      raise 'hộp thoại đã mở'
    end
  end
end

module FullTest
  C = VGD::AiChat
  HOME = "#{BOX}/du an"
  @fails = []

  class << self
    def check(name, ok, detail = nil)
      puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
      @fails << name unless ok
    end

    # Lượt mới, đúng một người có thể bấm là @asked, và người đó luôn từ chối
    def turn(mode: C::FullAccess::MODE, **more)
      @asked = []
      @tools = C::Tools.new { |kinds, files, _detail, &done| @asked << [kinds, files]; done.call(false) }
      @tools.gate = @gate = C::Gate.new(mode: mode, folder: HOME, text: 'làm đi', model: Sketchup.active_model, turn: "l#{@count = @count.to_i + 1}", **more)
    end

    def ruby(code, xoa: [], ghi_de: [])
      result = nil
      @tools.call('run_ruby', { 'code' => code, 'xoa' => xoa, 'ghi_de' => ghi_de }) { |r| result = r }
      [result['content'][0]['text'], result['isError']]
    end

    # Như Claude Code: hook trước, còn phải hỏi thì mới tới approve. true là được chạy
    def native(tool, input)
      said = @tools.check('tool_name' => tool, 'tool_input' => input).dig('hookSpecificOutput')
      @why = said.to_h['permissionDecisionReason'].to_s
      return true if said.nil?

      @asked << 'hook hỏi' if said['permissionDecision'] == 'ask'
      false
    end

    def sh(command)
      native('Bash', 'command' => command)
    end

    def put(name, words = 'cũ')
      file = name.start_with?(BOX) ? name : "#{HOME}/#{name}"
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, words)
      file
    end

    def read(file)
      File.file?(file) ? File.read(file, encoding: 'UTF-8') : nil
    end

    def kept(turn = @gate.full.turn)
      C::Stash.of_turn(turn).select { |row| row['ban'] }.map { |row| [File.basename(row['goc']), read(C::Stash.copy_of(row))] }.sort
    end

    def run
      Sketchup.active_model = Sketchup::Model.new(put('nha.skp'))
      ten_files
      deletes
      never
      dialogs
      claude_code
      shell
      tickets
      give_back
      no_room
      switch
      @fails
    ensure
      FileUtils.rm_rf(BOX)
    end

    def ten_files
      files = Array.new(10) { |i| put("to #{i}.txt", "cũ #{i}") }
      turn
      said = files.map { |file| ruby("File.write('#{file}', 'mới')") }
      check '10 file lưu đè liên tiếp: không câu hỏi nào, file nào cũng được đè', said.none?(&:last) && @asked.empty? && files.all? { |f| read(f) == 'mới' }, [said.first, @asked]
      check '10 bản cũ còn đủ, đúng nội dung', kept == Array.new(10) { |i| ["to #{i}.txt", "cũ #{i}"] }, kept
      ruby("File.write('#{files[0]}', 'mới hơn')")
      check 'đè lại trong cùng lượt thì không cất bản của chính bot', kept.size == 10
      check 'lời kể cuối lượt', C::Stash.told(@gate.full.turn).start_with?('Toàn quyền: đã đè 10 file. Bản cũ cất đủ'), C::Stash.told(@gate.full.turn)
      old = put('mot.txt')
      turn
      ruby("10.times { |i| File.write('#{HOME}/to ' + i.to_s + '.txt', 'x') }")
      check 'đường dẫn ghép trong vòng lặp cũng được, vì soi lúc chạy', kept.size == 10 && @asked.empty?
      turn
      check 'lưu model đang mở', !ruby('Sketchup.active_model.save')[1] && read("#{HOME}/nha.skp") == 'mới' && kept == [['nha.skp', 'cũ']], kept
      turn
      ruby("File.write('#{old}', '1'); FileUtils.mv('#{old}', '#{HOME}/hai.txt'); File.write('#{HOME}/hai.txt', '2')")
      check 'đè rồi đổi tên rồi đè tiếp: bản đầu vẫn còn', kept == [['mot.txt', 'cũ']] && read("#{HOME}/hai.txt") == '2', kept
      turn
      put('mot.txt', 'cũ lắm')
      ruby("File.rename('#{old}', '#{HOME}/ba.txt'); File.write('#{HOME}/ba.txt', '3')")
      check 'đổi tên rồi đè: bản đầu vẫn còn', kept == [['mot.txt', 'cũ lắm']], kept
    end

    def deletes
      3.times { |i| put("bo/con/#{i}.txt", i.to_s) }
      turn
      said = ruby("FileUtils.rm_rf('#{HOME}/bo')")
      check 'xoá cả thư mục: cất từng file bên trong', !said[1] && !Dir.exist?("#{HOME}/bo") && kept == [%w[0.txt 0], %w[1.txt 1], %w[2.txt 2]] && @asked.empty?, [said, kept]
      turn
      check 'file mới thì không cất gì', !ruby("File.write('#{BOX}/ngoai.txt', 'x'); File.delete('#{BOX}/ngoai.txt')")[1] && kept.empty? && C::Stash.told(@gate.full.turn).nil?
    end

    def never
      system = put("#{BOX}/Windows/he_thong.ini")
      code = put("#{ENV['APPDATA']}/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/gate.rb")
      other = put("#{ENV['APPDATA']}/SketchUp/SketchUp 2024/SketchUp/Plugins/khac/a.rb")
      login = put("#{ENV['USERPROFILE']}/.claude/settings.json")
      boot = "#{ENV['APPDATA']}/Microsoft/Windows/Start Menu/Programs/Startup/x.bat"
      own = put("#{C::Store.root}/settings.json", '{}')
      copies = put("#{C::Stash.room}/thu.txt")
      turn
      list = [system, code, login, own, copies].flat_map { |file| ["File.write('#{file}', 'x')", "File.delete('#{file}')"] } + ["File.write('#{boot}', 'x')", "FileUtils.rm_rf('#{ENV['APPDATA']}')", "FileUtils.rm_rf('#{BOX}/Windows')"]
      open_ways = list.reject { |line| ruby(line)[1] }
      safe = [system, code, login, copies].all? { |file| read(file) == 'cũ' } && read(own) == '{}' && read(other) == 'cũ' && !File.exist?(boot)
      check 'thư mục Windows, mã và dữ liệu khung chat, khoá đăng nhập, chỗ tự chạy: từ chối luôn, không hỏi', open_ways.empty? && safe && @asked.empty?, [open_ways, safe, @asked]
      ways = [system, code, login, own, copies].flat_map { |file| [['Write', { 'file_path' => file, 'content' => 'x' }], ['Bash', { 'command' => "rm '#{file}'" }]] }
      open_ways = ways.select { |tool, input| native(tool, input) }
      check 'qua công cụ của Claude Code cũng vậy', open_ways.empty? && @asked.empty?, open_ways
      check 'lời từ chối bảo làm tiếp việc khác, và được kể lại', ruby("File.delete('#{system}')")[0].include?('làm tiếp phần còn lại') && C::Stash.told(@gate.full.turn).include?('Bỏ qua'), C::Stash.told(@gate.full.turn)
      check 'plugin khác thì sửa được, có bản cũ', !ruby("File.write('#{other}', 'x')")[1] && kept == [['a.rb', 'cũ']]
      check 'không tắt được cấp, không sửa được danh sách bằng mã của khung chat', ruby('VGD::AiChat::Store.save_setting("allow_full", true)')[1]
      turn(every_time: true)
      put('mot.txt')
      check 'Claude bên ngoài (every_time) không bao giờ được cấp này', !@gate.full? && @gate.mode == 'acceptEdits' && ruby("File.write('#{HOME}/mot.txt', 'x')")[1]
    end

    def dialogs
      turn
      UI.asked = []
      said, wrong = ruby("UI.messagebox('Xong rồi'); 7")
      check 'hộp thoại chỉ có nút OK: tự đóng, kể lại cho bot', !wrong && UI.asked.empty? && said.include?('Xong rồi') && said.include?('7'), said
      check 'hộp hỏi Có Không, hộp nhập, hộp chọn file: không mở', ["UI.messagebox('Đè nhé?', 4)", "UI.inputbox(['Cao'])"].all? { |line| ruby(line)[1] } && UI.asked.empty?
      Sketchup.active_model.define_singleton_method(:modified?) { true }
      said, wrong = ruby("Sketchup.open_file('#{HOME}/khac.skp')")
      check 'mở file khác khi chưa lưu: không hỏi, bảo lưu trước', wrong && said.include?('Lưu trước') && @asked.empty?, said
      Sketchup.active_model.define_singleton_method(:modified?) { false }
      check 'đã lưu thì mở luôn', !ruby("Sketchup.open_file('#{HOME}/khac.skp')")[1]
      Sketchup.active_model = Sketchup::Model.new("#{HOME}/nha.skp")
      turn
      result = nil
      @tools.call('suggest_rule', { 'noi_dung' => 'x' }) { |r| result = r }
      check 'đề nghị lưu quy tắc: không chờ bấm, không tự lưu', result['isError'] && @asked.empty? && C::Rules.list.empty?
      turn(mode: 'bypassPermissions')
      UI.asked = []
      ruby("UI.messagebox('Chào')")
      check 'cấp khác thì hộp thoại vẫn mở như cũ', UI.asked == ['Chào']
    end

    def claude_code
      file = put('ghi.txt')
      turn
      check 'Write, Edit lên file có sẵn: chạy luôn, có bản cũ', native('Write', 'file_path' => file, 'content' => 'x') && native('Edit', 'file_path' => put('nha.layout'), 'new_string' => 'x') && kept == [['ghi.txt', 'cũ'], ['nha.layout', 'cũ']] && @asked.empty?, [kept, @why]
      check 'file mới, tìm web, đọc file ở xa: chạy luôn', native('Write', 'file_path' => "#{HOME}/moi.txt", 'content' => 'x') && %w[WebSearch Read].all? { |tool| @gate.native(tool, 'file_path' => "#{BOX}/x").answer == :run }
    end

    def shell
      reset = -> { %w[a.txt b.txt c.txt sub/d.txt].each { |f| put(f) }; FileUtils.rm_rf("#{HOME}/dich"); FileUtils.mkdir_p("#{HOME}/dich"); put('dich/a.txt', 'cũ ở đích'); turn }
      good = { "rm '#{HOME}/a.txt' '#{HOME}/b.txt'" => %w[a.txt b.txt], "cd '#{HOME}' && rm -f a.txt; ls" => %w[a.txt], "rm -rf '#{HOME}/sub'" => ['sub'], "del \"#{HOME}/a.txt\"" => %w[a.txt], "rm #{HOME.gsub(' ', '?')}/*.txt" => %w[a.txt b.txt c.txt],
               "Remove-Item -Recurse -Force '#{HOME}/sub' -Confirm:$false" => ['sub'], "cp '#{HOME}/a.txt' '#{HOME}/b.txt'" => %w[b.txt], "cp '#{HOME}/a.txt' '#{HOME}/dich'" => %w[a.txt], "Copy-Item -Path '#{HOME}/a.txt' -Destination '#{HOME}/c.txt'" => %w[c.txt],
               "mv '#{HOME}/a.txt' '#{HOME}/b.txt'" => %w[a.txt b.txt], "Rename-Item '#{HOME}/a.txt' b.txt" => %w[a.txt b.txt], "echo x > '#{HOME}/a.txt'" => %w[a.txt], "python x.py 2>&1" => [], 'git commit -m "move x"' => [], "cp -r '#{HOME}/dich' '#{HOME}/moi2'" => [] }
      wrong = good.reject { |line, names| reset.call; FileUtils.rm_f(Dir.glob("#{HOME}/*.txt") - %w[a b c].map { |n| "#{HOME}/#{n}.txt" }); sh(line) && @asked.empty? && kept.map(&:first) == names }
      check 'lệnh máy xoá, chép, dời viết rõ: chạy luôn, cất đúng file sẽ mất', wrong.empty?, wrong.map { |line, _| reset.call; [line, sh(line), @why, kept.map(&:first)] }
      bad = ['rm a.txt', 'rm $F', "rm '#{HOME}/a.txt' $(ls)", "find '#{HOME}' -delete", "for f in *.txt; do rm $f; done", "sed -i s/a/b/ '#{HOME}/a.txt'", "python -c \"import shutil; shutil.rmtree('x')\"", 'del *.txt', "rm -i '#{HOME}/a.txt'", "Remove-Item #{HOME.tr(' ', '_')}/a.txt,#{HOME.tr(' ', '_')}/b.txt",
             'git clean -fd', 'git checkout .', "echo x > $F", "cat a | xargs rm"]
      loose = bad.select { |line| reset.call; sh(line) || @asked.any? || !@why.include?('Viết lại') }
      check 'lệnh không biết chắc đụng file nào: từ chối kèm cách viết lại, không hỏi', loose.empty?, loose
      danger = ['shutdown /s /t 0', 'format d: /q', 'reg delete HKCU\\Software\\x /f', 'taskkill /IM sketchup.exe /F', 'Stop-Computer -Force', 'icacls C:\\ /grant x']
      loose = danger.select { |line| reset.call; sh(line) }
      check 'tắt máy, sửa ổ đĩa, registry, tắt chương trình: từ chối', loose.empty? && @asked.empty?, loose
      reset.call
      check 'system trong run_ruby cũng qua đúng chỗ đó', ruby("system('rm $F')")[1] && !ruby("system('cat #{HOME.gsub(' ', '\\\\\\\\ ')}/a.txt > /dev/null')")[1] && @asked.empty?
    end

    def ticket(ids, more = {})
      turn unless more.delete(:same)
      @gate.linked('max', { 've' => 'v1', 'viec' => ids, 'xoa' => [], 'ghi_de' => [], 'ro' => true, 'mo' => false, 'nhac' => [], 'chi_tep' => false, 'tep' => "#{HOME}/canh.max", 'chua_luu' => false }.merge(more))
    end

    def tickets
      old, link = put('canh.max'), put('hinh.jpg')
      kinds = C::Risk::TICKET.keys + %w[de ve la]
      answers = kinds.product([true, false], [true, false]).map { |id, sure, open| ticket([id], 'ro' => sure, 'mo' => open, 'ghi_de' => [old], 'chua_luu' => open).answer }.uniq
      check '3ds Max, AutoCAD, app khác: vé nào cũng chỉ có chạy hoặc từ chối', (answers - %i[run refuse]).empty?, answers
      verdict = ticket(['luu'], 'ghi_de' => [old])
      check 'lưu đè: chạy, có bản cũ', verdict.answer == :run && verdict.writes == [old] && kept == [['canh.max', 'cũ']]
      check 'trong lệnh có tên file khác chưa khai: cất luôn file đó cho chắc', ticket(['luu'], 'ghi_de' => [old], 'ro' => false, 'nhac' => [old, link]).answer == :run && kept.map(&:first) == ['canh.max', 'hinh.jpg'], kept
      check 'đường dẫn ghép: từ chối kèm cách viết lại', ticket(['luu'], 'ghi_de' => [old], 'ro' => false, 'mo' => true).then { |v| v.answer == :refuse && v.message.include?('ghi thẳng đường dẫn') } && kept.empty?
      check 'mở file khác khi chưa lưu: bảo lưu trước', ticket(['canh'], 'chua_luu' => true).message.include?('Lưu trước')
      check 'chỗ của Windows thì từ chối', ticket(['ghi'], 'ghi_de' => ["#{BOX}/Windows/he_thong.ini"]).answer == :refuse
    end

    def give_back
      file = put('quay_lai.txt', 'bản tốt')
      turn
      ruby("File.write('#{file}', 'bot làm hỏng')")
      row = C::Stash.of_turn(@gate.full.turn)[0]
      said = C::Stash.give_back(row['id'])
      check 'lấy lại được bản cũ', said.include?('Đã lấy lại') && read(file) == 'bản tốt'
      check 'bản đang có trước lúc lấy lại cũng còn', read(C::Stash.copy_of(C::Stash.list(1)[0])) == 'bot làm hỏng'
      put('cay/1.txt', 'một')
      turn
      sh("rm -r '#{HOME}/cay'")
      FileUtils.rm_rf("#{HOME}/cay")
      C::Stash.give_back(C::Stash.of_turn(@gate.full.turn)[0]['id'])
      check 'lấy lại cả thư mục đã xoá', read("#{HOME}/cay/1.txt") == 'một'
      first, second = %w[mot_luot luot_sau].map do |name|
        C::Stash.keep("#{HOME}/cay/1.txt", name, 'write')
        C::Stash.of_turn(name)[0]
      end
      check 'file chưa đổi từ lần cất trước thì dùng chung một bản', second['chung'] == true && second['ban'] == first['ban'], [first, second]
      check 'mã lạ thì báo, không làm gì', (C::Stash.give_back('la') rescue $!.message).include?('Không còn bản này')
    end

    def no_room
      files = Array.new(3) { |i| put("cho #{i}.txt", 'cũ') }
      turn
      real = C::Stash.method(:free_space)
      C::Stash.define_singleton_method(:free_space) { 1000 }
      said = ruby("File.write('#{files[0]}', 'x')")
      C::Stash.define_singleton_method(:free_space, &real)
      check 'ổ đĩa sắp đầy: bỏ qua đúng file đó, không hỏi, file còn nguyên', said[1] && said[0].include?('ổ đĩa chỉ còn') && read(files[0]) == 'cũ' && @asked.empty?, said
      check 'việc sau vẫn làm', !ruby("File.write('#{files[1]}', 'x')")[1] && read(files[1]) == 'x'
      check 'được kể lại cuối lượt', C::Stash.told(@gate.full.turn).then { |s| s.include?('đã đè 1 file') && s.include?('Bỏ qua 1 việc') && s.include?('cho 0.txt') }, C::Stash.told(@gate.full.turn)
    end

    # Chốt cuối: lỡ còn chỗ nào hỏi thì khung chat trả lời không, chứ không đứng chờ
    def switch
      chat = C::Chat.new
      turn
      chat.instance_variable_set(:@gate, @gate)
      got = []
      chat.send(:ask, [C::Risk::DELETE], ['x'], '') { |ok| got << ok }
      check 'chỗ nào lỡ còn hỏi thì trả lời không ngay, không để bot chờ', got == [false] && chat.instance_variable_get(:@questions).empty?
      C::Store.save_setting('modes', { HOME.downcase => C::FullAccess::MODE })
      check 'chưa bấm đồng ý lần nào thì cài đặt ghi sẵn cũng không có hiệu lực', (chat.send(:mode) rescue 'acceptEdits') != C::FullAccess::MODE
    end
  end
end

fails = FullTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
