# encoding: UTF-8
# Thiết lập vật liệu của chế độ Render (core/render_materials.rb + Dialog + GLB): khóa vật liệu, làm sạch (bộ dữ liệu
# chung với test JS), đọc / ghi model trong một thao tác, gửi danh sách, lưu từ giao diện, hoàn tác thì gửi lại, khóa
# vật liệu trong extras của GLB. Chạy từ plugins/VGD_Render: ruby dev/test_render_materials.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'render_sample_model'
require 'dialog'

module UI
  @timers = []
  class << self
    attr_reader :timers
  end

  def self.start_timer(_seconds, _repeat, &block)
    @timers << block
    @timers.size
  end

  def self.stop_timer(_id); end

  def self.run_timers
    pending = @timers.dup
    @timers.clear
    pending.each(&:call)
  end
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

RM = VGD::Render::RenderMaterials

# --- Bộ dữ liệu chung với test JS
shared = JSON.parse(File.read(File.join(__dir__, 'render_material_cases.json')))
shared['cases'].each_with_index do |c, i|
  check "bộ chung ##{i}: làm sạch khớp kết quả của JS", RM.clean(c['input']) == c['expected']
end
check 'bộ chung: bảng thiết lập bỏ khóa sai và mẫu sai', RM.clean_map(shared['map']['input']) == shared['map']['expected']

# --- Khóa vật liệu
wood = Sketchup::Material.new('Gỗ sồi', [150, 105, 70], pid: 4242)
old = Sketchup::Material.new('Gỗ sồi', [150, 105, 70], pid: 0)
check 'khóa: theo persistent_id', RM.key(wood) == 'p4242'
check 'khóa: thiếu persistent_id thì theo tên, chỉ còn ký tự hợp lệ', RM.key(old).match?(RM::KEY_PATTERN) && RM.key(old).start_with?('n:G')
check 'khóa theo tên: hai tên khác nhau ra hai khóa khác nhau',
      RM.key(old) != RM.key(Sketchup::Material.new('Gỗ sôi', [1, 1, 1], pid: 0))

# --- Đọc / ghi model
model = SampleModel.build(chairs: 2)
model.materials << wood << Sketchup::Material.new('Ánh kim', [200, 200, 210], pid: 77)
check 'model chưa lưu: bảng rỗng', RM.read(model) == {}
map = RM.write(model, 'p4242', 'template' => 'metal', 'roughness' => 0.2, 'rác' => 1)
check 'ghi: làm sạch, chỉ giữ thông số của mẫu', map == { 'p4242' => { 'template' => 'metal', 'color' => nil, 'roughness' => 0.2, 'metalness' => 1.0 } }
check 'ghi: một thao tác có tên, đã chốt', model.operations == [[:start, 'VGD Render: vật liệu'], [:commit]]
check 'ghi: chuỗi JSON ở mục VGD_Render, khóa render_materials', JSON.parse(model.get_attribute('VGD_Render', 'render_materials')).key?('p4242')
RM.write(model, 'p77', 'template' => 'glass')
check 'ghi vật liệu thứ hai: giữ thiết lập vật liệu đầu', RM.read(model).keys.sort == %w[p4242 p77]
model.operations.clear
RM.write(model, 'p4242', nil)
check 'bỏ thiết lập (Đặt lại): chỉ bỏ vật liệu đó', RM.read(model).keys == ['p77'] && model.operations.size == 2
RM.write(model, 'p77', nil)
check 'bỏ hết: xóa thuộc tính', model.get_attribute('VGD_Render', 'render_materials').nil?
bad_key = begin
  RM.write(model, 'có dấu', 'template' => 'metal')
  false
rescue ArgumentError
  true
end
bad_settings = begin
  RM.write(model, 'p1', 'template' => 'x')
  false
rescue ArgumentError
  true
end
check 'ghi: khóa sai hoặc mẫu sai bị từ chối, không mở thao tác', bad_key && bad_settings && model.operations.size == 4
model.set_attribute('VGD_Render', 'render_materials', '{hỏng')
check 'JSON hỏng trong model: đọc rỗng', RM.read(model) == {}
model.delete_attribute('VGD_Render', 'render_materials')

broken = SampleModel.build(chairs: 1)
def broken.set_attribute(*_args)
  raise 'không ghi được'
end
raised = begin
  RM.write(broken, 'p1', 'template' => 'metal')
  false
rescue RuntimeError
  true
end
check 'ghi lỗi: hủy thao tác rồi báo lỗi lên', raised && broken.operations.last == [:abort]

