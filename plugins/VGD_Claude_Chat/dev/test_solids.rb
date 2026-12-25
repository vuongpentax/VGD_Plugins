# encoding: UTF-8
# Kiểm tra công cụ dựng khối hộp (build), đo và tìm khối chồng nhau (measure).
#   ruby dev/test_solids.rb         (chạy từ plugins/VGD_Claude_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Hình học giả có mặt, đỉnh, phép dời thật, làm theo tài liệu Ruby API; chưa đối chiếu với SketchUp thật.
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

class Numeric
  def mm
    self / 25.4
  end

  def to_mm
    self * 25.4
  end
end

module Geom
  Point3d = Struct.new(:x, :y, :z) do
    def transform(move)
      Point3d.new(*move.apply(to_a))
    end
  end

  # Ma trận 3 x 3 (cột là hướng trục) và điểm gốc
  class Transformation
    attr_reader :axes, :origin

    def initialize(point = nil, axes = [[1, 0, 0], [0, 1, 0], [0, 0, 1]])
      @origin = point ? point.to_a : [0, 0, 0]
      @axes = axes
    end

    # Xoay quanh trục Z rồi giãn theo từng trục
    def self.turn(degrees, at = [0, 0, 0], scale = [1, 1, 1])
      c = Math.cos(degrees * Math::PI / 180)
      s = Math.sin(degrees * Math::PI / 180)
      new(at, [[c * scale[0], s * scale[0], 0], [-s * scale[1], c * scale[1], 0], [0, 0, scale[2]]])
    end

    def turned(p)
      3.times.map { |i| 3.times.sum { |k| axes[k][i] * p[k] } }
    end

    def apply(p)
      turned(p).zip(origin).map(&:sum)
    end

    def *(other)
      Transformation.new(apply(other.origin), other.axes.map { |a| turned(a) })
    end
  end
end

module Sketchup
  Layer = Struct.new(:name, :shown) do
    def visible?
      shown != false
    end
  end
  Material = Struct.new(:name)
  Vertex = Struct.new(:position)
  Loop = Struct.new(:vertices)

  class << self
    attr_accessor :active_model
  end

  class Face
    attr_reader :vertices

    def initialize(home, vertices)
      @home = home
      @vertices = vertices
    end

    def outer_loop
      Loop.new(vertices)
    end

    def normal
      a, b, c = vertices.first(3).map { |v| v.position.to_a }
      Geom::Point3d.new(*VGD::ClaudeChat::Solids.cross(VGD::ClaudeChat::Solids.minus(b, a), VGD::ClaudeChat::Solids.minus(c, a)))
    end

    def reverse!
      @vertices = @vertices.reverse
    end

    # Đùn theo hướng mặt, chỉ dùng cho mặt nằm ngang
    def pushpull(height)
      up = normal.z.positive? ? height : -height
      top = vertices.map { |v| Vertex.new(Geom::Point3d.new(v.position.x, v.position.y, v.position.z + up)) }
      vertices.each_index { |i| k = (i + 1) % vertices.size; @home << Face.new(@home, [vertices[i], vertices[k], top[k], top[i]]) }
      @home << Face.new(@home, top)
    end
  end

  class Entities < Array
    attr_accessor :model

    def add_face(*points)
      points = points.first if points.size == 1
      face = Face.new(self, points.map { |p| Vertex.new(Geom::Point3d.new(*p.map(&:to_f))) })
      self << face
      face
    end

    def add_group
      add_instance(model.definitions.add('Group'), Geom::Transformation.new, 'Group')
    end

    def add_instance(definition, move, kind = 'ComponentInstance')
      item = Instance.new(model, definition, move, kind)
      definition.instances << item
      self << item
      item
    end
  end

  class Bounds
    def initialize(points)
      @low, @high = VGD::ClaudeChat::Solids.limits(points.empty? ? [[0, 0, 0]] : points)
    end

    def width; @high[0] - @low[0]; end
    def height; @high[1] - @low[1]; end
    def depth; @high[2] - @low[2]; end

    def corner(i)
      Geom::Point3d.new(i[0].zero? ? @low[0] : @high[0], i[1].zero? ? @low[1] : @high[1], i[2].zero? ? @low[2] : @high[2])
    end
  end

  class Definition
    attr_reader :name, :entities, :instances

    def initialize(model, name)
      @name = name
      @entities = Entities.new.tap { |e| e.model = model }
      @instances = []
    end

    def image?
      false
    end

    def points
      entities.flat_map { |e| e.is_a?(Face) ? e.vertices.map { |v| v.position.to_a } : e.definition.points.map { |p| e.transformation.apply(p) } }
    end

    def bounds
      Bounds.new(points)
    end
  end

  class Instance
    attr_accessor :name, :transformation, :layer, :material, :hidden
    attr_reader :persistent_id, :definition, :typename

    def initialize(model, definition, move, kind)
      @definition = definition
      @transformation = move
      @typename = kind
      @name = ''
      @layer = model.layers[0]
      @persistent_id = model.next_id
    end

    def entities
      definition.entities
    end

    def hidden?
      hidden == true
    end

    def manifold?
      entities.grep(Face).size >= 4 && entities.grep(Instance).empty?
    end
  end

  class NamedList < Array
    def initialize(kind)
      super()
      @kind = kind
    end

    def [](key)
      key.is_a?(String) ? find { |i| i.name == key } : super
    end

    def add(name)
      self << @kind.new(name)
      last
    end
  end

  class Definitions < Array
    attr_accessor :model

    def add(name)
      self << Definition.new(model, name)
      last
    end
  end

  class Model
    attr_reader :entities, :definitions, :layers, :materials, :pages, :log
    attr_accessor :selection, :active_path

    def initialize
      @definitions = Definitions.new.tap { |d| d.model = self }
      @entities = Entities.new.tap { |e| e.model = self }
      @layers = NamedList.new(Layer)
      @layers.add('Untagged')
      @materials = NamedList.new(Material)
      @pages = []
      @selection = []
      @log = []
    end

    def next_id
      @id = @id.to_i + 1
    end

    def path
      ''
    end

    def start_operation(name, _fast)
      @log << name
      @before = [entities.dup, layers.dup]
    end

    def commit_operation
      @log << :commit
    end

    def abort_operation
      @log << :abort
      entities.replace(@before[0])
      layers.replace(@before[1])
    end
  end
