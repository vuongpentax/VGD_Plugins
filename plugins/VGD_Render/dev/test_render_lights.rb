# encoding: UTF-8
# Đèn của chế độ Render (core/render_lights.rb + ModelExport + Dialog, từ 0.20.0-beta.14): làm sạch (bộ dữ liệu chung
# với test JS), đặt đèn (vị trí, hướng, định nghĩa dùng lại), đọc / sửa / xóa trong một thao tác, xuất node đèn,
# callback của giao diện. Chạy từ plugins/VGD_Render: ruby dev/test_render_lights.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'render_sample_model'
require 'dialog'

module UI
  def self.start_timer(_seconds, _repeat, &_block)
    1
  end

  def self.stop_timer(_id); end
end

$pass = 0
$fail = []
def check(name, ok)
  if ok
    $pass += 1
    puts "OK   #{name}"
  else
    $fail << name
    puts "FAIL #{name}"
  end
end

def near(a, b, eps = 1e-6)
  a.zip(b).all? { |x, y| (x - y).abs < eps }
end

class FakeDialog
  attr_reader :sent

  def initialize
    @sent = []
  end

  def visible?; true; end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

RL = VGD::Render::RenderLights

# --- Bộ dữ liệu chung với test JS
shared = JSON.parse(File.read(File.join(__dir__, 'render_lights_cases.json')))
shared['cases'].each_with_index do |c, i|
  check "bộ chung ##{i}: làm sạch khớp kết quả của JS", RL.clean(c['input'], c['type']) == c['expected']
end
check 'giới hạn khớp JS (đọc từ anim/render_lights.js)', begin
  js = File.read(File.expand_path('../runtime/vgd_render/anim/render_lights.js', __dir__))
  ranges = RL::COMMON.merge(RL::FIELDS['spot']).merge(RL::FIELDS['rect']).merge(RL::FIELDS['strip'])
  ranges.all? { |key, range| js.include?("#{key}: [#{range.join(', ')}]") } &&
    RL::POWER.all? { |type, power| js.include?("#{type}: #{power}") }
end
check 'loại lạ: về đèn điểm', RL.defaults('x')['type'] == 'point'
check 'đèn dải (0.20.0-beta.29): cùng thứ tự loại với JS', RL::TYPES == %w[point spot rect strip] &&
  File.read(File.expand_path('../runtime/vgd_render/anim/render_lights.js', __dir__)).include?("TYPES = ['point', 'spot', 'rect', 'strip']")

# --- Đặt đèn
model = SampleModel.build(chairs: 1)
before = model.entities.to_a.size
light = RL.place(model, 'spot', [1.0, 2.5, -0.5], [0, -2, 0]) # bấm lên trần (pháp tuyến hướng xuống)
check 'đặt: một thao tác có tên, đã chốt', model.operations == [[:start, 'VGD Render: thêm đèn'], [:commit]]
check 'đặt: thêm một bản đặt ở cấp ngoài cùng', model.entities.to_a.size == before + 1 && model.entities.to_a.last.equal?(light)
m = light.transformation.to_a
origin = m[12, 3].map { |v| v * 0.0254 }
check 'đặt: gốc = điểm bấm + pháp tuyến x 2 cm, đổi về trục SketchUp (x, -z, y)', near(origin, [1.0, 0.5, 2.48])
check 'đặt: trục -Z của bản đặt theo pháp tuyến (xuống)', near(m[8, 3].map(&:-@), [0, 0, -1])
check 'đặt: trục vuông góc, không lật (định thức +1)', begin
  x, y, z = Geom::Vector3d.new(*m[0, 3]), Geom::Vector3d.new(*m[4, 3]), Geom::Vector3d.new(*m[8, 3])
  (x.cross(y).dot(z) - 1).abs < 1e-6
end
check 'đặt: định nghĩa đèn rọi có loại và hình đánh dấu', RL.type_of(light) == 'spot' &&
                                                         light.definition.name == 'VGD Đèn rọi' && light.definition.entities.to_a.size == 5
