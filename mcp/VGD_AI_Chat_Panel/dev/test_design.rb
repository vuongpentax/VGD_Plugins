# encoding: UTF-8
# CorelDRAW, Illustrator, Photoshop, Archicad trong bong bóng chung, với phần mềm giả (corel_gia.rb, archicad_gia.rb; adobe_gia.rb cần Node): phần tính của app/design, khai công cụ, hỏi phép, chạy qua chương trình con noi.rb thật.
#   ruby mcp/VGD_AI_Chat_Panel/dev/test_design.rb      Phần mềm thật thì phải thử trên máy có cài.
require 'json'
require 'rbconfig'
require 'tmpdir'
require 'fileutils'
HOME_DIR = File.realpath(Dir.mktmpdir).tr('\\', '/')
ENV['LOCALAPPDATA'] = File.join(HOME_DIR, 'du_lieu')
ENV['USERPROFILE'] = File.join(HOME_DIR, 'nha')
FAKE = File.join(__dir__, 'adobe_gia.rb')
require File.expand_path('../../../plugins/VGD_AI_Chat/dev/fake_sketchup.rb', __dir__)
VGD::AiChat.send(:remove_const, :WinProcess)
load File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
load File.join(__dir__, 'win_process_linux.rb') unless RUBY_PLATFORM.match?(/mingw|mswin/)
%w[craft craft_kits office design apps parts man_hinh max_window panel_tools].each { |name| require File.expand_path("../app/#{name}.rb", __dir__) }
require FAKE
require File.join(__dir__, 'archicad_gia.rb')
require File.expand_path('../app/office/noi.rb', __dir__)

C = VGD::AiChat
L = VGD::OfficeLink
O = C::OfficeApps
D = C::DesignApps
R = C::Risk
L.load_program('corel')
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

def near?(one, two)
  Array(one).zip(Array(two)).all? { |a, b| (a - b).abs < 0.02 }
end

ROOM = File.join(HOME_DIR, 'cat').tap { |dir| FileUtils.mkdir_p(dir) }
FOLDER = File.join(HOME_DIR, 'Hồ sơ').tap { |dir| FileUtils.mkdir_p(dir) }

def open_app(id, *files)
  paths = files.map { |name| File.join(FOLDER, name).tap { |path| File.write(path, 'bản đầu') unless File.exist?(path) } }
  ENV['VGD_GIA_FILE'] = paths.join('|')
  Gia.instance_variable_set(:@app, nil)
  @turn = @turn.to_i + 1
  @program = L.load_program(id).new
  Gia.app(@program.class::ID)
end

def ask(name, args = {}, turn = @turn)
  @program.call(name, args, turn, ROOM)['result']
end

def edit(*jobs, tool: 'corel_edit', **more)
  ask(tool, { 'cac_viec' => jobs.map { |job| job.transform_keys(&:to_s) } }.merge(more.transform_keys(&:to_s)))['ket_qua']
end

# ---- bảng mã chữ, đường SVG
check 'VNI, TCVN3: đổi đi đổi lại ra đúng chữ', %w[VNI-Times .VnTime Arial].all? { |font| L::Fonts.from(L::Fonts.to('Nha khoa Đẹp, ưu tiên trẻ em', font), font) == 'Nha khoa Đẹp, ưu tiên trẻ em' }
check 'VNI: đúng mã', L::Fonts.to('Tủ bếp', 'VNI-Times') == 'Tuû beáp', L::Fonts.to('Tủ bếp', 'VNI-Times')
paths = L::Paths.read('M0 0 H10 V5 L0,5 Z m20 0 q5 5 10 0 a5 5 0 0 1 10 0')
check 'đường SVG: thẳng, cong, cung, nhiều nét', paths.size == 2 && paths[0].closed && paths[0].steps.first == [10, 0] && !paths[1].closed && near?(paths[1].steps.last.last(2), [40, 0]), paths
arc = L::Paths.read('M10 0 A10 10 0 0 1 0 10')[0].steps
half = arc.map { |s| [0.125 * 10 + 0.375 * s[0] + 0.375 * s[2] + 0.125 * s[4], 0.125 * 0 + 0.375 * s[1] + 0.375 * s[3] + 0.125 * s[5]] }[0]
check 'đường SVG: cung tròn nằm đúng trên vòng tròn, đúng phía', arc.size == 1 && near?(half, [7.071, 7.071]), [arc, half]
check 'đường SVG viết sai thì nói rõ', refused { L::Paths.read('L 5 5') } && refused { L::Paths.read('M0 0 L 5') } && refused { L::Paths.read('M0 0 X 5') }

# ---- Corel
app = open_app('corel', 'Bảng hiệu.cdr')
doc = app.docs[0]
page = doc.pages[0]
layer = page.layers.last
done = edit({ viec: 'kho_trang', rong: 3000, cao: 1200 }, { viec: 'khung', x: 0, y: 0, rong: 3000, cao: 1200, bo: 40, mau: '#FFFFFF', ten: 'nền' },
            { viec: 'chu', chu: 'NHA KHOA MẪU', font: 'Montserrat Black', x: 1500, y: 600, canh: 'center', cao_hoa: 200, mau: '0,80,100,0', ten: 'tên' },
            { viec: 'chu', chu: "Chăm sóc\nnụ cười", font: 'Arial', x: 100, y: 200, co_chu: 300, mau: '#336699' }, { viec: 'elip', x: 2600, y: 900, rong: 200, mau: 'none', vien: '#FF0000', day_vien: 5 })
