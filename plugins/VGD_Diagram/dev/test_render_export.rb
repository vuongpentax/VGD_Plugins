# encoding: UTF-8
# Xuất model sang GLB (chế độ Render: model_export.rb + glb_writer.rb) bằng SketchUp giả lập.
# Chạy từ plugins/VGD_Diagram: ruby dev/test_render_export.rb
require 'json'
require_relative 'render_sample_model'

$pass = 0
$fail = []
def check(name, condition)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'FAIL'} #{name}"
end

# Đọc lại GLB: trả [json, bin].
def parse_glb(bytes)
  magic, version, length = bytes.unpack('V3')
  json_len, json_type = bytes[12, 8].unpack('V2')
  json = JSON.parse(bytes[20, json_len])
  bin_len, bin_type = bytes[20 + json_len, 8].unpack('V2')
  bin = bytes[28 + json_len, bin_len]
  { magic: magic, version: version, length: length, json_type: json_type, bin_type: bin_type,
    json_len: json_len, bin_len: bin_len, total: bytes.bytesize, gltf: json, bin: bin }
end

def floats(glb, accessor_index)
  acc = glb[:gltf]['accessors'][accessor_index]
  view = glb[:gltf]['bufferViews'][acc['bufferView']]
  width = { 'VEC3' => 3, 'VEC2' => 2, 'SCALAR' => 1 }.fetch(acc['type'])
  glb[:bin][view['byteOffset'], acc['count'] * width * 4].unpack('e*')
end

model = SampleModel.build(chairs: 12)
bytes, stats = SampleModel.glb(model)
glb = parse_glb(bytes)
gltf = glb[:gltf]

# --- Cấu trúc GLB
check 'GLB: magic glTF, phiên bản 2', glb[:magic] == 0x46546C67 && glb[:version] == 2
check 'GLB: độ dài trong header = độ dài file', glb[:length] == glb[:total]
check 'GLB: chunk JSON rồi BIN, mỗi chunk dài bội số 4', glb[:json_type] == 0x4E4F534A && glb[:bin_type] == 0x004E4942 &&
                                                       (glb[:json_len] % 4).zero? && (glb[:bin_len] % 4).zero?
check 'GLB: buffer khai báo đúng độ dài chunk BIN', gltf['buffers'] == [{ 'byteLength' => glb[:bin_len] }]
check 'GLB: mọi bufferView bắt đầu ở bội số 4 và nằm trong BIN',
      gltf['bufferViews'].all? { |v| (v['byteOffset'] % 4).zero? && v['byteOffset'] + v['byteLength'] <= glb[:bin_len] }

# --- Instancing: các bản của cùng định nghĩa dùng chung MỘT mesh
chair_nodes = gltf['nodes'].select { |n| n['name'].start_with?('Ghế ') }
check '12 bản ghế cùng dùng một mesh', chair_nodes.size == 12 && chair_nodes.map { |n| n['mesh'] }.uniq.size == 1
red = gltf['nodes'].find { |n| n['name'] == 'Ghế' && n['matrix'][12] == 200 }
check 'bản ghế tô đỏ ở bản cha ra mesh riêng (mặt không vật liệu lấy màu bản cha)',
      red && red['mesh'] != chair_nodes.first['mesh']
red_prims = gltf['meshes'][red['mesh']]['primitives'].map { |p| gltf['materials'][p['material']]['name'] if p['material'] }
check 'mesh ghế đỏ có primitive vật liệu Đỏ', red_prims.include?('Đỏ')
mirror = gltf['nodes'].find { |n| n['matrix'] && n['matrix'][0] == -1 }
check 'bản lật gương giữ ma trận gương và dùng chung mesh ghế', mirror && mirror['mesh'] == chair_nodes.first['mesh']
check 'nhóm bị ẩn không được xuất', gltf['nodes'].none? { |n| n['name'] == 'Ẩn' } && gltf['meshes'].none? { |m| m['name'] == 'Ẩn' }
check 'thống kê: 16 bản đặt (12 ghế + đỏ + gương + bàn + kính), 5 mesh, 74 tam giác riêng',
      stats['instances'] == 16 && stats['meshes'] == 5 && stats['triangles'] == 74

# --- Đơn vị và trục
root = gltf['nodes'][gltf['scenes'][0]['nodes'][0]]
check 'node gốc đổi inch -> mét và Z lên -> Y lên', root['matrix'] == VGD::Diagram::ModelExport::ROOT_MATRIX
check 'đổi tọa độ camera: SketchUp (x, y, z) inch -> (x, z, -y) mét',
      VGD::Diagram::ModelExport.to_render(Geom::Point3d.new(100, 200, 10)).map { |v| v.round(4) } == [2.54, 0.254, -5.08]

