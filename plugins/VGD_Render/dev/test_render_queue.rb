# encoding: UTF-8
# Hàng chờ render giữ lại khi đóng cửa sổ (core/render_queue.rb + Dialog, từ 0.20.0-beta.33): lưu trong model (thuộc tính
# VGD_Render/queue), làm sạch khi đọc, việc đang xuất dở thành "chờ" kèm ghi chú chưa xong; giao diện gửi hàng chờ mỗi
# lần đổi, đang chạy thì chỉ giữ trong bộ nhớ, đóng cửa sổ thì ghi nốt. Chạy từ plugins/VGD_Render: ruby dev/test_render_queue.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'render_sample_model'
require 'dialog'

module UI
  def self.timers
    @timers ||= []
  end

  def self.start_timer(_seconds, _repeat = false, &block)
    timers << block
    timers.size
  end

  def self.stop_timer(*); end
end

module Sketchup
  class << self
    attr_accessor :model
  end

  def self.active_model
    @model
  end

  def self.app_observers
    @app_observers ||= []
  end

  def self.add_observer(observer)
    app_observers << observer
    true
  end

  def self.remove_observer(observer)
    app_observers.delete(observer) ? true : false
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
  def initialize
    @sent = []
  end

  def visible?; true; end

  def close; end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

RQ = VGD::Render::RenderQueue
D = VGD::Render::Dialog
ROOT = File.expand_path('/tmp/vgd-render-anh')
VIEW = { 'eye' => [3, 2, 4], 'target' => [0, 0, 0], 'fov' => 50, 'two_point' => false }.freeze
SETTINGS = { 'size' => 'fhd', 'samples' => 1, 'format' => 'png', 'seconds' => 3, 'fps' => 30 }.freeze

def item(id, kind, file, status = 'wait', extra = {})
  { 'id' => id, 'kind' => kind, 'file' => file, 'name' => File.basename(file), 'format' => File.extname(file).delete('.'),
    'width' => 1920, 'height' => kind == 'panorama' ? 960 : 1080, 'settings' => SETTINGS, 'view' => VIEW, 'status' => status,
    'note' => '', 'label' => 'bỏ qua' }.merge(extra)
end

cams = [{ 'eye' => [1, 1, 1], 'target' => [0, 0, 0], 'fov' => 45 }, { 'eye' => [2, 1, 1], 'target' => [0, 0, 0], 'fov' => 45 }]
image = item(7, 'image', "#{ROOT}/a.png")
pano = item(8, 'panorama', "#{ROOT}/b.jpg", 'run')
video = item(9, 'video', "#{ROOT}/c.mp4", 'done', 'cams' => cams, 'seconds' => 3)
failed = item(10, 'image', "#{ROOT}/d.png", 'error', 'note' => 'Thư mục lưu không còn')

model = SampleModel.build(chairs: 1)
Sketchup.model = model
check 'model chưa có hàng chờ: rỗng', RQ.read(model) == []
saved = RQ.write(model, [image, pano, video, failed])
raw = model.get_attribute('VGD_Render', 'queue')
check 'ghi vào thuộc tính VGD_Render/queue (JSON), trong một thao tác', raw.is_a?(String) && JSON.parse(raw).size == 4 &&
                                                                       model.operations == [[:start, 'VGD Render: hàng chờ render'], [:commit]]
check 'không lưu tên hiển thị (giao diện tự tính lại)', !raw.include?('bỏ qua') && saved.none? { |it| it.key?('label') }
back = RQ.read(model)
check 'đọc lại: đủ 4 việc, đánh số lại 1..4, giữ loại, nơi lưu, cỡ, thiết lập, góc nhìn',
      back.map { |it| it['id'] } == [1, 2, 3, 4] && back.map { |it| it['kind'] } == %w[image panorama video image] &&
      back[0]['file'] == "#{ROOT}/a.png" && back[0]['name'] == 'a.png' && back[0]['format'] == 'png' &&
      back[1]['format'] == 'jpg' && back[1]['height'] == 960 && back[0]['settings'] == SETTINGS && back[0]['view'] == VIEW
check 'việc đang xuất dở lúc đóng: thành chờ, ghi chú chưa xong', back[1]['status'] == 'wait' && back[1]['note'].include?('Chưa xong')
check 'việc đã lưu, lỗi giữ nguyên trạng thái và ghi chú', back[2]['status'] == 'done' && back[3]['status'] == 'error' &&
                                                         back[3]['note'] == 'Thư mục lưu không còn' && back[0]['note'] == ''
check 'video giữ danh sách góc máy và số giây', back[2]['cams'] == cams && back[2]['seconds'] == 3

