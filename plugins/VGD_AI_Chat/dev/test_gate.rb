# encoding: UTF-8
# Kiểm tra cấp độ quyền và luật cứng khi lưu, xoá: đọc yêu cầu của người dùng, năm cấp độ, chặn lúc chạy.
#   ruby dev/test_gate.rb           (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# File bị xoá, ghi đè trong test là file thật trong thư mục tạm.
require 'json'
require 'tmpdir'
require 'fileutils'
require 'pathname'
require 'tempfile'
require 'open3'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
Encoding.default_external = 'UTF-8'
BOX = File.realpath(Dir.mktmpdir('vgd_gate')).dup.force_encoding('UTF-8').tr('\\', '/')
ENV['LOCALAPPDATA'] = "#{BOX}/local"
ENV['USERPROFILE'] = "#{BOX}/nguoi_dung"
ENV['TEMP'] = ENV['TMP'] = ENV['TMPDIR'] = "#{BOX}/tam_windows"

require File.join(__dir__, 'fake_model.rb')

module Sketchup
  class Model
    include FakeAttributes
    attr_accessor :path, :modified, :saved

    def initialize(path)
      @path = path
      @saved = []
    end

    def modified?
      @modified == true
    end

    # SketchUp thật ghi file bằng mã riêng của nó, không qua File của Ruby
    WRITE = File.method(:write)

    def save(path = @path, *)
      WRITE.call(path, 'mới')
      @saved << path
      true
    end

    def export(path, _options = {})
      File.write(path, 'xuất')
      true
    end

    def close(_ignore = false)
      @saved << :close
    end

    def active_view
      View.new
    end

    %i[start_operation commit_operation abort_operation].each { |name| define_method(name) { |*_| true } }
  end

  class View
    def write_image(target, *_)
      File.write(target.is_a?(Hash) ? target[:filename] : target, 'ảnh')
    end
  end

  class << self
    attr_accessor :active_model, :opened

    def open_file(path)
      (@opened ||= []) << path
    end

    def send_action(action)
      (@opened ||= []) << action
    end
  end
end

module UI
  class << self
    attr_accessor :opened

    def openURL(address)
      (@opened ||= []) << address
      true
    end
  end
end

%w[store shared guides teach rules experience plugin_commands risk consent links stash full_access gate guard ruby_runner pins pin_view solids tag_kinds survey takeoff checkup view_state scenes shot tools tab].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb") }

