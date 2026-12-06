# Layout dialog back end (fake SketchUp model): stored document, plan with margins/zones/scale set, auto text, request handling.
s = VGD::Scenes
doc = s::LayoutDoc

# --- The stored document is rebuilt from untrusted data.
d = doc.sanitize_doc({})
assert(d == doc.default_doc && d['margins'] == doc.preset('iso') && d['paper'] == 'A3_L', 'Empty document must give the default (ISO margins, A3 landscape)')
full = doc.sanitize_doc('paper' => 'A2_P', 'margins' => { 'top' => 5, 'bottom' => 6, 'left' => 7, 'right' => 8 }, 'scale_set' => 'iso', 'one_per_sheet' => true,
                        'zones' => [{ 'name' => 'Khung tên', 'x' => 10, 'y' => 20, 'w' => 100, 'h' => 50 }], 'ids' => %w[1 2 2], 'project' => '  Nhà A ', 'page_names' => ['Tủ', ''],
                        'name' => 'Bộ 1', 'pdf' => false, 'dims' => true, 'render' => 'raster', 'junk' => 'x')
assert(full['paper'] == 'A2_P' && full['margins']['left'] == 7.0 && full['scale_set'] == 'iso' && full['one_per_sheet'] && full['ids'] == %w[1 2] && full['project'] == 'Nhà A', 'Document fields wrong')
assert(!full.key?('junk') && full['pdf'] == false && full['dims'] && full['render'] == 'raster' && full['zones'].length == 1, 'Unknown keys must be dropped and options kept')
rejects('bad paper') { doc.sanitize_doc('paper' => 'A0') }
rejects('bad render') { doc.sanitize_doc('render' => 'png') }
rejects('bad scale set') { doc.sanitize_doc('scale_set' => 'x') }
rejects('zone off the paper') { doc.sanitize_doc('paper' => 'A4_L', 'zones' => [{ 'x' => 250, 'y' => 0, 'w' => 100, 'h' => 50 }]) }
rejects('ids not a list') { doc.sanitize_doc('ids' => '1') }
rejects('document not a hash') { doc.sanitize_doc([]) }
rejects('too many page names') { doc.sanitize_doc('page_names' => Array.new(21, 'a')) }

# --- Scenes of a cabinet, then save, load and plan.
m = Sketchup::Model.new; Sketchup.active_model = m
m.selection.add(product(m, 1000.0 / 25.4, 600.0 / 25.4, 800.0 / 25.4, 'Tủ bếp'))
result = s::SectionSet.apply(m, 'views' => %w[FRONT TOP], 'sections' => [], 'options' => { 'paper' => 'A3_L' })
ids = result[:ids]
assert(s::Designer.load(m) == doc.default_doc, 'A model without a stored layout must give the default one')
saved = s::Designer.save(m, doc.default_doc.merge('ids' => ids, 'project' => 'Nhà A'))
assert(saved[:success] && m.commits >= 1 && s::Designer.load(m)['ids'] == ids && s::Designer.load(m)['project'] == 'Nhà A', 'Saved layout must come back')
before = m.get_attribute(s::DICT, 'layout_doc')
rejects('bad save leaves the stored layout alone') { s::Designer.save(m, 'paper' => 'A0') }
assert(m.get_attribute(s::DICT, 'layout_doc') == before, 'A refused save must not change the stored layout')
m.set_attribute(s::DICT, 'layout_doc', '{not json')
assert(s::Designer.load(m) == doc.default_doc, 'A damaged stored layout must give the default one')
state = s::Designer.state(m)
assert(state[:scenes].length == 2 && state[:needs_save] && state[:papers]['A3_L'] == [420.0, 297.0] && state[:presets]['iso']['left'] == 20.0, 'State wrong')

plan_doc = doc.default_doc.merge('ids' => ids, 'zones' => [{ 'name' => 'Khung tên', 'x' => 200, 'y' => 200, 'w' => 215, 'h' => 90 }], 'page_names' => ['Trang chính'])
answer = s::Designer.plan(m, plan_doc)
plan = answer[:plan]
entries = plan['sheets'].flatten
assert(answer[:success] && entries.length == 2, 'Both scenes must be placed')
assert(entries.all? { |e| e['x'] >= 20 - 1e-6 && e['y'] >= 10 - 1e-6 && e['x'] + e['w'] <= 410 + 1e-6 && e['y'] + e['h'] <= 287 + 1e-6 }, 'ISO margins must be respected')
assert(plan['texts'].length == plan['sheets'].length && plan['texts'][0]['page_name'] == 'Trang chính' && plan['texts'][0]['sheet'] =~ %r{\A01/0?\d}, 'Auto text per sheet wrong')
assert(plan['texts'][0]['needs_save'] && plan['typed_names'] == ['Trang chính'], 'Unsaved model must be flagged')
iso = s::Designer.plan(m, plan_doc.merge('scale_set' => 'iso', 'one_per_sheet' => true))[:plan]
assert(iso['sheets'].length == 2 && iso['sheets'].flatten.all? { |e| [1, 2, 5, 10, 20, 50, 100, 200].include?(e['scale'].to_i) }, 'ISO scale set must be used')
rejects('no scene chosen') { s::Designer.plan(m, doc.default_doc) }
rejects('margins too large for the paper') { s::Designer.plan(m, plan_doc.merge('margins' => { 'top' => 150, 'bottom' => 150, 'left' => 0, 'right' => 0 })) }