end

%w[version store risk consent gate guard ruby_runner pins solids builder tools tab].each do |name|
  require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb")
end

module ClaudeChatSolidsTest
  C = VGD::ClaudeChat
  S = C::Solids
  @fails = []

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  def self.run
    separating
    building
    refusing
    asking
    schema
    measuring
    overlapping
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  # Model mới, công cụ mới; mode là cấp độ quyền, allow là câu trả lời khi được hỏi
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

  def self.call(name, args)
    @tools.call(name, args) { |result| @result = result }
    @result['content'][0]['text']
  end

  def self.failed?
    @result['isError']
  end

  def self.item(name, size, place, extra = {})
    { 'ten' => name, 'co' => size, 'o' => place }.merge(extra)
  end

  def self.box(size, move)
    corners = 8.times.map { |i| move.apply([i[0] * size[0], i[1] * size[1], i[2] * size[2]]) }
    axes = S.box_axes(corners)
    low, high = S.limits(corners)
    S::Solid.new(path: [], points: corners, axes: axes, box: true, low: low, high: high)
  end

  # Phép tính hai hộp, so với cách đếm điểm trong lưới
  def self.separating
    turn = Geom::Transformation.method(:turn)
    a = box([10, 10, 10], turn[0])
    check 'chạm mặt thì không tính là chồng', S.compare(a, box([10, 10, 10], turn[0, [10, 0, 0]])).nil?
    check 'lấn 2 thì báo đúng 2', S.compare(a, box([10, 10, 10], turn[0, [8, 0, 0]])).then { |o| o.sure && (o.depth - 2).abs < 1e-6 && !o.same }
    check 'hộp xoay 45 độ nằm sát góc: hộp bao giao nhau nhưng khối không chồng', S.compare(a, box([10, 10, 10], turn[45, [17, 8, 0]])).nil?
    check 'hộp xoay thật sự lấn vào thì báo', S.compare(a, box([10, 10, 10], turn[45, [12, 2, 0]]))&.sure
    check 'trùng khít', S.compare(a, box([10, 10, 10], turn[0])).same
    random = Random.new(7)
    wrong = 150.times.count do
      b = box([3, 5, 7].map { |v| v * (0.5 + random.rand) }, turn[random.rand(360), 3.times.map { random.rand(-6.0..12.0) }])
      ticks = (0..40).map { |i| i / 40.0 }
      base, *edges = [b.points[0], b.points[1], b.points[2], b.points[4]]
      inside = ticks.product(ticks, [0.02, 0.5, 0.98]).any? do |t|
        p = 3.times.map { |i| base[i] + 3.times.sum { |k| t[k] * (edges[k][i] - base[i]) } }
        p.all? { |v| v > 0.3 && v < 9.7 }
      end
      inside && S.compare(a, b).nil?
    end
    check '150 cặp hộp xoay ngẫu nhiên: không sót cặp nào', wrong.zero?, wrong
    check 'hình 8 đỉnh không phải hộp thì không nhận là hộp', S.box_axes([[0, 0, 0], [4, 0, 0], [4, 4, 0], [0, 4, 0], [1, 1, 3], [3, 1, 3], [3, 3, 3], [1, 3, 3]]).nil?
  end

  CABINET = [['Hông trái', [17.5, 600, 2200], [0, 0, 0]], ['Hông phải', [17.5, 600, 2200], [1182.5, 0, 0]],
             ['Đợt', [1165, 580, 17.5], [[17.5, 20, 500], [17.5, 20, 1000], [17.5, 20, 1500]]]].freeze

  def self.building
    fresh
    @model.materials.add('Gỗ sồi')
    list = CABINET.map { |name, size, place| item(name, size, place, 'tag' => 'Tủ', 'vat_lieu' => 'Gỗ sồi') }
    said = call('build', 'viec' => 'Dựng tủ áo', 'nhom' => 'Tủ áo', 'mon' => list)
    outer = @model.entities.first
    check 'dựng một lần, một bước Ctrl+Z, nằm trong nhóm tên món', !failed? && @model.log == ['Dựng tủ áo', :commit] && @model.entities.size == 1 && outer.name == 'Tủ áo', said
    check 'có đánh dấu để hoàn tác cả lượt, có sao lưu trước', @marks == 1 && @saved == 1
    check 'món đặt nhiều chỗ thành component dùng chung', outer.entities.map(&:typename) == %w[Group Group ComponentInstance ComponentInstance ComponentInstance] && outer.entities[2].definition.equal?(outer.entities[4].definition)
    check 'tag, vật liệu gán cho cả món', outer.entities.all? { |e| e.layer.name == 'Tủ' && e.material.name == 'Gỗ sồi' }
    check 'báo lại đúng số đo, đúng chỗ', said.include?('Tủ áo > Hông phải | Tủ | 17.5 x 600 x 2200 | 1182.5, 0, 0 | kín | Gỗ sồi') && said.include?('17.5, 20, 1500'), said
    check 'tự kiểm chồng nhau', said.include?('Không có khối nào chồng nhau.')
    check 'mặt ngoài quay ra ngoài', outer.entities[0].entities.last.normal.z.positive?
    said = call('build', 'viec' => 'Thêm đợt', 'trong' => outer.persistent_id.to_s, 'mon' => [item('Đợt dày', [1165, 580, 17.5], ['17.5', '20', '510'], 'tag' => 'Mới', 'vat_lieu' => 'Lạ')])
    check 'dựng thêm vào trong nhóm, số dạng chữ vẫn hiểu', !failed? && outer.entities.size == 6, said
    check 'lấn vào món có sẵn thì báo ngay', said.include?('1 cặp chồng nhau:') && said.include?('lấn 7.5 mm'), said
    check 'tag mới, vật liệu không có thì nói rõ', said.include?('Tag Mới chưa có nên đã tạo mới.') && said.include?('Không có vật liệu Lạ')
  end

  def self.refusing
    fresh
    bad = [nil, [], [1], [item('', [1, 1, 1], [0, 0, 0])], [item('A', [0, 5, 5], [0, 0, 0])], [item('A', [5, 5], [0, 0, 0])], [item('A', [5, 5, 'x'], [0, 0, 0])],
           [item('A', [5, 5, 5], [0, 0])], [item('A', [5, 5, 5], [[0, 0, 0], [1]])], [item('A', [5, 5, 5], nil)], [item('A', [5, 5, 5], [0, 0, 0]), item('B', [-1, 5, 5], [0, 0, 0])],
           [item('A', [5, 5, 5], [[0, 0, 0]] * 301)]]
    said = bad.map { |list| [call('build', 'viec' => 'x', 'mon' => list), failed?] }
    check 'số đo sai thì báo rõ món nào, chưa đụng vào model', said.all? { |t, error| error && t.end_with?('Chưa dựng gì.') } && @model.log.empty? && @saved.zero?, said
    call('build', 'viec' => 'x', 'trong' => '999', 'mon' => [item('A', [5, 5, 5], [0, 0, 0])])
    check 'nhóm chứa không có thì báo', failed? && @model.log.empty?
    @model.definitions.define_singleton_method(:add) { |_name| raise 'hỏng' }
    call('build', 'viec' => 'x', 'mon' => [item('A', [5, 5, 5], [0, 0, 0])])
    check 'lỗi giữa chừng thì huỷ hết', failed? && @model.log == ['x', :abort] && @model.entities.empty?
    fresh
    call('build', 'viec' => 'x', 'mon' => [item('A', [5, 5, 5], [0, 0, 0])])
    @model.active_path = [@model.entities.first]
    outs = [call('build', 'viec' => 'x', 'mon' => [item('A', [5, 5, 5], [0, 0, 0])]), call('measure', 'chong' => true)]
    check 'đang mở sửa nhóm thì không dựng, không đo, chỉ cách thoát', outs.all? { |t| t.include?('active_path = nil') } && @model.entities.size == 1, outs
  end

  # Gemini từ chối công cụ có mảng không ghi rõ kiểu phần tử
  def self.schema
    loose = lambda do |s|
      next [] unless s.is_a?(Hash)

      here = s['type'] == 'array' && s.dig('items', 'type').nil? ? [s] : []
      here + s.values.flat_map { |v| loose[v] }
    end
    check 'mọi mảng trong mô tả công cụ đều ghi rõ kiểu', loose[C::Tools.new.list.map { |t| [t['name'], t['inputSchema']] }.to_h].empty?
  end

  def self.asking
    list = [item('Hông', [17.5, 600, 2200], [[0, 0, 0], [500, 0, 0]])]
    fresh('plan')
    call('build', 'viec' => 'x', 'mon' => list)
    check 'cấp Plan: không dựng', failed? && @model.log.empty? && @asked.empty?
    fresh('default')
    call('build', 'viec' => 'Dựng hông', 'mon' => list)
    check 'cấp Manual: hỏi trước, có tên và số đo', @asked == [[[C::Risk::DRAW], "Dựng hông\nHông: 17.5 x 600 x 2200 mm (2 chỗ)"]] && @model.entities.size == 2, @asked
    fresh('default', allow: false)
    call('build', 'viec' => 'x', 'mon' => list)
    check 'không cho thì thôi', failed? && @model.log.empty? && @saved.zero?
    %w[acceptEdits auto bypassPermissions].each do |mode|
      fresh(mode)
      call('build', 'viec' => 'x', 'mon' => list)
      check "cấp #{mode}: dựng luôn", @asked.empty? && @model.entities.size == 2
    end
    fresh('plan')
    call('measure', 'chong' => true)
    check 'đo thì cấp nào cũng được', !failed? && @asked.empty?
  end

  # Nhóm xoay 30 độ và giãn gấp đôi theo X, bên trong có một hộp
  def self.turned_group
    call('build', 'viec' => 'x', 'nhom' => 'Cụm', 'mon' => [item('Ván', [100, 50, 20], [10, 0, 0])])
    @model.entities.last.transformation = Geom::Transformation.turn(30, [1000.mm, 0, 0], [2, 1, 1])
    @model.entities.last
  end

  def self.measuring
    fresh
    group = turned_group
    said = call('measure', 'ten' => 'Ván')
    check 'đo theo trục riêng, đúng cả khi nhóm ngoài xoay và giãn', said.include?('Cụm > Ván | Untagged | 200 x 50 x 20 | ') && said.include?("\n#{group.persistent_id}.") , said
    check 'lọc không ra thì báo', call('measure', 'ten' => 'Không có').include?('Không có món nào khớp') && failed?
    check 'không lọc, không chọn thì hỏi lại', call('measure', {}).include?('Chưa chọn món nào')
    @model.selection = [group]
    check 'mặc định đo phần đang chọn', call('measure', {}).lines.size == 2
    call('build', 'viec' => 'x', 'mon' => [item('A', [100, 100, 100], [0, 0, 0]), item('B', [100, 100, 100], [130, 0, 90])])
    ids = @model.entities.last(2).map { |e| e.persistent_id.to_s }
    check 'hai món thì có khoảng hở từng trục', call('measure', 'id' => ids).include?('X 30, Y -100, Z -10'), call('measure', 'id' => ids)
  end

  def self.overlapping
    fresh
    call('build', 'viec' => 'x', 'mon' => [item('A', [100, 100, 100], [0, 0, 0]), item('B', [100, 100, 100], [95, 0, 0]), item('C', [100, 100, 100], [500, 0, 0], 'tag' => 'P2'), item('D', [100, 100, 100], [500, 0, 0])])
    said = call('measure', 'chong' => true)
    check 'cả model: đủ cặp, có trùng khít và khác tag', said.start_with?('2 cặp chồng nhau:') && said.include?('lấn 5 mm') && said.include?('trùng khít, khác tag (P2, Untagged)'), said
    check 'chỉ xét món đã lọc', call('measure', 'chong' => true, 'ten' => 'A').start_with?('1 cặp')
    @model.entities[1].hidden = true
    @model.layers['P2'].shown = false
    said = call('measure', 'chong' => true)
    check 'món ẩn, tắt tag thì bỏ qua và nói rõ', said.include?('Không có khối nào chồng nhau.') && said.include?('Bỏ qua 2 món đang ẩn'), said
    prism
    inner = turned_group
    twin = @model.entities.add_instance(inner.definition, inner.transformation)
    said = call('measure', 'chong' => true, 'id' => [twin.persistent_id.to_s])
    check 'món trong nhóm lồng nhau, xoay, giãn vẫn thấy chồng', said.include?('Cụm > Ván') && said.include?('trùng khít'), said
  end

  # Lăng trụ tam giác: sát góc thì không báo, chồng lên thì chỉ báo nghi
  def self.prism
    fresh
    call('build', 'viec' => 'x', 'mon' => [item('Hộp', [100, 100, 100], [0, 0, 0])])
    wedge = @model.entities.add_group
    face = wedge.entities.add_face([0, 0, 0], [100.mm, 0, 0], [100.mm, 100.mm, 0])
    face.pushpull(100.mm)
    wedge.name = 'Nêm'
    wedge.transformation = Geom::Transformation.new([-130.mm, 40.mm, 0])
    check 'khối tam giác để cách ra thì không báo', call('measure', 'chong' => true).include?('Không có khối nào')
    wedge.transformation = Geom::Transformation.new([60.mm, -60.mm, 0])
    check 'cạnh xiên tách rời hai khối thì không báo nhầm', call('measure', 'chong' => true).include?('Không có khối nào'), call('measure', 'chong' => true)
    wedge.transformation = Geom::Transformation.new([-50.mm, 0, 0])
    check 'hình không phải hộp thì chỉ báo nghi', call('measure', 'chong' => true).include?('nghi lấn'), call('measure', 'chong' => true)
    sheet = @model.entities.add_group
    sheet.entities.add_face([0, 0, 0], [1, 0, 0], [1, 1, 0])
    check 'món không kín thì bỏ qua và nói rõ', call('measure', 'chong' => true).include?('Bỏ qua 1 món không kín.')
  end
end

fails = ClaudeChatSolidsTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "HỎNG #{fails.size}: #{fails.join('; ')}"
exit(1) unless fails.empty?
