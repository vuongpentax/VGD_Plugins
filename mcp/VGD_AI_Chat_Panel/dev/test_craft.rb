# encoding: UTF-8
# App Craft trong bong bóng chung, phần không cần mở app: thư mục được phép, công cụ khai cho bot, lệnh cấm.
#   ruby mcp/VGD_AI_Chat_Panel/dev/test_craft.rb      Với app thật thì xem test_chung.py (VGD_TEST_CRAFT)
require 'tmpdir'
require 'fileutils'
HOME_DIR = File.realpath(Dir.mktmpdir).tr('\\', '/')
ENV['LOCALAPPDATA'] = File.join(HOME_DIR, 'AppData/Local')
ENV['APPDATA'] = File.join(HOME_DIR, 'AppData/Roaming')
ENV['USERPROFILE'] = HOME_DIR
FileUtils.mkdir_p([ENV['LOCALAPPDATA'], ENV['APPDATA']])
WINDOWS = RUBY_PLATFORM.match?(/mingw|mswin/)
APP = File.expand_path('../app', __dir__)
CHAT = File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat', __dir__)
require File.join(APP, 'ui.rb')
unless WINDOWS
  require File.join(CHAT, 'win_process.rb')
  require File.join(__dir__, 'win_process_linux.rb')
end
File.read(File.join(CHAT, 'main.rb'), encoding: 'UTF-8')[/CODE_FILES = %w\[([^\]]+)\]/, 1].split.each { |name| require File.join(CHAT, "#{name}.rb") }
%w[page craft craft_kits office design apps].each { |name| require File.join(APP, "#{name}.rb") }
C = VGD::AiChat::Craft
STORE = VGD::AiChat::Store

$bad = 0
def check(name, ok, detail = nil)
  puts "#{ok ? 'OK  ' : 'HỎNG'} #{name}#{" #{detail.inspect}" unless ok}"
  $bad += 1 unless ok
end

def refused
  yield
  nil
rescue C::No => e
  e.message
end

room = File.join(HOME_DIR, 'Hồ sơ')
beside = File.join(HOME_DIR, 'Hồ sơ khác')
FileUtils.mkdir_p([room, beside, File.join(room, 'Có file')])
File.write(File.join(room, 'a.csv'), '1')
File.write(File.join(room, 'Có file/x.txt'), '1')
File.write(File.join(beside, 'b.csv'), '1')

wrong = ['', File.join(HOME_DIR, 'không có'), HOME_DIR, File.dirname(HOME_DIR), '/', ENV['LOCALAPPDATA'], File.dirname(ENV['APPDATA'])]
wrong << ENV['SystemRoot'].tr('\\', '/') << 'C:/' if WINDOWS
check 'không nhận cả ổ đĩa, thư mục người dùng, thư mục của Windows và phần mềm', wrong.all? { |dir| C.wrong_folder(dir) }, wrong.map { |dir| [dir, C.wrong_folder(dir)] }
check 'thư mục hồ sơ thì nhận', C.wrong_folder(room).nil?, C.wrong_folder(room)
odd = File.join(HOME_DIR, 'a%TEMP%b')
Dir.mkdir(odd)
check 'tên có %biến% thì không nhận', C.wrong_folder(odd).to_s.include?('%')

STORE.save_setting(C::FOLDER_SETTING, room)
check 'tên trơn, đường dẫn đủ, dấu \\ đều hiểu', C.inside('a.csv') == "#{room}/a.csv" && C.inside("#{room}/con/b.xlsx".tr('/', '\\')) == "#{room}/con/b.xlsx" && C.inside('con/../a.csv') == "#{room}/a.csv"
out = ['../Hồ sơ khác/b.csv', "#{beside}/b.csv", '..', '/etc/passwd', "#{room}/../../x.csv"]
check 'ra ngoài thư mục là từ chối, thư mục tên na ná cũng vậy', out.all? { |path| refused { C.inside(path) }.to_s.include?('nằm ngoài') }, out.map { |path| refused { C.inside(path) } }
check 'tên lạ của Windows thì từ chối', ['a.csv:an', 'a.csv.', 'con ./a.csv', "a\0.csv", 'a*.csv', 'a|b.csv', '\\\\?\\C:\\a.csv', ''].all? { |path| refused { C.inside(path) } }
unless WINDOWS
  File.symlink(File.join(beside, 'b.csv'), File.join(room, 'lien_ket.csv'))
  File.symlink(beside, File.join(room, 'duong_tat'))
  File.symlink(File.join(beside, 'chua_co.csv'), File.join(room, 'treo.csv'))
  check 'lối tắt dẫn ra ngoài thì từ chối, kể cả khi file chưa có', %w[lien_ket.csv duong_tat/b.csv duong_tat/moi.csv treo.csv].all? { |path| refused { C.inside(path) } }
