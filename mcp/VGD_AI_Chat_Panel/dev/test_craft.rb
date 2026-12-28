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
%w[page apps craft].each { |name| require File.join(APP, "#{name}.rb") }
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

first = C.keep_old(File.join(room, 'a.csv'))
check 'cất bản cũ không đè lên nhau', C.keep_old(File.join(room, 'a.csv')) != first && File.read(first) == '1'
check 'máy không có app thì không báo là có', VGD::AiChat::AppLinks.new.craft_value['list'].empty? || WINDOWS

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit($bad.zero? ? 0 : 1)