plate, name, words, ring = layer.shapes
check 'Corel: khung, chữ, elip đúng chỗ, đúng cỡ mm', [plate.x, plate.y, plate.w, plate.h] == [0, 0, 3000, 1200] && [ring.x, ring.y, ring.w, ring.h] == [2600, 900, 200, 200] && page.SizeWidth == 3000, done
check 'Corel: cao_hoa là chiều cao chữ hoa, chữ ở giữa, chân chữ đúng y', near?([name.h, name.x + name.w / 2, name.y], [200, 1500, 600]) && name.Type == 6 && name.story.Font == 'Montserrat Black', [name.x, name.y, name.w, name.h]
check 'Corel: chữ vẫn là chữ, xuống dòng đúng', words.story.Text == "Chăm sóc\rnụ cười" && words.story.Size == 300
check 'Corel: màu CMYK, RGB, viền; khung có màu thì không tự có viền', name.fill.color.Type == 2 && name.fill.color.parts == [0, 80, 100, 0] && words.fill.color.HexValue == '#336699' && ring.fill.Type.zero? && ring.Outline.Width == 5 && ring.Outline.Color.HexValue == '#FF0000' && plate.Outline.Type.zero?
check 'Corel: cả lần gọi là một bước lùi, trả lại đơn vị cũ, cất bản cũ', doc.undo == 1 && doc.depth.zero? && doc.Unit == 1 && Dir.children(ROOM).size == 1 && File.read(File.join(ROOM, Dir.children(ROOM)[0])) == 'bản đầu', [doc.undo, doc.depth, doc.Unit, Dir.children(ROOM)]
read = ask('corel_read')
check 'Corel: đọc lại ra mã, tên, chữ, font, màu', read['so_hinh'] == 4 && read['kho'] == [3000, 1200] && read['hinh'][1].include?('chữ "tên"') && read['hinh'][1].include?('ghi "NHA KHOA MẪU", font Montserrat Black') && read['hinh'][1].include?('CMYK 0,80') && read['hinh'][2].include?("Chăm sóc\nnụ cười"), read['hinh']
check 'Corel: tìm theo chữ, theo tên, một lớp', ask('corel_read', 'tim' => 'NỤ CƯỜI')['so_hinh'] == 1 && ask('corel_read', 'tim' => 'nền')['so_hinh'] == 1 && ask('corel_read', 'lop' => 'Layer 1')['so_hinh'] == 4 && refused { ask('corel_read', 'lop' => 'Không có') }.to_s.include?('không có lớp')
before = layer.shapes.size
said = refused { edit({ viec: 'chu', chu: 'A', font: 'Font Lạ', x: 0, y: 0, cao_hoa: 50 }) }
check 'Corel: máy thiếu font thì báo, không vẽ font khác, không để sót chữ đo', said.include?('không có font "Font Lạ"') && layer.shapes.size == before, said
edit({ viec: 'chu', chu: 'TO', font: 'Arial', x: 0, y: 5000, cao_hoa: 2000, ten: 'to' })
big = layer.shapes.last
check 'Corel: chữ cao hơn mức Corel cho thì kéo to, vẫn là chữ', big.Type == 6 && near?([big.h, big.y], [2000, 5000]), [big.h, big.y]
edit({ viec: 'xoa', hinh: ['to'] })
edit({ viec: 'chu', chu: 'Tủ bếp', font: 'VNI-Times', x: 0, y: 2000, co_chu: 100, ten: 'vni' })
vni = layer.shapes.last
check 'Corel: font VNI thì ghi mã VNI, đọc ra lại tiếng Việt', vni.story.Text == 'Tuû beáp' && ask('corel_read', 'tim' => 'tủ bếp')['hinh'][0].include?('Tủ bếp')
edit({ viec: 'sua_chu', hinh: ['vni'], font: 'Arial' })
check 'Corel: đổi VNI qua font thường thì chữ không vỡ', vni.story.Text == 'Tủ bếp' && vni.story.Font == 'Arial', vni.story.Text
check 'Corel: đổi qua font không có thì giữ font cũ', refused { edit({ viec: 'sua_chu', hinh: ['vni'], font: 'Lạ', chu: 'x' }) } && vni.story.Text == 'Tủ bếp' && vni.story.Font == 'Arial'
edit({ viec: 'xoa', hinh: ['vni'] }, { viec: 'duong', duong: 'M0 1300 L100 1300 C150 1300 150 1400 100 1400 Z', vien: '#000000', ten: 'nét' })
line = layer.shapes.last.curve.paths[0]
check 'Corel: đường SVG thành đường Corel, điểm lái đúng chỗ, khép kín', line.points == [[0, 1300], [100, 1300], [100, 1400], [0, 1300]] && line.kinds[1] == [[150, 1300], [150, 1400]] && line.Closed || line.points.first(3) == [[0, 1300], [100, 1300], [100, 1400]] && line.kinds[1] == [[150, 1300], [150, 1400]] && line.Closed, [line.points, line.kinds]
edit({ viec: 'dat', hinh: ['nét'], x: 500, y: 100, rong: 200 }, { viec: 'doi', hinh: ['nét'], dx: 10, dy: -5 })
shape = layer.shapes.last
check 'Corel: đặt vào chỗ, giữ tỷ lệ, dời', near?([shape.x, shape.y, shape.w, shape.h], [510, 95, 200, 200]), [shape.x, shape.y, shape.w, shape.h]
copies = edit({ viec: 'chep', hinh: ['nét'], so: 3, dx: 300 })
check 'Corel: chép ba bản cách đều', layer.shapes.last(3).map(&:x) == [810, 1110, 1410] && copies[0].include?('bản mới'), copies
ids = layer.shapes.last(3).map { |one| one.StaticID.to_s }
edit({ viec: 'nhom', hinh: ids, ten: 'cụm' })
check 'Corel: nhóm, đọc hình trong nhóm, bỏ nhóm', ask('corel_read', 'hinh' => ['cụm'])['hinh'].size == 4 && edit({ viec: 'bo_nhom', hinh: ['cụm'] })[0].include?(ids[0]) && layer.shapes.last(3).map { |one| one.StaticID.to_s }.sort == ids.sort
edit({ viec: 'khung', x: 0, y: 3000, rong: 100, cao: 100, ten: 'a' }, { viec: 'khung', x: 50, y: 3000, rong: 100, cao: 100, ten: 'b' }, { viec: 'han', hinh: %w[a b], ten: 'gộp' })
check 'Corel: hàn hai hình', layer.shapes.last.w == 150 && layer.shapes.last.Name == 'gộp'
check 'Corel: hai hình không chạm nhau, hay chữ, thì không cắt', refused { edit({ viec: 'giao', hinh: %w[gộp nền] }) }.include?('không chạm') && refused { edit({ viec: 'han', hinh: %w[gộp tên] }) }.include?('thành nét')
edit({ viec: 'vien_ngoai', hinh: ['tên'], cach: 15, mau: '#000000', ten: 'viền chữ' })
around = layer.shapes.find { |one| one.Name == 'viền chữ' }
check 'Corel: viền chạy quanh chữ, nằm dưới chữ, chữ còn nguyên', near?([around.w, around.h], [name.w + 30, name.h + 30]) && layer.shapes.index(around) < layer.shapes.index(name) && name.Type == 6
said = edit({ viec: 'dim', x: 0, y: 0, x2: 3000, y2: 0, cach: -80 }, { viec: 'dim', x: 0, y: 0, x2: 0, y2: 1200, gia_tri: 'doc', cach: -80, ten: 'cao' })
check 'Corel: kích thước ngang, dọc, chỉ ghi số', said[0].end_with?('ghi 3000') && said[1].end_with?('ghi 1200'), said
File.write(File.join(FOLDER, 'logo.svg'), 'hai')
edit({ viec: 'nhap', duong_dan: File.join(FOLDER, 'logo.svg'), x: 50, y: 900, cao: 100, ten: 'logo' })
logo = layer.shapes.last
check 'Corel: nhập file nhiều hình thì gộp nhóm, đặt đúng chỗ', logo.Type == 7 && near?([logo.x, logo.y, logo.w, logo.h], [50, 900, 500, 100]), [logo.x, logo.y, logo.w, logo.h]
said = refused { edit({ viec: 'doi_ten', hinh: ['logo'], ten: 'LOGO' }, { viec: 'xoay', hinh: ['không có'], goc: 5 }, { viec: 'xoa', hinh: ['LOGO'] }) }
check 'Corel: việc giữa chừng lỗi thì nói đã làm tới đâu, không làm tiếp, vẫn đóng bước lùi', said.include?('Việc 2 (xoay)') && said.include?('Đã làm xong 1 việc') && layer.shapes.last.Name == 'LOGO' && doc.depth.zero?, said
logo.Locked = true
check 'Corel: hình khoá thì không sửa', refused { edit({ viec: 'xoa', hinh: ['LOGO'] }) }.include?('khoá')
layer.Editable = false
check 'Corel: lớp khoá thì nói rõ, lớp mới thì tự tạo', refused { edit({ viec: 'khung', x: 0, y: 0, rong: 1, cao: 1 }) }.include?('đang khoá') && edit({ viec: 'khung', x: 0, y: 0, rong: 1, cao: 1, lop: 'Cắt' }) && page.layers.last.Name == 'Cắt'
layer.Editable = true
edit({ viec: 'trang_moi', rong: 500, cao: 300, ten: 'Phương án 2' }, { viec: 'khung', x: 10, y: 20, rong: 100, cao: 50, ten: 'p2' })
two = doc.pages[1].layers.last.shapes[0]
check 'Corel: trang 2 toạ độ vẫn tính từ góc trang', [two.x, two.y] == [1010, 520] && ask('corel_read', 'trang' => 2)['hinh'][0].include?('x 10 y 20'), ask('corel_read', 'trang' => 2)
check 'Corel: trang không có thì báo', refused { ask('corel_read', 'trang' => 9) }.include?('chỉ có 2 trang')
png = ->(found) { data = found['anh'].unpack1('m0'); [data[16, 8].unpack('NN'), data[/vung\0([-\d. ]+)/n, 1].split.map(&:to_f)] }
doc.front = doc.pages[1]
doc.Dirty = false
size, area = png[ask('corel_view', 'trang' => 1)]
check 'Corel: ảnh đúng tỷ lệ trang, xem xong thì về trang cũ, file sạch vẫn sạch, đơn vị trả lại', size == [1400, 560] && area == [0, 0, 3000, 1200] && doc.front == doc.pages[1] && doc.Dirty == false && doc.Unit == 1, [size, area, doc.Dirty, doc.Unit]
size, area = png[ask('corel_view', 'trang' => 1, 'hinh' => ['tên'])]
check 'Corel: phóng gần một hình, có chừa lề', near?([area[1], area[3]], [600 - name.w * 0.05, 200 + name.w * 0.1]) && size[0] == 1400, [size, area]
ENV['VGD_GIA_ANH'] = '0'
check 'Corel: bản xuất ảnh kiểu này không ra tệp thì thử kiểu kia', png[ask('corel_view', 'trang' => 1)][0] == [1400, 560]
ENV['VGD_GIA_ANH'] = '1'
info = ask('corel_info', 'font' => 'montserrat')
check 'Corel: xem file, có bản mấy, trang, lớp, font tìm được', info['ban'].include?('25.2') && info['trang'].size == 2 && info['tep'].end_with?('Hồ sơ/Bảng hiệu.cdr') && info['font'] == ['Montserrat', 'Montserrat Black'] && info['lop'].none? { |one| one.include?('Guides') }, info