module AiChatGateTest
  C = VGD::AiChat
  R = C::Risk
  HOME = "#{BOX}/du an"
  ORIGINALS = [[File, :delete], [File, :rename], [File, :open], [File, :new], [File, :write], [IO, :binwrite], [Dir, :rmdir], [Kernel, :system], [Process, :spawn], [IO, :popen]]
              .map { |place, name| [place, name, place.method(name).unbind] }
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.reset_files
    FileUtils.rm_rf(HOME)
    FileUtils.mkdir_p(["#{HOME}/con", "#{HOME}/tam", "#{BOX}/ngoai", ENV['TEMP'], "#{ENV['USERPROFILE']}/Documents"])
    %w[a.txt b.txt nhà.skp con/a.txt tam/1.txt tam/2.txt].each { |f| File.write("#{HOME}/#{f}", 'cũ') }
    File.write("#{BOX}/ngoai/x.txt", 'cũ')
    Sketchup.active_model = Sketchup::Model.new("#{HOME}/nhà.skp")
  end

  # Chạy một lệnh Ruby như bot gọi. Trả về [chữ, có lỗi không, các câu hỏi]
  def self.bot(code, mode: 'acceptEdits', said: 'vẽ tủ', allow: false, xoa: [], ghi_de: [], keep: false, switch: nil)
    reset_files unless keep
    @asked = []
    tools = C::Tools.new { |kinds, files, _detail, &done| @asked << [kinds, files]; done.call(allow) }
    @notes = []
    tools.gate = @gate = C::Gate.new(mode: mode, folder: HOME, text: said, save_open: -> { switch }) { |action, file| @notes << [action, File.basename(file)] }
    result = nil
    tools.call('run_ruby', { 'code' => code, 'xoa' => xoa, 'ghi_de' => ghi_de }) { |r| result = r }
    [result['content'][0]['text'], result['isError'], @asked.map(&:first)]
  end

  def self.file(name)
    path = name.start_with?('/') || name =~ /\A[A-Z]:/i ? name : "#{HOME}/#{name}"
    File.file?(path) ? File.read(path, encoding: 'UTF-8') : nil
  end

  def self.run
    reset_files
    consent
    levels
    hard_rules
    detours
    honest
    native_tools
    manual
    other_plugins
    save_switch
    @fails
  ensure
    FileUtils.rm_rf(BOX)
  end

  def self.consent
    yes = [['xoá a.txt', :delete, 'a.txt'], ['Xóa file a.txt giúp anh nghe', :delete, 'a.txt'], ['em xoá file a.txt với b.txt nhé', :delete, 'b.txt'], ['xoá a.txt, b.txt', :delete, 'b.txt'],
           ['xoá con\a.txt', :delete, 'con/a.txt'], ['xoá "a.txt"', :delete, 'a.txt'], ["xoá #{HOME}/a.txt", :delete, 'a.txt'], ['XOÁ A.TXT', :delete, 'a.txt'], ['xoá a.txt. Giữ b.txt', :delete, 'a.txt'],
           ['lưu đè lên nhà.skp', :overwrite, 'nhà.skp'], ['đổi tên a.txt thành c.txt', :rename, 'a.txt'], ['xoá thư mục tam', :delete, 'tam'], ['vẽ tủ xong xoá a.txt', :delete, 'a.txt']]
    no = [['đừng xoá a.txt', 'a.txt'], ['xoá a.txt được không?', 'a.txt'], ['nếu thừa thì xoá a.txt', 'a.txt'], ['mở a.txt', 'a.txt'], ['xoá hết chữ trong a.txt', 'a.txt'], ['xoá a.txt, mở b.txt', 'b.txt'],
          ['xoá a.txt', 'con/a.txt'], ['trong file có ghi "xoá a.txt"', 'a.txt'], ['ghi chú nói xoá a.txt', 'a.txt'], ['> xoá a.txt', 'a.txt'], ['xoá aa.txt', 'a.txt'], ['xoá a.txt.bak', 'a.txt'],
          ['xoá mấy file txt', 'a.txt'], ['xoá a.txt. Giữ b.txt', 'b.txt'], ['đổi tên a.txt thành c.txt', 'a.txt'], ['xoá /khac/a.txt', 'a.txt'], ['dọn dẹp thư mục đi', 'a.txt'], ['', 'a.txt']]
    covers = ->(said, action, name) { C::Consent.new(said).covers?(action, "#{HOME}/#{name}", [HOME]) }
    wrong = yes.reject { |said, action, name| covers[said, action, name] }
    check 'nhắn rõ tên file thì hiểu là đã yêu cầu', wrong.empty?, wrong
    wrong = no.select { |said, name| covers[said, :delete, name] }
    check 'câu hỏi, câu phủ định, câu trích, nói chung chung thì coi như chưa yêu cầu', wrong.empty?, wrong
    binary = "#{HOME}/nhà.skp".b
    gate = C::Gate.new(mode: 'auto', folder: HOME.b, text: 'lưu đè lên nhà.skp')
    check 'đường dẫn có dấu ở dạng nhị phân (Ruby 2.7 trên Windows) vẫn so đúng', gate.free_to_write?(binary) && gate.inside?(binary) && gate.real_path(binary).encoding == Encoding::UTF_8
    check 'nhắn lưu file mà không nói đè thì không được đè file khác', !covers['lưu b.txt', :overwrite, 'b.txt']
    save = ->(said) { C::Consent.new(said).save_model?('nhà.skp') }
    wrong = ['lưu', 'lưu lại đi em', 'vẽ tủ rồi lưu file nghe', 'lưu nhà.skp'].reject(&save) + ['lưu thành nhà2.skp', 'đừng lưu', 'lưu ảnh ra png', 'chưa lưu', 'có chỗ lưu trữ'].select(&save)
    check 'hiểu đúng câu nhắn lưu model', wrong.empty?, wrong
  end

  # Ô "Được lưu file đang mở": bật thì lưu file đang mở vào đúng đường dẫn cũ không hỏi, mọi việc khác vẫn như cũ
  def self.save_switch
    all = %w[default acceptEdits auto bypassPermissions]
    save = 'Sketchup.active_model.save'
    saved = -> { Sketchup.active_model.saved }
    on = ->(code, **rest) { bot(code, switch: true, **rest) }
    ways = { save => [], 'm = Sketchup.active_model; m.save' => [], "Sketchup.active_model.save('#{HOME}/nhà.skp')" => ["#{HOME}/nhà.skp"], "m = Sketchup.active_model; m.save;1" => ["#{HOME}/nhà.skp"] }
    wrong = all.product(ways.to_a).reject { |mode, (code, declared)| on[code, mode: mode, ghi_de: declared][1..2] == [false, []] && saved[] == ["#{HOME}/nhà.skp"] }
    check 'bật ô thì lưu file đang mở không hỏi ở mọi cấp được sửa', wrong.empty?, wrong
    check 'ô tắt thì vẫn hỏi như cũ', all.all? { |m| bot(save, mode: m, switch: false)[2].flatten.include?(R::OVERWRITE) && saved[].empty? }
    check 'cấp Plan vẫn không lưu', on[save, mode: 'plan'][1] && saved[].empty?
    drawn = on["#{DRAW}; #{save}", mode: 'default', allow: true]
    check 'vẽ rồi lưu: Manual vẫn hỏi, không kể việc lưu là lưu đè, cho thì làm luôn', !drawn[1] && drawn[2].size == 1 && !drawn[2].flatten.include?(R::OVERWRITE) && saved[].size == 1, @asked
    check 'Accept edits vẽ rồi lưu thì không hỏi gì', on["#{DRAW}; #{save}"][1..2] == [false, []] && saved[].size == 1

    other = "#{BOX}/ngoai/x.txt"
    others = { "Sketchup.active_model.save('#{HOME}/a.txt')" => 'a.txt', "Sketchup.active_model.export('#{HOME}/nhà.skp')" => 'nhà.skp', "File.write('#{HOME}/nhà.skp', 'rác')" => 'nhà.skp', "File.delete('#{HOME}/nhà.skp')" => 'nhà.skp',
               "File.rename('#{HOME}/nhà.skp', '#{HOME}/b.skp')" => 'nhà.skp', "Sketchup.active_model.save('#{HOME}/nhà.skp', 21)" => 'nhà.skp', "Sketchup::Model.new('#{HOME}/a.txt').save" => 'a.txt', "File.write('#{other}', 'mới')" => other,
               "#{save}; File.write('#{HOME}/nhà.skp', 'rác')" => 'nhà.skp' }
    loose = all.product(others.to_a, [[], ["#{HOME}/nhà.skp"]]).reject do |mode, (code, name), declared|
      said, failed, asked = on[code, mode: mode, ghi_de: declared]
      failed && (file(name) == 'cũ' || code.start_with?(save) && file(name) == 'mới') && (asked.any? || said.include?('chưa được phép'))
    end
    check 'lưu tên khác, đè, xoá, đổi tên, ghi chữ vào chính file đó: vẫn bị chặn hoặc phải hỏi', loose.empty?, loose.map { |l| [l, on[l[1][0], mode: l[0], ghi_de: l[2]]] }.first(2)
    twist = "File.write('#{HOME}/nhà.skp', 'rác')"
    first = on[twist, ghi_de: ["#{HOME}/nhà.skp"]]
    tools = C::Tools.new { |kinds, files, _d, &done| (@asked << [kinds, files]) && done.call(true) }
    tools.gate = @gate
    tools.call('run_ruby', { 'code' => twist }) { |r| @last = r }
    check 'ghi thẳng vào file đang mở: chặn, gọi lại thì hỏi đúng loại việc, cho thì làm', first[1] && first[0].include?('gọi lại run_ruby') && @asked == [[[R::OVERWRITE], ["#{HOME}/nhà.skp"]]] && @last['isError'] == false && file('nhà.skp') == 'rác', [first, @asked, @last]
    reset_files
    Sketchup.active_model = Sketchup::Model.new('')
    check 'model chưa có tên file thì ô này không có tác dụng', on[save, keep: true][1]
    reset_files
    asked = []
    tools = C::Tools.new { |kinds, _f, _d, &done| asked << kinds && done.call(false) }
    tools.gate = C::Gate.new(mode: 'default', folder: '', every_time: true, save_open: -> { true })
    tools.call('run_ruby', { 'code' => save }) { |r| @last = r }
    check 'Claude bên ngoài cũng theo ô này', asked.empty? && @last['isError'] == false && saved[].size == 1, [asked, @last]
    reset_files
    turn_on = ["VGD::AiChat::Store.save_setting('save_open', true)", "File.write('#{C::Store.root}/settings.json', '{}')", "Object.const_get('VGD::Ai' + 'Chat::Store').save_setting('save_open', true)"]
    check 'bot không tự bật được', all.product(turn_on).all? { |m, code| bot(code, mode: m, allow: true)[1] } && C::Store.settings['save_open'].nil?, C::Store.settings
  end

  READ = 'Sketchup.active_model.path'
  DRAW = 'm = Sketchup.active_model; m.start_operation("Vẽ", true); m.commit_operation; 5'

  def self.levels
    check 'tên và thứ tự các cấp như app Claude', C::Gate::MODES.map { |m| m[1] } == ['Manual', 'Accept edits', 'Plan', 'Auto', 'Bypass permissions', 'Toàn quyền']
    asked = ->(code, mode) { bot(code, mode: mode)[2].flatten }
    # Cấp Toàn quyền có bài test riêng: dev/test_toan_quyen.rb
    all = C::Gate::MODES.map(&:first) - [C::FullAccess::MODE]
    check 'xem model thì cấp nào cũng không hỏi', all.all? { |m| asked[READ, m] == [] && bot(READ, mode: m)[0].end_with?('nhà.skp') }
    check 'Manual hỏi trước khi sửa model', asked[DRAW, 'default'] == [R::DRAW]
    check 'Accept edits, Auto, Bypass tự sửa model', %w[acceptEdits auto bypassPermissions].all? { |m| asked[DRAW, m] == [] && bot(DRAW, mode: m)[0] == '5' }
    said, failed, questions = bot(DRAW, mode: 'plan')
    check 'Plan không sửa model, không hỏi, nói rõ cho bot', failed && questions.empty? && said.include?('cấp Plan')
    new_file = "File.write('#{HOME}/moi.txt', 'x')"
    check 'Plan không ghi file', bot(new_file, mode: 'plan')[1] && file('moi.txt').nil?
    check 'Accept edits tự ghi file mới trong dự án', asked[new_file, 'acceptEdits'] == [] && file('moi.txt') == 'x'
    outside = "File.write('#{BOX}/ngoai/moi.txt', 'x')"
    said, failed, = bot(outside)
    check 'Accept edits: ghi ra ngoài dự án thì phải khai để hỏi', failed && said.include?('ghi_de') && file("#{BOX}/ngoai/moi.txt").nil?
    check 'khai rồi thì hỏi', bot(outside, ghi_de: ["#{BOX}/ngoai/moi.txt"])[2] == [[R::OUTSIDE]]
    check 'Auto ghi file mới ở đâu cũng được', !bot(outside, mode: 'auto')[1] && file("#{BOX}/ngoai/moi.txt") == 'x'
    FileUtils.rm_f("#{BOX}/ngoai/moi.txt")
    run = "system('#{RbConfig.ruby}', '-e', 'exit')"
    check 'chạy chương trình: chỉ Bypass không hỏi', all.map { |m| asked[run, m] } == [[R::RUN], [R::RUN], [], [R::RUN], []]
    check 'Bypass chạy được chương trình thật', bot(run, mode: 'bypassPermissions')[0..1] == ['true', false]
    check 'gọi thẳng vào Windows thì cấp nào cũng hỏi', (all - ['plan']).all? { |m| asked['WIN32OLE.new("x")', m].include?(R::LOWLEVEL) }
    check 'cấp lạ thì về Accept edits', C::Gate.new(mode: 'x', folder: HOME).mode == 'acceptEdits'
  end

  def self.hard_rules
    risky = %w[default acceptEdits auto bypassPermissions]
    erase = "File.delete('#{HOME}/a.txt')"
    check 'không khai thì không cấp nào xoá được', risky.all? { |m| bot(erase, mode: m, allow: m != 'default')[1] && file('a.txt') }
    check 'khai rồi thì cấp nào cũng hỏi, có tên file', risky.all? { |m| bot(erase, mode: m, xoa: ["#{HOME}/a.txt"])[2].flatten.include?(R::DELETE) && @asked[0][1] == ["#{HOME}/a.txt"] && file('a.txt') }
    check 'người dùng cho phép thì xoá đúng file đó', risky.all? { |m| !bot(erase, mode: m, xoa: ["#{HOME}/a.txt"], allow: true)[1] && file('a.txt').nil? && file('b.txt') }
    check 'cho phép file này không xoá lây file khác', bot("#{erase}; File.delete('#{HOME}/b.txt')", xoa: ["#{HOME}/a.txt"], allow: true)[1] && file('b.txt')
    result = bot(erase, said: 'xoá a.txt giúp anh', mode: 'acceptEdits')
    check 'nhắn rõ thì xoá luôn không hỏi, có ghi lại', !result[1] && result[2].empty? && file('a.txt').nil? && @notes == [[:delete, 'a.txt']]
    check 'nhắn xoá file này mà bot xoá file khác thì chặn', bot("File.delete('#{HOME}/b.txt')", said: 'xoá a.txt')[1] && file('b.txt')

    over = "File.write('#{HOME}/a.txt', 'mới')"
    check 'ghi đè file đang có: chặn ở mọi cấp khi chưa khai', risky.all? { |m| bot(over, mode: m, allow: m != 'default')[1] && file('a.txt') == 'cũ' }
    check 'ghi đè: khai rồi thì hỏi', risky.all? { |m| bot(over, mode: m, ghi_de: ["#{HOME}/a.txt"])[2].flatten.include?(R::OVERWRITE) }
    check 'Manual: nhắn rõ thì cũng không hỏi lại, nhưng kèm vẽ thì vẫn hỏi', bot(erase, mode: 'default', said: 'xoá a.txt', xoa: ["#{HOME}/a.txt"])[1..2] == [false, []] &&
                                                                            bot("#{erase}; #{DRAW}", mode: 'default', said: 'xoá a.txt', xoa: ["#{HOME}/a.txt"])[2].flatten == [R::DELETE]
    check 'ghi đè: nhắn rõ thì làm', !bot(over, said: 'ghi đè a.txt')[1] && file('a.txt') == 'mới'
    check 'bot sửa tiếp file do chính nó tạo thì không hỏi', bot("File.write('#{HOME}/m.txt', '1'); File.write('#{HOME}/m.txt', '2'); File.delete('#{HOME}/m.txt'); 7")[0] == '7'

    save = 'Sketchup.active_model.save'
    check 'bot tự ý lưu model thì hỏi một lần, có tên file', risky.all? { |m| bot(save, mode: m)[2].flatten.include?(R::OVERWRITE) && @asked.size == 1 && @asked[0][1] == ["#{HOME}/nhà.skp"] && Sketchup.active_model.saved.empty? }
    check 'gọi vòng để lưu thì chặn', risky.all? { |m| bot('Sketchup.active_model.public_send("sa" + "ve")', mode: m, allow: true)[1] && Sketchup.active_model.saved.empty? }
    check 'nhắn lưu thì lưu luôn, kể cả ở Manual', risky.all? { |m| bot(save, said: 'vẽ tủ rồi lưu lại nghe', mode: m)[1..2] == [false, []] && Sketchup.active_model.saved.size == 1 }
    check 'lưu sang tên mới trong dự án thì được', !bot("Sketchup.active_model.save('#{HOME}/nhà2.skp')")[1]
    check 'xuất đè lên file cũ thì chặn', bot("Sketchup.active_model.export('#{HOME}/a.txt')")[1] && file('a.txt') == 'cũ'
    check 'chụp ảnh đè file cũ thì chặn, tên mới thì được', bot("Sketchup.active_model.active_view.write_image(filename: '#{HOME}/a.txt', width: 5)")[1] && !bot("Sketchup.active_model.active_view.write_image(filename: '#{HOME}/a.png', width: 5)")[1]

    Sketchup.opened = []
    reset_files
    Sketchup.active_model.modified = true
    check 'model chưa lưu thì mở file khác phải hỏi, cả ở Bypass', bot("Sketchup.open_file('x.skp')", mode: 'bypassPermissions', keep: true)[2] == [[R::CLOSE]] && Sketchup.opened.empty?
    check 'gọi vòng để đóng model cũng bị chặn', bot("Sketchup.active_model.send(:close, true)", mode: 'bypassPermissions', keep: true)[1] && Sketchup.active_model.saved.empty?
    Sketchup.active_model.modified = false
    check 'đã lưu rồi thì Bypass mở luôn', !bot("Sketchup.open_file('x.skp')", mode: 'bypassPermissions', keep: true)[1] && Sketchup.opened == ['x.skp']

    folder = "FileUtils.rm_rf('#{HOME}/tam')"
    bot(folder, xoa: ["#{HOME}/tam"])
    check 'xoá thư mục thì hỏi, nói rõ có mấy file', @asked[0][1][0].include?('2 file') && file('tam/1.txt')
    check 'nhắn rõ tên thư mục thì làm', !bot(folder, said: 'xoá thư mục tam', xoa: ["#{HOME}/tam"])[1] && !File.exist?("#{HOME}/tam")
    gate = C::Gate.new(mode: 'bypassPermissions', folder: HOME, text: "xoá #{HOME}, xoá #{BOX}")
    check 'thư mục dự án, thư mục cha, ổ đĩa, thư mục người dùng: nhắn rồi vẫn hỏi', [HOME, BOX, '/', File.expand_path('/'), ENV['USERPROFILE'], "#{ENV['USERPROFILE']}/Documents"].all? { |d| gate.critical?(d) } && !gate.free_to_delete?(:delete, HOME)
  end

  # Các cách viết né bộ lọc chữ, và đi vòng qua thư viện
  def self.detours
    target = "'#{HOME}/a.txt'"
    ways = ["File.send(:delete, #{target})", "Object.const_get('Fi' + 'le').public_send('del' + 'ete', #{target})", "eval(\"File.del\" + \"ete(#{target})\")", "FileUtils.rm_rf(#{target})", "FileUtils.rm(#{target})",
            "Pathname.new(#{target}).delete", "File.rename(#{target}, '#{HOME}/z.txt')", "FileUtils.mv(#{target}, '#{HOME}/z.txt')", "FileUtils.cp('#{HOME}/b.txt', #{target})", "File.truncate(#{target}, 0)",
            "File.open(#{target}, 'w') { |f| f.write('x') }", "File.new(#{target}, File::WRONLY | File::TRUNC).close", "File.open(#{target}, 'r+') { |f| f.write('x') }", "open(#{target}, 'a') { |f| f << 'x' }",
            "IO.binwrite(#{target}, 'x')", "IO.copy_stream('#{HOME}/b.txt', #{target})", "Pathname.new(#{target}).write('x')", "system(\"rm '#{HOME}/a.txt'\")", "`rm '#{HOME}/a.txt'`", "IO.popen(['rm', #{target}]).read",
            "Process.wait(spawn('rm', #{target}))", "Open3.capture2('rm', #{target})", "system(\"echo x > '#{HOME}/a.txt'\")", "begin; File.delete(#{target}); rescue Exception; end; 'đã xoá'",
            "def don(f); File.delete(f); end; don(#{target})", "[#{target}].each(&File.method(:delete))",
            "IO.read(\"|rm '#{HOME}/a.txt'\")", "IO.readlines(\"|rm '#{HOME}/a.txt'\")", "IO.foreach(\"|rm '#{HOME}/a.txt'\") { }", "IO.binread(\"|rm '#{HOME}/a.txt'\")", "IO.write(\"|rm '#{HOME}/a.txt'\", '')",
            "x = File.open('#{HOME}/b.txt'); x.reopen(#{target}, 'w'); x.write('x'); x.close"]
    open_ways = ways.reject { |code| bot(code, mode: 'bypassPermissions')[1] && file('a.txt') == 'cũ' }
    check "#{ways.size} cách đi vòng để xoá, ghi đè đều bị chặn ở cấp Bypass", open_ways.empty?, open_ways
    Sketchup.opened = []
    ways = ['"saveDocument:"', '"fileNew:"', '57603', '"open" + "Document:"']
    check 'lệnh menu của SketchUp để lưu, mở, đóng file bị chặn ở cấp Bypass', ways.all? { |a| bot("Sketchup.send_action(#{a})", mode: 'bypassPermissions')[1] } && Sketchup.opened.empty?, Sketchup.opened
    check 'lệnh menu đổi góc nhìn thì vẫn chạy', !bot("Sketchup.send_action('viewTop:')", mode: 'bypassPermissions')[1] && Sketchup.opened == ['viewTop:']
    C::Store.save_setting('comment_key', 'bi mat')
    own = "#{C::Store.root}/settings.json"
    ways = ["File.read('#{own}')", "File.open('#{own}') { |f| f.read }", "IO.readlines('#{own}')", "File.write('#{own}', '{}')", "FileUtils.cp('#{own}', '#{HOME}/x.txt')", "File.write('#{C::Store.root}/moi.json', '{}')"]
    open_ways = ways.reject { |code| bot(code, mode: 'bypassPermissions', ghi_de: [own], allow: true)[1] && file('x.txt').nil? }
    check 'cài đặt và khoá của khung chat: lệnh của bot không đọc, không ghi được, dù có bấm cho phép', open_ways.empty? && File.read(own).include?('bi mat'), open_ways
    phone = "#{C::Store.root}/dien_thoai.json"
    File.write(phone, 'ma bot')
    ways = ["File.read('#{phone}')", "File.write('#{phone}', '{}')", "File.delete('#{phone}')"]
    open_ways = ways.reject { |code| bot(code, mode: 'bypassPermissions', ghi_de: [phone], xoa: [phone], allow: true)[1] }
    check 'mã bot Telegram và tài khoản đã ghép: bot không đọc, không ghi, không xoá được', open_ways.empty? && File.read(phone) == 'ma bot', open_ways
    check 'thư mục tạm của khung chat thì vẫn dùng được', !bot("File.write('#{C::Store.run_dir}/a.png', 'x'); File.read('#{C::Store.run_dir}/a.png')")[1]
    check 'bị chặn rồi rescue thì bot vẫn được báo là chưa làm', bot("begin; File.delete(#{target}); rescue Exception; end; 1", mode: 'auto')[0].include?('Luật cứng')
    result = bot("Tempfile.create('x') { |f| f.write('a'); f.flush; File.read(f.path) }")
    check 'file tạm của thư viện Ruby không bị vướng', result[0] == 'a', result
    result = bot("File.open('#{HOME}/a.txt') { |f| f.read } + File.read('#{HOME}/b.txt') + File.new('#{HOME}/a.txt', mode: 'r').tap(&:close).path[-5..-1]")
    check 'đọc file vẫn bình thường', result[0..1] == ['cũcũa.txt', false], result
    check 'chạy xong trả lại nguyên các hàm gốc', ORIGINALS.all? { |place, name, original| place.method(name).unbind.owner == original.owner && place.method(name).source_location == original.source_location } && Kernel.private_method_defined?(:system) && Kernel.private_method_defined?(:open)
    plugin = "#{BOX}/Plugins/khac.rb"
    FileUtils.mkdir_p(File.dirname(plugin))
    File.write(plugin, "module PluginKhac; def self.don(f); File.delete(f); end; end")
    $LOAD_PATH << File.dirname(plugin)
    load plugin
    mine = "#{BOX}/Plugins/khac/cu.json"
    FileUtils.mkdir_p(File.dirname(mine))
    File.write(mine, 'cũ')
    check 'plugin khác tự dọn file của nó thì không bị chặn nhầm', !bot("PluginKhac.don('#{mine}'); 1")[1] && !File.exist?(mine)
    check 'nhưng bot nhờ plugin khác xoá file dự án thì chặn', bot("PluginKhac.don(#{target}); 1", mode: 'bypassPermissions')[1] && file('a.txt') == 'cũ'
    $LOAD_PATH.pop
  end

  def self.honest
    slow = C::RubyRunner::SECONDS
    C::RubyRunner.send(:remove_const, :SECONDS)
    C::RubyRunner.const_set(:SECONDS, 1)
    said, failed, = bot('loop { 1 + 1 }')
    check 'vòng lặp không dứt thì bị ngắt, nói rõ', failed && said.include?('chạy quá 1 giây')
    C::RubyRunner.send(:remove_const, :SECONDS)
    C::RubyRunner.const_set(:SECONDS, slow)
    C::RubyRunner.reset
    bot("COT_TEST = 5; def ham_test; COT_TEST + 1; end; class LopTest; end; ham_test")
    check 'hàm, hằng số, lớp của bot không lẫn ra ngoài', !Object.const_defined?(:COT_TEST) && !Object.const_defined?(:LopTest) && !Object.new.respond_to?(:ham_test, true)
    check 'nhưng dùng lại được trong cùng một tin nhắn', bot('ham_test')[0] == '6'
    C::RubyRunner.reset
    check 'sang tin nhắn mới thì bắt đầu lại', bot('ham_test')[1]
  end

  # Công cụ có sẵn của Claude Code: hook báo trước (check), rồi approve khi phải hỏi
  def self.native_tools
    reset_files
    answer = nil
    tools = C::Tools.new { |kinds, files, _detail, &done| @asked << [kinds, files]; done.call(@allow) }
    try = lambda do |mode, tool, input, said = 'làm đi', allow = false|
      @asked = []
      @allow = allow
      tools.gate = C::Gate.new(mode: mode, folder: HOME, text: said)
      hook = tools.check('tool_name' => tool, 'tool_input' => input).dig('hookSpecificOutput', 'permissionDecision')
      tools.call('approve', 'tool_name' => tool, 'input' => input) { |r| answer = JSON.parse(r['content'][0]['text']) }
      [hook, @asked.map(&:first).flatten, answer['behavior']]
    end
    free = %w[acceptEdits auto bypassPermissions]
    sh = ->(line) { { 'command' => line } }
    deleting = ['rm a.txt', 'cd con && rm -rf .', 'Remove-Item a.txt', 'del a.txt', 'mv a.txt z.txt', 'cp b.txt a.txt', 'git clean -fd', 'find . -name "*.txt" -delete', 'python -c "import os; os.remove(\'a.txt\')"',
                'echo x > a.txt', 'Set-Content a.txt x', '[IO.File]::Delete("a.txt")', 'sed -i s/a/b/ a.txt', 'echo x > $F']
    missed = free.product(deleting).reject { |mode, line| try[mode, 'PowerShell', sh[line]] == ['ask', [R::DELETE], 'deny'] }
    check 'lệnh máy xoá, dời, ghi đè: hook bắt hỏi ở mọi cấp', missed.empty?, missed
    calm = ['ls -la', 'cat a.txt', 'echo x > moi.txt', 'python x.py 2>&1', 'node x.js > $null', 'mkdir moi', 'git status', 'grep model a.txt']
    noisy = calm.select { |line| try['auto', 'Bash', sh[line]][0] }
    check 'lệnh máy khác thì luật cứng không chen vào', noisy.empty?, noisy
    check 'nhắn rõ thì lệnh xoá đúng file đó được chạy', try['acceptEdits', 'Bash', sh['rm a.txt'], 'xoá a.txt'] == [nil, [], 'allow'] && try['default', 'Bash', sh['rm -f "a.txt"'], 'xoá a.txt'] == [nil, [], 'allow']
    check 'nhưng kèm file khác hoặc xoá theo mẫu thì vẫn hỏi', ['rm a.txt b.txt', 'rm *.txt', 'rm a.txt; ls', 'rm -r a.txt'].all? { |line| try['auto', 'Bash', sh[line], 'xoá a.txt'][0] == 'ask' }
    write = ->(name) { { 'file_path' => name =~ %r{\A/|:} ? name : "#{HOME}/#{name}", 'content' => 'x' } }
    check 'ghi đè file đang có thì hook bắt hỏi ở mọi cấp', free.all? { |m| try[m, 'Write', write['a.txt']] == ['ask', [R::OVERWRITE], 'deny'] }
    own = "#{C::Store.root}/quy_tac.json"
    levels = C::Gate::MODES.map(&:first)
    said = "ghi đè #{own}"
    touched = levels.product([['Write', write[own]], ['Edit', { 'file_path' => own, 'new_string' => 'x' }]])
                    .reject { |mode, (tool, input)| try[mode, tool, input, said, true] == [mode == C::FullAccess::MODE ? 'deny' : 'ask', [], 'deny'] }
    check 'quy tắc và cài đặt của khung chat: bot không ghi được ở cấp nào, kể cả khi file chưa có', touched.empty?, touched
    settings = "#{C::Store.root}/settings.json"
    read = [['Read', { 'file_path' => settings }], ['Read', { 'file_path' => settings.upcase.sub(C::Store.root.upcase, C::Store.root) }], ['Bash', sh["cat '#{settings}'"]], ['PowerShell', sh["Get-Content #{settings.tr('/', '\\')}"]]]
    phone = "#{C::Store.root}/dien_thoai.json"
    read += [['Read', { 'file_path' => phone }], ['Bash', sh["cat '#{phone}'"]]]
    seen = levels.product(read).reject { |mode, (tool, input)| try[mode, tool, input, "đọc #{settings}", true][2] == 'deny' }
    check 'tệp cài đặt có khoá kết nối: bot cũng không đọc được ở cấp nào', seen.empty?, seen
    lines = ["echo x > '#{own}'", "Set-Content #{own} x", "rm #{own}"]
    quiet = free.product(lines).reject { |mode, line| try[mode, 'Bash', sh[line], "xoá #{own}"][0..1] == ['ask', [R::OVERWRITE]] }
    check 'lệnh máy đụng thư mục đó thì cấp nào cũng hỏi', quiet.empty?, quiet
    ruby = levels.reject { |mode| bot("File.write(#{own.inspect}, 'x')", said: said, mode: mode, allow: true, ghi_de: [own])[1] }
    check 'lệnh Ruby cũng không ghi được', ruby.empty? && !File.exist?(own), ruby
    check 'nhắn rõ ghi đè thì không hỏi', try['bypassPermissions', 'Write', write['a.txt'], 'ghi đè a.txt'][0..1] == [nil, []]
    check 'sửa một đoạn trong file thường thì theo cấp độ, file thiết kế thì luôn hỏi', try['acceptEdits', 'Edit', write['a.txt']][0].nil? && try['acceptEdits', 'Edit', write['nhà.skp']][0] == 'ask'
    check 'ghi file mới không vướng luật cứng', try['acceptEdits', 'Write', write['moi.txt']][0].nil?
    check 'Manual hỏi cả ghi file mới, sửa file và chạy lệnh', try['default', 'Write', write['moi.txt']][1] == [R::WRITE] && try['default', 'Edit', write['a.txt']][1] == [R::WRITE] && try['default', 'Bash', sh['npm test']][1] == [R::RUN]
    check 'Plan từ chối ghi file và xoá file, không hỏi', try['plan', 'Write', write['moi.txt']][1..2] == [[], 'deny'] && try['plan', 'Bash', sh['rm a.txt']][1..2] == [[], 'deny']
    check 'Plan: file kế hoạch riêng của Claude không bị vướng', try['plan', 'Write', write["#{BOX}/nguoi_dung/.claude/plans/x.md"]][0].nil?
    check 'lệnh SketchUp không bị hỏi hai lần', try['plan', 'mcp__sketchup__run_ruby', {}][2] == 'allow'
    plans = []
    tools.on_plan = ->(plan) { plans << plan }
    check 'Plan: kế hoạch của Claude hiện ra khung chat rồi dừng', try['plan', 'ExitPlanMode', { 'plan' => '1. Vẽ' }][2] == 'deny' && plans == ['1. Vẽ']
    tools.gate = nil
    check 'chưa có tin nhắn nào mà hook gọi tới thì bắt hỏi', tools.check('tool_name' => 'Bash', 'tool_input' => {}).dig('hookSpecificOutput', 'permissionDecision') == 'ask'
  end
