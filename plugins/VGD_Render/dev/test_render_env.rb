# encoding: UTF-8
# Môi trường của chế độ Render (core/render_env.rb + Dialog): làm sạch (bộ dữ liệu chung với test JS), đọc / ghi model
# trong một thao tác, vị trí địa lý và mặt trời của SketchUp (chỉ đọc), gửi giao diện, lưu từ giao diện, đổi Shadows thì
# gửi lại. Chạy từ plugins/VGD_Render: ruby dev/test_render_env.rb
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

RE = VGD::Render::RenderEnv

# --- Bộ dữ liệu chung với test JS
shared = JSON.parse(File.read(File.join(__dir__, 'render_env_cases.json')))
shared['cases'].each_with_index do |c, i|
  check "bộ chung ##{i}: làm sạch khớp kết quả của JS", RE.clean(c['input']) == c['expected']
end
check 'model cũ: đủ 41 mức "Nhiệt độ màu" đổi sang độ K khớp JS', shared['legacy'].size == 41 &&
                                                         shared['legacy'].all? { |c| RE.clean('grade' => { 'temperature' => c['temperature'] })['grade']['kelvin'] == c['kelvin'] }
check 'tự phơi sáng, lóa ống kính, lệch màu viền (beta.54): mặc định tắt',
      RE.defaults['autoexp'] == { 'on' => false } && RE.defaults['flare'] == { 'on' => false, 'strength' => 1 } &&
      RE.defaults['chroma'] == { 'on' => false, 'strength' => 2.5 }
check 'chỉnh màu mặc định: 6500 K, còn lại 0, không còn temperature',
      RE.defaults['grade'] == { 'contrast' => 0, 'saturation' => 0, 'highlights' => 0, 'shadows' => 0, 'kelvin' => 6500, 'tint' => 0, 'sharpen' => 0 }
check 'giới hạn khớp JS (đọc từ anim/render_env.js)', begin
  js = File.read(File.expand_path('../runtime/vgd_render/anim/render_env.js', __dir__))
  [RE::SUN, RE::SKY, RE::FOG, RE::AO, RE::BLOOM, RE::SSR, RE::BOUNCE, RE::DOF, RE::VIGNETTE, RE::GRADE, RE::FLARE, RE::CHROMA].all? { |h| h.all? { |key, range| js.include?("#{key}: [#{range.join(', ')}]") } }
end

# --- Đọc / ghi model
model = SampleModel.build(chairs: 1)
check 'model chưa lưu: mặc định', RE.read(model) == RE.defaults
data = RE.write(model, 'sun' => { 'follow' => false, 'month' => 2, 'day' => 30, 'hour' => 8.1, 'rác' => 1 })
check 'ghi: làm sạch (ngày cuối tháng 2, giờ theo bước 15 phút)', data['sun'] == { 'follow' => false, 'month' => 2, 'day' => 28, 'hour' => 8.0, 'intensity' => 1 }
check 'ghi: một thao tác có tên, đã chốt', model.operations == [[:start, 'VGD Render: môi trường'], [:commit]]
check 'ghi: chuỗi JSON ở mục VGD_Render, khóa render_env', JSON.parse(model.get_attribute('VGD_Render', 'render_env'))['sun']['month'] == 2
check 'đọc lại: như đã ghi', RE.read(model) == data
RE.write(model, RE.defaults)
check 'ghi bằng mặc định: xóa thuộc tính', model.get_attribute('VGD_Render', 'render_env').nil?
model.set_attribute('VGD_Render', 'render_env', '{hỏng')
check 'JSON hỏng trong model: đọc mặc định', RE.read(model) == RE.defaults
model.delete_attribute('VGD_Render', 'render_env')

broken = SampleModel.build(chairs: 1)
def broken.set_attribute(*_args)
  raise 'không ghi được'
end
raised = begin
  RE.write(broken, 'sun' => { 'follow' => false })
  false
rescue RuntimeError
  true
end
check 'ghi lỗi: hủy thao tác rồi báo lỗi lên', raised && broken.operations.last == [:abort]

