# encoding: UTF-8
# Kiểm tra lấy hình học 3D (scene.rb) bằng đối tượng giả lập SketchUp. Chạy từ plugins/VGD_Diagram: ruby dev/test_scene.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_diagram/core', __dir__)

module Geom
  class Point3d
    attr_reader :values

    def initialize(*values)
      @values = values
    end

    def to_a
      @values
    end
  end

  class Vector3d
    attr_reader :values

    def initialize(*values)
      @values = values
    end

    def to_a
      @values
    end
  end

  class Transformation
    attr_reader :offset

    def initialize(offset = [0.0, 0.0, 0.0])
      @offset = offset
    end

    # Hợp hai biến đổi (chỉ tịnh tiến, đủ cho test) hoặc áp lên một điểm.
    def *(other)
      case other
      when Transformation then Transformation.new(sum(offset, other.offset))
      when Point3d then Point3d.new(*sum(offset, other.to_a))
      when Vector3d then Vector3d.new(*other.to_a) # vector không chịu tịnh tiến
      else raise ArgumentError, 'không hỗ trợ'
      end
    end

    private

    def sum(a, b)
      a.zip(b).map { |x, y| x + y }
    end
  end
end

module Sketchup
  class Entity
    attr_reader :entityID

    def initialize(id, name = '')
      @entityID = id
      @name = name
      @attributes = {}
    end

    attr_reader :name
    attr_accessor :hidden, :layer, :material

    def hidden?
      @hidden ? true : false
    end

    def get_attribute(dict, key)
      @attributes[[dict, key]]
    end

    def set_attribute(dict, key, value)
      @attributes[[dict, key]] = value
    end
  end

  class Group < Entity
    attr_reader :entities, :transformation

    def initialize(id, name, entities, transformation = Geom::Transformation.new)
      super(id, name)
      @entities = entities
      @transformation = transformation
    end
  end

  class ComponentDefinition
    attr_reader :name, :entities

    def initialize(name, entities)
      @name = name
      @entities = entities
    end
  end

  class ComponentInstance < Entity
    attr_reader :definition, :transformation

    def initialize(id, definition, transformation = Geom::Transformation.new)
      super(id, '')
      @definition = definition
      @transformation = transformation
    end
  end

  class MeshStub
    attr_reader :polygons

    def initialize(points, polygons, normals = nil, uvs = nil)
      @points = points
      @polygons = polygons
      @normals = normals
      @uvs = uvs
    end

    # Chỉ số SketchUp bắt đầu từ 1.
    def point_at(index)
      @points.fetch(index - 1)
    end

    def normal_at(index)
      Geom::Vector3d.new(*@normals.fetch(index - 1))
    end

    def uv_at(index, _front)
      Geom::Point3d.new(*@uvs.fetch(index - 1))
    end
  end

  class Edge
    def initialize(smooth = false, soft = false)
      @smooth = smooth
      @soft = soft
    end

    def smooth?
      @smooth
    end

    def soft?
      @soft
    end
  end

  class Color
    attr_reader :red, :green, :blue

    def initialize(red, green, blue)
      @red = red
      @green = green
      @blue = blue
    end
  end

  class Texture
    def initialize(bytes)
      @bytes = bytes
    end

    def write(path)
      File.binwrite(path, @bytes)
    end
  end

  class Material
    attr_reader :color, :alpha, :texture, :display_name

    def initialize(color, alpha = 1.0, texture = nil, display_name = 'Vật liệu')
      @color = color
      @alpha = alpha
      @texture = texture
      @display_name = display_name
    end
  end

  class LayerFolder
    attr_accessor :folder

    def initialize(visible = true, folder = nil)
      @visible = visible
      @folder = folder
    end

    def visible?
      @visible
    end
  end

  class Layer < LayerFolder
    attr_accessor :name
  end

  class Face
    attr_accessor :hidden, :layer, :material, :back_material, :edges, :normal_vector, :point_normals, :point_uvs
    attr_reader :flags_used

    def initialize(points, polygons)
      @points = points
      @polygons = polygons
      @edges = []
      @normal_vector = [0.0, 0.0, 1.0]
    end

    def hidden?
      @hidden ? true : false
    end

    def normal
      Geom::Vector3d.new(*@normal_vector)
    end

    def mesh(flags = 0)
      @flags_used = flags
      MeshStub.new(@points, @polygons, @point_normals, @point_uvs)
    end
  end

  class FakeModel
    attr_reader :entities

    def initialize(entities)
      @entities = entities
    end
  end