check 'đặt: chưa sửa thì đọc mặc định', RL.settings(light) == RL.defaults('spot')
again = RL.place(model, 'spot', [0, 0, 0], [1, 0, 0])
check 'đặt lần hai: dùng lại định nghĩa', again.definition.equal?(light.definition)
wall = RL.place(model, 'rect', [0, 1, 0], [0, 0, 1]) # tường có pháp tuyến +Z khung render = -Y SketchUp
check 'đặt lên tường: trục -Z theo pháp tuyến đổi về SketchUp', near(wall.transformation.to_a[8, 3].map(&:-@), [0, -1, 0])
strip = RL.place(model, 'strip', [2.0, 2.5, 0], [0, -1, 0])
check 'đèn dải: đặt sát mặt (1 cm), chiếu theo pháp tuyến, định nghĩa riêng có tên và hình đánh dấu dài',
      RL.type_of(strip) == 'strip' && strip.definition.name == 'VGD Đèn dải' && strip.definition.entities.to_a.size >= 2 &&
      near(strip.transformation.to_a[12, 3].map { |v| v * 0.0254 }, [2.0, 0, 2.49]) && near(strip.transformation.to_a[8, 3].map(&:-@), [0, 0, -1]) &&
      RL.settings(strip) == RL.defaults('strip') && RL.defaults('strip') == { 'type' => 'strip', 'on' => true, 'power' => 1000, 'temperature' => 4000, 'length' => 1 }
point = RL.place(model, 'point', [0, 0, 0], [0, 1, 0])
check 'đèn điểm: cách mặt 25 cm', near(point.transformation.to_a[12, 3].map { |v| v * 0.0254 }, [0, 0, 0.25])
[['loại lạ', ['x', [0, 0, 0], [0, 1, 0]]], ['điểm thiếu', ['point', [0, 0], [0, 1, 0]]], ['pháp tuyến 0', ['point', [0, 0, 0], [0, 0, 0]]],
 ['số lạ', ['point', [0, 0, Float::NAN], [0, 1, 0]]]].each do |name, args|
  model.operations.clear
  bad = begin; RL.place(model, *args); false; rescue ArgumentError; true; end
  check "đặt: #{name} thì báo, không mở thao tác", bad && model.operations.empty?
end

# --- Sửa, đọc, xóa
model.operations.clear
data = RL.write(model, light.persistent_id, 'type' => 'rect', 'on' => false, 'power' => 99999, 'angle' => 3, 'softness' => 0.33, 'width' => 4)
check 'sửa: làm sạch theo loại của định nghĩa (không theo dữ liệu)', data == RL.defaults('spot').merge('on' => false, 'power' => 20000, 'angle' => 5, 'softness' => 0.35)
check 'sửa: một thao tác có tên', model.operations == [[:start, 'VGD Render: sửa đèn'], [:commit]]
check 'sửa: JSON ở bản đặt, đọc lại như đã ghi', JSON.parse(light.get_attribute('VGD_RenderLight', 'light'))['power'] == 20000 && RL.settings(light) == data
RL.write(model, light.persistent_id, RL.defaults('spot'))
check 'sửa bằng mặc định: xóa thuộc tính', light.get_attribute('VGD_RenderLight', 'light').nil?
light.set_attribute('VGD_RenderLight', 'light', '{hỏng')
check 'JSON hỏng: đọc mặc định', RL.settings(light) == RL.defaults('spot')
light.delete_attribute('VGD_RenderLight', 'light')
chair = model.entities.to_a.find { |e| e.is_a?(Sketchup::ComponentInstance) && !RL.type_of(e) }
check 'bản đặt thường: không phải đèn', RL.settings(chair).nil? && RL.type_of(model.entities.to_a.first).nil?
[['không có', 123], ['không phải số', 'abc'], ['không phải đèn', chair.persistent_id]].each do |name, pid|
  model.operations.clear
  bad = begin; RL.write(model, pid, {}); false; rescue ArgumentError => e; e.message.include?('Không thấy đèn'); end
  check "sửa: pid #{name} thì báo, không mở thao tác", bad && model.operations.empty?
end
broken = RL.place(model, 'point', [0, 0, 0], [0, 1, 0])
def broken.set_attribute(*_args)
  raise 'khóa'
end
raised = begin; RL.write(model, broken.persistent_id, 'power' => 10); false; rescue RuntimeError; true; end
check 'sửa lỗi: hủy thao tác rồi báo lỗi lên', raised && model.operations.last == [:abort]
model.operations.clear
RL.delete(model, broken.persistent_id)
check 'xóa: một thao tác, bản đặt bị xóa', model.operations == [[:start, 'VGD Render: xóa đèn'], [:commit]] &&
                                          !model.entities.to_a.include?(broken)
