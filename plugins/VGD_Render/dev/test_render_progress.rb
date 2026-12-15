# encoding: UTF-8
# Đọc model cho chế độ Render từng lượt (0.20.0-beta.50): ModelExport::Job chia việc đọc thành nhiều lượt ngắn để SketchUp
# không đứng hình, giao diện kịp vẽ màn chờ và nhận nút Hủy; Dialog#send_render_model chạy các lượt bằng UI.start_timer.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_progress.rb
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

ME = VGD::Render::ModelExport
GW = VGD::Render::GlbWriter

# Model nhiều mặt rời ở gốc (một mesh rất lớn) và nhiều định nghĩa khác nhau.
def loose_model(loose, defs)
  items = []
  loose.times do |i|
    x = (i % 100) * 10.0
    y = (i / 100) * 10.0
    items << Sketchup::Face.new([[x, y, 0], [x + 9, y, 0], [x + 9, y + 9, 0], [x, y + 9, 0]], [0, 0, 1])
  end
  defs.times do |i|
    d = Sketchup::ComponentDefinition.new("Vật #{i}", Sketchup.box_faces(10 + i, 10, 10))
    items << Sketchup::ComponentInstance.new(d, Geom::Transformation.translation(i * 30, 0, 0))
  end
  Sketchup::Model.new(items)
end

# --- Job: đọc từng lượt ra đúng như đọc một mạch
model = SampleModel.build(chairs: 12)
data1, stats1, sent1 = ME.build(model)
job = ME::Job.new(model, {})
steps = 0
fracs = [job.progress]
until job.step(0) # hạn đã qua: mỗi lượt làm một phần nhỏ nhất rồi trả lại
  steps += 1
  fracs << job.progress
  break if steps > 100_000
end
data2, stats2, sent2 = job.result
check 'đọc từng lượt (mỗi lượt một phần nhỏ): nhiều lượt, ra GLB giống hệt đọc một mạch',
      steps > 5 && GW.build(**data1) == GW.build(**data2) && stats1 == stats2 && sent1 == sent2
check 'tiến độ tăng dần từ 0 tới 1', fracs.first.zero? && fracs.each_cons(2).all? { |a, b| b >= a } && job.progress == 1.0 &&
                                     fracs.all? { |f| f >= 0 && f <= 1 }
check 'đọc xong: done? đúng, lượt sau không làm gì', job.done? && job.step(0) == true
check 'ModelExport.build vẫn đọc một mạch (một lượt không hạn)', ME::Job.new(model, {}).step(nil) == true

# --- Một mesh rất lớn (mặt rời ở gốc) cũng chia lượt theo từng nhóm mặt
big = loose_model(1000, 3)
job = ME::Job.new(big, {})
job.step(0) until job.faces_total.positive? || job.done?
check 'đếm trước số mặt cần đọc (để tính phần trăm)', job.faces_total >= 1000 + 3 * 6
jumps = []
last = job.faces_done
until job.step(0)
  jumps << job.faces_done - last
  last = job.faces_done
end
check "mặt rời ở gốc (1000 mặt, một mesh): mỗi lượt đọc tối đa #{ME::FACE_BATCH} mặt",
      jumps.max <= ME::FACE_BATCH && jumps.count(&:positive?) >= 1000 / ME::FACE_BATCH && job.faces_done == 1000 + 3 * 6
d_big, s_big, = ME.build(big)
check 'mesh lớn đọc từng lượt ra GLB giống đọc một mạch', GW.build(**job.result[0]) == GW.build(**d_big) && job.result[1] == s_big

# --- LiveSync: chỉ đọc mesh đã đổi, số mặt cần đọc ít hơn
_d, _s, known = ME.build(model)
chair_def = model.definitions.find { |d| d.name == 'Ghế' }
partial = ME::Job.new(model, VGD::Render::ModelExport.invalidate(known, owners: [chair_def.entityID]))
partial.step(nil)
full_job = ME::Job.new(model, {})
full_job.step(nil)
check 'cập nhật LiveSync: số mặt cần đọc ít hơn đọc đủ', partial.faces_total < full_job.faces_total && partial.faces_done < full_job.faces_done

# --- Dialog: đọc chia lượt bằng hẹn giờ, màn chờ có tiến trình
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
check "mỗi lượt đọc tối đa #{D::RENDER_SLICE} giây rồi nhường SketchUp (vẽ màn chờ, nhận nút Hủy)", D::RENDER_SLICE <= 0.1

def run_all(limit = 10_000)
  n = 0
  until UI.timers.empty? || n > limit
    UI.run_timers
    n += 1
  end
  n
end

# Đọc một mạch để so.
D.send_render_model(true)
quick = dlg.calls('onRenderBegin').last
check 'model nhỏ (xong trong một lượt): gửi ngay như trước, không hẹn giờ', quick && UI.timers.empty? && !D.busy?
dlg.sent.clear

D.instance_variable_set(:@render_slice, 0) # test: mỗi lượt làm phần nhỏ nhất
D.send_render_model(true)
check 'đọc đủ chia lượt: chưa gửi model, báo tiến trình (đọc đủ hiện màn chờ ngay), hẹn lượt sau, đang bận (chặn Tải lại code)',
      dlg.calls('onRenderBegin').empty? && dlg.calls('onRenderProgress').size == 1 && dlg.calls('onRenderProgress')[0]['full'] == true &&
      UI.timers.size == 1 && D.busy?
