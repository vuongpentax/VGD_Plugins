require 'tmpdir'
ENV['VGD_BIM_DATA_DIR'] ||= Dir.mktmpdir('vgd_bim_dialog') # không ghi vào thư mục dữ liệu thật khi chạy riêng
ROOT = ARGV[0] || File.expand_path('../runtime/vgd_bim', __dir__)
$fails = 0
def ok(name, cond); puts(cond ? "PASS  #{name}" : "FAIL  #{name}"); $fails += 1 unless cond; end
module Sketchup
  class SelectionObserver; end
  class Group; end; class ComponentInstance < Group; end; class Face; end
  def self.read_default(*); nil; end
  def self.write_default(*); true; end
  def self.active_model; $model; end
end
module VGD; module BIM; def self.log(m); end
  module Data
    def self.supported?(e); e.is_a?(Sketchup::Group); end
    def self.write(entity, values, source); $writes << [entity, values, source]; end
    def self.source(entity); $vgd_data.key?(entity) ? 'VGD' : 'RAW'; end
    def self.read(entity); $vgd_data.fetch(entity, {}); end
    def self.has_data?(entity); $vgd_data.key?(entity); end
    # Như Data.transaction thật: một bước hoàn tác cho cả khối
    def self.transaction(model, name = nil); $transactions << name; yield; end
  end
  module Scanner; end
  module Tags
    GROUPS = ['Phần thô'].freeze
    def self.load; [{'name' => 'Trong bộ'}, {'name' => '000 CUA'}]; end
    def self.key(n); n.to_s.downcase; end
    def self.migrate_group(group); group.to_s; end
    # Như Tags.normalize_name / layer_for thật (đã có test riêng trong test_tags.rb)
    def self.normalize_name(n)
      t = n.to_s.strip
      raise ArgumentError, 'Hãy chọn một tag.' if t.empty?
      raise ArgumentError, 'Tên "Untagged" không dùng để gán.' if t.downcase == 'untagged'
      t
    end
    def self.layer_for(model, name); t = normalize_name(name); model.layers.find { |l| l.name == t } || model.layers.add(t); end
  end
  module UI; end
end; end
$transactions = []
$writes = []
$vgd_data = {}
require File.join(ROOT, 'core/settings')
%w[core/measure core/schema core/formula core/quantity core/custom_columns core/vgd_id core/object_code core/material_library core/check_rules core/snapshots core/bridge core/levels core/room_openings core/rooms core/opening_probe core/room_detect core/room_detect_probe core/room_volume core/sheet_lock].each { |f| require File.join(ROOT, f) }
require File.join(ROOT, 'core/preset')
require File.join(ROOT, 'core/geometry')
require File.join(ROOT, 'core/view_fit')
require File.join(ROOT, 'core/table')
require File.join(ROOT, 'core/data_bridge')
require File.join(ROOT, 'core/rename')
require File.join(ROOT, 'ui/dialog')
D = VGD::BIM::UI::Dialog

row = {index: 0, entity_type: 'Nhóm', definition: 'Tủ', name: 'Tủ bếp A', description: 'Gỗ sồi',
       lenX: 1200.0, lenY: 600.0, lenZ: 800.0, areaXZ: 0.96, areaXY: 0.72, areaFace: 2.1,
       volume: 0.576, tag: 'Tủ', tag_group: 'Đồ rời', material: 'Gỗ', status: 'new', quantity: 1}
LogicModel = Struct.new(:path) # file SketchUp giả: trạng thái bảng nằm trong settings.json cạnh file
logic_model = LogicModel.new(File.join(Dir.mktmpdir('vgd_bim_skp_logic'), 'nha.skp'))
d = D.allocate
d.instance_variable_set(:@model, logic_model)
d.instance_variable_set(:@table_rows, [row])
d.instance_variable_set(:@table_records, [{path: [], entity: :e}])
d.instance_variable_set(:@outline_field, 'instance')
lbl = ->(f) { d.instance_variable_set(:@outline_field, f); d.outline_label(d.instance_variable_get(:@table_records)[0]) }
ok('ô Tên: chỉ hiện tên', lbl.('instance') == 'Tủ bếp A')
ok('ô Mô tả: chỉ hiện mô tả', lbl.('description') == 'Gỗ sồi')
ok('ô Rộng: có đơn vị mm', lbl.('lenX') == '1200 mm')
ok('ô (X)x(Z): ghép hai cạnh', lbl.('lenXZ') == '1200 x 800 mm')
VGD::BIM::Table.save_view_state({'settings' => {'length_unit' => 'cm', 'length_digits' => 1}}, logic_model)
ok('đơn vị cm trong preset: nhãn khung đổi theo (120 x 80 cm)', lbl.('lenXZ') == '120 x 80 cm' && lbl.('lenX') == '120 cm' && lbl.('lenXYZ') == '120 x 60 x 80 cm')
VGD::BIM::Table.save_view_state({'settings' => {'length_unit' => 'm', 'length_digits' => 2}}, logic_model)
ok('đơn vị m, 2 số lẻ: 1.2 x 0.8 m', lbl.('lenXZ') == '1.2 x 0.8 m')
VGD::BIM::Table.save_view_state({'settings' => {'length_unit' => 'ft', 'length_digits' => 2}}, logic_model)
ok('đơn vị ft: 3.94 x 2.62 ft', lbl.('lenXZ') == '3.94 x 2.62 ft')
VGD::BIM::Table.save_view_state({'preset' => 'x'}, logic_model)
ok('ô thể tích: m³', lbl.('volume') == '0.576 m³')
ok('ô tình trạng: nhãn tiếng Việt', lbl.('status') == 'Mới')
ok('không chọn ô: hiện cả dòng', lbl.(nil) == 'Tủ bếp A · Gỗ sồi · Mới · Tủ')

# Bấm vùng trống trong SketchUp: bảng giữ nguyên, chỉ bỏ đánh dấu
calls = []
d.define_singleton_method(:emit) { |ev, payload| calls << [ev, payload] }
d.define_singleton_method(:show_outline) { calls << [:outline] }
d.define_singleton_method(:table_build) { calls << [:build] }
d.define_singleton_method(:table_scan_selection!) { calls << [:scan] }
d.define_singleton_method(:highlight_selection) { calls << [:hl] }
d.instance_variable_set(:@table_picks, [:e])
class FakeSel; attr_accessor :items; def initialize; @items = []; end; def to_a; @items; end; end
class FakeModel; attr_reader :selection; def initialize; @selection = FakeSel.new; end; end
$model = FakeModel.new
d.instance_variable_set(:@model, $model)
d.table_selection_changed
ok('bấm vùng trống: không quét lại, không làm mới bảng', calls.none? { |c| c[0] == :build || c[0] == :scan })
ok('bấm vùng trống: bỏ đánh dấu dòng', calls.include?([:emit, 'highlight'] ) || calls.any? { |c| c[0] == 'highlight' && c[1] == {indexes: []} })
ok('bấm vùng trống: xóa đánh dấu chọn', d.instance_variable_get(:@table_picks).nil?)

# Chọn lại đối tượng sau đó: phải quét lại và làm mới bảng
calls.clear
ent = Sketchup::Group.allocate; def ent.valid?; true; end
$model.selection.items = [ent]
d.table_selection_changed
ok('chọn lại đối tượng: quét và làm mới bảng', calls.any? { |c| c[0] == :build } && calls.any? { |c| c[0] == :scan })

# Khung đánh dấu bằng lớp phủ (SketchUp 2023+): đăng ký một lần, dùng lại, ẩn khi bỏ chọn, gỡ khi đóng; lỗi thì quay về công cụ cũ
class FakeOverlay
  attr_reader :shown, :hidden
  def initialize; @shown = []; @hidden = 0; end
  def show_shapes(points, **options); @shown << [points, options]; end
  def hide_shapes; @hidden += 1; end
  def enabled=(value); @enabled = value; end
end
VGD::BIM::UI.const_set(:BoundsOverlay, FakeOverlay)
class FakeOverlays
  attr_reader :added, :removed
  attr_accessor :fail
  def initialize; @added = []; @removed = []; end
  def add(overlay); raise 'không thêm được lớp phủ' if @fail; @added << overlay; overlay; end
  def remove(overlay); @removed << overlay; end
end
class FakeView; attr_reader :invalidated; def initialize; @invalidated = 0; end; def invalidate; @invalidated += 1; end; end
class FakeModelWithOverlays
  attr_reader :overlays, :active_view
  def initialize; @overlays = FakeOverlays.new; @active_view = FakeView.new; end
end
om = FakeModelWithOverlays.new
od = D.allocate
od.instance_variable_set(:@model, om)
od.instance_variable_set(:@isolated, [])
ok('có lớp phủ: dùng lớp phủ thay vì công cụ', od.overlay_available?)
ok('hiện khung bằng lớp phủ: trả về true', od.show_overlay([[0, 0, 0]], 'Tủ', [0, 0, 0], [], -> { true }, -> {}) == true)
od.show_overlay([[1, 1, 1]], 'Tủ 2', [1, 1, 1], [], -> { true }, -> {})
ok('lớp phủ chỉ đăng ký một lần, lần sau dùng lại', om.overlays.added.size == 1 && om.overlays.added[0].shown.size == 2)
ok('vẽ lại viewport sau khi đặt khung', om.active_view.invalidated >= 2)
od.release_preview
ok('bỏ chọn: lớp phủ ẩn đi nhưng vẫn đăng ký', om.overlays.added[0].hidden == 1 && om.overlays.removed.empty?)
od.cleanup_table_view
ok('đóng cửa sổ: gỡ lớp phủ khỏi model', om.overlays.removed == om.overlays.added)
fm = FakeModelWithOverlays.new
fm.overlays.fail = true
fd = D.allocate
fd.instance_variable_set(:@model, fm)
fd.instance_variable_set(:@isolated, [])
ok('lớp phủ lỗi: trả về false để dùng công cụ cũ', fd.show_overlay([[0, 0, 0]], 'Tủ', [0, 0, 0], [], -> { true }, -> {}) == false)
ok('lớp phủ đã lỗi thì không thử lại', !fd.overlay_available?)

# Đổi tên hàng loạt: xem trước, áp dụng trong một bước hoàn tác, bỏ qua đối tượng khóa, từ chối khi đối tượng không còn
class RenameEnt
  attr_accessor :name
  def initialize(name, locked = false, valid = true); @name = name; @locked = locked; @valid = valid; end
  def locked?; @locked; end
  def valid?; @valid; end
end
RBox = Struct.new(:min) { def empty?; false; end }
RPoint = Struct.new(:x, :y, :z)
VGD::BIM::Table.define_singleton_method(:bounding_box) { |record| record[:box] }
ents = [RenameEnt.new('Cũ A'), RenameEnt.new('Cũ B', true), RenameEnt.new('Cũ C')]
recs = ents.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, box: RBox.new(RPoint.new(i * 10.0, 0.0, 0.0))} }
rows = ents.each_with_index.map { |e, i| {index: i, name: e.name, definition: 'Họ', tag: 'Tủ', tag_group: 'Đồ rời'} }
rd = D.allocate
rd.instance_variable_set(:@model, $model)
rd.instance_variable_set(:@table_rows, rows)
rd.instance_variable_set(:@table_records, recs)
rcalls = []
rd.define_singleton_method(:emit) { |ev, payload| rcalls << [ev, payload] }
rd.define_singleton_method(:table_build) { rcalls << [:build] }
rd.define_singleton_method(:show_outline) { rcalls << [:outline] }
rd.rename_preview({'template' => 'Tủ-{số}', 'pad' => 0})
plan = rcalls.last[1]
ok('xem trước: gửi kế hoạch về giao diện', rcalls.last[0] == 'rename_preview' && plan[:rows].map { |r| r[:new] } == ['Tủ-1', 'Cũ B', 'Tủ-2'])
ok('xem trước: không sửa tên nào', ents.map(&:name) == ['Cũ A', 'Cũ B', 'Cũ C'] && $transactions.empty?)
ok('xem trước: đối tượng khóa được báo', plan[:rows][1][:status] == 'locked' && plan[:counts][:locked] == 1)
rcalls.clear
rd.rename_apply({'template' => 'Tủ-{số}', 'pad' => 0})
ok('áp dụng: đổi tên các đối tượng không khóa', ents.map(&:name) == ['Tủ-1', 'Cũ B', 'Tủ-2'])
ok('áp dụng: chỉ một bước hoàn tác cho cả đợt', $transactions == ['VGD_BIM · Đổi tên hàng loạt'])
ok('áp dụng: bảng đọc lại và báo kết quả', rcalls.any? { |c| c[0] == :build } && rcalls.any? { |c| c[0] == 'message' && c[1][:text].include?('2') })
rcalls.clear
$transactions.clear
bad = ->(payload) { begin; rd.rename_apply(payload); nil; rescue StandardError => e; e.message; end }
ok('áp dụng khi không có gì để đổi: báo lỗi, không mở bước hoàn tác', bad.call({'template' => '{tên}'}).to_s.match?(/[À-ỹ]/) && $transactions.empty?)
ents[0].instance_variable_set(:@valid, false)
ok('áp dụng khi đối tượng không còn: báo lỗi, không đổi gì', bad.call({'template' => 'Mới-{số}'}).to_s.include?('không còn') && $transactions.empty? && ents[2].name == 'Tủ-2')
ok('áp dụng với dữ liệu sai: báo lỗi tiếng Việt', bad.call({'order' => 'lạ'}).to_s.include?('Thứ tự'))