end
check 'mở file không có thì kể tên file đang có', refused { C.reading('khong.csv', %w[.csv]) }.to_s.include?('a.csv')
check 'xuất nhiều file thì cần thư mục mới', refused { C.new_folder('Có file') }.to_s.include?('đã có file') && C.new_folder('Mới') == "#{room}/Mới"

grid, pdf = C::Grid.new, C::Pdf.new
all = grid.offered + pdf.offered
names = all.map { |tool| tool['name'] }
check 'tên công cụ có đầu grid_, pdf_, không trùng', names.uniq == names && names.all? { |name| name =~ /\A(grid|pdf)_\w+\z/ }
def plain?(schema)
  schema['type'].is_a?(String) && !(schema['type'] == 'object' && schema['properties'].to_h.empty?) && schema.fetch('properties', {}).values.all? { |one| plain?(one) } && (schema['type'] != 'array' || plain?(schema['items']))
end
check 'tham số khai đơn giản để cả ba hãng nhận', all.all? { |tool| plain?(tool['inputSchema']) && (tool['inputSchema']['required'] - tool['inputSchema']['properties'].keys).empty? }
size = JSON.generate(all).size
check 'bật cả hai app thì danh sách công cụ vẫn gọn', size < 13_000, size

run = ->(id, params = '{}') { refused { grid.job('grid_command', 'lenh' => id, 'tham_so' => params) } }
check 'lệnh ngoài danh sách của GridCraft thì từ chối', %w[file.open file.save file.exportPdf file.print link.open macro.run macro.save automate.runScript python.set control.press insert.button review.protectSheet view.macros home.addIns x].all? { |id| run[id] }
check 'lệnh thường thì chạy', %w[data.sort home.mergeCells sheet.rename view.freezePanes pivot.addField].none? { |id| run[id] }
check 'nhét đường dẫn vào lệnh khác thì từ chối', run['home.bold', '{"path":"a.csv"}'] && run['insert.picture', '{"path":"../Hồ sơ khác/b.png"}'] && run['data.fromTextCsv', '{"base64":"x"}'] && !run['data.fromTextCsv', '{"path":"a.csv"}']
check 'tham số không phải JSON thì nói rõ', run['data.sort', '{range'].to_s.include?('JSON')

go = ->(name, params = {}) { refused { pdf.job('pdf_run', 'ten' => name, 'tham_so' => JSON.generate(params)) } }
check 'PdfCraft: ký, mật khẩu, in, script, lệnh gộp đều không cho', %w[sign_document sign_id_create sign_trust doc_protect doc_unprotect doc_print js_run link_open link_run_javascript action_run command_run command_batch tool_call doc_batch form_set_script].all? { |name| go[name] }
check 'việc ghi file phải có đường dẫn trong thư mục', go['doc_reduce'] && go['doc_reduce', { 'path' => '../a.pdf' }] && go['doc_reduce', { 'path' => 'a.exe' }] && !go['doc_reduce', { 'path' => 'nhe.pdf' }]
check 'việc ghi file thì khai đúng file để xét phép', pdf.job('pdf_run', 'ten' => 'doc_reduce', 'tham_so' => '{"doc":1,"path":"nhe.pdf"}').writes == ["#{room}/nhe.pdf"]
check 'bookmark dùng path làm vị trí thì được', !go['bookmark_delete', { 'doc' => 1, 'path' => [1] }]
check 'việc chỉ xem thì không tính là sửa', !pdf.job('pdf_run', 'ten' => 'page_images', 'tham_so' => '{"doc":1,"page":1}').edit && pdf.job('pdf_run', 'ten' => 'page_delete', 'tham_so' => '{"doc":1,"pages":[1]}').edit

# Tám app đi chung sáu công cụ craft_*
kits = C::KITS.map(&:new)
of = kits.map { |app| [app.id, app] }.to_h
shared = C::Kit.shared(kits)
size = JSON.generate(shared).size
check 'bật thêm cả tám app thì chỉ thêm sáu công cụ gọn', shared.size == 6 && size < 4_500, size
check 'tham số của sáu công cụ cũng khai đơn giản', shared.all? { |tool| tool['name'].start_with?('craft_') && plain?(tool['inputSchema']) }
check 'app nào cũng có tên hiện cho người dùng và câu hỏi phép', kits.all? { |app| VGD::AiChat::Links::NAMES[app.id] == app.label && VGD::AiChat::Risk::LINKED[app.id].to_s.include?(app.label) && !app.about.empty? }

