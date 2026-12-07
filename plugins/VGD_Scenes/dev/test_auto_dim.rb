# Auto dimensions: only what the view shows is measured, excluded tags are ignored, edges closer than the minimum merge.
# What this cannot show: reading real SketchUp groups, tags and scene visibility (checked by hand, HANDOFF.md).
s = VGD::Scenes
def part(rect, depth, excluded = false); { 'rect' => rect, 'depth' => depth, 'excluded' => excluded }; end
door1 = part([0, 0, 498, 800], [-20, -2]); door2 = part([502, 0, 1000, 800], [-20, -2])
side_l = part([0, 0, 18, 800], [0, 600]); side_r = part([982, 0, 1000, 800], [0, 600])
shelf = part([18, 300, 982, 318], [20, 580]); back = part([18, 0, 982, 800], [594, 600])
handle = part([470, 380, 498, 420], [-40, -20], true)
frame = [0, 0, 1000, 800]
entry = { 'x' => 50.0, 'y' => 50.0, 'w' => 60.0, 'h' => 50.0, 'scale' => 20.0 }
paper = [420.0, 297.0]
lengths = ->(notes) { notes.map { |n| (Math.hypot(n['x2'] - n['x1'], n['y2'] - n['y1']) * n['scale']).round } }

# Doors closed: sides, shelf and back are hidden behind them, the 4 mm joint is merged, the excluded handle adds nothing.
closed = { 'parts' => [door1, door2, side_l, side_r, shelf, back, handle], 'frame' => frame }
assert(s::AutoDim.visible(closed['parts'].reject { |p| p['excluded'] }, 10).length == 2, 'Only the two doors are visible when they are closed')
notes = s::AutoDim.items(entry, closed, 'two', 10, paper)
assert(lengths.call(notes).sort == [498, 502, 800, 1000], "Closed doors: expected 498, 502, 800, 1000, got #{lengths.call(notes)}")
inner = notes.select { |n| n['y1'] == n['y2'] && (n['x2'] - n['x1']) * 20 < 600 }
assert(inner.all? { |n| n['offset'] == 7.5 }, 'Inner tier sits nearer the object')
total = notes.find { |n| n['y1'] == n['y2'] && (n['x2'] - n['x1']) * 20 > 900 }
assert(total['offset'] == 15.0 && total['x1'] == 55.0 && total['x2'] == 105.0 && total['y1'] == 95.0, 'Overall width sits outside, on the object, centred in the frame')
overall_mode = s::AutoDim.items(entry, closed, 'outer', 10, paper)
assert(lengths.call(overall_mode).sort == [800, 1000], 'Outer mode gives only the overall width and height')
assert(s::AutoDim.items(entry, closed, 'off', 10, paper).empty?, 'Off gives no dimension')

# A handle that is not excluded adds its own cut.
loud = { 'parts' => [door1, door2, handle.merge('excluded' => false)], 'frame' => frame }
assert(lengths.call(s::AutoDim.items(entry, loud, 'two', 10, paper)).include?(28), 'A handle on a counted tag must add a segment')

# Doors hidden (their tag is off): the inside shows, so sides, shelf and back are measured.
open_parts = { 'parts' => [side_l, side_r, shelf, back], 'frame' => frame }
big = { 'x' => 20.0, 'y' => 20.0, 'w' => 200.0, 'h' => 160.0, 'scale' => 5.0 }
opened = lengths.call(s::AutoDim.items(big, open_parts, 'two', 10, paper))
assert(opened.count(18) == 3 && opened.include?(964) && opened.include?(300) && opened.include?(482), "Open cabinet: got #{opened}")
# Minimum 20 mm: the 18 mm sides and the shelf thickness are dropped.
big_min = lengths.call(s::AutoDim.items(big, open_parts, 'two', 20, paper))
assert(!big_min.include?(18) && big_min.include?(1000) && big_min.include?(800), "Minimum 20 mm must drop the 18 mm parts: #{big_min}")

# Chain is never longer than the object and keeps both ends.
cuts = s::AutoDim.chain([door1, door2, side_l].map { |p| p['rect'] }, 0, 10)
assert(cuts.first == 0 && cuts.last == 1000, 'Chain keeps the lowest and highest edge')
# Under 1 mm on paper is not drawn (the 18 mm sides at 1:20).
assert(!lengths.call(s::AutoDim.items(entry, open_parts, 'two', 10, paper)).include?(18), 'A dimension shorter than 1 mm on paper is dropped')
# A view that does not fit on the paper gets no dimension outside it.
off_paper = s::AutoDim.items(entry.merge('x' => 0.0, 'y' => 0.0), closed, 'two', 10, paper)
assert(off_paper.all? { |n| [n['x1'], n['x2']].all? { |x| x >= 0 } && [n['y1'], n['y2']].all? { |y| y >= 0 } }, 'No dimension may leave the paper')