# Chọn nhiều dòng trong bảng (Shift / Ctrl như Excel): SketchUp chọn theo, đổi tên chỉ áp cho các dòng đã chọn
class PickSel
  attr_reader :items
  def initialize; @items = []; end
  def clear; @items.clear; end
  def add(*entities); @items.concat(entities.flatten); end
  def to_a; @items.dup; end
end
# Camera giả: chỉ có phần API được dùng (direction / up / perspective? / fov / fov_is_height? / set / height=)
class PickCamera
  attr_reader :set_args, :height
  def direction; Geom::Vector3d.new(0, 1, 0); end
  def up; Geom::Vector3d.new(0, 0, 1); end
  def perspective?; true; end
  def fov; 35.0; end
  def fov_is_height?; false; end
  def set(eye, target, up); @set_args = [eye.to_a, target.to_a, up.to_a]; end
  def height=(value); @height = value; end
end
class PickView
  attr_reader :camera, :assigned
  def initialize; @camera = PickCamera.new; end
  def vpwidth; 1000; end
  def vpheight; 500; end
  def camera=(value); @assigned = value; end
  def invalidate; end
  def zoom(*); raise 'View#zoom không được dùng để thu phóng tới món trong bảng'; end
end
class PickModel
  attr_reader :selection, :active_view
  attr_accessor :active_path
  def initialize; @selection = PickSel.new; @active_view = PickView.new; @active_path = []; end
end
# Hộp bao thế giới để thu phóng (mô phỏng phần API dùng: BoundingBox#add / empty?, Point3d#transform, định nghĩa có bounds.corner(i))
module Geom
  class BoundingBox
    attr_reader :points
    def initialize; @points = []; end
    def add(point); @points << point; end
    def empty?; @points.empty?; end
    def min; WPoint.new(*%i[x y z].map { |axis| @points.map(&axis).min }); end
    def max; WPoint.new(*%i[x y z].map { |axis| @points.map(&axis).max }); end
  end
  class Point3d; attr_reader :to_a; def initialize(*xyz); @to_a = xyz.map(&:to_f); end; end
  class Vector3d < Point3d; end
  # Biến đổi chỉ gồm tịnh tiến (đủ để kiểm tra việc nhân biến đổi của các group cha)
  class Transformation
    attr_reader :shift
    def initialize(shift = [0.0, 0.0, 0.0]); @shift = shift.map(&:to_f); end
    # Như SketchUp: biến đổi nhân biến đổi cho biến đổi, nhân điểm cho điểm đã dịch
    def *(other)
      return other.class.new(other.x + @shift[0], other.y + @shift[1], other.z + @shift[2]) if other.respond_to?(:x)
      Transformation.new(@shift.zip(other.shift).map { |a, b| a + b })
    end
    def to_a; [1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 1.0, 0, *@shift, 1.0]; end
  end
end
WPoint = Struct.new(:x, :y, :z) { def transform(shift); WPoint.new(x + shift[0], y + shift[1], z + shift[2]); end; def to_a; [x, y, z]; end }
class WLocalBounds; def empty?; false; end; def corner(i); WPoint.new(i & 1, (i >> 1) & 1, (i >> 2) & 1); end; end
WDefinition = Struct.new(:bounds)
WEntities = Struct.new(:parent)
# Đối tượng chọn phải là Sketchup::Group để Data.supported? nhận
class PickEnt < Sketchup::Group
  attr_accessor :name
  def entities; WEntities.new(WDefinition.new(WLocalBounds.new)); end
  def initialize(name); @name = name; end
  def valid?; true; end
  def locked?; false; end
end
ORIGINAL_MODEL = $model
pm = PickModel.new
$model = pm
parent = RenameEnt.new('Cha')
other_parent = RenameEnt.new('Cha khác')
pents = [PickEnt.new('P0'), PickEnt.new('P1'), PickEnt.new('P2'), PickEnt.new('P3')]
precs = [
  {entity: pents[0], path: [parent, pents[0]], locked: false, transform: [500.0 + 0, 20.0, 0.0], box: RBox.new(RPoint.new(0.0, 0.0, 0.0))},
  {entity: pents[1], path: [parent, pents[1]], locked: false, transform: [500.0 + 1, 20.0, 0.0], box: RBox.new(RPoint.new(1.0, 0.0, 0.0))},
  {entity: pents[2], path: [parent, pents[2]], locked: false, transform: [500.0 + 2, 20.0, 0.0], box: RBox.new(RPoint.new(2.0, 0.0, 0.0))},
  {entity: pents[3], path: [other_parent, pents[3]], locked: false, transform: [500.0 + 3, 20.0, 0.0], box: RBox.new(RPoint.new(3.0, 0.0, 0.0))}
]
prows = pents.each_with_index.map { |e, i| {index: i, name: e.name, definition: 'Họ', tag: '', tag_group: ''} }
pd = D.allocate
pd.instance_variable_set(:@model, pm)
pd.instance_variable_set(:@table_rows, prows)
pd.instance_variable_set(:@table_records, precs)
pd.instance_variable_set(:@table_options, {zoom: true, isolate: false, deep: false})
pd.instance_variable_set(:@isolated, [])
pcalls = []
pd.define_singleton_method(:emit) { |ev, payload| pcalls << [ev, payload] }
pd.define_singleton_method(:show_outline) { pcalls << [:outline] }
pd.define_singleton_method(:table_build) { pcalls << [:build] }
pd.define_singleton_method(:table_scan_selection!) { pcalls << [:scan] }
pd.table_select({'indexes' => [0, 2], 'field' => 'instance'})
ok('chọn nhiều dòng cùng cấp: SketchUp chọn đúng các đối tượng đó', pm.selection.to_a == [pents[0], pents[2]] && pm.active_path == [parent])
ok('chọn nhiều dòng: nhớ các dòng đã chọn trong bảng', pd.instance_variable_get(:@picked_entities) == [pents[0], pents[2]])
ok('chọn nhiều dòng: bỏ qua ô đã bấm (không có khung tên theo ô)', pd.instance_variable_get(:@outline_field).nil?)
cam = pm.active_view.camera
eye, target, up = cam.set_args
ok('chọn nhiều dòng: camera nhìn vào tâm hộp bao thế giới của các đối tượng đã chọn (501,5; 20,5; 0,5), không phải tọa độ cục bộ gần gốc',
   target == [501.5, 20.5, 0.5] && up == [0.0, 0.0, 1.0] && pm.active_view.assigned.equal?(cam))
ok('chọn nhiều dòng: mắt lùi sau tâm theo hướng nhìn cũ (cùng x, z với tâm, y nhỏ hơn)', eye[0] == 501.5 && eye[2] == 0.5 && eye[1] < 20.5)
# Chuột phải vào dòng (menu của bảng): chọn dòng nhưng không đổi camera (quiet); lệnh Thu phóng tới món thì đổi camera dù có quiet hay không
saved_view = cam.set_args.map(&:dup)
pd.table_select({'indexes' => [1], 'quiet' => true})
ok('chọn dòng kiểu quiet (chuột phải): SketchUp vẫn chọn đúng đối tượng', pm.selection.to_a == [pents[1]])
ok('chọn dòng kiểu quiet: camera không đổi dù công tắc Thu phóng đối tượng đang bật', cam.set_args == saved_view)
pd.table_select({'indexes' => [0], 'quiet' => false})
ok('chọn dòng không quiet: vẫn thu phóng như trước (công tắc bật)', cam.set_args != saved_view)
pd.table_select({'indexes' => [1], 'quiet' => true})
pd.instance_variable_get(:@table_options)[:zoom] = false
before_zoom = cam.set_args.map(&:dup)
pd.table_zoom({'indexes' => [0, 2]})
ok('Thu phóng tới món: thu phóng tới các dòng đã chọn dù công tắc Thu phóng đối tượng đang tắt', cam.set_args != before_zoom && cam.set_args[1] == [501.5, 20.5, 0.5])
ok('Thu phóng tới món: không đổi lựa chọn trong SketchUp', pm.selection.to_a == [pents[1]])
bad_zoom = ->(payload) { begin; pd.table_zoom(payload); nil; rescue StandardError => e; e.message; end }
ok('Thu phóng tới món: chỉ số dòng không có trong bảng bị từ chối', bad_zoom.call({'indexes' => [99]}).to_s.include?('Bảng đã cũ'))
ok('Thu phóng tới món: danh sách trống bị từ chối', !bad_zoom.call({'indexes' => []}).nil?)
pd.instance_variable_get(:@table_options)[:zoom] = true
pd.table_select({'indexes' => [0, 2], 'field' => 'instance'})
# Ngữ cảnh lúc quét được nhớ: bấm dòng con làm active_path đổi, nhưng dựng lại bảng vẫn dùng ngữ cảnh lúc quét
parent.define_singleton_method(:transformation) { Geom::Transformation.new([5, 0, 0]) }
other_parent.define_singleton_method(:transformation) { Geom::Transformation.new([7, 0, 0]) }
pm.define_singleton_method(:edit_transform) { Geom::Transformation.new([5, 0, 0]) }
pm.active_path = [parent]
pcalls.clear
D.instance_method(:table_scan_selection!).bind(pd).call # bản thật (pd đã thay bằng bản giả ở trên)
pm.active_path = [other_parent, parent]
ctx_saved = pd.scan_context
ok('quét ghi nhớ ngữ cảnh (group đang mở và biến đổi) tại thời điểm quét', ctx_saved && ctx_saved[:path] == [parent] && ctx_saved[:transform].to_a == Geom::Transformation.new([5, 0, 0]).to_a && pcalls.none? { |c| c[0] == 'message' })
# Model#edit_transform báo sai (ví dụ đơn vị trong khi group cha đã dời 5): dùng tích biến đổi của các group trong active_path và báo một lần
pm.define_singleton_method(:edit_transform) { Geom::Transformation.new }
pm.active_path = [other_parent, parent]
D.instance_method(:table_scan_selection!).bind(pd).call
mismatch_ctx = pd.instance_variable_get(:@table_context)
ok('edit_transform khác tích biến đổi của group đang mở: dùng tích (7 + 5 = 12), không dùng edit_transform', mismatch_ctx[:transform].to_a[12, 3] == [12.0, 0.0, 0.0] && mismatch_ctx[:path] == [other_parent, parent])
ok('edit_transform khác tích: có báo cho người dùng một lần', pcalls.count { |c| c[0] == 'message' && c[1][:text].to_s.include?('Lưu ý') } == 1)
D.instance_method(:table_scan_selection!).bind(pd).call
ok('quét lại cùng ngữ cảnh: không báo lặp', pcalls.count { |c| c[0] == 'message' && c[1][:text].to_s.include?('Lưu ý') } == 1)
pm.define_singleton_method(:edit_transform) { Geom::Transformation.new }
pm.active_path = []
D.instance_method(:table_scan_selection!).bind(pd).call
ok('không mở group nào: vị trí là đơn vị (không dùng edit_transform)', pd.instance_variable_get(:@table_context)[:transform].to_a == Geom::Transformation.new.to_a)
pm.define_singleton_method(:edit_transform) { Geom::Transformation.new([5, 0, 0]) }
pm.active_path = [parent]
D.instance_method(:table_scan_selection!).bind(pd).call # lại ngữ cảnh [parent] như trước đoạn kiểm tra trên
pm.active_path = [other_parent, parent]
ok('đổi ngữ cảnh đang mở sau đó (mở sâu vào dòng con): dựng bảng vẫn dùng ngữ cảnh đã nhớ', pd.scan_context[:path] == [parent])
parent.instance_variable_set(:@valid, false)
ok('group của ngữ cảnh đã nhớ không còn tồn tại: không dùng (để Table.build lấy ngữ cảnh đang mở)', pd.scan_context.nil?)
parent.instance_variable_set(:@valid, true)
pm.active_path = [parent]
pd.instance_variable_set(:@table_picks, [pents[0], pents[2]]) # quét thật đã xóa lựa chọn nhớ; trả lại như trước đoạn này
pd.instance_variable_set(:@picked_entities, [pents[0], pents[2]])

pcalls.clear
pd.table_selection_changed
ok('SketchUp báo đã chọn đúng các đối tượng bảng vừa chọn: không quét lại, không đổi bảng, không đổi đánh dấu dòng',
   pcalls.none? { |c| c[0] == :build || c[0] == :scan || c[0] == 'highlight' } && pcalls.any? { |c| c[0] == :outline })
pd.table_select({'indexes' => [1, 3]})
ok('chọn các dòng ở cấp lồng khác nhau: SketchUp chỉ chọn dòng cuối, bảng vẫn nhớ cả hai dòng', pm.selection.to_a == [pents[3]] && pd.instance_variable_get(:@picked_entities) == [pents[1], pents[3]])
ok('chọn các dòng ở cấp lồng khác nhau: có báo cho người dùng', pcalls.any? { |c| c[0] == 'message' && c[1][:text].to_s.include?('cấp') })
pm.selection.clear
pm.selection.add(pents[1])
pd.instance_variable_set(:@table_picks, [pents[3]])
pcalls.clear
pd.table_selection_changed
ok('chọn đối tượng khác ngoài bảng trong SketchUp: quét lại và làm mới bảng', pcalls.any? { |c| c[0] == :scan } && pcalls.any? { |c| c[0] == :build })
bad_select = ->(payload) { begin; pd.table_select(payload); nil; rescue StandardError => e; e.message; end }
ok('chọn dòng không có trong bảng: báo bảng đã cũ', bad_select.call({'indexes' => [9]}).to_s.include?('cũ'))
ok('không có dòng nào được gửi lên: báo lỗi tiếng Việt', bad_select.call({'indexes' => []}).to_s.match?(/[À-ỹ]/))
ok('chỉ số không phải số: báo lỗi', bad_select.call({'indexes' => ['x']}).to_s.match?(/[À-ỹ]/))

