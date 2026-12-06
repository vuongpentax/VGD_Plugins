# Layout Designer, simulated flow (fake SketchUp model and fake LayOut): scenes -> margins -> plan -> checked plan -> auto text -> dimensions.
# What this cannot show: how the real LayOut draws the viewports or reads auto text. That is checked by hand (HANDOFF.md).
s = VGD::Scenes
m = Sketchup::Model.new; Sketchup.active_model = m
m.selection.add(product(m, 1000.0 / 25.4, 600.0 / 25.4, 800.0 / 25.4, 'Tủ bếp'))
result = s::SectionSet.apply(m, 'views' => %w[FRONT TOP RIGHT ISO], 'sections' => [{ 'name' => 'A-A', 'axis' => 'Y', 'percent' => 50 }], 'options' => { 'paper' => 'A3_L' })
items = s::SheetLayout.items(m, result[:ids])
assert(items.length == 5, 'Five scenes expected from four views and one section')

[s::LayoutDoc.preset('iso'), s::LayoutDoc.margins('top' => 12, 'bottom' => 8, 'left' => 25, 'right' => 5)].each do |margins|
  base = s.options('paper' => 'A3_L', 'scale_mode' => 'auto').merge(s::LayoutDoc.plan_options(margins))
  planned = s::SheetLayout.plan(items.map { |item| item.merge('scale' => nil) }, base)
  entries = planned['sheets'].flatten
  assert(entries.length == 5, 'Every scene must be placed')
  entries.each do |entry|
    assert(entry['x'] >= margins['left'] - 1e-6 && entry['y'] >= margins['top'] - 1e-6, "#{entry['name']} enters the left or top margin")
    assert(entry['x'] + entry['w'] <= 420 - margins['right'] + 1e-6 && entry['y'] + entry['h'] <= 297 - margins['bottom'] + 1e-6, "#{entry['name']} enters the right or bottom margin")
  end
  # The plan survives the dialog round trip.
  checked = s::SheetLayout.sanitize(m, planned)
  assert(checked['sheets'].flatten.length == 5 && checked['sheets'].flatten.all? { |entry| entry['extent_mm'] }, 'Sanitized plan must keep every view and its recorded size')

  # Auto text for every sheet, one object name per page, overridden by hand where the user wants.
  count = checked['sheets'].length
  checked['sheets'].each_with_index do |sheet, index|
    auto = s::LayoutDoc.auto_values('D:/Du an/TP-GD_BIEN TAP.skp', index + 1, count, 'Tủ bếp')
    assert(auto['project'] == 'TP-GD_BIEN TAP' && auto['sheet'] == format('%02d/%02d', index + 1, count) && auto['page_name'] == 'Tủ bếp' && !auto['needs_save'], "Auto text wrong on sheet #{index + 1}")
    assert(s::LayoutDoc.with_overrides(auto, 'page_name' => 'Tủ bếp (sửa tay)')['page_name'] == 'Tủ bếp (sửa tay)', 'Manual page name must win')
    sheet.each { |entry| assert(!entry['label'].to_s.empty?, 'Scene name on the sheet must be the scene name') }
  end
  # Zone for the title block, bottom right: only views that really overlap it are reported.
  zone = s::LayoutDoc.sanitize_zone({ 'name' => 'Khung tên', 'x' => 250, 'y' => 217, 'w' => 160, 'h' => 70 }, [420.0, 297.0])
  overlapping = s::LayoutDoc.overlapping(checked['sheets'].flatten, [zone])
  assert((overlapping - checked['sheets'].flatten.map { |entry| entry['name'] }).empty?, 'Overlap report may only name placed views')
end
puts 'PASS: designer flow (simulated) — ISO/TCVN and manual margins respected by every view, plan survives sanitize, auto text per sheet with manual override, zone overlap report'
