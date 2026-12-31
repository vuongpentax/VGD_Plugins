# encoding: UTF-8
# Word, Excel, PowerPoint trong bong bóng chung, với Office giả (office_gia.rb): phần tính của app/office, khai công cụ, hỏi phép, và chạy qua chương trình con noi.rb thật.
#   ruby mcp/VGD_AI_Chat_Panel/dev/test_office.rb      Lớp WIN32OLE thật của Windows: test_office_windows.py. Office thật thì phải thử trên máy có Office.
require 'json'
require 'rbconfig'
require 'tmpdir'
require 'fileutils'
HOME_DIR = File.realpath(Dir.mktmpdir).tr('\\', '/')
ENV['LOCALAPPDATA'] = File.join(HOME_DIR, 'du_lieu')
ENV['USERPROFILE'] = File.join(HOME_DIR, 'nha')
FAKE = File.join(__dir__, 'office_gia.rb')
require File.expand_path('../../../plugins/VGD_AI_Chat/dev/fake_sketchup.rb', __dir__)
# SketchUp giả thay chỗ mở chương trình con, ở đây cần chỗ thật
VGD::AiChat.send(:remove_const, :WinProcess)
load File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
load File.join(__dir__, 'win_process_linux.rb') unless RUBY_PLATFORM.match?(/mingw|mswin/)
%w[craft craft_kits office design apps parts man_hinh max_window panel_tools].each { |name| require File.expand_path("../app/#{name}.rb", __dir__) }
require FAKE
require File.expand_path('../app/office/noi.rb', __dir__)

C = VGD::AiChat
L = VGD::OfficeLink
%w[excel word ppt].each { |id| L.load_program(id) }
O = C::OfficeApps
R = C::Risk
L::Com.send(:remove_const, :WAIT)
L::Com::WAIT = 0

$bad = 0
def check(name, ok, detail = nil)
  puts "#{ok ? 'OK  ' : 'HỎNG'} #{name}#{" #{detail.inspect}" unless ok}"
  $bad += 1 unless ok
end

def refused
  yield
  nil
rescue L::No, O::No => e
  e.message
end

ROOM = File.join(HOME_DIR, 'cat').tap { |dir| FileUtils.mkdir_p(dir) }
FOLDER = File.join(HOME_DIR, 'Hồ sơ').tap { |dir| FileUtils.mkdir_p(dir) }

# Mở phần mềm giả ngay trong bài test. files: tên các file đang mở
def office(kind, id, *files)
  paths = files.map { |name| File.join(FOLDER, name).tap { |path| File.write(path, '') unless File.exist?(path) } }
  ENV['VGD_GIA_FILE'] = paths.join('|')
  Gia.instance_variable_set(:@app, nil)
  @turn = @turn.to_i + 1
  @program = kind.new
  Gia.app(id)
end

def ask(name, args = {}, turn = @turn)
  @program.call(name, args, turn, ROOM)['result']
end

