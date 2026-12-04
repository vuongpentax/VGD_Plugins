# Test nhập cao độ để dời món (core/elevation.rb logic thuần, ui/elevation_actions.rb phần gọi SketchUp bằng SketchUp giả lập).
# Ma trận 4x4 trong test tự cài đặt độc lập với code (nhân, nghịch đảo Gauss-Jordan), không dùng công thức của plugin.
# Chạy: ruby dev/test_elevation.rb
require 'tmpdir'
ENV['VGD_BIM_DATA_DIR'] ||= Dir.mktmpdir('vgd_bim_elev')
ROOT = ARGV[0] || File.expand_path('../runtime/vgd_bim', __dir__)
$fails = 0
def ok(name, cond); puts(cond ? "PASS  #{name}" : "FAIL  #{name}"); $fails += 1 unless cond; end
def raises(&block); block.call; nil; rescue StandardError => e; e.message; end

require File.join(ROOT, 'core/elevation')
E = VGD::BIM::Elevation

# ---- Logic thuần: Elevation.value! ----
ok('value!: số hợp lệ', E.value!(3350) == 3350.0 && E.value!(-120.5) == -120.5)
ok('value!: chữ không phải số bị từ chối', raises { E.value!('3350') }.to_s.include?('phải là một số'))
ok('value!: nil bị từ chối', !raises { E.value!(nil) }.nil?)
ok('value!: NaN / vô hạn bị từ chối', !raises { E.value!(Float::NAN) }.nil? && !raises { E.value!(Float::INFINITY) }.nil?)
ok('value!: ngoài ±1 km bị từ chối (nhầm đơn vị)', raises { E.value!(2_000_000) }.to_s.include?('giới hạn'))
ok('value!: đúng biên 1 km vẫn nhận', E.value!(1_000_000) == 1_000_000.0)

# ---- Logic thuần: Elevation.plan ----
item = ->(index, z, floor = nil, **flags) { {index: index, z: z, floor: floor, locked: false, shared: false}.merge(flags) }
plan = E.plan([item.(0, 0.0), item.(1, 900.0), item.(2, 2400.0)], 'elev_origin', 2400)
ok('plan cốt 0: món thấp phải dời, món đã đúng nằm ở same', plan[:moves].map { |m| m[:index] } == [0, 1] && plan[:same].map { |m| m[:index] } == [2])
ok('plan cốt 0: cao độ đích là đúng số nhập cho mọi món', plan[:moves].all? { |m| m[:target] == 2400.0 } && plan[:same][0][:target] == 2400.0)
lv = E.plan([item.(0, 3350.0, 3000.0), item.(1, 0.0, 0.0), item.(2, 100.0, nil)], 'elev_level', 900)
ok('plan sàn tầng: đích = sàn tầng của từng món + số nhập (3900 và 900)', lv[:moves].map { |m| [m[:index], m[:target]] } == [[0, 3900.0], [1, 900.0]])
ok('plan sàn tầng: món chưa gán tầng bị bỏ qua và đếm', lv[:no_level] == [2])
ok('plan sàn tầng: số âm = thấp hơn sàn tầng', E.plan([item.(0, 3000.0, 3000.0)], 'elev_level', -50)[:moves][0][:target] == 2950.0)
ok('plan: món bị khóa bỏ qua', E.plan([item.(0, 0.0, nil, locked: true)], 'elev_origin', 100)[:locked] == [0])
ok('plan: món trong component nhiều bản sao bỏ qua', E.plan([item.(0, 0.0, nil, shared: true)], 'elev_origin', 100)[:shared] == [0])
ok('plan: không đo được vị trí thì bỏ qua', E.plan([item.(0, nil)], 'elev_origin', 100)[:unmeasured] == [0])
ok('plan: lệch dưới 0,05 mm coi là đã đúng', E.plan([item.(0, 1000.04)], 'elev_origin', 1000)[:same].size == 1 && E.plan([item.(0, 1000.06)], 'elev_origin', 1000)[:moves].size == 1)
ok('plan: cột không hỗ trợ bị từ chối', !raises { E.plan([], 'lenZ', 10) }.nil?)
far = E.plan([item.(0, 0.0, 999_000.0)], 'elev_level', 900_000)
ok('plan sàn tầng: đích vượt ±1 km bị bỏ qua, không dời', far[:out_of_range] == [0] && far[:moves].empty?)
ok('notes: rỗng khi không bỏ món nào, có đủ lý do khi có', E.notes(plan) == '' && E.notes(lv).include?('chưa gán tầng') && E.notes(E.plan([item.(0, 0.0, nil, locked: true), item.(1, 0.0, nil, shared: true)], 'elev_origin', 5)).include?('bị khóa'))
ok('mm_text: bỏ số 0 thừa', E.mm_text(3350.0) == '3350' && E.mm_text(-120.54) == '-120.5' && E.mm_text(0.0) == '0')

