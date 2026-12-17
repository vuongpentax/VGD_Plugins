# Sheet layout: shared scale, packing, pages, reserved title-block band, per-item scale, reading scene sizes.
s = VGD::Scenes
layout = s::SheetLayout

def item(id, w, h, extra = {})
  { 'id' => id.to_s, 'name' => "S#{id}", 'role' => 'VIEW', 'label' => "S#{id}", 'extent_mm' => [w.to_f, h.to_f] }.merge(extra)
end

def overlap?(a, b)
  a['x'] < b['x'] + b['w'] - 1e-6 && b['x'] < a['x'] + a['w'] - 1e-6 && a['y'] < b['y'] + b['h'] - 1e-6 && b['y'] < a['y'] + a['h'] - 1e-6
end

base = s.options('paper' => 'A3_L', 'paper_margin' => 15.0)
area_w, area_h = s::ScalePlan.drawing_area(base)

# --- A wardrobe-like set fits one sheet at one shared standard scale.
wardrobe = [item(1, 1000, 800), item(2, 600, 800), item(3, 1000, 600), item(4, 1400, 1100), item(5, 1000, 800), item(6, 600, 800), item(7, 1000, 600)]
plan = layout.plan(wardrobe, base.merge('scale_mode' => 'auto'))
assert(plan['sheets'].length == 1 && s::ScalePlan::STANDARD.include?(plan['denominator'].to_i), "Wardrobe should fit one sheet at a standard scale: #{plan['denominator']}")
placed = plan['sheets'].first
assert(placed.length == 7 && placed.map { |entry| entry['scale'] }.uniq == [plan['denominator']], 'All views must share the scale')
placed.each do |entry|
  assert(entry['x'] >= 15 - 1e-6 && entry['y'] >= 15 - 1e-6 && entry['x'] + entry['w'] <= 15 + area_w + 1e-6 && entry['y'] + entry['h'] <= 15 + area_h + 1e-6, "#{entry['name']} sticks out of the printable area")
end
placed.combination(2).each { |a, b| assert(!overlap?(a, b), "#{a['name']} overlaps #{b['name']}") }
# The chosen scale is the smallest standard scale that gives one page.
smaller = s::ScalePlan::STANDARD.select { |d| d < plan['denominator'] }.last
if smaller
  tighter = layout.plan(wardrobe, base.merge('scale_mode' => 'fixed', 'scale_denominator' => smaller.to_f))
  assert(tighter['sheets'].length > 1 || tighter['warnings'].any?, "A larger scale (1:#{smaller}) would also have fit one sheet")
end

# --- Size on paper = (extent + 2 * dimension room) / scale.
single = layout.plan([item(1, 1000, 800)], base.merge('scale_mode' => 'fixed', 'scale_denominator' => 10.0))
entry = single['sheets'].first.first
assert(near(entry['w'], (1000 + 900) / 10.0) && near(entry['h'], (800 + 900) / 10.0), "Viewport size wrong: #{entry['w']} x #{entry['h']}")

# --- Too many for one page at a fixed scale: more pages, same scale, nothing lost.
many = (1..14).map { |i| item(i, 1000, 800) }
multi = layout.plan(many, base.merge('scale_mode' => 'fixed', 'scale_denominator' => 10.0))
assert(multi['sheets'].length > 1 && multi['sheets'].flatten.length == 14, 'Overflow must go to extra pages without dropping scenes')
assert(multi['warnings'].any? { |warning| warning.include?('trang') }, 'Extra pages must be reported')
assert(multi['sheets'].each_with_index.all? { |sheet, index| sheet.all? { |entry| entry['sheet'] == index + 1 } }, 'Sheet numbers wrong')
multi['sheets'].each { |sheet| sheet.combination(2).each { |a, b| assert(!overlap?(a, b), 'Overlap on a multi-page layout') } }