# ---- Excel
app = office(L::Excel, 'Excel.Application', 'Bảng giá.xlsx')
sheet = app.books[0].sheets[0]
cell = ->(at) { sheet.cells[at].to_h[:value] }
done = ask('excel_write', 'vung' => 'B2', 'hang' => [['Tên', 'Giá', 'Ngày', 'Mã'], ['Tủ bếp', '1250000.5', '2026-12-30', '01.02'], ['Kệ', 300, '', '007'], ['=SUM(C3:C4)', '-5', '+84', '1/2']])
check 'Excel: số thành số, ngày thành ngày', cell[[3, 3]] == 1_250_000.5 && cell[[4, 3]] == 300.0 && cell[[3, 4]] == 46_386.0 && sheet.formats[[3, 4]] == 'dd/mm/yyyy', [cell[[3, 4]], sheet.formats]
check 'Excel: 01.02, 007, 1/2, +84 giữ nguyên chữ, không bị đổi thành ngày', [[3, 5], [4, 5], [5, 5], [5, 4]].map { |at| cell[at] } == %w[01.02 007 1/2 +84] && sheet.cells.values.none? { |one| one[:guessed] }, sheet.cells
check 'Excel: số âm là số, công thức là công thức', cell[[5, 3]] == -5.0 && sheet.cells[[5, 2]][:formula] == '=SUM(C3:C4)'
check 'Excel: trả về đúng vùng đã ghi', done['da_ghi'] == 'Sheet1!B2:E5' && done['tep'] == 'Bảng giá.xlsx', done
read = ask('excel_read')
check 'Excel: đọc lại ra đúng, ngày đọc là 2026-12-30', read['vung'] == 'B2:E5' && read['hang'][1] == ['Tủ bếp', 1_250_000.5, '2026-12-30', '01.02'] && read['hang'][2] == ['Kệ', 300, nil, '007'], read
check 'Excel: đọc công thức', ask('excel_read', 'vung' => 'Sheet1!B5', 'cong_thuc' => true)['hang'] == [['=SUM(C3:C4)']]
check 'Excel: ô lỗi thì kể ra', ask('excel_write', 'vung' => 'H1', 'hang' => [['=1/0']])['o_loi'] == ['H1: #DIV/0!']
barred = ['=WEBSERVICE("http://x")', "=cmd|'/c calc'!A0", "='C:/x/[b.xlsx]S'!A1", '=HYPERLINK("http://x","a")', '=[b.xlsx]S!A1', '=1+image("http://x")']
check 'Excel: công thức gọi ra ngoài file thì không ghi', barred.all? { |text| refused { ask('excel_write', 'vung' => 'Z1', 'hang' => [['a', text]]) }.to_s.include?('gọi ra ngoài file') } && sheet.cells.keys.none? { |_, c| c >= 26 }, barred.reject { |text| refused { ask('excel_write', 'vung' => 'Z1', 'hang' => [[text]]) } }
check 'Excel: công thức thường có dấu [ ] trong chữ, trong table vẫn ghi', refused { ask('excel_write', 'vung' => 'J1', 'hang' => [['="a [b.xlsx]c!"&B2'], ['=SUM(Table1[Giá])']]) }.nil?
ask('excel_write', 'vung' => 'K1', 'hang' => [['=FILTER(B2:B5,C2:C5>1)']])
check 'Excel: hàm trải ra cả vùng thì ghi kiểu mới', sheet.cells[[1, 11]][:whole] == true
ask('excel_write', 'vung' => 'L1', 'hang' => [%w[001 =1]], 'chu' => true)
check 'Excel: dặn giữ chữ thì mọi ô là chữ', sheet.formats[[1, 12]] == '@' && cell[[1, 12]] == '001'
check 'Excel: hàng ngắn dài khác nhau vẫn ghi được', refused { ask('excel_write', 'vung' => 'N1', 'hang' => [['a'], %w[b c]]) }.nil? && cell[[2, 15]] == 'c'
kept = Dir.children(ROOM)
check 'Excel: một lượt chỉ cất bản cũ một lần, lượt sau cất nữa', kept.size == 1 && kept[0].start_with?('Bảng giá_') && kept[0].end_with?('.xlsx') && (ask('excel_format', { 'vung' => 'B2', 'dam' => true }, 99)) && Dir.children(ROOM).size == 2, kept
check 'Excel: bản cất là bản trước khi sửa', Marshal.load(File.binread(File.join(ROOM, kept[0])))[0][1].empty?
ask('excel_format', 'vung' => 'B2:E2', 'mau_nen' => '#FF8000', 'vien' => 'all', 'canh' => 'center', 'dang_so' => '#,##0')
check 'Excel: màu đúng thứ tự', @program.send(:color, '#FF8000') == 0x0080FF
work = ask('excel_edit', 'cac_viec' => [{ 'viec' => 'sap_xep', 'vung' => 'B2:E4', 'gia_tri' => 'C tăng' }, { 'viec' => 'them_sheet', 'ten' => 'Tổng' }, { 'viec' => 'bieu_do', 'vung' => 'B2:C4', 'gia_tri' => 'tron', 'ten' => 'Giá' },
                                    { 'viec' => 'bang', 'vung' => 'B2:E4', 'ten' => 'BangGia' }, { 'viec' => 'co_dinh', 'vung' => 'A3' }, { 'viec' => 'rong_cot', 'vung' => 'B:B', 'so' => 30 }, { 'viec' => 'chep_vung', 'vung' => 'B2:C3', 'gia_tri' => 'Tổng!A1' }, { 'viec' => 'doi_ten_sheet', 'ten' => 'Tổng', 'gia_tri' => 'Tổng hợp' }])