out = ->(file) { File.join(FOLDER, file) }
ask('app_save', 'duong_dan' => out['a.pdf'])
ask('app_save', 'duong_dan' => out['b.pdf'], 'trang' => 1, 'thanh_net' => true)
check 'Corel: xuất PDF cả file hoặc một trang, chữ là chữ trừ khi dặn, trả lại cài đặt', JSON.parse(File.read(out['a.pdf'])) == { 'trang' => 0, 'net' => false, 'dang_xem' => 2 } && JSON.parse(File.read(out['b.pdf'])) == { 'trang' => 1, 'net' => true, 'dang_xem' => 1 } && [doc.PDFSettings.PublishRange, doc.PDFSettings.TextAsCurves] == [2, false]
ask('app_save', 'duong_dan' => out['a.svg'], 'trang' => 1)
ask('app_save', 'duong_dan' => out['a.dxf'], 'trang' => 1, 'thanh_net' => true)
svg, dxf = %w[a.svg a.dxf].map { |file| JSON.parse(File.read(out[file])) }
check 'Corel: xuất SVG, DXF đúng bộ lọc, đơn vị mm', svg == { 'loc' => 1345, 'dat' => { 'TextAsCurves' => false, 'Units' => 1, 'EmbedImages' => true, 'EmbedJavaScript' => false } } && dxf == { 'loc' => 1296, 'dat' => { 'TextAsCurves' => true, 'Units' => 3 } }, [svg, dxf]
said = ask('app_save', 'duong_dan' => out['a.png'], 'trang' => 1, 'dpi' => 72)
check 'Corel: xuất PNG đúng dpi', File.binread(out['a.png'])[16, 8].unpack('NN') == [8504, 3402] && said['dpi'] == 72, said
File.write(out['cu.png'], 'cũ')
Gia::CorelDraw::Document.class_eval { alias_method :that, :ExportBitmap; alias_method :nay, :Export; def ExportBitmap(*); raise WIN32OLERuntimeError, 'hỏng'; end; def Export(*); raise WIN32OLERuntimeError, 'hỏng'; end }
check 'Corel: xuất đè mà lỗi thì file cũ còn nguyên, không để lại tệp tạm', refused { ask('app_save', 'duong_dan' => out['cu.png']) }.include?('không xuất được') && File.read(out['cu.png']) == 'cũ' && Dir.children(FOLDER).none? { |file| file.include?('vgd_tam') }
Gia::CorelDraw::Document.class_eval { alias_method :ExportBitmap, :that; alias_method :Export, :nay }
said = ask('app_save', 'duong_dan' => out['ban 17.cdr'], 'doi_cu' => 17)
check 'Corel: lưu cho bản cũ, nói cửa sổ đang mở file mới', File.read(out['ban 17.cdr']) == 'cdr bản 17' && said['cua_so'].include?('ban 17.cdr'), said
ask('app_save')
check 'Corel: lưu vào chính file', doc.Dirty == false && File.read(out['ban 17.cdr']).start_with?('cdr ')
7.times { |i| edit({ viec: 'doi', hinh: ['nền'], dx: 0, dy: 0 }) if (@turn += 1) && doc.front = page }
check 'Corel: mỗi file chỉ giữ 5 bản cất gần nhất, file khác không đụng', Dir.children(ROOM).count { |file| file.start_with?('ban 17_') } == 5 && Dir.children(ROOM).any? { |file| file.start_with?('Bảng hiệu_') }, Dir.children(ROOM)
check 'Corel: mở file mới, tạo file mới', ask('app_open')['tep'].include?('chưa lưu lần nào') && app.docs.size == 2 && refused { edit({ viec: 'doi', hinh: ['1'] }) }.include?('Đang mở nhiều file')
said = ask('corel_edit', 'tep' => app.docs[1].Name, 'cac_viec' => [{ 'viec' => 'khung', 'x' => 0, 'y' => 0, 'rong' => 5, 'cao' => 5 }])
check 'Corel: file chưa lưu lần nào thì nói chưa cất được bản cũ', said['ban_cu'].include?('Ctrl+Z') && refused { ask('app_save', 'tep' => app.docs[1].Name) }.to_s.include?('.cdr'), said
ENV['VGD_GIA_BAN'] = '90'
check 'Corel đang bận mãi thì nói người dùng đóng hộp thoại', refused { ask('corel_info') }.to_s.start_with?('CorelDRAW đang bận')
ENV['VGD_GIA_BAN'] = '0'
open_app('corel')
check 'Corel chưa mở: xem thì chỉ cách mở, app_open thì mở', refused { ask('corel_info') }.to_s.include?('app_open') && ask('app_open')['trang'].size == 1

# ---- Illustrator: chạy đúng mã .jsx trong cây đối tượng giả
def illus(*jobs, **more)
  edit(*jobs, tool: 'illus_edit', **more)
end

FileUtils.rm_rf(Dir.glob("#{ROOM}/*"))
app = open_app('illus', 'Logo.ai')
at = ->(x, y) { [50 + x * 72 / 25.4, 50 + y * 72 / 25.4] }
items = -> { app.see['docs'][0]['lop'].flat_map { |one| one['hinh'] } }
named = ->(name) { items.call.find { |one| one['ten'] == name } }
mm = ->(box) { [(box[0] - 50) / 72 * 25.4, (box[3] - 50) / 72 * 25.4, (box[2] - box[0]) / 72 * 25.4, (box[1] - box[3]) / 72 * 25.4] }
done = illus({ viec: 'kho_trang', rong: 3000, cao: 1200 }, { viec: 'khung', x: 0, y: 0, rong: 3000, cao: 1200, bo: 40, mau: '#FFFFFF', ten: 'nền' },
             { viec: 'chu', chu: 'NHA KHOA', font: 'Montserrat Black', x: 1500, y: 600, canh: 'center', cao_hoa: 200, mau: '0,80,100,0', ten: 'tên' },
             { viec: 'chu', chu: "Chăm sóc\nnụ cười", x: 100, y: 200, co_chu: 300, ten: 'câu' }, { viec: 'elip', x: 2600, y: 900, rong: 200, mau: 'none', vien: '#FF0000', day_vien: 5, ten: 'tròn' })