# ---- Phần gọi SketchUp, với ma trận 4x4 độc lập ----
module Geom
  class Point3d
    attr_reader :x, :y, :z
    def initialize(x, y, z); @x = x; @y = y; @z = z; end
  end
  # Ma trận 4x4 theo hàng (m[r][c]), điểm là cột; a * b = áp b trước rồi a (như SketchUp).
  class Transformation
    attr_reader :m
    def initialize(m = nil); @m = m || (0..3).map { |r| (0..3).map { |c| r == c ? 1.0 : 0.0 } }; end
    def self.translation(v); t = new; t.m[0][3], t.m[1][3], t.m[2][3] = v; t; end
    def self.rotation_z(deg); a = deg * Math::PI / 180; t = new; t.m[0][0] = Math.cos(a); t.m[0][1] = -Math.sin(a); t.m[1][0] = Math.sin(a); t.m[1][1] = Math.cos(a); t; end
    def self.scaling(k); t = new; 3.times { |i| t.m[i][i] = k }; t; end
    def *(other); Transformation.new((0..3).map { |r| (0..3).map { |c| (0..3).sum { |k| @m[r][k] * other.m[k][c] } } }); end
    def origin; Point3d.new(@m[0][3], @m[1][3], @m[2][3]); end
    def inverse
      a = @m.map(&:dup); inv = (0..3).map { |r| (0..3).map { |c| r == c ? 1.0 : 0.0 } }
      4.times do |i|
        pivot = (i..3).max_by { |r| a[r][i].abs }
        a[i], a[pivot] = a[pivot], a[i]; inv[i], inv[pivot] = inv[pivot], inv[i]
        d = a[i][i]; a[i] = a[i].map { |v| v / d }; inv[i] = inv[i].map { |v| v / d }
        4.times { |r| next if r == i; f = a[r][i]; a[r] = a[r].zip(a[i]).map { |x, y| x - f * y }; inv[r] = inv[r].zip(inv[i]).map { |x, y| x - f * y } }
      end
      Transformation.new(inv)
    end
  end
end
module Sketchup
  class Group
    attr_accessor :transformation, :locked, :level
    def initialize(tr = Geom::Transformation.new, locked: false); @transformation = tr; @locked = locked; @valid = true; end
    def valid?; @valid; end
    def locked?; @locked; end
    def definition_object; @definition ||= Struct.new(:instances).new([self]); end
    def make_shared_with(other); @definition = other.definition_object; @definition.instances << self; end
    def get_attribute(dict, key, default = nil); dict == 'VGD_BIM_LOC' && key == 'level' && @level ? @level : default; end
  end
  class ComponentInstance < Group; end
  def self.active_model; $model; end
end
module VGD; module BIM; def self.log(m); end; end; end
module VGD::BIM::Geometry
  INCH_MM = 25.4
  def self.definition(entity); entity.definition_object; end
  def self.path_transform(path); path.inject(Geom::Transformation.new) { |total, e| total * e.transformation }; end
end
%w[core/levels].each { |f| require File.join(ROOT, f) }
module VGD::BIM::Data
  def self.transaction(model, name = nil); $transactions << name; model.start; begin; r = yield; model.commit; r; rescue StandardError; model.abort; raise; end; end