end

require 'tree'
require 'model_io'
require 'scene'

$pass = 0
$fail = []
def check(name, condition, detail = nil)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'FAIL'} #{name}#{detail && !condition ? " (#{detail})" : ''}"
end

S = VGD::Diagram::Scene
P = Geom::Point3d

square = [P.new(0, 0, 0), P.new(1, 0, 0), P.new(1, 1, 0), P.new(0, 1, 0)]
quad = Sketchup::Face.new(square, [[1, 2, 3, 4]])

# 1. Một đa giác bốn đỉnh thành hai tam giác, đổi sang mm
model = Sketchup::FakeModel.new([quad])
scene = S.build(model)
check 'một hình vuông cho hai tam giác (18 số)', scene['parts'].size == 1 && scene['parts'][0]['positions'].size == 18
check 'đỉnh (1,0,0) inch đổi thành 25,4 mm (giữ phần lẻ, không làm tròn về mm nguyên)', scene['parts'][0]['positions'][3, 3] == [25.4, 0, 0]
check 'phần Khác không có id khi là mặt gốc', scene['parts'][0]['id'].nil? && scene['parts'][0]['name'] == 'Khác'
check 'đếm đủ tam giác', scene['triangles'] == 2 && !scene.key?('truncated')

# 2. Biến đổi lồng nhau: cha dịch x=1, con dịch y=2 (inch)
child_face = Sketchup::Face.new([P.new(0, 0, 0), P.new(1, 0, 0), P.new(0, 1, 0)], [[1, 2, 3]])
child = Sketchup::Group.new(7, 'Đáy', [child_face], Geom::Transformation.new([0.0, 2.0, 0.0]))
parent = Sketchup::Group.new(5, 'Tủ', [child], Geom::Transformation.new([1.0, 0.0, 0.0]))
nested = S.build(Sketchup::FakeModel.new([parent]))
first_point = nested['parts'][0]['positions'][0, 3]
check 'mảnh chỉ có mặt của bản con, mang id bản con', nested['parts'].size == 1 && nested['parts'][0]['id'] == 7
check 'tọa độ đã cộng biến đổi cha và con (1,2,0) inch', first_point == [25.4, 50.8, 0]

# 3. Chỉ số âm (cạnh làm mượt) lấy trị tuyệt đối
smooth = Sketchup::Face.new(square, [[-1, 2, -3, 4]])
smooth_scene = S.build(Sketchup::FakeModel.new([smooth]))
check 'chỉ số âm vẫn cho đủ hai tam giác', smooth_scene['parts'][0]['positions'].size == 18

# 4. Thứ tự lấy từ thuộc tính của bản
ordered = Sketchup::Group.new(9, 'Chân', [quad])
ordered.set_attribute(VGD::Diagram::ModelIO::DICT, VGD::Diagram::ModelIO::KEY_ORDER, 4)
ordered_scene = S.build(Sketchup::FakeModel.new([ordered]))
check 'mảnh lấy đúng thứ tự lắp và tên', ordered_scene['parts'][0]['order'] == 4 && ordered_scene['parts'][0]['name'] == 'Chân'

# 5. Không giới hạn số tam giác: model nhiều cấu kiện thì đọc hết, cấu kiện cuối vẫn có hình học (để được đánh số, Đề xuất thứ tự)
many = (1..300).map { |i| Sketchup::Group.new(1000 + i, "Tấm #{i}", [Sketchup::Face.new(square, [[1, 2, 3, 4]])]) }
all = S.build(Sketchup::FakeModel.new(many))
check 'không giới hạn: đọc đủ 300 cấu kiện, 600 tam giác, không còn hằng giới hạn',
      all['parts'].size == 300 && all['parts'].last['id'] == 1300 && all['triangles'] == 600 && !S.const_defined?(:MAX_TRIANGLES)

# 5b. Hình học của một danh sách thực thể (phạm vi đã chọn) giống hình học cả model khi danh sách là toàn bộ
check 'phạm vi đã chọn: build_from(danh sách) cho cùng kết quả với build(model)',
      S.build_from([quad]) == S.build(Sketchup::FakeModel.new([quad]))