check 'Excel: sắp xếp, sheet, biểu đồ, table, cố định, chép vùng', work['ket_qua'].size == 8 && cell[[3, 2]] == 'Kệ' && app.books[0].sheets.map(&:Name) == ['Sheet1', 'Tổng hợp'] && app.books[0].sheets[1].cells[[2, 1]][:value] == 'Kệ' && app.ActiveWindow.FreezePanes && sheet.ListObjects.all[0].Name == 'BangGia', work
said = refused { ask('excel_edit', 'cac_viec' => [{ 'viec' => 'chen_hang', 'vung' => '1:1' }, { 'viec' => 'xoa_sheet', 'ten' => 'Không có' }, { 'viec' => 'xoa_hang', 'vung' => '1:9' }]) }
check 'Excel: việc giữa chừng lỗi thì nói đã làm tới đâu, không làm tiếp', said.include?('Việc 2 (xoa_sheet)') && said.include?('Đã làm xong 1 việc') && cell[[3, 2]] == 'Tên', said
sheet.FilterMode = true
ask('excel_write', 'vung' => 'P1', 'hang' => [%w[a b], %w[c d]])
said = refused { ask('excel_edit', 'cac_viec' => [{ 'viec' => 'xoa_hang', 'vung' => '2:3' }]) }
check 'Excel: sheet đang lọc thì ghi từng ô, xoá hàng thì đòi bỏ lọc trước', cell[[2, 17]] == 'd' && said.to_s.include?('bo_loc') && ask('excel_edit', 'cac_viec' => [{ 'viec' => 'bo_loc', 'vung' => 'A1' }]) && sheet.FilterMode == false, said
ask('excel_edit', 'cac_viec' => [{ 'viec' => 'xoa_noi_dung', 'vung' => 'P1:Q2' }])
check 'Excel: tìm chữ trong cả file', ask('excel_read', 'tim' => 'kệ')['thay'].map { |one| one['o'] } == ['Sheet1!B4', 'Tổng hợp!A2'], ask('excel_read', 'tim' => 'kệ')
check 'Excel: xong việc thì trả lại cài đặt của người dùng', [app.EnableEvents, app.DisplayAlerts, app.AutomationSecurity] == [true, true, 1]
info = ask('excel_info')
check 'Excel: xem file, có sheet, vùng, chưa lưu', info['chua_luu'] == true && info['sheet'].map { |one| one['ten'] } == ['Sheet1', 'Tổng hợp'] && info['sheet'][0]['table'] == ['BangGia'] && info['tep'].end_with?('Hồ sơ/Bảng giá.xlsx'), info
Gia::Book.undef_method(:AutoSaveOn)
check 'Office đời cũ không có AutoSave thì vẫn xem được', refused { ask('excel_info') }.nil?
sheet.ProtectContents = true
check 'Excel: sheet đang khoá thì không sửa', refused { ask('excel_write', 'vung' => 'A1', 'hang' => [['x']]) }.to_s.include?('đang khoá')
app.books[0].ReadOnly = true
check 'Excel: file chỉ đọc thì không sửa', refused { ask('excel_write', 'vung' => 'A1', 'hang' => [['x']], 'sheet' => 'Tổng hợp') }.to_s.include?('chỉ đọc')
big = office(L::Excel, 'Excel.Application', 'to.xlsx')
2000.times { |i| 3.times { |j| big.books[0].sheets[0].cells[[i + 1, j + 1]] = { value: i.to_f } } }
part = ask('excel_read')
check 'Excel: bảng dài thì đọc từng phần, nói đọc tiếp từ đâu', part['hang'].size == 1333 && part['con_lai'].include?('hàng 1334'), part['con_lai']

