# encoding: UTF-8
# Góc nhìn của chế độ Render (core/render_views.rb + Dialog): Scene SketchUp chỉ đọc, góc nhìn đã lưu ghi vào model
# trong một thao tác, gửi lại khi Scene đổi. Model giả lập, observer giả lập bằng cách gọi thẳng hàm.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_views.rb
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

RV = VGD::Render::RenderViews
model = SampleModel.build(chairs: 2)
model.pages << Sketchup::Page.new('Phòng khách', Sketchup::Camera.new([0, 0, 50], [100, 0, 50], fov: 50.0))
model.pages << Sketchup::Page.new('Chỉ đổi tag', Sketchup::Camera.new, use_camera: false)

# --- Scene SketchUp
pages = RV.pages(model)
check 'Scene: đủ hai Scene theo thứ tự, id su-0 / su-1', pages.map { |p| p['id'] } == %w[su-0 su-1] &&
                                                       pages.map { |p| p['name'] } == ['Phòng khách', 'Chỉ đổi tag']
cam = pages[0]['camera']
check 'Scene có camera: đổi sang tọa độ render (mét, Y lên), giữ góc mở', cam && cam['fov'] == 50.0 &&
      (cam['eye'][1] - 50 * 0.0254).abs < 1e-9 && (cam['target'][0] - 100 * 0.0254).abs < 1e-9
check 'Scene không lưu camera: camera nil', pages[1]['camera'].nil?
check 'model không có Scene (respond_to? sai): danh sách rỗng', RV.pages(Object.new) == []

# --- Làm sạch
good = { 'id' => 'v1', 'name' => '  Bếp  ', 'eye' => [1, 2, 3], 'target' => [0, 1.5, 0], 'fov' => 45,
         'two_point' => true }
clean = RV.clean([good])
check 'làm sạch: bỏ khoảng trắng tên, fov số thực, giữ two_point',
      clean == [{ 'id' => 'v1', 'name' => 'Bếp', 'eye' => [1.0, 2.0, 3.0], 'target' => [0.0, 1.5, 0.0], 'fov' => 45.0,
                  'two_point' => true }]
bad = [
  good.merge('id' => 'có dấu'), good.merge('id' => 'x' * 41), good.merge('name' => '   '),
  good.merge('eye' => [1, 2]), good.merge('target' => [0, 'a', 0]), good.merge('fov' => 0.5),
  good.merge('fov' => '45'), good.merge('eye' => [0, 1.5, 0]), 'chuỗi', nil,
  good.merge('eye' => [Float::NAN, 0, 0])
]
check 'làm sạch: bỏ id sai, tên trống, điểm sai, fov ngoài khoảng, mắt trùng điểm nhìn, mục không phải Hash',
      RV.clean(bad).empty?
check 'làm sạch: id trùng giữ cái đầu', RV.clean([good, good.merge('name' => 'Khác')]).map { |v| v['name'] } == ['Bếp']
check 'làm sạch: tên dài cắt còn 60 ký tự', RV.clean([good.merge('name' => 'á' * 80)])[0]['name'].size == 60
many = (1..250).map { |i| good.merge('id' => "v#{i}") }
check 'làm sạch: tối đa 200 góc nhìn', RV.clean(many).size == 200
check 'làm sạch: không phải mảng thì rỗng', RV.clean('x') == [] && RV.clean(nil) == []
check 'làm sạch: two_point chỉ nhận true thật', RV.clean([good.merge('two_point' => 'true')])[0]['two_point'] == false

# --- Đọc / ghi model
check 'model chưa lưu: đọc rỗng', RV.read(model) == []
saved = RV.write(model, [good, good.merge('id' => 'v2', 'name' => 'Ngủ'), { 'id' => 'rác' }])
check 'ghi: chỉ lưu mục hợp lệ, trả về danh sách đã lưu', saved.map { |v| v['id'] } == %w[v1 v2]
check 'ghi: một thao tác có tên, đã chốt (Ctrl+Z được)',
      model.operations == [[:start, 'VGD Render: góc nhìn'], [:commit]]
check 'ghi: lưu chuỗi JSON trong mục VGD_Render, khóa render_views',
      JSON.parse(model.get_attribute('VGD_Render', 'render_views')).size == 2
check 'đọc lại: giống lúc ghi', RV.read(model) == saved
model.operations.clear
RV.write(model, [])
check 'ghi rỗng: xóa thuộc tính, vẫn một thao tác', model.get_attribute('VGD_Render', 'render_views').nil? &&
                                                  model.operations == [[:start, 'VGD Render: góc nhìn'], [:commit]]
model.set_attribute('VGD_Render', 'render_views', '{hỏng')
check 'JSON hỏng trong model: đọc rỗng, không lỗi', RV.read(model) == []
model.set_attribute('VGD_Render', 'render_views', JSON.generate([good, { 'id' => '?' }]))
check 'dữ liệu cũ có mục sai: đọc bỏ mục sai', RV.read(model).map { |v| v['id'] } == ['v1']

broken = SampleModel.build(chairs: 1)
def broken.set_attribute(*_args)
  raise 'không ghi được'
end
raised = begin
  RV.write(broken, [good])
  false
rescue RuntimeError
  true
end
check 'ghi lỗi: hủy thao tác rồi báo lỗi lên', raised && broken.operations.last == [:abort]

# --- Dialog: gửi danh sách, lưu, Scene đổi thì gửi lại
module Sketchup
  def self.active_model
    $model
  end
end
$model = model
model.delete_attribute('VGD_Render', 'render_views')
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.render_mode(true)
D.send_render_model(true)
views = dlg.calls('onRenderViews')
check 'gửi đủ model: kèm danh sách góc nhìn (Scene + đã lưu)', views.size == 1 &&
                                                                views[0]['pages'].size == 2 && views[0]['saved'] == []
