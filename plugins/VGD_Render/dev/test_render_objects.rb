# encoding: UTF-8
# Chọn đối tượng SketchUp trong khung render (core/render_objects.rb + Dialog, từ 0.20.0-beta.31): tìm đối tượng ngoài
# cùng theo persistent_id, thông tin hiện ở Thuộc tính, chọn đối tượng đó trong SketchUp (chỉ khi không đang sửa bên trong
# một nhóm). Chạy từ plugins/VGD_Render: ruby dev/test_render_objects.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'fake_observers'

module UI
  @timers = []
  class << self
    attr_reader :timers
  end

  def self.savepanel(*); nil; end

  def self.start_timer(_seconds, _repeat, &block)
    @timers << block
    @timers.size
  end
  def self.stop_timer(*); end
end

module Sketchup
  Box = Struct.new(:width, :height, :depth)
  Layer = Struct.new(:name)
  Material = Struct.new(:display_name)

  class ComponentDefinition
    attr_reader :name, :count_used_instances

    def initialize(name, count)
      @name = name
      @count_used_instances = count
    end
  end

  class ComponentInstance
    attr_accessor :name, :layer, :material
    attr_reader :definition, :bounds, :persistent_id

    def initialize(pid, definition, bounds, name: '', layer: Layer.new('Layer0'), material: nil)
      @persistent_id = pid
      @definition = definition
      @bounds = bounds
      @name = name
      @layer = layer
      @material = material
    end
  end

  class Group < ComponentInstance; end

  class Face
    attr_reader :persistent_id

    def initialize(pid)
      @persistent_id = pid
    end
  end

  class Selection
    attr_reader :items

    def initialize
      @items = []
    end

    def clear
      @items.clear
    end

    def add(*entities)
      @items.concat(entities.flatten)
    end

    def to_a
      @items.dup
    end

    def observers
      @observers ||= []
    end

    def add_observer(observer)
      observers << observer
    end

    def remove_observer(observer)
      observers.delete(observer)
    end
  end

  class FakeModel
    attr_accessor :active_path
    attr_reader :entities, :selection

    def initialize(entities)
      @entities = entities
      @selection = Selection.new
      @active_path = nil
    end

    def path; ''; end
  end

  class << self
    attr_accessor :model
  end

  def self.active_model
    @model
  end
end

require 'dialog'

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

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

RObj = VGD::Render::RenderObjects
D = VGD::Render::Dialog

chair_def = Sketchup::ComponentDefinition.new('Ghế', 14)
chair = Sketchup::ComponentInstance.new(501, chair_def, Sketchup::Box.new(18, 20, 22), name: 'Ghế 1',
                                                                                      layer: Sketchup::Layer.new('Nội thất'))
table_def = Sketchup::ComponentDefinition.new('Group#3', 1)
table = Sketchup::Group.new(502, table_def, Sketchup::Box.new(60, 30, 28.5), material: Sketchup::Material.new('Gỗ sồi'))
face = Sketchup::Face.new(503)
model = Sketchup::FakeModel.new([face, chair, table])
Sketchup.model = model

check 'tìm đối tượng ngoài cùng theo persistent_id', RObj.find(model, 501).equal?(chair) && RObj.find(model, 502).equal?(table)
check 'không tìm mặt rời, id không có, id sai kiểu', RObj.find(model, 503).nil? && RObj.find(model, 999).nil? &&
                                                   RObj.find(model, '501').nil? && RObj.find(model, nil).nil?
info = RObj.info(chair)
check 'thông tin component: tên, loại, định nghĩa, tag, vật liệu, kích thước mm (đỏ × xanh lá × xanh dương), số bản',
      info == { 'pid' => 501, 'name' => 'Ghế 1', 'kind' => 'component', 'definition' => 'Ghế', 'tag' => 'Nội thất', 'material' => '',
                'size' => [457, 508, 559], 'copies' => 14 }
tinfo = RObj.info(table)
check 'thông tin nhóm: chưa đặt tên thì tên rỗng, tag Untagged thì rỗng, có vật liệu', tinfo['kind'] == 'group' && tinfo['name'] == '' &&
                                                                                    tinfo['tag'] == '' && tinfo['material'] == 'Gỗ sồi' &&
                                                                                    tinfo['size'] == [1524, 762, 724]

dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.render_object_info('pid' => 501)
check 'xin thông tin: trả về đúng đối tượng, chưa đổi phần chọn của SketchUp', dlg.calls('onRenderObject').last == info &&
                                                                               model.selection.items.empty?
D.render_object_info('pid' => 999)
gone = dlg.calls('onRenderObject').last
check 'đối tượng không còn: báo lỗi kèm pid', gone['pid'] == 999 && gone['error'].to_s.include?('không còn')
model.selection.add(face)
D.render_object_select('pid' => 502)
check 'chọn trong SketchUp: bỏ phần chọn cũ, chọn đúng đối tượng, báo đã chọn', model.selection.items == [table] &&
                                                                                dlg.calls('onRenderObject').last == tinfo.merge('selected' => true)
model.active_path = [table]
D.render_object_select('pid' => 501)
inside = dlg.calls('onRenderObject').last
check 'đang sửa bên trong một nhóm: không đổi phần chọn, báo cách làm', model.selection.items == [table] &&
                                                                       inside['pid'] == 501 && inside['error'].to_s.include?('Esc')