end
class FakeModel
  attr_reader :entities_state
  def initialize(levels); @levels = levels; end
  def get_attribute(dict, key, default = nil); dict == 'VGD_BIM_MODEL' && key == 'levels' ? JSON.generate(@levels) : default; end
  def start; @snapshot = $all.map { |e| [e, e.transformation] }; end
  def commit; @snapshot = nil; end
  def abort; @snapshot.each { |e, t| e.transformation = t }; @snapshot = nil; end
end
require 'json'
require File.join(ROOT, 'ui/elevation_actions')
class FakeDialog
  include VGD::BIM::UI::ElevationActions
  include VGD::BIM
  attr_reader :events
  def initialize(model, records); @model = model; @table_records = records; @events = []; @builds = 0; end
  def check_model!; raise 'Mô hình đã thay đổi. Hãy làm mới trước khi tiếp tục.' unless @model == Sketchup.active_model; end
  def table_indexes(payload); payload['indexes'].map { |v| Integer(v.to_s, 10) }.uniq; end
  def emit(event, payload); @events << [event, payload]; end
  def table_build; @builds += 1; end
  def show_outline; end
  def message; (@events.reverse.find { |e, _| e == 'message' } || [nil, {}])[1]; end
end
module VGD::BIM::UI; end
$confirm = true
$confirm_asked = []
module UI; def self.messagebox(text, kind); $confirm_asked << text; $confirm ? IDYES : IDNO; end; end
MB_YESNO = 4; IDYES = 6; IDNO = 7

$transactions = []
mm = 1 / 25.4 # inch cho mỗi mm
F1 = 'lv_aaaaaaaa'; F2 = 'lv_bbbbbbbb'
model = FakeModel.new([{'id' => F1, 'name' => 'Tầng 1', 'elevation' => 0.0, 'height' => 3000.0}, {'id' => F2, 'name' => 'Tầng 2', 'elevation' => 3000.0, 'height' => 3000.0}])
$model = model
z_mm = ->(record) { (VGD::BIM::Geometry.path_transform(record[:path]).origin.z * 25.4) }
xy_mm = ->(record) { o = VGD::BIM::Geometry.path_transform(record[:path]).origin; [(o.x * 25.4).round(6), (o.y * 25.4).round(6)] }
rec = ->(entity, parents = []) { {entity: entity, path: parents + [entity]} }
T = Geom::Transformation

# Gốc model: món ở cao 0, 900 và 3350 mm, món thứ hai có xoay 30° quanh Z và dịch ngang
a = Sketchup::Group.new(T.translation([100 * mm, 50 * mm, 0]))
b = Sketchup::Group.new(T.translation([500 * mm, -80 * mm, 900 * mm]) * T.rotation_z(30))
c = Sketchup::Group.new(T.translation([0, 0, 3350 * mm])); c.level = F2
$all = [a, b, c]
records = [rec.(a), rec.(b), rec.(c)]
d = FakeDialog.new(model, records)
b_before = b.transformation.m.map(&:dup)
d.table_set_elevation({'indexes' => [0, 1], 'field' => 'elev_origin', 'value' => 2400})
ok('dời tới cốt 0 = 2400: cả hai món có Z gốc trục đúng 2400 mm', (z_mm.(records[0]) - 2400).abs < 1e-6 && (z_mm.(records[1]) - 2400).abs < 1e-6)
ok('dời Z: X, Y không đổi', xy_mm.(records[0]) == [100.0, 50.0] && xy_mm.(records[1]) == [500.0, -80.0])
ok('dời Z: phần xoay 3x3 của món không đổi', (0..2).all? { |r| (0..2).all? { |col| (b.transformation.m[r][col] - b_before[r][col]).abs < 1e-12 } })
ok('một bước hoàn tác cho cả đợt', $transactions == ['VGD_BIM · Đặt cao độ'])
ok('báo kết quả có số món và cao độ', d.message[:text].include?('Đã dời 2 món') && d.message[:text].include?('2400 mm') && d.message[:text].include?('cốt 0'))
ok('xong thì làm mới bảng', d.instance_variable_get(:@builds) == 1)