dlg.sent.clear
D.send_render_model(false)
check 'gửi phần đổi: không gửi lại góc nhìn', dlg.calls('onRenderViews').empty?

dlg.sent.clear
D.save_render_views([good])
out = dlg.calls('onRenderViews')
check 'lưu từ giao diện: ghi model, gửi lại danh sách kèm lời báo', out.size == 1 &&
                                                                  out[0]['saved'].map { |v| v['id'] } == ['v1'] &&
                                                                  out[0]['message'].include?('Ctrl+Z')
check 'lưu xong: hết bận', !D.busy?

real = model.method(:set_attribute)
model.define_singleton_method(:set_attribute) { |*_args| raise 'đĩa đầy' }
dlg.sent.clear
D.save_render_views([good, good.merge('id' => 'v2')])
out = dlg.calls('onRenderViews')
check 'lưu lỗi: gửi lại bản trong model kèm lời báo lỗi, hết bận', out.size == 1 && out[0]['error'].include?('đĩa đầy') &&
                                                                 out[0]['saved'].map { |v| v['id'] } == ['v1'] && !D.busy?
model.define_singleton_method(:set_attribute, real)

# --- 0.20.0-beta.45: tỉ lệ khung hình riêng từng góc nhìn (như D5: vào Scene canh camera để xuất). Góc nhìn đã lưu giữ
# tỉ lệ trong danh sách; Scene SketchUp giữ trong thuộc tính của chính Scene (mục VGD_Render, khóa aspect).
check 'tỉ lệ: góc nhìn đã lưu giữ tỉ lệ hợp lệ, bỏ tỉ lệ lạ, góc cũ không có tỉ lệ',
      RV.clean([good.merge('aspect' => '9:16')])[0]['aspect'] == '9:16' &&
      !RV.clean([good.merge('aspect' => '5:4')])[0].key?('aspect') && !RV.clean([good])[0].key?('aspect')
scenes = model.pages.to_a
scenes[0].set_attribute('VGD_Render', 'aspect', '4:3')
scenes[1].set_attribute('VGD_Render', 'aspect', 'lạ')
pg = RV.pages(model)
check 'tỉ lệ Scene: đọc từ thuộc tính của Scene, giá trị lạ thì nil', pg[0]['aspect'] == '4:3' && pg[1]['aspect'].nil?
model.operations.clear
RV.set_page_aspect(model, 'su-1', 'Chỉ đổi tag', '1:1')
check 'đặt tỉ lệ Scene: ghi vào Scene trong một thao tác (Ctrl+Z được), không đổi camera',
      scenes[1].get_attribute('VGD_Render', 'aspect') == '1:1' &&
      model.operations == [[:start, 'VGD Render: tỉ lệ khung hình'], [:commit]] && !scenes[1].use_camera?
RV.set_page_aspect(model, 'su-1', 'Chỉ đổi tag', nil)
check 'bỏ tỉ lệ Scene (theo cài đặt chung): xóa thuộc tính', scenes[1].get_attribute('VGD_Render', 'aspect').nil?
refused = [['su-1', 'Tên khác', '1:1'], ['su-9', 'Chỉ đổi tag', '1:1'], ['x', 'Chỉ đổi tag', '1:1'],
           ['su-1', 'Chỉ đổi tag', '7:3']].map do |args|
  begin
    RV.set_page_aspect(model, *args)
    false
  rescue ArgumentError
    true
  end
end
check 'đặt tỉ lệ Scene: từ chối Scene đã đổi tên / không còn / id sai / tỉ lệ lạ, không ghi gì',
      refused.all? && scenes[1].get_attribute('VGD_Render', 'aspect').nil?

dlg.sent.clear
D.save_page_aspect('id' => 'su-0', 'name' => 'Phòng khách', 'aspect' => '1:1')
out = dlg.calls('onRenderViews')
check 'Dialog: lưu tỉ lệ Scene rồi gửi lại danh sách kèm lời báo', out.size == 1 && out[0]['pages'][0]['aspect'] == '1:1' &&
                                                                 out[0]['message'].include?('Ctrl+Z') && !D.busy?
dlg.sent.clear
D.save_page_aspect('id' => 'su-0', 'name' => 'Đã đổi tên', 'aspect' => '9:16')
out = dlg.calls('onRenderViews')
check 'Dialog: Scene đã đổi thì báo lỗi, gửi lại bản trong model', out.size == 1 && out[0]['error'].to_s.include?('Scene') &&
                                                               out[0]['pages'][0]['aspect'] == '1:1'

tracker = D.instance_variable_get(:@tracker)
watcher = model.pages.observers.first
check 'theo dõi Scene: gắn một observer vào danh sách Scene', model.pages.observers.size == 1 && tracker
dlg.sent.clear
UI.timers.clear
watcher.onElementAdded(model.pages, model.pages.to_a.first)
watcher.onContentsModified(model.pages)
check 'Scene đổi nhiều lần liền: chỉ hẹn giờ một lần', UI.timers.size == 1
model.pages << Sketchup::Page.new('Mới', Sketchup::Camera.new)
UI.run_timers
out = dlg.calls('onRenderViews')
check 'hết giờ hẹn: gửi lại danh sách Scene mới', out.size == 1 && out[0]['pages'].size == 3
check 'Scene đổi: không đánh dấu hình đổi', !tracker.changes.any?

D.render_mode(false)
dlg.sent.clear
watcher.onElementRemoved(model.pages, model.pages.to_a.last)
UI.run_timers
check 'tắt chế độ Render: Scene đổi không gửi', dlg.calls('onRenderViews').empty?

D.stop_live
check 'dừng theo dõi: gỡ observer Scene', model.pages.observers.empty?

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
