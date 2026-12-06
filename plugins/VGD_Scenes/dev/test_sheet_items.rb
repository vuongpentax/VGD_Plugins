# Notes on a page and captions under views: what SheetBuilder asks LayOut for, against fakes (the real LayOut API is not available here),
# and the checks of notes arriving from the dialog.
s = VGD::Scenes
builder = s::SheetBuilder
doc_rules = s::LayoutDoc
module Geom; class Point2d; attr_reader :x, :y; def initialize(x, y); @x = x.to_f; @y = y.to_f; end; end; end unless defined?(Geom::Point2d)
module Layout
  class AutoTextDefinition
    TYPE_FILE = 1; TYPE_PAGE_NAME = 2; TYPE_PAGE_NUMBER = 3; TYPE_PAGE_COUNT = 4; TYPE_DATE_CURRENT = 5
    attr_reader :type, :tag, :name
    def initialize(name, type); @name = name; @type = type; @tag = "<#{name}>"; end
  end
  class AutoTextDefinitions
    attr_reader :added
    def initialize(defs); @defs = defs; @added = []; end
    def each(&block); @defs.each(&block); end
    def add(name, type); d = AutoTextDefinition.new(name, type); @defs << d; @added << d; d; end
  end
  class FormattedText
    ANCHOR_TYPE_TOP_LEFT = 0
    class Style; attr_accessor :font_size; end
    attr_reader :plain_text, :point, :applied
    def initialize(text, point, _anchor); @plain_text = text; @point = point; end
    def style(_index, _length); Style.new; end
    def apply_style(style, _index, _length); @applied = style; end
  end
end
class FakeNoteDoc
  attr_reader :added, :auto_text_definitions
  def initialize(defs = []); @added = []; @auto_text_definitions = Layout::AutoTextDefinitions.new(defs); end
  def add_entity(entity, _layer, _page); @added << entity; end
end

# --- Captions: the typed text and the scale; the old "name  scale" when none was set; nothing when both are blank.
base = { 'label' => 'FRONT', 'scale' => 20.0 }
assert(builder.caption_text(base.merge('caption' => nil)) == 'FRONT  1:20', 'No caption keeps the old text')
assert(builder.caption_text(base.merge('caption' => 'Mặt bằng', 'show_scale' => true)) == 'Mặt bằng  1:20', 'Caption and scale')
assert(builder.caption_text(base.merge('caption' => 'Mặt bằng', 'show_scale' => false)) == 'Mặt bằng', 'Scale can be hidden')
assert(builder.caption_text(base.merge('caption' => '', 'show_scale' => false)) == '', 'Blank caption and no scale: no text')
assert(builder.caption_text(base.merge('caption' => '', 'show_scale' => true)) == '1:20', 'Blank caption keeps the scale')

# --- Auto text: the tag comes from the document's own definitions, by type; a missing definition is made; unknown words stay as typed.
exist = FakeNoteDoc.new([Layout::AutoTextDefinition.new('Số trang', Layout::AutoTextDefinition::TYPE_PAGE_NUMBER)])
tags = builder.auto_text_tags(exist)
assert(tags['PageNumber'] == '<Số trang>', "Existing definition must be used as it is: #{tags}")
assert(tags['PageCount'] == '<PageCount>' && exist.auto_text_definitions.added.length == 4, 'Missing definitions are made once each')
warns = []
assert(builder.expand_auto_text('Tờ <PageNumber>/<PageCount> <Khác>', tags, warns) == 'Tờ <Số trang>/<PageCount> <Khác>' && warns.empty?, 'Words are replaced by tags')
assert(builder.expand_auto_text('<Date>', {}, warns) == '<Date>' && warns.length == 1, 'A word without a tag stays as typed and is reported')
broken = Object.new
def broken.auto_text_definitions; raise 'no auto text'; end
assert(builder.auto_text_tags(broken) == {}, 'LayOut without auto text must not stop the export')

# --- A note: position, size, content with tags.
note_doc = FakeNoteDoc.new
builder.add_text(note_doc, :layer, :page, { 'text' => 'Trang <PageNumber>', 'x' => 25.4, 'y' => 50.8, 'size' => 14.0 }, { 'PageNumber' => '<PN>' }, [])
text = note_doc.added.first
assert(text.plain_text == 'Trang <PN>' && near(text.point.x, 1.0) && near(text.point.y, 2.0) && text.applied.font_size == 14.0, 'Note text, position (inches) and size')

# --- A dimension drawn by hand: from, to, scale; the offset side follows the dialog (normal turned left of from->to).
module Layout
  class LinearDimension
    class << self; attr_accessor :flip_side; end
    attr_reader :from, :to, :height
    attr_accessor :auto_scale, :scale
    def initialize(from, to, height); @from = from; @to = to; @height = height; end
    def start_offset_point
      dx = @to.x - @from.x; dy = @to.y - @from.y; length = Math.sqrt(dx * dx + dy * dy)
      sign = (self.class.flip_side ? -1.0 : 1.0) * (@height >= 0 ? 1.0 : -1.0)
      Geom::Point2d.new(@from.x + sign * -dy / length * @height.abs, @from.y + sign * dx / length * @height.abs)
    end
  end