plate, name, words, ring = %w[nền tên câu tròn].map(&named)
check 'Illustrator: khung, elip đúng chỗ, đúng cỡ mm, khung bo góc', near?(mm[plate['khung']], [0, 0, 3000, 1200]) && near?(mm[ring['khung']], [2600, 900, 200, 200]) && plate['log'][0][0] == 'bo' && done[0].include?('3000 x 1200'), [mm[plate['khung']], done]
check 'Illustrator: chữ hoa cao đúng 200 mm, canh giữa, chân chữ đúng y, đúng font', near?(name['neo'], at[1500, 600]) && near?(name['co'] * 0.716 / 72 * 25.4, 200) && name['font'] == 'Montserrat-Black' && done[2].include?('y 600') && done[2].include?('cao 200'), [name, done[2]]
check 'Illustrator: chữ vẫn là chữ, xuống dòng đúng, chữ đo cỡ đã dọn', words['chu'] == "Chăm sóc\rnụ cười" && items.call.size == 4 && near?(words['co'], 300)
check 'Illustrator: màu CMYK, RGB, viền; hình mới không ăn theo màu đang chọn', name['mau'] == [0, 80, 100, 0] && plate['mau'] == [255, 255, 255] && plate['vien'].nil? && ring['mau'].nil? && ring['vien'] == [255, 0, 0] && near?(ring['day'] / 72 * 25.4, 5), [plate, ring]
check 'Illustrator: cất bản cũ trước khi sửa, tắt hộp hỏi rồi trả lại', Dir.children(ROOM).size == 1 && File.read(File.join(ROOM, Dir.children(ROOM)[0])) == 'bản đầu' && app.see['hien'] == 'DISPLAYALERTS'
read = ask('illus_read')
check 'Illustrator: đọc lại ra mã, tên, chữ, font, chân chữ', read['so_hinh'] == 4 && read['hinh'].any? { |one| one.include?('chữ "tên"') && one.include?('ghi "NHA KHOA", font Montserrat Black') && one.include?('chân chữ 1500, 600') && one.include?('CMYK 0,80,100,0') }, read
check 'Illustrator: tìm theo chữ', ask('illus_read', 'tim' => 'NỤ CƯỜI')['so_hinh'] == 1 && ask('illus_read', 'tim' => 'zzz')['so_hinh'].zero?
check 'Illustrator: thiếu font thì báo, không vẽ', refused { illus({ viec: 'chu', chu: 'A', font: 'Font Lạ', x: 0, y: 0 }) }.include?('không có font "Font Lạ"') && items.call.size == 4
check 'Illustrator: font không có kiểu đậm thì báo', refused { illus({ viec: 'chu', chu: 'A', font: 'VNI-Times', dam: true, x: 0, y: 0 }) }.include?('không có kiểu đậm')
illus({ viec: 'chu', chu: 'TO', font: 'Arial', dam: true, x: 100, y: 5000, cao_hoa: 2000, ten: 'to' })
big = named['to']
check 'Illustrator: chữ lớn hơn 1296 pt thì kéo to, vẫn là chữ, chân chữ đúng chỗ', big['loai'] == 'TextFrame' && big['font'] == 'Arial-BoldMT' && near?(big['neo'], at[100, 5000]) && near?(big['co'] * 0.716 / 72 * 25.4, 2000), big
illus({ viec: 'xoa', hinh: ['to'] }, { viec: 'chu', chu: 'Tủ bếp', font: 'VNI-Times', x: 0, y: 2000, co_chu: 100, ten: 'vni' })
check 'Illustrator: font VNI thì ghi mã VNI, đọc và tìm ra tiếng Việt', named['vni']['chu'] == 'Tuû beáp' && ask('illus_read', 'tim' => 'tủ bếp')['hinh'][0].include?('Tủ bếp') && refused { illus({ viec: 'sua_chu', hinh: ['vni'], font: 'Arial' }) }.include?('khác bảng mã')
illus({ viec: 'sua_chu', hinh: ['vni'], font: 'Arial', chu: 'Tủ áo', co_chu: 50 }, { viec: 'doi_ten', hinh: ['vni'], ten: 'tủ' })
check 'Illustrator: sửa chữ, đổi tên', named['tủ']['chu'] == 'Tủ áo' && named['tủ']['font'] == 'ArialMT' && near?(named['tủ']['co'], 50), named['tủ']
illus({ viec: 'xoa', hinh: ['tủ'] }, { viec: 'duong', duong: 'M0 1300 L100 1300 C150 1300 150 1400 100 1400 L0 1300 Z', ten: 'nét' })
line = named['nét']
check 'Illustrator: đường SVG đúng điểm, đúng tay lái, khép kín, không lặp điểm cuối', line['kin'] && line['diem'].size == 3 && near?(line['diem'][1].flatten, [*at[100, 1300], *at[100, 1300], *at[150, 1300]]) && near?(line['diem'][2].flatten, [*at[100, 1400], *at[150, 1400], *at[100, 1400]]), line
illus({ viec: 'duong', duong: 'M0 0 H10 V10 Z M2 2 H4 V4 Z', mau: '#112233', ten: 'ghép' })
check 'Illustrator: nhiều nét thì thành đường ghép', named['ghép']['loai'] == 'CompoundPathItem' && named['ghép']['con'].size == 2 && named['ghép']['con'].all? { |one| one['mau'] == [17, 34, 51] }
illus({ viec: 'dat', hinh: ['nét'], x: 500, y: 100, rong: 200 }, { viec: 'doi', hinh: ['nét'], dx: 10, dy: -5 }, { viec: 'dat', hinh: ['tên'], x: 1000, y: 50, canh: 'center', cao: 100 })
check 'Illustrator: đặt vào chỗ, giữ tỷ lệ, dời; chữ đặt theo nét chữ', near?(mm[named['nét']['khung']], [510, 95, 200, 200]) && near?(named['tên']['neo'], at[1000, 50]) && near?(named['tên']['co'] * 0.716 / 72 * 25.4, 100) && named['tên']['log'].empty?, [mm[named['nét']['khung']], named['tên']]
said = illus({ viec: 'chep', hinh: ['nét'], so: 3, dx: 300 })
copies = items.call.select { |one| one['ten'] == 'nét' }
check 'Illustrator: chép ba bản cách đều', copies.size == 4 && near?(copies.map { |one| mm[one['khung']][0] }.sort, [510, 810, 1110, 1410]) && said[0].include?('bản mới'), copies.map { |one| mm[one['khung']][0] }
check 'Illustrator: trùng tên thì đòi mã số', refused { illus({ viec: 'xoa', hinh: ['nét'] }) }.include?('4 hình tên')
order = items.call.map { |one| one['ma'] }
ids = copies.last(3).map { |one| one['ma'] }
illus({ viec: 'nhom', hinh: ids.reverse, ten: 'cụm' })
check 'Illustrator: nhóm giữ thứ tự trên dưới, đọc hình trong nhóm, bỏ nhóm', named['cụm']['con'].map { |one| one['ma'] } == order & ids && ask('illus_read', 'hinh' => ['cụm'])['hinh'].size == 4 && illus({ viec: 'bo_nhom', hinh: ['cụm'] })[0].include?(ids[0]) && items.call.map { |one| one['ma'] } == order, [named['cụm'], order, ids, items.call.map { |one| one['ma'] }]
illus({ viec: 'khung', x: 0, y: 3000, rong: 100, cao: 100, ten: 'a' }, { viec: 'khung', x: 50, y: 3000, rong: 100, cao: 100, ten: 'b' }, { viec: 'han', hinh: %w[a b], ten: 'gộp', mau: '#00FF00' })
check 'Illustrator: hàn hai hình', near?(mm[named['gộp']['khung']], [0, 3000, 150, 100]) && named['gộp']['loai'] == 'PathItem' && named['a'].nil? && named['gộp']['mau'] == [0, 255, 0], named['gộp']
illus({ viec: 'khung', x: 0, y: 3000, rong: 60, cao: 60, ten: 'c' }, { viec: 'khung', x: 40, y: 3000, rong: 60, cao: 60, ten: 'd' }, { viec: 'tru', hinh: %w[c d], ten: 'cắt' })
check 'Illustrator: hình đầu là hình bị cắt', near?(mm[named['cắt']['khung']], [0, 3000, 60, 60]), named['cắt']
check 'Illustrator: không chạm nhau, hay chữ, thì không cắt', refused { illus({ viec: 'giao', hinh: %w[gộp ghép] }) }.include?('không chạm') && refused { illus({ viec: 'han', hinh: %w[gộp tên] }) }.include?('thành nét')
before = named['tên']
illus({ viec: 'vien_ngoai', hinh: ['tên'], cach: 15, mau: '#000000', ten: 'viền chữ' })
around = named['viền chữ']
rank = items.call.map { |one| one['ten'] }
check 'Illustrator: viền chạy quanh chữ, nằm dưới chữ, chữ còn nguyên', near?(mm[around['khung']][3], 130) && rank.index('viền chữ') == rank.index('tên') + 1 && named['tên'] == before && around['mau'] == [0, 0, 0] && around['vien'].nil?, [around, rank]
said = illus({ viec: 'dim', x: 0, y: 0, x2: 3000, y2: 0, cach: -80, ten: 'dài' }, { viec: 'dim', x: 0, y: 0, x2: 0, y2: 1200, gia_tri: 'doc', cach: -80, ten: 'cao' }, { viec: 'dim', x: 0, y: 0, x2: 300, y2: 400, gia_tri: 'xien', cach: 20, ten: 'xiên' })
wide, high, slope = %w[dài cao xiên].map(&named)
text = ->(one) { one['con'].find { |inner| inner['loai'] == 'TextFrame' } }
check 'Illustrator: kích thước ngang, dọc, xiên, gom nhóm, chữ quay theo', said.map { |one| one[/ghi (\d+)/, 1] } == %w[3000 1200 500] && text[wide]['log'].empty? && near?(text[high]['log'][0][1], 90) && near?(text[slope]['log'][0][1], 53.13) && near?(mm[wide['con'].find { |one| one['con'].any? }['khung']][1], -80 - 3000 / 110.0 * 0.5), said
File.write(File.join(FOLDER, 'ảnh 50%.png'), 'x')
illus({ viec: 'nhap', duong_dan: File.join(FOLDER, 'logo.svg'), x: 50, y: 900, cao: 100, ten: 'logo' }, { viec: 'nhap', duong_dan: File.join(FOLDER, 'ảnh 50%.png'), x: 10, y: 10, rong: 50, ten: 'ảnh' })
check 'Illustrator: nhập vector, nhúng ảnh, đặt đúng chỗ', near?(mm[named['logo']['khung']], [50, 900, 500, 100]) && named['ảnh']['loai'] == 'RasterItem' && near?(mm[named['ảnh']['khung']], [10, 10, 50, 30]), [named['logo'], named['ảnh']]
illus({ viec: 'xoay', hinh: ['logo'], goc: 30 }, { viec: 'lat', hinh: ['ảnh'], gia_tri: 'ngang' }, { viec: 'kieu', hinh: ['ghép'], mau: '0,0,0,100', trong_suot: 40 }, { viec: 'thu_tu', hinh: ['ghép'], gia_tri: 'duoi' }, { viec: 'doi_lop', hinh: ['ảnh'], lop: 'Ảnh' }, { viec: 'thanh_net', hinh: ['câu'] })
state = app.see['docs'][0]['lop']
check 'Illustrator: xoay, lật, đổi màu, độ trong, thứ tự, lớp, thành nét', named['logo']['log'] == [['xoay', 30]] && named['ảnh']['log'] == [[-100, 100]] && named['ghép']['duc'] == 60 && state.last['hinh'].last['ten'] == 'ghép' && state.first['ten'] == 'Ảnh' && state.first['hinh'][0]['ten'] == 'ảnh' && named['câu']['loai'] == 'GroupItem', state.first
said = refused { illus({ viec: 'doi_ten', hinh: ['logo'], ten: 'LOGO' }, { viec: 'xoay', hinh: ['không có'], goc: 5 }, { viec: 'xoa', hinh: ['LOGO'] }) }
check 'Illustrator: lỗi giữa chừng thì nói đã làm tới đâu, dừng lại', said.include?('Việc 2 (xoay)') && said.include?('Đã làm xong 1 việc') && named['LOGO'], said
count = app.calls
check 'màu, đường viết sai thì báo trước, chưa đụng vào file', refused { illus({ viec: 'doi', hinh: ['LOGO'], dx: 1 }, { viec: 'khung', mau: 'đỏ' }) }.include?('Chưa sửa gì') && app.calls == count + 1
app.set('lock', true)
check 'Illustrator: lớp khoá thì nói rõ', refused { illus({ viec: 'xoa', hinh: ['nền'] }) }.include?('khoá')
app.set('lock', false)
app.set('choose', 'LOGO')
info = ask('illus_info', 'font' => 'mont')
check 'Illustrator: xem file', info['ban'] == 'Illustrator 29.1.0' && info['trang'] == ['1 Artboard 1: 3000 x 1200'] && info['font'] == ['Montserrat Regular', 'Montserrat Black'] && info['dang_chon'][0].include?('LOGO') && info['chua_luu'], info
illus({ viec: 'trang_moi', rong: 500, cao: 300, ten: 'Phương án 2' }, { viec: 'khung', x: 10, y: 20, rong: 100, cao: 50, ten: 'p2' })
check 'Illustrator: trang 2 toạ độ tính từ góc trang 2, đọc đúng hình của trang', ask('illus_read', 'trang' => 2)['hinh'].any? { |one| one.include?('"p2" x 10 y 20') } && ask('illus_read', 'trang' => 1)['hinh'].none? { |one| one.include?('p2') } && refused { ask('illus_read', 'trang' => 5) }.include?('chỉ có 2 trang'), ask('illus_read', 'trang' => 2)
app.set('saved', true)
size, area = png[ask('illus_view', 'trang' => 1)]
now = app.see['docs'][0]
check 'Illustrator: ảnh đúng tỷ lệ trang, xem xong thì trả lại trang, file sạch vẫn sạch', size == [1400, 560] && near?(area, [50, 50 + 1200 * 72 / 25.4, 50 + 3000 * 72 / 25.4, 50]) && now['sach'] && now['dang'] == 1, [size, now['sach'], now['dang']]
boards = now['trang']
size, = png[ask('illus_view', 'trang' => 1, 'hinh' => ['nền'])]
check 'Illustrator: phóng gần thì khung trang trả lại như cũ', size[0] == 1400 && app.see['docs'][0]['trang'] == boards && app.see['docs'][0]['sach']