# --- A title-block band is kept free.
reserved = layout.plan(wardrobe, base.merge('scale_mode' => 'auto', 'reserve_bottom_mm' => 60.0))
reserved['sheets'].flatten.each { |entry| assert(entry['y'] + entry['h'] <= 15 + area_h - 60 + 1e-6, "#{entry['name']} enters the title block band") }
rejects('band too tall') { layout.plan(wardrobe, base.merge('reserve_bottom_mm' => 400.0)) }

# --- A per-item scale is kept; the others share the computed one.
mixed = layout.plan([item(1, 1000, 800, 'scale' => 5.0), item(2, 600, 800)], base.merge('scale_mode' => 'auto'))
by_name = mixed['sheets'].flatten.each_with_object({}) { |entry, hash| hash[entry['name']] = entry }
assert(by_name['S1']['scale'] == 5.0 && near(by_name['S1']['w'], 1900 / 5.0), 'Per-scene scale ignored')
assert(by_name['S2']['scale'] == mixed['denominator'], 'Other scenes must use the shared scale')

# --- An object that fits no standard scale is placed anyway, with a warning.
huge = layout.plan([item(1, 200_000, 800)], base.merge('scale_mode' => 'auto'))
assert(huge['sheets'].flatten.length == 1 && huge['warnings'].any? { |warning| warning.include?('không vừa') }, 'Oversize must warn')

# --- One view per sheet: every view gets its own page and its own smallest standard scale that fits.
solo_items = [item(1, 1000, 800), item(2, 3000, 1500), item(3, 600, 400)]
solo = layout.plan(solo_items, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true))
assert(solo['sheets'].length == 3 && solo['sheets'].all? { |sheet| sheet.length == 1 }, 'One view per sheet expected')
assert(solo['sheets'].flatten.map { |entry| entry['name'] } == %w[S1 S2 S3], 'View order must be kept')
solo['sheets'].each_with_index do |sheet, index|
  entry = sheet.first
  assert(entry['sheet'] == index + 1, 'Sheet numbers wrong in one-per-sheet mode')
  assert(near(entry['x'], 15.0) && near(entry['y'], 15.0), "#{entry['name']} must sit at the margin corner")
  assert(entry['w'] <= area_w + 1e-6 && entry['h'] <= area_h + 1e-6, "#{entry['name']} sticks out of the printable area")
end
solo['sheets'].flatten.zip(solo_items).each do |entry, source|
  smallest = s::ScalePlan::STANDARD.find do |d|
    w, h = layout.size(source, d, s::SheetLayout::DIM_PAD_MODEL_MM)
    w <= area_w + 1e-6 && h <= area_h + 1e-6
  end
  assert(entry['scale'] == smallest.to_f, "#{entry['name']}: scale #{entry['scale']} is not the smallest that fits (#{smallest})")
end
assert(solo['sheets'].flatten.map { |entry| entry['scale'] }.uniq.length > 1, 'Different sizes must get different scales')
assert(solo['denominator'] == solo['sheets'].first.first['scale'], 'denominator must be the first page scale')
assert(solo['warnings'].empty?, "No warning expected: #{solo['warnings']}")
assert(solo['area'] == [15.0, 15.0, area_w, area_h] && solo['reserve_bottom_mm'] == 0.0, 'Plan keys must keep their shape')

# Seven or more views still give seven or more pages (never merged).
seven = layout.plan((1..7).map { |i| item(i, 600, 400) }, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true))
assert(seven['sheets'].length == 7 && seven['sheets'].all? { |sheet| sheet.length == 1 }, 'Seven views must give seven pages')

# The title-block band is still kept free.
solo_reserved = layout.plan(solo_items, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true, 'reserve_bottom_mm' => 60.0))
solo_reserved['sheets'].flatten.each { |entry| assert(entry['y'] + entry['h'] <= 15 + area_h - 60 + 1e-6, "#{entry['name']} enters the title block band") }

