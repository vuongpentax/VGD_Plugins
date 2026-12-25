# encoding: UTF-8
# Kiểm tra công cụ SketchUp trả về gọn mà không giấu gì: xem model theo trang và theo bộ lọc, kết quả dài, cỡ ảnh, hỏi cho phép, code lỗi giữa chừng.
#   ruby dev/test_tools.rb          (chạy từ plugins/VGD_Claude_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

class Numeric
  def to_mm
    self * 25.4
  end
end

module Sketchup
  Named = Struct.new(:name)
  Box = Struct.new(:min, :max)

  class << self
    attr_accessor :active_model
  end

  class Entity
    attr_reader :persistent_id, :layer, :bounds

    def initialize(id, tag, low, size)
      @persistent_id = id
      @layer = Named.new(tag)
      @bounds = Box.new(low.map { |v| v / 25.4 }, low.zip(size).map { |a, b| (a + b) / 25.4 })
    end
  end

  class Face < Entity; end

  class Group < Entity
    attr_reader :name, :definition

    def initialize(id, tag, low, size, name, definition)
      super(id, tag, low, size)
      @name = name
      @definition = Named.new(definition)
    end
  end

  class View
    attr_reader :shots

    def vpwidth
      1920
    end

    def vpheight
      1080
    end

    def write_image(options)
      (@shots ||= []) << [options[:width], options[:height]]
      File.binwrite(options[:filename], 'anh')
    end
  end

  # Định nghĩa của một nhóm: các món bên trong và các bản đang đặt trong model
  Definition = Struct.new(:name, :entities, :instances) do
    def image?
      false
    end
  end

  Model = Struct.new(:path, :layers, :pages, :entities, :selection, :active_view, :definitions) do
    attr_reader :log

    def modified?
      true
    end

    %i[start_operation commit_operation abort_operation].each do |name|
      define_method(name) { |*args| (@log ||= []) << [name, *args] && true }
    end
  end
end

%w[store risk ruby_runner tools].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb") }