ask('app_save', 'duong_dan' => out['i.svg'], 'trang' => 1)
ask('app_save', 'duong_dan' => out['i.dxf'], 'thanh_net' => true)
svg, dxf = %w[i.svg i.dxf].map { |file| JSON.parse(File.read(out[file])) }
check 'Illustrator: xuất SVG giữ chữ, DXF mm có nét', svg['font'] == 'SVGFONT' && svg['chu'].positive? && dxf['net'] == true && dxf['don_vi'] == 'Millimeters' && dxf['ty_le'].nil?, [svg, dxf]
said = ask('app_save', 'duong_dan' => out['i.png'], 'trang' => 1, 'dpi' => 72)
check 'Illustrator: xuất PNG đúng dpi', near?(File.binread(out['i.png'])[16, 8].unpack('NN'), [8504, 3402]) && said['dpi'] == 72 && said['chu'].nil?, said
app.set('saved', false)
check 'Illustrator: file chưa lưu mà xuất PDF thì bảo hỏi người dùng, cửa sổ không nhảy', refused { ask('app_save', 'duong_dan' => out['i.pdf']) }.include?('chưa lưu') && app.see['docs'].size == 1
ask('app_save')
ask('app_save', 'duong_dan' => out['i.pdf'], 'trang' => 2)
ask('app_save', 'duong_dan' => out['net.pdf'], 'thanh_net' => true)
pdf, outlined = %w[i.pdf net.pdf].map { |file| JSON.parse(File.read(out[file])) }
now = app.see['docs']
check 'Illustrator: PDF làm trên bản chép, cửa sổ vẫn là file .ai, chữ trong file gốc còn nguyên', pdf['trang'] == '2' && pdf['chu'].positive? && outlined['chu'].zero? && now.size == 1 && now[0]['ten'] == 'Logo.ai' && now[0]['sach'] && named['tên']['loai'] == 'TextFrame', [pdf, outlined, now.map { |one| one['ten'] }]
said = ask('app_save', 'duong_dan' => out['cũ.ai'], 'doi_cu' => 16)
check 'Illustrator: lưu cho bản cũ, bản không có thì báo', JSON.parse(File.read(out['cũ.ai']))['ban'] == 'ILLUSTRATOR16' && said['cua_so'].include?('cũ.ai') && refused { ask('app_save', 'duong_dan' => out['cũ hơn.ai'], 'doi_cu' => 99) }.include?('99'), said
check 'Illustrator: không để lại tệp tạm', Dir.children(FOLDER).none? { |file| file =~ /vgd_tam|ban_chep/ } && Dir.glob(File.join(Dir.tmpdir, 'vgd_2*')).none? { |dir| File.directory?(dir) && Dir.exist?(File.join(dir, 'tep.svg')) }
ENV['VGD_GIA_KHO_LON'] = '1'
app = open_app('illus', 'Lon.ai')
illus({ viec: 'khung', x: 0, y: 0, rong: 1000, cao: 500, ten: 'lớn' })
check 'Illustrator khổ lớn: số vẫn là mm thật', near?(app.see['docs'][0]['lop'][0]['hinh'][0]['khung'], [50, 50 + 50 * 72 / 25.4, 50 + 100 * 72 / 25.4, 50]) && ask('illus_read')['hinh'][0].include?('rộng 1000 cao 500')
ENV['VGD_GIA_KHO_LON'] = nil
ENV['VGD_GIA_DOI_CU'] = '1'
app = open_app('illus', 'Cu.ai')
illus({ viec: 'khung', x: 0, y: 0, rong: 10, cao: 10, ten: 'một' }, { viec: 'khung', x: 20, y: 0, rong: 10, cao: 10 })
ids = ask('illus_read')['hinh'].map { |one| one[/\A\S+/] }
illus({ viec: 'doi', hinh: [ids[1]], dx: 5 })
check 'Illustrator đời cũ không có mã hình: vẫn sửa đúng hình; hình đã dời thì đòi đọc lại; thiếu Pathfinder thì báo', near?(items.call.find { |one| one['ten'] == 'một' }['khung'][0], 50 + 5 * 72 / 25.4) && refused { illus({ viec: 'xoa', hinh: [ids[1]] }) }.include?('Đọc lại') && refused { illus({ viec: 'han', hinh: ['một', ids[0]] }) }.include?('CS6'), ids
ENV['VGD_GIA_DOI_CU'] = nil
open_app('illus')
check 'Illustrator chưa mở: chỉ cách mở, app_open tạo file mới', refused { ask('illus_info') }.to_s.include?('app_open') && ask('app_open')['trang'][0].include?('210 x 297')

# ---- Photoshop
def photo(*jobs, **more)
  edit(*jobs, tool: 'ps_edit', **more)
end

app = open_app('ps', 'Phối cảnh.psd')
layers = -> { app.see['docs'][0]['lop'] }
layer = ->(name) { layers.call.find { |one| one['ten'] == name } }
File.write(File.join(FOLDER, 'cây.png'), 'x')
done = photo({ viec: 'chu', chu: 'PHÒNG KHÁCH', font: 'Montserrat Black', x: 1500, y: 300, canh: 'center', cao_hoa: 100, mau: '#FF8000', ten: 'tiêu đề' },
             { viec: 'khung', x: 100, y: 200, rong: 400, cao: 50, bo: 8, mau: '#112233', ten: 'nền chữ' }, { viec: 'anh', duong_dan: File.join(FOLDER, 'cây.png'), x: 1000, y: 800, cao: 400, ten: 'cây', do_mo: 80, hoa_tron: 'nhan' })