app = office(L::Excel, 'Excel.Application', 'a.xlsx', 'b.xlsx')
check 'mở hai file: xem thì lấy file đang đứng trước, sửa thì bắt nói rõ', ask('excel_info')['tep'].end_with?('b.xlsx') && refused { ask('excel_write', 'vung' => 'A1', 'hang' => [['x']]) }.to_s.include?('a.xlsx, b.xlsx') && app.books.all? { |book| book.sheets[0].cells.empty? }
ask('excel_write', 'vung' => 'A1', 'hang' => [['x']], 'tep' => 'A')
check 'nói tên file, không cần đuôi, thì sửa đúng file đó', app.books[0].sheets[0].cells.size == 1 && app.books[1].sheets[0].cells.empty?
ENV['VGD_GIA_BAN'] = '3'
check 'Office đang bận một chút thì tự chờ rồi làm', refused { ask('excel_info') }.nil?
ENV['VGD_GIA_BAN'] = '90'
check 'bận mãi thì nói người dùng gõ xong ô, đóng hộp thoại', refused { ask('excel_info') }.to_s.include?('ô đang gõ dở')
ENV['VGD_GIA_BAN'] = '0'
target = File.join(FOLDER, 'bản chép.xlsx')
ask('office_save', 'tep' => 'a.xlsx', 'duong_dan' => target)
check 'lưu thêm một bản thì cửa sổ vẫn là file cũ', File.size(target).positive? && app.books[0].Name == 'a.xlsx'
ask('office_save', 'tep' => 'a.xlsx')
check 'lưu vào chính file', app.books[0].Saved == true && File.size(File.join(FOLDER, 'a.xlsx')).positive?
FileUtils.rm_rf(ROOM)
check 'không cất được bản cũ thì chưa sửa chi', refused { ask('excel_write', { 'vung' => 'A1', 'hang' => [['y']], 'tep' => 'a.xlsx' }, 7) }.to_s.include?('không cất được') && app.books[0].sheets[0].cells[[1, 1]][:value] == 'x'
FileUtils.mkdir_p(ROOM)
office(L::Excel, 'Excel.Application')
check 'Excel chưa mở: xem thì báo, office_open thì mở mới', refused { ask('excel_info') }.to_s.include?('office_open') && ask('office_open')['tep'].include?('chưa lưu lần nào')

# ---- Word
FileUtils.rm_rf(Dir.glob("#{ROOM}/*"))
File.binwrite(File.join(FOLDER, 'Hợp đồng.docx'), "Hợp đồng\rBên A là công ty.\rBên B là khách.\rĐiều 1\r")
app = office(L::Word, 'Word.Application', 'Hợp đồng.docx')
doc = app.docs[0]
doc.styles[0] = 'Heading 1'
read = ask('word_read')
check 'Word: đọc từng đoạn có số, có kiểu', read['doan'] == ['1 [Heading 1] Hợp đồng', '2 [Normal] Bên A là công ty.', '3 [Normal] Bên B là khách.', '4 [Normal] Điều 1'], read
work = ask('word_edit', 'cac_viec' => [{ 'viec' => 'chen', 'so' => 1, 'chu' => "Số 01\nNgày ký" }, { 'viec' => 'thay_doan', 'so' => 3, 'chu' => 'Bên B là ông Minh.' }, { 'viec' => 'chen', 'chu' => 'Hết.', 'kieu' => 'muc_1' },
                                       { 'viec' => 'thay_chu', 'tim' => 'công ty', 'chu' => 'Công ty Mẫu' }, { 'viec' => 'xoa_doan', 'so' => 4 }, { 'viec' => 'chen', 'so' => 2, 'truoc' => true, 'chu' => 'Các bên:', 'dam' => true }])
