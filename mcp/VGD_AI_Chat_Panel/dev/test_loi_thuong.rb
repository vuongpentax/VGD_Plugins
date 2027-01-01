# encoding: UTF-8
# Phần không cần mở khung chat của lệnh điện thoại: câu nào được tính là lệnh (app/phone/loi_thuong.rb), chữ kể hạn mức (app/han_muc.rb), tìm Google Drive và chép file (app/chuyen_file.rb).
#   ruby mcp/VGD_AI_Chat_Panel/dev/test_loi_thuong.rb
require 'tmpdir'
require 'fileutils'
HOME_DIR = File.realpath(Dir.mktmpdir).tr('\\', '/')
ENV['LOCALAPPDATA'] = File.join(HOME_DIR, 'AppData/Local')
ENV['APPDATA'] = File.join(HOME_DIR, 'AppData/Roaming')
ENV['USERPROFILE'] = HOME_DIR
FileUtils.mkdir_p([ENV['LOCALAPPDATA'], ENV['APPDATA']])
APP = File.expand_path('../app', __dir__)
CHAT = File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat', __dir__)
require File.join(APP, 'ui.rb')
unless RUBY_PLATFORM.match?(/mingw|mswin/)
  require File.join(CHAT, 'win_process.rb')
  require File.join(__dir__, 'win_process_linux.rb')
end
File.read(File.join(CHAT, 'main.rb'), encoding: 'UTF-8')[/CODE_FILES = %w\[([^\]]+)\]/, 1].split.each { |name| require File.join(CHAT, "#{name}.rb") }
%w[phone/loi_thuong han_muc chuyen_file].each { |name| require File.join(APP, "#{name}.rb") }
Plain = VGD::AiChat::PhoneLink::Plain
Quota = VGD::AiChat::Quota
Courier = VGD::AiChat::Courier

$bad = 0
def check(name, ok, detail = nil)
  puts "#{ok ? 'OK  ' : 'HỎNG'} #{name}#{" #{detail.inspect}" unless ok}"
  $bad += 1 unless ok
end

# ---- lời thường
ORDERS = { 'hanmuc' => ['còn bao nhiêu hạn mức', 'Kiểm tra hạn mức', 'con bao nhieu han muc?', 'hạn mức Claude còn bao nhiêu em', 'em ơi còn hạn mức không', 'xem hạn mức tuần nhé', 'hết hạn mức chưa', 'cho anh xem hạn mức'],
           'trangthai' => ['máy đang làm gì rứa', 'đang làm tới đâu rồi', 'trạng thái'], 'chup' => ['chụp màn hình', 'cho anh xem màn hình', 'chup man hinh di'], 'mo' => ['mở app', 'mở phần mềm'], 'app' => ['tắt app'],
           'gui' => ['gửi file', 'gửi file cho anh', 'gửi file về điện thoại', 'gui file qua tele', 'gửi file cho khách'], 'quyen' => ['đổi quyền'], 'model' => ['đổi model'], 'moi' => ['chat mới', 'mở chat mới'],
           'rutgon' => ['rút gọn', 'rút gọn đoạn chat'], 'nhatky' => ['xem nhật ký'] }.freeze
missed = ORDERS.flat_map { |order, texts| texts.reject { |text| Plain.order(text) == [order, ''] } }
check 'câu ngắn đúng nghĩa một lệnh thì nhận, gõ không dấu cũng nhận', missed.empty?, missed.map { |text| [text, Plain.order(text)] }
check 'mở đúng tên phần mềm, tên hay gọi', { 'mở Photoshop' => 'ps', 'mo sketchup' => 'su', 'mở 3ds Max đi' => 'max', 'mở cad' => 'cad', 'mở WordCraft' => 'wordcraft', 'mở CorelDRAW' => 'corel' }.all? { |text, id| Plain.order(text) == ['mo!', id] }
check 'gửi đúng tên file', Plain.order('gửi file Mặt bằng tầng 1.pdf cho anh') == ['gui', 'mặt bằng tầng 1.pdf'], Plain.order('gửi file Mặt bằng tầng 1.pdf cho anh')
work = ['mở SketchUp rồi dựng tủ bếp', 'mở file tủ bếp rồi sửa', 'mở cửa tủ ra 90 độ', 'mở cửa', 'làm bảng hạn mức vật tư', 'tạo hạn mức chi phí', 'rút gọn lời thuyết minh', 'chụp phối cảnh phòng khách', 'gửi bảng vật tư qua Excel', 'gửi mail cho khách',
        'dựng lại', 'dung lai', 'đúng', 'dung', 'đổi model tủ thành cánh kính', 'đổi quyền sở hữu', "còn bao nhiêu hạn mức\ndựng tủ", 'tắt đèn', 'chat mới có gì hay', 'xong chưa', 'dừng', 'ok', '', 'còn bao nhiêu tấm ván', 'xem nhật ký công trình']
eaten = work.select { |text| Plain.order(text) }
check 'lời giao việc, lời trả lời bot thì không nuốt', eaten.empty?, eaten.map { |text| [text, Plain.order(text)] }
check 'dừng, xong chưa: chỉ khi bot đang làm; không dấu thì "dung lai" có thể là dựng lại', Plain.order('Dừng lại!', true) == ['dung', ''] && Plain.order('xong chưa em', true) == ['trangthai', ''] && Plain.order('dung lai', true).nil? && Plain.order('đúng', true).nil?