title, plate, tree = ['tiêu đề', 'nền chữ', 'cây'].map(&layer)
check 'Photoshop: chữ hoa cao đúng, chân chữ, canh giữa, màu, font', near?(title['co'] * 0.716, 100) && title['neo'] == [1500, 300] && title['mau'] == [255, 128, 0] && title['font'] == 'Montserrat-Black' && title['kieu'] == 'TEXT', title
check 'Photoshop: hình tô màu, ảnh đặt vào đúng chỗ, độ đục, hoà trộn', plate['khung'] == [100, 200, 500, 250] && plate['log'][0] == ['Rctn', 17, 34, 51, 8] && tree['khung'] == [1000, 800, 1800, 1200] && tree['duc'] == 80 && tree['tron'] == 'BlendMode.MULTIPLY' && tree['kieu'] == 'SMARTOBJECT', [plate, tree]
state = app.see
check 'Photoshop: cả lần gọi là một bước lùi, trả lại đơn vị và hộp hỏi', state['docs'][0]['buoc'] == 1 && state['don_vi'] == %w[CM POINTS] && state['hoi'] == 'ALL', state
read = ask('ps_read')
check 'Photoshop: đọc các lớp', read['so_lop'] == 4 && read['lop'][0].include?('smart object "cây"') && read['lop'][0].include?('độ đục 80%') && read['lop'].last.include?('nền "Background"') && ask('ps_read', 'tim' => 'phòng')['so_lop'] == 1, read
photo({ viec: 'chinh_mau', sang: 20, bao_hoa: -15, am: 30 }, { viec: 'chinh_mau', lop: ['cây'], den: 10, gamma: 1.2, ten: 'cây sáng' })
all = layers.call
part = all.find { |one| one['ten'] == 'cây sáng' }
check 'Photoshop: lớp chỉnh màu nằm trên cùng; chỉnh một lớp thì kẹp vào lớp đó', all.first(3).map { |one| one['ten'] } == ['Ấm, lạnh', 'Sắc, bão hoà', 'Sáng, tương phản'] && part['kep'] && all.index(part) == all.index { |one| one['ten'] == 'cây' } - 1 && part['log'][0]['Adjs'][0]['Inpt'] == [10, 255] && all[2]['log'][0]['Brgh'] == 20, all.map { |one| [one['ten'], one['log']] }
photo({ viec: 'dat', lop: ['cây'], x: 0, y: 0, rong: 400 }, { viec: 'doi', lop: ['cây'], dx: 5, dy: 6 }, { viec: 'xoay', lop: ['cây'], goc: 10 }, { viec: 'chep', lop: ['cây'], dx: 100, ten: 'cây 2' }, { viec: 'loc', lop: ['cây 2'], gia_tri: 'mo', so: 3 }, { viec: 'nhom', lop: ['cây', 'cây 2'], ten: 'cây cối' }, { viec: 'thu_tu', lop: ['cây cối'], gia_tri: 'duoi' })
set = layer['cây cối']
check 'Photoshop: đặt, dời, xoay, chép, lọc, nhóm, đưa xuống dưới mà vẫn trên lớp nền', set['con'].map { |one| one['ten'] } == ['cây 2', 'cây'] && set['con'][1]['khung'] == [5, 6, 405, 206] && set['con'][0]['khung'][0] == 105 && set['con'][0]['log'] == [['mo', 3]] && layers.call[-2]['ten'] == 'cây cối', set
said = refused { photo({ viec: 'doi', lop: ['Background'], dx: 5 }) }
check 'Photoshop: lớp nền thì báo cách làm, không sửa', said.include?('lớp nền') && said.include?('chep')
photo({ viec: 'chep', lop: ['Background'], ten: 'nền 2' }, { viec: 'tach_nen', lop: ['nền 2'] }, { viec: 'sua_chu', lop: ['tiêu đề'], chu: "Phòng\nngủ", font: 'VNI-Times' }, { viec: 'kieu', lop: ['nền chữ'], hien: false }, { viec: 'cat', x: 100, y: 100, rong: 2000, cao: 1000 }, { viec: 'co_anh', rong: 1000 })
check 'Photoshop: tách nền bằng mặt nạ, sửa chữ, ẩn lớp, cắt, đổi cỡ', layer['nền 2']['log'] == [['mặt nạ']] && layer['tiêu đề']['chu'] == L::Fonts.to("Phòng\rngủ", 'VNI-Times') && layer['nền chữ']['hien'] == false && app.see['docs'][0]['co'] == [1000, 500], app.see['docs'][0]['co']
app.set('mode', 'DocumentMode.CMYK')
app.set('bitsPerChannel', 'SIXTEEN')
app.set('w', 3000)
app.set('h', 2000)
app.set('saved', true)
steps_before = app.see['docs'][0]['buoc']
size, = png[ask('ps_view')]
near, area = png[ask('ps_view', 'vung' => [100, 200, 300, 150])]
now = app.see
check 'Photoshop: xem ảnh trên bản tạm, thu nhỏ, phóng gần; file đang mở không bị đụng', size == [1400, 933] && near == [300, 150] && area == [100, 200, 400, 350] && now['docs'].size == 1 && now['docs'][0]['sach'] && now['docs'][0]['buoc'] == steps_before && now['dang'] == 'Phối cảnh.psd', [size, near, area, now['docs'].size]
said = ask('app_save', 'duong_dan' => out['p.jpg'], 'rong' => 1500)
ask('app_save', 'duong_dan' => out['bản 2.psd'])
check 'Photoshop: xuất JPG đúng cỡ, lưu thêm .psd còn lớp, cửa sổ vẫn là file cũ', said['diem_anh'] == '1500 x 1000' && JSON.parse(File.read(out['bản 2.psd']))['lop'] == true && app.see['dang'] == 'Phối cảnh.psd', said
ask('app_save')
check 'Photoshop: lưu vào chính file', File.read(out['Phối cảnh.psd']).start_with?('psd ')
app = open_app('ps', 'ảnh gốc.jpg')
check 'Photoshop: đang mở .jpg thì không lưu đè ảnh gốc', refused { ask('app_save') }.include?('khỏi mất ảnh gốc')
info = ask('ps_info')
check 'Photoshop: xem file', info['kho_anh'] == '3000 x 2000, 72 dpi, RGB' && info['dang_chon'][0].include?('nền') && info['tep'].end_with?('ảnh gốc.jpg'), info
ENV['VGD_GIA_BAN'] = '90'
check 'Photoshop đang bận mãi thì nói đúng tên', refused { ask('ps_info') }.to_s.start_with?('Photoshop đang bận')
ENV['VGD_GIA_BAN'] = '0'

# ---- Archicad
L.load_program('arch')
class L::Archicad
  private

  def running; $arch_running; end
  def pause; $arch_opens&.call; end
  def launch(path); $arch_launched = path; end