go = ->(id, name, params = {}) { refused { of[id].job('craft_run', 'cac_lenh' => [{ 'lenh' => name, 'tham_so' => JSON.generate(params) }]) } }
closed = { 'cadcraft' => %w[lisp appload script open saveas wblock plot publish setvar options refclose blocklibimport aliasedit recover], 'deckcraft' => %w[file.open file.saveAs file.export font.add commands.list window.next review.addToDictionary],
           'filmcraft' => %w[file.open file.exportMedia file.exportFrame project.ingestSettings media.search media.makeOffline media.autoRelink transcript.downloadModel tts.create prefs.set script.create shortcuts.import mediaBrowser.list audio.voiceover.start graphics.template.install],
           'lightcraft' => %w[photo.rename photo.trashFiles photo.deletePermanently photo.delete photo.moveToFolder photo.convertToDng photo.saveMetadataToFile library.import library.removeFolder library.emptyRecentlyDeleted app.export merge.hdr segment.model.download denoise.models.install map.setEsriKey],
           'photocraft' => %w[actions.play plugin.run prefs.set file.close layer.exportAs layer.quickExportAsPng brush.presets.importAbr swatches.export edit.preferences.general],
           'soundcraft' => %w[transport.record session.save setup.hardware app.quit track.load_preset mix.record_arm engine.vst3_plugins file.bounce_mix],
           'vectorcraft' => %w[script.run plugin.install ui.runScript file.save document.export text.addFontFiles conceptVector.generate cut.export action.batch command.batch swatch.saveLibrary color.loadProfile clipboard.importCad help.website addon.document.exportAllOpen],
           'wordcraft' => %w[developer.control tools.macros file.saveAs insert.object object.saveEmbedded mailings.recipients styles.setDefault review.readAloud] }
check 'lệnh script, plugin, tải thêm, xoá file, đổi cài đặt, tự lưu của app thì từ chối', closed.all? { |id, names| names.all? { |name| go[id, name].to_s.include?('không dùng được ở đây') } }, closed.map { |id, names| [id, names.reject { |name| go[id, name].to_s.include?('không dùng được ở đây') }] }.reject { |_, names| names.empty? }
open = { 'cadcraft' => %w[line pline text dimlinear layer.new hatch], 'deckcraft' => %w[slide.new insert.textBox shape.fill], 'filmcraft' => %w[file.newSequence timeline.place graphics.newText jobs.list], 'lightcraft' => %w[develop.set photo.rate crop.straighten],
         'photocraft' => %w[layer.new.layer filter.blur.gaussianBlur type.create], 'soundcraft' => %w[edit.fades_create track.new clip.gain], 'vectorcraft' => %w[shape.rectangle text.create paint.setFill], 'wordcraft' => %w[text.insert para.heading1 table.style] }
check 'lệnh thường thì chạy', open.all? { |id, names| names.none? { |name| go[id, name] } }, open.map { |id, names| [id, names.select { |name| go[id, name] }] }.reject { |_, names| names.empty? }

FileUtils.touch(%w[a.png a.wav a.dxf].map { |name| File.join(room, name) })
tricks = [['deckcraft', 'shape.action', { action: 'program', path: 'C:\\Windows\\x.exe' }], ['deckcraft', 'insert.hyperlink', { url: 'file:///C:/x' }], ['cadcraft', 'hatch', { patternFile: 'x.pat' }], ['cadcraft', 'linetype', { file: 'x.lin' }],
          ['filmcraft', 'effects.setParam', { value: '\\\\may\\chung\\a.cube' }], ['filmcraft', 'project.select', { items: [{ path: 'abc' }] }], ['lightcraft', 'print.set', { layout: { identityPlate: { image: 'logo.png' } } }],
          ['photocraft', 'edit.assignProfile', { profile: '../x.icc' }], ['photocraft', 'type.resolveMissingFonts', { download: true }], ['soundcraft', 'mix.insert', { plugin: 'vst3:abc' }], ['vectorcraft', 'paint.setFill', { swatch: '~/x' }],
          ['wordcraft', 'insert.field', { instr: 'INCLUDETEXT "C:\\\\a.docx"' }], ['wordcraft', 'insert.picture', { path: "#{beside}/b.png" }], ['filmcraft', 'file.import', { paths: ['a.png', '../Hồ sơ khác/b.png'] }], ['filmcraft', 'lumetri.setLook', { path: '/x.cube' }]]