check 'Word: chèn, thay, xoá theo số đoạn lúc đọc, việc trước không làm việc sau lệch', doc.text == "Hợp đồng\rSố 01\rNgày ký\rCác bên:\rBên A là Công ty Mẫu.\rBên B là ông Minh.\rHết.\r", [doc.text, work]
check 'Word: chèn sau đề mục mà không dặn kiểu thì là chữ thường', ask('word_read')['doan'][1..2] == ['2 [Normal] Số 01', '3 [Normal] Ngày ký'] && ask('word_read')['doan'].last == '7 [Heading 1] Hết.', ask('word_read')
check 'Word: cả lần gọi là một lần Ctrl+Z', app.UndoRecord.done == 1 && app.UndoRecord.open.nil?
check 'Word: bản cất là bản trên đĩa trước khi sửa', Dir.glob("#{ROOM}/*.docx").size == 1 && File.binread(Dir.glob("#{ROOM}/*.docx")[0]).force_encoding('UTF-8').include?('Bên B là khách')
said = refused { ask('word_edit', 'cac_viec' => [{ 'viec' => 'xoa_doan', 'so' => 1 }, { 'viec' => 'xoa_doan', 'so' => 40 }]) }
check 'Word: số đoạn sai thì chưa sửa chi', said.to_s.include?('Chưa sửa gì') && doc.text.start_with?('Hợp đồng')
check 'Word: tìm chữ ra số đoạn', ask('word_read', 'tim' => 'Bên')['thay'].map(&:to_i) == [5, 6], ask('word_read', 'tim' => 'Bên')
said = refused { ask('word_edit', 'cac_viec' => [{ 'viec' => 'thay_chu', 'tim' => 'không có chữ này', 'chu' => 'x' }]) }
check 'Word: không thấy chữ cần thay thì nói, và đóng bước Ctrl+Z', said.to_s.include?('không thấy') && app.UndoRecord.open.nil?
ask('word_edit', 'cac_viec' => [{ 'viec' => 'thay_chu', 'tim' => 'Bên', 'chu' => 'Bên Bên' }])
check 'Word: chữ thay vào có chữ đang tìm thì không lặp mãi', doc.text.scan('Bên').size == 4, doc.text
table = ask('word_edit', 'cac_viec' => [{ 'viec' => 'bang', 'so' => 7, 'hang' => [%w[Món Giá], ['Tủ', '5']] }, { 'viec' => 'sua_o', 'bang' => 1, 'hang_so' => 2, 'cot' => 2, 'chu' => '6' }])
check 'Word: thêm bảng rồi sửa ô', doc.tables[0].cells[[1, 1]].said == 'Món' && doc.tables[0].cells[[2, 2]].said == '6' && table['ket_qua'][0] == 'bảng 1', table
check 'Word: xem file', (info = ask('word_info')) && info['so_bang'] == 1 && info['de_muc'].include?('Hợp đồng') && info['chua_luu'] && info['dang_chon']['doan'] == 1, info
ask('office_save')
check 'Word: lưu, rồi xuất PDF', doc.Saved && ask('office_save', 'duong_dan' => File.join(FOLDER, 'hd.pdf')) && File.file?(File.join(FOLDER, 'hd.pdf'))
doc.ProtectionType = 3
check 'Word: file đang khoá thì không sửa', refused { ask('word_edit', 'cac_viec' => [{ 'viec' => 'chen', 'chu' => 'x' }]) }.to_s.include?('đang khoá')
office(L::Word, 'Word.Application')
ask('office_open')
app = Gia.app('Word.Application')
doc = app.docs[0]
ask('word_edit', { 'cac_viec' => [{ 'viec' => 'chen', 'chu' => 'Báo giá', 'kieu' => 'tieu_de' }, { 'viec' => 'chen', 'chu' => 'Kính gửi' }] }).tap { |result| check 'Word: file chưa lưu lần nào thì nói chưa cất được bản cũ', result['ban_cu'].to_s.include?('Ctrl+Z'), result }
check 'Word: file mới thì dùng luôn đoạn trống đầu tiên', doc.text == "Báo giá\rKính gửi\r", doc.text

# ---- PowerPoint
FileUtils.rm_rf(Dir.glob("#{ROOM}/*"))
app = office(L::PowerPoint, 'PowerPoint.Application', 'Trình bày.pptx')
show = app.shows[0]
picture = File.join(FOLDER, 'phòng.png').tap { |path| File.write(path, 'x') }
work = ask('ppt_edit', 'cac_viec' => [{ 'viec' => 'them_slide', 'slide' => 1, 'tieu_de' => 'Phương án', 'chu' => "Ý một\nÝ hai" }, { 'viec' => 'chu', 'slide' => 2, 'hinh' => 2, 'chu' => 'Cũ là slide 2' }, { 'viec' => 'anh', 'slide' => 1, 'duong_dan' => picture },
                                      { 'viec' => 'bang', 'slide' => 1, 'hang' => [%w[A B], %w[1 2]], 'x' => 10, 'y' => 20 }, { 'viec' => 'doi_cho', 'slide' => 2, 'toi' => 1 }, { 'viec' => 'ghi_chu', 'slide' => 1, 'chu' => 'Nói chậm' }])
