# Layout Designer, pure rules (no SketchUp, no LayOut): margin presets, scale sets, auto-text values, free-space zones.
s = VGD::Scenes
doc = s::LayoutDoc

# --- Margin presets: ISO 5457 / TCVN 7285 (left 20 mm including the frame, 10 mm elsewhere) and a manual table.
iso = doc::MARGIN_PRESETS.fetch('iso')
assert(iso == { 'top' => 10.0, 'bottom' => 10.0, 'left' => 20.0, 'right' => 10.0 }, "ISO/TCVN preset wrong: #{iso}")
manual = doc.margins('top' => '12', 'bottom' => 8, 'left' => 25.5, 'right' => 0)
assert(manual == { 'top' => 12.0, 'bottom' => 8.0, 'left' => 25.5, 'right' => 0.0 }, "Manual margins wrong: #{manual}")
rejects('negative margin') { doc.margins('top' => -1, 'bottom' => 0, 'left' => 0, 'right' => 0) }
rejects('margin not a number') { doc.margins('top' => 'abc', 'bottom' => 0, 'left' => 0, 'right' => 0) }
rejects('margin too large') { doc.margins('top' => 301, 'bottom' => 0, 'left' => 0, 'right' => 0) }
rejects('missing side') { doc.margins('top' => 1, 'bottom' => 1, 'left' => 1) }
rejects('unknown preset') { doc.preset('bogus') }
assert(doc.preset('iso') == iso && !doc.preset('iso').equal?(iso), 'A preset must be a copy, so editing it cannot change the preset')

# --- Two scale sets, chosen by a button: the practical set of the plugin, and the ISO 5455 preferred set.
assert(doc.scales('practical') == s::ScalePlan::STANDARD, 'Practical set must be the plugin set')
assert(doc.scales('iso') == [1, 2, 5, 10, 20, 50, 100, 200], 'ISO set wrong')
assert(doc.scales('iso').all? { |d| doc.scales('practical').include?(d) }, 'ISO set must be inside the practical set')
rejects('unknown scale set') { doc.scales('bogus') }

# --- Sheet number "01/05": padded to at least two digits, wider when there are more sheets.
assert(doc.sheet_number(1, 5) == '01/05' && doc.sheet_number(3, 12) == '03/12' && doc.sheet_number(12, 12) == '12/12', 'Sheet number wrong')
assert(doc.sheet_number(7, 120) == '007/120', 'Sheet number must widen with the sheet count')
rejects('sheet zero') { doc.sheet_number(0, 5) }
rejects('sheet beyond count') { doc.sheet_number(6, 5) }
rejects('no sheets') { doc.sheet_number(1, 0) }
rejects('sheet not an integer') { doc.sheet_number(1.5, 5) }

# --- Auto text: project = SketchUp file name, sheet = number, page name = the model group's instance name.
auto = doc.auto_values('C:/Du an/TP-GD_HSDG_BIEN TAP.skp', 2, 5, 'Tủ bếp chữ L')
assert(auto == { 'project' => 'TP-GD_HSDG_BIEN TAP', 'sheet' => '02/05', 'page_name' => 'Tủ bếp chữ L', 'needs_save' => false }, "Auto values wrong: #{auto}")
assert(doc.auto_values('/Users/a/Nhà.skp', 1, 1, 'X')['project'] == 'Nhà', 'Unicode file name must be kept')
unsaved = doc.auto_values('', 1, 3, nil)
assert(unsaved['project'] == '' && unsaved['needs_save'] == true && unsaved['page_name'] == 'Trang 1', "Unsaved model must ask the user to save: #{unsaved}")
assert(doc.auto_values(nil, 1, 3, 'A')['needs_save'] == true, 'nil path means unsaved')
assert(doc::SAVE_REMINDER == 'Hãy lưu file SketchUp để lấy tên dự án.', 'Reminder text changed')
assert(doc.auto_values('a.skp', 1, 1, "Tu\tbep\n" + 'x' * 200)['page_name'].length <= 80, 'Page name must be cleaned and limited to 80 characters')
assert(!doc.auto_values('a.skp', 1, 1, "Tu\tbep\n")['page_name'].match?(/[\t\n]/), 'Control characters must be removed')

