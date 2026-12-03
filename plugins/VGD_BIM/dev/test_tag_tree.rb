# Test quản lý tag (core/tag_tree.rb, ui/tag_manager.rb): cây thư mục / tag, bật tắt hiển thị, cô lập và khôi phục. SketchUp giả lập đơn giản;
# API thư mục tag (SketchUp 2021+) chưa kiểm được trong SketchUp thật. Chạy: ruby dev/test_tag_tree.rb
require 'json'
$fails = 0
def ok(name, cond); puts(cond ? "PASS  #{name}" : "FAIL  #{name}"); $fails += 1 unless cond; end
def error_of; yield; nil; rescue StandardError => e; e.message; end
module Sketchup; class Group; end; class ComponentInstance; end; class Face; end
  class Color; attr_reader :r, :g, :b; def initialize(r, g, b, a = 255); @r = r; @g = g; @b = b; @a = a; end; def to_a; [@r, @g, @b, 255]; end; end
end
module VGD; module BIM
  def self.log(_m); end
  module Data
    def self.transaction(_model, name = nil); $transactions << name; yield; end
    def self.serial; $transactions.size; end # như Data.serial thật: số lần ghi đã xong
  end
  module UI; end
end; end
$transactions = []
ROOT = File.expand_path('../runtime/vgd_bim', __dir__)
require 'tmpdir'
ENV['VGD_BIM_DATA_DIR'] ||= Dir.mktmpdir('vgd_bim_tag_tree')
%w[storage measure settings tags xlsx_reader tag_excel].each { |f| require File.join(ROOT, "core/#{f}") }
require File.join(ROOT, 'core/tag_tree')
require File.join(ROOT, 'core/paste_keys')
require File.join(ROOT, 'ui/bounds_preview')
require File.join(ROOT, 'ui/tag_sample')
require File.join(ROOT, 'ui/tag_manager')
require File.join(ROOT, 'ui/tag_paint_runner')
T = VGD::BIM::TagTree

# ---- Logic thuần ----
folders = [{id: 1, name: 'A', visible: true, parent_id: nil}, {id: 2, name: 'A1', visible: true, parent_id: 1}, {id: 3, name: 'B', visible: true, parent_id: nil}]
layers = [{id: 10, name: 'x', visible: true, folder_id: 2}, {id: 11, name: 'y', visible: true, folder_id: 1}, {id: 12, name: 'z', visible: false, folder_id: 3}, {id: 13, name: 'Untagged', visible: true, folder_id: nil}]
ok('with_ancestors: thư mục và các thư mục cha, từ dưới lên', T.with_ancestors(folders, 2) == [2, 1] && T.with_ancestors(folders, nil) == [] && T.with_ancestors(folders, 99) == [])
ok('with_ancestors: dữ liệu vòng lặp không treo', T.with_ancestors([{id: 1, parent_id: 2}, {id: 2, parent_id: 1}], 1) == [1, 2])
ok('with_descendants: thư mục và mọi thư mục con cháu', T.with_descendants(folders, 1).sort == [1, 2] && T.with_descendants(folders, 3) == [3])
ok('snapshot: ghi hiển thị của mọi tag và thư mục', T.snapshot(layers, folders) == {layers: {10 => true, 11 => true, 12 => false, 13 => true}, folders: {1 => true, 2 => true, 3 => true}})
plan = T.isolate_plan(layers, folders, 'tag', 10)
ok('cô lập tag trong thư mục lồng: chỉ tag đó và hai thư mục chứa nó hiện', plan[:layers] == {10 => true, 11 => false, 12 => false, 13 => false} && plan[:folders] == {1 => true, 2 => true, 3 => false})
plan = T.isolate_plan(layers, folders, 'tag', 13)
ok('cô lập tag ở gốc: mọi thư mục đều ẩn', plan[:layers][13] == true && plan[:folders].values.none?)
plan = T.isolate_plan(layers, folders, 'folder', 1)
ok('cô lập thư mục: thư mục, thư mục con và mọi tag bên trong hiện, phần còn lại ẩn', plan[:folders] == {1 => true, 2 => true, 3 => false} && plan[:layers] == {10 => true, 11 => true, 12 => false, 13 => false})
plan = T.isolate_plan(layers, folders, 'folder', 2)
ok('cô lập thư mục con: giữ cả thư mục cha hiện (không thì bị ẩn theo cha), tag của thư mục cha ở ngoài thì ẩn', plan[:folders] == {1 => true, 2 => true, 3 => false} && plan[:layers][10] == true && plan[:layers][11] == false)
ok('cô lập mục không có / loại mục sai: báo lỗi tiếng Việt', error_of { T.isolate_plan(layers, folders, 'tag', 99) }.include?('làm mới') && error_of { T.isolate_plan(layers, folders, 'folder', 99) }.include?('làm mới') && error_of { T.isolate_plan(layers, folders, 'x', 1) }.include?('không hợp lệ'))
ok('changes: chỉ liệt kê mục có hiển thị khác hiện tại', T.changes(layers, folders, T.isolate_plan(layers, folders, 'tag', 10)) == {layers: [11, 13], folders: [3]})

# ---- Phần gọi SketchUp (giả lập) ----
class FFolder
  attr_reader :persistent_id, :folders
  attr_accessor :folder, :name
  # add_folder: tên -> thư mục con mới; thư mục có sẵn -> chuyển vào đây (như LayerFolder#add_folder của SketchUp)
  def add_folder(arg)
    return FFolder.new(400 + @folders.size, arg, true, self) unless arg.is_a?(FFolder)
    (arg.folder ? arg.folder.folders : $root_folders).delete(arg); arg.folder = self; @folders << arg; arg
  end
  def remove_folder(f); raise 'không phải thư mục con' unless @folders.delete(f); end
  def initialize(id, name, visible = true, parent = nil); @persistent_id = id; @name = name; @visible = visible; @folders = []; @folder = parent; parent.folders << self if parent; end
  def visible?; @visible; end
  def visible=(v); @visible = v; end
end
class FStyle; attr_reader :name; def initialize(name); @name = name; end; end
class FTag
  attr_reader :persistent_id
  attr_accessor :folder, :color, :line_style, :name
  def initialize(id, name, visible = true, folder = nil); @persistent_id = id; @name = name; @visible = visible; @folder = folder; @color = Sketchup::Color.new(10, 20, 30); @line_style = nil; end
  def visible?; @visible; end
  def visible=(v); @visible = v; end
end
class FTags
  include Enumerable
  attr_reader :folders
  def initialize(list, folders); @list = list; @folders = folders; end
  def each(&block); @list.each(&block); end
  def to_a; @list.dup; end
  def [](index); @list[index]; end
  def add(name); tag = FTag.new(100 + @list.size, name); @list << tag; tag; end
  def add_folder(arg)
    return (@folders << FFolder.new(200 + @folders.size, arg)).last unless arg.is_a?(FFolder)
    arg.folder.folders.delete(arg) if arg.folder
    arg.folder = nil; @folders << arg; arg
  end
  def remove_folder(f); raise 'không phải thư mục gốc' unless @folders.delete(f); end
  def remove(layer); @removed = (@removed || []) << layer; @list.delete(layer); end
  def removed; @removed || []; end
end
class OldTags
  include Enumerable
  def add(name); tag = FTag.new(300 + @list.size, name); @list << tag; tag; end
  def initialize(list); @list = list; end
  def each(&block); @list.each(&block); end
  def to_a; @list.dup; end
end
FModel = Struct.new(:layers, :entities, :definitions, :active_layer, :active_path, :tool) do
  def select_tool(tool); self.tool = tool; end
  def rendering_options; @options ||= {'DisplayColorByLayer' => false}; end
  def line_styles; @styles ||= Struct.new(:to_a).new([FStyle.new('Solid Line'), FStyle.new('Dashed Line')]); end
end
OldModel = Struct.new(:layers) { def rendering_options; @options ||= {}; end }
class Probe
  include VGD::BIM::UI::TagManager
  attr_reader :events
  def initialize(model); @model = model; @events = []; end
  def emit(event, payload); @events << [event, payload]; end
  def check_model!; end
  def untagged_layer; @model.layers.to_a.find { |l| l.name == 'Untagged' } || @model.layers[0]; end
  def release_preview; @released = true; end
  def safely; yield; end
  def model_layers_names; @model.layers.to_a.map(&:name); end
  def last(event); @events.reverse.find { |e, _| e == event }&.last; end
  def messages; @events.select { |e, _| e == 'message' }.map { |_, p| p[:text] }; end
end
def world
  fa = FFolder.new(1, 'A. ARCHITECTURAL'); fa1 = FFolder.new(2, 'Con', true, fa); fb = FFolder.new(3, 'S. STRUCTURAL')
  tags = [FTag.new(10, 'A. WALL', true, fa1), FTag.new(11, 'A. DOOR', true, fa), FTag.new(12, 'S. BEAM', false, fb), FTag.new(13, 'Untagged', true, nil)]
  model = FModel.new(FTags.new(tags, [fa, fb]))
  $root_folders = model.layers.folders
  [model, Probe.new(model), tags, [fa, fa1, fb]]
end

model, probe, tags, fold = world
tree = probe.tag_tree_state
ok('tag_tree_state: đủ thư mục (kể cả lồng) và tag, kèm thư mục cha / chứa, không lộ đối tượng SketchUp', tree[:supported] && tree[:folders].map { |f| [f[:id], f[:name], f[:parent_id]] } == [[1, 'A. ARCHITECTURAL', nil], [2, 'Con', 1], [3, 'S. STRUCTURAL', nil]] && tree[:layers].map { |l| [l[:id], l[:folder_id]] } == [[10, 2], [11, 1], [12, 3], [13, nil]] && tree[:layers].none? { |l| l.key?(:object) } && tree[:isolated].nil?)
ok('tag_tree_state: sinh được JSON (gửi cho giao diện)', JSON.parse(JSON.generate(tree))['layers'].size == 4)
ok('tag_tree_state: hiển thị đúng như model', tree[:layers].map { |l| l[:visible] } == [true, true, false, true])