$model = ORIGINAL_MODEL

# Đổi tên chỉ cho các dòng đã chọn trong bảng
$transactions.clear
rd.define_singleton_method(:table_build) { }
rd.instance_variable_get(:@table_records).each_with_index { |r, i| r[:entity].name = "Cũ #{('A'.ord + i).chr}" }
rd.instance_variable_set(:@table_rows, rd.instance_variable_get(:@table_records).each_with_index.map { |r, i| {index: i, name: r[:entity].name, definition: 'Họ', tag: 'Tủ', tag_group: 'Đồ rời'} })
ents[1].instance_variable_set(:@locked, false)
ents[0].instance_variable_set(:@valid, true)
rcalls.clear
rd.rename_preview({'template' => 'Chọn-{số}', 'pad' => 0, 'indexes' => [2, 0]})
scoped = rcalls.last[1]
ok('đổi tên theo dòng đã chọn: chỉ các dòng đó vào kế hoạch', scoped[:rows].map { |r| r[:index] } == [0, 2])
ok('đổi tên theo dòng đã chọn: số thứ tự chỉ tính trong các dòng đã chọn', scoped[:rows].map { |r| r[:new] } == %w[Chọn-1 Chọn-2])
rd.rename_apply({'template' => 'Chọn-{số}', 'pad' => 0, 'indexes' => [2, 0]})
ok('đổi tên theo dòng đã chọn: dòng không chọn giữ nguyên tên', ents.map(&:name) == ['Chọn-1', 'Cũ B', 'Chọn-2'])
rcalls.clear
rd.rename_preview({'template' => 'Tất-{số}', 'pad' => 0})
ok('không chọn dòng nào: áp cho mọi dòng trong bảng', rcalls.last[1][:rows].map { |r| r[:index] } == [0, 1, 2])
bad_rename = ->(payload) { begin; rd.rename_preview(payload); nil; rescue StandardError => e; e.message; end }
ok('đổi tên: chỉ số dòng không có trong bảng bị từ chối', bad_rename.call({'indexes' => [7]}).to_s.match?(/[À-ỹ]/))
ok('đổi tên: chỉ số không phải số bị từ chối', bad_rename.call({'indexes' => ['a']}).to_s.match?(/[À-ỹ]/))

# Sửa ô bằng nhấp đúp: tên, mô tả, tình trạng, tag, vật liệu; áp cho nhiều dòng một lúc, một bước hoàn tác
class EditLayer; attr_reader :name; def initialize(name); @name = name; end; end
class EditLayers < Array
  def add(name); layer = EditLayer.new(name); push(layer); layer; end
end
class EditMat; attr_reader :display_name; def initialize(name); @display_name = name; end; end
class EditEnt < Sketchup::Group
  attr_accessor :name, :layer, :material
  def initialize(name, locked = false); @name = name; @locked = locked; end
  def valid?; true; end
  def locked?; @locked; end
  def attrs; @attrs ||= {}; end
  def set_attribute(dict, key, value); (attrs[dict] ||= {})[key] = value; end
  def delete_attribute(dict, key); (attrs[dict] || {}).delete(key); end
end
class EditModel
  attr_reader :layers, :materials
  def initialize
    @layers = EditLayers.new([EditLayer.new('Untagged'), EditLayer.new('000 CUA'), EditLayer.new('000 TUONG')])
    @materials = [EditMat.new('Gỗ sồi'), EditMat.new('Sơn trắng')]
  end
end
em = EditModel.new
$model = em
eents = [EditEnt.new('E0'), EditEnt.new('E1', true), EditEnt.new('E2')]
erecs = eents.map { |e| {entity: e, path: [e], locked: false} }
erows = eents.each_with_index.map { |e, i| {index: i, name: e.name, definition: 'Họ', tag: '', tag_group: ''} }
ed = D.allocate
ed.instance_variable_set(:@model, em)
ed.instance_variable_set(:@table_rows, erows)
ed.instance_variable_set(:@table_records, erecs)
ecalls = []
ed.define_singleton_method(:emit) { |ev, payload| ecalls << [ev, payload] }
ed.define_singleton_method(:table_build) { ecalls << [:build] }
ed.define_singleton_method(:show_outline) { ecalls << [:outline] }
choices = ed.table_choices
ok('danh sách chọn tag: tag của model và bộ tag, bỏ Untagged, không trùng, sắp theo tên', choices[:tags] == ['000 CUA', '000 TUONG', 'Trong bộ'])
ok('danh sách chọn vật liệu: tên vật liệu của model, sắp theo tên', choices[:materials] == ['Gỗ sồi', 'Sơn trắng'])
$transactions.clear
ed.table_edit({'indexes' => [0, 1, 2], 'field' => 'name', 'value' => '  Cửa  '})
ok('sửa tên nhiều dòng: đổi các đối tượng không khóa, bỏ qua đối tượng khóa', eents.map(&:name) == ['Cửa', 'E1', 'Cửa'])
ok('sửa nhiều dòng: một bước hoàn tác', $transactions == ['VGD_BIM · Sửa bảng'])
# Sửa tay ô Mã đối tượng: trùng mã món khác trong bảng thì báo lỗi, không ghi gì, không mở bước hoàn tác (ObjectCode.check_edit!)
ed.instance_variable_get(:@table_rows).each_with_index { |r, i| r[:code] = i == 0 ? 'XK01' : (i == 1 ? 'XK02' : '') }
$transactions.clear
clash_msg = begin; ed.table_edit({'indexes' => [2], 'field' => 'code', 'value' => 'xk01'}); nil; rescue StandardError => e; e.message; end
ok('sửa mã trùng món khác (khác hoa thường): báo lỗi, không mở bước hoàn tác', clash_msg.to_s.include?('đã có ở món khác') && $transactions.empty?)
ok('sửa mã mới: được ghi, một bước hoàn tác', (begin; ed.table_edit({'indexes' => [2], 'field' => 'code', 'value' => 'XK03'}); true; rescue StandardError; false; end) && $transactions == ['VGD_BIM · Sửa bảng'])
ok('sửa nhiều dòng: bảng đọc lại và báo kết quả có số đối tượng bị khóa', ecalls.any? { |c| c[0] == :build } && ecalls.any? { |c| c[0] == 'message' && c[1][:text].include?('2') && c[1][:text].include?('khóa') })
ed.table_edit({'indexes' => [0, 2], 'field' => 'tag', 'value' => '000 CUA'})
ok('đổi tag sang tag có sẵn: dùng đúng tag đó', eents[0].layer.name == '000 CUA' && eents[2].layer.equal?(em.layers[1]))
ed.table_edit({'indexes' => [0], 'field' => 'tag', 'value' => 'A. DOOR'})
ok('đổi tag sang tag chưa có: tạo tag mới trong model', eents[0].layer.name == 'A. DOOR' && em.layers.map(&:name).include?('A. DOOR'))
ed.table_edit({'indexes' => [0], 'field' => 'tag', 'value' => ''})
ok('xóa tag: về Untagged', eents[0].layer.equal?(em.layers[0]))
ed.table_edit({'indexes' => [0, 2], 'field' => 'material', 'value' => 'Gỗ sồi'})
ok('đổi vật liệu: gán đúng vật liệu của model', eents[0].material.equal?(em.materials[0]) && eents[2].material.equal?(em.materials[0]))
ed.table_edit({'indexes' => [0], 'field' => 'material', 'value' => ''})
ok('bỏ vật liệu: về không vật liệu', eents[0].material.nil?)
$writes.clear
ed.table_edit({'indexes' => [0, 2], 'field' => 'status', 'value' => 'existing'})
ok('đổi tình trạng: ghi vào dữ liệu VGD của từng đối tượng', $writes.map { |w| [w[0], w[1]] } == [[eents[0], {status: 'existing'}], [eents[2], {status: 'existing'}]])
$writes.clear
ed.table_edit({'index' => 0, 'field' => 'description', 'value' => 'Cửa đi'})
ok('còn nhận gửi một dòng bằng index (cách cũ)', $writes.map { |w| w[1] } == [{description: 'Cửa đi'}])
bad_edit = ->(payload) { begin; ed.table_edit(payload); nil; rescue StandardError => e; e.message; end }
ok('vật liệu không có trong model: báo lỗi, không đổi gì', bad_edit.call({'indexes' => [0], 'field' => 'material', 'value' => 'Không có'}).to_s.include?('Vật liệu') && eents[0].material.nil?)
ok('ô không sửa được: báo lỗi tiếng Việt', bad_edit.call({'indexes' => [0], 'field' => 'lenX', 'value' => '5'}).to_s.match?(/[À-ỹ]/))
ok('tên tag không hợp lệ: báo lỗi', bad_edit.call({'indexes' => [0], 'field' => 'tag', 'value' => 'untagged'}).to_s.include?('Untagged'))
ok('chỉ có đối tượng khóa: báo lỗi, không mở bước hoàn tác', (($transactions.clear) && bad_edit.call({'indexes' => [1], 'field' => 'name', 'value' => 'Z'}).to_s.include?('khóa')) && $transactions.empty?)
ok('không gửi dòng nào: báo lỗi', bad_edit.call({'indexes' => [], 'field' => 'name', 'value' => 'Z'}).to_s.match?(/[À-ỹ]/))
# Cột mới sửa được: Hãng ghi vào dữ liệu VGD, Link / Cỡ / Đơn giá ghi vào dictionary riêng của bảng
$writes.clear
ed.table_edit({'indexes' => [0, 2], 'field' => 'owner', 'value' => 'Hafele'})
ok('sửa Hãng: ghi vào trường manufacturer của dữ liệu VGD', $writes.map { |w| w[1] } == [{manufacturer: 'Hafele'}, {manufacturer: 'Hafele'}])
$writes.clear
ed.table_edit({'indexes' => [0, 2], 'field' => 'url', 'value' => 'https://vgd.vn/tu'})
ed.table_edit({'indexes' => [0], 'field' => 'size', 'value' => '1200x600'})
ed.table_edit({'indexes' => [0, 2], 'field' => 'price', 'value' => '1500000'})
ok('sửa Link / Cỡ / Đơn giá: ghi vào dictionary riêng, không đụng dữ liệu VGD', $writes.empty? && eents[0].attrs['VGD_BIM_TABLE'] == {'url' => 'https://vgd.vn/tu', 'size' => '1200x600', 'price' => 1_500_000.0} && eents[2].attrs['VGD_BIM_TABLE'] == {'url' => 'https://vgd.vn/tu', 'price' => 1_500_000.0})
ok('đối tượng khóa không bị ghi Link / Đơn giá', eents[1].attrs.empty?)
ok('Link sai bị từ chối, đối tượng không đổi', bad_edit.call({'indexes' => [0], 'field' => 'url', 'value' => 'javascript:alert(1)'}).to_s.include?('Link') && eents[0].attrs['VGD_BIM_TABLE']['url'] == 'https://vgd.vn/tu')
ok('Đơn giá sai bị từ chối, đối tượng không đổi', bad_edit.call({'indexes' => [0], 'field' => 'price', 'value' => '1.500.000'}).to_s.include?('Đơn giá') && eents[0].attrs['VGD_BIM_TABLE']['price'] == 1_500_000.0)
ed.table_edit({'indexes' => [0], 'field' => 'price', 'value' => ''})
ok('xóa Đơn giá: bỏ khỏi dictionary', !eents[0].attrs['VGD_BIM_TABLE'].key?('price'))

# Cột thêm tay: thêm / đổi tên / xóa chỉ đổi danh sách trên máy; cột tự nhập sửa được, cột thuộc tính chỉ đọc
CC = VGD::BIM::CustomColumns
bad_column = ->(payload) { begin; ed.table_custom_column(payload); nil; rescue StandardError => e; e.message; end }
ed.table_custom_column({'action' => 'add', 'column' => {'label' => 'Ghi chú thi công', 'kind' => 'text'}})
ed.table_custom_column({'action' => 'add', 'column' => {'label' => 'Mã vật tư', 'kind' => 'attribute', 'dictionary' => 'vgd', 'attribute' => 'ma'}})
text_key, attr_key = CC.keys
ok('thêm cột thêm tay: lưu trên máy, có cột tự nhập và cột thuộc tính', CC.read.map { |c| c['kind'] } == %w[text attribute])
ok('thêm cột sai dữ liệu bị từ chối, danh sách không đổi', bad_column.call({'action' => 'add', 'column' => {'label' => '', 'kind' => 'text'}}).to_s.include?('tên cột') && bad_column.call({'action' => 'xoa-het'}).to_s.include?('không hợp lệ') && bad_column.call('x').to_s.include?('không hợp lệ') && CC.keys.size == 2)
ed.table_edit({'indexes' => [0, 2], 'field' => text_key, 'value' => '  Lắp sau  '})
ok('sửa cột tự nhập: ghi vào dictionary riêng của bảng, không đụng dữ liệu VGD', eents[0].attrs['VGD_BIM_TABLE'][text_key] == 'Lắp sau' && eents[2].attrs['VGD_BIM_TABLE'][text_key] == 'Lắp sau')
ok('đối tượng khóa không bị ghi cột tự nhập', eents[1].attrs.empty?)
ok('cột thuộc tính tùy chọn chỉ đọc: sửa bị từ chối', bad_edit.call({'indexes' => [0], 'field' => attr_key, 'value' => 'x'}).to_s.include?('không sửa được'))
ok('khóa cột không có trong danh sách: sửa bị từ chối', bad_edit.call({'indexes' => [0], 'field' => 'custom_99', 'value' => 'x'}).to_s.include?('không sửa được'))
ok('giá trị cột tự nhập quá dài bị từ chối, giá trị cũ giữ nguyên', bad_edit.call({'indexes' => [0], 'field' => text_key, 'value' => 'a' * 300}).to_s.include?('tối đa') && eents[0].attrs['VGD_BIM_TABLE'][text_key] == 'Lắp sau')
ed.table_custom_column({'action' => 'remove', 'key' => text_key})
ok('xóa cột: bỏ khỏi danh sách, dữ liệu đã nhập trong món vẫn còn', CC.keys == [attr_key] && eents[0].attrs['VGD_BIM_TABLE'][text_key] == 'Lắp sau')
CC.remove(attr_key)

