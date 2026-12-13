# encoding: UTF-8
# Kiểm tra logic sơ đồ và đọc/ghi model giả lập (không cần SketchUp).
# Chạy từ plugins/VGD_Render: ruby dev/test_tree.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)

require_relative 'fake_observers'
# Giả lập tối thiểu các lớp của SketchUp mà model_io.rb dùng.
module Sketchup
  class Entity
    attr_reader :entityID, :attributes
    attr_accessor :name, :hidden, :layer, :locked

    def hidden?
      @hidden ? true : false
    end

    def locked?
      @locked ? true : false
    end

    def initialize(id, name = '')
      @entityID = id
      @name = name
      @attributes = {}
    end

    def get_attribute(dict, key)
      @attributes[[dict, key]]
    end

    def set_attribute(dict, key, value)
      @attributes[[dict, key]] = value
    end

    def delete_attribute(dict, key)
      @attributes.delete([dict, key])
    end
  end

  class Group < Entity
    attr_reader :entities

    def initialize(id, name = '', entities = [])
      super(id, name)
      @entities = entities
    end
  end

  class ComponentDefinition
    attr_reader :name, :entities

    def initialize(name, entities = [])
      @name = name
      @entities = entities
    end
  end

  class ComponentInstance < Entity
    attr_reader :definition

    def initialize(id, definition, name = '')
      super(id, name)
      @definition = definition
    end
  end

  class FakeSelection
    attr_reader :items

    def initialize
      @items = []
    end

    def clear
      @items = []
    end

    def to_a
      @items.dup
    end

    def add(list)
      @items.concat(Array(list))
    end
  end

  class FakeModel
    attr_reader :entities, :selection, :log

    def initialize(entities)
      @entities = entities
      @selection = FakeSelection.new
      @log = []
    end

    def find_entity_by_id(id)
      all = []
      walk = lambda do |list|
        list.each do |entity|
          all << entity
          walk.call(entity.is_a?(Group) ? entity.entities : entity.is_a?(ComponentInstance) ? entity.definition.entities : [])
        end
      end
      walk.call(@entities)
      all.find { |entity| entity.entityID == id }
    end

    def start_operation(name, _disable_ui)
      @log << [:start, name]
    end

    def commit_operation
      @log << [:commit]
    end

    def abort_operation
      @log << [:abort]
    end
  end
end

require 'tree'
require 'model_io'

$pass = 0
$fail = []
def check(name, condition)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'FAIL'} #{name}"
end

def raises?(message_part)
  yield
  false
rescue ArgumentError => error
  error.message.include?(message_part)
end

T = VGD::Render::Tree
M = VGD::Render::ModelIO

def raw(id, name, order = nil, children = [])
  { 'id' => id, 'name' => name, 'order' => order, 'children' => children }
end

# 1. Gom cấu kiện giống nhau cùng cấp
legs = [raw(1, 'Chân'), raw(2, 'Chân'), raw(3, 'Chân'), raw(4, 'Chân')]
nodes = T.build(legs)
check 'bốn chân giống nhau gom thành một dòng', nodes.size == 1
check 'dòng gom có số lượng 4', nodes.first['count'] == 4
check 'dòng gom giữ đủ 4 id', nodes.first['ids'].sort == [1, 2, 3, 4]

# 2. Cùng tên nhưng khác cấu trúc con thì không gom
different = [raw(5, 'Thân', nil, [raw(6, 'Đợt')]), raw(7, 'Thân', nil, [])]
check 'cùng tên, khác con thì tách hai dòng', T.build(different).size == 2

# 2b. Hai cánh giống nhau, mỗi cánh có Kính riêng (khác định nghĩa): Kính của CẢ HAI cánh nằm dưới "Cánh × 2"
sashes = [raw(20, 'Cánh', nil, [raw(21, 'Kính')]), raw(22, 'Cánh', nil, [raw(23, 'Kính')])]
sash = T.build(sashes).first
glass = sash['children'].first
check 'cánh × 2 có Kính × 2 giữ id của cả hai cánh (Lưu chuyển động ghi số cho cả hai)',
      sash['count'] == 2 && sash['children'].size == 1 && glass['count'] == 2 && glass['ids'].sort == [21, 23]