# --- Save keeps the pages as they are on screen (hand edits included) and gives them back when the dialog opens again.
edited = JSON.parse(JSON.generate(plan))
edited['sheets'][0][0]['x'] = 30.0
edited['sheets'] << []
s::Designer.save(m, plan_doc, edited)
back = s::Designer.state(m)
assert(back[:plan] && back[:plan]['sheets'].length == plan['sheets'].length + 1 && back[:plan]['sheets'][0][0]['x'] == 30.0 && back[:plan_warning].nil?, 'Saved pages must come back with hand edits and blank pages')
assert(back[:plan]['texts'].length == back[:plan]['sheets'].length && back[:plan]['pad_model_mm'] == plan['pad_model_mm'], 'Saved pages get their auto text and padding back')
kept = m.get_attribute(s::DICT, 'layout_plan')
off = JSON.parse(JSON.generate(edited)); off['sheets'][0][0]['x'] = 5000
rejects('pages off the paper are not saved') { s::Designer.save(m, plan_doc, off) }
assert(m.get_attribute(s::DICT, 'layout_plan') == kept, 'A refused save must keep the saved pages')
m.set_attribute(s::DICT, 'layout_plan', JSON.generate(edited.merge('sheets' => [[edited['sheets'][0][0].merge('id' => '999999')]])))
gone = s::Designer.state(m)
assert(gone[:plan].nil? && gone[:plan_warning].to_s.include?('dàn tự động lại'), 'Pages naming a deleted scene must ask for a new auto layout')
s::Designer.save(m, plan_doc)
assert(s::Designer.state(m)[:plan].nil? && s::Designer.state(m)[:plan_warning].nil?, 'Saving without pages clears them')
via = s::Designer.handle(JSON.generate('action' => 'save', 'model' => m.object_id.to_s, 'doc' => plan_doc, 'plan' => edited))
assert(via[:success] && s::Designer.state(m)[:plan]['sheets'].length == edited['sheets'].length, 'The save request carries the pages')

# --- Captions, notes and page names travel with the saved pages and come back checked.
assert(entries.map { |e| e['caption'] }.sort == ['Mặt bằng', 'Mặt đứng trước'] && entries.all? { |e| e['show_scale'] == true } && plan['items'] == Array.new(plan['sheets'].length) { [] }, "A new plan gives default captions and no notes: #{entries.map { |e| e['caption'] }}")
noted = JSON.parse(JSON.generate(plan))
noted['sheets'][0][0]['caption'] = 'Mặt bằng tầng 1'
noted['sheets'][0][0]['show_scale'] = false
noted['items'][0] = [{ 'id' => 'n1', 'type' => 'text', 'x' => 30, 'y' => 30, 'text' => 'Tờ <PageNumber>', 'size' => 12 },
                     { 'id' => 'n2', 'type' => 'dim', 'x1' => 30, 'y1' => 40, 'x2' => 130, 'y2' => 40, 'offset' => -10, 'scale' => 20 }]
noted['page_names'] = ['Tầng 1']
s::Designer.save(m, plan_doc, noted)
kept_plan = s::Designer.state(m)[:plan]
assert(kept_plan['sheets'][0][0]['caption'] == 'Mặt bằng tầng 1' && kept_plan['sheets'][0][0]['show_scale'] == false && kept_plan['items'][0].length == 2, 'Saved captions and notes must come back')
assert(kept_plan['items'][0][1]['offset'] == -10.0 && kept_plan['page_names'] == ['Tầng 1'] + [''] * (kept_plan['sheets'].length - 1), 'Saved dimension and page names')
bad_note = JSON.parse(JSON.generate(noted)); bad_note['items'][0][0]['x'] = 9999
rejects('a note off the paper is not saved') { s::Designer.save(m, plan_doc, bad_note) }
bad_note = JSON.parse(JSON.generate(noted)); bad_note['items'][0][0]['text'] = ''
rejects('an empty note is not saved') { s::Designer.save(m, plan_doc, bad_note) }
old_plan = JSON.parse(JSON.generate(plan)); old_plan['sheets'].each { |sheet| sheet.each { |e| e.delete('caption'); e.delete('show_scale') } }; old_plan.delete('items')
s::Designer.save(m, plan_doc, old_plan)
back = s::Designer.state(m)[:plan]
assert(back['sheets'].flatten.all? { |e| e['caption'].nil? } && back['items'].flatten.empty?, 'A plan without captions or notes (older version) still opens')
s::Designer.save(m, plan_doc)

# --- Requests from the dialog: wrong model and unknown action answer with a message, never raise.
bad = s::Designer.handle(JSON.generate('action' => 'plan', 'model' => 'other', 'doc' => plan_doc))
assert(bad[:success] == false && bad[:message].include?('Model đã đổi'), 'A request for another model must be refused')
bad = s::Designer.handle(JSON.generate('action' => 'fly', 'model' => m.object_id.to_s))
assert(bad[:success] == false, 'Unknown action must be refused')
ok = s::Designer.handle(JSON.generate('action' => 'plan', 'model' => m.object_id.to_s, 'doc' => plan_doc))
assert(ok[:success] && ok[:plan]['sheets'].flatten.length == 2, 'A valid plan request must succeed')
assert(s::Designer.handle('not json')[:success] == false, 'Bad JSON must be refused')
item = s::Designer.handle(JSON.generate('action' => 'item', 'model' => m.object_id.to_s, 'id' => ids[1]))
assert(item[:success] && item[:item]['id'] == ids[1] && item[:item]['extent_mm'].length == 2 && item[:item]['label'], 'The item request gives one scene for a view frame')
assert(s::Designer.handle(JSON.generate('action' => 'item', 'model' => m.object_id.to_s, 'id' => '999999'))[:success] == false, 'A missing scene must be refused')
puts 'PASS: designer dialog back end — stored document rebuilt and kept on refusal, plan with ISO/manual margins, scale set, zones, auto text, saved pages with hand edits, scene item for a frame, captions and notes saved, request checks'
