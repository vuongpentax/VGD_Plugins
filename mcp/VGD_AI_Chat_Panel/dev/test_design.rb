# encoding: UTF-8
# CorelDRAW trong bong bóng chung, với phần mềm giả (corel_gia.rb): phần tính của app/design, khai công cụ, hỏi phép, chạy qua chương trình con noi.rb thật.
#   ruby mcp/VGD_AI_Chat_Panel/dev/test_design.rb      Phần mềm thật thì phải thử trên máy có cài.
require 'json'
require 'rbconfig'
require 'tmpdir'
require 'fileutils'
HOME_DIR = File.realpath(Dir.mktmpdir).tr('\\', '/')
ENV['LOCALAPPDATA'] = File.join(HOME_DIR, 'du_lieu')
ENV['USERPROFILE'] = File.join(HOME_DIR, 'nha')
FAKE = File.join(__dir__, 'corel_gia.rb')
require File.expand_path('../../../plugins/VGD_AI_Chat/dev/fake_sketchup.rb', __dir__)
VGD::AiChat.send(:remove_const, :WinProcess)
load File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
load File.join(__dir__, 'win_process_linux.rb') unless RUBY_PLATFORM.match?(/mingw|mswin/)
%w[craft craft_kits office design apps parts panel_tools].each { |name| require File.expand_path("../app/#{name}.rb", __dir__) }
require FAKE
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

def edit(*jobs, **more)
  ask('corel_edit', { 'cac_viec' => jobs.map { |job| job.transform_keys(&:to_s) } }.merge(more.transform_keys(&:to_s)))['ket_qua']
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
check 'việc nào khai cho bot thì chương trình con cũng làm được, và ngược lại', D::Vector::JOBS.sort == File.read(File.expand_path('../app/design/corel.rb', __dir__))[/def work\(.*?\n      end\n/m].scan(/when (.+?) then/).flat_map { |one| one[0].scan(/'(\w+)'/).flatten }.sort
check 'lưu ra đuôi lạ thì từ chối, giữ trang, dpi', refused { corel.job('app_save', { 'duong_dan' => 'a.exe' }, FOLDER) } && corel.job('app_save', { 'duong_dan' => 'a.png', 'dpi' => 300, 'app' => 'corel', 'la' => 1 }, FOLDER).args == { 'duong_dan' => "#{FOLDER}/a.png", 'dpi' => 300 }, corel.job('app_save', { 'duong_dan' => 'a.png', 'dpi' => 300 }, FOLDER).args
check 'file nhập vào phải có trên máy, đúng loại', refused { corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'khong.svg' }] }, FOLDER) } && refused { corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'a.exe' }] }, FOLDER) } && corel.job('corel_edit', { 'cac_viec' => [{ 'viec' => 'nhap', 'duong_dan' => 'logo.svg' }] }, FOLDER).reads.size == 1
names = corel.send(:names_in, ['CorelDRAW 2024 (64-Bit) - D:\\Bảng - hiệu\\Yến.cdr*', 'CorelDRAW X7 (64-Bit) - [Untitled-1]', 'CorelDRAW 2024 (64-Bit)', 'Hộp thoại'])
check 'tên file lấy từ tiêu đề cửa sổ Corel', names == ['Yến.cdr', 'Untitled-1'], names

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
C::Gate::MODES.map(&:first).reject { |mode| mode == 'plan' }.each do |mode|
  gate[mode]
  use['app_save', { 'app' => 'corel' }]
  first = $asked.dup
  File.write(File.join(FOLDER, 'da co.pdf'), 'cũ')
  use['app_save', { 'app' => 'corel', 'duong_dan' => 'da co.pdf' }]
  check "#{mode}: lưu đè file đang mở, xuất đè file có sẵn đều hỏi, không cho thì thôi", first.size == 1 && first[0][1].join.include?('x.cdr') && $asked.size == 1 && File.read(File.join(FOLDER, 'x.cdr')) == 'bản đầu' && File.read(File.join(FOLDER, 'da co.pdf')) == 'cũ', [first, $asked]
end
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
links.turn('corel', false)
check 'tắt là đóng chương trình con', links.of('corel').instance_variable_get(:@process).nil?
links.shutdown

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit($bad.zero? ? 0 : 1)