probe.tm_visible('kind' => 'tag', 'id' => 12, 'visible' => true)
ok('tm_visible tag: bật tag, một bước hoàn tác, gửi lại cây', tags[2].visible? && $transactions.last == 'VGD BIM · Hiện tag' && probe.last('tag_tree')[:layers][2][:visible] == true)
probe.tm_visible('kind' => 'folder', 'id' => 1, 'visible' => false)
ok('tm_visible folder: ẩn thư mục', !fold[0].visible? && $transactions.last == 'VGD BIM · Ẩn tag')
ok('tm_visible: dữ liệu sai bị từ chối, không đổi model', error_of { probe.tm_visible('kind' => 'tag', 'id' => '10', 'visible' => false) }.include?('không hợp lệ') && error_of { probe.tm_visible('kind' => 'tag', 'id' => 10, 'visible' => 'x') }.include?('không hợp lệ') && error_of { probe.tm_visible('kind' => 'tag', 'id' => 99, 'visible' => false) }.include?('làm mới') && tags[0].visible?)

model, probe, tags, fold = world
before = $transactions.size
probe.tm_isolate('kind' => 'tag', 'id' => 10)
ok('cô lập tag: chỉ tag đó và thư mục chứa nó hiện, một bước hoàn tác', tags.map(&:visible?) == [true, false, false, false] && fold.map(&:visible?) == [true, true, false] && $transactions.size == before + 1 && $transactions.last == 'VGD BIM · Cô lập tag')
ok('cô lập tag: giao diện biết đang cô lập mục nào, có thông báo', probe.last('tag_tree')[:isolated] == {kind: 'tag', id: 10, name: 'A. WALL'} && probe.messages.last.include?('Đã cô lập tag "A. WALL" (ẩn 3 tag khác)'))
probe.tm_isolate('kind' => 'folder', 'id' => 3)
ok('đang cô lập thì chọn mục khác: chuyển sang mục mới', tags.map(&:visible?) == [false, false, true, false] && fold.map(&:visible?) == [false, false, true] && probe.last('tag_tree')[:isolated][:id] == 3)
probe.tm_isolate('kind' => 'folder', 'id' => 3)
ok('bấm lại mục đang cô lập: khôi phục đúng hiển thị gốc từ trước khi cô lập (kể cả tag đã ẩn sẵn)', tags.map(&:visible?) == [true, true, false, true] && fold.map(&:visible?) == [true, true, true] && probe.last('tag_tree')[:isolated].nil? && probe.messages.last.include?('khôi phục'))
probe.tm_isolate('kind' => 'tag', 'id' => 11)
probe.tm_isolate('restore' => true)
ok('lệnh restore: khôi phục không cần chỉ mục', tags.map(&:visible?) == [true, true, false, true] && probe.last('tag_tree')[:isolated].nil?)
ok('restore khi chưa cô lập: báo lỗi, không đổi gì', error_of { probe.tm_isolate('restore' => true) }.include?('Chưa cô lập') && tags.map(&:visible?) == [true, true, false, true])
probe.tm_isolate('kind' => 'tag', 'id' => 10)
model2 = FModel.new(FTags.new([FTag.new(10, 'Khác')], []))
probe.instance_variable_set(:@model, model2)
ok('đổi sang model khác: không còn coi là đang cô lập (tránh khôi phục nhầm)', probe.tag_tree_state[:isolated].nil?)
ok('cô lập mục không có / dữ liệu sai: báo lỗi', error_of { probe.tm_isolate('kind' => 'tag', 'id' => 99) }.include?('làm mới') && error_of { probe.tm_isolate('kind' => 'tag', 'id' => 'a') }.include?('không hợp lệ'))

# SketchUp cũ không có thư mục tag: chỉ liệt kê tag phẳng
old = OldModel.new(OldTags.new([FTag.new(1, 'A'), FTag.new(2, 'B', false)]))
old_probe = Probe.new(old)
old_tree = old_probe.tag_tree_state
ok('SketchUp cũ không có thư mục tag: supported = false, tag liệt kê phẳng', old_tree[:supported] == false && old_tree[:folders].empty? && old_tree[:layers].map { |l| l[:folder_id] } == [nil, nil])
old.layers.to_a[1].visible = true
old_probe.tm_isolate('kind' => 'tag', 'id' => 1)
isolated = old.layers.to_a.map(&:visible?)
old_probe.tm_isolate('kind' => 'tag', 'id' => 1)
ok('SketchUp cũ: vẫn cô lập và khôi phục được tag', isolated == [true, false] && old.layers.to_a.map(&:visible?) == [true, true])

# ---- Màu, kiểu nét, tô màu theo tag ----
ok('parse_color / hex_color: chấp nhận #rrggbb (hoa thường), đổi qua lại đúng', T.parse_color('#0A1b2C') == [10, 27, 44] && T.hex_color([10, 27, 44]) == '#0a1b2c' && T.hex_color([300, -5, 7.9]) == '#ff0007')
ok('parse_color: dạng sai bị từ chối', %w[red #12345 #1234567 #gggggg 123456].all? { |bad| error_of { T.parse_color(bad) } == 'Màu không hợp lệ.' } && error_of { T.parse_color(nil) } == 'Màu không hợp lệ.')
model, probe, tags, = world
tree = probe.tag_tree_state
ok('tag_tree_state: mỗi tag có màu (#rrggbb) và kiểu nét; có danh sách kiểu nét và trạng thái tô màu theo tag', tree[:layers][0][:color] == '#0a141e' && tree[:layers][0][:line_style] == '' && tree[:styles_supported] && tree[:line_styles] == ['Solid Line', 'Dashed Line'] && tree[:color_by_tag] == false)
probe.tm_color('id' => 10, 'color' => '#FF8800')
ok('tm_color: đổi màu tag, một bước hoàn tác, gửi lại cây', tags[0].color.to_a.first(3) == [255, 136, 0] && $transactions.last == 'VGD BIM · Đổi màu tag' && probe.last('tag_tree')[:layers][0][:color] == '#ff8800')
ok('tm_color: màu sai / tag không có / mã sai bị từ chối, không đổi', error_of { probe.tm_color('id' => 10, 'color' => 'red') } == 'Màu không hợp lệ.' && error_of { probe.tm_color('id' => 99, 'color' => '#000000') }.include?('làm mới') && error_of { probe.tm_color('id' => '10', 'color' => '#000000') }.include?('không hợp lệ') && tags[0].color.to_a.first(3) == [255, 136, 0])
probe.tm_line_style('id' => 11, 'style' => 'Dashed Line')
ok('tm_line_style: đổi kiểu nét của tag, một bước hoàn tác', tags[1].line_style.name == 'Dashed Line' && $transactions.last == 'VGD BIM · Đổi kiểu nét tag' && probe.last('tag_tree')[:layers][1][:line_style] == 'Dashed Line')
ok('tm_line_style: kiểu nét không có trong model / tag không có bị từ chối', error_of { probe.tm_line_style('id' => 11, 'style' => 'Lạ') } == 'Kiểu nét không có trong model.' && error_of { probe.tm_line_style('id' => 99, 'style' => 'Solid Line') }.include?('làm mới') && tags[1].line_style.name == 'Dashed Line')
probe.tm_color_by_tag('enabled' => true)
ok('tm_color_by_tag: đổi tùy chọn hiển thị là một bước hoàn tác', $transactions.last == 'VGD BIM · Tô màu theo tag')
ok('tm_color_by_tag: bật chế độ tô màu theo tag của SketchUp và báo lại', model.rendering_options['DisplayColorByLayer'] == true && probe.last('tag_tree')[:color_by_tag] == true)
probe.tm_color_by_tag('enabled' => false)
ok('tm_color_by_tag: tắt được; giá trị sai bị từ chối', model.rendering_options['DisplayColorByLayer'] == false && error_of { probe.tm_color_by_tag('enabled' => 'x') }.include?('không hợp lệ'))
ok('SketchUp cũ không có kiểu nét: không báo hỗ trợ, tm_line_style báo lỗi rõ', old_tree[:styles_supported] == false && old_tree[:line_styles].empty? && error_of { old_probe.tm_line_style('id' => 1, 'style' => 'x') }.include?('cần SketchUp 2021'))
ok('tag_tree_state vẫn sinh được JSON sau khi thêm màu / kiểu nét', JSON.parse(JSON.generate(probe.tag_tree_state))['layers'][0]['color'] == '#ff8800')

# ---- Ghim, gần đây, kéo thả vào thư mục ----
File.delete(File.join(VGD::BIM::Storage.dir, 'settings.json')) if File.exist?(File.join(VGD::BIM::Storage.dir, 'settings.json'))
model, probe, tags, fold = world
ok('tag_tree_state có danh sách ghim và gần đây (rỗng lúc đầu)', probe.tag_tree_state[:pinned] == [] && probe.tag_tree_state[:recent] == [])
probe.tm_pin('name' => 'A. WALL', 'pinned' => true)
ok('tm_pin: ghim tag, gửi lại cây kèm danh sách ghim, lưu trên máy', probe.last('tag_tree')[:pinned] == ['A. WALL'] && VGD::BIM::Settings.read['pinned_tags'] == ['A. WALL'])
probe.tm_pin('name' => 'A. WALL', 'pinned' => false)
ok('tm_pin: bỏ ghim', probe.last('tag_tree')[:pinned] == [])
ok('tm_pin: giá trị sai bị từ chối', error_of { probe.tm_pin('name' => 'A. WALL', 'pinned' => 'x') }.include?('không hợp lệ') && error_of { probe.tm_pin('name' => '', 'pinned' => true) }.include?('chọn'))
VGD::BIM::Settings.touch_recent('A. DOOR')
ok('tag_tree_state phản ánh tag gần đây', probe.tag_tree_state[:recent] == ['A. DOOR'])

model, probe, tags, fold = world
probe.tm_move('id' => 10, 'folder_id' => 3)
ok('tm_move: đưa tag vào thư mục, một bước hoàn tác, gửi lại cây', tags[0].folder.equal?(fold[2]) && $transactions.last == 'VGD BIM · Chuyển tag vào thư mục' && probe.last('tag_tree')[:layers][0][:folder_id] == 3 && probe.messages.last.include?('vào thư mục "S. STRUCTURAL"'))
probe.tm_move('id' => 10, 'folder_id' => nil)
ok('tm_move: đưa tag ra gốc (folder_id nil)', tags[0].folder.nil? && probe.last('tag_tree')[:layers][0][:folder_id].nil? && probe.messages.last.include?('ra ngoài thư mục'))
before = $transactions.size
probe.tm_move('id' => 11, 'folder_id' => 1)
ok('tm_move: tag đã nằm sẵn trong thư mục đó thì không làm gì, không tạo bước hoàn tác', $transactions.size == before && probe.messages.last == 'Tag đã nằm sẵn ở đó.')
ok('tm_move: tag Untagged không xếp vào thư mục', error_of { probe.tm_move('id' => 13, 'folder_id' => 1) }.include?('Untagged') && tags[3].folder.nil?)
ok('tm_move: tag / thư mục không có hoặc mã sai bị từ chối, không đổi', error_of { probe.tm_move('id' => 99, 'folder_id' => 1) }.include?('làm mới') && error_of { probe.tm_move('id' => 10, 'folder_id' => 99) }.include?('làm mới') && error_of { probe.tm_move('id' => 10, 'folder_id' => 'x') }.include?('không hợp lệ') && error_of { probe.tm_move('id' => '10', 'folder_id' => 1) }.include?('không hợp lệ') && tags[0].folder.nil?)
old_move = Probe.new(OldModel.new(OldTags.new([FTag.new(1, 'A')])))
ok('SketchUp cũ không có thư mục tag: tm_move báo lỗi rõ', error_of { old_move.tm_move('id' => 1, 'folder_id' => nil) }.include?('cần SketchUp 2021'))

class FEnt; attr_accessor :layer; def initialize(layer = nil); @layer = layer; end; end
class FPick
  def initialize(paths); @paths = paths; end
  def do_pick(_x, _y); end
  def count; @paths.size; end
  def path_at(i); @paths[i]; end
end
class FPickView
  attr_reader :model
  def initialize(model, paths); @model = model; @paths = paths; end
  def pick_helper; FPick.new(@paths); end
end
# ---- Công cụ hút / đổ tag (như Paint Bucket) ----
class FEnt
  attr_accessor :locked, :definition
  def locked?; @locked; end
  def valid?; true; end
end
class FDef; attr_reader :instances; def initialize; @instances = []; end; end
class FSel
  def initialize(list); @list = list; end
  def include?(e); @list.include?(e); end
  def to_a; @list.dup; end
end
ALT_KEY = VGD::BIM::UI::TagPaintTool::ALT_KEY
CTRL_KEY = VGD::BIM::UI::TagPaintTool::CTRL_KEY
SHIFT = VGD::BIM::UI::TagPaintTool::SHIFT
def tap_key(tool, key, view = nil); tool.onKeyDown(key, 1, 0, view); tool.onKeyUp(key, 1, 0, view); end
def paint_world
  model, probe, tags, fold = world
  model.active_path = []
  sel = FSel.new([])
  model.define_singleton_method(:selection) { sel }
  probe.define_singleton_method(:taggable_selection) { @model.selection.to_a }
  [model, probe, tags, sel]
end
model, probe, tags, sel = paint_world
$transactions.clear
probe.tm_paint_start('name' => 'A. WALL')
tool = model.tool
ok('bật công cụ: chọn công cụ hút / đổ, bỏ khung đánh dấu, bật Color by Tag (không thành bước hoàn tác), báo giao diện',
   tool.is_a?(VGD::BIM::UI::TagPaintTool) && probe.instance_variable_get(:@released) && model.rendering_options['DisplayColorByLayer'] == true &&
   $transactions.empty? && probe.last('tag_paint') == {active: true, name: 'A. WALL'} && probe.last('tag_tree')[:color_by_tag] == true)
door = FEnt.new(tags[1]); inner = FEnt.new(tags[2])
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[door, inner]]))
ok('bấm: đổ tag lên đối tượng ở cấp đang mở (không vào bên trong), một bước hoàn tác, công cụ ở lại', door.layer.equal?(tags[0]) && inner.layer.equal?(tags[2]) &&
   $transactions == ['VGD BIM · Đổ tag'] && model.tool.equal?(tool) && probe.messages.last == 'Đã đổ tag A. WALL cho 1 đối tượng.')
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[door]]))
ok('bấm lại món đã đúng tag: không tạo bước hoàn tác', $transactions.size == 1 && probe.messages.last == 'Đã đổ tag A. WALL cho 0 đối tượng. Đã đúng tag sẵn: 1.')
beam = FEnt.new(tags[2])
tap_key(tool, ALT_KEY)
ok('Alt: đổi sang chế độ hút', tool.sampling?)
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[beam]]))
ok('chế độ hút: bấm lấy tag của đối tượng làm tag để đổ, không đổi model, báo giao diện, tự về chế độ đổ', tool.tag_name == 'S. BEAM' && beam.layer.equal?(tags[2]) && $transactions.size == 1 &&
   probe.last('tag_paint') == {active: true, name: 'S. BEAM'} && probe.last('tag_sample') == {name: 'S. BEAM'} && !tool.sampling?)