# Thay thế hàng loạt chữ trong Tên / Mô tả / Hãng / Cỡ
rrows = eents.each_with_index.map { |e, i| {index: i, name: ['Tủ cũ', 'Tủ cũ', 'Bàn'][i], description: ['Gỗ TỦ', '', 'x'][i], owner: '', size: ['', '', ''][i]} }
ed.instance_variable_set(:@table_rows, rrows)
$writes.clear
$transactions.clear
eents.each { |e| e.name = rrows[eents.index(e)][:name] }
ed.table_replace({'find' => 'tủ', 'replace' => 'Cửa', 'fields' => %w[name description]})
ok('thay thế: không phân biệt hoa thường, đổi tên và mô tả, bỏ qua đối tượng khóa', eents.map(&:name) == ['Cửa cũ', 'Tủ cũ', 'Bàn'] && $writes.map { |w| w[1] } == [{description: 'Gỗ Cửa'}])
ok('thay thế: cả đợt là một bước hoàn tác', $transactions == ['VGD_BIM · Thay thế'])
ok('thay thế: báo số ô đã đổi', ecalls.any? { |c| c[0] == 'message' && c[1][:text].include?('Đã thay') && c[1][:text].include?('2') })
$writes.clear
eents[0].name = 'Tủ'; eents[2].name = 'Tủ'; rrows[0][:name] = 'Tủ'; rrows[2][:name] = 'Tủ'
ed.table_replace({'find' => 'Tủ', 'replace' => 'a\\0b$1', 'fields' => %w[name], 'indexes' => [2]})
ok('thay thế: chuỗi thay được hiểu nguyên văn (không phải mẫu biểu thức), chỉ áp cho dòng gửi lên', eents[2].name == 'a\\0b$1' && eents[0].name == 'Tủ')
rrows[2][:name] = 'Bàn'
bad_replace = ->(payload) { begin; ed.table_replace(payload); nil; rescue StandardError => e; e.message; end }
ok('thay thế: chữ cần tìm rỗng bị từ chối', bad_replace.call({'find' => '', 'replace' => 'x', 'fields' => %w[name]}).to_s.include?('chữ cần tìm'))
ok('thay thế: chữ cần tìm quá dài bị từ chối', bad_replace.call({'find' => 'a' * 201, 'replace' => 'x', 'fields' => %w[name]}).to_s.include?('quá dài'))
ok('thay thế: cột không cho phép bị từ chối (chỉ Tên, Mô tả, Xuất xứ, Quy cách)', bad_replace.call({'find' => 'a', 'replace' => 'x', 'fields' => %w[tag]}).to_s.include?('cột'))
ok('thay thế: không có ô nào khớp thì báo, không mở bước hoàn tác', (($transactions.clear) && bad_replace.call({'find' => 'zzzz', 'replace' => 'x', 'fields' => %w[name]}).to_s.include?('Không có ô nào')) && $transactions.empty?)

# Mở link: chỉ http / https
opened = []
Object.const_set(:UI, Module.new) unless defined?(::UI)
::UI.define_singleton_method(:openURL) { |url| opened << url }
ok('mở link hợp lệ bằng trình duyệt', (ed.open_url('https://vgd.vn/tu'); opened == ['https://vgd.vn/tu']))
ok('không mở link lạ (javascript:, file:, rỗng)', ['javascript:alert(1)', 'file:///C:/x', '', 'vgd.vn'].all? { |u| bad = (ed.open_url(u) rescue :error); true } && opened == ['https://vgd.vn/tu'])

# Công tắc Diện tích chiếu: bật thì đọc lại bảng
ed.instance_variable_set(:@table_options, {zoom: true, isolate: false, deep: false, projected: false})
ed.instance_variable_set(:@isolated, [])
ecalls.clear
ed.table_option({'projected' => true})
ok('bật Diện tích chiếu: lưu tuỳ chọn và đọc lại bảng', ed.instance_variable_get(:@table_options)[:projected] == true && ecalls.any? { |c| c[0] == :build })
# Preset: lưu kèm tiêu đề và thiết lập, nhập / xuất file JSON qua hộp chọn file
Object.const_set(:UI, Module.new) unless defined?(::UI)
$picked = nil
::UI.define_singleton_method(:openpanel) { |*_args| $picked }
::UI.define_singleton_method(:savepanel) { |*_args| $picked }
ecalls.clear
ed.table_preset({'action' => 'save', 'name' => 'Của tôi', 'group' => '', 'columns' => %w[ordinal instance price], 'headers' => {'price' => 'Giá'}, 'settings' => {'length_unit' => 'cm'}, 'silent' => true})
mine = VGD::BIM::Table.custom_presets.find { |p| p['name'] == 'Của tôi' }
ok('lưu preset: kèm tiêu đề và thiết lập, gửi lại danh sách preset', mine && mine['headers'] == {'price' => 'Giá'} && mine['settings']['length_unit'] == 'cm' && ecalls.any? { |c| c[0] == 'presets' && c[1].any? { |p| p['name'] == 'Của tôi' && p['builtin'] == false } })
ok('lưu preset thiết lập sai: báo lỗi, không lưu', bad_edit.call(nil) || (begin; ed.table_preset({'action' => 'save', 'name' => 'Hỏng', 'group' => '', 'columns' => %w[instance], 'settings' => {'length_unit' => 'km'}}); false; rescue ArgumentError; true; end) && VGD::BIM::Table.custom_presets.none? { |p| p['name'] == 'Hỏng' })
export_path = File.join(Dir.mktmpdir('vgd_bim_export'), 'presets.json')
$picked = export_path
ed.table_preset({'action' => 'export'})
exported = JSON.parse(File.read(export_path, encoding: 'UTF-8'))
ok('xuất preset: ghi file JSON định dạng riêng có preset tự tạo', exported['format'] == 'VGD_BIM_PRESETS' && exported['presets'].any? { |p| p['name'] == 'Của tôi' })
$picked = nil
ecalls.clear
ed.table_preset({'action' => 'export'})
ok('hủy hộp lưu file: không ghi, không báo lỗi', ecalls.none? { |c| c[0] == 'message' })
VGD::BIM::Table.delete_preset('Của tôi')
$picked = export_path
ed.table_preset({'action' => 'import'})
ok('nhập preset từ file vừa xuất: có lại preset và gửi danh sách mới', VGD::BIM::Table.custom_presets.any? { |p| p['name'] == 'Của tôi' } && ecalls.any? { |c| c[0] == 'message' && c[1][:text].include?('Đã nhập 1') })
ref_path = File.join(File.dirname(export_path), 'ref.json')
File.write(ref_path, JSON.generate('Phong' => {'columns' => {'instance' => true, 'lenX' => true}, 'settings' => {'formatLength' => 1, 'roundLength' => 2}}))
$picked = ref_path
ed.table_preset({'action' => 'import'})
ok('nhập preset định dạng của plugin tham khảo', VGD::BIM::Table.custom_presets.find { |p| p['name'] == 'Phong' }&.dig('settings', 'length_unit') == 'm')
File.write(ref_path, 'không phải json {')
bad_import = begin; ed.table_preset({'action' => 'import'}); nil; rescue StandardError => e; e.message; end
ok('nhập file không phải JSON: báo lỗi tiếng Việt, không đổi preset', bad_import.to_s.include?('JSON') && VGD::BIM::Table.custom_presets.size == 2)
File.write(ref_path, 'x' * (VGD::BIM::UI::Dialog::MAX_PRESET_FILE + 1))
big_import = begin; ed.table_preset({'action' => 'import'}); nil; rescue StandardError => e; e.message; end
ok('nhập file quá lớn: từ chối trước khi đọc', big_import.to_s.include?('quá lớn'))
VGD::BIM::Table.delete_preset('Phong'); VGD::BIM::Table.delete_preset('Của tôi')
ok('xuất khi chưa có preset tự tạo: báo lỗi rõ', (begin; ed.table_preset({'action' => 'export'}); false; rescue ArgumentError => e; e.message.include?('Chưa có preset'); end))
$model = ORIGINAL_MODEL

# Thứ tự dòng kéo tay: chỉ ghi danh sách mã món vào model, không đụng đối tượng; model đã đổi thì từ chối
require File.join(ROOT, 'core/row_order')
class OrderModel
  attr_reader :attrs
  def initialize; @attrs = {}; end
  def get_attribute(dict, key, default = nil); @attrs.dig(dict, key) || default; end
  def set_attribute(dict, key, value); (@attrs[dict] ||= {})[key] = value; end
  def start_operation(*); true; end
  def commit_operation; true; end
  def abort_operation; true; end
end
order_model = OrderModel.new
$model = order_model
od = D.allocate
od.instance_variable_set(:@model, order_model)
od.table_order({'order' => [30, 10, 20]})
ok('table_order: ghi thứ tự vào model', VGD::BIM::RowOrder.read(order_model) == [30, 10, 20])
od.table_order({'reset' => [10]})
ok('table_order: bỏ xếp tay các món của bảng', VGD::BIM::RowOrder.read(order_model) == [30, 20])
bad_order = begin; od.table_order({'order' => ['x']}); nil; rescue ArgumentError => e; e.message; end
ok('table_order: mã sai bị từ chối, dữ liệu cũ còn nguyên', bad_order.to_s.include?('mã món') && VGD::BIM::RowOrder.read(order_model) == [30, 20])
$model = OrderModel.new
stale_order = begin; od.table_order({'order' => [1]}); nil; rescue StandardError => e; e.message; end
ok('table_order: model đã đổi thì từ chối, không ghi', stale_order.to_s.include?('làm mới') && VGD::BIM::RowOrder.read($model) == [])
$model = ORIGINAL_MODEL

# Cách tính suy ra từ tag: đổi theo tag bằng nhấp đúp ô Cách tính, và ghi vào món (chỉ mục còn trống)
$vgd_data = {}
class CalcEnt < Sketchup::Group
  attr_accessor :name, :locked
  def initialize(name, locked = false); @name = name; @locked = locked; end
  def valid?; true; end
  def locked?; @locked; end
end
cm = EditModel.new
$model = cm
cents = [CalcEnt.new('Tường'), CalcEnt.new('Cửa'), CalcEnt.new('Ghế', true), CalcEnt.new('Trơn')]
crecs = cents.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, index: i} }
crows = [{index: 0, tag: 'A. WALL', calc_category: 'architecture', calc_method: 'area'}, {index: 1, tag: 'A. DOOR', calc_category: 'architecture', calc_method: 'count'},
         {index: 2, tag: 'I. CHAIR', calc_category: 'furniture', calc_method: 'count'}, {index: 3, tag: '', calc_category: 'other', calc_method: 'count'}]