check 'nhét đường dẫn lạ vào chỗ mô cũng từ chối', tricks.all? { |one| go[*one] }, tricks.reject { |one| go[*one] }
fine = [['deckcraft', 'arrange.distribute', { dir: 'horizontal' }], ['deckcraft', 'insert.hyperlink', { url: 'https://vgd.vn', text: '1/2' }], ['deckcraft', 'shape.movePoint', { path: 0, index: 1, x: 1, y: 2 }], ['photocraft', 'layer.newFillLayer.solidColor', { path: 'work' }],
        ['cadcraft', 'text', { at: [0, 0], text: '/A1 - tỉ lệ 1/50' }], ['wordcraft', 'insert.picture', { path: 'a.png' }], ['filmcraft', 'file.import', { paths: ['a.png', 'a.wav'] }], ['vectorcraft', 'text.createInPath', { path: 12, mode: 'onPath' }]]
check 'tham số bình thường thì không bị bắt nhầm', fine.none? { |one| go[*one] }, fine.map { |one| go[*one] }.compact

job = of['filmcraft'].job('craft_run', 'cac_lenh' => [{ 'lenh' => 'file.import', 'tham_so' => '{"paths":["a.png"]}' }, { 'lenh' => 'markers.exportCsv', 'tham_so' => '{"path":"moc.csv"}' }])
check 'gộp lệnh: đường dẫn thành đường dẫn đủ, file ghi ra thì khai để xét phép', job.edit && job.writes == ["#{room}/moc.csv"] && job.args['steps'][0]['params'] == { 'paths' => ["#{room}/a.png"] } && job.args['steps'][1]['params'] == { 'path' => "#{room}/moc.csv" }, job
saves = kits.flat_map { |app| app.saves.map { |kind| [app.id, kind, app.job('craft_save', 'duong_dan' => "ra#{kind}")] } }
check 'lưu loại nào cũng khai đúng file sẽ ghi, và app nhận đúng tên đó', saves.all? { |_, kind, made| made.edit && made.writes == ["#{room}/ra#{kind}"] && JSON.generate(made.args).scan("#{room}/ra").size == 1 }, saves.reject { |_, kind, made| made.edit && made.writes == ["#{room}/ra#{kind}"] }
check 'format khác đuôi thì từ chối, vì có app ghi ra tên khác', kits.all? { |app| refused { app.job('craft_save', 'duong_dan' => "ra#{app.saves[1]}", 'tham_so' => '{"format":"tga"}') } }
check 'lưu ra ngoài, đuôi lạ, kèm đường dẫn trong tuỳ chọn thì từ chối', kits.all? { |app| ['../ra.png', 'ra.exe', 'ra'].all? { |name| refused { app.job('craft_save', 'duong_dan' => name) } } && refused { app.job('craft_save', 'duong_dan' => "ra#{app.saves[0]}", 'tham_so' => '{"dir":"C:/x"}') } }
check 'mở file ngoài thư mục, sai loại thì từ chối', kits.all? { |app| refused { app.job('craft_open', 'duong_dan' => "#{beside}/b.csv") } && refused { app.job('craft_open', 'duong_dan' => 'a.csv') } }
flags = kits.map { |app| [app.id, app.send(:options)] }.to_h
check 'sáu app được dặn chỉ ở trong thư mục đã chọn, không app nào chạy vào cửa sổ đang mở', flags.count { |_, line| line.include?('--automation-read-root') && line.include?('--automation-write-root') } == 6 && (flags.keys - %w[filmcraft soundcraft]).all? { |id| flags[id].include?('--headless') } && flags['filmcraft'].include?('--data-dir'), flags
found = of['deckcraft'].job('craft_commands', 'tim' => 'table').shape.call([{ 'id' => 'file.open', 'label' => 'table', 'params' => '{path}' }, { 'id' => 'slide.new', 'params' => 'table' }, { 'id' => 'insert.table', 'params' => '{rows, cols}' }])
check 'tìm lệnh: không kể lệnh cấm, lệnh đúng tên xếp trước', found['lenh'].map { |one| one['id'] } == %w[insert.table slide.new], found
links = VGD::AiChat::AppLinks.new
check 'tên app sai hoặc app đang tắt thì không tìm ra công cụ', links.find('craft_open', 'app' => 'deckcraft').nil? && links.find('craft_open', {}).nil?

first = C.keep_old(File.join(room, 'a.csv'))
check 'cất bản cũ không đè lên nhau', C.keep_old(File.join(room, 'a.csv')) != first && File.read(first) == '1'
check 'máy không có app thì không báo là có', VGD::AiChat::AppLinks.new.craft_value['list'].empty? || WINDOWS

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit($bad.zero? ? 0 : 1)