# 5c. Đối tượng đang ẩn hoặc nằm trên tag tắt không có trong sơ đồ (cả khung 3D lẫn cây), để khớp những gì đang thấy trong SketchUp
def tri(id_offset = 0)
  Sketchup::Face.new([P.new(0, 0, id_offset), P.new(1, 0, id_offset), P.new(0, 1, id_offset)], [[1, 2, 3]])
end

visible_group = Sketchup::Group.new(20, 'Hiện', [tri])
hidden_group = Sketchup::Group.new(21, 'Ẩn', [tri(1)])
hidden_group.hidden = true
off_group = Sketchup::Group.new(22, 'Tag tắt', [tri(2)])
off_group.layer = Sketchup::Layer.new(false)
on_group = Sketchup::Group.new(23, 'Tag bật', [tri(3)])
on_group.layer = Sketchup::Layer.new(true)
folder_group = Sketchup::Group.new(24, 'Thư mục ẩn', [tri(4)])
folder_group.layer = Sketchup::Layer.new(true, Sketchup::LayerFolder.new(true, Sketchup::LayerFolder.new(false)))
folder_ok = Sketchup::Group.new(25, 'Thư mục hiện', [tri(5)])
folder_ok.layer = Sketchup::Layer.new(true, Sketchup::LayerFolder.new(true))
all = [visible_group, hidden_group, off_group, on_group, folder_group, folder_ok]
shown = S.build_from(all)['parts'].map { |part| part['name'] }.sort
check 'ẩn: khung 3D chỉ có đối tượng hiện (tag bật, thư mục hiện vẫn có)', shown == ['Hiện', 'Tag bật', 'Thư mục hiện'].sort
tree_names = VGD::Diagram::ModelIO.read_entities(all).map { |node| node['name'] }.sort
check 'ẩn: cây cũng chỉ có đối tượng hiện, khớp khung 3D', tree_names == shown

inner_hidden = Sketchup::Group.new(31, 'Con ẩn', [tri(6)])
inner_hidden.hidden = true
inner_ok = Sketchup::Group.new(32, 'Con hiện', [tri(7)])
parent_group = Sketchup::Group.new(30, 'Cha', [inner_hidden, inner_ok])
check 'ẩn: con ẩn trong group hiện bị bỏ, con hiện còn', S.build_from([parent_group])['parts'].map { |part| part['name'] } == ['Con hiện']
check 'ẩn: cây của group cha chỉ còn con hiện',
      VGD::Diagram::ModelIO.read_entities([parent_group]).first['children'].map { |node| node['name'] } == ['Con hiện']

hidden_face = tri(8)
hidden_face.hidden = true
off_face = tri(9)
off_face.layer = Sketchup::Layer.new(false)
mixed = Sketchup::Group.new(33, 'Có mặt ẩn', [tri(10), hidden_face, off_face])
check 'ẩn: mặt ẩn và mặt trên tag tắt không vào khung 3D (còn 1 tam giác)', S.build_from([mixed])['triangles'] == 1

# 5d. Độ chính xác: chi tiết nhỏ (ống, bo cong) không bị làm tròn về mm nguyên
tiny = Sketchup::Face.new([P.new(0.1, 0.0, 0.0), P.new(0.1, 0.25, 0.0), P.new(0.1, 0.0, 0.25)], [[1, 2, 3]])
tiny_positions = S.build_from([tiny])['parts'][0]['positions']
check 'chi tiết nhỏ: 0,1 inch là 2,54 mm (trước đây bị làm tròn thành 3), 0,25 inch là 6,35 mm', tiny_positions[0] == 2.54 && tiny_positions[4] == 6.35, tiny_positions.inspect