bad = [
  item(1, 'gif', "#{ROOT}/x.png"),
  item(2, 'image', 'tuong-doi/x.png'),
  item(3, 'image', "#{ROOT}/x.exe"),
  item(4, 'video', "#{ROOT}/x.mp4", 'wait', 'cams' => cams.first(1), 'seconds' => 3),
  item(5, 'image', "#{ROOT}/x.png", 'wait', 'width' => 99_999),
  item(6, 'image', "#{ROOT}/x.png", 'wait', 'settings' => 'không phải bảng'),
  item(7, 'image', "#{ROOT}/x.png", 'wait', 'view' => { 'eye' => [1, 2], 'target' => [0, 0, 0], 'fov' => 50 }),
  'không phải việc',
  item(8, 'image', "#{ROOT}/tot.png", 'la')
]
clean = RQ.clean(bad)
check 'làm sạch: bỏ loại lạ, nơi lưu tương đối, đuôi lạ, video thiếu góc máy, cỡ quá lớn, thiết lập / góc nhìn hỏng',
      clean.size == 1 && clean[0]['file'] == "#{ROOT}/tot.png"
check 'trạng thái lạ: thành chờ', clean[0]['status'] == 'wait'
check 'tối đa 50 việc', RQ.clean(Array.new(60) { |i| item(i, 'image', "#{ROOT}/#{i}.png") }).size == 50
model.set_attribute('VGD_Render', 'queue', '{hỏng')
check 'JSON hỏng: rỗng, không lỗi', RQ.read(model) == []
model.operations.clear
RQ.write(model, [])
check 'hàng chờ rỗng: xóa thuộc tính', model.get_attribute('VGD_Render', 'queue').nil? && model.operations.last == [:commit]
huge = item(1, 'image', "#{ROOT}/to.png", 'wait', 'settings' => { 'rac' => 'x' * 1_100_000 })
check 'quá lớn: báo lỗi, không ghi', begin
  RQ.write(model, [huge])
  false
rescue ArgumentError => e
  e.message.include?('quá lớn') && model.get_attribute('VGD_Render', 'queue').nil?
end

# --- Dialog: gửi giao diện, lưu khi đổi, đang chạy thì để dành, đóng cửa sổ ghi nốt.
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
RQ.write(model, [image])
D.push_render_queue
check 'gửi giao diện hàng chờ đã lưu', dlg.calls('onRenderQueue').last['items'].map { |it| it['file'] } == ["#{ROOT}/a.png"]
model.operations.clear
D.save_render_queue('items' => [image, pano], 'running' => false)
check 'giao diện đổi hàng chờ (không chạy): ghi ngay', RQ.read(model).size == 2 && model.operations.size == 2
model.operations.clear
D.save_render_queue('items' => [image.merge('status' => 'done'), pano], 'running' => true)
check 'đang chạy hàng chờ: chưa ghi model (không chen thao tác lúc đang xuất)', model.operations.empty? &&
                                                                             RQ.read(model)[0]['status'] == 'wait'
D.close
check 'đóng cửa sổ khi còn thay đổi chưa ghi: ghi nốt, việc dở mở lại là chờ', RQ.read(model).map { |it| it['status'] } == %w[done wait] &&
                                                                             RQ.read(model)[1]['note'].include?('Chưa xong')
D.instance_variable_set(:@dlg, dlg)
model.operations.clear
D.close
check 'đóng lần nữa không có gì mới: không ghi', model.operations.empty?
D.instance_variable_set(:@dlg, dlg)
D.save_render_queue('items' => [image], 'running' => true)
other = SampleModel.build(chairs: 1)
Sketchup.model = other
D.close
check 'đã mở file khác trước khi đóng: không ghi hàng chờ cũ vào model mới', RQ.read(other) == [] && other.operations.empty?
Sketchup.model = model
D.instance_variable_set(:@dlg, dlg)
D.save_render_queue('items' => [huge], 'running' => false)
check 'lưu lỗi: báo giao diện', dlg.calls('onRenderQueue').last['error'].to_s.include?('quá lớn')
D.save_render_queue('items' => 'hỏng', 'running' => false)
check 'dữ liệu hỏng từ giao diện: coi như rỗng, không lỗi', RQ.read(model) == []

# --- Mở file khác khi cửa sổ đang mở (0.20.0-beta.43): gửi giao diện hàng chờ của file mới, không ghi hàng chờ cũ vào đó;
# đang ở Render thì đọc lại model mới (từ 0.20.0-beta.52: chờ bấm Nhập model).
UI.timers.clear
Sketchup.model = model
RQ.write(model, [image])
D.instance_variable_set(:@dlg, dlg)
D.watch_models
D.watch_models
check 'cửa sổ mở: theo dõi SketchUp mở / tạo / chuyển file (một observer)', Sketchup.app_observers.size == 1
watcher = Sketchup.app_observers.first
D.push_render_queue
D.save_render_queue('items' => [image.merge('status' => 'done')], 'running' => true)
fresh = SampleModel.build(chairs: 1)
RQ.write(fresh, [pano])
fresh.operations.clear
Sketchup.model = fresh
switches = dlg.calls('onRenderModelSwitch').size
watcher.onOpenModel(fresh)
watcher.onActivateModel(fresh)
check 'SketchUp báo mở file: hẹn giờ một lần, chưa gửi ngay', UI.timers.size == 1 && dlg.calls('onRenderModelSwitch').size == switches
UI.timers.shift.call
sw = dlg.calls('onRenderModelSwitch').last
check 'hết giờ: gửi giao diện hàng chờ của file mới (việc dở thành chờ)', dlg.calls('onRenderModelSwitch').size == switches + 1 &&
                                                                       sw['items'].map { |it| it['file'] } == ["#{ROOT}/b.jpg"] &&
                                                                       sw['items'][0]['status'] == 'wait'
