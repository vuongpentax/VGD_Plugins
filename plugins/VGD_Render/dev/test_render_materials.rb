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

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