numbered = T.number(T.build(sashes), [21, 23])
check 'Kính của cánh thứ hai cũng được đánh số (cùng số với Kính cánh đầu)', numbered.first['children'].first['number'] == 1
check 'CSV ghi Kính số lượng 2', T.csv(numbered).include?('Kính,2')

# 3. Sắp theo thứ tự lắp: có số trước (tăng dần), chưa đặt xuống cuối
sorted = T.build([raw(10, 'C', nil), raw(11, 'B', 2), raw(12, 'A', 1)])
check 'sắp theo thứ tự lắp, chưa đặt xuống cuối', sorted.map { |n| n['name'] } == %w[A B C]

# 4. Các bản trong nhóm có thứ tự khác nhau thì đánh dấu mixed
mixed = T.build([raw(20, 'Cánh', 1), raw(21, 'Cánh', 2)])
check 'thứ tự khác nhau trong nhóm: mixed và order nil', mixed.first['mixed'] && mixed.first['order'].nil?

# 5. Chuẩn hóa số thứ tự người dùng nhập
check 'để trống thì nil', T.parse_order('  ').nil?
check 'nhập 12 (có khoảng trắng) thì 12', T.parse_order(' 12 ') == 12
check 'số nguyên dạng Integer được chấp nhận', T.parse_order(3) == 3
check 'số 0 bị từ chối', raises?('từ 1 đến') { T.parse_order('0') }
check 'vượt 9999 bị từ chối', raises?('từ 1 đến') { T.parse_order('10000') }
check 'chữ bị từ chối', raises?('phải là số nguyên') { T.parse_order('abc') }
check 'số thập phân bị từ chối', raises?('phải là số nguyên') { T.parse_order('1.5') }

# 6. Kiểm tra số thứ tự: số trùng nghĩa là "cùng bước" (cho phép); chỉ chặn giá trị sai và khóa không tồn tại
tree = T.build([raw(30, 'Đáy'), raw(31, 'Hông'), raw(32, 'Nóc')])
key_day = T.find(tree, 30)['key']
key_side = T.find(tree, 31)['key']
key_top = T.find(tree, 32)['key']
check 'thứ tự khác nhau thì qua', T.plan(tree, { key_day => '1', key_side => '2' }) == { key_day => 1, key_side => 2 }
check 'hai cấu kiện cùng số là cùng một bước: được phép', T.plan(tree, { key_day => '1', key_side => '1' }) == { key_day => 1, key_side => 1 }
existing = T.build([raw(40, 'A', 5), raw(41, 'B')])
check 'đặt B thành 5 khi A đã có 5 thì qua (cùng bước)', T.plan(existing, { T.find(existing, 41)['key'] => '5' }) == { T.find(existing, 41)['key'] => 5 }
check 'để trống một cấu kiện thì qua', T.plan(tree, { key_top => '' }) == { key_top => nil }
check 'khóa không tồn tại thì báo làm mới', raises?('làm mới') { T.plan(tree, { 999_999 => '1' }) }
check 'giá trị sai vẫn bị chặn khi lưu', raises?('phải là số nguyên') { T.plan(tree, { key_day => 'x' }) }
check 'số 0 vẫn bị chặn khi lưu', raises?('từ 1 đến') { T.plan(tree, { key_day => '0' }) }

# 7. Cây lồng nhau: số thứ tự là thứ tự chung cho mọi cấp, nên nút ở cấp con có thể dùng số của cấp khác
nested = T.build([raw(50, 'Tủ', nil, [raw(51, 'Cánh', 1), raw(52, 'Hộc', 1)])])
cabinet_children = T.find(nested, 50)['children']
check 'cấp con: đặt số cho nút con qua kiểm tra', T.plan(nested, { cabinet_children.first['key'] => '2' }) == { cabinet_children.first['key'] => 2 }

