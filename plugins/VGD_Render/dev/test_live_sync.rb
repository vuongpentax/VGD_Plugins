# encoding: UTF-8
# LiveSync: theo dõi thay đổi (core/live_sync.rb) và gửi phần đổi sang khung Render (Dialog#send_render_model), bằng
# model giả lập. Observer của SketchUp được giả lập bằng cách gọi thẳng hàm của observer đã gắn.
# Chạy từ plugins/VGD_Render: ruby dev/test_live_sync.rb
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

  # Chạy các hẹn giờ đang chờ (giả lập thời gian trôi qua).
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

LS = VGD::Render::LiveSync
model = SampleModel.build(chairs: 12)
chair = model.entities.find { |e| e.is_a?(Sketchup::ComponentInstance) && e.name.start_with?('Ghế ') }
chair_def = chair.definition
face = chair_def.entities.find { |e| e.is_a?(Sketchup::Face) }

# --- Tracker: gắn đủ observer, ghi nhận đúng loại thay đổi
calls = 0
tracker = LS::Tracker.new(model) { calls += 1 }
check 'gắn observer vào model, mọi định nghĩa, danh sách định nghĩa / vật liệu / tag',
      model.entities.observers.size == 1 && model.definitions.all? { |d| d.entities.observers.size == 1 } &&
      [model.definitions, model.materials, model.layers].all? { |c| c.observers.size == 1 }
watcher = chair_def.entities.observers.first
watcher.onElementModified(chair_def.entities, face)
check 'sửa mặt trong ghế: ghi định nghĩa ghế là đổi hình, báo một lần', tracker.changes.owners == [chair_def.entityID] && calls == 1
tracker.changes.clear
model.entities.observers.first.onElementModified(model.entities, chair)
check 'di chuyển / tô màu bản đặt: chỉ báo có đổi, không đọc lại hình', tracker.changes.any? && tracker.changes.owners.empty?
tracker.changes.clear
model.entities.observers.first.onElementAdded(model.entities, Sketchup::Face.new([[0, 0, 0], [1, 0, 0], [0, 1, 0]], [0, 0, 1]))
check 'thêm mặt thẳng trong model: đổi hình của Model', tracker.changes.owners == ['model']
tracker.changes.clear
stone = model.entities.first.material
model.materials.observers.first.onMaterialChange(model.materials, stone)
check 'đổi vật liệu: ghi vật liệu đổi', tracker.changes.materials == [stone.entityID]
tracker.changes.clear
extra = Sketchup::Layer.new
model.layers.instance_variable_get(:@items) << extra
model.layers.observers.first.onLayerFolderChanged(model.layers, nil)
check 'ẩn / hiện thư mục tag: coi mọi tag (trừ Untagged) là đổi', tracker.changes.layers == [extra.entityID]
tracker.changes.clear
new_def = Sketchup::ComponentDefinition.new('Mới')
model.definitions.observers.first.onComponentAdded(model.definitions, new_def)
check 'định nghĩa mới: gắn observer cho nó', new_def.entities.observers.size == 1

# --- Xóa: chỉ đọc lại khi số mặt đổi
_d, _s, known = VGD::Render::ModelExport.build(model)
changes = LS::Changes.new
changes.check(chair_def.entityID, chair_def.entities)
check 'xóa bản đặt trong ghế (số mặt không đổi): không đọc lại mesh ghế', LS.apply(known, changes).size == known.size
chair_def.entities.delete(face)
check 'xóa mặt của ghế: đọc lại mesh ghế', LS.apply(known, changes).size < known.size
chair_def.entities << face

tracker.stop
check 'tắt: gỡ hết observer', model.entities.observers.empty? && model.definitions.all? { |d| d.entities.observers.empty? } &&
                             new_def.entities.observers.empty? && model.layers.observers.empty?

# --- Dialog: lần đầu gửi đủ, sau đó chỉ gửi phần đổi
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
first = dlg.calls('onRenderBegin').last
check 'gửi đủ lần đầu: có camera SketchUp, không phải cập nhật', first['update'] == false && first['camera'] &&
                                                               first['stats']['new_meshes'] == first['stats']['meshes']
dlg.sent.clear
D.send_render_model(false)
nothing = dlg.calls('onRenderBegin').last
check 'không đổi gì: lần gửi sau không có mesh mới, không đổi camera', nothing['update'] == true && nothing['camera'].nil? &&
                                                                    nothing['stats']['new_meshes'].zero? && nothing['stats']['meshes'] == first['stats']['meshes']