tool.onKeyDown(ALT_KEY, 1, 0, nil)
tool.onKeyDown(ALT_KEY, 2, 0, nil)
tool.onKeyUp(ALT_KEY, 1, 0, nil)
ok('giữ phím Alt (lần lặp) không đổi chế độ lại', tool.sampling?)
tool.onLButtonDown(0, 1, 1, FPickView.new(model, []))
ok('chế độ hút bấm chỗ trống: báo không trúng, giữ tag đang đổ', tool.tag_name == 'S. BEAM' && probe.last('tag_sample') == {name: ''})
tap_key(tool, ALT_KEY)
tap_key(tool, ALT_KEY)
ok('Alt hai lần: về đúng chế độ đổ (hút xong luôn về chế độ đổ)', !tool.sampling?)
defn = FDef.new; copies = Array.new(3) { e = FEnt.new(tags[0]); e.definition = defn; defn.instances << e; e }; copies[2].locked = true
tool.onLButtonDown(SHIFT, 1, 1, FPickView.new(model, [[copies[0]]]))
ok('Shift + bấm: đổ cho mọi bản sao cùng component, bỏ qua bản bị khóa, một bước hoàn tác', copies[0..1].all? { |c| c.layer.equal?(tags[2]) } && copies[2].layer.equal?(tags[0]) &&
   $transactions.size == 2 && probe.messages.last.start_with?('Đã đổ tag S. BEAM cho 2 đối tượng. Bỏ qua 1 đối tượng bị khóa.'))
a = FEnt.new(tags[0]); b = FEnt.new(tags[1]); c = FEnt.new(tags[1])
sel.instance_variable_set(:@list, [a, b])
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[b]]))
ok('bấm vào món đang nằm trong lựa chọn: đổ cho cả lựa chọn (như Paint Bucket)', a.layer.equal?(tags[2]) && b.layer.equal?(tags[2]) && probe.messages.last.start_with?('Đã đổ tag S. BEAM cho 2 đối tượng.'))
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[c]]))
ok('bấm vào món ngoài lựa chọn: chỉ đổ cho món đó', c.layer.equal?(tags[2]))
probe.tm_paint_tag('name' => 'A. ROOF')
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[c]]))
ok('đổi tag để đổ từ danh sách; tag chưa có trong model thì tạo trong cùng bước hoàn tác, ghi vào gần đây',
   c.layer.name == 'A. ROOF' && $transactions.last == 'VGD BIM · Đổ tag' && probe.last('tag_paint') == {active: true, name: 'A. ROOF'} && VGD::BIM::Settings.read['recent_tags'].first == 'A. ROOF')
probe.tm_paint_tag('name' => 'Layer0')
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[c]]))
ok('đổ Untagged (tên Layer0 đổi thành Untagged): bỏ tag của đối tượng, không tạo tag mới', tool.tag_name == 'Untagged' && c.layer.equal?(tags[3]))
tags[1].visible = false
probe.tm_paint_tag('name' => 'A. DOOR')
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[c]]))
ok('đổ tag đang tắt: báo đối tượng sẽ bị ẩn', probe.messages.last.include?('sẽ bị ẩn'))
tool.onCancel(0, FPickView.new(model, []))
ok('Esc: thoát công cụ, trả Color by Tag như trước (đang tắt), báo giao diện', model.tool.nil? && model.rendering_options['DisplayColorByLayer'] == false && probe.last('tag_paint') == {active: false, name: ''})
tool.deactivate(nil)
ok('SketchUp gọi deactivate sau Esc: không báo hai lần', probe.events.count { |e, p| e == 'tag_paint' && !p[:active] } == 1)