# 8. Xuất SVG
svg = T.svg(T.build([raw(60, 'Thân', 1, [raw(61, 'Đáy <lớn>', nil), raw(62, 'Cánh & kính')]), raw(63, 'Chân'), raw(64, 'Chân')]))
check 'SVG bắt đầu bằng khai báo XML và thẻ svg', svg.start_with?('<?xml') && svg.include?('<svg ') && svg.rstrip.end_with?('</svg>')
check 'SVG có số thứ tự và số lượng', svg.include?('1. Thân') && svg.include?('× 2')
check 'SVG thoát ký tự đặc biệt', svg.include?('Đáy &lt;lớn&gt;') && svg.include?('Cánh &amp; kính') && !svg.include?('<lớn>')
check 'SVG cho model rỗng vẫn hợp lệ', T.svg([]).include?('Chưa có cấu kiện nào')

# 8b. Đánh số nhóm có hình học và bảng CSV (thứ tự cây: 'Chân' trước 'Tủ' vì sắp theo tên)
numbered_src = T.build([raw(70, 'Tủ', nil, [raw(71, 'Cánh', nil), raw(72, 'Cánh, lớn', 2)]), raw(73, 'Chân')])
numbered = T.number(numbered_src, [71, 72, 73])
cabinet = numbered.find { |n| n['name'] == 'Tủ' }
check 'đánh số: nhóm cha không có hình học thì không được số', cabinet['number'].nil?
check 'đánh số: Chân (đứng đầu cây) được số 1', numbered.find { |n| n['name'] == 'Chân' }['number'] == 1
check 'đánh số: các nhóm con được số 2 và 3 theo thứ tự cây',
      cabinet['children'].map { |n| n['number'] } == [2, 3]
csv = T.csv(numbered)
check 'CSV: có BOM và dòng tiêu đề', csv.start_with?("\uFEFFSố,Tên,Số lượng,Thứ tự lắp\r\n")
check 'CSV: tên có dấu phẩy được đặt trong ngoặc kép', csv.include?('"Cánh, lớn"')
check 'CSV: chỉ liệt kê nhóm được đánh số (1 tiêu đề + 3 dòng)', csv.split("\r\n").size == 4
check 'CSV: nhóm không có hình học không xuất hiện', !csv.include?('Tủ')

# 8c. Đề xuất thứ tự: MỘT dãy chung cho mọi cấu kiện có hình học, từ dưới lên; cùng độ cao thì cùng bước
layered = T.build([raw(80, 'Nóc', nil), raw(81, 'Đáy', nil), raw(82, 'Giữa', nil, [raw(83, 'Cao', nil), raw(84, 'Thấp', nil)])])
layered = T.number(layered, [80, 81, 83, 84]) # 'Giữa' chỉ chứa nhóm con, không có hình học
positions = { 80 => [900.0, 0.0, 0.0], 81 => [0.0, 0.0, 0.0], 82 => [400.0, 0.0, 0.0] }
key_of = ->(id) { T.find(layered, id)['key'] }
positions[key_of.call(83)] = [700.0, 0.0, 0.0]
positions[key_of.call(84)] = [100.0, 0.0, 0.0]
suggested = T.suggest(layered, positions)
check 'đề xuất: dãy chung từ dưới lên qua mọi cấp (Đáy 1, Thấp 2, Cao 3, Nóc 4)',
      suggested[key_of.call(81)] == 1 && suggested[key_of.call(84)] == 2 && suggested[key_of.call(83)] == 3 && suggested[key_of.call(80)] == 4
check 'đề xuất: nhóm không có hình học (Giữa) không được số', !suggested.key?(key_of.call(82)) && suggested.size == 4
close_pair = T.number(T.build([raw(90, 'B'), raw(91, 'A'), raw(92, 'C')]), [90, 91, 92])
close_keys = close_pair.to_h { |n| [n['name'], n['key']] }
tied = T.suggest(close_pair, { close_keys['B'] => [0.0, 0.0, 0.0], close_keys['A'] => [0.1, 5.0, 0.0], close_keys['C'] => [0.5, 0.0, 0.0] })
check 'đề xuất: cao độ chênh dưới dung sai cùng một bước, chênh nhiều thì sang bước sau',
      tied[close_keys['B']] == 1 && tied[close_keys['A']] == 1 && tied[close_keys['C']] == 2