# --- Ảnh HDRI (0.20.0-beta.13): lưu trong mục VGD_RenderEnvImages, cùng thao tác với cài đặt
HDR = 'data:image/vnd.radiance;base64,' + ['#?RADIANCE abc'].pack('m0')
HDR2 = 'data:image/vnd.radiance;base64,' + ['#?RGBE xyz'].pack('m0')
sky = { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih1', 'hdriName' => 'a.hdr' } }
model.operations.clear
data = RE.write(model, sky, 'ih1' => HDR)
check 'HDRI: ghi ảnh mới và cài đặt trong một thao tác', data['sky']['mode'] == 'hdri' && RE.hdri(model, 'ih1') == HDR &&
                                                     model.operations == [[:start, 'VGD Render: môi trường'], [:commit]]
RE.write(model, sky)
check 'HDRI: lưu lại không gửi ảnh, giữ ảnh cũ', RE.hdri(model, 'ih1') == HDR
RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih2' } }, 'ih2' => HDR2)
check 'HDRI: đổi ảnh thì xóa ảnh cũ', RE.hdri(model, 'ih2') == HDR2 && model.get_attribute('VGD_RenderEnvImages', 'ih1').nil?
missing = begin; RE.write(model, 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih9' }); false; rescue ArgumentError; true; end
check 'HDRI: thiếu ảnh (không có trong model, không gửi) thì báo, giữ nguyên', missing && RE.hdri(model, 'ih2') == HDR2
bad = begin; RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih3' } }, 'ih3' => 'data:image/png;base64,eA=='); false; rescue ArgumentError; true; end
check 'HDRI: ảnh không phải .hdr thì báo', bad && model.get_attribute('VGD_RenderEnvImages', 'ih3').nil?
check 'HDRI: mã ảnh lạ thì không đọc', RE.hdri(model, '../x').nil? && RE.hdri(model, nil).nil?
RE.write(model, 'sky' => { 'mode' => 'clear' })
check 'HDRI: bỏ ảnh (bầu trời khác) thì xóa ảnh khỏi model', model.get_attribute('VGD_RenderEnvImages', 'ih2').nil? && RE.read(model)['sky']['mode'] == 'clear'
RE.write(model, RE.defaults)

# --- Vị trí và mặt trời của SketchUp (chỉ đọc)
geo = RE.geo(model)
check 'vị trí: đọc từ Geo-location', geo.values_at('lat', 'lon', 'tz', 'north', 'city') == [40.01, -105.28, -7.0, 0.0, 'Boulder']
check 'vị trí: chưa georeferenced thì located = false', geo['located'] == false
model.georeferenced = true
check 'vị trí: georeferenced thì located = true', RE.geo(model)['located'] == true
skp = RE.sketchup_sun(model)
check 'mặt trời SketchUp: ngày giờ từ ShadowTime', skp.values_at('month', 'day', 'hour') == [11, 8, 13.5]
check 'mặt trời SketchUp: hướng đổi sang khung render (x, z, -y)', skp['direction'] == [-0.3, 0.74, 0.6]
model.shadow_info['ShadowTime'] = nil
check 'thiếu ShadowTime: không có mặt trời SketchUp', RE.sketchup_sun(model).nil?
model.shadow_info['ShadowTime'] = Time.utc(2002, 11, 8, 13, 30)
model.shadow_info['Latitude'] = 'x'
check 'giá trị lạ: về 0', RE.geo(model)['lat'] == 0.0
model.shadow_info['Latitude'] = 40.01
nogeo = SampleModel.build(chairs: 1)
def nogeo.shadow_info; nil; end
check 'model không có shadow_info: vị trí 0, không có mặt trời SketchUp',
      RE.geo(nogeo)['located'] == false && RE.sketchup_sun(nogeo).nil?
check 'payload: đủ ba phần', RE.payload(model).keys == %w[settings geo sketchup]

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
out = dlg.calls('onRenderEnv')
check 'gửi đủ model: kèm môi trường', out.size == 1 && out[0]['geo']['city'] == 'Boulder' && out[0]['sketchup']['month'] == 11
dlg.sent.clear
D.send_render_model(false)
check 'gửi phần đổi: không gửi lại môi trường', dlg.calls('onRenderEnv').empty?

dlg.sent.clear
D.save_render_env('settings' => { 'sun' => { 'follow' => false, 'hour' => 9 } }, 'seq' => 5)
out = dlg.calls('onRenderEnv')
check 'lưu từ giao diện: ghi model, gửi lại kèm seq', out.size == 1 && out[0]['seq'] == 5 && out[0]['settings']['sun']['hour'] == 9 &&
                                                     !out[0]['error'] && RE.read(model)['sun']['follow'] == false
check 'lưu xong: hết bận', !D.busy?
tracker = D.instance_variable_get(:@tracker)
check 'lưu môi trường: không đánh dấu hình đổi', !tracker.changes.any?

# HDRI từ giao diện: nhận từng đoạn (render_image_part), lưu cùng cài đặt, gửi lại cho giao diện khi cần.
half = HDR.size / 2
D.receive_image_part('id' => 'ih5', 'data' => HDR[0, half], 'done' => false)
D.receive_image_part('id' => 'ih5', 'data' => HDR[half..-1], 'done' => true)
dlg.sent.clear
D.save_render_env('settings' => { 'sun' => { 'follow' => false, 'hour' => 9 }, 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih5' } }, 'seq' => 7)
out = dlg.calls('onRenderEnv')
check 'lưu HDRI từ giao diện: ảnh vào model, bỏ bản tạm', out.size == 1 && !out[0]['error'] && out[0]['settings']['sky']['hdri'] == 'ih5' &&
                                                       RE.hdri(model, 'ih5') == HDR && !D.instance_variable_get(:@image_uploads).key?('ih5')
dlg.sent.clear
D.send_env_hdri('ih5')
parts = dlg.calls('onRenderEnvHdri')
check 'gửi HDRI cho giao diện: đủ dữ liệu, đoạn cuối done', parts.map { |p| p['data'] }.join == HDR && parts.last['done'] == true
dlg.sent.clear
D.send_env_hdri('ih0')
parts = dlg.calls('onRenderEnvHdri')
check 'gửi HDRI không có: báo lỗi', parts.size == 1 && parts[0]['error'].include?('HDRI')
dlg.sent.clear
D.save_render_env('settings' => { 'sun' => { 'follow' => false, 'hour' => 9 }, 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih6' } }, 'seq' => 8)
out = dlg.calls('onRenderEnv')
check 'lưu HDRI chưa gửi ảnh: báo lỗi, giữ bản trong model', out.size == 1 && out[0]['error'] && out[0]['settings']['sky']['hdri'] == 'ih5'
D.save_render_env('settings' => { 'sun' => { 'follow' => false, 'hour' => 9 } }, 'seq' => 9)

def model.set_attribute(*_args)
  raise 'khóa'
end
dlg.sent.clear
D.save_render_env('settings' => { 'sun' => { 'hour' => 10 } }, 'seq' => 6)
out = dlg.calls('onRenderEnv')
check 'lưu lỗi: gửi lại bản trong model kèm lỗi và seq', out.size == 1 && out[0]['error'].include?('Không lưu được môi trường') &&
                                                       out[0]['seq'] == 6 && out[0]['settings']['sun']['hour'] == 9 && !D.busy?
model.singleton_class.send(:remove_method, :set_attribute)

watcher = model.shadow_info.observers.find { |o| o.is_a?(VGD::Render::Dialog::EnvWatcher) }
check 'theo dõi Shadows: gắn observer vào shadow_info', watcher
dlg.sent.clear
UI.timers.clear
watcher.onShadowInfoChanged(model.shadow_info, 0)
watcher.onShadowInfoChanged(model.shadow_info, 1)
check 'đổi Shadows liền nhau: hẹn giờ một lần', UI.timers.size == 1
model.shadow_info['ShadowTime'] = Time.utc(2002, 3, 1, 7, 0)
UI.run_timers
out = dlg.calls('onRenderEnv')
check 'hết giờ hẹn: gửi ngày giờ mới', out.size == 1 && out[0]['sketchup']['month'] == 3 && out[0]['sketchup']['hour'] == 7.0

undo = model.observers.find { |o| o.is_a?(VGD::Render::LiveSync::UndoWatcher) }
dlg.sent.clear
undo.onTransactionUndo(model)
UI.run_timers
check 'hoàn tác: gửi lại môi trường theo model', dlg.calls('onRenderEnv').size == 1

D.render_mode(false)
dlg.sent.clear
watcher.onShadowInfoChanged(model.shadow_info, 0)
UI.run_timers
check 'tắt chế độ Render: đổi Shadows không gửi', dlg.calls('onRenderEnv').empty?
D.stop_live
check 'dừng theo dõi: gỡ observer Shadows', model.shadow_info.observers.none? { |o| o.is_a?(VGD::Render::Dialog::EnvWatcher) }

puts
puts "#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
