# encoding: UTF-8
# Thiết lập theo Scene (từ 0.20.0-beta.51, như danh sách Scene của D5: mỗi góc nhìn / Scene lưu môi trường và hậu kỳ
# riêng). core/render_look.rb + render_views.rb + render_env.rb + render_queue.rb + Dialog: làm sạch, lưu theo góc nhìn
# đã lưu (trong danh sách) và theo Scene SketchUp (thuộc tính của Scene), cách lưu (Lưu riêng / Áp cho tất cả), ảnh HDRI
# mà Scene dùng không bị xóa khi đổi môi trường chung, hàng chờ giữ thiết lập của từng việc.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_look.rb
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

def raises?
  yield
  false
rescue ArgumentError
  true
end

RL = VGD::Render::RenderLook
RV = VGD::Render::RenderViews
RE = VGD::Render::RenderEnv
RQ = VGD::Render::RenderQueue
HDR = 'data:image/vnd.radiance;base64,Iz9SQURJQU5DRQ=='.freeze

# --- Làm sạch một bộ thiết lập: môi trường (như RenderEnv.clean), phơi sáng và mặt cắt gần (bảng Camera).
look = RL.clean('env' => { 'sun' => { 'follow' => false, 'hour' => 9 }, 'fog' => { 'on' => true } }, 'exposure' => 1.23456, 'clip' => 2)
check 'làm sạch: môi trường làm sạch như RenderEnv, phơi sáng làm tròn, mặt cắt số thực',
      look['env'] == RE.clean('sun' => { 'follow' => false, 'hour' => 9 }, 'fog' => { 'on' => true }) &&
      look['exposure'] == 1.235 && look['clip'] == 2.0
check 'làm sạch: phơi sáng và mặt cắt ngoài khoảng thì kẹp, sai kiểu thì 0',
      RL.clean('env' => {}, 'exposure' => 9, 'clip' => -1).values_at('exposure', 'clip') == [3.0, 0.0] &&
      RL.clean('env' => {}, 'exposure' => 'x', 'clip' => Float::NAN).values_at('exposure', 'clip') == [0.0, 0.0] &&
      RL.clean('env' => {}, 'clip' => 50)['clip'] == 20.0
check 'làm sạch: không phải Hash hoặc thiếu env thì nil (không đoán)',
      RL.clean(nil).nil? && RL.clean('x').nil? && RL.clean('exposure' => 1).nil? && RL.clean('env' => 'x').nil?

# --- Góc nhìn đã lưu giữ thiết lập trong danh sách.
good = { 'id' => 'v1', 'name' => 'Bếp', 'eye' => [1, 2, 3], 'target' => [0, 1.5, 0], 'fov' => 45, 'two_point' => false }
raw_look = { 'env' => { 'sky' => { 'mode' => 'sunset' } }, 'exposure' => 0.5, 'clip' => 0 }
cleaned = RV.clean([good.merge('look' => raw_look), good.merge('id' => 'v2', 'look' => 'hỏng'), good.merge('id' => 'v3')])
check 'góc nhìn: giữ thiết lập hợp lệ (đã làm sạch), thiết lập sai thì bỏ riêng phần đó, góc cũ không có thì thôi',
      cleaned.size == 3 && cleaned[0]['look'] == RL.clean(raw_look) && !cleaned[1].key?('look') && !cleaned[2].key?('look')

model = SampleModel.build(chairs: 1)
model.pages << Sketchup::Page.new('Phòng khách', Sketchup::Camera.new([0, 0, 50], [100, 0, 50], fov: 50.0))
model.pages << Sketchup::Page.new('Chỉ đổi tag', Sketchup::Camera.new, use_camera: false)
scenes = model.pages.to_a