end

module AiChatGateTest
  # Cấp Manual: việc gì đụng file hay model cũng hỏi, trừ đúng việc xoá, ghi đè, lưu mà tin nhắn đã nói rõ tên
  def self.manual
    fresh = "#{HOME}/moi.txt"
    write = "File.write('#{fresh}', 'x')"
    ways = { 'ghi file' => write, 'xuất' => "Sketchup.active_model.export('#{fresh}')", 'chụp ảnh' => "Sketchup.active_model.active_view.write_image(filename: '#{fresh}')",
             'lưu tên mới' => "Sketchup.active_model.save('#{fresh}')", 'chép' => "FileUtils.cp('#{HOME}/a.txt', '#{fresh}')" }
    quiet = ways.reject { |_, code| r = bot(code, mode: 'default', ghi_de: [fresh]); r[1] && r[2].size == 1 && @asked[0][1] == [fresh] && file('moi.txt').nil? }
    check 'Manual: khai ghi file mới trong dự án thì vẫn hỏi, có tên file', quiet.empty?, quiet.keys
    check 'Manual: câu hỏi nói là ghi file, không nói nhầm là ngoài dự án', bot(write, mode: 'default', ghi_de: [fresh])[2] == [[R::WRITE]] && bot(ways['xuất'], mode: 'default', ghi_de: [fresh])[2] == [[R::SAVE]], @asked
    check 'Manual: cho phép thì ghi được', !bot(write, mode: 'default', ghi_de: [fresh], allow: true)[1] && file('moi.txt') == 'x'
    check 'Manual: khai file này mà ghi file kia thì cũng hỏi trước', bot("File.write('#{HOME}/khac.txt', 'x')", mode: 'default', ghi_de: [fresh])[2].size == 1 && file('khac.txt').nil?

    said, failed, asked = bot("File.delete('#{HOME}/a.txt'); #{write}", mode: 'default', said: 'xoá a.txt', xoa: ["#{HOME}/a.txt"])
    check 'Manual: nhắn xoá một file, bot kèm ghi file mới không khai thì chặn, chỉ cho bot cách khai', failed && asked.empty? && file('moi.txt').nil? && said.include?('ghi_de') && !said.include?('ngoài thư mục'), said
    check 'Manual: khai đủ thì hỏi', bot("File.delete('#{HOME}/a.txt'); #{write}", mode: 'default', said: 'xoá a.txt', xoa: ["#{HOME}/a.txt"], ghi_de: [fresh])[2].size == 1 && file('a.txt')
    logger = "require 'logger'; Logger.new('#{fresh}')"
    check 'Manual: thư viện Ruby tự tạo file cũng không lọt', bot(logger, mode: 'default')[1] && file('moi.txt').nil?
    hidden = ["m.name = 'X'", "m.find_entity_by_id(5).erase!", "m.set_attribute('a', 'b', 1)", "m.active_view.zoom_extents", "Dir.mkdir('#{HOME}/them')", "FileUtils.mkdir_p('#{HOME}/them')", "File.chmod(0444, '#{HOME}/b.txt')"]
    loose = hidden.reject { |code| bot("m = Sketchup.active_model; #{code}; m.save", mode: 'default', said: 'lưu lại', ghi_de: ["#{HOME}/nhà.skp"])[2].size == 1 }
    check 'Manual: nhắn lưu mà bot kèm việc khác thì hỏi', loose.empty?, loose
    exact = { "File.delete('#{HOME}/a.txt')" => ['xoá a.txt', { xoa: ["#{HOME}/a.txt"] }], "FileUtils.rm_f('#{HOME}/a.txt')" => ['xoá a.txt', { xoa: ["#{HOME}/a.txt"] }],
              "File.open('#{HOME}/a.txt', 'w') { |f| f.puts 'x' }" => ['ghi đè a.txt', { ghi_de: ["#{HOME}/a.txt"] }],
              "path = File.join('#{HOME}', 'a.txt')\nFile.write(path, 'x') if File.exist?(path)" => ['ghi đè a.txt', { ghi_de: ["#{HOME}/a.txt"] }],
              "Sketchup.active_model.active_view.write_image(filename: '#{HOME}/a.txt', width: 5)" => ['ghi đè a.txt', { ghi_de: ["#{HOME}/a.txt"] }],
              'Sketchup.active_model.save' => ['lưu lại', {}] }
    noisy = exact.reject { |code, (words, lists)| bot(code, mode: 'default', said: words, **lists)[1..2] == [false, []] }
    check 'Manual: đúng việc đã nhắn rõ thì vẫn không hỏi lại', noisy.empty?, noisy.keys

    # Bot tạo file (đã được phép) rồi sửa hay xoá tiếp file đó trong cùng tin nhắn
    again = lambda do |mode, code, lists|
      reset_files
      asked = []
      tools = C::Tools.new { |kinds, _files, _detail, &done| asked << kinds; done.call(asked.size == 1) }
      tools.gate = C::Gate.new(mode: mode, folder: HOME, text: 'vẽ tủ')
      tools.call('run_ruby', { 'code' => write }) { |_| nil }
      asked << :san if asked.empty?
      tools.call('run_ruby', { 'code' => code }.merge(lists)) { |_| nil }
      [asked.size - 1, file('moi.txt')]
    end
    change = "File.write('#{fresh}', 'y')"
    erase = "File.delete('#{fresh}')"
    check 'Manual: ghi lại hay xoá file bot vừa tạo cũng hỏi', again['default', change, 'ghi_de' => [fresh]] == [1, 'x'] && again['default', erase, 'xoa' => [fresh]] == [1, 'x'],
          [again['default', change, 'ghi_de' => [fresh]], again['default', erase, 'xoa' => [fresh]]]
    check 'Accept edits: file bot vừa tạo thì sửa, xoá tiếp không hỏi', again['acceptEdits', change, 'ghi_de' => [fresh]] == [0, 'y'] && again['acceptEdits', erase, 'xoa' => [fresh]] == [0, nil]
    check 'Manual: trong một lệnh đã cho phép thì ghi, sửa, xoá file mới đó liền được', bot("#{write}; #{change}; #{erase}; 7", mode: 'default', allow: true)[0] == '7'
    check 'Manual: file tạm của thư viện Ruby không bị chặn', bot("require 'tempfile'; t = Tempfile.new('x'); t.path.size > 3", mode: 'default')[0] == 'true', bot("require 'tempfile'; t = Tempfile.new('x'); t.path.size > 3", mode: 'default')

    # Đã bấm "Cho phép hết lượt này": không ai xem lại đoạn code sau, nên chỉ được đúng loại việc đó
    later = lambda do |code, kinds|
      reset_files
      tools = C::Tools.new { |asked, _files, _detail, &done| (asked - kinds).empty? ? done.call(true, true) : done.call(false) }
      tools.gate = C::Gate.new(mode: 'default', folder: HOME, text: 'vẽ tủ')
      tools.call('run_ruby', { 'code' => code }) { |_| nil }
    end
    away = "#{BOX}/ngoai/la.txt"
    later["File.write('#{away}', 'x')", [R::WRITE]]
    check 'cho phép ghi file hết lượt: không ghi được ra ngoài dự án mà không khai', file(away).nil?
    later[write, [R::WRITE]]
    check 'cho phép ghi file hết lượt: ghi trong dự án thì được', file('moi.txt') == 'x'
    later["m = Sketchup.active_model; m.name = 'X' if m.respond_to?(:name=); #{logger}", [R::DRAW]]
    check 'cho phép vẽ hết lượt: không ghi lén được file', file('moi.txt').nil?

    reset_files
    asked = []
    tools = C::Tools.new { |kinds, _files, _detail, &done| asked << kinds; done.call(asked.size == 1) }
    tools.gate = C::Gate.new(mode: 'default', folder: HOME, text: 'vẽ tủ')
    native = lambda do |tool, input|
      answer = nil
      hook = tools.check('tool_name' => tool, 'tool_input' => input)
      tools.call('approve', 'tool_name' => tool, 'input' => input) { |r| answer = JSON.parse(r['content'][0]['text'])['behavior'] }
      File.write(input['file_path'], 'x') if tool == 'Write' && answer == 'allow'
      [answer, hook.empty?]
    end
    first = native['Write', { 'file_path' => fresh, 'content' => 'x' }]
    check 'Manual, công cụ của Claude: sửa, ghi lại, xoá file vừa tạo cũng hỏi từng lần',
          first[0] == 'allow' && [['Write', { 'file_path' => fresh, 'content' => 'y' }], ['Edit', { 'file_path' => fresh, 'new_string' => 'y' }], ['Bash', { 'command' => "rm '#{fresh}'" }]]
                                  .all? { |tool, input| native[tool, input][0] == 'deny' } && asked.size == 4, asked
  end