dlg.sent.clear
tracker = D.instance_variable_get(:@tracker)
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
check 'sửa ghế khi LiveSync bật: hẹn giờ gửi', UI.timers.size == 1
D.instance_variable_set(:@live_last, Time.now - 5)
UI.run_timers
edit = dlg.calls('onRenderBegin').last
check 'hết giờ chờ: gửi lại đúng 2 mesh ghế (ghế thường và ghế đỏ)', edit && edit['stats']['new_meshes'] == 2 && !tracker.changes.any?
dlg.sent.clear
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
D.instance_variable_set(:@live_last, Time.now)
UI.run_timers
check 'vẫn đang sửa (chưa yên 0,4 giây): chờ thêm, chưa gửi', dlg.calls('onRenderBegin').empty? && UI.timers.size == 1
D.instance_variable_set(:@live_last, Time.now - 5)
UI.run_timers
check 'yên rồi thì gửi', dlg.calls('onRenderBegin').size == 1

dlg.sent.clear
D.live = false
check 'tắt LiveSync: báo giao diện, nhớ lại', dlg.calls('onRenderLive').last == { 'live' => false, 'view' => false } && !D.live?
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
check 'tắt LiveSync: sửa model không hẹn giờ gửi', UI.timers.empty? && tracker.changes.any?
D.sync_now
check 'nút Đồng bộ: gửi phần đổi ngay cả khi tắt LiveSync', dlg.calls('onRenderBegin').last['stats']['new_meshes'] == 2
D.live = true

dlg.sent.clear
D.render_mode(false)
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
check 'khi đang ở sơ đồ (tắt Render): ghi nhận nhưng không gửi', UI.timers.empty? && dlg.calls('onRenderBegin').empty?
D.render_mode(true)
D.instance_variable_set(:@live_last, Time.now - 5)
UI.run_timers
check 'bật lại Render: gửi phần đã đổi trong lúc tắt', dlg.calls('onRenderBegin').last['stats']['new_meshes'] == 2

# --- Đồng bộ góc nhìn
dlg.sent.clear
D.view_sync = true
check 'bật đồng bộ góc nhìn: gắn observer camera, gửi camera ngay', model.active_view.observers.size == 1 &&
                                                                   dlg.calls('onRenderCamera').size == 1
# Lỗi beta.35 (anh báo): quay view khi đồng bộ góc nhìn rất lag. Trước đây mỗi lần đổi đều chờ hẹn giờ 0,1 giây (camera
# đến trễ, tối đa 10 lần / giây, khung render nhảy từng nấc) và gửi cả khi camera không đổi.
view = model.active_view
watcher = view.observers.first
UI.timers.clear
watcher.onViewChanged(view)
UI.run_timers
check 'camera không đổi (SketchUp báo vì việc khác): không gửi lại', dlg.calls('onRenderCamera').size == 1
D.instance_variable_set(:@view_sent, nil)
view.camera = Sketchup::Camera.new([300, -200, 60])
watcher.onViewChanged(view)
check 'camera đổi, đã đủ lâu từ lần gửi trước: gửi ngay, không chờ hẹn giờ',
      dlg.calls('onRenderCamera').size == 2 && UI.timers.empty? && dlg.calls('onRenderCamera').last['eye'][0] > 7.6
view.camera = Sketchup::Camera.new([310, -200, 60])
watcher.onViewChanged(view)
view.camera = Sketchup::Camera.new([320, -200, 60])
watcher.onViewChanged(view)
check 'đổi dồn dập trong một nhịp: chưa gửi, chỉ hẹn một lần', dlg.calls('onRenderCamera').size == 2 && UI.timers.size == 1
UI.run_timers
check 'hết nhịp: gửi camera mới nhất', dlg.calls('onRenderCamera').size == 3 &&
      (dlg.calls('onRenderCamera').last['eye'][0] - 320 * 0.0254).abs < 1e-9
check 'nhịp gửi tối đa 60 lần / giây (trước: 10)', (D::VIEW_INTERVAL - 1.0 / 60).abs < 1e-9
D.view_sync = false
check 'tắt đồng bộ góc nhìn: gỡ observer camera', model.active_view.observers.empty?

# --- Đổi model (mở file khác): gửi đủ lại
other = SampleModel.build(chairs: 2)
$model = other
dlg.sent.clear
D.send_render_model(false)
check 'model khác: tự gửi đủ (có camera) và theo dõi model mới', dlg.calls('onRenderBegin').last['update'] == false &&
                                                               model.entities.observers.empty? && other.entities.observers.size == 1
D.stop_live
check 'đóng cửa sổ: gỡ hết observer', other.entities.observers.empty?

# --- Lỗi khi đọc: lần sau gửi đủ
D.send_render_model(true)
broken = other.entities.first
def broken.layer
  raise 'hỏng'
end
D.instance_variable_get(:@tracker).changes.owner('model')
dlg.sent.clear
D.send_render_model(false)
check 'lỗi khi đọc: báo onRenderError', dlg.calls('onRenderError').size == 1
check 'sau lỗi: lần sau gửi đủ', D.instance_variable_get(:@render_known).nil?
D.stop_live

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
