# encoding: UTF-8
# Kiểm tra công cụ sửa món (modify): khoan lỗ, vát, bo, cộng trừ, dời, xoay, tên, tag, vật liệu, component nhiều bản, một bước Undo.
#   ruby dev/test_editor.rb         (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Khối bị cắt thật bằng phép cộng trừ khối trong fake_khoi.rb, nên thể tích và vị trí lỗ kiểm được bằng số tính tay.
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

require File.join(__dir__, 'fake_hinh.rb')
%w[version store shared guides teach experience plugin_commands risk consent stash full_access gate guard ruby_runner pins solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot office layout_book tools tab].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb")
end
require File.join(__dir__, 'fake_khoi.rb')

module AiChatEditorTest
  C = VGD::AiChat
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.run
    drilling
    edges
    joining
    moving
    naming
    copies
    refusing
    levels
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  # Model mới có sẵn vài tấm ván. Mỗi món là [tên, cỡ mm, chỗ đặt mm]
  def self.fresh(*items, mode: 'acceptEdits', allow: true)
    @model = Sketchup.active_model = Sketchup::Model.new
    pins = C::Pins.allocate
    pins.instance_variable_set(:@model, @model)
    C::Pins.define_singleton_method(:current) { pins }
    @asked = []
    @marks = @saved = 0
    @tools = C::Tools.new { |kinds, _files, detail, &done| @asked << [kinds, detail] && done.call(allow) }
    @tools.gate = C::Gate.new(mode: mode, folder: '')
    @tools.mark = -> { @marks += 1 }
    @tools.before_change = -> { @saved += 1 }
    made = items.map { |name, size, *places| { 'ten' => name, 'co' => size, 'o' => places } }
    C::Builder.new(@model).tap { |b| b.run('Sẵn', C::Builder.read(made), @model.entities, '') } if items.any?
    @model.log.clear
    @model.entities.grep(Sketchup::Instance)
  end

  def self.modify(steps, extra = {})
    @tools.call('modify', { 'viec' => steps }.merge(extra)) { |result| @result = result }
    @said = @result['content'][0]['text']
    @result['isError'] != true
  end

  def self.id(item)
    item.persistent_id.to_s
  end

  # Thể tích mm³
  def self.volume(item)
    item.volume * 25.4**3
  end

  # Diện tích đa giác đều nội tiếp vòng tròn, như lỗ 24 hoặc 48 cạnh của SketchUp
  def self.disc(diameter, sides = 24)
    sides / 2.0 * (diameter / 2.0)**2 * Math.sin(2 * Math::PI / sides)
  end

  def self.near(a, b, part = 1e-5)
    (a - b).abs <= b.abs * part
  end

  # Điểm mm theo toạ độ model có nằm trong khối không
  def self.solid_at?(item, point)
    list = item.definition.polys(item.transformation).map { |p| [p.points] }
    C::Shape.new(list).inside?(point.map { |v| v / 25.4 })
  end

  def self.drilling
    board, = fresh(['Ván', [600, 400, 18], [100, 200, 300]])
    before = id(board)
    whole = volume(board)
    ok = modify(['lam' => 'lo', 'id' => [id(board)], 'tam' => [50, 37, 18], 'huong' => '-z', 'phi' => 5, 'sau' => 12, 'hang' => [{ 'so' => 10, 'buoc' => 32, 'truc' => 'x' }]])
    check 'khoan một dãy 10 lỗ bằng một lần gọi, tấm vẫn là khối kín', ok && board.manifold? && near(whole - volume(board), 10 * disc(5) * 12, 1e-3), [@said, whole - volume(board), 10 * disc(5) * 12]
    check 'cả dãy là một thao tác, có ghi dấu và sao lưu', @model.log.size == 2 && @model.log.last == :commit && @marks == 1 && @saved == 1, @model.log
    check 'món giữ nguyên id, tên, không để lại khối tạm', id(board) == before && board.name == 'Ván' && @model.entities.size == 1
    check 'lỗ đúng chỗ, đúng độ sâu', !solid_at?(board, [150, 237, 312]) && !solid_at?(board, [150 + 9 * 32, 237, 307]) && solid_at?(board, [150, 237, 305]) && solid_at?(board, [150 + 16, 237, 312]) && solid_at?(board, [150, 263, 312])
    check 'thành lỗ được làm mượt', board.entities.grep(Sketchup::FakeEdge).count { |e| e.soft && (e.start.position.z - e.end.position.z).abs > 0.1 } >= 240

    board, = fresh(['Ván', [600, 400, 18], [0, 0, 0]])
    whole = volume(board)
    check 'bỏ trống sau thì xuyên', modify(['lam' => 'lo', 'id' => [id(board)], 'tam' => [[100, 100, 18], [300, 100, 18]], 'huong' => '-z', 'phi' => 35]) && near(whole - volume(board), 2 * disc(35) * 18, 1e-3) && !solid_at?(board, [100, 100, 1])
    check 'hai hàng lỗ một lần', modify(['lam' => 'lo', 'id' => [id(board)], 'tam' => [100, 200, 18], 'huong' => '-z', 'phi' => 8, 'hang' => [{ 'so' => 4, 'buoc' => 50, 'truc' => 'x' }, { 'so' => 2, 'buoc' => 64, 'truc' => 'y' }]]) && !solid_at?(board, [250, 264, 9]) && board.manifold?
    check 'lỗ sâu hơn bề dày thì nói là xuyên', modify(['lam' => 'lo', 'id' => [id(board)], 'tam' => [500, 300, 18], 'huong' => '-z', 'phi' => 8, 'sau' => 30]) && @said.include?('xuyên'), @said

    board, = fresh(['Ván', [600, 400, 18], [0, 0, 0]])
    board.transformation = Geom::Transformation.turn(30, [3, 4, 5], [2, 1, 1])
    whole = volume(board)
    check 'món bị xoay và kéo giãn: lỗ vẫn tròn đúng cỡ, tính theo số đo thật', modify(['lam' => 'lo', 'id' => [id(board)], 'tam' => [1000, 200, 18], 'huong' => '-z', 'phi' => 20]) && near(whole - volume(board), disc(20) * 18, 1e-3), [@said, whole - volume(board), disc(20) * 18]
    small, = fresh(['Ván', [600, 400, 18], [0, 0, 0]])
    home = @model.entities.add_group
    inner = home.entities.add_instance(small.definition, Geom::Transformation.new([1, 1, 1]), 'Group')
    home.transformation = Geom::Transformation.new([0, 0, 0], [[2, 0, 0], [0, 2, 0], [0, 0, 1]])
    @tools.call('modify', { 'viec' => ['lam' => 'gan', 'id' => [id(small)], 'ten' => 'Khác'] }) { nil }
    small.erase!
    whole = volume(inner)
    check 'nhóm ngoài bị kéo giãn: lỗ vẫn đúng cỡ thật', modify(['lam' => 'lo', 'id' => [id(inner)], 'tam' => [600, 400, 18], 'huong' => '-z', 'phi' => 40]) && near((whole - volume(inner)) * 4, disc(40) * 18, 1e-3), [@said, (whole - volume(inner)) * 4]
    side, = fresh(['Hông', [18, 500, 700], [0, 0, 0]])
    whole = volume(side)
    check 'khoan ngang vào cạnh ván', modify(['lam' => 'lo', 'id' => [id(side)], 'tam' => [9, 0, 100], 'huong' => 'y', 'phi' => 8, 'sau' => 30]) && near(whole - volume(side), disc(8) * 30, 1e-3) && !solid_at?(side, [9, 25, 100]) && solid_at?(side, [9, 35, 100])
  end

  def self.edges
    board, = fresh(['Mặt', [600, 400, 30], [0, 0, 0]])
    whole = volume(board)
    check 'vát một cạnh theo điểm', modify(['lam' => 'vat', 'id' => [id(board)], 'diem' => [[300, 0, 30]], 'co' => 10]) && near(whole - volume(board), 0.5 * 10 * 10 * 600), [@said, whole - volume(board)]
    check 'vát không cắt lố sang chỗ khác', solid_at?(board, [300, 11, 29]) && !solid_at?(board, [300, 4, 29]) && solid_at?(board, [300, 1, 15]) && board.manifold?
    board, = fresh(['Mặt', [600, 400, 30], [0, 0, 0]])
    modify(['lam' => 'vat', 'id' => [id(board)], 'canh' => 'tren', 'co' => 5])
    # Chu vi trên trừ phần giao ở bốn góc
    cut = 0.5 * 25 * 2 * (600 + 400) - 4 * 5**3 / 3.0
    check 'vát cả bốn cạnh trên, góc giao đúng', @result['isError'] == false && near(whole - volume(board), cut, 1e-4), [@said, whole - volume(board), cut]

    board, = fresh(['Mặt', [600, 400, 30], [0, 0, 0]])
    check 'bo một cạnh', modify(['lam' => 'bo', 'id' => [id(board)], 'diem' => [[0, 200, 30]], 'co' => 10])
    round = (10 * 10 - (0...8).sum { 0.5 * 100 * Math.sin(Math::PI / 16) }) * 400
    check 'bo ra đúng cung tròn', near(whole - volume(board), round, 1e-4) && board.manifold? && solid_at?(board, [4, 200, 26]) && !solid_at?(board, [2, 200, 28]), [whole - volume(board), round]
    check 'chỗ bo được làm mượt, hai mép thì không', board.entities.grep(Sketchup::FakeEdge).select(&:soft).map { |e| e.start.position.x.round(4) }.uniq.size == 7
    board, = fresh(['Mặt', [600, 400, 30], [0, 0, 0]])
    check 'bo cả mười hai cạnh vẫn kín', modify(['lam' => 'bo', 'id' => [id(board)], 'canh' => 'tat_ca', 'co' => 3]) && board.manifold? && @said.include?('giao góc'), @said
    board, = fresh(['Mặt', [600, 400, 30], [0, 0, 0]])
    check 'bốn cạnh đứng', modify(['lam' => 'bo', 'id' => [id(board)], 'canh' => 'dung', 'co' => 40]) && !solid_at?(board, [5, 5, 15]) && !solid_at?(board, [595, 395, 15]) && solid_at?(board, [300, 5, 15])
    check 'cỡ vát lớn hơn mặt thì từ chối, model như cũ', !modify(['lam' => 'vat', 'id' => [id(board)], 'canh' => 'tren', 'co' => 500]) && @said.include?('cỡ lớn hơn') && @model.log.last == :abort, @said

    fresh
    ell = @model.entities.add_group
    ell.entities.add_face([[0, 0], [600, 0], [600, 250], [400, 250], [400, 400], [0, 400]].map { |x, y| Geom::Point3d.new(x / 25.4, y / 25.4, 0) }).pushpull(30 / 25.4)
    list = C::Shape.new(ell.definition.polys.map { |p| [p.points] }).edges
    check 'cạnh lõm của góc chữ L không bị coi là vát được', list.none? { |e| e.from.first(2).map { |v| (v * 25.4).round } == [400, 250] && e.to.first(2).map { |v| (v * 25.4).round } == [400, 250] } && list.size == 17, list.size
    before = volume(ell)
    check 'vát cạnh có đầu ở góc lõm: không khấc vào phần kia', modify(['lam' => 'vat', 'id' => [id(ell)], 'diem' => [[500, 250, 30]], 'co' => 10]) && solid_at?(ell, [395, 245, 29]) && near(before - volume(ell), 50 * 200, 0.06), [@said, before - volume(ell)]
    ring = (0...24).map { |i| [10 + 2 * Math.cos(i * Math::PI / 12), 8 + 2 * Math.sin(i * Math::PI / 12)] }
    box = [[0, 0], [20, 0], [20, 16], [0, 16]]
    walls = [box, ring.reverse].flat_map { |loop| loop.each_index.map { |i| a, b = loop.values_at(i, (i + 1) % loop.size); [[[*a, 0], [*b, 0], [*b, 1], [*a, 1]]] } }
    drilled = [[box.map { |p| [*p, 1] }, ring.map { |p| [*p, 1] }], [box.reverse.map { |p| [*p, 0] }, ring.reverse.map { |p| [*p, 0] }], *walls]
    check 'miệng lỗ tròn không bị vát theo tat_ca', C::Shape.new(drilled).edges.size == 12, C::Shape.new(drilled).edges.size
    rounded = (0..6).map { |i| [18 + 2 * Math.sin(i * Math::PI / 12), 2 - 2 * Math.cos(i * Math::PI / 12)] } + [[20, 16], [0, 16], [0, 0]]
    prism = [[rounded.map { |p| [*p, 1] }], [rounded.reverse.map { |p| [*p, 0] }], *rounded.each_index.map { |i| a, b = rounded.values_at(i, (i + 1) % rounded.size); [[[*a, 0], [*b, 0], [*b, 1], [*a, 1]]] }]
    check 'mặt có góc lượn: cạnh thẳng vẫn vát được, đoạn cong thì không', C::Shape.new(prism).edges.size == 11, C::Shape.new(prism).edges.size
  end

  def self.joining
    a, b, c = fresh(['A', [100, 100, 100], [0, 0, 0]], ['B', [100, 100, 100], [50, 50, 50]], ['C', [20, 20, 200], [10, 10, -50]])
    a.layer = @model.layers.add('Tủ')
    a.material = Sketchup::Material.new('Gỗ')
    check 'cộng hai khối', modify(['lam' => 'cong', 'id' => [id(a)], 'voi' => [id(b)]]) && near(volume(a), 2e6 - 125_000) && a.manifold? && @model.entities.none? { |e| e.equal?(b) }, [@said, volume(a)]
    check 'món đích giữ tag và vật liệu', a.layer.name == 'Tủ' && a.material.name == 'Gỗ'
    check 'trừ và giữ lại khối dùng để trừ', modify(['lam' => 'tru', 'id' => [id(a)], 'voi' => [id(c)], 'giu' => true]) && near(volume(a), 2e6 - 125_000 - 40_000) && c.valid?, volume(a)
    a, b = fresh(['A', [100, 100, 100], [0, 0, 0]], ['B', [100, 100, 100], [500, 0, 0]])
    check 'khối không chạm nhau thì từ chối, không mất khối nào', !modify(['lam' => 'tru', 'id' => [id(a)], 'voi' => [id(b)]]) && b.valid? && @model.entities.size == 2 && near(volume(a), 1e6), @said
    outer = @model.entities.add_group
    inner = outer.entities.add_instance(a.definition, Geom::Transformation.turn(0, [1, 1, 1]), 'Group')
    outer.transformation = Geom::Transformation.turn(90, [10, 0, 0])
    d = @model.entities.add_instance(b.definition, Geom::Transformation.turn(0), 'Group')
    path = "#{id(outer)}.#{id(inner)}"
    d.transformation = Geom::Transformation.new([10 - 1 - 50 / 25.4, 1 + 50 / 25.4, 1])
    ok = modify([{ 'lam' => 'tru', 'id' => [path], 'voi' => [id(d)], 'giu' => true }], 'ban' => 'rieng')
    # Món nằm trong nhóm bị xoay: phần còn lại đúng một nửa hoặc một phần tư tuỳ chỗ giao, tính bằng hộp bao
    check 'trừ bằng khối nằm ở nhóm khác: đúng chỗ trong model', ok && near(volume(inner), 1e6 - 50 * 50 * 100, 1e-3), [@said, volume(inner)]
  end

  def self.moving
    a, = fresh(['A', [100, 200, 300], [10, 20, 30]])
    at = -> { a.transformation.origin.map { |v| (v * 25.4).round(3) } }
    check 'dời', modify(['lam' => 'dich', 'id' => [id(a)], 'dich' => [5, -20, 0.5]]) && at.call == [15, 0, 30.5], at.call
    middle = -> { C::Solids.new(@model, C::Pins.current).reach([a]).transpose.map { |l, h| ((l + h) / 2 * 25.4).round(2) } }
    was = middle.call
    check 'xoay quanh tâm món thì tâm đứng yên', modify(['lam' => 'xoay', 'id' => [id(a)], 'goc' => 90, 'truc' => 'z']) && middle.call == was && @said.include?('100 x 200 x 300'), [was, middle.call, @said]
    modify(['lam' => 'xoay', 'id' => [id(a)], 'goc' => 90, 'truc' => 'z', 'quanh' => [0, 0, 0]])
    check 'xoay quanh một điểm', middle.call == [-was[1], was[0], was[2]], middle.call
    outer = @model.entities.add_group
    outer.transformation = Geom::Transformation.turn(90, [10, 0, 0])
    inner = outer.entities.add_instance(a.definition, Geom::Transformation.new([1, 2, 3]), 'Group')
    before = C::Pins.current.world_transform([outer, inner]).origin
    modify(['lam' => 'dich', 'id' => ["#{id(outer)}.#{id(inner)}"], 'dich' => [25.4, 0, 0]])
    after = C::Pins.current.world_transform([outer, inner]).origin
    check 'món trong nhóm xoay: dời theo trục model', after.zip(before).map { |x, y| (x - y).round(6) } == [1, 0, 0], [before, after, @said]
  end

  def self.naming
    a, b = fresh(['A', [100, 100, 18], [0, 0, 0]], ['B', [100, 100, 18], [200, 0, 0]])
    @model.materials.add('Gỗ sồi')
    check 'đổi tên, tag, vật liệu cho nhiều món', modify(['lam' => 'gan', 'id' => [id(a), id(b)], 'ten' => 'Đợt', 'tag' => 'Nội thất', 'vat_lieu' => 'Gỗ sồi']) &&
                                                  [a, b].all? { |i| i.name == 'Đợt' && i.layer.name == 'Nội thất' && i.material.name == 'Gỗ sồi' } && @said.include?('đã tạo mới')
    check 'vật liệu không có thì từ chối, gợi ý tên gần giống', !modify([{ 'lam' => 'gan', 'id' => [id(a)], 'ten' => 'X', 'vat_lieu' => 'gỗ' }]) && @said.include?('Gỗ sồi') && a.name == 'Đợt', @said
    check 'vat_lieu trống là gỡ vật liệu', modify(['lam' => 'gan', 'id' => [id(a)], 'vat_lieu' => '']) && a.material.nil?
  end

  def self.copies
    list = fresh(['Đợt', [600, 300, 18], [0, 0, 0], [0, 0, 300], [0, 0, 600]])
    step = { 'lam' => 'lo', 'id' => [id(list[1])], 'tam' => [100, 100, 18], 'huong' => '-z', 'phi' => 10 }
    check 'component nhiều bản: chưa chọn thì từ chối, nói rõ mấy bản', !modify([step]) && @said.include?('3 bản') && @said.include?('tat_ca') && @said.include?('rieng') && list.all? { |i| near(volume(i), 600 * 300 * 18) }, @said
    check 'tat_ca thì đổi hết', modify([step], 'ban' => 'tat_ca') && list.all? { |i| volume(i) < 600 * 300 * 18 - 1000 } && @said.include?('3 bản')
    list = fresh(['Đợt', [600, 300, 18], [0, 0, 0], [0, 0, 300], [0, 0, 600]])
    step['id'] = [id(list[1])]
    check 'rieng thì chỉ đổi món đó', modify([step], 'ban' => 'rieng') && list.map { |i| near(volume(i), 600 * 300 * 18) } == [true, false, true], @said
    list = fresh(['Đợt', [600, 300, 18], [0, 0, 0], [0, 0, 300]])
    check 'gọi đủ mọi bản thì khỏi hỏi, khoan một lần thôi', modify([step.merge('id' => list.map { |i| id(i) })]) && list.all? { |i| near(600 * 300 * 18 - volume(i), disc(10) * 18, 1e-3) }, @said
    check 'dời một bản không đụng bản khác, không hỏi', modify(['lam' => 'dich', 'id' => [id(list[0])], 'dich' => [0, 0, 10]]) && list[1].transformation.origin[2] == 300 / 25.4

    a, = fresh(['Tấm', [100, 100, 18], [0, 0, 0]])
    box = @model.definitions.add('Tủ')
    inner = box.entities.add_instance(a.definition, Geom::Transformation.new([1, 0, 0]), 'Group')
    homes = [0, 50].map { |x| @model.entities.add_instance(box, Geom::Transformation.new([x, 0, 0])) }
    path = "#{id(homes[1])}.#{id(inner)}"
    check 'món nằm trong tủ có 2 bản: dời cũng phải hỏi', !modify(['lam' => 'dich', 'id' => [path], 'dich' => [10, 0, 0]]) && @said.include?('Tủ có 2 bản'), @said
    check 'id nằm ở hai chỗ thì đòi ghi đủ đường dẫn', !modify([{ 'lam' => 'dich', 'id' => [id(inner)], 'dich' => [10, 0, 0] }], 'ban' => 'tat_ca') && @said.include?('2 chỗ'), @said
    ok = modify([step.merge('id' => [path], 'tam' => [50, 50, 18])], 'ban' => 'rieng')
    volumes = homes.map { |h| h.definition.entities.grep(Sketchup::Instance).map { |i| near(volume(i), 180_000) } }
    check 'rieng trong tủ nhiều bản: chỉ tủ đó đổi', ok && volumes == [[true], [false]] && near(volume(a), 180_000), [@said, volumes]
  end

  def self.refusing
    a, b = fresh(['A', [100, 100, 18], [0, 0, 0]], ['B', [100, 100, 18], [200, 0, 0]])
    good = { 'lam' => 'dich', 'id' => [id(b)], 'dich' => [0, 0, 100] }
    lo = { 'lam' => 'lo', 'id' => [id(a)], 'tam' => [50, 50, 18], 'huong' => '-z', 'phi' => 5 }
    wrong = [[], [{}], [{ 'lam' => 'la' }], [good.merge('id' => [])], [good.merge('dich' => [1, 2])], [good.merge('dich' => 'x')], [lo.merge('phi' => 0)], [lo.merge('phi' => 'to')], [lo.merge('huong' => 'xien')],
             [lo.merge('tam' => [1])], [lo.merge('hang' => [{ 'so' => 0, 'buoc' => 32, 'truc' => 'x' }])], [lo.merge('hang' => [{ 'so' => 5, 'buoc' => 32 }])], [lo.merge('hang' => [{ 'so' => 500, 'buoc' => 32, 'truc' => 'x' }])], [{ 'lam' => 'vat', 'id' => [id(a)], 'co' => 3 }], [{ 'lam' => 'tru', 'id' => [id(a)] }],
             [{ 'lam' => 'xoay', 'id' => [id(a)], 'goc' => 'nửa', 'truc' => 'z' }], [{ 'lam' => 'gan', 'id' => [id(a)] }], [good] * 41]
    open_ways = wrong.reject { |list| !modify(list) && @said.include?('Chưa sửa gì') && @model.log.empty? && @saved.zero? }
    check "#{wrong.size} kiểu gọi sai: từ chối trước khi đụng vào model", open_ways.empty?, open_ways
    check 'lỗ nằm ngoài tấm: huỷ cả bước đã làm trước đó', !modify([good, lo.merge('tam' => [500, 50, 18])]) && @said.include?('lỗ số 1') && b.transformation.origin[2].zero? && @model.log.last == :abort && @marks.zero?, @said
    check 'không thấy món thì nói', !modify([good.merge('id' => ['999999'])]) && @said.include?('999999')
    a.locked = true
    check 'món đang khoá thì không đụng', !modify([good.merge('id' => [id(a)])]) && @said.include?('khoá')
    a.locked = false
    a.entities.pop
    check 'món không kín thì không cắt, vẫn dời được', !modify([lo]) && @said.include?('không phải khối kín') && modify([good.merge('id' => [id(a)])])
    a, b = fresh(['A', [100, 100, 100], [0, 0, 0]], ['B', [100, 100, 100], [50, 50, 50]])
    Sketchup::Instance.class_eval { alias_method :true_trim, :trim; define_method(:trim) { |other| true_trim(other).tap { |r| r.entities.delete_at(0) } } }
    check 'cắt xong không còn kín thì huỷ', !modify(['lam' => 'tru', 'id' => [id(a)], 'voi' => [id(b)]]) && @model.entities.size == 2 && near(volume(a), 1e6), @said
    Sketchup::Instance.class_eval { define_method(:trim) { |other| other.trim_wrong(self) }; define_method(:trim_wrong) { |cutter| cutter.replaced(Bsp.minus(cutter.definition.polys(cutter.transformation), definition.polys(transformation))) } }
    a, b = fresh(['A', [300, 100, 100], [0, 0, 0]], ['B', [50, 50, 200], [50, 50, 50]])
    check 'SketchUp cắt ngược hai khối thì nhận ra, huỷ', !modify(['lam' => 'tru', 'id' => [id(a)], 'voi' => [id(b)]]) && near(volume(a), 3e6), @said
    Sketchup::Instance.class_eval { alias_method :trim, :true_trim }
  end

  def self.levels
    a, = fresh(['A', [100, 100, 18], [0, 0, 0]], mode: 'default', allow: false)
    step = { 'lam' => 'lo', 'id' => [id(a)], 'tam' => [50, 50, 18], 'huong' => '-z', 'phi' => 5 }
    check 'Manual: hỏi trước, nói rõ việc và tên món; không cho thì không làm', !modify([step]) && @asked.size == 1 && @asked[0][0] == [C::Risk::DRAW] && @asked[0][1].include?('Khoan lỗ: A') && @model.log.empty?, @asked
    a, = fresh(['A', [100, 100, 18], [0, 0, 0]], mode: 'default', allow: true)
    check 'Manual: cho thì làm', modify([step.merge('id' => [id(a)])]) && @asked.size == 1
    a, = fresh(['A', [100, 100, 18], [0, 0, 0]], mode: 'plan')
    check 'Plan: từ chối', !modify([step.merge('id' => [id(a)])]) && @said.include?('Plan') && @asked.empty?
    %w[acceptEdits auto bypassPermissions].each do |mode|
      a, = fresh(['A', [100, 100, 18], [0, 0, 0]], mode: mode)
      check "#{mode}: không hỏi", modify([step.merge('id' => [id(a)])]) && @asked.empty?
    end
    schema = @tools.tools.find { |t| t['name'] == 'modify' }
    check 'mô tả công cụ gọn', JSON.generate(schema).size < 2600, JSON.generate(schema).size
  end
end

fails = AiChatEditorTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