model.active_path = nil
D.render_object_select('pid' => 999)
check 'chọn đối tượng không còn: không đổi phần chọn, báo lỗi', model.selection.items == [table] &&
                                                               dlg.calls('onRenderObject').last['error'].to_s.include?('không còn')

# --- Chọn nhiều (0.20.0-beta.42): nút Chọn trong SketchUp gửi cả danh sách; chọn đủ các đối tượng còn trong model.
model.selection.clear
D.render_object_select('pid' => 502, 'pids' => [501, 502])
many = dlg.calls('onRenderObject').last
check 'chọn nhiều trong SketchUp: chọn đủ cả hai theo thứ tự, trả thông tin đối tượng chính, số đã chọn',
      model.selection.items == [chair, table] && many == tinfo.merge('selected' => true, 'count' => 2)
model.selection.clear
D.render_object_select('pid' => 501, 'pids' => [501, 999])
part = dlg.calls('onRenderObject').last
check 'chọn nhiều có đối tượng không còn: chọn phần còn, báo thiếu', model.selection.items == [chair] &&
                                                                     part == info.merge('selected' => true, 'count' => 1, 'missing' => 1)
D.render_object_select('pid' => 501, 'pids' => 'xấu')
check 'danh sách sai kiểu: chỉ chọn đối tượng chính', model.selection.items == [chair] &&
                                                     dlg.calls('onRenderObject').last == info.merge('selected' => true)
D.render_object_select('pid' => 501, 'pids' => [501] + (1..600).to_a)
check 'danh sách quá dài (hơn 500): chỉ chọn đối tượng chính', model.selection.items == [chair]

# --- Chọn hai chiều (0.20.0-beta.34, chọn nhiều từ beta.42): chọn trong SketchUp thì báo khung render pid các đối tượng ngoài cùng.
model.selection.clear
check 'SketchUp không chọn gì: danh sách rỗng', RObj.selected_pids(model) == []
model.selection.add(chair)
check 'chọn đúng một nhóm / component: pid của nó', RObj.selected_pids(model) == [501]
model.selection.add(table)
check 'chọn nhiều: đủ pid theo thứ tự chọn', RObj.selected_pids(model) == [501, 502]
model.selection.clear
model.selection.add(face)
check 'chọn mặt rời: danh sách rỗng', RObj.selected_pids(model) == []
model.selection.add(chair)
check 'chọn mặt rời cùng component: chỉ pid component', RObj.selected_pids(model) == [501]
model.selection.clear
model.selection.add(face)
model.active_path = [table]
check 'đang sửa bên trong một nhóm, có chọn: pid nhóm ngoài cùng đang mở', RObj.selected_pids(model) == [502]
model.selection.clear
check 'đang sửa bên trong một nhóm, không chọn gì: danh sách rỗng', RObj.selected_pids(model) == []
model.active_path = nil

tracker = Struct.new(:model) { def stop; end }.new(model)
D.instance_variable_set(:@tracker, tracker)
D.instance_variable_set(:@render_on, true)
D.watch_selection
watcher = model.selection.observers.first
check 'khung Render đang mở: theo dõi lựa chọn của SketchUp (một observer)', model.selection.observers.size == 1
D.watch_selection
check 'gọi lại không thêm observer thứ hai', model.selection.observers.size == 1
UI.timers.clear
model.selection.add(chair)
watcher.onSelectionAdded(model.selection, chair)
watcher.onSelectionBulkChange(model.selection)
check 'SketchUp báo nhiều lần liền: gom một lần gửi (hẹn giờ một lần), chưa gửi ngay', UI.timers.size == 1 &&
                                                                                      dlg.calls('onRenderSelection').empty?
UI.timers.shift.call
check 'hết giờ: gửi khung render đúng pid', dlg.calls('onRenderSelection').last == { 'pid' => 501, 'pids' => [501] }
watcher.onSelectionBulkChange(model.selection)
UI.timers.shift.call
check 'lựa chọn không đổi: không gửi lại', dlg.calls('onRenderSelection').size == 1
model.selection.add(table)
watcher.onSelectionAdded(model.selection, table)
UI.timers.shift.call
check 'thêm một đối tượng vào phần chọn: gửi cả hai', dlg.calls('onRenderSelection').last == { 'pid' => 501, 'pids' => [501, 502] }
model.selection.clear
watcher.onSelectionCleared(model.selection)
UI.timers.shift.call
check 'bỏ chọn trong SketchUp: gửi danh sách rỗng', dlg.calls('onRenderSelection').last == { 'pid' => nil, 'pids' => [] }
D.instance_variable_set(:@render_on, false)
model.selection.add(table)
watcher.onSelectionAdded(model.selection, table)
UI.timers.shift.call if UI.timers.any?
check 'đã tắt khung Render: không gửi', dlg.calls('onRenderSelection').size == 3
D.watch_selection
check 'tắt khung Render: gỡ observer', model.selection.observers.empty?
D.instance_variable_set(:@render_on, true)
D.watch_selection
D.stop_live
check 'dừng theo dõi model (đóng cửa sổ): gỡ observer', model.selection.observers.empty?

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