end
@program = L::Archicad.new
said = refused { ask('arch_info') }
$arch_running = 'Archicad.exe'
check 'Archicad chưa mở, và đang chạy mà không nghe lệnh, nói khác nhau', said.to_s.include?('chưa mở') && refused { ask('arch_info') }.include?('bản 24 trở xuống'), said
$arch_running = nil
plan = File.join(FOLDER, 'Nhà phố.pln')
File.write(plan, 'bản đầu')
house = ArchicadGia.new(19_725, plan)
arch = ->(name, *jobs) { ask(name, { 'cac_viec' => jobs.map { |viec, given| { 'viec' => viec, 'tham_so' => given.is_a?(String) ? given : JSON.generate(given || {}) } } })['ket_qua'] }
wall = { 'begCoordinate' => { 'x' => 0, 'y' => 0 }, 'endCoordinate' => { 'x' => 5, 'y' => 0 }, 'height' => 3.6 }
last = { 'resultOf' => { 'commandIndex' => 0, 'path' => 'elements[0].elementId' } }
info = ask('arch_info')
check 'Archicad: số bản, Tapir, tên file, tầng', info['ban'].start_with?('Archicad 27') && info['tapir'] == '3.2.0' && info['tep'] == plan && info['tang'][1] == { 'so' => 1, 'ten' => 'Lầu 1', 'cao_do_m' => 3.6 } && info['phan_tu']['tong'].zero? && info['cua_so'] == 'FloorPlan', info
before = Dir.children(ROOM).size
@turn += 1
got = arch.call('arch_edit', ['CreateWalls', { 'wallsData' => [wall] }], ['CreateDoors', { 'doorsData' => [{ 'ownerWallId' => last, 'centerOffset' => 2 }] }])
check 'Archicad: vẽ tường rồi cửa trong một lần, một bước lùi, cất bản cũ', got.size == 2 && house.walls['W-001']['door'] && house.undo == 1 && Dir.children(ROOM).size == before + 1, [got, house.undo]
said = refused { arch.call('arch_edit', ['CreateWalls', { 'wallsData' => [wall] }], ['CreateDoors', { 'doorsData' => [{ 'ownerWallId' => { 'guid' => 'la' }, 'centerOffset' => 2 }] }]) }
check 'Archicad: lỗi giữa chừng thì trả lại như cũ và nói rõ việc nào', said.include?('Việc 2 (CreateDoors)') && said.include?('Chưa đổi gì') && house.walls.size == 1, said
house.tapir = '2.0.0'
house.chunked = true
got = arch.call('arch_edit', ['CreateWalls', { 'wallsData' => [wall] }], ['CreateDoors', { 'doorsData' => [{ 'ownerWallId' => last, 'centerOffset' => 1 }] }], ['ZoomToElements', { 'elements' => [] }])
check 'Archicad, Tapir cũ: làm từng lệnh, vẫn lấy được kết quả việc trước', got.size == 3 && house.walls['W-002']['door']['ownerWallId'] == { 'guid' => 'W-002' } && house.log.last[0] == 'ZoomToElements', got
said = refused { arch.call('arch_edit', ['DeleteElements', { 'elements' => [{ 'elementId' => { 'guid' => 'W-002' } }] }], ['CreateDoors', { 'doorsData' => [{ 'ownerWallId' => { 'guid' => 'W-002' }, 'centerOffset' => 1 }] }]) }
check 'Archicad, Tapir cũ: lỗi thì nói đã làm xong mấy việc', said.include?('Đã làm xong 1 việc') && said.include?('No wall W-002'), said
check 'Archicad: lệnh cần Tapir mới hơn thì nói rõ, chưa gửi chi', refused { arch.call('arch_read', ['GetElementTable', {}]) }.include?('cần Tapir 2.2.0') && house.log.none? { |one, _| one == 'GetElementTable' }
seen = house.log.size
wrong = [refused { arch.call('arch_read', ['DeleteElements', { 'elements' => [] }]) }, refused { arch.call('arch_edit', ['CloseProject', {}]) }, refused { arch.call('arch_edit', ['OpenProject', {}]) }, refused { arch.call('arch_edit', ['ExecuteAppCommand', {}]) }, refused { arch.call('arch_edit', ['CreateWalls', '{hỏng']) }, refused { arch.call('arch_edit') }]
check 'Archicad: đọc thì không sửa được, lệnh ngoài bảng và tham số hỏng bị chặn', wrong.all? && house.log[seen..-1].none? { |one, _| one =~ /Delete|Close|Open|App|Create/ }, wrong
house.tapir = '3.2.0'
check 'Archicad: xem ảnh, cả bản vẽ thì đặt cỡ', ask('arch_view')['kieu'] == 'image/png' && ask('arch_view', 'ca_ban' => true) && house.log.last[1]['width'] == 2000
house.window = '3DModel'
check 'Archicad: 3D trả ảnh jpg, không đổi cỡ cửa sổ', ask('arch_view', 'ca_ban' => true)['kieu'] == 'image/jpeg' && !house.log.last[1].key?('width')
house.busy = true
check 'Archicad đang bận thì nói đúng', refused { ask('arch_info') }.include?('đang bận')
house.busy = false
ask('app_save')
check 'Archicad: lưu vào chính file', File.read(plan) == 'pln 1' && ask('app_path')['tep'] == plan
said = %w[a.pla a.ifc a.png].map { |name| ask('app_save', 'duong_dan' => File.join(FOLDER, name)) }
check 'Archicad: xuất .pla .ifc .png, dự án đang mở giữ nguyên', said.none? { |one| one.key?('dang_mo') } && %w[a.pla a.ifc a.png].all? { |name| File.size?(File.join(FOLDER, name)) }, said
said = ask('app_save', 'duong_dan' => File.join(FOLDER, 'b.pln'))
check 'Archicad: lưu ra .pln khác thì báo dự án đang mở đã là file đó', said['dang_mo'] == File.join(FOLDER, 'b.pln'), said
said = ask('arch_publish', 'bo' => 'bản vẽ a3', 'thu_muc' => File.join(FOLDER, 'Xuat A3'))
check 'Archicad: xuất bộ Publisher, sai tên thì kể các bộ đang có', said['file'] == ['A-01.pdf'] && refused { ask('arch_publish', 'bo' => 'x', 'thu_muc' => File.join(FOLDER, 'y')) }.include?('Bản vẽ A3') && !File.exist?(File.join(FOLDER, 'y')), said
house.team = true
check 'Archicad: Teamwork thì để người dùng tự gửi', refused { ask('app_save') }.include?('Teamwork') && refused { ask('app_path') }.include?('Teamwork')
house.team = false
other = ArchicadGia.new(19_723, nil)
said = refused { ask('arch_edit', 'cac_viec' => [{ 'viec' => 'DeselectAll' }]) }
check 'mở hai Archicad thì phải ghi tên', said.include?('b.pln') && said.include?('Archicad cổng 19723') && ask('arch_info', 'tep' => 'b')['tep'].end_with?('b.pln'), said
other.close
house.tapir = nil
said = ask('arch_info')
check 'chưa có Tapir: vẫn biết số bản, chỉ cách cài, không tự tải', said['tapir'] == 'chưa cài' && said['can_lam'].include?('TapirInstaller_Win.exe') && refused { arch.call('arch_edit', ['CreateWalls', { 'wallsData' => [] }]) }.include?('Nhờ người dùng tự cài'), said
house.tapir = '3.2.0'
house.path = nil
$arch_opens = -> { house.path = plan }
said = ask('app_open', 'duong_dan' => plan)
check 'Archicad: mở file như bấm đúp rồi chờ nghe lệnh, mở sẵn thì thôi', $arch_launched == plan && said['tep'] == plan && ask('app_open', 'duong_dan' => plan)['ghi_chu'].include?('đang mở sẵn'), said
help = ->(**args) { ask('arch_help', args.transform_keys(&:to_s)) }
check 'tra lệnh: kể tên, tìm chữ, xem tham số', help.call['sua'].include?('CreateWalls') && help.call(tim: 'create wall')['lenh'].to_s.include?('CreateWalls') && help.call(lenh: ['CreateWalls'])['lenh'][0]['tham_so'].include?('begCoordinate*: {x*: số, y*: số}') && refused { help.call(lenh: ['CloseProject']) }
list = JSON.parse(File.read(File.expand_path('../app/design/archicad_lenh.json', __dir__), encoding: 'UTF-8'))
check 'bảng lệnh Archicad: không có lệnh ghi file, đóng, mở dự án, chạy lệnh menu', list.size > 200 && list.keys.grep(/Save|PublishPub|Export|Import|IFC|OpenProject|CloseProject|NewProject|Quit|ExecuteAppCommand|ExecuteCommands|Print|Teamwork(?:Send|Receive)|EmbeddedLibrary|AddLibraries/).empty? && list.all? { |name, one| one['sua'] || name =~ /\A(?:Get|Search|Find|Check|Change(?:Selection|Window)|DeselectAll|Highlight|FitInWindow|ZoomTo|ShowElements)/ }, list.keys.grep(/Save|Publish|Export|Import|IFC|Open|Close/)

# ---- khai công cụ, đường dẫn
apps = D::ALL.map(&:new)
corel = apps[0]
def plain?(schema)
  schema['type'].is_a?(String) && !(schema['type'] == 'object' && schema['properties'].to_h.empty?) && schema.fetch('properties', {}).values.all? { |one| plain?(one) } && (schema['type'] != 'array' || plain?(schema['items']))
end
all = apps.flat_map(&:offered) + D.shared(apps)
check 'tham số khai đơn giản để cả ba hãng nhận, tên không trùng', all.all? { |tool| plain?(tool['inputSchema']) && (tool['inputSchema']['required'] - tool['inputSchema']['properties'].keys).empty? } && all.map { |t| t['name'] }.uniq.size == all.size
sizes = apps.map { |one| JSON.generate(one.tools).size }
check 'danh sách công cụ gọn: mỗi phần mềm dưới 5.000 ký tự', sizes.max < 5000, sizes
jobs_in = ->(file) { File.read(File.expand_path("../app/design/#{file}", __dir__), encoding: 'UTF-8')[/^var JOBS = \{.*?^\};/m].scan(/^  (\w+): /).flatten.sort }
check 'việc nào khai cho bot thì chương trình con cũng làm được, và ngược lại', D::Vector::JOBS.sort == jobs_in['illustrator.jsx'] && D::Photoshop::JOBS.sort == jobs_in['photoshop.jsx'] && D::Vector::JOBS.sort == File.read(File.expand_path('../app/design/corel.rb', __dir__))[/def work\(.*?\n      end\n/m].scan(/when (.+?) then/).flat_map { |one| one[0].scan(/'(\w+)'/).flatten }.sort
check 'lưu ra đuôi lạ thì từ chối, giữ trang, dpi', refused { corel.job('app_save', { 'duong_dan' => 'a.exe' }, FOLDER) } && corel.job('app_save', { 'duong_dan' => 'a.png', 'dpi' => 300, 'app' => 'corel', 'la' => 1 }, FOLDER).args == { 'duong_dan' => "#{FOLDER}/a.png", 'dpi' => 300 }, corel.job('app_save', { 'duong_dan' => 'a.png', 'dpi' => 300 }, FOLDER).args
check 'file nhập vào phải có trên máy, đúng loại', refused { corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'khong.svg' }] }, FOLDER) } && refused { corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'a.exe' }] }, FOLDER) } && corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'logo.svg' }] }, FOLDER).reads.size == 1
names = corel.send(:names_in, ['CorelDRAW 2024 (64-Bit) - D:\\Bảng - hiệu\\Yến.cdr*', 'CorelDRAW X7 (64-Bit) - [Untitled-1]', 'CorelDRAW 2024 (64-Bit)', 'Hộp thoại'])
names |= apps[2].send(:names_in, ['Phối cảnh.psd @ 50% (Lớp 1, RGB/8#) *', 'Adobe Photoshop 2025'])
names |= apps[3].send(:names_in, ['Nhà phố.pln - Archicad 27', 'ARCHICAD 26'])
check 'tên file lấy từ tiêu đề cửa sổ Corel, Photoshop, Archicad', names == ['Yến.cdr', 'Untitled-1', 'Phối cảnh.psd', 'Nhà phố.pln'], names
check 'xuất bộ Archicad chỉ vào thư mục chưa có', apps[3].job('arch_publish', { 'bo' => 'a', 'thu_muc' => 'Moi/' }, FOLDER).writes == ["#{FOLDER}/Moi"] && refused { apps[3].job('arch_publish', { 'bo' => 'a', 'thu_muc' => 'Xuat A3' }, FOLDER) }.include?('có rồi') && refused { apps[3].job('arch_publish', { 'bo' => 'a', 'thu_muc' => ' ' }, FOLDER) }