# --- Scene SketchUp: thiết lập trong thuộc tính của Scene (mục VGD_Render, khóa render_look, JSON).
check 'Scene chưa có thiết lập: look nil (dùng thiết lập chung như trước)', RV.pages(model).all? { |p| p['look'].nil? }
scenes[1].set_attribute('VGD_Render', 'render_look', '{hỏng')
check 'Scene có JSON hỏng: look nil, không lỗi', RV.pages(model)[1]['look'].nil?
model.operations.clear
RL.set_page_look(model, 'su-0', 'Phòng khách', raw_look)
check 'lưu thiết lập Scene: ghi JSON đã làm sạch vào Scene trong một thao tác (Ctrl+Z được), không đổi camera',
      JSON.parse(scenes[0].get_attribute('VGD_Render', 'render_look')) == RL.clean(raw_look) &&
      model.operations == [[:start, 'VGD Render: thiết lập Scene'], [:commit]] && scenes[0].use_camera? &&
      RV.pages(model)[0]['look'] == RL.clean(raw_look)
RL.set_page_look(model, 'su-1', 'Chỉ đổi tag', raw_look)
RL.set_page_look(model, 'su-1', 'Chỉ đổi tag', nil)
check 'bỏ thiết lập Scene (nil): xóa thuộc tính', scenes[1].get_attribute('VGD_Render', 'render_look').nil?
refused = [['su-0', 'Tên khác', raw_look], ['su-9', 'Phòng khách', raw_look], ['x', 'Phòng khách', raw_look],
           ['su-0', 'Phòng khách', 'hỏng']].map { |args| raises? { RL.set_page_look(model, *args) } }
check 'lưu thiết lập Scene: từ chối Scene đã đổi / không còn / id sai / thiết lập sai, không ghi gì',
      refused.all? && RV.pages(model)[0]['look'] == RL.clean(raw_look)

# --- Cách lưu: Lưu riêng từng scene (mặc định, như D5) / Áp cho tất cả.
check 'cách lưu: model chưa chọn thì Lưu riêng', RL.mode(model) == 'separate' && RV.payload(model)['mode'] == 'separate'
model.operations.clear
RL.set_mode(model, 'all')
check 'chọn Áp cho tất cả: ghi vào model trong một thao tác, danh sách góc nhìn gửi kèm',
      RL.mode(model) == 'all' && RV.payload(model)['mode'] == 'all' &&
      model.operations == [[:start, 'VGD Render: cách lưu Scene'], [:commit]]
RL.set_mode(model, 'separate')
check 'về Lưu riêng: xóa thuộc tính (model như chưa chọn)', model.get_attribute('VGD_Render', 'render_scene_mode').nil?
check 'cách lưu lạ: từ chối', raises? { RL.set_mode(model, 'khác') } && RL.mode(model) == 'separate'
model.set_attribute('VGD_Render', 'render_scene_mode', 'lạ')
check 'giá trị lạ trong model: đọc là Lưu riêng', RL.mode(model) == 'separate'
model.delete_attribute('VGD_Render', 'render_scene_mode')

# --- Ảnh HDRI mà thiết lập theo Scene dùng: không bị xóa khi đổi môi trường chung.
hdri_look = ->(id) { { 'env' => { 'sky' => { 'mode' => 'hdri', 'hdri' => id, 'hdriName' => "#{id}.hdr" } } } }
RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih1' } }, 'ih1' => HDR)
RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih2' } }, 'ih2' => HDR)
RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih3' } }, 'ih3' => HDR)
RV.write(model, [good.merge('look' => hdri_look.call('ih1'))])
RL.set_page_look(model, 'su-0', 'Phòng khách', hdri_look.call('ih2'))
RQ.write(model, [{ 'kind' => 'image', 'file' => File.expand_path('a.png', Dir.pwd), 'width' => 100, 'height' => 100,
                   'settings' => {}, 'view' => { 'eye' => [0, 0, 0], 'target' => [1, 0, 0], 'fov' => 50 },
                   'look' => hdri_look.call('ih3') }])
check 'ảnh HDRI đang dùng theo Scene: gom từ góc nhìn đã lưu, Scene SketchUp và hàng chờ',
      RL.hdri_ids(model).sort == %w[ih1 ih2 ih3]
RE.write(model, { 'sky' => { 'mode' => 'studio' } }, {}, RL.hdri_ids(model))
check 'RenderEnv.write giữ ảnh có trong danh sách giữ lại',
      %w[ih1 ih2 ih3].all? { |id| RE.hdri(model, id) == HDR }
