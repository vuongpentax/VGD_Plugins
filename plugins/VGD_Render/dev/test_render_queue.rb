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
  def self.start_timer(*); end
  def self.stop_timer(*); end
end

module Sketchup
  class << self
    attr_accessor :model
  end

  def self.active_model
    @model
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

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