model, probe, tags, sel = paint_world
model.rendering_options['DisplayColorByLayer'] = true
probe.tm_paint_start('name' => '')
tool = model.tool
pick = FEnt.new(tags[1])
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[pick]]))
ok('chưa có tag để đổ: bấm thường cũng là hút, không đổi đối tượng', tool.tag_name == 'A. DOOR' && pick.layer.equal?(tags[1]) && probe.last('tag_sample') == {name: 'A. DOOR'})
probe.tm_paint_start('name' => 'x')
ok('bấm nút lần nữa khi đang bật: thoát; Color by Tag đã bật từ trước thì giữ bật', model.tool.nil? && model.rendering_options['DisplayColorByLayer'] == true && probe.last('tag_paint') == {active: false, name: ''})
probe.tm_paint_stop
ok('thoát khi không bật: chỉ báo trạng thái tắt', probe.last('tag_paint') == {active: false, name: ''})
ok('tên tag sai bị từ chối, không bật công cụ', error_of { probe.tm_paint_start('name' => 5) }.include?('không hợp lệ') && error_of { probe.tm_paint_start('name' => 'x' * 61) }.include?('quá dài') && model.tool.nil?)
probe.tm_paint_start('name' => 'A. WALL')
# Group đang mở sửa: PickHelper#path_at có thể trả đường dẫn từ gốc model (gồm group đang mở) HOẶC tương đối với group đang mở (chưa biết
# SketchUp thật trả kiểu nào), công cụ phải đổ đúng ở cả hai. Fake có `parent` giống SketchUp (phần tử trả về định nghĩa chứa nó).
class FGroupDef; end
class FOpen < FEnt; attr_reader :entities; def initialize; super(nil); @entities = Struct.new(:parent).new(FGroupDef.new); self.definition = @entities.parent; @id = (FOpen.next_id += 1); end; def entityID; @id; end; class << self; attr_accessor :next_id; end; self.next_id = 6; end
class FChild < FEnt; attr_accessor :parent; def entityID; (@id ||= (rand(1_000_000) + 100)); end; end
opened = FOpen.new
inside = ->(layer) { FChild.new(layer).tap { |c| c.parent = opened.entities.parent } }
model.active_path = [opened]
w = inside.(tags[2])
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[opened, w]]))
ok('đang mở sửa một group, đường pick từ gốc model: đổ cho đối tượng ở cấp đang mở', w.layer.equal?(tags[0]))
w2 = inside.(tags[2])
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[w2]]))
ok('đang mở sửa một group, đường pick tương đối với group đang mở (chỉ có group con): vẫn đổ được', w2.layer.equal?(tags[0]))
w3 = inside.(tags[2]); face = FChild.new(tags[2]); face.parent = w3.definition = FDef.new
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[w3, face]]))
ok('đường pick tương đối [group con, mặt]: cấp trên cùng là group con, không phải mặt bên trong', w3.layer.equal?(tags[0]) && face.layer.equal?(tags[2]))
outside = FChild.new(tags[2]); outside.parent = FGroupDef.new
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[outside]]))
ok('đối tượng không thuộc group đang mở (đường dẫn không khớp cả hai kiểu): không đổ nhầm', outside.layer.equal?(tags[2]))
other = FOpen.new; stranger = FChild.new(tags[2]); stranger.parent = other.entities.parent
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[other, stranger]]))
ok('đường pick từ gốc model nhưng trong group khác với group đang mở: không đổ nhầm', stranger.layer.equal?(tags[2]))
model.active_path = []
root_child = FChild.new(tags[2])
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[root_child]]))
ok('không mở group nào: đường pick như cũ, đổ bình thường', root_child.layer.equal?(tags[0]))
probe.tm_paint_stop
VGD::BIM::Settings.update('pinned_tags' => [], 'recent_tags' => [])

# ---- Lỗi tìm thấy khi rà lại (viết test tái hiện trước khi sửa) ----
# 1. Công cụ cũ báo "đã thoát" muộn không được làm tắt phiên mới.
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL'); old_tool = model.tool
probe.tm_paint_stop
probe.tm_paint_start('name' => 'A. DOOR'); new_tool = model.tool
old_tool.instance_variable_set(:@finished, false); old_tool.deactivate(nil)
ok('công cụ cũ báo thoát muộn: phiên mới vẫn bật, Color by Tag vẫn bật', probe.send(:paint_active?) && model.tool.equal?(new_tool) && model.rendering_options['DisplayColorByLayer'] == true)
x = FEnt.new(tags[2])
old_tool.instance_variable_set(:@finished, false)
old_tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[x]]))
ok('công cụ cũ không đổ được tag nữa', x.layer.equal?(tags[2]))
probe.tm_paint_stop
# 2. Đổ ghi vào đúng file đã bật công cụ, kể cả khi cửa sổ đã chuyển sang file khác.
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL'); tool = model.tool
other, = paint_world
probe.instance_variable_set(:@model, other)
y = FEnt.new(tags[2])
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[y]]))
ok('đổi file khi đang bật: tag lấy từ file đã bật công cụ, không tạo tag ở file khác', y.layer.equal?(tags[0]) && other.layers.to_a.none? { |l| l.name == 'A. WALL' && !l.equal?(other.layers.to_a[0]) } && other.layers.to_a.size == 4)
probe.instance_variable_set(:@model, model)
probe.tm_paint_stop
# 3. Đóng cửa sổ: thoát công cụ, trả Color by Tag; mở lại cửa sổ thì biết trạng thái công cụ.
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL')
ok('trạng thái công cụ gửi kèm khi dựng lại tab (tag_paint_state)', probe.tag_paint_state == {active: true, name: 'A. WALL'})
probe.tm_paint_shutdown
ok('đóng cửa sổ: thoát công cụ, trả Color by Tag', model.tool.nil? && model.rendering_options['DisplayColorByLayer'] == false && !probe.send(:paint_active?) && probe.tag_paint_state == {active: false, name: ''})
# 4. Bấm Tô màu theo tag trong lúc đổ: thoát công cụ giữ lựa chọn của người dùng.
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL')
probe.tm_color_by_tag('enabled' => true)
probe.tm_paint_stop
ok('bật Tô màu theo tag trong lúc đổ: thoát vẫn giữ bật', model.rendering_options['DisplayColorByLayer'] == true)
# 5. Đổ cho cả lựa chọn gồm cả cạnh (edge) và mọi thứ có tag trong lựa chọn.
model, probe, tags, sel = paint_world
probe.define_singleton_method(:taggable_selection) { [] } # Gán tag bỏ cạnh; đổ tag không dùng bộ lọc này
probe.tm_paint_start('name' => 'A. WALL')
edge = FEnt.new(tags[2]); face = FEnt.new(tags[2])
sel.instance_variable_set(:@list, [edge, face])
model.tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[edge]]))
ok('bấm vào cạnh đang chọn: đổ cho cả lựa chọn, kể cả cạnh', edge.layer.equal?(tags[0]) && face.layer.equal?(tags[0]))
probe.tm_paint_stop
VGD::BIM::Settings.update('pinned_tags' => [], 'recent_tags' => [])


# ---- Xóa tag có gán lại ----
def del_world
  model, probe, live, fold = world
  tags = live.dup # bản sao: FTags tự xóa khỏi danh sách gốc khi gỡ tag
  wall, door, beam, untagged = tags
  top = [FEnt.new(wall), FEnt.new(door), FEnt.new(untagged)]
  inside = [FEnt.new(wall), FEnt.new(wall), FEnt.new(beam)]
  model.entities = top
  model.definitions = [Struct.new(:entities).new(inside), Struct.new(:entities).new([FEnt.new(wall)])]
  model.active_layer = untagged
  [model, probe, tags, top, inside]
end
# Danh sách tag gốc của model (FTags giữ mảng này và xóa khỏi nó khi gỡ tag), nên dùng bản sao tags để đối chiếu

model, probe, tags, top, inside = del_world
probe.tm_delete_preview('id' => 10)
ok('xem trước xóa: đếm đối tượng dùng tag kể cả bên trong định nghĩa group / component', probe.last('tag_delete_preview') == {id: 10, name: 'A. WALL', count: 4})
ok('xem trước xóa: tag Untagged / không có / mã sai bị từ chối', error_of { probe.tm_delete_preview('id' => 13) }.include?('Untagged') && error_of { probe.tm_delete_preview('id' => 99) }.include?('làm mới') && error_of { probe.tm_delete_preview('id' => 'x') }.include?('không hợp lệ'))
VGD::BIM::Settings.set_pinned('A. WALL', true); VGD::BIM::Settings.touch_recent('A. WALL'); VGD::BIM::Settings.touch_recent('A. DOOR')
before = $transactions.size
probe.tm_delete('id' => 10, 'to_id' => 11)
ok('xóa tag, gán lại sang tag khác: mọi đối tượng (kể cả trong định nghĩa) đổi sang tag nhận, tag bị gỡ, một bước hoàn tác', (top + inside).count { |e| e.layer == tags[1] } == 4 && (top + inside + model.definitions.to_a.flat_map { |d| d.entities.to_a }).none? { |e| e.layer == tags[0] } && model.layers.removed == [tags[0]] && $transactions.size == before + 1 && $transactions.last == 'VGD BIM · Xóa tag')
ok('xóa tag: thông báo nêu số đối tượng đã chuyển, cây được gửi lại không còn tag', probe.messages.last.include?('Đã chuyển 4 đối tượng sang tag "A. DOOR"') && probe.last('tag_tree')[:layers].none? { |l| l[:id] == 10 })
ok('xóa tag: bỏ khỏi danh sách ghim và gần đây', VGD::BIM::Settings.read['pinned_tags'].empty? && VGD::BIM::Settings.read['recent_tags'] == ['A. DOOR'])
model, probe, tags, top, inside = del_world
probe.tm_delete('id' => 10, 'to_id' => nil)
ok('xóa tag, về Untagged: không duyệt gán lại (SketchUp tự đưa về Untagged khi gỡ tag), tag bị gỡ', model.layers.removed == [tags[0]] && top[0].layer == tags[0] && probe.messages.last.include?('về Untagged'))
model, probe, tags, top, inside = del_world
model.active_layer = tags[0]
probe.tm_delete('id' => 10, 'to_id' => nil)
ok('xóa đúng tag đang hiện hành: đổi hiện hành về Untagged trước khi gỡ', model.active_layer == tags[3] && model.layers.removed == [tags[0]])
model, probe, tags, = del_world
ok('xóa tag: tag nhận trùng tag xóa, không có, mã sai, Untagged bị từ chối; không gỡ gì', error_of { probe.tm_delete('id' => 10, 'to_id' => 10) }.include?('khác') && error_of { probe.tm_delete('id' => 10, 'to_id' => 99) }.include?('làm mới') && error_of { probe.tm_delete('id' => 10, 'to_id' => 'x') }.include?('không hợp lệ') && error_of { probe.tm_delete('id' => 13, 'to_id' => nil) }.include?('Untagged') && model.layers.removed.empty?)
model, probe, tags, top, inside = del_world
probe.tm_delete('id' => 10, 'to_id' => 13)
ok('xóa tag, nhận là tag Untagged: coi như về Untagged', model.layers.removed == [tags[0]] && top[0].layer == tags[0])
ok('không bao giờ xóa đối tượng: số đối tượng của model không đổi sau khi xóa tag', top.size == 3 && inside.size == 3 && model.definitions.to_a.map { |d| d.entities.to_a.size } == [3, 1])

# ---- Nhập tag từ Excel (bước áp dụng) ----
module Sketchup; end unless defined?(Sketchup)
def excel_world
  model, probe, live, fold = world
  [model, probe, live, fold]