# A per-scene scale is kept.
solo_own = layout.plan([item(1, 1000, 800, 'scale' => 5.0), item(2, 600, 400)], base.merge('scale_mode' => 'auto', 'one_per_sheet' => true))
assert(solo_own['sheets'][0][0]['scale'] == 5.0, 'Per-scene scale ignored in one-per-sheet mode')

# Fixed scale: same denominator everywhere, a view that does not fit is warned about, never rescaled.
solo_fixed = layout.plan([item(1, 1000, 800), item(2, 30_000, 800)], base.merge('scale_mode' => 'fixed', 'scale_denominator' => 10.0, 'one_per_sheet' => true))
assert(solo_fixed['sheets'].length == 2 && solo_fixed['sheets'].flatten.all? { |entry| entry['scale'] == 10.0 }, 'Fixed scale must be kept')
assert(solo_fixed['warnings'].length == 1 && solo_fixed['warnings'][0].include?('S2') && solo_fixed['warnings'][0].include?('không vừa'), 'Misfit must warn once')

# A view that fits no standard scale gets the largest denominator and a warning.
solo_huge = layout.plan([item(1, 200_000, 800)], base.merge('scale_mode' => 'auto', 'one_per_sheet' => true))
assert(solo_huge['sheets'][0][0]['scale'] == s::ScalePlan::STANDARD.last.to_f && solo_huge['warnings'].any? { |warning| warning.include?('không vừa') }, 'Oversize must warn')

# More views than pages allowed: a clear error.
rejects('more than MAX_SHEETS views') { layout.plan((1..21).map { |i| item(i, 600, 400) }, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true)) }
assert((layout.plan((1..20).map { |i| item(i, 600, 400) }, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true))['sheets'].length == 20), 'Exactly MAX_SHEETS views must be accepted')

# Off (or absent) keeps the old packing.
off = layout.plan(wardrobe, base.merge('scale_mode' => 'auto', 'one_per_sheet' => false))
assert(off['sheets'].length == 1 && off == layout.plan(wardrobe, base.merge('scale_mode' => 'auto')), 'Turning the option off must not change the old layout')

# --- Overall dimensions: width and height of the object, centred in its viewport, measured on paper.
dim_entry = { 'name' => 'S1', 'role' => 'VIEW', 'label' => 'FRONT', 'scale' => 20.0, 'x' => 15.0, 'y' => 15.0, 'w' => (2000 + 900) / 20.0, 'h' => (1000 + 900) / 20.0, 'extent_mm' => [2000.0, 1000.0] }
dims = layout.dimensions(dim_entry)
assert(dims && dims['width']['length_mm'] == 2000.0 && dims['height']['length_mm'] == 1000.0, "Dimension values must be the object size: #{dims}")
assert(near(dims['width']['from'][0], 15 + 450 / 20.0) && near(dims['width']['to'][0], 15 + 450 / 20.0 + 100.0), 'Width dimension must span the object, centred in the viewport')
assert(near(dims['width']['from'][1], 15 + 450 / 20.0 + 50.0) && dims['width']['from'][1] == dims['width']['to'][1], 'Width dimension must run along the bottom edge')
assert(near(dims['height']['from'][0], 15 + 450 / 20.0) && dims['height']['from'][0] == dims['height']['to'][0], 'Height dimension must run along the left edge')
assert(near((dims['height']['from'][1] - dims['height']['to'][1]).abs, 50.0), 'Height dimension must span the object height')
assert(dims['width']['outward'] == [0.0, 1.0] && dims['height']['outward'] == [-1.0, 0.0], 'Dimensions must be offered outside the object (below and to the left)')
assert(dims['width']['offset'] >= 3.0 && dims['width']['offset'] <= 10.0, "Offset must stay between 3 and 10 mm: #{dims['width']['offset']}")
assert(layout.dimensions(dim_entry.merge('label' => 'ISO')).nil?, 'ISO views must not get dimensions (projected size is not a real size)')
assert(layout.dimensions(dim_entry.merge('extent_mm' => nil)).nil?, 'No size, no dimensions')
assert(layout.dimensions(dim_entry.merge('scale' => 0.0)).nil?, 'Bad scale, no dimensions')
assert(layout.dimensions(dim_entry.merge('label' => 'iso')).nil?, 'ISO check must ignore case')