chain = T.number(T.build([raw(95, 'A'), raw(96, 'B'), raw(97, 'C')]), [95, 96, 97])
chain_keys = chain.to_h { |n| [n['name'], n['key']] }
steps = T.suggest(chain, { chain_keys['A'] => [0.0, 0.0, 0.0], chain_keys['B'] => [0.15, 0.0, 0.0], chain_keys['C'] => [0.3, 0.0, 0.0] })
check 'đề xuất: dung sai tính từ đầu bước, không nối chuỗi (0, 0,15 cùng bước; 0,3 sang bước 2)',
      steps[chain_keys['A']] == 1 && steps[chain_keys['B']] == 1 && steps[chain_keys['C']] == 2
check 'đề xuất: không có nút nào thì trả rỗng', T.suggest([], {}) == {}

# 9. Đọc cây từ model giả lập
body_def = Sketchup::ComponentDefinition.new('Thân tủ', [])
inner = Sketchup::Group.new(101, 'Đáy')
cabinet_def = Sketchup::ComponentDefinition.new('Tủ', [inner])
cab1 = Sketchup::ComponentInstance.new(100, cabinet_def, '')
cab2 = Sketchup::ComponentInstance.new(103, cabinet_def, '')
loose_face = Object.new
model = Sketchup::FakeModel.new([cab1, cab2, loose_face])
read = M.read_tree(model)
check 'đọc: component không tên lấy tên definition', read.first['name'] == 'Tủ'
check 'đọc: hai tủ giống nhau gom thành một dòng', read.size == 1 && read.first['count'] == 2
check 'đọc: đối tượng không phải Group/Component bị bỏ qua', read.first['children'].first['name'] == 'Đáy'

# 10. Ghi thứ tự: vào mọi bản, có Undo, xóa khi để trống
key = read.first['key']
M.apply_orders(model, read, { key => 3 })
check 'ghi: mọi bản đều có thứ tự 3', cab1.get_attribute(M::DICT, M::KEY_ORDER) == 3 && cab2.get_attribute(M::DICT, M::KEY_ORDER) == 3
check 'ghi: bọc trong một thao tác Undo', model.log.first == [:start, 'VGD Render: thứ tự lắp'] && model.log.last == [:commit]
after = M.read_tree(model)
check 'đọc lại: thứ tự được giữ', after.first['order'] == 3
M.apply_orders(model, after, { after.first['key'] => nil })
check 'ghi nil: xóa thuộc tính thứ tự', cab1.get_attribute(M::DICT, M::KEY_ORDER).nil?

# 11. Lỗi giữa chừng thì hủy thao tác
broken = Sketchup::FakeModel.new([cab1])
def broken.find_entity_by_id(_id)
  raise 'mất kết nối model'
end
failed = begin
  M.apply_orders(broken, M.read_tree(Sketchup::FakeModel.new([cab1])), { cab1.entityID => 1 })
  false
rescue RuntimeError
  broken.log.include?([:abort])
end
check 'lỗi khi ghi: hủy thao tác (abort) và báo lỗi ra ngoài', failed

# 12. Chọn: chỉ chọn các bản còn tồn tại
sel_model = Sketchup::FakeModel.new([cab1, cab2])
count = M.select(sel_model, [100, 103, 999])
check 'chọn: bỏ id đã mất, chọn đủ bản còn lại', count == 2 && sel_model.selection.items == [cab1, cab2]

# 13. Vùng làm việc gắn với đúng file SketchUp lúc bấm Làm mới. entityID chỉ có nghĩa trong một model:
# đổi sang file khác khi hộp thoại còn mở thì không được trỏ nhầm đối tượng trùng số của file mới.
require 'dialog'
D = VGD::Render::Dialog
model_a = Sketchup::FakeModel.new([cab1, cab2])
model_a.selection.add([cab1])
other_cab = Sketchup::Group.new(cab1.entityID, 'Tủ của file khác') # cùng entityID với cab1, nằm ở model khác
model_b = Sketchup::FakeModel.new([other_cab])
$active_model = model_a
Sketchup.define_singleton_method(:active_model) { $active_model }
D.refresh_scope
check 'vùng làm việc: lấy đúng đối tượng đang chọn của model hiện tại', D.scope_entities(model_a) == [cab1]
$active_model = model_b
check 'đổi sang file khác: vùng làm việc cũ không trỏ nhầm đối tượng trùng entityID', D.scope_entities(model_b).empty?
check 'đổi sang file khác: thông báo yêu cầu chọn lại rồi Làm mới', D.scope_message(D.scope_entities(model_b), []).include?('Làm mới')
$active_model = model_a
check 'quay lại file cũ: vùng làm việc vẫn còn', D.scope_entities(model_a) == [cab1]