# Settings in the document.
doc = s::LayoutDoc.sanitize_doc('auto_dim' => 'two', 'dim_min_mm' => 12, 'dim_exclude_tags' => [' VGD_TAY NAM ', '', 'VGD_TAY NAM'])
assert(doc['auto_dim'] == 'two' && doc['dim_min_mm'] == 12.0 && doc['dim_exclude_tags'] == ['VGD_TAY NAM'], "Document settings wrong: #{doc.values_at('auto_dim', 'dim_min_mm', 'dim_exclude_tags')}")
d = s::LayoutDoc.default_doc
assert(d['auto_dim'] == 'off' && d['dim_min_mm'] == 10.0 && d['dim_exclude_tags'] == [], 'Default is off, minimum 10 mm, no excluded tag')
[{ 'auto_dim' => 'x' }, { 'dim_min_mm' => 0 }, { 'dim_min_mm' => 'a' }, { 'dim_exclude_tags' => 'a' }, { 'dim_exclude_tags' => Array.new(21) { |i| "t#{i}" } }].each do |bad|
  raised = begin; s::LayoutDoc.sanitize_doc(bad); false; rescue ArgumentError; true; end
  assert(raised, "Bad auto dim setting must be refused: #{bad}")
end

# In the auto plan: dimensions become notes of the page, ISO views have none, and they survive the round trip.
m = Sketchup::Model.new; Sketchup.active_model = m
m.selection.add(product(m, 1000.0 / 25.4, 600.0 / 25.4, 800.0 / 25.4, 'Tủ bếp'))
made = s::SectionSet.apply(m, 'views' => %w[FRONT ISO], 'sections' => [], 'options' => { 'paper' => 'A3_L' })
# Reading the model: one selected object with no inner parts is one part, as big as its box, seen from the front.
front = s::SceneStore.find(m, made[:ids].first)
measured = s::AutoDim.parts(m, front, ['x'])
assert(measured && measured['parts'].length == 1 && measured['frame'].each_slice(2).map { |a| a }.flatten.length == 4, 'One part for an object without inner parts')
extent = [measured['frame'][2] - measured['frame'][0], measured['frame'][3] - measured['frame'][1]].map(&:round)
assert(extent == [1000, 800], "Front view of the box must measure 1000 x 800, got #{extent}")
seen_tags = nil
s::AutoDim.define_singleton_method(:parts) { |_model, _page, tags| seen_tags = tags; closed }
result = s::Designer.plan(m, 'paper' => 'A3_L', 'ids' => made[:ids], 'auto_dim' => 'two', 'dim_min_mm' => 10, 'dim_exclude_tags' => ['VGD_TAY NAM'])
notes = result[:plan]['items'].flatten
assert(seen_tags == ['VGD_TAY NAM'], 'Excluded tags must reach the measuring')
assert(notes.length == 4 && notes.map { |n| n['id'] }.uniq.length == 4, "Front view must get 4 dimension notes, got #{notes.length}")
assert(result[:plan]['sheets'].flatten.count { |e| e['label'].upcase == 'ISO' } == 1, 'ISO view is on the plan')
assert(s::SheetLayout.sanitize(m, result[:plan])['items'].flatten.length == 4, 'Auto dimensions must pass the plan check')
assert(result[:plan]['layers'].map { |l| l['id'] } == %w[views captions dims texts shapes], 'The plan carries the four default layers')
assert(notes.all? { |n| n['layer'] == 'dims' && n['color'] == '#000000' && n['size'] == 8.0 }, 'Auto dimensions sit on the Dim layer, black, 8 pt')
front = result[:plan]['sheets'].flatten.first
assert(front['layer'] == 'views' && front['cap_layer'] == 'captions' && front['cap_color'] == '#000000' && front['cap_size'] == 10.0, 'Views and captions start on their own layers')
kept = s::SheetLayout.sanitize(m, result[:plan].merge('layers' => [{ 'id' => 'only', 'name' => 'Một', 'visible' => false }]))
assert(kept['layers'].length == 1 && kept['sheets'].flatten.all? { |e| e['layer'] == 'only' && e['cap_layer'] == 'only' } && kept['items'].flatten.all? { |n| n['layer'] == 'only' }, 'Things on a removed layer move to the first layer')
plain = s::Designer.plan(m, 'paper' => 'A3_L', 'ids' => made[:ids])
assert(plain[:plan]['items'].flatten.empty?, 'Auto dimension is off by default')
puts 'PASS: auto dim — visible parts only, excluded tags, minimum merge, outer and two-tier chains, settings, plan notes'