gone = begin; RL.delete(model, broken.persistent_id); false; rescue ArgumentError; true; end
check 'xóa lần hai: báo không thấy', gone

# --- Xuất: node đèn có extras, không xuất hình đánh dấu
RL.write(model, light.persistent_id, 'power' => 1200)
data, stats, = VGD::Render::ModelExport.build(model)
glb = VGD::Render::GlbWriter.build(**data)
json_len = glb[12, 4].unpack1('V')
gltf = JSON.parse(glb[20, json_len])
nodes = gltf['nodes'].select { |n| n['extras'] && n['extras']['light'] }
check 'xuất: mỗi đèn một node có extras.light và pid', nodes.size == 5 && stats['lights'] == 5 &&
                                                   nodes.map { |n| n['extras']['pid'] }.sort == [light, again, wall, strip, point].map(&:persistent_id).sort
spot = nodes.find { |n| n['extras']['pid'] == light.persistent_id }
check 'xuất: thiết lập đã làm sạch', spot['extras']['light'] == RL.settings(light) && spot['extras']['light']['power'] == 1200
check 'xuất: node đèn không có hình, không con', nodes.all? { |n| n['mesh'].nil? && (n['children'] || []).empty? }
check 'xuất: hình đánh dấu không thành mesh', (gltf['meshes'] || []).none? { |mesh| mesh['name'].to_s.start_with?('VGD Đèn') }
check 'xuất: đèn không tính vào số bản đặt', stats['instances'] == SampleModel.glb(SampleModel.build(chairs: 1))[1]['instances']

# --- Dialog
module Sketchup
  def self.active_model
    $model
  end
end
$model = model
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.render_mode(true)
D.send_render_model(true)
dlg.sent.clear
count = model.entities.to_a.size
D.add_render_light('type' => 'point', 'point' => [0, 1, 0], 'normal' => [0, 1, 0])
out = dlg.calls('onRenderLightResult')
added = model.entities.to_a.last
check 'thêm từ giao diện: đặt đèn, báo pid, gửi lại model', model.entities.to_a.size == count + 1 && out == [{ 'pid' => added.persistent_id }] &&
                                                         dlg.sent.any? { |line| line.start_with?('onRenderBegin') } && !D.busy?
dlg.sent.clear
D.add_render_light('type' => 'lạ', 'point' => [0, 1, 0], 'normal' => [0, 1, 0])
out = dlg.calls('onRenderLightResult')
check 'thêm lỗi: báo lỗi, không thêm', out.size == 1 && out[0]['error'].include?('Không thêm được đèn') && model.entities.to_a.size == count + 1 && !D.busy?
dlg.sent.clear
D.save_render_light('pid' => added.persistent_id, 'settings' => { 'power' => 2000, 'temperature' => 2700 }, 'seq' => 3)
out = dlg.calls('onRenderLightSaved')
check 'lưu từ giao diện: ghi bản đặt, trả thiết lập và seq', out.size == 1 && out[0]['seq'] == 3 && out[0]['pid'] == added.persistent_id &&
                                                        out[0]['settings']['temperature'] == 2700 && RL.settings(added)['power'] == 2000
dlg.sent.clear
D.save_render_light('pid' => 1, 'settings' => {}, 'seq' => 4)
out = dlg.calls('onRenderLightSaved')
check 'lưu lỗi: báo lỗi kèm pid và seq', out.size == 1 && out[0]['error'].include?('Không lưu được đèn') && out[0]['seq'] == 4 && out[0]['pid'] == 1
dlg.sent.clear
D.delete_render_light('pid' => added.persistent_id)
check 'xóa từ giao diện: xóa, báo, gửi lại model', !model.entities.to_a.include?(added) && dlg.calls('onRenderLightResult') == [{}] &&
                                                  dlg.sent.any? { |line| line.start_with?('onRenderBegin') }
dlg.sent.clear
D.delete_render_light('pid' => added.persistent_id)
out = dlg.calls('onRenderLightResult')
check 'xóa lỗi: báo lỗi', out.size == 1 && out[0]['error'].include?('Không xóa được đèn')

puts
puts "#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