end
model, probe, tags, fold = excel_world
before = $transactions.size
rows = [{'name' => 'NEW. ONE', 'color' => '#ff0000', 'style' => 'Dash', 'folder' => 'A. ARCHITECTURAL'},
        {'name' => 'new. two', 'color' => nil, 'style' => '', 'folder' => 'Thư mục mới'},
        {'name' => 'a. wall', 'color' => '#00ff00', 'style' => '', 'folder' => ''}]
probe.tm_excel_apply('rows' => rows)
created = model.layers.to_a.select { |l| ['NEW. ONE', 'new. two'].include?(l.name) }
ok('nhập Excel: tạo tag mới kèm màu, kiểu nét (khớp gần Dash -> Dashed Line) và thư mục có sẵn (không tạo trùng)', created.size == 2 && created[0].color.to_a.first(3) == [255, 0, 0] && created[0].line_style.name == 'Dashed Line' && created[0].folder.equal?(fold[0]) && model.layers.folders.size == 3)
ok('nhập Excel: thư mục chưa có thì tạo mới và xếp tag vào', created[1].folder && created[1].folder.name == 'Thư mục mới' && model.layers.folders.size == 3)
ok('nhập Excel: tag đã có (không phân biệt hoa thường) không bị đổi khi chưa bật ghi đè', tags.find { |t| t.name == 'A. WALL' }.color.to_a.first(3) == [10, 20, 30])
ok('nhập Excel: một bước hoàn tác, gửi lại cây, xóa bản xem trước, báo kết quả', $transactions.size == before + 1 && $transactions.last == 'VGD BIM · Nhập tag từ Excel' && probe.last('tag_excel') == {cleared: true} && probe.messages.last.include?('Đã nhập 2 tag từ Excel (2 mới tạo, 0 cập nhật)') && probe.messages.last.include?('Bỏ qua 1 tag đã có') && probe.messages.last.include?('Đã tạo 1 thư mục tag'))
model, probe, tags, fold = excel_world
probe.tm_excel_apply('rows' => rows, 'overwrite' => true)
wall = model.layers.to_a.find { |l| l.name == 'A. WALL' }
ok('nhập Excel có ghi đè: tag đã có được cập nhật màu', wall.color.to_a.first(3) == [0, 255, 0] && probe.messages.last.include?('(2 mới tạo, 1 cập nhật)'))
model, probe, tags, fold = excel_world
probe.tm_excel_apply('rows' => [{'name' => 'X', 'color' => nil, 'style' => 'Zigzag', 'folder' => ''}])
ok('kiểu nét không nhận ra: bỏ qua kiểu nét, vẫn tạo tag, báo tên kiểu', model.layers.to_a.any? { |l| l.name == 'X' && l.line_style.nil? } && probe.messages.last.include?('Kiểu nét không nhận ra, đã bỏ qua: Zigzag'))
ok('nhập Excel: không chọn dòng nào / dữ liệu sai bị từ chối, không đổi model', error_of { probe.tm_excel_apply('rows' => []) }.include?('Chưa chọn') && error_of { probe.tm_excel_apply('rows' => 'x') }.include?('không hợp lệ') && error_of { probe.tm_excel_apply('rows' => [{'name' => 'Untagged'}]) }.include?('Untagged') && model.layers.to_a.size == 5)
old_excel = Probe.new(OldModel.new(OldTags.new([FTag.new(1, 'A')])))
old_excel.tm_excel_apply('rows' => [{'name' => 'B', 'color' => '#010203', 'style' => 'Dash', 'folder' => 'F'}])
ok('SketchUp cũ không có thư mục / kiểu nét: vẫn tạo tag và đặt màu, bỏ qua thư mục, không lỗi', old_excel.model_layers_names == %w[A B] && old_excel.last('tag_excel') == {cleared: true})

# ---- Tag mặc định (Untagged / Layer0) và hiển thị tag theo scene (chuột phải vào tag) ----
model, probe, tags, = world
state = probe.tag_tree_state
ok('tag mặc định được đánh dấu default (Untagged / Layer0), tag khác không', state[:layers].map { |l| l[:default] } == [false, false, false, true])
l0 = FModel.new(FTags.new([FTag.new(50, 'B'), FTag.new(51, 'Layer0')], []))
ok('tên Layer0 (tên thật của SketchUp) cũng là tag mặc định', Probe.new(l0).tag_tree_state[:layers].map { |l| [l[:name], l[:default]] } == [['B', false], ['Layer0', true]])
ok('model không có scene (SketchUp giả lập không có pages): danh sách scene rỗng', state[:scenes] == [])

class FPage
  attr_reader :name
  def initialize(name, hidden = [], saves = true); @name = name; @hidden = hidden; @saves = saves; end
  def use_hidden_layers?; @saves; end
  def layers; @hidden; end
  def set_visibility(layer, visible); visible ? @hidden.delete(layer) : (@hidden << layer unless @hidden.include?(layer)); self; end
end
class FPages
  include Enumerable
  attr_accessor :selected_page
  def initialize(list); @list = list; @selected_page = list.first; end
  def each(&block); @list.each(&block); end
  def to_a; @list.dup; end
end
model, probe, tags, = world
wall = tags[0]
pages = FPages.new([FPage.new('Scene 1'), FPage.new('Scene 2', [tags[1]]), FPage.new('Scene 3', [], false)])
model.define_singleton_method(:pages) { pages }
scenes = probe.tag_tree_state[:scenes]
ok('danh sách scene: tên, có lưu hiển thị tag không, tag đang ẩn trong scene', scenes == [{name: 'Scene 1', saves_tags: true, hidden: [], hidden_folders: []}, {name: 'Scene 2', saves_tags: true, hidden: [11], hidden_folders: []}, {name: 'Scene 3', saves_tags: false, hidden: [], hidden_folders: []}])
$transactions.clear
probe.tm_scene_visibility('id' => 10, 'visible' => false, 'exclude' => ['Scene 2'])
p1, p2, p3 = pages.to_a
ok('ẩn tag ở mọi scene: scene 1 ẩn tag, scene 2 (loại trừ) giữ nguyên, scene 3 (không lưu tag) bỏ qua', p1.layers == [wall] && p2.layers == [tags[1]] && p3.layers == [])
ok('ẩn tag ở mọi scene: hiển thị hiện tại của model cũng ẩn (scene đang chọn không bị loại trừ), một bước hoàn tác', !wall.visible? && $transactions == ['VGD BIM · Ẩn tag ở mọi scene'])
ok('báo kết quả: số scene đã đổi, số scene loại trừ, scene không lưu tag', probe.messages.last == 'Đã ẩn tag A. WALL ở 1 scene. Giữ nguyên 1 scene loại trừ. Bỏ qua 1 scene không lưu hiển thị tag (Scene 3).')
probe.tm_scene_visibility('id' => 10, 'visible' => true, 'exclude' => [])
ok('hiện tag ở mọi scene: bỏ tag khỏi danh sách ẩn của mọi scene có lưu tag, model hiện lại', p1.layers.empty? && p2.layers == [tags[1]] && wall.visible?)
pages.selected_page = p2
probe.tm_scene_visibility('id' => 10, 'visible' => false, 'exclude' => ['Scene 2'])
ok('scene đang chọn nằm trong loại trừ: hiển thị hiện tại của model giữ nguyên', wall.visible? && p1.layers == [wall])
ok('Untagged không ẩn được; scene lạ, giá trị sai bị từ chối', error_of { probe.tm_scene_visibility('id' => 13, 'visible' => false) }.include?('Untagged') &&
   error_of { probe.tm_scene_visibility('id' => 10, 'visible' => false, 'exclude' => ['Không có']) }.include?('Không có scene') &&
   error_of { probe.tm_scene_visibility('id' => 10, 'visible' => 'x') }.include?('không hợp lệ'))

# ---- Bật / tắt tất cả, tạo, đổi tên, rã thư mục, danh sách loại trừ, thư mục theo scene ----
model, probe, tags, fold = world
$transactions.clear
probe.tm_all_visible('kind' => 'tag', 'visible' => false)
ok('tắt tất cả tag: mọi tag ẩn trừ Untagged, một bước hoàn tác, báo số tag đã đổi', tags[0..1].none?(&:visible?) && tags[3].visible? && $transactions == ['VGD BIM · Tắt tất cả tag'] && probe.messages.last == 'Đã tắt 2 tag.')
probe.tm_all_visible('kind' => 'tag', 'visible' => true)
ok('bật tất cả tag: cả tag đang ẩn từ trước', tags.all?(&:visible?) && probe.messages.last == 'Đã bật 3 tag.')
probe.tm_all_visible('kind' => 'tag', 'visible' => true)
ok('bật khi mọi tag đã hiện: không tạo bước hoàn tác', $transactions.size == 2 && probe.messages.last == 'Mọi tag đã hiện sẵn.')
probe.tm_all_visible('kind' => 'folder', 'visible' => false)
ok('tắt tất cả thư mục (kể cả thư mục con)', fold.none?(&:visible?) && $transactions.last == 'VGD BIM · Tắt tất cả thư mục')
ok('tm_all_visible: dữ liệu sai bị từ chối', error_of { probe.tm_all_visible('kind' => 'x', 'visible' => true) }.include?('không hợp lệ') && error_of { probe.tm_all_visible('kind' => 'tag', 'visible' => 1) }.include?('không hợp lệ'))
ok('SketchUp cũ không có thư mục: tắt tất cả thư mục báo rõ', error_of { Probe.new(OldModel.new(OldTags.new([FTag.new(1, 'A')]))).tm_all_visible('kind' => 'folder', 'visible' => false) }.include?('2021'))