# --- payload
payload = RM.payload(model)
names = payload['materials'].map { |m| m['name'] }
check 'danh sách vật liệu: đủ vật liệu của model (giao diện tự xếp theo tên)', names.sort == ['Gỗ sồi', 'Ánh kim'].sort
gm = payload['materials'].find { |m| m['key'] == 'p4242' }
check 'mục vật liệu: màu hex và không ảnh', gm['color'] == '#966946' && gm['alpha'] == 1.0 && gm['texture'] == false

# --- GLB: khóa vật liệu nằm trong extras
data, = VGD::Render::ModelExport.build(model)
check 'xuất model: mỗi vật liệu mang khóa', data[:materials].all? { |m| m['key'].to_s.match?(RM::KEY_PATTERN) }
glb = VGD::Render::GlbWriter.build(**data)
json_len = glb[12, 4].unpack1('V')
gltf = JSON.parse(glb[20, json_len])
check 'GLB: extras.vgd của vật liệu = khóa', gltf['materials'].all? { |m| m['extras'] && m['extras']['vgd'].start_with?('p') }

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
check 'gửi đủ model: kèm danh sách vật liệu', dlg.calls('onRenderMaterials').size == 1
dlg.sent.clear
D.send_render_model(false)
check 'gửi phần đổi: cũng gửi lại danh sách vật liệu (vật liệu mới / đổi tên)', dlg.calls('onRenderMaterials').size == 1

dlg.sent.clear
D.save_render_material('key' => 'p4242', 'settings' => { 'template' => 'fabric' }, 'seq' => 3)
out = dlg.calls('onRenderMaterials')
check 'lưu từ giao diện: ghi model, gửi lại bảng kèm seq', out.size == 1 && out[0]['seq'] == 3 &&
                                                          out[0]['settings']['p4242']['template'] == 'fabric' && !out[0]['error']
check 'lưu xong: hết bận', !D.busy?
tracker = D.instance_variable_get(:@tracker)
check 'lưu thiết lập: không đánh dấu hình hay vật liệu SketchUp đổi', !tracker.changes.any?

dlg.sent.clear
D.save_render_material('key' => 'p4242', 'settings' => { 'template' => 'nope' }, 'seq' => 4)
out = dlg.calls('onRenderMaterials')
check 'lưu sai: gửi lại bản trong model kèm lỗi và seq', out.size == 1 && out[0]['error'].include?('không hợp lệ') &&
                                                        out[0]['seq'] == 4 && out[0]['settings']['p4242']['template'] == 'fabric' && !D.busy?

watcher = model.observers.find { |o| o.is_a?(VGD::Render::LiveSync::UndoWatcher) }
check 'theo dõi hoàn tác: gắn observer vào model', watcher
dlg.sent.clear
UI.timers.clear
watcher.onTransactionUndo(model)
watcher.onTransactionRedo(model)
check 'hoàn tác / làm lại liền nhau: hẹn giờ một lần', UI.timers.size == 1
model.delete_attribute('VGD_Render', 'render_materials') # giả lập SketchUp hoàn tác lần lưu
UI.run_timers
out = dlg.calls('onRenderMaterials')
check 'hết giờ hẹn: gửi lại bảng theo model (đã hoàn tác)', out.size == 1 && out[0]['settings'] == {}

D.render_mode(false)
dlg.sent.clear
watcher.onTransactionUndo(model)
UI.run_timers
check 'tắt chế độ Render: hoàn tác không gửi', dlg.calls('onRenderMaterials').empty?
D.stop_live
check 'dừng theo dõi: gỡ observer hoàn tác', model.observers.none? { |o| o.is_a?(VGD::Render::LiveSync::UndoWatcher) }

# --- Ảnh PBR lưu trong model (0.20.0-beta.8)
PNG = 'data:image/png;base64,iVBORw0KGgo='
JPG = 'data:image/jpeg;base64,/9j/4AAQ'
im = SampleModel.build(chairs: 1)
mats = { 'template' => 'generic', 'maps' => { 'color' => 'ia1', 'normal' => 'ia2' }, 'normalDx' => true, 'uvScale' => 2 }
RM.write(im, 'p1', mats, 'ia1' => JPG, 'ia2' => PNG, 'iunused' => PNG)
check 'ghi kèm ảnh: lưu ảnh đang dùng, mỗi ảnh một thuộc tính, bỏ ảnh không dùng',
      im.get_attribute(RM::IMAGE_DICT, 'ia1') == JPG && im.get_attribute(RM::IMAGE_DICT, 'ia2') == PNG &&
      im.get_attribute(RM::IMAGE_DICT, 'iunused').nil? && im.operations.size == 2