cd = D.allocate
cd.instance_variable_set(:@model, cm)
cd.instance_variable_set(:@table_rows, crows)
cd.instance_variable_set(:@table_records, crecs)
ccalls = []
cd.define_singleton_method(:emit) { |ev, payload| ccalls << [ev, payload] }
cd.define_singleton_method(:table_build) { ccalls << [:build] }
cd.define_singleton_method(:show_outline) { nil }
overrides_before = VGD::BIM::Quantity.overrides
cd.table_edit({'indexes' => [0], 'field' => 'calc_method', 'value' => 'length'})
ok('đổi cách tính theo tag: lưu ghi đè của tag đó, không ghi vào món, bảng dựng lại, báo kết quả', VGD::BIM::Quantity.overrides[VGD::BIM::Quantity.key('A. WALL')] == 'length' && $writes.empty? && ccalls.any? { |c| c[0] == :build } && ccalls.any? { |c| c[0] == 'message' && c[1][:text].include?('A. WALL') })
cd.table_edit({'indexes' => [0, 1], 'field' => 'calc_method', 'value' => 'area'})
ok('đổi cho nhiều dòng: áp cho từng tag khác nhau của các dòng', VGD::BIM::Quantity.overrides.values_at(VGD::BIM::Quantity.key('A. WALL'), VGD::BIM::Quantity.key('A. DOOR')) == %w[area area])
cd.table_edit({'indexes' => [0, 1], 'field' => 'calc_method', 'value' => ''})
ok('giá trị rỗng: bỏ ghi đè của các tag', VGD::BIM::Quantity.overrides == overrides_before)
bad = ->(payload) { begin; cd.table_edit(payload); nil; rescue StandardError => e; e.message; end }
ok('dòng chưa có tag: báo cần gắn tag trước', bad.call({'indexes' => [3], 'field' => 'calc_method', 'value' => 'area'}).to_s.include?('chưa có tag'))
ok('cách tính lạ bị từ chối, không đổi ghi đè', bad.call({'indexes' => [0], 'field' => 'calc_method', 'value' => 'zzz'}).to_s.include?('Cách tính') && VGD::BIM::Quantity.overrides == overrides_before)
ok('đối tượng bị khóa vẫn đổi được cách tính theo tag (không ghi vào món)', (cd.table_edit({'indexes' => [2], 'field' => 'calc_method', 'value' => 'volume'}); VGD::BIM::Quantity.overrides[VGD::BIM::Quantity.key('I. CHAIR')] == 'volume'))
VGD::BIM::Quantity.set_override('I. CHAIR', '')
# Công thức theo tag (lưu trên máy, không ghi vào món)
ccalls.clear
cd.table_calc_formula({'indexes' => [0, 1], 'formula' => '(Rộng + Sâu) x 2', 'unit' => 'm'})
ok('đặt công thức cho tag của các dòng: lưu kèm đơn vị, không ghi vào món, báo công thức', VGD::BIM::Quantity.overrides[VGD::BIM::Quantity.key('A. DOOR')] == {'method' => 'formula', 'formula' => '(Rộng + Sâu) x 2', 'unit' => 'm'} && $writes.empty? && ccalls.any? { |c| c[0] == 'message' && c[1][:text].include?('theo công thức (Rộng + Sâu) x 2 (m)') })
ok('công thức sai: báo lỗi, không đổi tag nào', bad_formula = (begin; cd.table_calc_formula({'indexes' => [2], 'formula' => 'Rộng ^ 2', 'unit' => 'm'}); nil; rescue StandardError => e; e.message; end).to_s.include?('không dùng được') && !VGD::BIM::Quantity.overrides.key?(VGD::BIM::Quantity.key('I. CHAIR')))
ok('dữ liệu công thức sai bị từ chối', (begin; cd.table_calc_formula({'indexes' => [0]}); nil; rescue StandardError => e; e.message; end).to_s.include?('không hợp lệ'))
ok('chọn công thức qua ô Cách tính mà không có công thức: báo nhập công thức', bad.call({'indexes' => [0], 'field' => 'calc_method', 'value' => 'formula'}).to_s.include?('Hãy nhập công thức'))
VGD::BIM::Quantity.set_override('A. WALL', ''); VGD::BIM::Quantity.set_override('A. DOOR', '')
# Ghi vào món
$transactions.clear; $writes.clear; ccalls.clear
$vgd_data[cents[1]] = {category: 'furniture', quantity_method: '', unit: '', include_boq: true} # món đã có dữ liệu, còn trống cách tính
cd.table_commit_calc({'indexes' => [0, 1, 2, 3]})
ok('ghi vào món: một thao tác hoàn tác, bỏ qua món khóa, chỉ ghi mục còn trống, nguồn MAPPED cho món chưa có dữ liệu', $transactions == ['VGD_BIM · Ghi cách tính vào món'] && $writes.size == 3 && $writes.none? { |w| w[0].equal?(cents[2]) })
wall_write = $writes.find { |w| w[0].equal?(cents[0]) }
door_write = $writes.find { |w| w[0].equal?(cents[1]) }
plain_write = $writes.find { |w| w[0].equal?(cents[3]) }
ok('món chưa có dữ liệu: ghi hạng mục, cách tính, đơn vị theo tag (tường m2)', wall_write[1] == {category: 'architecture', quantity_method: 'area', unit: 'm2'} && wall_write[2] == 'MAPPED')
ok('món đã có hạng mục: không ghi đè hạng mục, chỉ bổ sung cách tính và đơn vị, giữ nguồn cũ', door_write[1] == {quantity_method: 'count', unit: 'pcs'} && door_write[2] == 'VGD')
ok('món không tag: ghi theo mặc định (cái)', plain_write[1] == {category: 'other', quantity_method: 'count', unit: 'pcs'})
ok('ghi vào món: bảng dựng lại và báo số món đã ghi, món khóa bỏ qua', ccalls.any? { |c| c[0] == :build } && ccalls.any? { |c| c[0] == 'message' && c[1][:text].include?('3') && c[1][:text].include?('khóa') })
$writes.clear; ccalls.clear
$vgd_data[cents[0]] = {category: 'architecture', quantity_method: 'area', unit: 'm2', include_boq: true}
$vgd_data[cents[1]] = {category: 'furniture', quantity_method: 'count', unit: 'pcs', include_boq: true}
$vgd_data[cents[3]] = {category: 'other', quantity_method: 'count', unit: 'pcs', include_boq: true}
cd.table_commit_calc({'indexes' => [0, 1, 3]})
ok('món đã đủ dữ liệu: không ghi gì, báo rõ', $writes.empty? && ccalls.any? { |c| c[0] == 'message' && c[1][:text].include?('đã đủ') })
cd.table_commit_calc({'indexes' => [2]}) rescue nil
locked_error = begin; cd.table_commit_calc({'indexes' => [2]}); nil; rescue StandardError => e; e.message; end
ok('chỉ chọn món khóa: báo lỗi, không ghi', locked_error.to_s.include?('khóa') && $writes.empty?)
nothing = begin; cd.table_commit_calc({'indexes' => [9]}); nil; rescue StandardError => e; e.message; end
ok('dòng không có trong bảng: báo bảng đã cũ', nothing.to_s.include?('Bảng đã cũ'))
# VGD ID: gán cho món chưa có, sửa ID trùng (giữ món có mã bền nhỏ nhất), món khóa bỏ qua, một bước hoàn tác
class IdEnt
  attr_reader :attrs, :persistent_id
  def initialize(pid, locked = false); @attrs = {}; @persistent_id = pid; @locked = locked; end
  def get_attribute(dict, key, default = nil); @attrs.dig(dict, key).nil? ? default : @attrs[dict][key]; end
  def set_attribute(dict, key, value); (@attrs[dict] ||= {})[key] = value; end
  def delete_attribute(dict, key = nil); key ? @attrs[dict]&.delete(key) : @attrs.delete(dict); end
  def valid?; true; end
  def locked?; @locked; end
end
ids = [IdEnt.new(30), IdEnt.new(10), IdEnt.new(20, true), IdEnt.new(40)]
irecs = ids.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, index: i} }
shared = VGD::BIM::VgdId.generate
ids[0].set_attribute('VGD_BIM_ID', 'guid', shared); ids[1].set_attribute('VGD_BIM_ID', 'guid', shared)
irows = lambda { ids.each_with_index.map { |e, i| {index: i, pid: e.persistent_id, vgd_id: VGD::BIM::VgdId.read(e)} } }
idd = D.allocate
idd.instance_variable_set(:@model, cm)
idd.instance_variable_set(:@table_records, irecs)
idd.define_singleton_method(:emit) { |ev, payload| (@icalls ||= []) << [ev, payload] }
idd.define_singleton_method(:icalls) { @icalls ||= [] }
idd.define_singleton_method(:table_build) { instance_variable_set(:@table_rows, ids.each_with_index.map { |e, i| {index: i, pid: e.persistent_id, vgd_id: VGD::BIM::VgdId.read(e)} }) }
idd.instance_variable_set(:@table_rows, irows.call)
$transactions.clear
idd.table_assign_ids({'indexes' => [0, 1, 2, 3]})
ok('gán VGD ID: món chưa có ID được gán (món 3), món đã có giữ nguyên (0, 1), món khóa (2) bỏ qua; một bước hoàn tác', $transactions == ['VGD_BIM · Gán VGD ID'] && VGD::BIM::VgdId.valid?(VGD::BIM::VgdId.read(ids[3])) && VGD::BIM::VgdId.read(ids[0]) == shared && VGD::BIM::VgdId.read(ids[2]) == '')
ok('gán VGD ID: báo số món đã gán, đã có và bị khóa', idd.icalls.last[0] == 'message' && idd.icalls.last[1][:text].include?('1 món') && idd.icalls.last[1][:text].include?('khóa'))
bad_id = ->(&block) { begin; block.call; nil; rescue StandardError => e; e.message; end }
ok('gán VGD ID khi các món đã có ID: báo rõ, không mở thao tác', (idd.table_assign_ids({'indexes' => [0, 1]}); idd.icalls.last[1][:text].include?('đã có')) && $transactions.size == 1)
ok('chỉ chọn món khóa: báo lỗi khóa', bad_id.call { idd.table_assign_ids({'indexes' => [2]}) }.to_s.include?('khóa'))
ok('không chọn dòng: báo lỗi; dòng không có trong bảng: báo bảng đã cũ', bad_id.call { idd.table_assign_ids({'indexes' => []}) }.to_s.include?('chọn') && bad_id.call { idd.table_assign_ids({'indexes' => [9]}) }.to_s.include?('Bảng đã cũ'))
$transactions.clear
idd.table_fix_duplicate_ids
ok('sửa ID trùng: món có mã bền nhỏ nhất (10) giữ ID, món 30 nhận ID mới; một bước hoàn tác', $transactions == ['VGD_BIM · Sửa VGD ID trùng'] && VGD::BIM::VgdId.read(ids[1]) == shared && VGD::BIM::VgdId.read(ids[0]) != shared && VGD::BIM::VgdId.valid?(VGD::BIM::VgdId.read(ids[0])))
ok('sửa ID trùng: báo số món đã đổi', idd.icalls.last[1][:text].include?('1 món'))
ok('không còn trùng: báo rõ, không mở thao tác', (idd.table_fix_duplicate_ids; idd.icalls.last[1][:text].include?('Không có') && $transactions.size == 1))
# Mã đối tượng hàng loạt
cde = [IdEnt.new(1), IdEnt.new(2, true), IdEnt.new(3), IdEnt.new(4)]
ccrecs = cde.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, index: i} }
ccrows = [{index: 0, code: ''}, {index: 1, code: ''}, {index: 2, code: 'D07'}, {index: 3, code: 'D01'}]
cdd = D.allocate
cdd.instance_variable_set(:@model, cm)
cdd.instance_variable_set(:@table_records, ccrecs)
cdd.instance_variable_set(:@table_rows, ccrows)
cdd.define_singleton_method(:emit) { |ev, payload| (@ccalls ||= []) << [ev, payload] }
cdd.define_singleton_method(:ccalls) { @ccalls ||= [] }
cdd.define_singleton_method(:table_build) { nil }
bad_code = ->(payload) { begin; cdd.table_assign_codes(payload); nil; rescue StandardError => e; e.message; end }
$writes.clear; $transactions.clear
ok('mã trùng mã của món ngoài danh sách (D01 ở món 3): từ chối, không ghi', bad_code.call({'indexes' => [0, 1, 2], 'prefix' => 'D', 'start' => 1, 'pad' => 2}).to_s.include?('D01') && $writes.empty? && $transactions.empty?)
ok('tham số sai (tiền tố rỗng, số bắt đầu chữ): từ chối', bad_code.call({'indexes' => [0], 'prefix' => '', 'start' => 1, 'pad' => 2}).to_s.include?('tiền tố') && bad_code.call({'indexes' => [0], 'prefix' => 'D', 'start' => 'a', 'pad' => 2}).to_s.include?('Số bắt đầu'))
cdd.table_assign_codes({'indexes' => [0, 1, 2], 'prefix' => 'TB', 'start' => 1, 'pad' => 2})
ok('đặt mã: món 0 được TB01; món khóa (1) bỏ qua; món có mã (2) giữ; ghi đúng trường code, một bước hoàn tác', $transactions == ['VGD_BIM · Đặt mã đối tượng'] && $writes.map { |w| [w[0].equal?(cde[0]), w[1]] } == [[true, {code: 'TB01'}]])
ok('đặt mã: báo số món đã đặt, giữ nguyên và bị khóa', cdd.ccalls.last[1][:text].include?('1 món') && cdd.ccalls.last[1][:text].include?('giữ nguyên') && cdd.ccalls.last[1][:text].include?('khóa'))
ok('không món nào để đặt (đã có mã / khóa): báo lỗi', bad_code.call({'indexes' => [1, 2], 'prefix' => 'TB', 'start' => 1, 'pad' => 2}).to_s.include?('Không có món nào'))
$writes.clear
cdd.table_assign_codes({'indexes' => [2], 'prefix' => 'X', 'start' => 5, 'pad' => 3, 'overwrite' => true})
ok('ghi đè: món đã có mã được đặt lại', $writes.map { |w| w[1] } == [{code: 'X005'}])

# Tầng: lưu danh sách trong model, gán tay (menu ô Tầng), gán theo cao độ
class LevelModel
  attr_reader :attrs
  def initialize; @attrs = {}; end
  def get_attribute(dict, key, default = nil); @attrs.dig(dict, key) || default; end
  def set_attribute(dict, key, value); (@attrs[dict] ||= {})[key] = value; end
  def start_operation(*); true; end
  def commit_operation; true; end
  def abort_operation; true; end