# Đã đúng cao độ: không dời, báo rõ, không mở thao tác
$transactions.clear
d.table_set_elevation({'indexes' => [0, 1], 'field' => 'elev_origin', 'value' => 2400})
ok('đã đúng cao độ: không có thao tác hoàn tác nào', $transactions.empty? && d.message[:text].include?('đã ở đúng cao độ'))

# Sàn tầng: món c ở Tầng 2 (sàn 3000) cao 3350 -> nhập 500 so với sàn tầng = 3500 so với cốt 0; món a chưa gán tầng bị bỏ qua
d.table_set_elevation({'indexes' => [0, 2], 'field' => 'elev_level', 'value' => 500})
ok('sàn tầng: món Tầng 2 lên 3500 so với cốt 0', (z_mm.(records[2]) - 3500).abs < 1e-6)
ok('sàn tầng: món chưa gán tầng không bị dời và được báo', (z_mm.(records[0]) - 2400).abs < 1e-6 && d.message[:text].include?('chưa gán tầng'))

# Món trong group cha có xoay + co giãn: Z thế giới vẫn đúng, X, Y thế giới không đổi
parent = Sketchup::Group.new(T.translation([1000 * mm, 2000 * mm, 500 * mm]) * T.rotation_z(90) * T.scaling(2.0))
child = Sketchup::Group.new(T.translation([100 * mm, 0, 40 * mm]))
$all = [a, b, c, parent, child]
cr = rec.(child, [parent])
d2 = FakeDialog.new(model, [cr])
xy_before = xy_mm.(cr)
d2.table_set_elevation({'indexes' => [0], 'field' => 'elev_origin', 'value' => 1234.5})
ok('món con trong group cha xoay 90° + co giãn x2: Z thế giới đúng 1234,5', (z_mm.(cr) - 1234.5).abs < 1e-6)
ok('món con trong group cha: X, Y thế giới không đổi', xy_mm.(cr) == xy_before)
ok('group cha không bị dời', (parent.transformation.m[2][3] * 25.4 - 500).abs < 1e-6)

# Món bị khóa, group cha bị khóa, component nhiều bản sao
locked = Sketchup::Group.new(T.translation([0, 0, 100 * mm]), locked: true)
lparent = Sketchup::Group.new(T.translation([0, 0, 0]), locked: true)
lchild = Sketchup::Group.new(T.translation([0, 0, 100 * mm]))
shared_parent = Sketchup::Group.new(T.translation([0, 0, 0])); copy = Sketchup::Group.new(T.translation([5000 * mm, 0, 0])); copy.make_shared_with(shared_parent)
schild = Sketchup::Group.new(T.translation([0, 0, 100 * mm]))
$all = [locked, lparent, lchild, shared_parent, copy, schild]
d3 = FakeDialog.new(model, [rec.(locked), rec.(lchild, [lparent]), rec.(schild, [shared_parent])])
err = raises { d3.table_set_elevation({'indexes' => [0, 1, 2], 'field' => 'elev_origin', 'value' => 700}) }
ok('toàn món khóa / cha khóa / nhiều bản sao: không dời gì, báo lỗi nêu đủ lý do', err.to_s.include?('Không dời được món nào') && err.to_s.include?('bị khóa') && err.to_s.include?('nhiều bản sao'))
ok('không món nào bị đổi', [locked, lchild, schild].map { |e| e.transformation.m[2][3] * 25.4 }.map(&:round) == [100, 100, 100])

# Chọn cả cha lẫn con: con "đã đúng cao độ" không bị cha kéo lệch
p2 = Sketchup::Group.new(T.translation([0, 0, 0]))
c2 = Sketchup::Group.new(T.translation([0, 0, 1000 * mm]))
$all = [p2, c2]
d4 = FakeDialog.new(model, [rec.(p2), rec.(c2, [p2])])
d4.table_set_elevation({'indexes' => [0, 1], 'field' => 'elev_origin', 'value' => 1000})
ok('cha + con cùng chọn: cả hai ở đúng 1000 (con đã đúng không bị cha kéo lệch)', (z_mm.(d4.instance_variable_get(:@table_records)[0]) - 1000).abs < 1e-6 && (z_mm.(d4.instance_variable_get(:@table_records)[1]) - 1000).abs < 1e-6)