# 5e. Mặt cong làm mượt (ống, bo góc): có pháp tuyến từng đỉnh để vẽ nhẵn; mặt phẳng thì không gửi pháp tuyến
curved = Sketchup::Face.new(square, [[1, 2, 3, 4]])
curved.edges = [Sketchup::Edge.new(true, false), Sketchup::Edge.new]
curved.point_normals = [[0.0, 0.0, 1.0], [0.6, 0.0, 0.8], [0.6, 0.6, 0.529], [0.0, 0.6, 0.8]]
curved_part = S.build_from([curved])['parts'][0]
check 'mặt cong: xin SketchUp pháp tuyến (cờ 4) và gửi đủ pháp tuyến cho từng đỉnh', (curved.flags_used & 4) == 4 && curved_part['normals'].size == curved_part['positions'].size
check 'mặt cong: pháp tuyến đã chuẩn hóa độ dài 1', curved_part['normals'].each_slice(3).all? { |v| (Math.sqrt(v.sum { |c| c * c }) - 1).abs < 0.01 }
check 'mặt phẳng: không xin pháp tuyến và không gửi (JSON gọn)', quad.flags_used == 0 && S.build_from([quad])['parts'][0]['normals'].nil?
soft_face = Sketchup::Face.new(square, [[1, 2, 3, 4]])
soft_face.edges = [Sketchup::Edge.new(false, true)]
soft_face.point_normals = Array.new(4) { [0.0, 0.0, 1.0] }
check 'cạnh làm mềm (soft) cũng tính là mặt cong', !S.build_from([soft_face])['parts'][0]['normals'].nil?
mixed_part = Sketchup::Group.new(40, 'Ống có tay', [curved, Sketchup::Face.new(square, [[1, 2, 3, 4]])])
mixed_normals = S.build_from([mixed_part])['parts'][0]
check 'mảnh có cả mặt cong và mặt phẳng: pháp tuyến đủ cho mọi đỉnh (mặt phẳng dùng pháp tuyến của mặt)', mixed_normals['normals'].size == mixed_normals['positions'].size && mixed_normals['normals'][-3, 3] == [0.0, 0.0, 1.0]

# 5f. Màu của SketchUp: bảng vật liệu + chỉ số vật liệu từng tam giác; mặt không vật liệu lấy theo bản chứa nó
red = Sketchup::Material.new(Sketchup::Color.new(200, 30, 30), 1.0, nil, 'Gỗ đỏ')
glass = Sketchup::Material.new(Sketchup::Color.new(120, 160, 200), 0.4)
painted = Sketchup::Face.new(square, [[1, 2, 3, 4]])
painted.material = red
plain = Sketchup::Face.new(square, [[1, 2, 3, 4]])
colored = S.build_from([Sketchup::Group.new(41, 'Hai mặt', [painted, plain])])
check 'màu: bảng vật liệu có đúng một mục đỏ, không trùng khi dùng lại', colored['materials'].size == 1 && colored['materials'][0]['color'] == [200, 30, 30] && colored['materials'][0]['alpha'] == 1.0
check 'màu: vật liệu gửi kèm tên hiển thị (để chỉnh vật liệu theo tên)', colored['materials'][0]['name'] == 'Gỗ đỏ'
check 'màu: mỗi tam giác có chỉ số vật liệu (hai tam giác đỏ, hai tam giác chưa tô là -1)', colored['parts'][0]['mats'] == [0, 0, -1, -1], colored['parts'][0]['mats'].inspect
inherit_group = Sketchup::Group.new(42, 'Bản đã tô', [plain])
inherit_group.material = glass
inherited = S.build_from([inherit_group])
check 'màu: mặt không vật liệu lấy vật liệu của bản chứa (kính, trong suốt 0,4)', inherited['materials'][0]['alpha'] == 0.4 && inherited['parts'][0]['mats'] == [0, 0]
nested_inherit = Sketchup::Group.new(43, 'Cha tô đỏ', [Sketchup::Group.new(44, 'Con', [plain])])
nested_inherit.material = red
check 'màu: bản con không tô thì lấy vật liệu của bản cha', S.build_from([nested_inherit])['parts'][0]['mats'] == [0, 0]
back_only = Sketchup::Face.new(square, [[1, 2, 3, 4]])
back_only.back_material = glass
check 'màu: mặt chỉ tô mặt sau thì dùng vật liệu mặt sau', S.build_from([back_only])['parts'][0]['mats'] == [0, 0]
check 'màu: không có vật liệu nào thì không gửi mats và materials rỗng', S.build_from([plain])['parts'][0]['mats'].nil? && S.build_from([plain])['materials'].empty?
check 'màu: mats dài đúng bằng số tam giác của mảnh', colored['parts'][0]['mats'].size == colored['triangles']