rounds = run_all
progress = dlg.calls('onRenderProgress')
sliced = dlg.calls('onRenderBegin').last
check "chạy hết các lượt (#{rounds}): gửi model một lần, thống kê như đọc một mạch",
      dlg.calls('onRenderBegin').size == 1 && dlg.calls('onRenderEnd').size == 1 &&
      sliced['stats'].reject { |k, _| k == 'export_ms' || k == 'bytes' } == quick['stats'].reject { |k, _| k == 'export_ms' || k == 'bytes' } && !D.busy?
check 'tiến trình: khâu đọc, phần trăm tăng dần, có số mặt đã đọc / tổng, thời gian đã chạy',
      progress.size > 3 && progress.all? { |p| p['stage'] == 'read' && p['frac'].between?(0, 1) && p.key?('faces') && p.key?('total') && p.key?('ms') } &&
      progress.map { |p| p['frac'] }.each_cons(2).all? { |a, b| b >= a }
check 'lần đọc sau là cập nhật (đã có model)', !D.instance_variable_get(:@render_known).nil?

# --- Hủy giữa chừng: bỏ hết, khung render giữ nguyên, model SketchUp không đổi
dlg.sent.clear
before_items = model.entities.to_a.size
D.send_render_model(true)
UI.run_timers
UI.run_timers
D.cancel_render
run_all
check 'Hủy giữa lúc đọc: không gửi model nửa vời, báo đã hủy, hết bận, hết hẹn giờ',
      dlg.calls('onRenderBegin').empty? && dlg.calls('onRenderCancelled').size == 1 && !D.busy? && UI.timers.empty?
check 'Hủy: model SketchUp không đổi; lần sau phải đọc đủ', model.entities.to_a.size == before_items &&
                                                           D.instance_variable_get(:@render_known).nil?
dlg.sent.clear
face = chair_def.entities.find { |e| e.is_a?(Sketchup::Face) }
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
D.instance_variable_set(:@live_last, Time.now - 5)
run_all
check 'sau Hủy: sửa model không tự đọc lại cả file (chờ người dùng bấm Đồng bộ / Đọc model)',
      dlg.calls('onRenderBegin').empty? && dlg.calls('onRenderProgress').empty?
D.instance_variable_set(:@render_slice, nil)
D.sync_now
check 'bấm Đồng bộ sau Hủy: đọc đủ lại', dlg.calls('onRenderBegin').size == 1 && dlg.calls('onRenderBegin').last['update'] == false

# --- Hủy khi Ruby đã gửi xong (giao diện đang dựng khung): giao diện bỏ model đó, lần sau đọc đủ
dlg.sent.clear
D.cancel_render
check 'Hủy lúc giao diện đang dựng: Ruby quên mesh đã gửi (lần sau đọc đủ), không tự đọc lại',
      D.instance_variable_get(:@render_known).nil? && D.instance_variable_get(:@render_paused) == true && dlg.calls('onRenderBegin').empty?
D.send_render_model(true)

# --- Cập nhật LiveSync nhỏ: không hiện màn chờ
dlg.sent.clear
chair_def.entities.observers.first.onElementModified(chair_def.entities, face)
D.instance_variable_set(:@live_last, Time.now - 5)
run_all
check 'cập nhật LiveSync nhanh: gửi phần đổi, không hiện màn chờ', dlg.calls('onRenderBegin').size == 1 &&
                                                               dlg.calls('onRenderBegin').last['update'] == true && dlg.calls('onRenderProgress').empty?
check "cập nhật LiveSync chỉ hiện màn chờ khi đọc lâu hơn #{D::PROGRESS_AFTER} giây", D::PROGRESS_AFTER.between?(0.2, 1.0)

# --- Đóng cửa sổ giữa lúc đọc: dừng hẳn, không gửi gì nữa
dlg.sent.clear
D.instance_variable_set(:@render_slice, 0)
D.send_render_model(true)
UI.run_timers
D.drop_render_job
run_all
check 'đóng cửa sổ giữa lúc đọc: dừng đọc, hết bận, không gửi model', !D.busy? && dlg.calls('onRenderBegin').empty?
D.instance_variable_set(:@render_slice, nil)

# --- Lỗi giữa chừng (model đổi lúc đang đọc): báo lỗi, hết bận, lần sau đọc đủ
D.send_render_model(true)
dlg.sent.clear
D.instance_variable_set(:@render_slice, 0)
D.send_render_model(true)
UI.run_timers
broken = model.entities.find { |e| e.is_a?(Sketchup::ComponentInstance) && e.name == 'Ghế 12' }
def broken.layer
  raise 'đã xóa'
end
run_all
check 'lỗi giữa lúc đọc: báo onRenderError, hết bận, lần sau đọc đủ', dlg.calls('onRenderError').size == 1 && !D.busy? &&
                                                                      D.instance_variable_get(:@render_known).nil?
D.instance_variable_set(:@render_slice, nil)
D.stop_live

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