RE.write(model, { 'sky' => { 'mode' => 'studio' } })
check 'không có danh sách giữ lại: như trước, chỉ giữ ảnh của môi trường chung', RE.hdri(model, 'ih1').nil?

# --- Hàng chờ: mỗi việc giữ thiết lập lúc thêm (Lưu riêng); video giữ thiết lập của từng góc bay qua.
item = { 'kind' => 'video', 'file' => File.expand_path('v.mp4', Dir.pwd), 'width' => 64, 'height' => 64, 'settings' => {},
         'view' => { 'eye' => [0, 0, 0], 'target' => [1, 0, 0], 'fov' => 50 }, 'seconds' => 2,
         'cams' => [{ 'eye' => [0, 0, 0], 'target' => [1, 0, 0], 'fov' => 50, 'look' => raw_look },
                    { 'eye' => [1, 0, 0], 'target' => [2, 0, 0], 'fov' => 50, 'look' => 'hỏng' }],
         'look' => raw_look }
q = RQ.clean([item, item.merge('look' => 'hỏng')])
check 'hàng chờ: thiết lập của việc và của từng góc video làm sạch, sai thì bỏ phần đó, việc vẫn giữ',
      q.size == 2 && q[0]['look'] == RL.clean(raw_look) && !q[1].key?('look') &&
      q[0]['cams'][0]['look'] == RL.clean(raw_look) && !q[0]['cams'][1].key?('look')
old = RQ.clean([item.reject { |k, _| k == 'look' }])
check 'hàng chờ cũ (chưa có thiết lập): giữ nguyên, không thêm', old.size == 1 && !old[0].key?('look')

# --- Dialog: lưu cách lưu, lưu thiết lập Scene, đổi môi trường giữ ảnh của Scene.
module Sketchup
  def self.active_model
    $model
  end
end
$model = model
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.save_scene_mode('mode' => 'all')
out = dlg.calls('onRenderViews')
check 'Dialog: chọn cách lưu, gửi lại danh sách kèm cách lưu', out.size == 1 && out[0]['mode'] == 'all' && !D.busy?
dlg.sent.clear
D.save_scene_mode('mode' => 'lạ')
out = dlg.calls('onRenderViews')
check 'Dialog: cách lưu lạ thì báo lỗi, giữ cách cũ', out.size == 1 && out[0]['error'] && out[0]['mode'] == 'all'
D.save_scene_mode('mode' => 'separate')

dlg.sent.clear
D.save_page_look('id' => 'su-1', 'name' => 'Chỉ đổi tag', 'look' => raw_look)
out = dlg.calls('onRenderViews')
check 'Dialog: lưu thiết lập Scene rồi gửi lại danh sách kèm lời báo (Ctrl+Z)',
      out.size == 1 && out[0]['pages'][1]['look'] == RL.clean(raw_look) && out[0]['message'].include?('Ctrl+Z') && !D.busy?
dlg.sent.clear
D.save_page_look('id' => 'su-1', 'name' => 'Đã đổi', 'look' => raw_look)
out = dlg.calls('onRenderViews')
check 'Dialog: Scene đã đổi thì báo lỗi, gửi lại bản trong model', out.size == 1 && out[0]['error'].to_s.include?('Scene')

RE.write(model, { 'sky' => { 'mode' => 'hdri', 'hdri' => 'ih1' } }, 'ih1' => HDR)
RV.write(model, [good.merge('look' => hdri_look.call('ih1'))])
D.save_render_env('settings' => { 'sky' => { 'mode' => 'studio' } }, 'seq' => 3)
check 'Dialog: đổi môi trường chung không xóa ảnh HDRI mà góc nhìn đã lưu còn dùng', RE.hdri(model, 'ih1') == HDR
RV.write(model, [good])
D.save_render_env('settings' => { 'sky' => { 'mode' => 'clear' } }, 'seq' => 4)
check 'Dialog: hết ai dùng thì lần lưu môi trường sau mới xóa ảnh', RE.hdri(model, 'ih1').nil?

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