end
lm = LevelModel.new
$model = lm
lve = [IdEnt.new(1), IdEnt.new(2), IdEnt.new(3, true), IdEnt.new(4)]
lrecs = lve.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, index: i} }
lrows = [{index: 0, base_z: 0.0}, {index: 1, base_z: 3350.0}, {index: 2, base_z: 100.0}, {index: 3, base_z: -900.0}]
ld = D.allocate
ld.instance_variable_set(:@model, lm)
ld.instance_variable_set(:@table_records, lrecs)
ld.instance_variable_set(:@table_rows, lrows)
ld.define_singleton_method(:emit) { |ev, payload| (@lcalls ||= []) << [ev, payload] }
ld.define_singleton_method(:lcalls) { @lcalls ||= [] }
ld.define_singleton_method(:table_build) { nil }
ld.define_singleton_method(:show_outline) { nil }
bad_level = ->(&block) { begin; block.call; nil; rescue StandardError => e; e.message; end }
ok('lưu tầng sai dữ liệu: từ chối, model không đổi', bad_level.call { ld.table_levels({'levels' => [{'name' => '', 'elevation' => 0, 'height' => 3000}]}) }.to_s.include?('tên tầng') && VGD::BIM::Levels.read(lm).empty? && bad_level.call { ld.table_levels('x') }.to_s.include?('không hợp lệ'))
ld.table_levels({'levels' => [{'name' => 'Tầng 2', 'elevation' => 3300, 'height' => 3300}, {'name' => 'Tầng 1', 'elevation' => 0, 'height' => 3300}]})
levels = VGD::BIM::Levels.read(lm)
ok('lưu tầng: ghi vào model theo cao độ, báo số tầng', levels.map { |l| l['name'] } == ['Tầng 1', 'Tầng 2'] && ld.lcalls.last[1][:text].include?('2 tầng'))
$transactions.clear
ld.table_assign_levels_auto({'indexes' => [0, 1, 2, 3]})
ok('gán tầng theo cao độ: món 0 → Tầng 1, món 1 → Tầng 2; món khóa (2) bỏ qua; món thấp hơn mọi tầng (3) không gán; một bước hoàn tác', $transactions == ['VGD_BIM · Gán tầng theo cao độ'] && VGD::BIM::Levels.entity_level(lve[0]) == levels[0]['id'] && VGD::BIM::Levels.entity_level(lve[1]) == levels[1]['id'] && VGD::BIM::Levels.entity_level(lve[2]) == '' && VGD::BIM::Levels.entity_level(lve[3]) == '')
ok('gán theo cao độ: báo số món đã gán, món không gán được và bị khóa', ld.lcalls.last[1][:text].include?('2 món') && ld.lcalls.last[1][:text].include?('thấp hơn') && ld.lcalls.last[1][:text].include?('khóa'))
ok('chỉ chọn món khóa hoặc thấp hơn mọi tầng: báo lỗi', bad_level.call { ld.table_assign_levels_auto({'indexes' => [2, 3]}) }.to_s.include?('Không gán được'))
ld.table_edit({'indexes' => [3], 'field' => 'level', 'value' => levels[1]['id']})
ok('gán tay qua ô Tầng: ghi nhãn tầng, không đụng dữ liệu VGD', VGD::BIM::Levels.entity_level(lve[3]) == levels[1]['id'] && lve[3].attrs.keys == ['VGD_BIM_LOC'])
ld.table_edit({'indexes' => [3], 'field' => 'level', 'value' => ''})
ok('bỏ tầng bằng giá trị rỗng', VGD::BIM::Levels.entity_level(lve[3]) == '')
ok('tầng không có trong danh sách: từ chối', bad_level.call { ld.table_edit({'indexes' => [3], 'field' => 'level', 'value' => 'lv_deadbeef'}) }.to_s.include?('không còn trong danh sách'))
lm2 = LevelModel.new
ld.instance_variable_set(:@model, lm2); $model = lm2
ok('chưa có tầng: gán theo cao độ báo cần thêm tầng', bad_level.call { ld.table_assign_levels_auto({'indexes' => [0]}) }.to_s.include?('Chưa có tầng'))
# Phòng: tạo từ mặt đang chọn (chỉ đọc viền), lưu danh sách, gán món theo vị trí, gán tay bằng menu
class RoomPoint; attr_reader :x, :y, :z; def initialize(x, y, z); @x = x; @y = y; @z = z; end; end
class RoomVertex; attr_reader :position; def initialize(x, y, z); @position = RoomPoint.new(x / 25.4, y / 25.4, z / 25.4); end; end
class RoomLoop; def initialize(points); @points = points; end; def vertices; @points.map { |x, y, z| RoomVertex.new(x, y, z) }; end; end
class RoomFace < Sketchup::Face; def initialize(points); @points = points; end; def outer_loop; RoomLoop.new(@points); end; end
class RoomIdentity; def *(point); point; end; end
class RoomModel < LevelModel
  attr_reader :selection
  def initialize; super; @selection = FakeSel.new; end
  def active_path; []; end
  def edit_transform; RoomIdentity.new; end
end
rmm = RoomModel.new
$model = rmm
rme = [IdEnt.new(1), IdEnt.new(2), IdEnt.new(3, true), IdEnt.new(4)]
rmrecs = rme.each_with_index.map { |e, i| {entity: e, path: [e], locked: false, index: i} }
rmrows = [{index: 0, base_x: 1000.0, base_y: 1000.0, base_z: 0.0}, {index: 1, base_x: 9000.0, base_y: 1000.0, base_z: 0.0}, {index: 2, base_x: 1000.0, base_y: 1000.0, base_z: 0.0}, {index: 3, base_x: nil, base_y: nil, base_z: nil}]
rd2 = D.allocate
rd2.instance_variable_set(:@model, rmm)
rd2.instance_variable_set(:@table_records, rmrecs)
rd2.instance_variable_set(:@table_rows, rmrows)
rd2.define_singleton_method(:emit) { |ev, payload| (@rcalls ||= []) << [ev, payload] }
rd2.define_singleton_method(:rcalls) { @rcalls ||= [] }
rd2.define_singleton_method(:table_build) { nil }
rd2.define_singleton_method(:show_outline) { nil }
bad_room = ->(&block) { begin; block.call; nil; rescue StandardError => e; e.message; end }
ok('tạo phòng khi chưa chọn mặt: báo lỗi', bad_room.call { rd2.table_room_from_selection({}) }.to_s.include?('mặt sàn'))
rmm.selection.items = [RoomFace.new([[0, 0, 0], [4000, 0, 0], [4000, 3000, 500]])]
ok('mặt không nằm ngang: báo lỗi, chưa lưu phòng nào', bad_room.call { rd2.table_room_from_selection({}) }.to_s.include?('nằm ngang') && VGD::BIM::Rooms.read(rmm).empty?)
rmm.selection.items = [RoomFace.new([[0, 0, 0], [4000, 0, 0], [4000, 3000, 0], [0, 3000, 0]])]
rd2.table_room_from_selection({'name' => 'Phòng khách', 'number' => 'P01', 'height' => 2800})
rooms = VGD::BIM::Rooms.read(rmm)
ok('tạo phòng từ mặt đang chọn: lưu viền, cao độ sàn, chiều cao; báo diện tích 12 m²', rooms.size == 1 && rooms[0]['boundary'].map { |pt| pt.map(&:round) } == [[0, 0], [4000, 0], [4000, 3000], [0, 3000]] && rooms[0]['height'] == 2800.0 && rd2.rcalls.last[1][:text].include?('12.0'))
rd2.table_room_from_selection({})
ok('phòng thứ hai không đặt tên: tên mặc định, chiều cao mặc định 3000 khi không có tầng', VGD::BIM::Rooms.read(rmm).map { |r| r['name'] }.include?('Phòng 2') && VGD::BIM::Rooms.read(rmm).find { |r| r['name'] == 'Phòng 2' }['height'] == 3000.0)
ok('mã phòng trùng (khác hoa thường): từ chối, không thêm', bad_room.call { rd2.table_room_from_selection({'name' => 'Phòng khác', 'number' => 'p01'}) }.to_s.include?('trùng') && VGD::BIM::Rooms.read(rmm).size == 2)
ok('lưu danh sách phòng sai dữ liệu: từ chối', bad_room.call { rd2.table_rooms({'rooms' => [{'name' => ''}]}) }.to_s.include?('tên phòng') && bad_room.call { rd2.table_rooms('x') }.to_s.include?('không hợp lệ'))
kept = VGD::BIM::Rooms.read(rmm).first(1)
rd2.table_rooms({'rooms' => kept})
ok('lưu danh sách phòng (xóa phòng 2): báo số phòng', VGD::BIM::Rooms.read(rmm).size == 1 && rd2.rcalls.last[1][:text].include?('1 phòng'))
# Cập nhật viền từ đúng một mặt đang chọn: giữ tên / mã / tầng / chiều cao, theo viền và cao độ mới
upd_id = VGD::BIM::Rooms.read(rmm)[0]['id']
rmm.selection.items = [RoomFace.new([[0, 0, 500], [6000, 0, 500], [6000, 3000, 500], [0, 3000, 500]])]
rd2.table_room_update_boundary({'id' => upd_id})
upd = VGD::BIM::Rooms.read(rmm)[0]
ok('cập nhật viền: viền và cao độ theo mặt mới; tên, mã, chiều cao giữ nguyên', upd['boundary'].map { |pt| pt.map(&:round) } == [[0, 0], [6000, 0], [6000, 3000], [0, 3000]] && upd['elevation'].round == 500 && upd['name'] == 'Phòng khách' && upd['number'] == 'P01' && upd['height'] == 2800)
ok('cập nhật viền: có thông báo diện tích mới (18 m²)', rd2.rcalls.last[1][:text].include?('18'))
rmm.selection.items = [RoomFace.new([[0, 0, 0], [1000, 0, 0], [1000, 1000, 0], [0, 1000, 0]]), RoomFace.new([[2000, 0, 0], [3000, 0, 0], [3000, 1000, 0], [2000, 1000, 0]])]
ok('cập nhật viền: chọn nhiều mặt thì từ chối, viền không đổi', bad_room.call { rd2.table_room_update_boundary({'id' => upd_id}) }.to_s.include?('đúng một mặt') && VGD::BIM::Rooms.read(rmm)[0]['boundary'].map { |pt| pt.map(&:round) } == [[0, 0], [6000, 0], [6000, 3000], [0, 3000]])
rmm.selection.items = [RoomFace.new([[0, 0, 0], [1000, 0, 0], [1000, 1000, 0], [0, 1000, 0]])]
ok('cập nhật viền: mã phòng không còn trong danh sách thì báo lỗi', bad_room.call { rd2.table_room_update_boundary({'id' => 'rm_deadbeef'}) }.to_s.include?('không còn trong danh sách'))
ok('cập nhật viền: dữ liệu gửi lên sai thì từ chối', bad_room.call { rd2.table_room_update_boundary({}) }.to_s.include?('không hợp lệ'))
rmm.selection.items = [RoomFace.new([[0, 0, 0], [4000, 0, 0], [4000, 3000, 0], [0, 3000, 0]])]
rd2.table_room_update_boundary({'id' => upd_id}) # trả lại viền 4 x 3 m cho các kiểm tra gán món phía sau
$transactions.clear
rd2.table_assign_rooms_auto({'indexes' => [0, 1, 2, 3]})
rid = VGD::BIM::Rooms.read(rmm)[0]['id']
ok('gán phòng theo vị trí: món 0 trong phòng; món 1 ngoài phòng, món 3 không đo được vị trí, món 2 khóa: không gán; một bước hoàn tác', $transactions == ['VGD_BIM · Gán phòng theo vị trí'] && VGD::BIM::Rooms.entity_room(rme[0]) == rid && [1, 2, 3].all? { |i| VGD::BIM::Rooms.entity_room(rme[i]) == '' })
ok('gán theo vị trí: báo số món đã gán, ngoài phòng và bị khóa', rd2.rcalls.last[1][:text].include?('1 món') && rd2.rcalls.last[1][:text].include?('ngoài mọi phòng') && rd2.rcalls.last[1][:text].include?('khóa'))
ok('chỉ chọn món khóa / ngoài phòng: báo lỗi', bad_room.call { rd2.table_assign_rooms_auto({'indexes' => [1, 2]}) }.to_s.include?('Không gán được'))
rd2.table_edit({'indexes' => [1], 'field' => 'room', 'value' => rid})
ok('gán tay qua ô Phòng: nhãn phòng, không đụng dữ liệu VGD', VGD::BIM::Rooms.entity_room(rme[1]) == rid && rme[1].attrs.keys == ['VGD_BIM_LOC'])
ok('phòng không có trong danh sách: từ chối', bad_room.call { rd2.table_edit({'indexes' => [1], 'field' => 'room', 'value' => 'rm_deadbeef'}) }.to_s.include?('không còn trong danh sách'))
rd2.table_edit({'indexes' => [1], 'field' => 'room', 'value' => ''})
ok('bỏ phòng bằng giá trị rỗng', VGD::BIM::Rooms.entity_room(rme[1]) == '')
# Trừ cửa khỏi tường theo tag cửa (đọc cửa đã thử riêng ở test_room_openings.rb; ở đây giả lập kết quả đọc)
OpeningLayer = Struct.new(:name)
rmm.define_singleton_method(:layers) { [OpeningLayer.new('Untagged'), OpeningLayer.new('A. DOOR')] }
opening_scan = {openings: [{x: 2000, y: -100, z0: 0, z1: 2100, width: 900, height: 2100, exact: false}, {x: 20_000, y: 0, z0: 0, z1: 2100, width: 900, height: 2100, exact: true}], truncated: false}
VGD::BIM::OpeningProbe.define_singleton_method(:collect) { |_model, tags| $opening_tags = tags; opening_scan }
ok('trừ cửa: chưa chọn tag thì báo lỗi', bad_room.call { rd2.table_room_openings({'tags' => []}) }.to_s.include?('ít nhất một tag'))
ok('trừ cửa: tag không có trong model thì báo lỗi', bad_room.call { rd2.table_room_openings({'tags' => ['Không có']}) }.to_s.include?('không có tag'))
ok('trừ cửa: dữ liệu sai bị từ chối', bad_room.call { rd2.table_room_openings('x') }.to_s.include?('không hợp lệ'))
rd2.table_room_openings({'tags' => ['A. DOOR']})
trimmed = VGD::BIM::Rooms.read(rmm)[0]
ok('trừ cửa: phòng ghi 1 cửa 1,89 m2 kèm tag đã chọn', trimmed['openings'] == {'count' => 1, 'area' => 1.89, 'estimated' => 1, 'tags' => ['A. DOOR']} && $opening_tags == ['A. DOOR'])
ok('trừ cửa: tường còn 14 x 2,8 - 1,89 = 37,31 m2', VGD::BIM::Rooms.metrics(trimmed)[:wall_area] == 37.31)
ok('trừ cửa: báo số cửa tìm thấy, cửa không sát phòng nào và cửa ước tính', rd2.rcalls.last[1][:text].include?('tìm thấy 2 cửa') && rd2.rcalls.last[1][:text].include?('1 cửa không nằm sát phòng nào') && rd2.rcalls.last[1][:text].include?('ước tính'))
rd2.table_rooms({'rooms' => VGD::BIM::Rooms.read(rmm).map { |r| r.merge('height' => 2800) }})
ok('sửa phòng ở giao diện (gửi cả danh sách) vẫn giữ số cửa đã trừ', VGD::BIM::Rooms.read(rmm)[0]['openings'] && VGD::BIM::Rooms.read(rmm)[0]['openings']['count'] == 1)
rmm.selection.items = [RoomFace.new([[0, 0, 0], [4000, 0, 0], [4000, 3000, 0], [0, 3000, 0]])]
rd2.table_room_update_boundary({'id' => VGD::BIM::Rooms.read(rmm)[0]['id']})
ok('cập nhật viền: bỏ số cửa đã trừ và nhắc trừ lại', !VGD::BIM::Rooms.read(rmm)[0].key?('openings') && rd2.rcalls.last[1][:text].include?('Trừ cửa khỏi tường lại'))
# Dò phòng từ tường (chỉ đọc; tạo phòng chỉ khi áp dụng, một bước hoàn tác)
class WallFace < Sketchup::Face
  def initialize(x0, y0, x1, y1, h = 2800); @pts = [[x0, y0, 0], [x1, y1, 0], [x1, y1, h], [x0, y0, h]]; end
  def outer_loop; @loop ||= RoomLoop.new(@pts); end
  def loops; [outer_loop]; end