# --- Free space on every side (title block, symbols): added to the paper margin, nothing is placed inside it.
sides = { 'reserve_top_mm' => 30.0, 'reserve_bottom_mm' => 40.0, 'reserve_left_mm' => 20.0, 'reserve_right_mm' => 50.0 }
framed = layout.plan(wardrobe, base.merge('scale_mode' => 'auto').merge(sides))
assert(framed['area'] == [35.0, 45.0, area_w - 70.0, area_h - 70.0], "Area must shrink on every side: #{framed['area']}")
assert(sides.all? { |key, value| framed[key] == value } && framed['margin_mm'] == 15.0, 'Plan must report the free space and margin')
framed['sheets'].flatten.each do |entry|
  assert(entry['x'] >= 35 - 1e-6 && entry['y'] >= 45 - 1e-6, "#{entry['name']} enters the top or left free space")
  assert(entry['x'] + entry['w'] <= 35 + area_w - 70 + 1e-6 && entry['y'] + entry['h'] <= 45 + area_h - 70 + 1e-6, "#{entry['name']} enters the right or bottom free space")
end
framed_solo = layout.plan(solo_items, base.merge('scale_mode' => 'auto', 'one_per_sheet' => true).merge(sides))
framed_solo['sheets'].flatten.each do |entry|
  assert(near(entry['x'], 35.0) && near(entry['y'], 45.0), 'One-per-sheet must start at the free-space corner')
  assert(entry['x'] + entry['w'] <= 35 + area_w - 70 + 1e-6 && entry['y'] + entry['h'] <= 45 + area_h - 70 + 1e-6, "#{entry['name']} sticks out of the framed area")
end
tight = layout.plan([item(1, 1000, 800)], base.merge('scale_mode' => 'auto').merge(sides))
roomy = layout.plan([item(1, 1000, 800)], base.merge('scale_mode' => 'auto'))
assert(tight['denominator'] >= roomy['denominator'], 'Less room cannot give a larger scale')
none = layout.plan(wardrobe, base.merge('scale_mode' => 'auto'))
assert(none['area'] == [15.0, 15.0, area_w, area_h] && %w[reserve_top_mm reserve_left_mm reserve_right_mm].all? { |key| none[key] == 0.0 }, 'No free space must keep the old area')
rejects('left+right too wide') { layout.plan(wardrobe, base.merge('reserve_left_mm' => 200.0, 'reserve_right_mm' => 200.0)) }
rejects('top+bottom too tall') { layout.plan(wardrobe, base.merge('reserve_top_mm' => 150.0, 'reserve_bottom_mm' => 150.0)) }
rejects('negative free space') { layout.plan(wardrobe, base.merge('reserve_left_mm' => -5.0)) }
rejects('negative free space in one-per-sheet') { layout.plan(wardrobe, base.merge('reserve_top_mm' => -5.0, 'one_per_sheet' => true)) }

# --- Inputs are checked.
rejects('no scenes') { layout.plan([], base) }
rejects('fixed without denominator') { layout.plan(wardrobe, base.merge('scale_mode' => 'fixed', 'scale_denominator' => 0.0)) }

# --- A2/A1 paper exists for large workshop drawings.
a1 = s.options('paper' => 'A1_L', 'scale_mode' => 'auto')
assert(s::ScalePlan.drawing_area(a1) == [811.0, 564.0], 'A1 landscape printable area wrong')