check 'PowerPoint: thêm slide, việc sau vẫn đúng slide lúc đọc', show.slides.size == 3 && ask('ppt_info')['slide'].last.include?('Phương án') && ask('ppt_read', 'slide' => 1)['hinh'][0]['chu'] == 'Cũ là slide 2', [work, ask('ppt_info')['slide']]
second = ask('ppt_read', 'slide' => 2)
check 'PowerPoint: ảnh vừa khổ slide, nằm giữa; bảng đúng chỗ, tính bằng mm', (box = second['hinh'][2]) && box['rong'] <= 271 && (box['x'] * 2 + box['rong'] - 338.7).abs < 0.3 && second['hinh'][3]['x'] == 10.0 && second['hinh'][3]['bang'] == [%w[A B], %w[1 2]], second
check 'PowerPoint: ghi chú, một lần Ctrl+Z, cất bản cũ', second['ghi_chu'] == 'Nói chậm' && app.undo == 1 && Dir.children(ROOM).size == 1
seen = ask('ppt_view', 'slide' => 1)
check 'PowerPoint: xem slide thì trả ảnh', seen['kieu'] == 'image/png' && seen['anh'].unpack1('m0').start_with?("\x89PNG".b)
check 'PowerPoint: hình không có thì chưa sửa chi', refused { ask('ppt_edit', 'cac_viec' => [{ 'viec' => 'xoa_slide', 'slide' => 1 }, { 'viec' => 'chu', 'slide' => 1, 'hinh' => 77, 'chu' => 'x' }]) }.to_s.include?('không có hình số 77') && show.slides.size == 3

# ---- khai công cụ cho bot, đường dẫn
apps = [O::Excel.new, O::Word.new, O::PowerPoint.new]
def plain?(schema)
  schema['type'].is_a?(String) && !(schema['type'] == 'object' && schema['properties'].to_h.empty?) && schema.fetch('properties', {}).values.all? { |one| plain?(one) } && (schema['type'] != 'array' || plain?(schema['items']))
end
all = apps.flat_map(&:offered) + O.shared(apps)
check 'tham số khai đơn giản để cả ba hãng nhận, tên không trùng', all.all? { |tool| plain?(tool['inputSchema']) && (tool['inputSchema']['required'] - tool['inputSchema']['properties'].keys).empty? } && all.map { |t| t['name'] }.uniq.size == all.size && all.map { |t| t['name'] }.all? { |name| name =~ /\A(?:excel|word|ppt|office)_[a-z]+\z/ }
sizes = apps.map { |one| JSON.generate(one.tools).size }
check 'danh sách công cụ gọn: mỗi phần mềm dưới 4.500 ký tự, cả ba dưới 9.500', sizes.max < 4500 && JSON.generate(all).size < 9500, [sizes, JSON.generate(all).size]
excel = apps[0]
wrong = ['//may/chung/a.xlsx', '\\\\may\\chung\\a.xlsx', '\\\\?\\C:\\a.xlsx', 'a.xlsx:an', 'a.exe', "a\n.xlsx", 'a*.xlsx', 'http://x/a.xlsx', '']
check 'đường dẫn mạng, đuôi lạ, tên lạ thì từ chối', wrong.all? { |path| refused { O.path(path, FOLDER, O::Excel::OPENS) } }, wrong.reject { |path| refused { O.path(path, FOLDER, O::Excel::OPENS) } }
check 'chỉ ghi tên file thì là trong thư mục làm việc', excel.job('office_open', { 'duong_dan' => 'a.xlsx' }, FOLDER).args == { 'duong_dan' => "#{FOLDER}/a.xlsx" } && refused { excel.job('office_open', { 'duong_dan' => 'khong.xlsx' }, FOLDER) }.to_s.include?('Không thấy')
check 'lưu .docm, .xls từ Word thì từ chối', %w[a.docm a.xls].all? { |path| refused { apps[1].job('office_save', { 'duong_dan' => path }, FOLDER) } }
check 'ảnh chèn vô phải có trên máy, phải là ảnh', refused { apps[1].job('word_edit', { 'cac_viec' => [{ 'viec' => 'anh', 'duong_dan' => 'khong.png' }] }, FOLDER) } && refused { apps[1].job('word_edit', { 'cac_viec' => [{ 'viec' => 'anh', 'duong_dan' => 'a.xlsx' }] }, FOLDER) }