model, probe, tags, fold = world
$transactions.clear
probe.tm_create('kind' => 'tag', 'name' => '  A.   ROOF ', 'folder_id' => 1)
roof = model.layers.to_a.last
ok('tạo tag trong thư mục: bỏ khoảng trắng thừa, nằm trong thư mục, một bước hoàn tác', roof.name == 'A. ROOF' && roof.folder.equal?(fold[0]) && $transactions == ['VGD BIM · Tạo tag'] && probe.messages.last == 'Đã tạo tag "A. ROOF" trong thư mục "A. ARCHITECTURAL".')
probe.tm_create('kind' => 'tag', 'name' => 'Moi', 'folder_id' => nil)
ok('tạo tag ở gốc', model.layers.to_a.last.name == 'Moi' && model.layers.to_a.last.folder.nil?)
probe.tm_create('kind' => 'folder', 'name' => 'Con 2', 'folder_id' => 1)
ok('tạo thư mục con', fold[0].folders.map(&:name) == ['Con', 'Con 2'] && $transactions.last == 'VGD BIM · Tạo thư mục')
probe.tm_create('kind' => 'folder', 'name' => 'Z. KHAC', 'folder_id' => nil)
ok('tạo thư mục ở gốc', model.layers.folders.map(&:name).last == 'Z. KHAC')
ok('tạo: tên trùng tag (không phân biệt hoa thường), trùng thư mục cùng cấp, rỗng, quá dài, Untagged / Layer0, thư mục lạ bị từ chối',
   error_of { probe.tm_create('kind' => 'tag', 'name' => 'a. wall', 'folder_id' => nil) }.include?('Đã có tag "A. WALL"') &&
   error_of { probe.tm_create('kind' => 'folder', 'name' => 'con', 'folder_id' => 1) }.include?('Đã có thư mục') &&
   error_of { probe.tm_create('kind' => 'tag', 'name' => '  ', 'folder_id' => nil) }.include?('Hãy nhập tên tag') &&
   error_of { probe.tm_create('kind' => 'tag', 'name' => 'x' * 61, 'folder_id' => nil) }.include?('quá dài') &&
   error_of { probe.tm_create('kind' => 'tag', 'name' => 'layer0', 'folder_id' => nil) }.include?('mặc định') &&
   error_of { probe.tm_create('kind' => 'tag', 'name' => 'B', 'folder_id' => 99) }.include?('làm mới') &&
   error_of { probe.tm_create('kind' => 'tag', 'name' => 7, 'folder_id' => nil) }.include?('không hợp lệ'))
probe.tm_create('kind' => 'folder', 'name' => 'Con', 'folder_id' => nil)
ok('tên thư mục trùng ở cấp khác vẫn tạo được', model.layers.folders.map(&:name).last == 'Con')

model, probe, tags, fold = world
VGD::BIM::Settings.update('pinned_tags' => ['A. WALL'], 'recent_tags' => ['A. DOOR', 'A. WALL'])
$transactions.clear
probe.tm_rename('kind' => 'tag', 'id' => 10, 'name' => 'A. TUONG')
ok('đổi tên tag: một bước hoàn tác, ghim và gần đây theo tên mới', tags[0].name == 'A. TUONG' && $transactions == ['VGD BIM · Đổi tên tag'] &&
   VGD::BIM::Settings.read['pinned_tags'] == ['A. TUONG'] && VGD::BIM::Settings.read['recent_tags'] == ['A. DOOR', 'A. TUONG'] && probe.messages.last == 'Đã đổi tên tag "A. WALL" thành "A. TUONG".')
probe.tm_rename('kind' => 'tag', 'id' => 10, 'name' => 'a. tuong')
ok('đổi tên chỉ khác hoa thường của chính nó: được', tags[0].name == 'a. tuong')
probe.tm_rename('kind' => 'folder', 'id' => 2, 'name' => 'Con moi')
ok('đổi tên thư mục', fold[1].name == 'Con moi' && $transactions.last == 'VGD BIM · Đổi tên thư mục')
before = $transactions.size
probe.tm_rename('kind' => 'folder', 'id' => 2, 'name' => 'Con moi')
ok('tên không đổi: không tạo bước hoàn tác', $transactions.size == before && probe.messages.last == 'Tên không đổi.')
ok('đổi tên: Untagged, tên trùng tag khác, thư mục trùng cùng cấp bị từ chối',
   error_of { probe.tm_rename('kind' => 'tag', 'id' => 13, 'name' => 'X') }.include?('Untagged') &&
   error_of { probe.tm_rename('kind' => 'tag', 'id' => 10, 'name' => 'A. DOOR') }.include?('Đã có tag') &&
   error_of { probe.tm_rename('kind' => 'folder', 'id' => 3, 'name' => 'a. architectural') }.include?('Đã có thư mục') && fold[2].name == 'S. STRUCTURAL')
VGD::BIM::Settings.update('pinned_tags' => [], 'recent_tags' => [])

model, probe, tags, fold = world
fa, fa1, fb = fold
fa1.add_folder('Chau')
$transactions.clear
probe.tm_explode('id' => 2)
ok('rã thư mục con: tag và thư mục cháu chuyển lên thư mục cha, thư mục bị bỏ, một bước hoàn tác',
   tags[0].folder.equal?(fa) && fa.folders.map(&:name) == ['Chau'] && $transactions == ['VGD BIM · Rã thư mục'] && probe.messages.last == 'Đã rã thư mục "Con": 1 tag và 1 thư mục con chuyển ra thư mục "A. ARCHITECTURAL".')
probe.tm_explode('id' => 1)
ok('rã thư mục gốc: nội dung ra ngoài cùng', tags[0].folder.nil? && tags[1].folder.nil? && model.layers.folders.map(&:name) == ['S. STRUCTURAL', 'Chau'] && probe.messages.last.end_with?('chuyển ra ngoài cùng.'))
ok('rã thư mục: mã lạ bị từ chối', error_of { probe.tm_explode('id' => 99) }.include?('làm mới'))

model, probe, = world
probe.tm_hide_words('words' => 'old, tạm')
ok('danh sách loại trừ: lưu trên máy, gửi kèm cây', VGD::BIM::Settings.read['tag_hide_words'] == 'old, tạm' && probe.last('tag_tree')[:hide_words] == 'old, tạm' && probe.messages.last == 'Đã lưu danh sách loại trừ.')
ok('danh sách loại trừ sai bị từ chối, giữ bản cũ', error_of { probe.tm_hide_words('words' => (1..13).map { |i| "w#{i}" }.join(',')) }.include?('Tối đa') && error_of { probe.tm_hide_words('words' => 5) }.include?('không hợp lệ') && VGD::BIM::Settings.read['tag_hide_words'] == 'old, tạm')
probe.tm_hide_words('words' => '')
ok('xóa trống: bỏ loại trừ', VGD::BIM::Settings.read['tag_hide_words'] == '' && probe.messages.last == 'Đã bỏ danh sách loại trừ.')

class FPage2 < FPage
  def initialize(name, folders = [], saves = true); super(name, [], saves); @folders = folders; end
  def layer_folders; @folders; end
  def set_visibility(item, visible)
    return super unless item.is_a?(FFolder)
    visible ? @folders.delete(item) : (@folders << item unless @folders.include?(item)); self
  end
end
model, probe, tags, fold = world
pages = FPages.new([FPage2.new('S1'), FPage2.new('S2', [fold[2]])])
model.define_singleton_method(:pages) { pages }
ok('danh sách scene có thư mục đang ẩn', probe.tag_tree_state[:scenes].map { |sc| sc[:hidden_folders] } == [[], [3]])
$transactions.clear
probe.tm_scene_visibility('kind' => 'folder', 'id' => 1, 'visible' => false, 'exclude' => ['S2'])
ok('ẩn thư mục ở mọi scene trừ scene loại trừ, model ẩn theo, một bước hoàn tác', pages.to_a[0].layer_folders == [fold[0]] && pages.to_a[1].layer_folders == [fold[2]] && !fold[0].visible? &&
   $transactions == ['VGD BIM · Ẩn thư mục ở mọi scene'] && probe.messages.last == 'Đã ẩn thư mục A. ARCHITECTURAL ở 1 scene. Giữ nguyên 1 scene loại trừ.')
model2, probe2, = world
old_pages = FPages.new([FPage.new('S1')])
model2.define_singleton_method(:pages) { old_pages }
ok('SketchUp cũ (scene không có thư mục): báo rõ, không đổi gì', error_of { probe2.tm_scene_visibility('kind' => 'folder', 'id' => 1, 'visible' => false) }.include?('2021') && old_pages.to_a[0].layers.empty?)
ok('loại mục lạ bị từ chối', error_of { probe.tm_scene_visibility('kind' => 'x', 'id' => 1, 'visible' => false) }.include?('không hợp lệ'))

# ---- Cách hoạt động như 5D Auto Tag: cấp đối tượng (Ctrl), hút tag đang hiển thị, nhãn cạnh con trỏ ----
module Geom; class Point3d; attr_reader :x, :y; def initialize(x, y, _z); @x = x; @y = y; end; end; end unless defined?(Geom::Point3d)
class FDrawView < FPickView
  attr_reader :calls
  def initialize(model, paths, measure: true)
    super(model, paths); @calls = []; @measure = measure
    define_singleton_method(:text_bounds) { |_p, text, _o| Struct.new(:width, :height).new(text.length * 6.5, 12.2) } if measure
  end
  def drawing_color=(c); @calls << [:color, c]; end
  def line_width=(w); @calls << [:width, w]; end
  def draw2d(mode, pts); @calls << [:draw2d, mode, pts.map { |p| [p.x, p.y] }]; end
  def draw_text(pt, text, opts); @calls << [:text, text, pt.x, pt.y, opts]; end
  def invalidate; @calls << [:invalidate]; end