end
box_walls = ->(x0, y0, x1, y1, h = 2800) { [WallFace.new(x0, y0, x1, y0, h), WallFace.new(x1, y0, x1, y1, h), WallFace.new(x1, y1, x0, y1, h), WallFace.new(x0, y1, x0, y0, h)] }
rmm.selection.items = []
ok('dò phòng khi chưa chọn gì: báo lỗi', bad_room.call { rd2.table_room_detect({}) }.to_s.include?('chọn các tường'))
class FloorOnly < RoomFace; def loops; [outer_loop]; end; end
rmm.selection.items = [FloorOnly.new([[0, 0, 0], [4000, 0, 0], [4000, 3000, 0], [0, 3000, 0]])]
ok('dò phòng: chọn mặt sàn (không có mặt đứng) báo lỗi', bad_room.call { rd2.table_room_detect({}) }.to_s.include?('không có mặt đứng'))
rmm.selection.items = box_walls.call(0, 0, 4000, 3000, 2000)
ok('dò phòng: cắt cao hơn tường thì báo lỗi, nói rõ chiều cao tường', bad_room.call { rd2.table_room_detect({'cut' => 2400}) }.to_s.include?('nằm trên đỉnh tường'))
ok('dò phòng: độ cao cắt sai bị từ chối', bad_room.call { rd2.table_room_detect({'cut' => 'x'}) }.to_s.include?('Độ cao cắt') && bad_room.call { rd2.table_room_detect({'cut' => 0}) }.to_s.include?('Độ cao cắt') && bad_room.call { rd2.table_room_detect({'min_width' => 5}) }.to_s.include?('Bề rộng'))
ok('dò phòng: dữ liệu gửi lên sai bị từ chối', bad_room.call { rd2.table_room_detect('x') }.to_s.include?('không hợp lệ'))
rmm.selection.items = box_walls.call(0, 0, 8000, 3000) + [WallFace.new(4000, 0, 4000, 3000)]
before = VGD::BIM::Rooms.read(rmm).size
rd2.rcalls.clear
rd2.table_room_detect({})
detect = rd2.rcalls.find { |c| c[0] == 'room_detect' }[1]
ok('dò phòng: xem trước hai vùng 12 m2, chưa tạo phòng nào, không đổi model', detect[:regions].size == 2 && detect[:regions].all? { |r| r[:area] == 12.0 } && VGD::BIM::Rooms.read(rmm).size == before)
ok('dò phòng: có dấu nhận dạng riêng, độ cao cắt mặc định 2400 và chiều cao tường', detect[:regions].map { |r| r[:sig] }.uniq.size == 2 && detect[:cut] == 2400.0 && detect[:height] == 2800)
sigs = detect[:regions].map { |r| r[:sig] }
ok('tạo từ vùng dò: thiếu danh sách tích bị từ chối', bad_room.call { rd2.table_room_detect_apply({'keep' => []}) }.to_s.include?('tích ít nhất') && bad_room.call { rd2.table_room_detect_apply({}) }.to_s.include?('tích ít nhất'))
ok('tạo từ vùng dò: dấu nhận dạng không còn khớp thì báo dò lại', bad_room.call { rd2.table_room_detect_apply({'keep' => ['0:0:1']}) }.to_s.include?('Dò phòng lại'))
$transactions.clear
rd2.table_room_detect_apply({'keep' => [sigs[0]], 'name' => 'Sảnh', 'height' => 2800})
made = VGD::BIM::Rooms.read(rmm)
ok('tạo từ vùng dò: chỉ tạo vùng được tích, tên theo ô nhập', made.size == before + 1 && made.last['name'] == 'Sảnh' && made.last['height'] == 2800.0)
ok('tạo từ vùng dò: viền đúng 4 x 3 m, cao độ sàn theo chân tường (0)', made.last['boundary'].map { |pt| pt.map(&:round) }.sort == [[0, 0], [0, 3000], [4000, 0], [4000, 3000]].sort && made.last['elevation'].round == 0)
ok('tạo từ vùng dò: báo diện tích 12 m2', rd2.rcalls.last(2).any? { |c| c[0] == 'message' && c[1][:text].include?('12.0') })
rd2.table_room_detect_apply({'keep' => sigs})
ok('tạo cả hai vùng: tên mặc định tăng dần, không trùng', VGD::BIM::Rooms.read(rmm).map { |r| r['name'] }.uniq.size == VGD::BIM::Rooms.read(rmm).size)
rd2.table_rooms({'rooms' => VGD::BIM::Rooms.read(rmm).first(1)}) # trả danh sách phòng về như trước cho các kiểm tra sau
# Thư viện vật liệu: lưu trên máy, kiểm tra lại dữ liệu
ok('lưu vật liệu sai dữ liệu: từ chối, thư viện không đổi', bad_room.call { rd2.material_library_save({'items' => [{'name' => '', 'unit' => 'm2'}]}) }.to_s.include?('tên vật liệu') && bad_room.call { rd2.material_library_save('x') }.to_s.include?('không hợp lệ') && VGD::BIM::MaterialLibrary.read.empty?)
rd2.material_library_save({'items' => [{'name' => 'MFC Oak', 'code' => 'MFC01', 'unit' => 'm2', 'price' => 285_000, 'waste' => 5, 'sketchup_material' => 'Gỗ sồi'}]})
ok('lưu vật liệu: ghi vào thư viện trên máy, báo số vật liệu', VGD::BIM::MaterialLibrary.read.map { |i| i['code'] } == ['MFC01'] && rd2.rcalls.last[1][:text].include?('1 vật liệu'))
VGD::BIM::MaterialLibrary.write([])
# Tab Kiểm tra: gán VGD ID cho mọi món chưa có (bỏ qua món khóa), một bước hoàn tác, rồi hiện lại kết quả
$model = cm
vents = [IdEnt.new(1), IdEnt.new(2), IdEnt.new(3, true), IdEnt.new(4)]
vents[3].set_attribute('VGD_BIM_ID', 'guid', VGD::BIM::VgdId.generate)
vd = D.allocate
vd.instance_variable_set(:@model, cm)
vd.instance_variable_set(:@validation, vents.map { |e| {entity: e, path: [e], locked: false} })
vd.define_singleton_method(:emit) { |ev, payload| (@icalls ||= []) << [ev, payload] }
vd.define_singleton_method(:icalls) { @icalls ||= [] }
vd.define_singleton_method(:emit_validation) { (@icalls ||= []) << ['validation', nil] }
$transactions.clear
vd.validation_assign_ids
ok('kiểm tra: gán ID cho món chưa có (0, 1), món khóa (2) bỏ qua, món có ID (3) giữ nguyên; một bước hoàn tác và hiện lại kết quả',
   $transactions == ['VGD_BIM · Gán VGD ID'] && [0, 1].all? { |i| VGD::BIM::VgdId.valid?(VGD::BIM::VgdId.read(vents[i])) } && VGD::BIM::VgdId.read(vents[2]).empty? &&
   vd.icalls.map(&:first) == ['validation', 'message'] && vd.icalls.last[1][:text].include?('2 món') && vd.icalls.last[1][:text].include?('1 món bị khóa'))
$transactions.clear
vd.validation_assign_ids
ok('kiểm tra: không còn món nào cần gán thì báo rõ, không mở thao tác', $transactions.empty? && vd.icalls.last[1][:text].include?('đều đã có'))
# Luật kiểm tra tự đặt: lưu trong model, chạy trên dòng của bảng (chỉ đọc)
km = LevelModel.new
$model = km
kd = D.allocate
kd.instance_variable_set(:@model, km)
kd.define_singleton_method(:emit) { |ev, payload| (@kcalls ||= []) << [ev, payload] }
kd.define_singleton_method(:kcalls) { @kcalls ||= [] }
kd.define_singleton_method(:table_build) { @built = (@built || 0) + 1 }
kd.instance_variable_set(:@table_rows, [{index: 0, lenX: 650, level: ''}, {index: 1, lenX: 900, level: 'T1'}])
bad_rule = ->(&b) { begin; b.call; nil; rescue StandardError => e; e.message; end }
ok('chạy khi chưa có luật: báo lỗi', bad_rule.call { kd.check_rules_run }.to_s.include?('Chưa có luật'))
ok('lưu luật có cột không có trong bảng: từ chối, model không đổi', bad_rule.call { kd.check_rules_save({'rules' => [{'name' => 'X', 'column' => 'zzz', 'op' => 'empty', 'severity' => 'INFO'}]}) }.to_s.include?('không có trong bảng') && km.attrs.empty?)
ok('lưu luật không phải Hash: từ chối', bad_rule.call { kd.check_rules_save([]) }.to_s.include?('không hợp lệ'))
kd.check_rules_save({'rules' => [{'name' => 'Cửa hẹp', 'column' => 'lenX', 'op' => 'lt', 'value' => '700', 'severity' => 'WARNING', 'message' => ''}, {'name' => 'Thiếu tầng', 'column' => 'level', 'op' => 'empty', 'severity' => 'INFO'}]})
ok('lưu luật: ghi vào model, dựng lại bảng, báo số luật', VGD::BIM::CheckRules.read(km).size == 2 && kd.instance_variable_get(:@built) == 1 && kd.kcalls.last[1][:text].include?('2 luật'))
kd.check_rules_run
res = kd.kcalls.last
ok('chạy luật: gửi check_results với đúng dòng vi phạm', res[0] == 'check_results' && res[1][:results].map { |r| [r[:name], r[:index]] } == [['Cửa hẹp', 0], ['Thiếu tầng', 0]] && res[1][:rows] == 2 && res[1][:rules] == 2)
# Mốc phiên bản: chụp từ bảng, lưu trong model, so sánh (chỉ đọc), xóa
sm = LevelModel.new
$model = sm
sd = D.allocate
sd.instance_variable_set(:@model, sm)
sd.define_singleton_method(:emit) { |ev, payload| (@scalls ||= []) << [ev, payload] }
sd.define_singleton_method(:scalls) { @scalls ||= [] }
sd.instance_variable_set(:@table_rows, [{index: 0, pid: 11, vgd_id: '', name: 'Tu', lenX: 600.0}, {index: 1, pid: 12, vgd_id: '', name: 'Ban', lenX: 900.0}])
bad_snap = ->(&b) { begin; b.call; nil; rescue StandardError => e; e.message; end }
ok('chụp mốc không tên: từ chối, model không đổi', bad_snap.call { sd.snapshot_save({'name' => ' '}) }.to_s.include?('tên mốc') && sm.attrs.empty?)
sd.snapshot_save({'name' => 'Ban dau'})
ok('chụp mốc: lưu vào model, gửi danh sách gọn và báo số món', VGD::BIM::Snapshots.read(sm).size == 1 && sd.scalls[-2][0] == 'snapshots' && sd.scalls[-2][1][0]['count'] == 2 && sd.scalls.last[1][:text].include?('2 món'))
sid = VGD::BIM::Snapshots.read(sm)[0]['id']
sd.instance_variable_set(:@table_rows, [{index: 0, pid: 11, vgd_id: '', name: 'Tu', lenX: 650.0}, {index: 1, pid: 13, vgd_id: '', name: 'Ghe', lenX: 400.0}])
sd.snapshot_compare({'id' => sid})
diff = sd.scalls.last
ok('so sánh: gửi snapshot_diff đúng món mới / không còn / đổi', diff[0] == 'snapshot_diff' && diff[1]['added'].map { |a| a['name'] } == ['Ghe'] && diff[1]['removed'].map { |r| r['name'] } == ['Ban'] && diff[1]['changed'].map { |c| c['name'] } == ['Tu'] && diff[1]['name'] == 'Ban dau')
ok('so sánh mốc không có: lỗi', bad_snap.call { sd.snapshot_compare({'id' => 'sn_00000000'}) }.to_s.include?('Không tìm thấy'))
sd.snapshot_list
ok('danh sách mốc: gửi đúng một mốc', sd.scalls.last[0] == 'snapshots' && sd.scalls.last[1].size == 1)
# Mở file khác: thao tác mốc phải theo file đang mở (không đọc nhầm mốc file cũ)
refreshed = []
sd.define_singleton_method(:refresh) { refreshed << :yes }
sd.snapshot_list
$model = LevelModel.new
sd.snapshot_list
ok('model đang mở khác với model của cửa sổ: nạp lại cửa sổ trước khi đọc mốc', refreshed == [:yes])
refreshed.clear
sd.instance_variable_set(:@model, $model)
sd.snapshot_list
ok('cùng file: không nạp lại', refreshed.empty?)
$model = sm
sd.instance_variable_set(:@model, sm)
sd.singleton_class.send(:remove_method, :refresh)
ok('xóa mốc không có: lỗi', bad_snap.call { sd.snapshot_delete({'id' => 'sn_00000000'}) }.to_s.include?('Không tìm thấy'))
sd.snapshot_delete({'id' => sid})
ok('xóa mốc: model hết mốc', VGD::BIM::Snapshots.read(sm).empty? && sd.scalls.last[1][:text].include?('xóa'))
# Tab quét (Quét & xuất, Phân loại, Kiểm tra) không tự quét khi mở: chỉ quét sau khi bấm Quét ngay (scan_start); đổi tab thì chờ lại
qd = D.allocate
qd.instance_variable_set(:@ready, true)
qd.instance_variable_set(:@scan_armed, false)
refreshed = 0
qd.define_singleton_method(:refresh) { refreshed += 1 }
qd.switch_mode('scan')
ok('mở tab Quét & xuất: chưa bật quét', qd.instance_variable_get(:@scan_armed) == false && refreshed == 1)
qd.scan_start
ok('bấm Quét ngay: bật quét và làm mới một lần', qd.instance_variable_get(:@scan_armed) == true && refreshed == 2)
qd.switch_mode('mapping')
ok('đổi sang tab Phân loại: tắt quét, phải bấm Quét ngay lại', qd.instance_variable_get(:@scan_armed) == false)
qd.scan_start; qd.switch_mode('validate_model')
ok('đổi sang tab Kiểm tra: tắt quét', qd.instance_variable_get(:@scan_armed) == false)
$model = ORIGINAL_MODEL
$vgd_data = {}