D.close
check 'thay đổi chưa ghi của file cũ: không ghi vào file mới khi đóng', fresh.operations.empty? && RQ.read(fresh).size == 1 &&
                                                                     RQ.read(fresh)[0]['file'] == "#{ROOT}/b.jpg"
check 'đóng cửa sổ: thôi theo dõi mở file', Sketchup.app_observers.empty?
D.instance_variable_set(:@dlg, dlg)
D.watch_models
watcher = Sketchup.app_observers.first
D.push_render_queue
watcher.onActivateModel(fresh)
UI.timers.shift.call while UI.timers.any?
check 'vẫn là file đó: không gửi lại', dlg.calls('onRenderModelSwitch').size == switches + 1
full = []
D.define_singleton_method(:send_render_model) { |f = true| full << f }
# Đang ở Render mà mở file khác (0.20.0-beta.52, anh chọn "Chờ anh bấm Nhập"): không tự đọc model mới; thôi theo dõi
# file cũ, giao diện bỏ model cũ trong khung và chờ bấm Nhập model. Bảng Góc nhìn, Môi trường, Vật liệu lấy của file mới.
stops = []
tracker_of = ->(m) { Struct.new(:model, :log) { def stop; log << model; end }.new(m, stops) }
D.instance_variable_set(:@tracker, tracker_of.call(fresh))
D.instance_variable_set(:@render_on, true)
D.instance_variable_set(:@render_known, {})
blank = SampleModel.build(chairs: 1)
Sketchup.model = blank
panes = %w[onRenderViews onRenderEnv onRenderMaterials].map { |name| dlg.calls(name).size }
watcher.onNewModel(blank)
UI.timers.shift.call while UI.timers.any?
sw = dlg.calls('onRenderModelSwitch').last
check 'mở file khác khi đang ở Render: không tự đọc, báo giao diện chờ bấm Nhập model', full == [] && sw['items'] == [] &&
                                                                                    sw['wait'] == true
check 'mở file khác khi đang ở Render: thôi theo dõi file cũ, lần đọc sau là đọc đủ', stops == [fresh] &&
                                                                                 D.instance_variable_get(:@tracker).nil? &&
                                                                                 D.instance_variable_get(:@render_known).nil?
check 'mở file khác khi đang ở Render: gửi Góc nhìn, Môi trường, Vật liệu của file mới',
      %w[onRenderViews onRenderEnv onRenderMaterials].each_with_index.all? { |name, i| dlg.calls(name).size == panes[i] + 1 }
D.live_tick
check 'đang chờ Nhập: LiveSync không tự đọc', full == []
D.render_mode(true)
check 'đang chờ Nhập: báo lại chế độ Render cũng không tự đọc', full == []
D.instance_variable_set(:@tracker, tracker_of.call(blank))
D.instance_variable_set(:@render_on, false)
other3 = SampleModel.build(chairs: 1)
Sketchup.model = other3
watcher.onOpenModel(other3)
UI.timers.shift.call while UI.timers.any?
sw = dlg.calls('onRenderModelSwitch').last
check 'đang ở Sơ đồ: chỉ đổi hàng chờ, chưa đọc model, khung cũng bỏ model cũ', full == [] && sw['wait'] == true &&
                                                                              stops == [fresh, blank] &&
                                                                              dlg.calls('onRenderModelSwitch').size == switches + 3
D.instance_variable_set(:@tracker, tracker_of.call(blank))
D.instance_variable_set(:@render_on, false)
D.render_mode(true)
check 'bật lại Render khi khung còn theo dõi file cũ: đọc lại cả model mới', full == [true]
D.instance_variable_set(:@tracker, nil)
D.instance_variable_set(:@render_on, true)
other4 = SampleModel.build(chairs: 1)
Sketchup.model = other4
watcher.onOpenModel(other4)
UI.timers.shift.call while UI.timers.any?
check 'chưa bật Render lần nào (chưa có model trong khung): chỉ đổi hàng chờ', full == [true] &&
                                                                         dlg.calls('onRenderModelSwitch').last['wait'] != true
D.unwatch_models
check 'thôi theo dõi: gỡ observer', Sketchup.app_observers.empty?
D.singleton_class.send(:remove_method, :send_render_model)

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