# --- Reading sizes from real scenes created by a set.
m = Sketchup::Model.new; Sketchup.active_model = m
m.selection.add(product(m, 1000.0 / 25.4, 600.0 / 25.4, 800.0 / 25.4, 'Tủ'))
result = s::SectionSet.apply(m, 'views' => %w[FRONT TOP ISO], 'sections' => [{ 'name' => 'A-A', 'axis' => 'Y', 'percent' => 50 }], 'options' => { 'paper' => 'A3_L' })
items = layout.items(m, result[:ids])
assert(items.length == 4 && items.map { |entry| entry['label'] } == %w[FRONT TOP ISO A-A], "Scene items wrong: #{items.map { |e| e['label'] }}")
assert(items.map { |entry| entry['role'] } == %w[VIEW VIEW VIEW SECTION], 'Scene roles wrong')
assert((items[0]['extent_mm'][0] - 1000).abs < 0.2 && (items[1]['extent_mm'][1] - 600).abs < 0.2, 'Scene sizes must be the object size in the view plane')
real = layout.plan(items, s.options('paper' => 'A3_L', 'scale_mode' => 'auto'))
assert(real['sheets'].flatten.length == 4, 'Real scenes must all be placed')
foreign = m.pages.add('Foreign scene')
rejects('scene without a recorded size') { layout.items(m, [foreign.persistent_id.to_s]) }
rejects('no ids') { layout.items(m, []) }
# --- A plan edited in the dialog is checked and rebuilt from the model.
module VGD::Scenes; module SheetBuilder; end; end unless defined?(VGD::Scenes::SheetBuilder)
unless VGD::Scenes::SheetBuilder.const_defined?(:PAPER_MM)
  VGD::Scenes::SheetBuilder.const_set(:PAPER_MM, { 'A3_L' => [420.0, 297.0] })
end
good = real.merge('sheets' => real['sheets'].map { |sheet| sheet.map { |entry| entry.merge('name' => 'forged') } })
clean = layout.sanitize(m, good)
assert(clean['sheets'].flatten.map { |entry| entry['name'] } == items.map { |entry| entry['name'] }, 'Names must come from the model, not the dialog')
assert(clean['sheets'].flatten.all? { |entry| entry['x'].is_a?(Float) && entry['scale'] > 0 }, 'Numbers must be rebuilt as floats')
assert(clean['sheets'].flatten.all? { |entry| entry['extent_mm'].is_a?(Array) && entry['extent_mm'].length == 2 && entry['extent_mm'].all? { |v| v > 0 } }, 'Sanitized entries must carry the recorded size (read from the model, not the dialog)')
forged_extent = layout.sanitize(m, good.merge('sheets' => good['sheets'].map { |sheet| sheet.map { |entry| entry.merge('extent_mm' => [1.0, 1.0]) } }))
assert(forged_extent['sheets'].flatten.map { |entry| entry['extent_mm'] } == clean['sheets'].flatten.map { |entry| entry['extent_mm'] }, 'A forged size from the dialog must be ignored')
moved = good.merge('sheets' => [good['sheets'][0].each_with_index.map { |entry, i| i.zero? ? entry.merge('x' => 400.0) : entry }])
rejects('box outside the paper') { layout.sanitize(m, moved) }
rejects('missing scene') { layout.sanitize(m, good.merge('sheets' => [[good['sheets'][0][0].merge('id' => '999999')]])) }
rejects('bad scale') { layout.sanitize(m, good.merge('sheets' => [[good['sheets'][0][0].merge('scale' => 0)]])) }
rejects('nan position') { layout.sanitize(m, good.merge('sheets' => [[good['sheets'][0][0].merge('x' => 'abc')]])) }
rejects('duplicate scene') { layout.sanitize(m, good.merge('sheets' => [[good['sheets'][0][0], good['sheets'][0][0]]])) }
rejects('unknown paper') { layout.sanitize(m, good.merge('paper' => 'A0')) }
rejects('no sheets') { layout.sanitize(m, good.merge('sheets' => [])) }
rejects('not a plan') { layout.sanitize(m, 'x') }
puts 'PASS: sheet layout — shared standard scale, packing, extra pages, title-block band, per-scene scale, oversize warning, real scene sizes'
