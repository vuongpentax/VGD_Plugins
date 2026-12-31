# encoding: UTF-8
# Kiểm tra bóc khối lượng (takeoff), soát model (checkup) và tạo scene (make_scenes) bằng căn hộ mẫu, số tính tay ghi ngay trong test.
#   ruby dev/test_survey.rb         (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

require File.join(__dir__, 'fake_hinh.rb')
%w[version store shared guides teach experience plugin_commands risk consent stash full_access gate guard ruby_runner pins solids shape builder editor tag_kinds survey takeoff checkup view_state scenes shot office layout_book tools tab].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb")
end

module AiChatSurveyTest
  C = VGD::AiChat
  T = Geom::Transformation
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.run
    kinds
    numbers
    turned
    choices
    file_check
    clash_check
    level_check
    scenes_made
    scenes_safe
    permission
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  # ---- dựng model mẫu, kích thước mm

  def self.fresh(mode = 'acceptEdits', allow: true)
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
  end

  def self.call(name, args = {})
    @tools.call(name, args) { |result| @result = result }
    @result['content'][0]['text']
  end

  def self.group(home, name, tag = nil, move = T.new)
    item = home.add_group
    item.name = name
    item.transformation = move
    item.layer = @model.layers[tag] || @model.layers.add(tag) if tag
    item
  end

  # Khối lăng trụ: đa giác (u, v) kéo theo w. axes: thứ tự trục, ví dụ [0, 2, 1] là u theo X, v theo Z, w theo Y
  def self.prism(item, points, depth, axes = [0, 1, 2], at = [0, 0, 0])
    place = ->(u, v, w) { [u, v, w].each_with_index.each_with_object([0, 0, 0]) { |(value, i), p| p[axes[i]] = (value + at[axes[i]]) / 25.4 } }
    low = points.map { |u, v| place[u, v, 0] }
    high = points.map { |u, v| place[u, v, depth] }
    list = item.entities
    first = list.size
    list.add_face(low.reverse)
    list.add_face(high)
    points.each_index { |i| k = (i + 1) % points.size; list.add_face([low[i], low[k], high[k], high[i]]) }
    faces = list.drop(first)
    volume = faces.sum { |f| ring = f.outer_loop.vertices.map { |v| v.position.to_a }; ring.each_cons(2).drop(1).sum { |b, c| C::Solids.dot(ring[0], C::Solids.cross(b, c)) } }
    faces.each(&:reverse!) if volume.negative?
    item
  end

  def self.box(home, name, tag, size, at, move = T.new)
    x, y, z = size
    prism(group(home, name, tag, move), [[0, 0], [x, 0], [x, y], [0, y]], z, [0, 1, 2], at)
  end

  # Phòng khách 5 x 4 m, cao 2,8 m. Tường trước đã khoét cửa 900 x 2100, tường trái có cửa sổ 1200 x 1000 đặt vào mà chưa khoét
  def self.living(home = @model.entities, move = T.new)
    room = group(home, 'Phòng khách', nil, move)
    inner = room.entities
    box(inner, 'Sàn gỗ', 'Sàn', [5000, 4000, 100], [0, 0, -100])
    front = [[0, 0], [1000, 0], [1000, 2100], [1900, 2100], [1900, 0], [5000, 0], [5000, 2800], [0, 2800]]
    prism(group(inner, 'Tường trước', 'A. WALL'), front, 100, [0, 2, 1], [0, -100, 0])
    box(inner, 'Tường trái', 'A. WALL', [100, 4000, 2800], [-100, 0, 0])
    box(inner, 'Cửa đi', 'A. DOOR', [900, 40, 2100], [1000, -70, 0])
    box(inner, 'Cửa sổ S1', 'A. WINDOW', [60, 1200, 1000], [-80, 1000, 900])
    group(inner, 'Trần', 'CL-01').entities.add_face([[0, 0], [5000, 0], [5000, 4000], [0, 4000]].map { |x, y| [x / 25.4, y / 25.4, 2600 / 25.4] })
    # Len dày 15 cao 100 chạy theo hai tường: 5000 + 4000 trừ góc 15
    prism(group(inner, 'Len', 'Len chân tường'), [[0, 0], [5000, 0], [5000, 15], [15, 15], [15, 4000], [0, 4000]], 100)
    3.times { |i| box(inner, "Downlight##{i + 1}", 'Đèn', [90, 90, 40], [1000 + i * 1000, 2000, 2580]) }
    box(inner, 'Sofa', 'I. FURNITURE', [2200, 900, 800], [2000, 3000, 0])
    room
  end

  # ---- tag

  def self.kinds
    wanted = { 'A. WALL' => 'tuong', 'A. DOOR' => 'cua', 'A. WINDOW' => 'cua_so', '!grid' => 'bo_qua', 'Sàn gỗ' => 'san', 'Đèn trần' => 'den', 'Tủ tường' => 'do', 'Len chân tường' => 'len', 'Wall light' => 'den', 'FL-01 Gỗ sồi' => 'san',
               'TUONG' => 'tuong', 'cua so' => 'cua_so', 'Dầm' => 'dam', 'Cột' => 'cot', 'I. FURNITURE' => 'do', 'Tay nắm cửa' => 'khac', 'Sân vườn' => nil, 'Màu đen' => nil, 'Layer1' => nil, 'VGD-88' => nil, 'Trần'.unicode_normalize(:nfd) => 'tran' }
    wrong = wanted.reject { |name, kind| C::TagKinds.of(name) == kind }.map { |name, _| [name, C::TagKinds.of(name)] }
    check 'hiểu tên tag tiếng Việt có dấu, không dấu, tiếng Anh, mã; sân không thành sàn, đen không thành đèn', wrong.empty?, wrong
  end

  # ---- khối lượng

  def self.row(said, *words)
    said.lines.find { |l| words.all? { |w| l.include?(w) } }.to_s
  end

  def self.numbers
    fresh
    living
    box(@model.entities, 'Món lạ', 'XYZ 01', [100, 100, 100], [500, 500, 0])
    said = call('takeoff')
    check 'sàn 5 x 4 = 20 m²', row(said, 'Phòng khách | Sàn').include?('20 m²'), said
    # 5 x 2,8 - 0,9 x 2,1 = 12,11; 4 x 2,8 - 1,2 x 1,0 = 10
    check 'tường trừ cửa đã khoét và cửa sổ chưa khoét = 22,11 m²', row(said, 'Phòng khách | Tường').include?('22.11 m²') && row(said, 'Phòng khách | Tường').include?('đã trừ 1.20 m² cửa chưa khoét'), row(said, 'Phòng khách | Tường')
    check 'trần một lớp mặt = 20 m², không báo ước tính', row(said, 'Phòng khách | Trần').then { |r| r.include?('20 m²') && !r.include?('ước tính') }, row(said, '| Trần')
    check 'len theo tim: 5 + 4 - 0,015 = 8,985 m', row(said, '| Len').include?('8.98 m') || row(said, '| Len').include?('8.99 m'), row(said, '| Len')
    check 'đếm đèn, cửa, đồ', row(said, '| Đèn').include?('3 cái') && row(said, '| Cửa đi').include?('1 cái') && row(said, 'Sofa').include?('1 cái'), said
    check 'tag lạ thì nói rõ để hỏi, món lạ nằm trên sàn vẫn xếp vào phòng', said.include?('Tag chưa rõ là gì') && said.include?('XYZ 01 (1)') && row(said, 'Món lạ').start_with?('Phòng khách')
    check 'nói rõ cách tính và chưa cộng hao hụt', said.include?('Cách tính:') && said.include?('Chưa cộng hao hụt')
    check 'cửa sổ chưa khoét được nêu tên', said.include?('Cửa sổ S1 ở Tường trái')
    check 'chỉ đọc, không mở thao tác nào', @model.log.empty? && @saved.zero? && @asked.empty?
    said = call('takeoff', 'loai' => [{ 'tag' => 'xyz 01', 'la' => 'do' }])
    check 'người dùng nói tag là gì thì theo lời đó', !said.include?('chưa rõ là gì') && row(said, 'Món lạ').include?('Nội thất')
    @model.layers['A. WALL'].visible = false
    check 'tắt tag thì không tính, có nói bao nhiêu món bị bỏ qua', call('takeoff').then { |s| !s.include?('| Tường') && s.include?('Bỏ qua 2 món') }
    @model.layers['A. WALL'].visible = true
    @model.active_path = [@model.entities[0]]
    check 'đang mở nhóm để sửa thì không đo bừa', call('takeoff').include?('Đang mở để sửa nhóm') && @result['isError']
    @model.active_path = nil
    fresh
    check 'model trống thì báo', call('takeoff').include?('Không thấy món nào')
  end

  # Phòng xoay 30 độ, dời đi, lật gương; trần giật cấp; khối hở; sàn có lỗ; tường và cột không gom phòng
  def self.turned
    fresh
    living(@model.entities, T.turn(30, [400, 900, 120]))
    living(@model.entities, T.turn(75, [-900, 0, 0], [-1, 1, 1])).name = 'Phòng ngủ'
    said = call('takeoff')
    ['Phòng khách', 'Phòng ngủ'].each do |room|
      check "#{room} xoay, lật gương vẫn ra số như cũ", row(said, "#{room} | Sàn").include?('20 m²') && row(said, "#{room} | Tường").include?('22.11 m²') && row(said, "#{room} | Len").match?(/8\.9[89] m/), said
    end
    check 'tổng theo tag cộng cả hai phòng', said.include?('- Sàn, tag Sàn: 40 m²') && said.include?('tag A. WALL: 44.22 m²'), said

    fresh
    step = [[0, 0], [4000, 0], [4000, 300], [3000, 300], [3000, 150], [1000, 150], [1000, 300], [0, 300]].map { |x, z| [x, 300 - z] }
    prism(group(@model.entities, 'Trần giật cấp', 'Trần'), step, 3000, [0, 2, 1], [0, 0, 2500])
    said = call('takeoff')
    check 'trần giật cấp: chỉ tính mặt nằm ngang nhìn từ dưới, 4 x 3 = 12 m²', row(said, '| Trần').include?('12 m²'), said
    floor = group(@model.entities, 'Sàn có lỗ', 'Sàn')
    ring = ->(x, y, w, h) { [[x, y, 0], [x + w, y, 0], [x + w, y + h, 0], [x, y + h, 0]].map { |p| p.map { |v| v / 25.4 } } }
    floor.entities.add_holed(ring[6000, 0, 3000, 3000], [ring[7000, 1000, 500, 500]])
    check 'sàn trừ lỗ: 9 - 0,25 = 8,75 m²', call('takeoff').include?('8.75 m²'), call('takeoff')
    corner = prism(group(@model.entities, 'Tường góc', 'Tường'), [[0, 0], [5000, 0], [5000, 100], [100, 100], [100, 4000], [0, 4000]], 2800, [0, 1, 2], [20_000, 0, 0])
    # Tim tường 5 + 4 - 0,1 = 8,9 m, cao 2,8 m
    check 'tường chữ L một khối = 24,92 m²', row(call('takeoff'), '| Tường').then { |r| r.include?('24.92 m²') && !r.include?('ước tính') }, row(call('takeoff'), '| Tường')
    corner.entities.delete_at(0)
    check 'tường chữ L hở đáy vẫn ra số đó, có ghi ước tính', row(call('takeoff'), '| Tường').then { |r| r.include?('24.92 m²') && r.include?('ước tính') }, row(call('takeoff'), '| Tường')
    column = box(@model.entities, 'C1', 'Cột', [300, 300, 3000], [0, 6000, 0])
    check 'cột 0,3 x 0,3 x 3 = 0,27 m³', row(call('takeoff'), '| Cột').include?('0.27 m³')
    column.entities.pop
    check 'khối hở thì nói là ước tính', row(call('takeoff'), '| Cột').include?('ước tính'), row(call('takeoff'), '| Cột')
  end

  # Cách nhận phòng, món lồng nhau, đoán theo tên
  def self.choices
    fresh
    level = group(@model.entities, 'Tầng 1')
    living(level.entities)
    living(level.entities, T.turn(0, [300, 0, 0])).name = 'Bếp'
    check 'nhóm tầng chứa nhiều phòng thì đi vào từng phòng', survey.rooms.map(&:name).sort == ['Bếp', 'Phòng khách'], survey.rooms.map(&:name)
    check 'hỏi một phòng thì chỉ ra phòng đó', call('takeoff', 'phong' => ['bếp']).then { |s| s.include?('Bếp |') && !s.include?('Phòng khách |') }
    check 'phòng không có thì liệt kê các phòng', call('takeoff', 'phong' => ['Kho']).include?('Các phòng: ')

    fresh
    kitchen = group(@model.entities, 'Sàn tầng 1')
    home = group(kitchen.entities, 'Bếp')
    box(home.entities, 'Sàn', nil, [3000, 3000, 100], [0, 0, -100])
    wall = box(home.entities, 'Tường', nil, [3000, 100, 2800], [0, -100, 0])
    box(wall.entities, 'Cửa đi', nil, [900, 40, 2100], [1000, -70, 0])
    said = call('takeoff')
    check 'model không gắn tag nào: đọc theo tên, cửa nằm trong nhóm tường tính riêng', survey.rooms.map(&:name) == ['Bếp'] && row(said, '| Tường').include?('6.51 m²') && row(said, '| Cửa đi').include?('1 cái') && row(said, '| Sàn').include?('9 m²') && said.include?('đoán theo tên'), said

    fresh
    box(@model.entities, 'Sàn khách', 'Sàn', [4000, 4000, 100], [0, 0, -100])
    box(@model.entities, 'Lớp cán nền', 'Sàn', [4000, 4000, 50], [0, 0, -150])
    box(@model.entities, 'Sàn ngủ', 'Sàn', [3000, 4000, 100], [4100, 0, -100])
    box(@model.entities, 'Giường', nil, [1800, 2000, 400], [4500, 500, 0])
    wardrobe = group(@model.entities, 'Tủ áo')
    box(wardrobe.entities, 'Hông tủ', nil, [18, 600, 2400], [200, 200, 0])
    box(wardrobe.entities, 'Đèn tủ', 'Đèn', [20, 500, 10], [230, 250, 2300])
    found = survey
    check 'không gom phòng thì mỗi tấm sàn là một khu, hai lớp chồng nhau tính một', found.rooms.map(&:name).sort == ['Sàn khách', 'Sàn ngủ'], found.rooms.map(&:name)
    check 'không gắn tag thì đoán theo tên và xếp theo sàn bên dưới', found.things.find { |t| t.name == 'Giường' }.then { |t| t.kind == 'do' && t.by == 'ten' && t.room&.name == 'Sàn ngủ' }
    check 'tủ có đèn bên trong: một cái tủ và một cái đèn', found.things.map { |t| [t.name, t.kind] }.then { |l| l.include?(['Tủ áo', 'do']) && l.include?(['Đèn tủ', 'den']) && l.none? { |n, _| n == 'Hông tủ' } }, found.things.map { |t| [t.name, t.kind] }
  end

  def self.survey
    C::Survey.new(@model, C::Pins.current)
  end

  # ---- soát model

  def self.file_check
    fresh
    living
    said = call('checkup', 'phan' => ['file'])
    check 'model sạch thì không bịa lỗi', said.include?('Không thấy gì') || !said.match?(/kéo giãn|Trùng khít|hở|lộn/), said
    room = @model.entities[0]
    @model.entities.add_face([0, 0, 0], [1, 0, 0], [1, 1, 0])
    box(@model.entities, 'Ghế lạc', nil, [400, 400, 400], [9000, 0, 0])
    twice = box(@model.entities, 'Hộp', 'I. FURNITURE', [300, 300, 300], [9500, 0, 0])
    copy = @model.entities.add_instance(twice.definition, twice.transformation, 'Group')
    copy.name = 'Hộp'
    copy.layer = twice.layer
    opened = box(@model.entities, 'Hở nắp', 'I. FURNITURE', [300, 300, 300], [10_500, 0, 0]).tap { |b| b.entities.pop }
    box(@model.entities, 'Lộn mặt', 'I. FURNITURE', [300, 300, 300], [11_500, 0, 0]).entities.first.reverse!
    box(@model.entities, 'Méo', 'I. FURNITURE', [300, 300, 300], [0, 0, 0], T.turn(0, [500, 0, 0], [2, 1, 1]))
    room.entities[0].entities.first.layer = @model.layers['Sàn']
    @model.definitions.add('Bỏ hoang')
    box(@model.entities, 'Lạc ngoài xa', 'I. FURNITURE', [300, 300, 300], [2_000_000, 0, 0])
    said = call('checkup', 'phan' => ['file'])
    { 'mặt vẽ rời' => '1 mặt, 0 cạnh', 'chưa gắn tag' => 'Ghế lạc', 'mặt bị gắn tag' => '1 mặt, cạnh', 'khối hở kèm id' => "Hở nắp (id #{opened.persistent_id})", 'mặt lộn' => 'Lộn mặt', 'kéo giãn' => 'Méo (id',
      'trùng khít' => 'Hộp: 2 cái cùng một chỗ', 'component bỏ hoang' => '1 component', 'xa gốc' => 'Lạc ngoài xa' }.each { |name, text| check "file: thấy #{name}", said.include?(text), said }
    check 'nói rõ chưa sửa gì', said.include?('chưa sửa gì') && @model.log.empty?
  end

  def self.clash_check
    fresh
    room = living
    inner = room.entities
    said = call('checkup', 'phan' => ['dung_nhau'])
    check 'phòng xếp đúng thì không báo đụng (cửa trong tường, đèn âm trần không tính)', said.include?('Không thấy gì'), said
    box(inner, 'Bàn trà', 'I. FURNITURE', [1000, 600, 400], [2500, 2450, 0])
    said = call('checkup', 'phan' => ['dung_nhau'])
    check 'bàn trà lấn sofa 50 mm: báo chắc chắn, đúng số', said.include?('Chắc chắn đụng nhau') && said.include?('lấn 50 mm, ở Phòng khách'), said
    box(inner, 'Tủ giày', 'I. FURNITURE', [400, 300, 1000], [-30, 200, 0])
    check 'tủ lấn vào tường 30 mm', call('checkup', 'phan' => ['dung_nhau']).then { |s| s.include?('Tủ giày') && s.include?('Tường trái') && s.include?('lấn 30 mm') }
    box(inner, 'Kệ khít', 'I. FURNITURE', [400, 300, 1000], [4600, 0, 0])
    box(inner, 'Thảm', 'I. FURNITURE', [2000, 2000, 10], [2200, 2000, 0])
    said = call('checkup', 'phan' => ['dung_nhau'])
    check 'kê khít tường và thảm dưới sofa không bị báo', !said.include?('Kệ khít') && !said.include?('Thảm'), said
    # Bàn chữ U úp: ghế lọt vào khoảng trống thì không đụng, ghế trúng chân bàn thì nghi
    prism(group(inner, 'Bàn làm việc', 'I. FURNITURE'), [[0, 0], [40, 0], [40, 700], [1160, 700], [1160, 0], [1200, 0], [1200, 750], [0, 750]], 600, [0, 2, 1], [3000, 1000, 0])
    box(inner, 'Đôn', 'I. FURNITURE', [400, 400, 450], [3400, 1100, 0])
    check 'đôn nằm trong gầm bàn thì không báo', !call('checkup', 'phan' => ['dung_nhau']).include?('Đôn')

    fresh
    ell = [[0, 0], [2000, 0], [2000, 600], [600, 600], [600, 2000], [0, 2000]]
    turned = T.turn(40, [50, 70, 0])
    prism(group(@model.entities, 'Tủ chữ L', 'I. FURNITURE', turned), ell, 900)
    box(@model.entities, 'Ghế trong góc', 'I. FURNITURE', [500, 500, 450], [800, 800, 0], turned)
    check 'ghế trong góc tủ chữ L xoay 40 độ: hộp bao đè nhau mà không đụng', call('checkup', 'phan' => ['dung_nhau']).include?('Không thấy gì')
    box(@model.entities, 'Ghế lấn', 'I. FURNITURE', [500, 500, 450], [400, 1000, 0], turned)
    check 'ghế lấn vào cánh tủ chữ L thì báo nghi', call('checkup', 'phan' => ['dung_nhau']).then { |s| s.include?('Nghi đụng') && s.include?('Ghế lấn') && s.include?('Tủ chữ L') }
  end

  def self.level_check
    fresh
    living
    low = living(@model.entities, T.turn(0, [300, 0, 5 / 25.4]))
    low.name = 'Phòng ngủ'
    low.entities.find { |e| e.name == 'Trần' }.transformation = T.new([0, 0, -300 / 25.4])
    low.entities.find { |e| e.name == 'Sofa' }.transformation = T.new([0, 0, 20 / 25.4])
    said = call('checkup', 'phan' => ['cao_do'])
    check 'cao độ sàn và thông thuỷ từng phòng', said.include?('Phòng khách: sàn +0, thông thuỷ chỗ thấp nhất 2600') && said.include?('Phòng ngủ: sàn +5, thông thuỷ chỗ thấp nhất 2300'), said
    check 'thông thuỷ dưới 2400 thì báo riêng', said.include?("Thông thuỷ dưới 2400 mm:\n- Phòng ngủ: 2300")
    check 'sàn hai phòng lệch 5 mm thì nhắc', said.include?('lệch 5')
    check 'sofa hở sàn 20 mm', said.include?('Sofa') && said.include?('hở 20 mm'), said
    check 'mức thông thuỷ theo lời người dùng', !call('checkup', 'phan' => ['cao_do'], 'thap_nhat' => 2200).include?('Thông thuỷ dưới')
  end

  # ---- scene

  def self.state
    [@model.active_view.camera.state, @model.layers.map { |l| [l.name, l.visible?] }, @model.entities.active_section_plane, @model.pages.selected_page, @model.rendering_options.dup, @model.options['PageOptions'].dup]
  end

  def self.scenes_made
    fresh
    living
    @model.pages.add('Scene của anh')
    before = state
    said = call('make_scenes', 'kieu' => C::Scenes::KINDS)
    names = @model.pages.map(&:name)
    check 'đủ mặt bằng, trần, bốn mặt đứng, phối cảnh', names == ['Scene của anh', 'Mặt bằng', 'Trần nhìn lên', 'Phòng khách - Mặt đứng A', 'Phòng khách - Mặt đứng B', 'Phòng khách - Mặt đứng C', 'Phòng khách - Mặt đứng D', 'Phòng khách - Phối cảnh'], names
    check 'xong thì góc nhìn, tag, mặt cắt, scene đang mở, kiểu hiển thị y như cũ', state == before, [before, state]
    check 'một thao tác, đánh dấu để hoàn tác cả lượt, có sao lưu trước', @model.log == ['Tạo scene', :commit] && @marks == 1 && @saved == 1
    check 'không thêm tag nào vào file', @model.layers.none? { |l| l.name =~ /cắt/i }
    page = ->(name) { @model.pages.find { |p| p.name == name } }
    mm = ->(p) { p.to_a.map { |v| (v * 25.4).round } }
    point, normal = page['Mặt bằng'].section.place
    check 'mặt bằng cắt ở 1200 trên sàn, nhìn thẳng xuống, song song', mm[point][2] == 1200 && normal.to_a == [0, 0, -1] && !page['Mặt bằng'].camera.perspective? && page['Mặt bằng'].camera.eye.z > page['Mặt bằng'].camera.target.z
    check 'trần nhìn từ dưới lên', page['Trần nhìn lên'].section.place[1].to_a == [0, 0, 1] && page['Trần nhìn lên'].camera.eye.z < page['Trần nhìn lên'].camera.target.z
    looks = %w[A B C D].map { |l| page["Phòng khách - Mặt đứng #{l}"].section.place[1].to_a.map(&:round) }
    check 'mặt đứng A nhìn +Y, B +X, C -Y, D -X', looks == [[0, 1, 0], [1, 0, 0], [0, -1, 0], [-1, 0, 0]], looks
    # Mặt đứng C đứng ở phía sofa (tường sau y = 4000): phải cắt qua khỏi lưng sofa y = 3000
    back = mm[page['Phòng khách - Mặt đứng C'].section.place[0]][1]
    check 'đồ sát tường sau lưng thì mặt cắt lùi qua khỏi nó, trong nửa phòng', back.between?(2000, 3100), back
    check 'mặt đứng A không cắt vào trong tường trước', mm[page['Phòng khách - Mặt đứng A'].section.place[0]][1].between?(1, 200)
    eye = mm[page['Phòng khách - Phối cảnh'].camera.eye]
    check 'phối cảnh đứng trong phòng, tầm mắt 1600, không cắt', eye[0].between?(0, 5000) && eye[1].between?(0, 4000) && eye[2] == 1600 && page['Phòng khách - Phối cảnh'].section.nil?, eye
    check 'khung mặt cắt ẩn mà scene vẫn cắt', @model.pages.drop(1).first(6).all? { |p| p.section.hidden? && p.render['DisplaySectionCuts'] }
    check 'nói rõ trần bị ngược trái phải và nhắc kiểm lại', said.include?('trái phải ngược') && said.include?('screenshot')

    fresh
    living(@model.entities, T.turn(30))
    call('make_scenes', 'kieu' => ['mat_dung'])
    angles = @model.pages.map { |p| p.section.place[1].to_a.then { |x, y, _| (Math.atan2(y, x) * 180 / Math::PI).round % 90 } }.uniq
    check 'phòng xoay 30 độ thì mặt đứng vẫn thẳng góc với tường', angles == [30], angles

    fresh
    living
    living(@model.entities, T.turn(0, [0, 0, 3300 / 25.4])).name = 'Phòng trên'
    call('make_scenes', 'kieu' => ['mat_bang'])
    check 'hai tầng thì mỗi tầng một mặt bằng', @model.pages.map(&:name) == ['Mặt bằng tầng 1', 'Mặt bằng tầng 2'], @model.pages.map(&:name)
  end

  def self.scenes_safe
    fresh
    living
    mine = @model.pages.add('Mặt bằng')
    call('make_scenes', 'kieu' => ['mat_bang'])
    check 'trùng tên scene của người dùng thì thêm số, không đè', @model.pages.map(&:name) == ['Mặt bằng', 'Mặt bằng (2)'] && @model.pages[0].equal?(mine)
    call('make_scenes', 'kieu' => ['mat_bang'])
    check 'không nhờ làm lại thì không bỏ scene nào', @model.pages.map(&:name) == ['Mặt bằng', 'Mặt bằng (2)', 'Mặt bằng (3)']
    said = call('make_scenes', 'kieu' => ['mat_bang'], 'lam_lai' => true)
    check 'làm lại thì chỉ bỏ scene do công cụ tạo, scene của người dùng còn nguyên', @model.pages[0].equal?(mine) && @model.pages.map(&:name) == ['Mặt bằng', 'Mặt bằng (2)'] && said.include?('Đã bỏ 2 scene cũ'), [@model.pages.map(&:name), said]
    check 'mặt cắt cũ cũng dọn, không để rác', @model.entities.grep(Sketchup::SectionPlane).size == 1
    @model.pages[1].camera.eye = Geom::Point3d.new(1, 2, 3)
    said = call('make_scenes', 'kieu' => ['mat_bang'], 'lam_lai' => true)
    check 'scene đã được chỉnh tay thì giữ lại', @model.pages.size == 3 && said.include?('Giữ nguyên 1 scene cũ'), said

    before = [state, @model.pages.dup]
    @model.pages.define_singleton_method(:add) { |name| name.include?('B') ? raise('hỏng giữa chừng') : super(name) }
    call('make_scenes', 'kieu' => ['mat_dung'])
    check 'lỗi giữa chừng thì bỏ hết, trả lại như cũ', @result['isError'] && @model.log.last == :abort && [state, @model.pages.dup] == before
    fresh
    40.times { |i| living(@model.entities, T.turn(0, [i * 300, 0, 0])).name = "P#{i}" }
    check 'quá nhiều scene thì dừng, bảo chọn bớt', call('make_scenes', 'kieu' => ['mat_dung']).include?('Sẽ ra 160 scene') && @model.pages.empty?
    fresh
    box(@model.entities, 'Khối', 'XYZ', [100, 100, 100], [0, 0, 0])
    check 'không có phòng thì nói cần gì', call('make_scenes', 'kieu' => ['mat_bang']).include?('Không tìm thấy phòng') && @model.log.empty?
  end

  def self.permission
    fresh('plan')
    living
    check 'cấp Plan: xem số được, tạo scene thì không', call('takeoff').include?('20 m²') && call('make_scenes', 'kieu' => ['mat_bang']) && @result['isError'] && @model.pages.empty?
    fresh('default', allow: false)
    living
    call('make_scenes', 'kieu' => ['mat_bang'])
    check 'cấp Manual: hỏi trước, kể tên scene; không cho thì không tạo', @asked.size == 1 && @asked[0][1].include?('Mặt bằng') && @model.pages.empty? && @result['isError'], @asked
    fresh('default')
    living
    call('make_scenes', 'kieu' => ['mat_bang'])
    check 'cho thì tạo', @model.pages.size == 1
  end
end

fails = AiChatSurveyTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "LỖI: #{fails.size}"
exit(1) unless fails.empty?
