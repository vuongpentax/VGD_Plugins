# encoding: UTF-8
# Vùng rải của chế độ Render (core/render_scatter.rb + ModelExport + Dialog, từ 0.20.0-beta.25): làm sạch (bộ dữ liệu
# chung với test JS), tạo từ nhóm đang chọn, sửa, bỏ trong một thao tác, xuất node vùng rải, callback của giao diện.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_scatter.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'render_sample_model'
require 'render_scatter'
require 'dialog'

module UI
  def self.start_timer(_seconds, _repeat, &_block)
    1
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

RS = VGD::Render::RenderScatter

# --- Bộ dữ liệu chung với test JS
shared = JSON.parse(File.read(File.join(__dir__, 'render_scatter_cases.json')))
shared['cases'].each_with_index do |c, i|
  check "bộ chung ##{i}: làm sạch khớp kết quả của JS", RS.clean(c['input']) == c['expected']
end
check 'giới hạn khớp JS (đọc từ anim/render_scatter.js)', begin
  js = File.read(File.expand_path('../runtime/vgd_render/anim/render_scatter.js', __dir__))
  RS::FIELDS.all? { |key, range| js.include?("#{key}: [#{range.join(', ')}]") } && js.include?("MAX_ITEMS = #{RS::MAX_ITEMS};")
end

# --- Tạo, sửa, bỏ
model = SampleModel.build(chairs: 2)
$model = model
lawn = Sketchup::Group.new(Sketchup::ComponentDefinition.new('Bãi cỏ', Sketchup.box_faces(40, 40, 1)), Geom::Transformation.new)
model.entities << lawn
chair = model.entities.to_a.find { |e| e.is_a?(Sketchup::ComponentInstance) && e.name.start_with?('Ghế') }
bad_selection = [[], [lawn, chair], [model.entities.to_a.find { |e| e.is_a?(Sketchup::Face) }]]
VGD::Render::RenderLights.place(model, 'point', [0, 1, 0], [0, 1, 0])
light = model.entities.to_a.last
bad_selection << [light]
bad_selection.each_with_index do |sel, i|
  model.selection.replace(sel)
  model.operations.clear
  bad = begin; RS.create(model, {}); false; rescue ArgumentError => e; e.message.include?('Hãy chọn đúng một nhóm'); end
  check "tạo: vùng chọn sai ##{i} (trống, hai thứ, một mặt, đèn) thì báo, không mở thao tác", bad && model.operations.empty?
end
model.selection.replace([lawn])
model.operations.clear
made = RS.create(model, 'items' => [{ 'id' => 'cay', 'name' => 'Cây', 'size' => [1, 3, 1] }], 'density' => 0.5)
check 'tạo: một thao tác có tên, ghi thiết lập đã làm sạch vào nhóm', made.equal?(lawn) && model.operations == [[:start, 'VGD Render: tạo vùng rải'], [:commit]] &&
                                                         RS.settings(lawn)['density'] == 0.5 && RS.settings(lawn)['items'][0]['id'] == 'cay'
model.operations.clear
RS.create(model, {})
check 'tạo lại trên vùng đã có: giữ thiết lập cũ, không thao tác', model.operations.empty? && RS.settings(lawn)['density'] == 0.5
check 'đọc: nhóm thường không phải vùng rải', RS.settings(chair).nil? && RS.settings(model.entities.to_a.first).nil?
model.operations.clear
data = RS.write(model, lawn.persistent_id, 'density' => 30, 'scaleMin' => 200, 'scaleMax' => 50, 'rotate' => false)
check 'sửa: kẹp giới hạn, một thao tác, trả thiết lập đã ghi', data['density'] == 20 && data['scaleMax'] == 200 && data['rotate'] == false &&
                                                   data['items'] == [] && model.operations == [[:start, 'VGD Render: sửa vùng rải'], [:commit]] &&
                                                   RS.settings(lawn) == data
bad = begin; RS.write(model, chair.persistent_id, {}); false; rescue ArgumentError => e; e.message.include?('Không thấy vùng rải'); end
check 'sửa nhóm không phải vùng rải: báo', bad
lawn.set_attribute(RS::DICT, RS::KEY, '{hỏng')
check 'JSON hỏng: về mặc định (vẫn là vùng rải)', RS.settings(lawn) == RS.defaults
RS.write(model, lawn.persistent_id, 'density' => 1)

# --- Xuất: node vùng rải có extras và vẫn có hình
data, stats, = VGD::Render::ModelExport.build(model)
glb = VGD::Render::GlbWriter.build(**data)
doc = JSON.parse(glb[20, glb[12, 4].unpack1('V')])
node = doc['nodes'].find { |n| n['extras'] && n['extras']['scatter'] }
check 'xuất: node vùng rải có extras.scatter, pid; vẫn xuất mặt của nhóm',
      node && node['extras']['pid'] == lawn.persistent_id && node['extras']['scatter']['density'] == 1 && stats['scatter'] == 1 &&
      (node['children'] || []).any? { |c| doc['nodes'][c]['mesh'] }

# --- Dialog
module Sketchup
  def self.active_model
    $model
  end
end
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.render_mode(true)
D.send_render_model(true)
table = model.entities.to_a.find { |e| e.is_a?(Sketchup::Group) && e.definition.name == 'Bàn' }
model.selection.replace([table])
dlg.sent.clear
D.add_render_scatter('settings' => { 'density' => 3 })
out = dlg.calls('onRenderScatterResult')
check 'tạo từ giao diện: báo pid, gửi lại model', out == [{ 'pid' => table.persistent_id }] && RS.settings(table)['density'] == 3 &&
                                              dlg.sent.any? { |line| line.start_with?('onRenderBegin') } && !D.busy?
model.selection.clear
dlg.sent.clear
D.add_render_scatter('settings' => {})
out = dlg.calls('onRenderScatterResult')
check 'tạo khi không chọn gì: báo lỗi', out.size == 1 && out[0]['error'].start_with?('Không tạo được vùng rải: Hãy chọn')
dlg.sent.clear
D.save_render_scatter('pid' => table.persistent_id, 'seq' => 4, 'settings' => { 'density' => 7, 'seed' => 12 })
out = dlg.calls('onRenderScatterSaved')
check 'lưu từ giao diện: trả seq và thiết lập', out.size == 1 && out[0]['seq'] == 4 && out[0]['settings']['seed'] == 12 && RS.settings(table)['density'] == 7
dlg.sent.clear
D.save_render_scatter('pid' => 999_999, 'seq' => 5, 'settings' => {})
out = dlg.calls('onRenderScatterSaved')
check 'lưu lỗi: trả pid, seq, lỗi', out.size == 1 && out[0]['seq'] == 5 && out[0]['error'].include?('Không lưu được vùng rải')
dlg.sent.clear
D.delete_render_scatter('pid' => table.persistent_id)
check 'bỏ từ giao diện: xóa thuộc tính, giữ nhóm, gửi lại model', RS.settings(table).nil? && model.entities.to_a.include?(table) &&
                                                       dlg.calls('onRenderScatterResult') == [{}] && dlg.sent.any? { |line| line.start_with?('onRenderBegin') }
dlg.sent.clear
D.delete_render_scatter('pid' => table.persistent_id)
check 'bỏ lần hai: báo lỗi', dlg.calls('onRenderScatterResult')[0]['error'].include?('Không bỏ được vùng rải')

puts
puts "#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