end
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL')
tool = model.tool
ok('công cụ tự đặt con trỏ (không đặt thì SketchUp không vẽ con trỏ nào, lỗi trước 1.1.2-beta.1)', tool.respond_to?(:onSetCursor))
ok('mới bật công cụ có tag: chế độ đổ, cấp trên cùng', !tool.sampling? && tool.level == :top)
g1 = FEnt.new(tags[0]); g1.definition = FDef.new
g2 = FEnt.new(tags[3]); g2.definition = FDef.new
face = FEnt.new(tags[3])
view = FPickView.new(model, [[g1, g2, face]])
tool.onLButtonDown(0, 1, 1, view)
ok('cấp trên cùng: đổ cho group ngoài cùng', g1.layer.equal?(tags[0]) && g2.layer.equal?(tags[3]) && probe.messages.last.start_with?('Đã đổ tag A. WALL cho 0') && probe.messages.last.include?('Đã đúng tag sẵn: 1'))
probe.tm_paint_tag('name' => 'S. BEAM')
tap_key(tool, CTRL_KEY, nil)
ok('Ctrl: đổi sang cấp trong cùng', tool.level == :deepest)
tool.onLButtonDown(0, 1, 1, view)
ok('cấp trong cùng: đổ cho group trong cùng (không phải group ngoài, không phải mặt)', g2.layer.equal?(tags[2]) && g1.layer.equal?(tags[0]) && face.layer.equal?(tags[3]))
tool.onKeyDown(CTRL_KEY, 1, 0, nil); tool.onKeyDown(CTRL_KEY, 2, 0, nil); tool.onKeyDown(CTRL_KEY, 3, 0, nil); tool.onKeyUp(CTRL_KEY, 1, 0, nil)
ok('Ctrl: nhấn và giữ (phím lặp) chỉ đổi cấp một lần, sang cấp mặt / cạnh', tool.level == :face)
tool.onLButtonDown(0, 1, 1, view)
ok('cấp mặt / cạnh: đổ cho phần tử trong cùng', face.layer.equal?(tags[2]) && g1.layer.equal?(tags[0]))
tap_key(tool, CTRL_KEY, nil)
ok('Ctrl lần nữa: quay về cấp trên cùng', tool.level == :top)
tap_key(tool, CTRL_KEY, nil); tap_key(tool, CTRL_KEY, nil)
solo = FEnt.new(tags[3])
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[solo]]))
ok('cấp trong cùng khi chỉ có một mặt (không có group): đổ cho chính mặt đó', tool.level == :face && solo.layer.equal?(tags[2]))
# Hút: tag đang hiển thị = tag của phần tử trong cùng có tag, kể cả tag con
tap_key(tool, CTRL_KEY, nil)
inner_tag = FEnt.new(tags[1]); inner_tag.definition = FDef.new
outer = FEnt.new(tags[0]); outer.definition = FDef.new
leaf = FEnt.new(tags[3])
tap_key(tool, ALT_KEY, nil)
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[outer, inner_tag, leaf]]))
ok('hút: lấy tag con bên trong đang hiển thị (mặt Untagged trong group tag A. DOOR trong group A. WALL -> A. DOOR)', tool.tag_name == 'A. DOOR' && probe.last('tag_sample') == {name: 'A. DOOR'})
tap_key(tool, ALT_KEY, nil)
untagged_group = FEnt.new(tags[0]); untagged_group.definition = FDef.new
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[untagged_group, FEnt.new(tags[3])]]))
ok('hút: mặt Untagged trong group có tag lấy tag của group', tool.tag_name == 'A. WALL')
tap_key(tool, ALT_KEY, nil)
tool.onLButtonDown(0, 1, 1, FPickView.new(model, [[FEnt.new(tags[3])]]))
ok('hút: đối tượng không có tag nào lấy Untagged', tool.tag_name == 'Untagged' && probe.last('tag_sample') == {name: 'Untagged'})
# Nhãn cạnh con trỏ
tap_key(tool, ALT_KEY, nil) # đang đổ -> hút
keys_view = FDrawView.new(model, [])
sample_view = FDrawView.new(model, [[FEnt.new(tags[2])]])
tool.onMouseMove(0, 100, 50, sample_view)
sample_view.calls.clear; tool.draw(sample_view)
texts = sample_view.calls.select { |c| c[0] == :text }
ok('chế độ hút: nhãn ghi tên tag đang hiển thị, đặt lệch khỏi con trỏ', texts.map { |c| c[1] } == ['S. BEAM'] && texts[0][2] > 100 && texts[0][3] > 50)
colors = sample_view.calls.select { |c| c[0] == :color }.map { |c| c[1].to_a[0, 3] }
ok('chế độ hút: có ô màu tag (10, 20, 30) bên phải nhãn', colors.include?([10, 20, 30]) && sample_view.calls.count { |c| c[0] == :draw2d && c[1] == 7 } == 2)
empty_view = FDrawView.new(model, []); tool.onMouseMove(0, 100, 50, empty_view); empty_view.calls.clear; tool.draw(empty_view)
ok('chế độ hút: chuột ở chỗ trống thì không vẽ nhãn', empty_view.calls.none? { |c| c[0] == :text })
probe.tm_paint_tag('name' => 'A. DOOR')
tap_key(tool, ALT_KEY, keys_view)
paint_view = FDrawView.new(model, [])
tool.onMouseMove(0, 100, 50, paint_view); paint_view.calls.clear; tool.draw(paint_view)
ok('chế độ đổ: nhãn trắng ghi tên tag sẽ đổ và nhãn đen ghi cấp đối tượng', paint_view.calls.select { |c| c[0] == :text }.map { |c| c[1] } == ['A. DOOR', 'Top level group/comp'])
ok('chế độ đổ: có ô màu nhỏ ở góc nhãn', paint_view.calls.select { |c| c[0] == :color }.map { |c| c[1].to_a[0, 3] }.include?([10, 20, 30]))
tap_key(tool, CTRL_KEY, paint_view)
paint_view.calls.clear; tool.draw(paint_view)
ok('đổi cấp bằng Ctrl: nhãn đen đổi theo', paint_view.calls.select { |c| c[0] == :text }.map { |c| c[1] } == ['A. DOOR', 'Deepest group/comp'])
nm_view = FDrawView.new(model, [], measure: false)
tool.onMouseMove(0, 10, 10, nm_view); nm_view.calls.clear; tool.draw(nm_view)
ok('SketchUp không có View#text_bounds: ước lượng bề rộng chữ, vẫn vẽ', nm_view.calls.count { |c| c[0] == :text } == 2)
# Chưa có tag để đổ: bắt đầu ở chế độ hút, Alt không chuyển sang đổ
probe.tm_paint_stop
probe.tm_paint_start('name' => '')
tool = model.tool
ok('chưa có tag để đổ: bắt đầu ở chế độ hút', tool.sampling?)
tap_key(tool, ALT_KEY, keys_view)
ok('chưa có tag để đổ: Alt không chuyển sang đổ (tránh đổ tag rỗng)', tool.sampling?)
statuses = []
Sketchup.define_singleton_method(:status_text=) { |t| statuses << t } unless Sketchup.respond_to?(:status_text=)
tap_key(tool, CTRL_KEY, keys_view)
probe.tm_paint_tag('name' => 'A. WALL')
tap_key(tool, ALT_KEY, keys_view)
ok('dòng trạng thái đúng chữ của 5D Auto Tag (tiếng Anh): hút và đổ', statuses.include?('Click object to get sample tag') && statuses.last == "Click object to set tag | Press 'ALT': Sample mode | Press 'CTRL': switch between object types")
probe.tm_paint_stop

# ---- Phím Alt / Ctrl qua cờ của chuột, chống nhấn hai lần, và tô sáng đối tượng sắp đổ ----
ALT_MASK = VGD::BIM::UI::TagPaintTool::ALT_MASK
CTRL_MASK = VGD::BIM::UI::TagPaintTool::CTRL_MASK
model, probe, tags, sel = paint_world
probe.tm_paint_start('name' => 'A. WALL')
tool = model.tool
kv = FDrawView.new(model, [])
tool.onMouseMove(ALT_MASK, 5, 5, kv)
ok('Alt giữ trong cờ chuột mà onKeyDown chưa tới: vẫn đổi sang chế độ hút', tool.sampling?)
tool.onMouseMove(ALT_MASK, 6, 6, kv); tool.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, ALT_MASK, kv)
ok('cùng một lần nhấn báo qua cả cờ chuột lẫn phím: chỉ đổi một lần', tool.sampling?)
tool.onKeyUp(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, kv); tool.onMouseMove(0, 7, 7, kv)
tool.onMouseMove(ALT_MASK, 8, 8, kv)
ok('thả rồi nhấn lại: đổi về chế độ đổ', !tool.sampling?)
tool.onMouseMove(0, 9, 9, kv)
tool.onMouseMove(CTRL_MASK, 9, 9, kv)
ok('Ctrl qua cờ chuột: đổi cấp một lần', tool.level == :deepest)
tool.onMouseMove(0, 9, 9, kv)
# Lần thả bị mất (thanh menu Windows lấy phím Alt): nhấn lần sau vẫn tính
t2 = VGD::BIM::UI::TagPaintTool.new('X', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
clock = 0.0
t2.define_singleton_method(:now) { clock }
t2.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, nil)
ok('Alt nhấn lần 1: chế độ hút', t2.sampling?)
clock += 1.0
t2.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, nil)
ok('lần thả bị mất, nhấn lần 2 sau đó: vẫn đổi (về chế độ đổ), không phải nhấn hai lần', !t2.sampling?)
clock += 0.1
t2.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, nil)
ok('báo trùng trong khoảng rất ngắn (phím + cờ chuột) không đổi lại', !t2.sampling?)

# Tô sáng
module Geom
  class Point3d
    attr_reader :z
    def initialize(x, y, z = 0); @x = x; @y = y; @z = z; end
    def transform(t); t.apply(self); end
  end
  class Transformation
    attr_reader :d
    def initialize(d = [0, 0, 0]); @d = d; end
    def *(other); Transformation.new(@d.zip(other.d).map { |a, b| a + b }); end
    def apply(p); Point3d.new(p.x + @d[0], p.y + @d[1], p.z + @d[2]); end
  end
end
GL_LINES = 1 unless defined?(GL_LINES)
GL_TRIANGLES = 4 unless defined?(GL_TRIANGLES)
class FBounds
  def empty?; false; end
  def corner(i); Geom::Point3d.new((i & 1).zero? ? 0 : 2, (i & 2).zero? ? 0 : 3, (i & 4).zero? ? 0 : 4); end
end
class FBox < FEnt
  attr_reader :transformation
  def initialize(layer, move); super(layer); @transformation = Geom::Transformation.new(move); @definition = Struct.new(:bounds).new(FBounds.new); end
end
class FEdge
  attr_reader :start, :end
  def initialize(a, b); @start = Struct.new(:position).new(a); @end = Struct.new(:position).new(b); end