# 5g. Texture: data URL và tọa độ UV; texture quá lớn bị bỏ, dùng màu
wood = Sketchup::Material.new(Sketchup::Color.new(150, 110, 70), 1.0, Sketchup::Texture.new('JPEGDATA'))
tex_face = Sketchup::Face.new(square, [[1, 2, 3, 4]])
tex_face.material = wood
tex_face.point_uvs = [[0.0, 0.0, 1.0], [2.0, 0.0, 2.0], [2.0, 2.0, 2.0], [0.0, 1.0, 1.0]]
textured = S.build_from([tex_face])
check 'texture: gửi data URL JPEG chứa đúng dữ liệu ảnh', textured['materials'][0]['texture'] == 'data:image/jpeg;base64,' + ['JPEGDATA'].pack('m0'), textured['materials'][0]['texture'].inspect
tex_part = textured['parts'][0]
check 'texture: xin UV mặt trước (cờ 1), mỗi đỉnh có đủ hai số u v', (tex_face.flags_used & 1) == 1 && tex_part['uvs'].size == tex_part['positions'].size / 3 * 2
check 'texture: UV chia cho q (2.0/2.0 = 1, 0.0/1.0 = 0)', tex_part['uvs'][2, 2] == [1.0, 0.0], tex_part['uvs'].inspect
huge = Sketchup::Material.new(Sketchup::Color.new(10, 20, 30), 1.0, Sketchup::Texture.new('x' * 1_600_000))
huge_face = Sketchup::Face.new(square, [[1, 2, 3, 4]])
huge_face.material = huge
huge_scene = S.build_from([huge_face])
check 'texture quá lớn: bỏ texture, giữ màu của vật liệu, không gửi uvs', huge_scene['materials'][0]['texture'].nil? && huge_scene['materials'][0]['color'] == [10, 20, 30] && huge_scene['parts'][0]['uvs'].nil?
check 'texture: không để lại file tạm', Dir.glob(File.join(Dir.tmpdir, 'vgd_diagram_texture_*')).empty?
broken = Sketchup::Material.new(Sketchup::Color.new(1, 2, 3), 1.0, Object.new)
broken_face = Sketchup::Face.new(square, [[1, 2, 3, 4]])
broken_face.material = broken
check 'texture lỗi khi ghi file: không làm hỏng việc lấy hình học, dùng màu', S.build_from([broken_face])['materials'][0]['texture'].nil?

# 5d. Tên tag của từng mảnh (Diagram ẩn / hiện theo tag trong khung 3D): tag của chính nó và của mọi bản cha
def tagged_group(id, name, tag, entities)
  group = Sketchup::Group.new(id, name, entities)
  if tag
    group.layer = Sketchup::Layer.new(true)
    group.layer.name = tag
  end
  group
end
inner = tagged_group(31, 'Con', 'Tường', [tri(6)])
outer = tagged_group(30, 'Cha', 'Khung', [tri(7), inner])
plain = Sketchup::Group.new(32, 'Không tag', [tri(8)])
tags_scene = S.build_from([outer, plain])
by_name = tags_scene['parts'].each_with_object({}) { |part, h| h[part['name']] = part }
check 'tag: mảnh có tag của chính nó', by_name['Cha']['tags'] == ['Khung'], by_name['Cha']['tags'].inspect
check 'tag: mảnh con có tag của bản cha trước, rồi tag của chính nó', by_name['Con']['tags'] == ['Khung', 'Tường'], by_name['Con']['tags'].inspect
check 'tag: mảnh không có tag thì danh sách rỗng', by_name['Không tag']['tags'] == [], by_name['Không tag']['tags'].inspect
same = tagged_group(34, 'Lặp', 'Khung', [tagged_group(35, 'Lặp con', 'Khung', [tri(9)])])
check 'tag: tag lặp ở cha và con chỉ ghi một lần', S.build_from([same])['parts'].find { |p| p['name'] == 'Lặp con' }['tags'] == ['Khung']

# 6. Mô hình rỗng
empty = S.build(Sketchup::FakeModel.new([]))
check 'mô hình rỗng: không có mảnh nào', empty['parts'].empty? && empty['triangles'] == 0

puts
puts $fail.empty? ? "TẤT CẢ ĐẠT (#{$pass})" : "CÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