# ---- hạn mức
now = Time.now.to_i
value = { 'name' => 'Claude', 'at' => now, 'windows' => [{ 'minutes' => 300, 'used' => 37, 'resets' => now + 90 }, { 'minutes' => 10_080, 'used' => 104, 'resets' => now + 5 * 86_400 }] }
late = Time.at(now + 5 * 86_400)
check 'ghi phần còn lại, giờ mở lại, ngày khác thì có ngày', Quota.lines(value)[0..1] == ["5 giờ: còn 63%, mở lại lúc #{Quota.clock(now + 90)}", "Tuần: còn 0%, mở lại lúc #{late.strftime('%H:%M')} ngày #{late.day}/#{late.month}"], Quota.lines(value)
check 'qua giờ mở lại thì số cũ không tính', Quota.lines(value.merge('windows' => [{ 'minutes' => 300, 'used' => 99, 'resets' => now - 60 }]))[0].include?('đã mở lại lúc') && Quota.brief(value.merge('windows' => [{ 'minutes' => 300, 'used' => 99, 'resets' => now - 60 }])).nil?
check 'hãng chỉ đưa chữ thì giữ nguyên chữ', Quota.lines('name' => 'Gemini', 'text' => "Flash 61%\nPro 20%", 'at' => now)[0..1] == ['Flash 61%', 'Pro 20%'] && Quota.lines('name' => 'Gemini') == []

# ---- Drive ở đâu
def folder(*parts)
  File.join(HOME_DIR, *parts).tap { |dir| FileUtils.mkdir_p(dir) }
end
disks = []
Courier.volumes = -> { disks }
Courier.space = ->(_) { 10**12 }
look = lambda { Courier.forget; [Courier.drive, Courier.choices] }
check 'máy không có Drive', look.call == [nil, []], look.call
stream = folder('G', 'My Drive')
disks = [[folder('G'), 'Google Drive'], [folder('D'), 'Data']]
check 'ổ ảo của Drive thì chắc', look.call == [stream, [stream]], look.call
mirror = folder('My Drive')
check 'thư mục chỉ giống tên thì không tự dùng, chỉ đưa ra để chọn', look.call == [stream, [stream, mirror]], look.call
File.binwrite(File.join(mirror, 'desktop.ini'), "\uFEFF[.ShellClassInfo]\r\nIconResource=C:\\Program Files\\Google\\Drive File Stream\\1\\GoogleDriveFS.exe,26\r\n".encode('UTF-16LE'))
check 'hai Drive thì phải hỏi', look.call[0].nil? && look.call[1].size == 2, look.call
disks = [[folder('D'), 'Data']]
check 'thư mục chép về máy có dấu của Drive thì chắc', look.call[0] == mirror, look.call
Courier.choose("#{stream.tr('/', '\\')}\\")
check 'đã chọn thì nhớ', Courier.drive == stream && Courier.chosen?, Courier.drive
FileUtils.rm_rf(stream)
check 'chỗ đã chọn mất thì tìm lại', look.call[0] == mirror, look.call

# ---- file nào vừa làm ra
room = folder('Hồ sơ')
old = File.join(room, 'cũ.pdf')
File.write(old, 'x')
File.utime(Time.now - 900, Time.now - 900, old)
outside = File.join(folder('Chỗ khác'), 'ảnh mẫu.png')
[outside, File.join(room, 'a.skp'), File.join(room, 'a.skb'), File.join(room, '~$b.docx'), File.join(folder('Hồ sơ', 'Ảnh'), 'b.png'), File.join(folder('Hồ sơ', 'x', 'y'), 'sau.pdf')].each { |file| File.write(file, 'x') }
File.write(File.join(room, 'trong.pdf'), '')
own = File.join(VGD::AiChat::Store.root, 'chats')
FileUtils.mkdir_p(own)
File.write(File.join(own, 'x.txt'), 'x')
found = Courier.fresh(["Xong, ảnh ở #{outside}, bản cũ `#{old}`, nhật ký #{own}/x.txt."], [room], Time.now - 60)
check 'chỉ file được ghi trong lúc làm, đúng loại; file đưa khách đứng trước', found.map { |file| File.basename(file) }.sort == ['a.skp', 'b.png', 'ảnh mẫu.png'] && File.basename(found.last) == 'a.skp', found
check 'file của khung chat, file trống, loại lạ thì không gửi', [File.join(own, 'x.txt'), File.join(room, 'trong.pdf'), File.join(room, 'a.skb'), File.join(room, 'không có.pdf')].all? { |file| Courier.refuse(file) } && Courier.refuse(old).nil?

# ---- chép
def copied(file, base)
  said = nil
  Courier.copy(file, base) { |found| said = found }
  60.times { break if said; sleep 0.1; UI.run_timers }
  said
end
if UI.respond_to?(:run_timers)
  place = File.join(mirror, 'GUI KHACH')
  first = copied(old, mirror)
  File.write(old, 'bản hai')
  second = copied(old, place)
  check 'chép vào GUI KHACH, trùng tên thì thêm số, không lồng hai GUI KHACH', [first, second].map { |one| one['tep'] } == [File.join(place, 'cũ.pdf'), File.join(place, 'cũ (2).pdf')] && File.read(first['tep']) == 'x' && File.read(old, encoding: 'UTF-8') == 'bản hai', [first, second]
  check 'đúng bản đã có thì thôi', copied(old, mirror) == { 'tep' => second['tep'], 'san' => true }
  Courier.space = ->(_) { Courier::RESERVE }
  File.write(old, 'bản ba')
  check 'gần hết chỗ thì không chép, nói rõ', copied(old, mirror)['loi'].to_s.include?('chỉ còn trống') && Dir.children(place).sort == ['cũ (2).pdf', 'cũ.pdf'], Dir.children(place)
end

FileUtils.rm_rf(HOME_DIR)
puts $bad.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$bad} LỖI"
exit 1 unless $bad.zero?
