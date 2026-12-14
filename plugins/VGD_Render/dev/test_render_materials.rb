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

# --- Ghi ngược vào vật liệu SketchUp (0.20.0-beta.9)
require 'zlib'
def png_data(w, h)
  chunk = ->(type, data) { [data.bytesize].pack('N') + type + data + [Zlib.crc32(type + data)].pack('N') }
  raw = ([0] + [200, 100, 50] * w).pack('C*') * h
  png = "\x89PNG\r\n\x1a\n".b + chunk.call('IHDR', [w, h, 8, 2, 0, 0, 0].pack('NNCCCCC')) +
        chunk.call('IDAT', Zlib::Deflate.deflate(raw)) + chunk.call('IEND', '')
  'data:image/png;base64,' + [png].pack('m0')
end
wb = SampleModel.build(chairs: 1)
plain = Sketchup::Material.new('Gạch', [90, 90, 90], pid: 501)
tex = Sketchup::Material.new('Gỗ có ảnh', [90, 90, 90], pid: 502, texture: Sketchup::Texture.new('go.jpg', 'x'))
wb.materials << plain << tex
wide = png_data(8, 4)
RM.write(wb, 'p501', { 'template' => 'generic', 'maps' => { 'color' => 'iw1', 'normal' => 'iw2' }, 'boxSize' => 500, 'uvScale' => 2,
                       'uvRotate' => 30 }, 'iw1' => wide, 'iw2' => PNG)
wb.operations.clear
map, mat, notes = RM.write_back(wb, 'p501')
check 'ghi ảnh màu vào vật liệu không texture: thành texture, cỡ ô = Cỡ ô x Cỡ ảnh = 1000 mm, cao theo tỉ lệ ảnh 2:1',
      mat.equal?(plain) && plain.texture && (plain.texture.width * 25.4 - 1000).abs < 0.01 && (plain.texture.height * 25.4 - 500).abs < 0.01
check 'ghi xong: thiết lập Render bỏ ảnh màu và trải ảnh (nay theo SketchUp), giữ ảnh Normal; ảnh màu xóa khỏi model',
      map['p501'] == { 'template' => 'generic', 'color' => nil, 'roughness' => 0.6, 'metalness' => 0.0, 'specular' => 0.5, 'opacity' => 1.0,
                       'maps' => { 'normal' => 'iw2' } } && wb.get_attribute(RM::IMAGE_DICT, 'iw1').nil? && wb.get_attribute(RM::IMAGE_DICT, 'iw2') == PNG
check 'ghi xong: một thao tác có tên (Ctrl+Z trả cả hai), báo xoay / dời không ghi được',
      wb.operations == [[:start, 'VGD Render: ghi vào vật liệu SketchUp'], [:commit]] && notes.size == 1 && notes[0].include?('xoay')
check 'ghi xong: không để lại file tạm', Dir.glob(File.join(Dir.tmpdir, "vgd_render_writeback_#{Process.pid}_*")).empty?
RM.write(wb, 'p502', { 'template' => 'metal', 'color' => '#336699', 'maps' => { 'color' => 'iw3' }, 'uvScale' => 0.5 }, 'iw3' => wide)
_m, mat, notes = RM.write_back(wb, 'p502')
check 'vật liệu đã có texture: cỡ ô = cỡ texture cũ (1 m) x Cỡ ảnh 0,5; màu đặt thành màu vật liệu; không có lời báo',
      (mat.texture.width * 25.4 - 500).abs < 0.01 && [mat.color.red, mat.color.green, mat.color.blue] == [0x33, 0x66, 0x99] && notes.empty?
RM.write(wb, 'p501', RM.read(wb)['p501'].merge('color' => '#ff0000', 'uvScale' => 3))
RM.write_back(wb, 'p501')
check 'chỉ có màu đặt: đổi màu vật liệu, giữ texture và trải ảnh (không ghi ảnh)',
      [plain.color.red, plain.color.green] == [255, 0] && RM.read(wb)['p501']['uvScale'] == 3.0 && RM.read(wb)['p501']['color'].nil?
n_ops = wb.operations.size
errs = [['p501', 'Chưa có màu'], ['p999', 'chưa chỉnh'], ['bad key', 'Khóa']].map do |k, text|
  RM.write_back(wb, k)
  false
rescue ArgumentError => e
  e.message.include?(text)
end
RM.write(wb, 'p77x', { 'template' => 'generic', 'color' => '#000000' })
gone = begin
  RM.write_back(wb, 'p77x')
  false
rescue ArgumentError => e
  e.message.include?('Không tìm thấy')
end
check 'ghi ngược: chưa có gì để ghi, chưa chỉnh, khóa sai, vật liệu đã xóa thì báo, không mở thao tác',
      errs.all? && gone && wb.operations.size == n_ops + 2

$model = wb
D.render_mode(true)
D.send_render_model(true)
RM.write(wb, 'p501', { 'template' => 'generic', 'maps' => { 'color' => 'iw5' } }, 'iw5' => wide)
dlg.sent.clear
D.writeback_render_material('key' => 'p501', 'seq' => 12)
out = dlg.calls('onRenderMaterials')
check 'giao diện bấm Ghi vào vật liệu SketchUp: gửi lại phần hình đổi (phần đổi, không gửi đủ), bảng kèm seq và lời báo',
      dlg.calls('onRenderBegin').size == 1 && dlg.calls('onRenderBegin')[0]['update'] == true && out.last['seq'] == 12 &&
      out.last['notice'].include?('Gạch') && !out.last['error'] && !D.busy?
dlg.sent.clear
D.writeback_render_material('key' => 'p501', 'seq' => 13)
out = dlg.calls('onRenderMaterials')
check 'ghi ngược lỗi: gửi bảng kèm lỗi và seq, không gửi hình', out.size == 1 && out[0]['error'].include?('Không ghi được') &&
                                                             out[0]['seq'] == 13 && dlg.calls('onRenderBegin').empty?
D.render_mode(false)
D.stop_live

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