# ---- cả đường đi
class O::App
  def found?; true; end

  def launch(file)
    C::WinProcess.new(%(cmd.exe /d /s /c ""#{shown(RbConfig.ruby)}" -r "#{shown(FAKE)}" "#{shown(File.expand_path('../app/office/noi.rb', __dir__))}" #{id} > "#{shown(file)}" 2> nul"), C::Store.run_dir, true)
  end
end
File.write(File.join(FOLDER, 'x.cdr'), 'bản đầu')
ENV['VGD_GIA_FILE'] = File.join(FOLDER, 'x.cdr')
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
  first = answer.to_h['content'].to_a.first.to_h
  [(first['text'] || first['mimeType']).to_s, answer.to_h['isError']]
end
gate = lambda do |mode, words = ''|
  said_now = words
  number += 1
  tools.gate = C::Gate.new(mode: mode, folder: FOLDER, text: words)
end
gate['acceptEdits']
check 'chưa bật thì không có công cụ, gọi tới thì chỉ chỗ bật', links.offered.none? { |tool| tool['name'] =~ /\A(?:corel|app)_/ } && use['app_open', { 'app' => 'corel' }][0].include?('nút App')
links.turn('corel', true)
links.begin_turn('x')
names = links.offered.map { |tool| tool['name'] }
check 'bật Corel thì chỉ thêm công cụ Corel và phần hướng dẫn vẽ', %w[corel_info corel_edit app_open app_save].all? { |name| names.include?(name) } && names.none? { |name| name.start_with?('office_', 'excel_') } && (C::Parts.needed(links) & %w[phan_ve phan_office]) == ['phan_ve'], names
links.look_only = true
check 'bot điều phối chỉ xem được', links.begin_turn('x').map { |tool| tool['name'] }.grep(/corel|app_/) == %w[corel_info corel_read corel_view app_open]
links.look_only = nil
links.begin_turn('x')
said, wrong = use['corel_info']
check 'chạy qua chương trình con: tiếng Việt còn nguyên', !wrong && said.include?('Hồ sơ/x.cdr') && $asked.empty?, said
square = ->(name) { { 'cac_viec' => [{ 'viec' => 'khung', 'x' => 1, 'y' => 2, 'rong' => 30, 'cao' => 40, 'ten' => name }] } }
said, wrong = use['corel_edit', square['Ô 1']]
check 'Accept edits: vẽ không hỏi, ghi chỗ cất bản cũ', !wrong && $asked.empty? && $notes.size == 1 && $notes[0].include?('sao_luu/Thiet ke') && File.read($notes[0][/cất ở (.+)\z/, 1]) == 'bản đầu', [said, $notes]
check 'xem ảnh trả về ảnh', use['corel_view'][0] == 'image/png'
gate['default']
$allow = false
use['corel_edit', square['Ô 2']]
check 'Manual: hỏi trước mỗi lần sửa; không cho thì không vẽ', $asked.size == 1 && $asked[0][0] == ['sửa file CorelDRAW đang mở'] && !use['corel_read'][0].include?('Ô 2'), $asked
gate['plan']
check 'Plan: xem được, vẽ và lưu thì từ chối', !use['corel_info'][1] && use['corel_edit', square['Ô 3']][0].include?('Plan') && use['app_save', { 'app' => 'corel', 'duong_dan' => 'n.pdf' }][0].include?('Plan')
(C::Gate::MODES.map(&:first) - ['plan', C::FullAccess::MODE]).each do |mode|
  gate[mode]
  use['app_save', { 'app' => 'corel' }]
  first = $asked.dup
  File.write(File.join(FOLDER, 'da co.pdf'), 'cũ')
  use['app_save', { 'app' => 'corel', 'duong_dan' => 'da co.pdf' }]
  check "#{mode}: lưu đè file đang mở, xuất đè file có sẵn đều hỏi, không cho thì thôi", first.size == 1 && first[0][1].join.include?('x.cdr') && $asked.size == 1 && File.read(File.join(FOLDER, 'x.cdr')) == 'bản đầu' && File.read(File.join(FOLDER, 'da co.pdf')) == 'cũ', [first, $asked]
end
gate[C::FullAccess::MODE]
10.times { |i| File.write(File.join(FOLDER, "to #{i}.pdf"), "cũ #{i}") }
said = Array.new(10) { |i| use['app_save', { 'app' => 'corel', 'duong_dan' => "to #{i}.pdf" }] }
kept = C::Stash.list(10).reverse
check 'Toàn quyền: xuất đè 10 file liên tiếp không hỏi câu nào, bản cũ còn đủ', said.none? { |_, wrong| wrong } && $asked.empty? && 10.times.all? { |i| File.read(File.join(FOLDER, "to #{i}.pdf")) != "cũ #{i}" && File.read(C::Stash.copy_of(kept[i])) == "cũ #{i}" }, [said.last, $asked]
$allow = true
gate['acceptEdits']
use['app_save', { 'app' => 'corel', 'duong_dan' => 'da co.pdf' }]
check 'cho lưu đè thì cất bản cũ rồi mới đè', $notes.join.include?('Bản cũ cất ở') && File.read($notes.join[/Bản cũ cất ở (.+)\z/, 1]) == 'cũ' && File.read(File.join(FOLDER, 'da co.pdf')) != 'cũ', $notes
use['app_save', { 'app' => 'corel', 'duong_dan' => 'Xuất/mới.svg' }]
check 'xuất ra file mới trong thư mục dự án thì khỏi hỏi', $asked.empty? && File.size?(File.join(FOLDER, 'Xuất/mới.svg')), $asked
File.write(File.join(HOME_DIR, 'ngoai.svg'), 'x')
use['corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => File.join(HOME_DIR, 'ngoai.svg') }] }]
check 'nhập file ngoài thư mục dự án thì hỏi', $asked.size == 1 && $asked[0][0] == [C::PanelTools::READING], $asked
check 'office_save không dùng cho Corel được', use['office_save', { 'app' => 'corel' }][1] == true
links.turn('illus', true)
links.turn('ps', true)
links.begin_turn('x')
check 'bật thêm Illustrator, Photoshop: công cụ chung chỉ một bộ, hướng dẫn đủ phần', links.offered.map { |tool| tool['name'] }.tally.values.uniq == [1] && links.offered.find { |tool| tool['name'] == 'app_save' }['inputSchema']['properties']['app']['enum'] == %w[corel illus ps] && (C::Parts.needed(links) - ['phan_chung']) == %w[phan_ve phan_ps]
%w[illus ps].each do |id|
  gate['acceptEdits']
  said, wrong = use["#{id}_info"]
  check "#{id}: chạy qua chương trình con thật", !wrong && said.include?('Hồ sơ/x.cdr') && use["#{id}_view"][0] == 'image/png', said
  gate['plan']
  check "#{id}: Plan thì không sửa", use["#{id}_edit", { 'cac_viec' => [{ 'viec' => 'xoa' }] }][0].include?('Plan')
  links.turn(id, false)
end
links.turn('arch', true)
links.begin_turn('x')
gate['acceptEdits']
said, wrong = use['arch_info']
check 'Archicad: chạy qua chương trình con thật, có phần hướng dẫn riêng', !wrong && said.include?('Hồ sơ/Nhà phố.pln') && C::Parts.needed(links).include?('phan_arch') && use['arch_help'][0].include?('CreateWalls') && $asked.empty?, said
gate['default']
$allow = false
use['arch_edit', { 'cac_viec' => [{ 'viec' => 'CreateWalls', 'tham_so' => JSON.generate('wallsData' => [wall]) }] }]
check 'Archicad, Manual: hỏi trước khi vẽ, không cho thì thôi', $asked.size == 1 && $asked[0][0] == ['sửa dự án Archicad đang mở'] && house.walls.size == 1, $asked
gate['acceptEdits']
use['app_save', { 'app' => 'arch' }]
check 'Archicad: lưu đè thì hỏi', $asked.size == 1 && $asked[0][1].join.include?('Nhà phố.pln'), $asked
$allow = true
use['arch_publish', { 'bo' => 'Bản vẽ A3', 'thu_muc' => 'Bộ in' }]
check 'Archicad: xuất vào thư mục mới trong dự án thì khỏi hỏi', $asked.empty? && File.exist?(File.join(FOLDER, 'Bộ in/A-01.pdf')), $asked
gate['plan']
check 'Archicad, Plan: xem được, sửa và xuất thì không', use['arch_read', { 'cac_viec' => [{ 'viec' => 'GetStories' }] }][0].include?('Trệt') && use['arch_edit', { 'cac_viec' => [{ 'viec' => 'DeselectAll' }] }][0].include?('Plan') && use['arch_publish', { 'bo' => 'Bản vẽ A3', 'thu_muc' => 'Khac' }][0].include?('Plan')
links.turn('arch', false)
house.close
links.turn('corel', false)
check 'tắt là đóng chương trình con', links.of('corel').instance_variable_get(:@process).nil?
links.shutdown

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit($bad.zero? ? 0 : 1)