# ---- cả đường đi: hỏi phép ở khung chat, chạy chương trình con thật
class O::App
  def found?; true; end

  # Office giả nạp vô chương trình con thay cho lớp WIN32OLE
  def launch(file)
    C::WinProcess.new(%(cmd.exe /d /s /c ""#{shown(RbConfig.ruby)}" -r "#{shown(FAKE)}" "#{shown(File.expand_path('../app/office/noi.rb', __dir__))}" #{id} > "#{shown(file)}" 2> nul"), C::Store.run_dir, true)
  end
end
ENV['VGD_GIA_FILE'] = File.join(FOLDER, 'a.xlsx')
links = C::AppLinks.new
links.begin_turn('x')
tools = C::PanelTools.new { |kinds, files, detail, place, &done| ($asked << [kinds, files, detail, place]) && done.call($allow) }
tools.links = links
$asked, $allow, $notes, said_now, number = [], true, [], '', 0
tools.on_note = ->(words) { $notes << words }
tools.turn_info = -> { { 'loi' => said_now, 'so' => number } }
use = lambda do |name, args = {}|
  $asked.clear
  $notes.clear
  answer = nil
  tools.call(name, args) { |result| answer = result }
  finish = Time.now + 20
  links.send(:tick) || sleep(0.02) while answer.nil? && Time.now < finish
  [answer.to_h['content'].to_a.first.to_h['text'].to_s, answer.to_h['isError']]
end
gate = lambda do |mode, words = ''|
  said_now = words
  number += 1
  tools.gate = C::Gate.new(mode: mode, folder: FOLDER, text: words)
end

gate['acceptEdits']
check 'chưa bật thì bot không có công cụ Office, gọi tới thì chỉ chỗ bật', links.offered.none? { |tool| tool['name'] =~ /\A(?:excel|office)_/ } && use['office_open', { 'app' => 'excel' }][0].include?('nút App') && links.office_line.include?('đang tắt')
links.turn('excel', true)
links.begin_turn('x')
names = links.offered.map { |tool| tool['name'] }
check 'bật Excel thì chỉ thêm công cụ Excel, hướng dẫn Office', %w[excel_info excel_write office_save].all? { |name| names.include?(name) } && names.none? { |name| name.start_with?('word_', 'ppt_') } && C::Parts.needed(links).include?('phan_office'), names
check 'bật Excel mà gọi office_save cho Word thì không chạy', use['office_save', { 'app' => 'word' }][1] == true
line = ->(value) { { 'vung' => 'A1', 'hang' => [[value]] } }
said, wrong = use['excel_info']
check 'chạy qua chương trình con: tiếng Việt còn nguyên', !wrong && said.include?('Hồ sơ/a.xlsx') && $asked.empty?, said
said, wrong = use['excel_write', line['Tủ bếp ₫']]
check 'Accept edits: sửa không hỏi, ghi chỗ cất bản cũ vô đoạn chat', !wrong && $asked.empty? && $notes.size == 1 && $notes[0].include?('sao_luu/Office') && File.file?($notes[0][/cất ở (.+)\z/, 1]), [said, $notes]
use['excel_write', line['2']]
check 'cùng lượt sửa nữa thì không cất thêm', $notes.empty?
gate['default']
use['excel_write', line['3']]
check 'Manual: hỏi trước mỗi lần sửa, có ghi file nào', $asked.size == 1 && $asked[0][0] == ['sửa file Excel đang mở'] && $asked[0][3]['app'] == 'Excel', $asked
$allow = false
use['excel_write', line['không cho']]
check 'bấm không cho thì file còn nguyên', JSON.parse(use['excel_read', { 'vung' => 'A1' }][0])['hang'] == [[3]] && $asked.empty?, use['excel_read', { 'vung' => 'A1' }]
gate['plan']
check 'Plan: xem được, sửa và lưu thì từ chối', !use['excel_info'][1] && use['excel_write', line['4']][0].include?('Plan') && use['office_save', { 'app' => 'excel' }][0].include?('Plan')
(C::Gate::MODES.map(&:first) - ['plan', C::FullAccess::MODE]).each do |mode|
  gate[mode]
  before = File.binread(File.join(FOLDER, 'a.xlsx'))
  use['office_save', { 'app' => 'excel' }]
  check "#{mode}: lưu đè file đang mở luôn hỏi, không cho thì không lưu", $asked.size == 1 && $asked[0][1].join.include?('a.xlsx') && File.binread(File.join(FOLDER, 'a.xlsx')) == before, $asked
end
$allow = true
gate['acceptEdits', 'sửa xong lưu đè file a.xlsx giúp anh']
old = File.binread(File.join(FOLDER, 'a.xlsx'))
use['office_save', { 'app' => 'excel' }]
copy = $notes.join[/Bản cũ cất ở (.+)\z/, 1]
check 'tin nhắn đã nói rõ lưu đè file đó thì khỏi hỏi, vẫn cất bản cũ', $asked.empty? && copy && File.binread(copy) == old && File.binread(File.join(FOLDER, 'a.xlsx')) != old, [$asked, $notes]
gate['acceptEdits']
use['office_save', { 'app' => 'excel', 'duong_dan' => 'Mới/bản 2.xlsx' }]
check 'lưu ra file mới trong thư mục dự án thì khỏi hỏi, tự tạo thư mục', $asked.empty? && File.size?(File.join(FOLDER, 'Mới/bản 2.xlsx')), $asked
use['office_save', { 'app' => 'excel', 'duong_dan' => File.join(HOME_DIR, 'ngoai.pdf') }]
check 'lưu ra ngoài thư mục dự án thì hỏi', $asked.size == 1 && $asked[0][0] == [R::OUTSIDE], $asked
File.write(File.join(HOME_DIR, 'luong.xlsx'), '')
use['office_open', { 'app' => 'excel', 'duong_dan' => File.join(HOME_DIR, 'luong.xlsx') }]
check 'mở file ngoài thư mục dự án thì hỏi; tin nhắn nhắc tên file thì khỏi', $asked.size == 1 && (gate['acceptEdits', 'mở Luong.xlsx lên'] || true) && use['office_open', { 'app' => 'excel', 'duong_dan' => File.join(HOME_DIR, 'luong.xlsx') }] && $asked.empty?, $asked
gate[C::FullAccess::MODE]
before = File.binread(File.join(FOLDER, 'a.xlsx'))
said = use['office_save', { 'app' => 'excel', 'tep' => 'a.xlsx' }]
far = File.join(HOME_DIR, 'xa.xlsx')
File.write(far, '')
opened = use['office_open', { 'app' => 'excel', 'duong_dan' => far }]
check 'Toàn quyền: lưu đè, mở file ngoài thư mục dự án đều không hỏi, bản cũ còn', !said[1] && !opened[1] && $asked.empty? && File.binread(C::Stash.copy_of(C::Stash.list(1)[0])) == before, [said, opened, $asked]
pid = excel_pid = links.of('excel').instance_variable_get(:@process).pid
links.begin_turn('cuộc trò chuyện khác')
use['excel_info']
check 'qua cuộc trò chuyện khác vẫn dùng một chương trình con', links.of('excel').instance_variable_get(:@process).pid == excel_pid && pid
links.turn('excel', false)
check 'tắt là đóng chương trình con và hết công cụ', links.of('excel').instance_variable_get(:@process).nil? && links.find('excel_info').nil?
links.shutdown

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit($bad.zero? ? 0 : 1)