# Cầu nối dữ liệu: mở file (chỉ đọc), xem trước, áp dụng vào món (một bước hoàn tác, bỏ qua món khóa, giá trị sai và ô bỏ tick)
require 'tmpdir'
bdir = Dir.mktmpdir('bridge_dialog')
bpath = File.join(bdir, 'in.csv')
File.write(bpath, "VGD ID,Tên,Xuất xứ,Đơn giá\nvgd-1,Cửa chính,Hafele,1500000\nvgd-2,Cửa phụ,,abc\nvgd-3,Khóa,X,5\nvgd-9,Không có,,\n")
bents = [EditEnt.new('A'), EditEnt.new('B'), EditEnt.new('C', true)]
brecs = bents.map { |e| {entity: e, path: [e], locked: false} }
brows = bents.each_with_index.map { |e, i| {index: i, name: e.name, vgd_id: "VGD-#{i + 1}", code: '', owner: '', price: nil, description: '', url: '', size: ''} }
bd = D.allocate
$model = EditModel.new
bd.instance_variable_set(:@model, $model)
bd.instance_variable_set(:@table_rows, brows)
bd.instance_variable_set(:@table_records, brecs)
bcalls = []
bd.define_singleton_method(:emit) { |ev, payload| bcalls << [ev, payload] }
bd.define_singleton_method(:table_build) { bcalls << [:build] }
bd.define_singleton_method(:show_outline) { bcalls << [:outline] }
$picked = bpath
bd.bridge_open
opened = bcalls.find { |c| c[0] == 'bridge_file' }[1]
ok('cầu nối: mở file trả tiêu đề, số dòng, gợi ý khớp VGD ID và ánh xạ cột', opened[:headers] == ['VGD ID', 'Tên', 'Xuất xứ', 'Đơn giá'] && opened[:count] == 4 && opened[:suggest][:match_column] == 'VGD ID' && opened[:suggest][:mapping] == {'Tên' => 'name', 'Xuất xứ' => 'owner', 'Đơn giá' => 'price'})
bopts = {'match_by' => 'vgd_id', 'match_column' => 'VGD ID', 'mapping' => opened[:suggest][:mapping]}
bd.bridge_preview(bopts)
bplan = bcalls.find { |c| c[0] == 'bridge_preview' }[1]
ok('cầu nối: xem trước không đổi gì trong model', bents.map(&:name) == %w[A B C] && bplan[:counts][:ok] == 2 && bplan[:counts][:locked] == 1 && bplan[:counts][:unmatched] == 1 && bplan[:counts][:errors] == 1)
$transactions.clear
bd.bridge_apply(bopts.merge('skip' => [[2, 'owner']]))
ok('cầu nối: áp dụng đổi tên đúng món, bỏ món khóa, giá trị sai và ô bỏ tick; một bước hoàn tác', bents.map(&:name) == ['Cửa chính', 'Cửa phụ', 'C'] && $transactions == ['VGD_BIM · Nhập dữ liệu từ file'] && bents[0].attrs.dig('VGD_BIM_TABLE', 'price').nil? == false)
ok('cầu nối: áp dụng đọc lại bảng và báo số giá trị', bcalls.any? { |c| c[0] == :build } && bcalls.last[1][:text].include?('3 giá trị cho 2 đối tượng'))
berr = ->(payload) { begin; bd.bridge_apply(payload); nil; rescue StandardError => e; e.message; end }
ok('cầu nối: không còn thay đổi nào để áp dụng thì báo lỗi, không ghi', berr.call(bopts.merge('skip' => [[2, 'name'], [2, 'owner'], [2, 'price'], [3, 'name']])).to_s.include?('Không có thay đổi'))
bd.instance_variable_set(:@bridge_file, nil)
ok('cầu nối: chưa mở file thì báo lỗi', berr.call(bopts).to_s.include?('Chưa mở file'))
$picked = nil
$model = ORIGINAL_MODEL

# Sửa món bằng plugin dựng hình (cầu nối, lệnh edit)
class SrcEnt < Sketchup::Group
  attr_reader :attrs
  def initialize(plugin); @attrs = plugin ? {'VGD_BIM_SOURCE' => {'plugin' => plugin}} : {}; end
  def valid?; true; end
  def locked?; false; end
  def get_attribute(d, k, default = nil); (@attrs[d] || {}).fetch(k, default); end
end
se = [SrcEnt.new(nil), SrcEnt.new('vgd_structure'), SrcEnt.new('vgd_structure'), SrcEnt.new('vgd_structure')]
sd = D.allocate
sd.instance_variable_set(:@model, $model)
sd.instance_variable_set(:@table_rows, se.each_with_index.map { |_e, i| {index: i} })
sd.instance_variable_set(:@table_records, se.map { |e| {entity: e, path: [e], locked: false} })
scalls = []
sd.define_singleton_method(:emit) { |ev, payload| scalls << [ev, payload] }
src_err = ->(payload) { begin; sd.table_edit_source(payload); nil; rescue StandardError => e; e.message; end }
VGD::Bridge.providers.clear
ok('sửa bằng plugin: món không do plugin tạo ra bị từ chối', src_err.call({'index' => 0}).to_s.include?('không do plugin dựng hình'))
ok('sửa bằng plugin: plugin chưa cài thì báo cài qua VGD Center', src_err.call({'index' => 1}).to_s.include?('Chưa cài plugin vgd_structure'))
VGD::Bridge.register('vgd_structure', {bridge_version: 1, version: '0', provides: ['structure_element'], commands: {}})
ok('sửa bằng plugin: plugin chưa có lệnh edit thì báo rõ, không đoán', src_err.call({'index' => 1}).to_s.include?('chưa hỗ trợ sửa'))
edited = []
VGD::Bridge.register('vgd_structure', {bridge_version: 1, version: '0', provides: ['structure_element'], commands: {'edit' => ->(model, entity) { edited << [model, entity] }}})
sd.table_edit_source({'index' => 2})
ok('sửa bằng plugin: gọi lệnh edit của plugin nguồn với model và đúng đối tượng của dòng, báo đã mở', edited.size == 1 && edited[0][0].equal?($model) && edited[0][1].equal?(se[2]) && scalls.last[0] == 'message' && scalls.last[1][:text].include?('vgd_structure'))
VGD::Bridge.register('vgd_structure', {bridge_version: 2, version: '0', provides: ['structure_element'], commands: {'edit' => ->(*) { edited << :sai }}})
ok('sửa bằng plugin: khác phiên bản cầu nối thì không gọi', src_err.call({'index' => 2}).to_s.include?('chưa hỗ trợ') && edited.size == 1)
VGD::Bridge.register('vgd_structure', {bridge_version: 1, version: '0', provides: ['structure_element'], commands: {'edit' => ->(*) { raise 'plugin lỗi' }}})
ok('sửa bằng plugin: lỗi của plugin được báo ra, không nuốt', src_err.call({'index' => 3}) == 'plugin lỗi')
ok('sửa bằng plugin: chỉ số dòng sai hoặc không phải số bị từ chối', !src_err.call({'index' => 99}).nil? && !src_err.call({'index' => 'abc'}).nil?)
ok('dòng của bảng có mã plugin nguồn (Table.source_plugin)', VGD::BIM::Table.source_plugin(se[1]) == 'vgd_structure' && VGD::BIM::Table.source_plugin(se[0]) == '' && VGD::BIM::Table.source_plugin(Object.new) == '')
VGD::Bridge.providers.clear

# ---- Khóa sheet (ui/dialog.rb: table_lock, table_lock_apply, table_selection_changed; core/sheet_lock.rb) ----
# Sheet khóa giữ đúng các món đã khóa, bỏ qua lựa chọn trong SketchUp; mở sheet thường thì bảng theo lựa chọn như trước.
def lock_group(pid, children = [])
  g = Sketchup::Group.allocate
  defn = Struct.new(:entities).new(children)
  g.define_singleton_method(:persistent_id) { pid }
  g.define_singleton_method(:valid?) { true }
  g.define_singleton_method(:transformation) { Geom::Transformation.new }
  g.define_singleton_method(:definition) { defn }
  g
end
class LockModel
  attr_accessor :active_path
  attr_reader :entities, :selection
  def initialize(entities); @entities = entities; @active_path = []; @selection = FakeSel.new; end
  def edit_transform; Geom::Transformation.new; end
end
$lock_builds = 0
$lock_emits = []
lock_kid = lock_group(21)
lock_grp = lock_group(11, [lock_kid])
lock_loose = lock_group(12)
lock_model = LockModel.new([lock_grp, lock_loose])
$model = lock_model
ld = D.allocate
ld.instance_variable_set(:@model, lock_model)
ld.define_singleton_method(:table_build) { $lock_builds += 1 }
ld.define_singleton_method(:emit) { |event, payload| $lock_emits << [event, payload] }
lock_model.selection.items.replace([lock_loose])
ld.table_scan_selection!
ok('khóa: sheet thường theo lựa chọn (món đứng riêng)', ld.instance_variable_get(:@table_scope) == [lock_loose])
ld.table_lock('action' => 'on')
ok('khóa: lưu đúng chuỗi mã bền của lựa chọn', $lock_emits.last[0] == 'sheet_lock' && $lock_emits.last[1][:lock]['items'] == [%w[12]])
ld.table_lock_apply('lock' => {'items' => [%w[11 21]]})
ok('mở sheet khóa: bảng là món lồng đã khóa, không theo lựa chọn', ld.instance_variable_get(:@table_scope) == [lock_kid] && ld.instance_variable_get(:@table_missing) == 0 && $lock_builds >= 1)
ld.table_lock_apply('lock' => {'items' => [%w[11 21], %w[99]]})
ok('món đã khóa không còn trong model: đếm thiếu, món còn lại vẫn hiện', ld.instance_variable_get(:@table_missing) == 1 && ld.instance_variable_get(:@table_scope) == [lock_kid])
lock_model.selection.items.replace([lock_grp])
before_builds = $lock_builds
ld.table_lock_apply('lock' => {'items' => [%w[11 21]]})
ld.table_selection_changed
ok('sheet khóa: chọn món khác trong SketchUp không đổi bảng', ld.instance_variable_get(:@table_scope) == [lock_kid] && $lock_builds == before_builds + 1)
ld.table_lock_apply('lock' => nil)
ok('mở khóa: bảng quay về lựa chọn hiện tại', ld.instance_variable_get(:@table_lock).nil? && ld.instance_variable_get(:@table_scope) == [lock_grp])
ok('thao tác khóa lạ bị từ chối', (begin; ld.table_lock('action' => 'off'); false; rescue StandardError => e; e.message.include?('không hợp lệ'); end))
ok('khóa sai định dạng bị từ chối, bảng không đổi', (begin; ld.table_lock_apply('lock' => {'items' => [['x']]}); false; rescue StandardError => e; e.message.include?('không hợp lệ'); end) && ld.instance_variable_get(:@table_scope) == [lock_grp])

puts $fails.zero? ? 'Done: tất cả PASS' : "Done: #{$fails} FAIL"