# 14. Đối tượng bị khóa: Lưu thứ tự bỏ qua và báo, không ghi lên đối tượng khóa
lock_def = Sketchup::ComponentDefinition.new('Khóa', [])
free = Sketchup::ComponentInstance.new(400, lock_def, 'Khóa')
locked = Sketchup::ComponentInstance.new(401, lock_def, 'Khóa')
locked.locked = true
lock_model = Sketchup::FakeModel.new([free, locked])
lock_tree = M.read_tree(lock_model)
lock_result = M.apply_orders(lock_model, lock_tree, { lock_tree.first['key'] => 5 })
check 'khóa: bản không khóa nhận thứ tự', free.get_attribute(M::DICT, M::KEY_ORDER) == 5
check 'khóa: bản bị khóa không bị ghi', locked.get_attribute(M::DICT, M::KEY_ORDER).nil?
check 'khóa: trả số bản đã ghi và số bản bỏ qua', lock_result == { saved: 1, skipped: 1 }
check 'khóa: vẫn là một thao tác Undo', lock_model.log == [[:start, 'VGD Render: thứ tự lắp'], [:commit]]
check 'khóa: thông báo nêu số đối tượng bị khóa và cách xử lý',
      D.orders_message(2, lock_result).include?('1 đối tượng bị khóa') && D.orders_message(2, lock_result).include?('mở khóa')
check 'khóa: không có đối tượng khóa thì chỉ báo đã cập nhật số', D.orders_message(2, { saved: 2, skipped: 0 }) == ' Đã cập nhật số thứ tự lắp theo timeline (2 cấu kiện).'

# 15. CSV: tên bắt đầu bằng = + - @ không được thành công thức khi mở bằng Excel (thêm dấu nháy đơn phía trước)
risky_ids = [500, 501, 502, 503, 504]
risky = T.number(T.build([raw(500, '=SUM(A1)'), raw(501, '+84 Chân'), raw(502, '-Tủ'), raw(503, '@Ngoài'), raw(504, 'Bình thường')]), risky_ids)
risky_csv = T.csv(risky)
check 'CSV: tên bắt đầu bằng = + - @ có dấu nháy đơn phía trước',
      ["'=SUM(A1)", "'+84 Chân", "'-Tủ", "'@Ngoài"].all? { |cell| risky_csv.include?(",#{cell},") }
check 'CSV: không còn ô nào bắt đầu bằng = + - @', ['=SUM(A1)', '+84 Chân', '-Tủ', '@Ngoài'].none? { |cell| risky_csv.include?(",#{cell},") }
check 'CSV: tên bình thường giữ nguyên', risky_csv.include?(',Bình thường,')
check 'CSV: tên nguy hiểm có dấu phẩy vẫn đặt trong ngoặc kép', T.csv(T.number(T.build([raw(510, '=a,b')]), [510])).include?("\"'=a,b\"")

# 15. Đơn vị chiều dài của file SketchUp (để hiện khoảng cách bay đúng đơn vị)
UnitsModel = Struct.new(:options)
{ 0 => 'in', 1 => 'ft', 2 => 'mm', 3 => 'cm', 4 => 'm' }.each do |code, unit|
  check "đơn vị chiều dài: mã #{code} là #{unit}", D.length_unit(UnitsModel.new({ 'UnitsOptions' => { 'LengthUnit' => code } })) == unit
end
check 'đơn vị chiều dài: mã lạ thì dùng mm', D.length_unit(UnitsModel.new({ 'UnitsOptions' => { 'LengthUnit' => 9 } })) == 'mm'
check 'đơn vị chiều dài: model không có tùy chọn đơn vị thì dùng mm', D.length_unit(UnitsModel.new({})) == 'mm'
check 'đơn vị chiều dài: model giả lập không có options thì dùng mm', D.length_unit(Object.new) == 'mm'

puts
puts $fail.empty? ? "TẤT CẢ ĐẠT (#{$pass})" : "CÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