# --- UV có cho mọi mặt; texture chỉ khi có ảnh
prims = gltf['meshes'].flat_map { |m| m['primitives'] }
check 'mọi primitive có POSITION, NORMAL, TEXCOORD_0 và chỉ số', prims.all? { |p| %w[POSITION NORMAL TEXCOORD_0].all? { |k| p['attributes'][k] } && p['indices'] }
pos_acc = gltf['accessors'][prims.first['attributes']['POSITION']]
check 'POSITION có min / max', pos_acc['min'] && pos_acc['max'] && pos_acc['min'].size == 3
floor_prim = gltf['meshes'][root['mesh']]['primitives'].first
floor_uv = floats(glb, floor_prim['attributes']['TEXCOORD_0'])
check 'mặt không texture vẫn có UV chiếu phẳng theo mét (sàn 240 inch = 6,096 m)',
      floor_uv.map(&:abs).max.between?(6.0, 6.2)
uvs_values = floats(glb, floor_prim['attributes']['TEXCOORD_0'])
check 'UV toàn số hữu hạn', uvs_values.all?(&:finite?)
normals = floats(glb, floor_prim['attributes']['NORMAL']).each_slice(3).to_a
check 'pháp tuyến dài 1', normals.all? { |n| (Math.sqrt(n.sum { |v| v * v }) - 1).abs < 1e-4 }
wood = gltf['materials'].find { |m| m['name'] == 'Gỗ' }
check 'vật liệu có texture: baseColorTexture + ảnh PNG trong BIN', wood['pbrMetallicRoughness']['baseColorTexture'] &&
                                                               gltf['images'].first['mimeType'] == 'image/png'
img_view = gltf['bufferViews'][gltf['images'].first['bufferView']]
check 'ảnh trong BIN đúng byte PNG', glb[:bin][img_view['byteOffset'], 8] == "\x89PNG\r\n\x1a\n".b
table_faces = model.entities.find { |e| e.is_a?(Sketchup::Group) && e.definition.name == 'Bàn' }.definition.entities.to_a
check 'mặt có texture: lấy UV của SketchUp (cờ UV mặt trước)', table_faces.all? { |f| f.mesh_calls.last & 1 == 1 }
check 'mặt không texture: không xin UV của SketchUp', model.entities.first.mesh_calls.last & 3 == 0
check 'texture UV: v lật cho glTF (1 - v)', VGD::Diagram::ModelExport.send(:texture_uv, Sketchup::PolygonMesh.new([[10, 20, 0]], nil), 1, false) == [1.0, -1.0]

# --- Màu và trong suốt
stone = gltf['materials'].find { |m| m['name'] == 'Sàn' }
check 'màu sRGB đổi sang tuyến tính (210 -> 0,644)', (stone['pbrMetallicRoughness']['baseColorFactor'][0] - 0.6445).abs < 0.001
glass = gltf['materials'].find { |m| m['name'] == 'Kính' }
check 'vật liệu trong suốt: alphaMode BLEND, alpha 0,35', glass['alphaMode'] == 'BLEND' && glass['pbrMetallicRoughness']['baseColorFactor'][3] == 0.35
check 'mọi vật liệu vẽ hai mặt như SketchUp', gltf['materials'].all? { |m| m['doubleSided'] }

# --- Chỉ số 16 bit / 32 bit
small = VGD::Diagram::GlbWriter.build(meshes: [{ 'name' => 'a', 'primitives' => [{ 'material' => nil, 'positions' => [0, 0, 0, 1, 0, 0, 0, 1, 0], 'normals' => [], 'uvs' => [], 'indices' => [0, 1, 2] }] }],
                                     nodes: [{ 'name' => 'n', 'matrix' => nil, 'mesh' => 0, 'children' => [] }], roots: [0], materials: [])
check 'mesh nhỏ dùng chỉ số 16 bit', parse_glb(small)[:gltf]['accessors'].last['componentType'] == 5123
many = 70_000
big = VGD::Diagram::GlbWriter.build(meshes: [{ 'name' => 'b', 'primitives' => [{ 'material' => nil, 'positions' => [0.0] * (many * 3), 'normals' => [], 'uvs' => [], 'indices' => [0, 1, many - 1] }] }],
                                   nodes: [{ 'name' => 'n', 'matrix' => nil, 'mesh' => 0, 'children' => [] }], roots: [0], materials: [])
check 'mesh trên 65.535 đỉnh dùng chỉ số 32 bit', parse_glb(big)[:gltf]['accessors'].last['componentType'] == 5125

# --- Model rỗng
empty, empty_stats = SampleModel.glb(Sketchup::Model.new)
check 'model rỗng vẫn ra GLB hợp lệ (một node gốc, không mesh)', parse_glb(empty)[:gltf]['nodes'].size == 1 && empty_stats['triangles'].zero?

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