end
[false, true].each do |flip|
  Layout::LinearDimension.flip_side = flip
  [10.0, -10.0].each do |offset|
    dim_doc = FakeNoteDoc.new
    item = { 'x1' => 20.0, 'y1' => 100.0, 'x2' => 120.0, 'y2' => 100.0, 'offset' => offset, 'scale' => 20.0 }
    builder.add_free_dimension(dim_doc, :layer, :page, item)
    dim = dim_doc.added.first
    line = dim.start_offset_point
    side = offset > 0 ? 1.0 : -1.0
    moved = (line.y - dim.from.y) * side * 1.0       # normal of (1, 0) turned left is (0, 1)
    assert(moved > 0, "Dimension line must be on the side the dialog shows (flip=#{flip}, offset=#{offset})")
    assert(dim.auto_scale == false && near(dim.scale, 1.0 / 20.0) && near(dim.height.abs, 10.0 / 25.4), 'Scale and offset')
  end
end

# --- Notes arriving from the dialog are checked.
paper = [420.0, 297.0]
t = doc_rules.sanitize_item({ 'id' => 'a1', 'type' => 'text', 'x' => 30, 'y' => 40, 'text' => "  Ghi chú\r\ndòng 2 ", 'size' => 12 }, paper)
assert(t == { 'id' => 'a1', 'type' => 'text', 'x' => 30.0, 'y' => 40.0, 'text' => "Ghi chú\ndòng 2", 'size' => 12.0 }, "Text note wrong: #{t}")
d = doc_rules.sanitize_item({ 'id' => 'd1', 'type' => 'dim', 'x1' => 10, 'y1' => 10, 'x2' => 110, 'y2' => 10 }, paper)
assert(d['offset'] == 10.0 && d['scale'] == 1.0, 'Dimension defaults')
rejects('empty text') { doc_rules.sanitize_item({ 'id' => 'a', 'type' => 'text', 'x' => 1, 'y' => 1, 'text' => ' ' }, paper) }
rejects('text off the paper') { doc_rules.sanitize_item({ 'id' => 'a', 'type' => 'text', 'x' => 500, 'y' => 1, 'text' => 'x' }, paper) }
rejects('huge text size') { doc_rules.sanitize_item({ 'id' => 'a', 'type' => 'text', 'x' => 1, 'y' => 1, 'text' => 'x', 'size' => 500 }, paper) }
rejects('tiny dimension') { doc_rules.sanitize_item({ 'id' => 'd', 'type' => 'dim', 'x1' => 1, 'y1' => 1, 'x2' => 1.2, 'y2' => 1 }, paper) }
rejects('dimension off the paper') { doc_rules.sanitize_item({ 'id' => 'd', 'type' => 'dim', 'x1' => 1, 'y1' => 1, 'x2' => 900, 'y2' => 1 }, paper) }
rejects('bad dimension scale') { doc_rules.sanitize_item({ 'id' => 'd', 'type' => 'dim', 'x1' => 1, 'y1' => 1, 'x2' => 50, 'y2' => 1, 'scale' => 0 }, paper) }
rejects('unknown kind') { doc_rules.sanitize_item({ 'id' => 'a', 'type' => 'arrow' }, paper) }
rejects('bad code') { doc_rules.sanitize_item({ 'id' => 'a b', 'type' => 'text', 'x' => 1, 'y' => 1, 'text' => 'x' }, paper) }
lists = doc_rules.sanitize_items([[t], []], 3, paper)
assert(lists.length == 3 && lists[0] == [t] && lists[2] == [], 'Notes are kept per sheet and missing sheets are empty')
assert(doc_rules.sanitize_items(nil, 2, paper) == [[], []], 'No notes: empty lists')
rejects('more lists than sheets') { doc_rules.sanitize_items([[], [], []], 2, paper) }
rejects('same code twice') { doc_rules.sanitize_items([[t], [t]], 2, paper) }
rejects('too many notes on a page') { doc_rules.sanitize_items([Array.new(61) { |i| t.merge('id' => "n#{i}") }], 1, paper) }

# --- Default captions say what kind of drawing it is.
assert(doc_rules.default_caption('VIEW', 'TOP') == 'Mặt bằng' && doc_rules.default_caption('VIEW', 'FRONT') == 'Mặt đứng trước' && doc_rules.default_caption('VIEW', 'ISO') == 'Phối cảnh', 'View captions')
assert(doc_rules.default_caption('SECTION', 'A-A') == 'Mặt cắt A-A' && doc_rules.default_caption('VIEW', 'Tủ bếp') == 'Tủ bếp', 'Section and unknown captions')
puts 'PASS: notes on a page — captions under views, auto-text tags from the document, text and free dimension for LayOut, checks of notes from the dialog'