module ClaudeChatToolsTest
  T = VGD::ClaudeChat::Tools
  @fails = []

  def self.check(name, ok)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}"
    @fails << name unless ok
  end

  # Model có count group; 3 group cuối và một mặt đang được chọn
  def self.model(count)
    groups = (1..count).map { |i| Sketchup::Group.new(1000 + i, i.even? ? 'TU' : 'VACH', [i * 10.0, 0, -0.01], [600, 17.5, 2200], "Tấm #{i}", "Đợt#{i}") }
    face = Sketchup::Face.new(9, 'Untagged', [0, 0, 0], [100, 100, 0])
    tags = (1..60).map { |i| Sketchup::Named.new("tag#{i}.") }
    Sketchup.active_model = Sketchup::Model.new('C:/du an/tu.skp', tags, [Sketchup::Named.new('MB')], groups + [face], groups.last(3) + [face], Sketchup::View.new, [])
  end

  def self.call(name, args = {})
    result = nil
    @tools.call(name, args) { |r| result = r }
    result
  end

  def self.text(name, args = {})
    call(name, args)['content'][0]['text']
  end

  def self.ids(text)
    text.scan(/^\*?(\d+) \|/).flatten.map(&:to_i)
  end

  def self.run
    @asked = []
    @allow = false
    @tools = T.new { |kinds, files, _detail, &done| @asked << [kinds, files]; done.call(@allow) }
    model_info
    long_text
    screenshot
    permission
    risk
    claude_files
    broken_code
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  def self.model_info
    model(300)
    first = text('model_info')
    check 'xem gọn: 40 đối tượng, dưới 5.000 ký tự', ids(first).size == 40 && first.size < 5000
    check 'xem gọn: phần đang chọn đứng đầu, có dấu *', first.scan(/^\*(\d+) \|/).flatten.map(&:to_i) == [1298, 1299, 1300, 9]
    check 'xem gọn: đủ loại, tên, tag, cỡ, vị trí', first.include?('*1298 | Group | Tấm 298 / Đợt298 | TU | 600x17.5x2200 | 2980, 0, 0')
    check 'xem gọn: nói còn bao nhiêu và cách xem tiếp', first.include?('Còn 261 đối tượng chưa hiện. Xem tiếp: bat_dau=41')
    check 'xem gọn: nói còn bao nhiêu tag', first.include?('Tag (60)') && first.include?('còn 20, xem đủ bằng day_du') && !first.include?('tag41.')

    seen = ids(first)
    page = first
    seen += ids(page = text('model_info', 'bat_dau' => page[/bat_dau=(\d+)/, 1].to_i)) while page[/bat_dau=(\d+)/, 1]
    check 'xem tiếp tới hết thì thấy đủ, không sót, không lặp', seen.sort == [9] + (1001..1300).to_a
    full = text('model_info', 'day_du' => true)
    check 'xem đủ: 80 đối tượng, mọi tag, không bị ngắt', ids(full).size == 80 && full.include?('tag60.') && !full.include?('read_more')
    check 'lọc theo tên, không phân biệt hoa thường', ids(text('model_info', 'ten' => 'TẤM 30')) == [1300, 1030]
    check 'lọc theo tag', text('model_info', 'tag' => 'tu').include?('trong 150:')
    inside
    check 'lọc không khớp thì nói rõ', text('model_info', 'ten' => 'không có').include?('Không có đối tượng nào khớp, kể cả trong nhóm.')
    model(5)
    check 'model nhỏ hiện hết, không nhắc xem tiếp', ids(text('model_info')).size == 6 && !text('model_info').include?('chưa hiện')
    Sketchup.active_model = nil
    check 'chưa mở model', text('model_info') == 'Chưa mở model nào'
  end

  # Tấm ván nằm trong nhóm tủ có hai bản, và một nhóm không còn dùng
  def self.inside
    model = Sketchup.active_model
    board = Sketchup::Group.new(5001, 'VAN', [0, 0, 0], [17.5, 600, 2200], 'Hông trái', 'Hông')
    cabinets = [7001, 7002].map { |id| Sketchup::Group.new(id, 'TU', [0, 0, 0], [1200, 600, 2200], 'Tủ áo', 'Tủ') }
    model.definitions = [Sketchup::Definition.new('Tủ', [board], cabinets), Sketchup::Definition.new('Cũ', [Sketchup::Group.new(9001, 'VAN', [0, 0, 0], [1, 1, 1], 'Hông trái', 'x')], [])]
    found = text('model_info', 'ten' => 'hông trái')
    check 'tìm theo tên thấy cả món trong nhóm, nói rõ nhóm nào', ids(found) == [5001] && found.include?('| trong nhóm Tủ áo / Tủ (2 bản), vị trí tính theo nhóm đó')
    check 'lọc theo tag thấy cả món trong nhóm', ids(text('model_info', 'tag' => 'VAN')) == [5001]
    check 'không lọc thì chỉ liệt kê cấp ngoài', !text('model_info').include?('Hông trái')
    big = Sketchup::Definition.new('Nặng', Array.new(T::SCAN_LIMIT + 1) { 0 }, cabinets)
    model.definitions = [big, model.definitions[0]]
    check 'model quá nặng thì nói là chưa tìm hết', text('model_info', 'ten' => 'hông trái').include?('chưa tìm hết')
    model.definitions = []
  end

  def self.risk
    risk = VGD::ClaudeChat::Risk
    danger = { risk::SAVE => ['Sketchup.active_model.save', 'model&.save_copy("C:/a.skp")', 'model.export("C:/a.dwg")', 'Layout::Document.open("a.layout").save', 'doc.export("C:/a.pdf")',
                              'view.write_image("C:/a.png")', 'defn.save_as("C:/a.skp")', 'model::save'],
               risk::DELETE => ['File.delete(x)', 'File::unlink(x)', '"#{File.delete(x)}"', "x = /'/; File.delete(a); y = 'b'", 'FileUtils.rm_rf(x)', 'Pathname.new(p).delete', 'Dir.rmdir(x)'],
               risk::WRITE => ['File.write("a", 1)', 'File.open(p, "w")', 'File.open(p, File::WRONLY)', 'File.open(p, mode)', 'File.open("a.txt", mode: "w")', 'File.open "a", "a" do |f| end',
                               'File.open(File.join(a, "b"), "r+")', 'CSV.open(p, "wb")', 'IO.sysopen(p, "w")', 'open("|calc")'],
               risk::RUN => ['system cmd', 'system("calc")', 'exec cmd', '`calc`', '%x(calc)', 'Kernel.send(:system, "x")', 'IO.popen("x")', 'WIN32OLE.new("x")', 'UI.openURL("x")'],
               risk::NETWORK => ['Net::HTTP.get(u)', 'URI.open(u)', 'TCPSocket.new(a, 1)', 'Sketchup::Http::Request.new(u)'],
               risk::MODEL => ['Sketchup.open_file("a")', 'Sketchup.undo', 'Sketchup.send_action("x")'],
               risk::SETTINGS => ['Sketchup.write_default("a", "b", 1)', 'Sketchup.extensions["x"].uncheck', 'Sketchup.register' + '_extension(e, true)'],
               risk::LOAD => ['load "C:/x.rb"', 'require "C:/x.rb"', 'require name'],
               risk::INDIRECT => ['eval("File.del" + "ete(x)")', 'Object.const_get("File")', 'File.method(:delete).call(x)', 'x.instance_eval(s)'],
               risk::MACHINE => ['ENV["PATH"]'] }
    missed = danger.flat_map { |kind, codes| codes.reject { |c| risk.kinds(c).include?(kind) } }
    check "lệnh cần hỏi thì hỏi #{missed}", missed.empty?
    safe = ['File.open("wall.txt")', 'File.open("a.txt") { |f| f.read }', 'File.open(File.join(d, "a.txt"), "r:UTF-8") { |f| f.read }', "# dùng `start_operation`, File.delete\n1 + 1",
            'model.layers.add("Hệ thống system (cũ)")', 'model.layers.add("ENV")', "g.name = 'File.delete'", 'model.definitions.load("C:/a.skp")', "require 'json'",
            "m.start_operation('Vẽ', true); f.pushpull(17.5.mm); g.transform!(t); m.commit_operation"]
    check "lệnh vô hại thì không hỏi #{safe.reject { |c| risk.kinds(c).empty? }}", safe.all? { |c| risk.kinds(c).empty? }
    check 'câu hỏi nói rõ tên file', risk.files('doc.save("C:/du an/tủ bếp.layout"); g.name = "Tủ 17.5"; x = "w"') == ['C:/du an/tủ bếp.layout']
    original = risk.method(:tokens)
    risk.define_singleton_method(:tokens) { |_| nil }
    check 'không tách được code thì xét cả bài, thà hỏi thừa', risk.kinds('# File.delete(x)') == [risk::DELETE]
    risk.define_singleton_method(:tokens, original)
  end

  # Claude Code hỏi quyền qua công cụ approve
  def self.claude_files
    risk = VGD::ClaudeChat::Risk
    root = File.join(ENV['LOCALAPPDATA'], 'du an')
    FileUtils.mkdir_p(File.join(root, 'con'))
    @tools.folder = root
    @allow = false
    ask = lambda do |tool, input|
      @asked.clear
      answer = JSON.parse(text('approve', 'tool_name' => tool, 'input' => input))['behavior']
      [answer, @asked.map(&:first).flatten]
    end
    check 'ghi file thường trong dự án thì không hỏi', ask['Write', { 'file_path' => "#{root}/con/moi/ghi_chu.txt" }] == ['allow', []] && ask['Edit', { 'file_path' => "#{root}\\a.csv" }] == ['allow', []]
    outside = ["#{root}/tu.skp", "#{root}/con/BAN VE.LAYOUT", "#{root}/.claude/settings.json", "#{root}/../ngoai.txt", "#{root} khac/a.txt", '']
    check 'ghi đè file thiết kế, file ẩn, file ngoài dự án thì hỏi', outside.all? { |f| ask['Write', { 'file_path' => f }] == ['deny', [risk::WRITE]] }
    check 'lệnh xoá trên máy thì hỏi, nói là xoá', ['rm a.txt', 'cd x && rm -rf y', 'Remove-Item a.skp', 'del a.txt'].all? { |c| ask['PowerShell', { 'command' => c }] == ['deny', [risk::DELETE]] }
    check 'lệnh khác trên máy thì hỏi', ask['Bash', { 'command' => 'python x.py' }] == ['deny', [risk::RUN]]
    check 'đọc file ngoài dự án thì hỏi', ask['Read', { 'file_path' => 'C:/bi_mat.txt' }] == ['deny', ['đọc file ngoài thư mục dự án']]
    @tools.folder = nil
    check 'chưa biết thư mục dự án thì hỏi', ask['Write', { 'file_path' => "#{root}/a.txt" }].first == 'deny'
  end

  def self.broken_code
    run = lambda do |code|
      model(1)
      result = call('run_ruby', 'code' => code)
      [result['content'][0]['text'], result['isError'], Sketchup.active_model.log.to_a.map(&:first)]
    end
    start = 'm = Sketchup.active_model; m.start_operation("Vẽ", true); '
    said, failed, log = run["#{start}raise 'hỏng'"]
    check 'lỗi giữa chừng thì huỷ thao tác dở và nói rõ', failed && log == %i[start_operation abort_operation] && said.include?('hỏng') && said.include?('Đã huỷ thao tác dở')
    check 'lỗi sau khi đã đóng thao tác thì không huỷ', run["#{start}m.commit_operation; raise 'x'"][2] == %i[start_operation commit_operation]
    check 'bot tự huỷ rồi thì không huỷ lần hai', run["#{start}m.abort_operation; raise 'x'"][2] == %i[start_operation abort_operation]
    said, failed, log = run["#{start}raise 'x' if false; 5"]
    check 'quên đóng thao tác thì đóng giúp', !failed && log == %i[start_operation commit_operation] && said.start_with?("5\n") && said.include?('tự commit_operation')
    said, _, log = run["m = Sketchup.active_model; m.start_operation('Vẽ', true, false, true); raise 'x'"]
    check 'thao tác nối tiếp thì không huỷ, chỉ đóng', log == %i[start_operation commit_operation] && said.include?('cần tự dọn')
    check 'chạy xong trả model về như cũ', Sketchup.active_model.singleton_methods(false).empty?
    check 'phần in ra cũng tới bot', run["puts 'Tủ cao'; p 2200; 7"][0] == "Tủ cao\n2200\n=> 7" && run["puts 'a'"][0] == 'a'
    check 'in rồi lỗi thì thấy cả hai', run["puts 'tới đây'; raise 'hỏng'"][0].start_with?("tới đây\nRuntimeError: hỏng")
    Sketchup.active_model = nil
    check 'chưa mở model vẫn chạy được lệnh', text('run_ruby', 'code' => '1 + 1') == '2'
  end

  def self.long_text
    whole = (1..5000).map { |i| "dòng #{i}" }.join("\n")
    $claude_chat_runs = 0
    page = text('run_ruby', 'code' => '$claude_chat_runs += 1; (1..5000).map { |i| "dòng #{i}" }.join("\n")')
    check 'kết quả dài bị ngắt và nói cách xem tiếp', page.size < 8200 && page.include?("trong #{whole.size}. Cần phần sau thì gọi read_more bat_dau=8000.")
    joined = page.sub(/\n\[Mới hiện.*\z/m, '')
    while (start = page[/bat_dau=(\d+)\.\]\z/, 1])
      page = text('read_more', 'bat_dau' => start.to_i)
      joined += page.sub(/\n\[Mới hiện.*\z/m, '')
    end
    check 'xem tiếp ghép lại đúng nguyên bài, không chạy lại lệnh', joined == whole && $claude_chat_runs == 1
    check 'xem quá cuối bài thì báo lỗi', call('read_more', 'bat_dau' => 999_999)['isError']
    check 'kết quả ngắn giữ nguyên', text('run_ruby', 'code' => '1 + 1') == '2'
    failed = call('run_ruby', 'code' => 'raise "x" * 9000')
    check 'lỗi dài vẫn là lỗi, xem tiếp được', failed['isError'] && failed['content'][0]['text'].include?('read_more')
  end

  def self.screenshot
    model(1)
    call('screenshot')
    call('screenshot', 'rong' => 1400)
    call('screenshot', 'rong' => 99_999)
    call('screenshot', 'rong' => 1)
    check 'ảnh mặc định 800, xin nét hơn tới 1400', Sketchup.active_model.active_view.shots == [[800, 450], [1400, 788], [1400, 788], [200, 113]]
  end

  def self.permission
    file = File.join(ENV['LOCALAPPDATA'], 'giu.txt')
    File.write(file, 'x')
    refused = call('run_ruby', 'code' => "File.delete(#{file.inspect})")
    check 'lệnh nguy hiểm vẫn hỏi, không cho thì không chạy', refused['isError'] && @asked.size == 1 && File.file?(file)
    call('model_info')
    call('read_more', 'bat_dau' => 0)
    check 'xem model và xem tiếp không hỏi', @asked.size == 1
    @allow = true
    input = { 'file_path' => 'a.txt', 'content' => 'á' * 50_000 }
    answer = JSON.parse(text('approve', 'tool_name' => 'Write', 'input' => input))
    check 'cho phép ghi file dài thì nội dung không bị ngắt', answer == { 'behavior' => 'allow', 'updatedInput' => input }
  end
end

fails = ClaudeChatToolsTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