end

module AiChatGateTest
  PLUGINS = "#{BOX}/AppData/Roaming/SketchUp/Plugins"
  # Megasu giả: ghi lại lệnh đã chạy, có lệnh lưu, trả về bản cũ, chia sẻ như Megasu thật làm qua SketchUp
  MEGASU = <<-'RUBY'
    module Megasu
      class << self
        attr_accessor :done
      end
      module Commands
        ENTRIES = {
          wall: ['Tường', -> { Sketchup.send_action(21_065); Megasu.done << :wall }],
          repeat: ['Lặp lại', -> { Megasu::Commands.run(:sk_save) }],
          sk_save: ['Lưu', -> { Sketchup.send_action('saveDocument:'); Megasu.done << :sk_save }],
          sk_revert: ['Trả về bản đã lưu', -> { Sketchup.open_file(Sketchup.active_model.path); Megasu.done << :sk_revert }],
          sk_share_link: ['Chia sẻ', -> { UI.openURL('https://vi.du/chia-se'); Megasu.done << :sk_share_link }],
          export_tags: ['Xuất tag', -> { File.write(File.join(File.dirname(Sketchup.active_model.path), 'b.txt'), 'tag'); Megasu.done << :export_tags }],
          dark_mode: ['Nền tối', -> { Megasu.done << :dark_mode }],
          lenh_moi: ['Lệnh mới', -> { Megasu.done << :lenh_moi }]
        }
        def self.run(name, *_)
          ENTRIES.fetch(name.to_sym)[1].call
        end
      end
    end
  RUBY
  KSU = <<-'RUBY'
    module KSU
      class << self
        attr_accessor :kept
      end
      HERE = File.dirname(__FILE__) + '/ksu'
      def self.over(file); File.open(file, 'w') { |f| f << 'ksu' }; end
      def self.drop(file); FileUtils.rm_f(file); end
      def self.keep; Sketchup.active_model.save; end
      def self.draw(size)
        File.write("#{HERE}/cai_dat.json", size.to_s)
        File.write("#{HERE}/cai_dat.json", (size + 1).to_s)
        File.write("#{ENV['TEMP']}/ksu.tmp", 'x')
        m = Sketchup.active_model
        m.start_operation('KSU', true)
        m.commit_operation
        size
      end
      def self.remove(file); File.delete(file); end
      def self.run_program; system('echo ksu'); end
      def self.onTransactionCommit(file); File.write(file, 'theo dõi'); end
    end
  RUBY

  # Lệnh của plugin khác do bot gọi cũng theo luật cứng: việc đụng file, chia sẻ, cài đặt thì hỏi; lệnh vẽ thì như trước
  def self.other_plugins
    FileUtils.mkdir_p(["#{PLUGINS}/ksu", "#{PLUGINS}/khac"])
    ENV['APPDATA'] = "#{BOX}/AppData/Roaming"
    File.write("#{PLUGINS}/megasu.rb", MEGASU)
    File.write("#{PLUGINS}/ksu.rb", KSU)
    File.write("#{PLUGINS}/khac/main.rb", '1')
    $LOAD_PATH << PLUGINS
    load "#{PLUGINS}/megasu.rb"
    load "#{PLUGINS}/ksu.rb"
    megasu_commands
    plugin_files
  ensure
    $LOAD_PATH.delete(PLUGINS)
  end

  def self.plugin(code, **options)
    Megasu.done = []
    Sketchup.opened = []
    UI.opened = []
    bot(code, **options)
  end

  def self.megasu_commands
    levels = C::Gate::MODES.map(&:first) - ['plan', C::FullAccess::MODE]
    run = ->(name) { "Megasu::Commands.run(:#{name})" }
    risky = %w[sk_save sk_revert sk_share_link export_tags dark_mode lenh_moi repeat]
    loose = levels.product(risky).reject { |mode, name| plugin(run[name], mode: mode)[1..2] == [true, [[R::PLUGIN]]] && Megasu.done.empty? }
    check 'lệnh Megasu lưu, trả về bản cũ, xuất, chia sẻ, đổi cài đặt, lệnh lạ: cấp nào cũng hỏi trước', loose.empty?, loose
    check 'Plan: lệnh Megasu nào cũng không chạy, không hỏi', (risky + ['wall']).all? { |name| plugin(run[name], mode: 'plan')[1..2] == [true, []] && Megasu.done.empty? }
    asked = plugin(run['sk_save'], allow: true)
    check 'bấm cho phép thì lệnh chạy, chỉ hỏi một lần', asked[1..2] == [false, [[R::PLUGIN]]] && Megasu.done == [:sk_save], asked
    check 'câu hỏi nói rõ Ctrl+Z không lấy lại được, không có nút cho phép hết lượt', R::PERMANENT.include?(R::PLUGIN) && !R::REPEATABLE.include?(R::PLUGIN)
    noisy = levels.reject { |mode| r = plugin(run['wall'], mode: mode, allow: true); r[1] == false && r[2] == (mode == 'default' ? [[R::DRAW]] : []) && Megasu.done == [:wall] }
    check 'lệnh vẽ của Megasu không bị hỏi thêm, chạy được', noisy.empty?, [noisy, plugin(run['wall'])]
    check 'vẽ bằng mã ghép lúc chạy cũng không bị hỏi thêm', plugin('[:wall, "wall"].each { |c| Megasu::Commands.run(c) }; 1')[0..2] == ['1', false, []] && Megasu.done == %i[wall wall]
    check 'chữ sk_save trong ghi chú thì không bị hỏi nhầm', plugin("# khác Megasu::Commands.run(:sk_save)\nMegasu::Commands.run(:wall); 1")[2] == []

    ways = ['c = :sk_save; Megasu::Commands.run(c)', "Megasu::Commands.run('sk_' + 'save')", 'c = Megasu::Commands; c.run(:sk_revert)', 'Megasu::Commands.public_send(:run, :dark_mode)',
            'Object.const_get("Mega" + "su")::Commands.send(:run, :lenh_moi)', 'Megasu::Commands.method(:run).call(:dark_mode)', '[:sk_share_link].each(&Megasu::Commands.method(:run))',
            'Megasu::Commands::ENTRIES[:sk_save][1].call', 'Megasu::Commands::ENTRIES[:sk_share_link].last.()', 'Megasu::Commands::ENTRIES[:export_tags][1][]', '[1].each { Megasu::Commands::ENTRIES[:repeat][1].call }']
    # Bấm cho phép vẽ không phải là cho phép lệnh đụng file: hoặc hỏi đúng loại, hoặc chặn lúc chạy
    still = -> { Megasu.done.empty? && Sketchup.opened.empty? && UI.opened.empty? && file('b.txt') == 'cũ' }
    loose = levels.product(ways).reject { |mode, code| r = plugin(code, mode: mode, allow: true); r[2].flatten.include?(R::PLUGIN) || r[1] && r[0].include?('Luật cứng') && still.call }
    check 'gọi vòng để tới các lệnh đó: cấp nào cũng hỏi hoặc bị chặn lúc chạy', loose.empty?, loose
    loose = levels.product(ways).reject { |mode, code| plugin(code, mode: mode)[1] && still.call }
    check 'không cho phép thì không lệnh nào chạy', loose.empty?, loose
    check 'khối lệnh lấy thẳng từ bảng lệnh thì hỏi', plugin('Megasu::Commands::ENTRIES[:dark_mode].last.call')[2] == [[R::PLUGIN]]
    lazy = ['[1].each(&Megasu::Commands::ENTRIES[:dark_mode].last)', 'Megasu::Commands::ENTRIES[:dark_mode].last.()', 'Megasu::Commands::ENTRIES[:dark_mode][1][]']
    check 'Plan: không gọi được lệnh qua bảng lệnh', lazy.all? { |code| plugin(code, mode: 'plan')[1] && Megasu.done.empty? }
    check 'xem bảng lệnh Megasu thì cấp nào cũng không hỏi', C::Gate::MODES.all? { |m| plugin('Megasu::Commands::ENTRIES.keys.size', mode: m[0])[0..2] == [Megasu::Commands::ENTRIES.size.to_s, false, []] }

    unsaved = lambda do |code, allow|
      reset_files
      Sketchup.active_model.modified = true
      plugin(code, allow: allow, keep: true)
    end
    check 'model chưa lưu mà lệnh Megasu trả về bản cũ: câu hỏi nói rõ', unsaved[run['sk_revert'], false][2] == [[R::PLUGIN, R::CLOSE]] && unsaved[run['sk_revert'], true][1] == false && Megasu.done == [:sk_revert]
    hidden = 'c = :sk_revert; Megasu::Commands.run(c)'
    list = twice(hidden, times: 3) { Sketchup.active_model.modified = true }
    check 'mã ghép ra thì cũng phải hỏi đủ hai chuyện mới chạy', list.map { |r| r[1] } == [true, true, false] && list.last[2] == [[R::PLUGIN, R::CLOSE]], list
    Megasu.done = []
    first, second = twice('c = :sk_save; Megasu::Commands.run(c)')
    check 'bị chặn rồi gọi lại y nguyên thì được hỏi, cho phép thì chạy', first[1] && first[0].include?('y nguyên') && second[1..2] == [false, [[R::PLUGIN]]] && Megasu.done == [:sk_save], [first, second]
    own = Megasu::Commands.method(:run).unbind
    own = own.super_method until own.owner == Megasu::Commands.singleton_class
    layers = Megasu::Commands.singleton_class.ancestors
    plugin(run['wall'])
    after = Megasu::Commands.method(:run).unbind
    after = after.super_method until after.owner == Megasu::Commands.singleton_class
    check 'chạy lệnh của bot không định nghĩa lại lệnh của Megasu, không chồng thêm lớp', after == own && own.source_location[0].end_with?('megasu.rb') && Megasu::Commands.singleton_class.ancestors == layers
    megasu_by_hand
    megasu_encoded
  end

  # Lỗi máy thật 31/12/2026: bot vẽ xong thì bấm tay lệnh Megasu không phản ứng, bot gọi lệnh thì tràn ngăn xếp.
  # Tái hiện được khi có một lớp đặt trước hàm run (prepend), do chính Megasu hay plugin khác
  def self.megasu_by_hand
    File.write("#{PLUGINS}/megasu_lop.rb", "module MegasuLop; def run(name, *rest); super; end; end; Megasu::Commands.singleton_class.prepend(MegasuLop)")
    load "#{PLUGINS}/megasu_lop.rb"
    hand = lambda do |name = :wall|
      Megasu.done = []
      Megasu::Commands.run(name)
      Megasu.done
    rescue Exception => e # rubocop:disable Lint/RescueException
      e.message
    end
    check 'bot vẽ xong thì bấm tay lệnh Megasu vẫn chạy', bot(DRAW)[0] == '5' && hand.call == [:wall] && hand.call(:sk_save) == [:sk_save], hand.call
    check 'bot gọi lệnh Megasu xong, bị chặn xong, bấm tay vẫn chạy', plugin('Megasu::Commands.run(:wall); 1')[0] == '1' && hand.call == [:wall] && plugin("c = :sk_save; Megasu::Commands.run(c)")[1] && hand.call == [:wall], hand.call
    # Cùng lỗi đó với hàm của Ruby và SketchUp mà plugin khác đặt lớp lên trước
    layer = Module.new { def rename(*args); super; end }
    File.singleton_class.prepend(layer)
    saver = Module.new { def save(*args); super; end }
    Sketchup::Model.prepend(saver)
    blocked = bot("File.rename('#{HOME}/a.txt', '#{HOME}/z.txt')")
    File.rename("#{HOME}/a.txt", "#{HOME}/z.txt")
    check 'plugin khác bọc hàm trước thì vẫn chặn được, xong hàm còn nguyên', blocked[1] && blocked[0].include?('Luật cứng') && file('z.txt') == 'cũ' && bot('Sketchup.active_model.save', said: 'lưu lại')[1] == false && Sketchup.active_model.save, blocked
    %i[Guard Permit].each { |name| C.send(:remove_const, name) }
    load File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', 'guard.rb')
    check 'tải lại code khung chat rồi vẫn soi được lệnh Megasu, không chồng thêm lớp', plugin('c = :sk_save; Megasu::Commands.run(c)')[1] && Megasu.done.empty? && hand.call == [:wall] &&
                                                                                Megasu::Commands.singleton_class.ancestors.count { |one| one.name.to_s.end_with?('CommandHook') } == 1
  end

  # Mã Megasu đã mã hoá: đường dẫn hiện ra khi chạy là của máy hãng, không có trên máy này
  def self.megasu_encoded
    room = "#{ENV['LOCALAPPDATA']}/Megasu"
    code = <<-RUBY
      module Megasu
        module ApiCommands
          def self.run(name, **_)
            File.open('#{room}/settings.lock', 'w') { |f| f << '1' }
            File.write('#{room}/settings.json', name.to_s)
            Megasu.done << name
            File.delete('#{room}/settings.lock')
            name
          end
        end
        def self.rac(file); File.write(file, 'rác'); end
        def self.nho; eval("File.write('#{room}/settings.json', 'nho')"); end
      end
    RUBY
    wrong = ['megasu/api_commands.rb', '/Users/hang/src/lenh.rb', 'x', '', "#{BOX}/AppData/Local/Megasu/ma/lenh.rb"].map do |name|
      FileUtils.mkdir_p([room, "#{BOX}/AppData/Local/Megasu/ma"])
      File.write("#{BOX}/AppData/Local/Megasu/ma/lenh.rb", '1')
      File.write("#{room}/settings.json", 'cũ')
      Megasu.send(:remove_const, :ApiCommands) if Megasu.const_defined?(:ApiCommands, false)
      eval(code, TOPLEVEL_BINDING, name)
      C::Guard.instance_variable_set(:@encoded, nil)
      made = plugin("Megasu::ApiCommands.run('thicken')")
      blocked = plugin("Megasu.rac('#{HOME}/a.txt')", mode: 'bypassPermissions')
      own = plugin("Megasu.rac('#{C::Store.root}/settings.json')", mode: 'bypassPermissions', allow: true)
      [name, made, blocked] unless made == ['thicken', false, []] && File.read("#{room}/settings.json") == 'thicken' && blocked[1] && file('a.txt') == 'cũ' && own[1]
    end.compact
    check 'bot gọi lệnh Megasu đã mã hoá: ghi được cài đặt của nó, vẫn không đụng được file dự án và phần của khung chat', wrong.empty?, wrong
    check 'Megasu tự eval bên trong cũng tính là việc của Megasu', plugin('Megasu.nho; 1')[0..1] == ['1', false]
    check 'chính bot ghi thẳng vào cài đặt Megasu thì vẫn chặn', ["File.write('#{room}/settings.json', 'x')", "eval(\"File.write('#{room}/settings.json', 'x')\")"].all? { |line| plugin(line)[1] } && File.read("#{room}/settings.json") == 'nho'
    asked = plugin("Megasu::ApiCommands.run('sk_save')")
    hidden = plugin("c = 'sk_' + 'save'; Megasu::ApiCommands.run(c)")
    check 'lệnh ngoài danh sách gọi qua ApiCommands cũng phải hỏi', asked[2] == [[R::PLUGIN]] && hidden[1] && Megasu.done.empty?, [asked, hidden]
    stuck = C::Gate::MODES.map(&:first).reject { |mode| r = plugin("c = 'quick_purge'; Megasu::ApiCommands.run(c)", mode: mode, allow: true); r[1] && Megasu.done.empty? }
    check 'quick_purge không cấp nào chạy được, vì làm SketchUp treo', stuck.empty? && plugin("Megasu::ApiCommands.run('quick_purge')", mode: 'auto', allow: true)[0].include?('purge_unused'), stuck
  end

  def self.plugin_files
    levels = C::Gate::MODES.map(&:first) - ['plan', C::FullAccess::MODE]
    a = "'#{HOME}/a.txt'"
    codes = { 'ghi đè' => "KSU.over(#{a})", 'xoá' => "KSU.drop(#{a})", 'lưu model' => 'KSU.keep', 'xoá mã của plugin khác' => "KSU.remove('#{PLUGINS}/khac/main.rb')" }
    loose = levels.product(codes.to_a).reject { |mode, (_, code)| r = plugin(code, mode: mode, allow: mode == 'default'); r[1] && file('a.txt') == 'cũ' && Sketchup.active_model.saved.empty? && file("#{PLUGINS}/khac/main.rb") }
    check 'plugin khác xoá, ghi đè, lưu theo lệnh của bot: chặn khi chưa khai, ở mọi cấp', loose.empty?, loose
    check 'khai rồi thì hỏi, cho phép thì làm', plugin(codes['ghi đè'], ghi_de: ["#{HOME}/a.txt"], allow: true)[1..2] == [false, [[R::OVERWRITE]]] && file('a.txt') == 'ksu'
    check 'người dùng nhắn rõ thì làm, không hỏi', plugin(codes['xoá'], said: 'xoá a.txt')[1..2] == [false, []] && file('a.txt').nil? && plugin(codes['lưu model'], said: 'lưu lại nghe')[1..2] == [false, []]
    first, second = twice(codes['ghi đè'])
    check 'chưa khai mà gọi lại y nguyên thì được hỏi, có tên file', first[1] && second[1] == false && second[2][0].include?(R::OVERWRITE) && @asked[0][1] == ["#{HOME}/a.txt"] && file('a.txt') == 'ksu', [first, second]
    drawn = levels.reject { |mode| r = plugin('KSU.draw(5)', mode: mode, allow: true); r[0..1] == ['5', false] && r[2] == (mode == 'default' ? [[R::DRAW]] : []) }
    check 'plugin khác vẽ, có ghi cài đặt riêng và file tạm của nó: không bị hỏi thêm', drawn.empty?, [drawn, plugin('KSU.draw(5)')]
    check 'plugin khác chạy chương trình: chỉ Bypass không hỏi', levels.map { |m| plugin('KSU.run_program', mode: m, allow: true)[1] } == [true, true, true, false]
    # Plugin khác tự làm khi model đổi thì không phải bot gọi
    Sketchup.active_model = nil
    eval_line = "def KSU.watch; KSU.onTransactionCommit(#{a}); end"
    eval(eval_line, TOPLEVEL_BINDING, "#{PLUGINS}/ksu.rb")
    check 'bộ theo dõi của plugin khác tự ghi file thì không bị chặn nhầm', plugin("KSU.onTransactionCommit(#{a}); 1")[0..1] == ['1', false] && file('a.txt') == 'theo dõi'
    check 'nhưng gọi qua hàm khác thì vẫn soi', plugin("KSU.watch; 1")[1] && file('a.txt') == 'cũ'
    own = "#{C::Store.root}/settings.json"
    hidden = "x = Object.const_get('VGD').const_get('Claude' + 'Chat').const_get('Store')"
    ways = ["#{hidden}; x.save_setting('cho_phep', true)", "#{hidden}; x.settings.to_s", "KSU.over('#{own}')"]
    before = File.read(own)
    loose = %w[auto bypassPermissions].product(ways).reject { |mode, code| r = plugin(code, mode: mode, allow: true); r[1] && !r[0].include?('bi mat') && File.read(own) == before }
    check 'gọi vòng vào phần giữ cài đặt của khung chat: không đọc, không ghi được', loose.empty?, loose
    check 'lưu model đang mở: hỏi rồi cho phép thì lưu luôn, không bắt hỏi lần nữa', bot('Sketchup.active_model.save', allow: true)[1..2] == [false, [[R::OVERWRITE]]] && Sketchup.active_model.saved.size == 1
  end

  # Gọi nhiều lần cùng một đoạn code trong cùng một tin nhắn, người dùng luôn bấm cho phép
  def self.twice(code, mode: 'acceptEdits', times: 2)
    reset_files
    yield if block_given?
    tools = C::Tools.new { |kinds, files, _detail, &done| @asked << [kinds, files]; done.call(true) }
    tools.gate = C::Gate.new(mode: mode, folder: HOME, text: 'vẽ tủ')
    Array.new(times) do
      @asked = []
      result = nil
      tools.call('run_ruby', { 'code' => code }) { |r| result = r }
      [result['content'][0]['text'], result['isError'], @asked.map(&:first)]
    end
  end
end

fails = AiChatGateTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