check 'ghi kèm ảnh: thiết lập giữ maps, cờ DirectX, thông số chung', RM.read(im)['p1'].values_at('maps', 'normalDx', 'uvScale') ==
                                                                   [{ 'color' => 'ia1', 'normal' => 'ia2' }, true, 2.0]
pl = RM.payload(im)
check 'danh sách gửi giao diện: id ảnh đã có trong model, không kèm dữ liệu ảnh', pl['images'].sort == %w[ia1 ia2] && !pl.to_json.include?('base64')
check 'images(): đọc dữ liệu ảnh theo id, bỏ id sai', RM.images(im, ['ia1', 'bad id', 'izz']) == { 'ia1' => JPG }
RM.write(im, 'p2', { 'template' => 'metal', 'maps' => { 'roughness' => 'ia1' } })
check 'vật liệu thứ hai dùng lại ảnh đã lưu: không cần gửi lại ảnh', RM.read(im)['p2']['maps'] == { 'roughness' => 'ia1' }
RM.write(im, 'p1', { 'template' => 'generic' })
check 'bỏ ảnh khỏi vật liệu: xóa ảnh không còn ai dùng, giữ ảnh vật liệu khác đang dùng',
      im.get_attribute(RM::IMAGE_DICT, 'ia2').nil? && im.get_attribute(RM::IMAGE_DICT, 'ia1') == JPG
n_ops = im.operations.size
missing = begin
  RM.write(im, 'p3', { 'template' => 'generic', 'maps' => { 'color' => 'inew' } })
  false
rescue ArgumentError => e
  e.message.include?('Thiếu 1 ảnh')
end
check 'thiếu ảnh (chưa gửi, chưa có trong model): báo lỗi, không mở thao tác', missing && im.operations.size == n_ops
bad = %w[data:text/html;base64,PGI+ data:image/gif;base64,R0lG].all? do |url|
  RM.write(im, 'p3', { 'template' => 'generic', 'maps' => { 'color' => 'inew' } }, 'inew' => url)
  false
rescue ArgumentError => e
  e.message.include?('Ảnh không hợp lệ')
end
check 'ảnh không phải PNG / JPEG base64: từ chối', bad && im.operations.size == n_ops
big = begin
  RM.write(im, 'p3', { 'template' => 'generic', 'maps' => { 'color' => 'inew' } },
           'inew' => 'data:image/png;base64,' + 'A' * RM::IMAGE_MAX_BYTES)
  false
rescue ArgumentError
  true
end
check 'ảnh quá 16 MB: từ chối', big

D.instance_variable_set(:@dlg, dlg)
$model = im
D.render_mode(true)
dlg.sent.clear
D.receive_image_part('id' => 'ib1', 'data' => 'data:image/png;base64,', 'done' => false)
D.receive_image_part('id' => 'ib1', 'data' => 'iVBORw0KGgo=', 'done' => true)
D.receive_image_part('id' => 'ib2', 'data' => 'data:image/png;base64,AAAA', 'done' => false)
D.save_render_material('key' => 'p5', 'settings' => { 'template' => 'generic', 'maps' => { 'color' => 'ib1' } }, 'seq' => 9)
out = dlg.calls('onRenderMaterials')
check 'giao diện gửi ảnh từng đoạn rồi lưu: ghép đủ, ghi vào model, báo id ảnh', out.size == 1 && !out[0]['error'] &&
                                                                                im.get_attribute(RM::IMAGE_DICT, 'ib1') == PNG && out[0]['images'].include?('ib1')
check 'ảnh gửi dở (chưa xong) không được ghi', im.get_attribute(RM::IMAGE_DICT, 'ib2').nil? && D.instance_variable_get(:@image_uploads).nil?
D.receive_image_part('id' => 'bad id', 'data' => 'x', 'done' => true)
check 'mảnh ảnh id sai: bỏ qua', D.instance_variable_get(:@image_uploads).to_h.empty?
dlg.sent.clear
long = 'data:image/jpeg;base64,' + 'A' * (VGD::Render::Dialog::RENDER_CHUNK + 10)
im.set_attribute(RM::IMAGE_DICT, 'ic1', long)
D.send_images(%w[ic1 ib1 izz])
parts = dlg.calls('onRenderImage')
check 'gửi ảnh cho giao diện: từng đoạn, đoạn cuối done, ghép lại đúng; id không có thì bỏ',
      parts.map { |p| p['id'] } == %w[ic1 ic1 ib1] && parts.map { |p| p['done'] } == [false, true, true] &&
      parts[0, 2].map { |p| p['data'] }.join == long && parts[2]['data'] == PNG
D.render_mode(false)

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
