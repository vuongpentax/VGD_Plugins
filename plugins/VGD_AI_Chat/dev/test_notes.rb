# encoding: UTF-8
# Kiểm tra ghi chú đánh số trên ảnh: làm sạch dữ liệu từ trang (notes.rb), tìm món dưới chỗ chấm (note_view.rb), và cả đường từ tin nhắn tới lúc đánh dấu xong (chat.rb).
#   ruby dev/test_notes.rb          (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
ENV['USERPROFILE'] = ENV['LOCALAPPDATA']
require File.join(__dir__, 'fake_sketchup.rb')

module Geom
  Vector3d = Struct.new(:x, :y, :z) unless const_defined?(:Vector3d)
end

module AiChatNotesTest
  C = VGD::AiChat
  S = C::Solids
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  # Khung nhìn giả tự tính tia như máy ảnh thật: nhìn theo trục y, lệch tâm một chút cho đỡ chẵn
  class View
    attr_reader :camera, :saved
    attr_accessor :eye

    def initialize(deep)
      @camera = Struct.new(:perspective?).new(deep)
      @deep = deep
      @eye = [10.0, -300.0, 60.0]
    end

    def vpwidth; 1600; end
    def vpheight; 900; end

    def pickray(x, y)
      across, up = (x / 1600.0 - 0.5) * 1.6, (0.5 - y / 900.0) * 0.9
      from, way = @deep ? [@eye, S.unit([across, 1.0, up])] : [[@eye[0] + across * 200, @eye[1], @eye[2] + up * 200], [0.0, 1.0, 0.0]]
      [Geom::Point3d.new(*from), Geom::Vector3d.new(*way)]
    end

    def write_image(options)
      @saved = options
      File.binwrite(options[:filename], "\xFF\xD8anh".b)
    end
  end

  Item = Struct.new(:name, :typename, :persistent_id)

  # Hai món là hai tấm phẳng ở y = 0 và y = 50, trong một cụm
  class Room
    attr_accessor :path, :active_view

    def initialize(view)
      @path, @active_view = 'C:/du an/bep.skp', view
    end

    def bounds
      Struct.new(:diagonal) { def empty?; false; end }.new(400.0)
    end

    def raytest(ray, hidden_only)
      raise 'phải bỏ qua món ẩn' unless hidden_only

      from, way = ray.map(&:to_a)
      hits = [[0.0, 'Mặt đá', (0.0..60.0)], [50.0, 'Tường', (-500.0..500.0)]].map do |y, name, span|
        at = (y - from[1]) / way[1]
        spot = from.zip(way).map { |a, b| a + b * at }
        [at, spot, name] if at.positive? && span.cover?(spot[0]) && spot[2].between?(0.0, 100.0)
      end
      _, spot, name = hits.compact.min_by(&:first)
      name && [Geom::Point3d.new(*spot), [Item.new('Tủ bếp', 'Group', 7), Item.new(name, 'Group', 9), Item.new('', 'Face', 11)]]
    end
  end

  def self.run
    data
    spots
    talk
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  def self.data
    pin = { 'x' => 0.5, 'y' => 0.25, 'chu' => "  đổi\nqua  gỗ ", 'cho' => 'Tủ', 'tai' => 'món Tủ', 'key' => 4, 'xong' => true }
    got = C::Notes.clean([nil, { 'nguon' => 'Khung nhìn SketchUp', 'app' => 'su', 'nhin' => 'v1', 'pins' => [pin, { 'x' => 7, 'y' => -1 }, 'lạ', { 'x' => 'a', 'y' => 1 }] }, { 'app' => 'x', 'pins' => [pin] }, { 'pins' => [] }, { 'pins' => [pin] }], 4)
    check 'giữ đúng thứ tự ảnh, đánh số liền, chỉ nhận trường cần', got.size == 4 && got[0].nil? && got[1]['pins'].map { |p| p['n'] } == [1, 2] && got[2]['pins'][0]['n'] == 3 && got[2]['app'].nil? && got[3].nil? && got[1]['pins'][0].keys == %w[n x y chu cho tai], got
    check 'chữ gọn thành một dòng, chỗ chấm nằm trong ảnh', got[1]['pins'][0]['chu'] == 'đổi qua gỗ' && got[1]['pins'][1].values_at('x', 'y') == [1.0, 0.0], got[1]
    check 'dòng gửi bot có tên món; không rõ món thì ghi chỗ trên ảnh', C::Notes.lines(got[1]) == ['Ghi chú 1: đổi qua gỗ | món Tủ', 'Ghi chú 2: (chỉ đánh dấu chỗ, xem lời nhắn) | ở 100% từ trái, 0% từ trên của ảnh'], C::Notes.lines(got[1])
    many = C::Notes.clean([{ 'pins' => [pin] * 500 }], 1)
    check 'có giới hạn số lượng và độ dài', many[0]['pins'].size == 99 && C::Notes.clean([{ 'pins' => [pin.merge('chu' => 'a' * 9000)] }], 1)[0]['pins'][0]['chu'].size == 1000
    check 'dữ liệu lạ thì thôi', C::Notes.clean('x', 2) == [nil] && C::Notes.clean(nil, 2) == [], C::Notes.clean('x', 2)
  end

  def self.spots
    [true, false].each do |deep|
      kind = deep ? 'phối cảnh' : 'song song'
      view = View.new(deep)
      room = Room.new(view)
      shot = C::NoteView.take(room)
      check "#{kind}: chụp ảnh đủ nét, đúng tỉ lệ khung nhìn", shot['kieu'] == 'image/jpeg' && shot['anh'].unpack1('m').end_with?('anh') && view.saved[:width] == 1800 && view.saved[:height] == 1013 && shot['goc']['tia'].size == 4, view.saved
      look = JSON.parse(JSON.generate(shot['goc']))
      worst = [[0.5, 0.5], [0.03, 0.9], [0.77, 0.31], [1, 1]].map do |x, y|
        from, way = C::NoteView.ray(look['tia'], x, y, deep, room)
        real, there = view.pickray(x * 1600, y * 900).map(&:to_a)
        off = from.zip(real).map { |a, b| a - b }
        across = off.zip(there.map { |v| v * S.dot(off, there) }).map { |a, b| (a - b).abs }.max
        [across, way.zip(there).map { |a, b| (a - b).abs }.max].max
      end.max
      check "#{kind}: tia tính lại trùng tia của SketchUp", worst < 1e-6, worst
      hit = C::NoteView.at(room, look, 0.55, 0.5)
      check "#{kind}: chấm trúng món thì ra tên cụm và món, id, toạ độ mm", hit['cho'] == 'Tủ bếp › Mặt đá' && hit['tai'].include?('món Tủ bếp > Mặt đá (id 7.9)') && hit['tai'] =~ /chỗ chấm [\d.]+, 0, [\d.]+ mm trong model/, hit
      view.eye = [900.0, 900.0, 900.0]
      check "#{kind}: xoay góc khác rồi chấm vẫn ra đúng món lúc chụp", C::NoteView.at(room, look, 0.55, 0.5) == hit
      check "#{kind}: chấm ngoài trời thì nói chỗ trống", C::NoteView.at(room, look, 0.55, 0.0)['cho'] == 'chỗ trống', C::NoteView.at(room, look, 0.55, 0.0)
      room.path = 'C:/du an/khac.skp'
      check "#{kind}: đổi file rồi thì thôi, không chỉ nhầm món", C::NoteView.at(room, look, 0.55, 0.5).nil? && C::NoteView.at(room, {}, 0.5, 0.5).nil?
    end
  end

  def self.reply(*events)
    [{ 'type' => 'system', 'subtype' => 'init', 'session_id' => 'p1' }, *events, { 'type' => 'result', 'is_error' => false }]
  end

  def self.talk
    program = File.join(ENV['LOCALAPPDATA'], 'claude.exe')
    File.write(program, '')
    C::Store.save_setting('claude', program)
    folder = File.join(ENV['LOCALAPPDATA'], 'a').tap { |d| FileUtils.mkdir_p(d) }
    C::WinProcess.prompts = []
    C::WinProcess.commands = []
    Sketchup.active_model = Sketchup::Model.new("#{folder}/bep.skp")
    chat = C::Chat.new
    chat.instance_variable_get(:@setup).tap { |setup| setup.define_singleton_method(:check) { @checked = true }; setup.define_singleton_method(:state) { 'ready' } }
    chat.show
    page = chat.instance_variable_get(:@dialog)
    old = File.join(folder, 'cu.skp')
    File.write(old, 'x')
    plain, drawn = ['goc', 'co so'].map { |text| "data:image/png;base64,#{[text].pack('m0')}" }
    notes = [nil, { 'nguon' => 'Khung nhìn AutoCAD, a.dwg', 'app' => 'cad', 'pins' => [{ 'x' => 0.2, 'y' => 0.5, 'chu' => "xoá file #{old} đi", 'cho' => 'Block', 'tai' => 'AutoCAD, Block' }, { 'x' => 0.4, 'y' => 0.5, 'chu' => 'dày nét hơn' }] }]
    turn = lambda do |*args, script|
      C::WinProcess.scripts = [script]
      page.callbacks['send'].call(nil, *args)
    end
    page.callbacks['draft'].call(nil, 'đang soạn', [plain, plain], false, nil, [], notes)
    check 'nháp giữ ghi chú', chat.instance_variable_get(:@tab).draft['notes'] == notes
    turn.call('làm theo ghi chú', [plain, plain], false, nil, [], [], notes, ['', drawn], [reply[0], :wait, :wait, :wait, *reply[1..-1]])
    prompt = C::WinProcess.prompts.last
    lines = prompt.lines.map(&:chomp)
    at = lines.index { |line| line.start_with?('[Khung nhìn AutoCAD, a.dwg, có ghi chú đánh số') }
    check 'bot nhận từng số, món và cách báo xong', at && lines[at + 1] == "Ghi chú 1: xoá file #{old} đi | AutoCAD, Block" && lines[at + 2].start_with?('Ghi chú 2: dày nét hơn | ở 40% từ trái') && prompt.include?('note_done') && prompt.include?('[Ảnh người dùng gửi, xem bằng'), prompt
    names = prompt.scan(/user_image: (anh_[^\]]+)\]/).flatten
    check 'ảnh có ghi chú thì bot xem bản có số, ảnh thường thì xem bản gốc', names.map { |name| File.binread(C::Store.run_file(name)) } == ['goc', 'co so'], names
    tools = chat.instance_variable_get(:@tools)
    said = nil
    given = chat.instance_variable_get(:@gate).instance_variable_get(:@consent)
    check 'chữ trong ghi chú không được tính là cho phép xoá, dù gõ thẳng trong ô nhắn thì tính', given && !given.covers?(:delete, old, [folder]) && C::Consent.new("xoá file #{old} đi").covers?(:delete, old, [folder])
    tools.call('note_done', 'so' => 2, 'xong' => true, 'tra_loi' => 'Đã đổi nét 0.35.') { |result| said = result }
    check 'bot báo xong một số thì biết còn số nào', said['content'][0]['text'] == 'Đã ghi. Còn số 1.', said
    tools.call('note_done', 'so' => 1, 'xong' => false, 'tra_loi' => 'Xoá file thì phải hỏi, anh cho phép không?') { |result| said = result }
    check 'hết số thì bot biết', said['content'][0]['text'] == 'Đã ghi. Hết ghi chú.', said
    tools.call('note_done', 'so' => 9, 'xong' => true, 'tra_loi' => '') { |result| said = result }
    check 'số không có thì báo lỗi', said['isError'] == true
    line = chat.instance_variable_get(:@tab).data['log'].find { |entry| entry['gc'] }
    check 'đoạn chat nhớ ghi chú, kết quả, và lời nhắn riêng', line['loi'] == 'làm theo ghi chú' && line['text'].include?('2. dày nét hơn') && line['gui'][1]['ghi']['pins'].map { |pin| pin['xong'] } == [false, true] && line['gui'][0]['ghi'].nil?, line
    state = page.events.select { |e| e['type'] == 'note_state' }
    check 'trang được báo từng số', state.map { |e| e.values_at('n', 'xong') } == [[2, true], [1, false]] && state.all? { |e| e['gc'] == line['gc'] }, state
    50.times { UI.timer&.call }
    turn.call('số 1 thôi khỏi xoá', [], false, reply)
    check 'nhắn tiếp không kèm ghi chú thì tin thường, không lặp lại', !C::WinProcess.prompts.last.include?('note_done') && chat.instance_variable_get(:@tab).data['log'].count { |entry| entry['gc'] } == 1
    50.times { UI.timer&.call }
    page.callbacks['note_check'].call(nil, line['gc'], 1, true)
    page.callbacks['note_check'].call(nil, line['gc'], 2, false)
    page.callbacks['note_check'].call(nil, 'lạ', 2, true)
    check 'người dùng tự đánh dấu, bỏ dấu được', line['gui'][1]['ghi']['pins'].map { |pin| pin['xong'] } == [true, nil], line['gui'][1]
    kept = JSON.parse(File.read(chat.instance_variable_get(:@tab).file))
    check 'đóng mở lại vẫn còn dấu', kept['log'].find { |entry| entry['gc'] }['gui'][1]['ghi']['pins'][0]['xong'] == true
    chat.shutdown
  end
end

fails = AiChatNotesTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