# --- Everything can be corrected by hand: a non-empty override wins, an empty one means "use the automatic value".
assert(doc.with_overrides(auto, 'project' => 'DU AN MOI')['project'] == 'DU AN MOI', 'Override must win')
assert(doc.with_overrides(auto, 'project' => '')['project'] == auto['project'], 'Empty override must fall back to the automatic value')
assert(doc.with_overrides(auto, 'bogus' => 'x') == auto, 'Unknown keys must be ignored')
assert(doc.with_overrides(auto, 'sheet' => 'Tờ A')['sheet'] == 'Tờ A', 'Sheet number can be overridden by hand')
rejects('override not a string') { doc.with_overrides(auto, 'project' => 5) }

# --- Free-space zones: rectangles the user drags or types in, content comes later; they must stay on the paper.
paper = [420.0, 297.0]
zone = doc.sanitize_zone({ 'name' => 'Khung tên', 'x' => '250', 'y' => 217, 'w' => 160, 'h' => 70 }, paper)
assert(zone == { 'name' => 'Khung tên', 'x' => 250.0, 'y' => 217.0, 'w' => 160.0, 'h' => 70.0 }, "Zone wrong: #{zone}")
assert(doc.sanitize_zone({ 'x' => 0, 'y' => 0, 'w' => 420, 'h' => 297 }, paper)['name'] == 'Vùng chừa', 'Default zone name')
assert(doc.sanitize_zone({ 'name' => 'a' * 100, 'x' => 0, 'y' => 0, 'w' => 10, 'h' => 10 }, paper)['name'].length == 40, 'Zone name limited to 40 characters')
rejects('zone outside the paper') { doc.sanitize_zone({ 'x' => 400, 'y' => 0, 'w' => 50, 'h' => 10 }, paper) }
rejects('zone with no width') { doc.sanitize_zone({ 'x' => 0, 'y' => 0, 'w' => 0, 'h' => 10 }, paper) }
rejects('zone with text size') { doc.sanitize_zone({ 'x' => 0, 'y' => 0, 'w' => 'abc', 'h' => 10 }, paper) }
rejects('zone that is not a hash') { doc.sanitize_zone('x', paper) }
rejects('zone below the minimum size') { doc.sanitize_zone({ 'x' => 0, 'y' => 0, 'w' => 4.9, 'h' => 50 }, paper) }
zones = doc.sanitize_zones([{ 'x' => 0, 'y' => 0, 'w' => 20, 'h' => 20 }, { 'x' => 30, 'y' => 0, 'w' => 20, 'h' => 20 }], paper)
assert(zones.length == 2, 'Two zones expected')
rejects('too many zones') { doc.sanitize_zones((1..21).map { |i| { 'x' => 0, 'y' => 0, 'w' => 20, 'h' => 20 } }, paper) }
assert(doc.sanitize_zones(nil, paper) == [] && doc.sanitize_zones([], paper) == [], 'No zones is fine')
rejects('zones not an array') { doc.sanitize_zones('x', paper) }

# --- A hand-placed view that overlaps a zone is allowed but reported (decision Y6): names of the views that overlap.
entries = [{ 'name' => 'A', 'x' => 15.0, 'y' => 15.0, 'w' => 100.0, 'h' => 100.0 }, { 'name' => 'B', 'x' => 260.0, 'y' => 230.0, 'w' => 50.0, 'h' => 40.0 },
           { 'name' => 'C', 'x' => 250.0 - 30.0, 'y' => 217.0 - 40.0, 'w' => 30.0, 'h' => 40.0 }]
assert(doc.overlapping(entries, [zone]) == ['B'], "Only B overlaps the title block zone; touching edges do not count: #{doc.overlapping(entries, [zone])}")
assert(doc.overlapping(entries, []) == [], 'No zones, no overlap')
# --- Margins as options of the existing sheet planner: no uniform paper margin, each side is its own free space.
opts = doc.plan_options(iso)
assert(opts == { 'paper_margin' => 0.0, 'reserve_top_mm' => 10.0, 'reserve_bottom_mm' => 10.0, 'reserve_left_mm' => 20.0, 'reserve_right_mm' => 10.0 }, "plan options wrong: #{opts}")
base_opts = s.options('paper' => 'A3_L').merge(opts)
framed = s::SheetLayout.plan([{ 'id' => '1', 'name' => 'A', 'role' => 'VIEW', 'label' => 'A', 'extent_mm' => [1000.0, 800.0] }], base_opts.merge('scale_mode' => 'auto'))
assert(framed['area'] == [20.0, 10.0, 390.0, 277.0], "ISO/TCVN printable area on A3 landscape must be 390 x 277 from (20, 10): #{framed['area']}")
puts 'PASS: layout designer rules — ISO/TCVN and manual margins, two scale sets, sheet number, auto text with save reminder and manual override, free-space zones, overlap report'