# Hỏi xác nhận từ 20 món: từ chối thì không dời; đồng ý thì dời; dưới 20 không hỏi
many = (0...25).map { |i| Sketchup::Group.new(T.translation([i * 100 * mm, 0, 0])) }
$all = many
d5 = FakeDialog.new(model, many.map { |e| rec.(e) })
$confirm = false; $confirm_asked.clear; $transactions.clear
d5.table_set_elevation({'indexes' => (0...25).to_a, 'field' => 'elev_origin', 'value' => 100})
ok('25 món: hỏi xác nhận; từ chối thì không dời và không mở thao tác', $confirm_asked.size == 1 && $confirm_asked[0].include?('25 món') && $transactions.empty? && many.all? { |e| e.transformation.m[2][3] == 0.0 })
$confirm = true
d5.table_set_elevation({'indexes' => (0...25).to_a, 'field' => 'elev_origin', 'value' => 100})
ok('25 món: đồng ý thì dời hết', many.all? { |e| (e.transformation.m[2][3] * 25.4 - 100).abs < 1e-6 })
$confirm_asked.clear
d5.table_set_elevation({'indexes' => (0...19).to_a, 'field' => 'elev_origin', 'value' => 300})
ok('19 món: không hỏi xác nhận, dời ngay', $confirm_asked.empty? && many[0...19].all? { |e| (e.transformation.m[2][3] * 25.4 - 300).abs < 1e-6 })

# Kiểm tra dữ liệu đầu vào ở ranh giới
ok('cột không hỗ trợ: từ chối', !raises { d.table_set_elevation({'indexes' => [0], 'field' => 'lenZ', 'value' => 1}) }.nil?)
ok('giá trị chữ: từ chối', raises { d.table_set_elevation({'indexes' => [0], 'field' => 'elev_origin', 'value' => '1000'}) }.to_s.include?('phải là một số'))
ok('ngoài ±1 km: từ chối', raises { d.table_set_elevation({'indexes' => [0], 'field' => 'elev_origin', 'value' => 5_000_000}) }.to_s.include?('giới hạn'))
ok('không chọn dòng nào: từ chối', !raises { d.table_set_elevation({'indexes' => [], 'field' => 'elev_origin', 'value' => 1}) }.nil?) if d.respond_to?(:table_indexes, true)
ok('dòng không có trong bảng: báo bảng đã cũ', raises { d.table_set_elevation({'indexes' => [99], 'field' => 'elev_origin', 'value' => 1}) }.to_s.include?('Bảng đã cũ'))
gone = Sketchup::Group.new; $all = [gone]; dg = FakeDialog.new(model, [rec.(gone)]); gone.instance_variable_set(:@valid, false)
ok('món đã bị xóa: báo làm mới bảng', raises { dg.table_set_elevation({'indexes' => [0], 'field' => 'elev_origin', 'value' => 1}) }.to_s.include?('không còn tồn tại'))
$model = :other
ok('đổi model: từ chối', raises { d.table_set_elevation({'indexes' => [0], 'field' => 'elev_origin', 'value' => 1}) }.to_s.include?('Mô hình đã thay đổi'))
$model = model

# Sai lệch sau khi dời thì hủy cả thao tác (giả lập SketchUp đặt sai vị trí ngang)
bad = Sketchup::Group.new(T.translation([0, 0, 0]))
good = Sketchup::Group.new(T.translation([0, 0, 0]))
def bad.transformation=(t); @transformation = t * Geom::Transformation.translation([1.0, 0, 0]); end
$all = [good, bad]
d6 = FakeDialog.new(model, [rec.(good), rec.(bad)])
err = raises { d6.table_set_elevation({'indexes' => [0, 1], 'field' => 'elev_origin', 'value' => 400}) }
ok('vị trí ngang lệch sau khi dời: báo lỗi và hoàn trả cả đợt (món tốt cũng về chỗ cũ)', err.to_s.include?('không khớp') && good.transformation.m[2][3] == 0.0 && bad.transformation.m[2][3] == 0.0)

puts $fails.zero? ? 'Done: tất cả PASS' : "Done: #{$fails} FAIL"
exit($fails.zero? ? 0 : 1)