end
class FFace < FEnt
  def mesh; Struct.new(:points, :polygons).new([Geom::Point3d.new(0, 0, 0), Geom::Point3d.new(1, 0, 0), Geom::Point3d.new(0, 1, 0)], [[1, 2, -3]]); end
  def edges; [FEdge.new(Geom::Point3d.new(0, 0, 0), Geom::Point3d.new(1, 0, 0)), FEdge.new(Geom::Point3d.new(1, 0, 0), Geom::Point3d.new(0, 1, 0))]; end
end
class FHView < FDrawView
  def camera; Struct.new(:perspective?).new(false); end
  def screen_coords(p); Struct.new(:x, :y).new(p.x, p.y); end
end
model.define_singleton_method(:edit_transform) { Struct.new(:to_a).new([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]) }
gb1 = FBox.new(tags[0], [10, 0, 0]); gb2 = FBox.new(tags[3], [0, 5, 0]); gface = FFace.new(tags[3])
hv = FHView.new(model, [[gb1, gb2, gface]])
def shape_calls(view, mode); view.calls.select { |c| c[0] == :draw2d && c[1] == mode }; end
t3 = VGD::BIM::UI::TagPaintTool.new('A. WALL', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
t3.onMouseMove(0, 50, 50, hv); hv.calls.clear; t3.draw(hv)
lines = shape_calls(hv, 1); tris = shape_calls(hv, 4)
ok('cấp trên cùng: tô sáng khung bao của group ngoài cùng (12 cạnh, 12 tam giác), đúng vị trí thế giới', lines.size == 1 && lines[0][2].size == 24 && lines[0][2].map(&:first).uniq.sort == [10, 12] && tris.size == 1 && tris[0][2].size == 36)
ok('tô sáng dùng nét dày và màu nhấn, vẽ trước nhãn', hv.calls.include?([:width, 3]) && hv.calls.index { |c| c[0] == :draw2d && c[1] == 1 } < hv.calls.index { |c| c[0] == :text })
t3.onKeyDown(CTRL_KEY, 1, 0, hv); t3.onKeyUp(CTRL_KEY, 1, 0, hv); hv.calls.clear; t3.draw(hv)
lines = shape_calls(hv, 1)
ok('Ctrl sang cấp trong cùng: khung chuyển sang group trong cùng (cộng dồn vị trí các cấp)', lines[0][2].map(&:first).uniq.sort == [10, 12] && lines[0][2].map(&:last).uniq.sort == [5, 8])
t3.onKeyDown(CTRL_KEY, 1, 0, hv); t3.onKeyUp(CTRL_KEY, 1, 0, hv); hv.calls.clear; t3.draw(hv)
lines = shape_calls(hv, 1); tris = shape_calls(hv, 4)
ok('Ctrl sang cấp mặt / cạnh: tô sáng đúng mặt (tam giác của lưới, các cạnh) theo vị trí các group chứa nó', tris[0][2].size == 3 && tris[0][2][0] == [10, 5] && lines[0][2].size == 4 && lines[0][2][0] == [10, 5])
edge_view = FHView.new(model, [[FBox.new(tags[0], [1, 1, 0]), FEdge.new(Geom::Point3d.new(0, 0, 0), Geom::Point3d.new(2, 0, 0)).tap { |e| e.define_singleton_method(:layer) { tags[3] } }]], measure: false)
t3.onMouseMove(0, 5, 5, edge_view); edge_view.calls.clear; t3.draw(edge_view)
ok('cấp mặt / cạnh với một cạnh: chỉ vẽ một đoạn, không tô', shape_calls(edge_view, 1).size == 1 && shape_calls(edge_view, 1)[0][2].size == 2 && shape_calls(edge_view, 4).empty?)
empty_hv = FHView.new(model, [])
t3.onMouseMove(0, 5, 5, empty_hv); empty_hv.calls.clear; t3.draw(empty_hv)
ok('chuột ở chỗ trống: không tô sáng nhưng vẫn có nhãn', shape_calls(empty_hv, 1).empty? && empty_hv.calls.any? { |c| c[0] == :text })
sample_t = VGD::BIM::UI::TagPaintTool.new('', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
sample_t.onMouseMove(0, 50, 50, hv); hv.calls.clear; sample_t.draw(hv)
ok('chế độ hút: không tô sáng cấp đổ', shape_calls(hv, 1).empty? && shape_calls(hv, 4).empty?)
t3.onKeyDown(CTRL_KEY, 1, 0, hv); t3.onKeyUp(CTRL_KEY, 1, 0, hv)
broken = FHView.new(model, [[FBox.new(tags[0], [0, 0, 0])]])
broken.define_singleton_method(:screen_coords) { |_p| raise 'lỗi chiếu' }
t3.onMouseMove(0, 5, 5, broken); broken.calls.clear
ok('lỗi khi chiếu khung: không làm hỏng công cụ (không ném lỗi)', error_of { t3.draw(broken) }.nil?)
probe.tm_paint_stop

# ---- Alt không được mở thanh menu của SketchUp ----
$menu_cancels = 0
real_cancel = VGD::BIM::PasteKeys.method(:cancel_alt_menu)
VGD::BIM::PasteKeys.define_singleton_method(:cancel_alt_menu) { |**| $menu_cancels += 1; true }
tm = VGD::BIM::UI::TagPaintTool.new('X', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
tm.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, nil)
ok('nhấn Alt: gửi phím chặn thanh menu của SketchUp một lần và vẫn đổi chế độ', $menu_cancels == 1 && tm.sampling?)
tm.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 2, 0, nil); tm.onKeyDown(VGD::BIM::UI::TagPaintTool::ALT_KEY, 3, 0, nil)
ok('giữ Alt (phím lặp): không gửi thêm', $menu_cancels == 1)
tm.onKeyUp(VGD::BIM::UI::TagPaintTool::ALT_KEY, 1, 0, nil)
tm.onKeyDown(VGD::BIM::UI::TagPaintTool::CTRL_KEY, 1, 0, nil); tm.onKeyUp(VGD::BIM::UI::TagPaintTool::CTRL_KEY, 1, 0, nil)
ok('nhấn Ctrl: không gửi phím chặn menu (Ctrl không mở menu)', $menu_cancels == 1)
tm2 = VGD::BIM::UI::TagPaintTool.new('X', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
tm2.onMouseMove(VGD::BIM::UI::TagPaintTool::ALT_MASK, 1, 1, FDrawView.new(model, []))
ok('Alt chỉ báo qua cờ chuột (onKeyDown chưa tới): cũng chặn menu một lần', $menu_cancels == 2 && tm2.sampling?)
VGD::BIM::PasteKeys.define_singleton_method(:cancel_alt_menu) { |**kw| real_cancel.call(**kw) }

# ---- Con trỏ: ống hút khi hút, thùng sơn khi đổ (1.1.2-beta.1: không đặt con trỏ thì SketchUp không vẽ con trỏ nào) ----
$cursors_made = []
$cursor_set = []
module ::UI; end unless defined?(::UI)
::UI.define_singleton_method(:create_cursor) { |path, x, y| $cursors_made << [File.basename(path), x, y]; 900 + $cursors_made.size }
::UI.define_singleton_method(:set_cursor) { |id| $cursor_set << id; true }
platform = :platform_win
Sketchup.define_singleton_method(:platform) { platform }
cur = VGD::BIM::UI::TagPaintTool.new('', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
ok('chưa có tag: con trỏ ống hút (file có thật, điểm nóng ở vòng hút)', cur.onSetCursor == true && $cursors_made.last == ['tag_sample.svg', 6, 26] && $cursor_set.last == 901)
cur.tag_name = 'A. WALL'
cur.instance_variable_set(:@sample_mode, false)
ok('chế độ đổ: con trỏ thùng sơn', cur.onSetCursor == true && $cursors_made.last == ['tag_paint.svg', 5, 26] && $cursor_set.last == 902)
cur.onSetCursor
ok('mỗi con trỏ chỉ tạo một lần', $cursors_made.size == 2 && $cursor_set.last == 902)
ok('hai file con trỏ có trong plugin', %w[tag_sample tag_paint].all? { |f| File.file?(File.join(ROOT, 'assets/cursors', "#{f}.svg")) })
platform = :platform_osx
mac = VGD::BIM::UI::TagPaintTool.new('X', on_paint: ->(*) {}, on_sample: ->(*) {}, on_done: -> {})
ok('máy Mac: để SketchUp tự chọn con trỏ (SVG chỉ dùng trên Windows)', mac.onSetCursor == false)

# ---- Lệnh menu "Hút / đổ tag" khi cửa sổ Soạn tag đang đóng (UI::TagPaintRunner, đặt phím tắt được) ----
model, _probe, tags, _sel = paint_world
$edited = 0
VGD::BIM.define_singleton_method(:model_edited) { $edited += 1 }
Sketchup.define_singleton_method(:active_model) { model }
runner = VGD::BIM::UI::TagPaintRunner.new
runner.toggle('A. WALL')
rt = model.tool
ok('phím tắt (cửa sổ đóng): bật công cụ đổ với tag gần nhất, bật Color by Tag', runner.active? && rt.is_a?(VGD::BIM::UI::TagPaintTool) && rt.tag_name == 'A. WALL' && !rt.sampling? && model.rendering_options['DisplayColorByLayer'] == true)
target = FEnt.new(tags[3]); target.definition = FDef.new
rt.onLButtonDown(0, 1, 1, FPickView.new(model, [[target]]))
ok('phím tắt: bấm đối tượng là đổ tag, một bước hoàn tác, Bảng khối lượng được báo đọc lại', target.layer.equal?(tags[0]) && $transactions.last == 'VGD BIM · Đổ tag' && $edited == 1)
runner.toggle('A. WALL')
ok('bấm phím tắt lần nữa: thoát công cụ, trả lại Color by Tag', !runner.active? && model.tool.nil? && model.rendering_options['DisplayColorByLayer'] == false)
runner.toggle('')
ok('chưa có tag gần đây: bắt đầu ở chế độ hút', runner.active? && model.tool.sampling?)
runner.stop
ok('dừng (mở cửa sổ Soạn tag / tải lại code): thoát công cụ', !runner.active? && model.tool.nil?)

puts $fails.zero? ? 'Done: tất cả PASS' : "Done: #{$fails} FAIL"
exit($fails.zero? ? 0 : 1)
