# encoding: UTF-8
# Luật của bảng chia việc (app/jobs.rb): bảng hợp lệ, ai chờ ai, phiếu số liệu, việc làm theo số cũ. Chạy: ruby dev/test_bang_viec.rb
require 'json'
require 'digest'
require 'securerandom'
require 'tmpdir'

module VGD
  module AiChat
    class Links
      NAMES = { 'su' => 'SketchUp', 'max' => '3ds Max', 'cad' => 'AutoCAD', 'excel' => 'Excel' }.freeze
    end
  end
end
require File.join(__dir__, '..', 'app', 'jobs.rb')
Jobs = VGD::AiChat::Jobs
NAMES = VGD::AiChat::Links::NAMES

$bad = 0
def check(name, fine, more = nil)
  puts "#{fine ? 'OK  ' : 'FAIL'} #{name}#{" #{more.inspect}" unless fine}"
  $bad += 1 unless fine
end

def refused(name, words, &block)
  block.call
  check(name, false, 'không bị từ chối')
rescue Jobs::Bad => e
  check(name, e.message.include?(words), e.message)
end

def job(so, app = 'su', cho: [], giao: [], lam: 'làm', file: '', ten: "việc #{so}")
  { 'so' => so, 'ten' => ten, 'phan_mem' => app, 'file' => file, 'lam' => lam, 'cho' => cho, 'giao' => giao.map { |name, unit| { 'ten' => name, 'don_vi' => unit } } }
end

def board(*jobs)
  Jobs.new(Jobs.blank).tap { |made| made.plan(jobs, NAMES) { nil } }
end

def go(made)
  made.approve
  made.running = true
  made
end

def numbers(made)
  made.ready.map { |one| one['so'] }
end

# ---- bảng hợp lệ
refused('phần mềm lạ', 'chưa dùng được') { board(job(1, 'word')) }
refused('chờ việc không có', 'không có trong bảng') { board(job(1, cho: [5])) }
refused('chờ vòng tròn', 'vòng tròn') { board(job(1, cho: [2]), job(2, cho: [1])) }
refused('trùng số', 'trùng') { board(job(1), job(1)) }
refused('quá nhiều việc', 'từ 1 tới') { board(*(1..9).map { |so| job(so) }) }
refused('bảng trống', 'từ 1 tới') { board }
refused('thiếu lời giao', 'thiếu ten hoặc lam') { board(job(1, lam: ' ')) }
refused('số phải giao mà thiếu đơn vị', 'đơn vị') { board(job(1, giao: [['Dài', '']])) }
refused('chưa rõ cửa sổ', 'Việc 1: mở hai file') { Jobs.new(Jobs.blank).plan([job(1)], NAMES) { 'mở hai file' } }

# ---- tới lượt ai
made = board(job(1, giao: [['Dài', 'mm']]), job(2, 'max', cho: [1]), job(3, 'cad'), job(4, 'excel'))
check('chưa bấm Chạy thì không việc nào chạy', numbers(made).empty? && made.draft? && !made.moving?)
made.running = true
check('đang chạy mà chưa duyệt cũng không', numbers(made).empty?)
go(made)
check('hai việc cùng lúc, việc chờ thì chưa', numbers(made) == [1, 3], numbers(made))
made.find(1)['state'] = made.find(3)['state'] = 'lam'
check('đủ hai việc rồi thì thôi', numbers(made).empty?)
made.find(3)['state'] = 'hong'
made.find(3)['loi'] = 'x'
check('hỏng một việc thì việc không dính vẫn chạy', numbers(made) == [4])
made.find(4)['state'] = 'xong'
check('việc 2 chờ số liệu của việc 1', made.said(made.find(2)) == 'chờ số liệu của việc 1', made.said(made.find(2)))
made.find(1)['state'] = 'hong'
check('việc nó chờ bị hỏng thì đứng lại, không có gì tự chạy', numbers(made).empty? && !made.moving? && !made.over? && made.said(made.find(2)).include?('đứng lại vì việc 1'))
made.again(made.find(1))
check('làm lại thì chạy tiếp', numbers(made) == [1] && made.moving?)

# ---- phiếu số liệu
one = board(job(1, giao: [['Dài tủ', 'mm'], ['Số cánh', 'không']])).find(1)
row = ->(ten, gia_tri, don_vi) { { 'ten' => ten, 'gia_tri' => gia_tri, 'don_vi' => don_vi } }
refused('phiếu thiếu số', 'còn thiếu: Số cánh') { Jobs.sheet(one, { 'phieu' => [row['Dài tủ', '2400', 'mm']] }, 'a.skp') }
refused('sai đơn vị', 'Dài tủ phải là mm') { Jobs.sheet(one, { 'phieu' => [row['Dài tủ', '2.4', 'm'], row['Số cánh', '4', 'không']] }, 'a.skp') }
refused('không có đơn vị', 'thiếu tên, giá trị hoặc đơn vị') { Jobs.sheet(one, { 'phieu' => [row['Dài tủ', '2400', ''], row['Số cánh', '4', 'không']] }, 'a.skp') }
refused('file không có thật', 'Không thấy file') { Jobs.sheet(one, { 'phieu' => [row['dài  TỦ', '2400', 'MM'], row['Số cánh', '4', 'không']], 'tep' => ['Z:/khong/co.xlsx'] }, 'a.skp') }
good = Jobs.sheet(one, { 'phieu' => [row['dài  TỦ', '2400', 'MM'], row['Số cánh', '4', 'không']], 'tom_tat' => "xong\nrồi" }, 'a.skp')
check('phiếu đủ thì nhận, ghi file nguồn', good['phieu'][0]['tep'] == 'a.skp' && good['tom_tat'] == 'xong rồi', good)

# ---- giao cho việc sau, số cũ
made = go(board(job(1, giao: [['Dài', 'mm']]), job(2, 'max', cho: [1])))
sheet = ->(so) { Jobs.sheet(made.find(1), { 'phieu' => [row['Dài', so, 'mm']] }, 'a.skp') }
made.done(made.find(1), sheet['2400'])
check('việc sau nhận nguyên phiếu', numbers(made) == [2] && made.handed(made.find(2)).include?('- Dài: 2400 mm (a.skp)'), made.handed(made.find(2)))
made.done(made.find(2), Jobs.sheet(made.find(2), {}, 'b.max'))
check('xong hết', made.over? && !made.moving?)
made.done(made.find(1), sheet['2400'])
check('đo lại vẫn số đó thì việc sau còn đúng', made.said(made.find(2)) == 'xong')
made.done(made.find(1), sheet['2600'])
check('đo lại ra số khác thì việc sau bị báo làm theo số cũ', made.said(made.find(2)) == 'xong, nhưng làm theo số cũ')
again = Jobs.new(JSON.parse(JSON.generate(made.data)))
check('cất ra tệp đọc lại vẫn vậy', again.said(again.find(2)) == 'xong, nhưng làm theo số cũ' && again.over?)

# ---- sửa bảng
made = board(job(1))
seen = made.stamp
made.list.first['state'] = 'xong'
check('dấu của bảng không đổi khi chỉ đổi tình trạng', made.stamp == seen)
made.plan([job(1, lam: 'khác')], NAMES) { nil }
check('đổi lời giao thì dấu đổi, lần bấm Chạy cho bảng cũ không tính', made.stamp != seen)
made = go(board(job(1, giao: [['Dài', 'mm']]), job(2, 'max', cho: [1]), job(3, 'cad')))
made.find(1)['state'] = 'lam'
refused('đổi việc đang làm', 'Việc 1 đang làm') { made.plan([job(1, lam: 'khác'), job(2, 'max', cho: [1]), job(3, 'cad')], NAMES) { nil } }
refused('bỏ việc đang làm', 'job_stop') { made.plan([job(3, 'cad')], NAMES) { nil } }
made.plan([job(1, giao: [['Dài', 'mm']]), job(2, 'max', cho: [1], lam: 'khác'), job(3, 'cad')], NAMES) { nil }
check('chỉ việc vừa đổi phải duyệt lại', made.list.map { |x| x['duyet'] } == [true, false, true] && made.find(1)['state'] == 'lam' && made.draft?)
made.find(1)['state'] = 'xong'
check('việc chưa duyệt lại thì không chạy dù đã tới lượt', numbers(made) == [3], numbers(made))
made.plan([job(2, 'max', cho: [1])], NAMES) { nil }
check('việc đã xong không cần nhắc lại, việc chưa làm mà không nhắc thì bỏ', made.list.map { |x| x['so'] } == [1, 2])
made.find(2).merge!('state' => 'xong', 'duyet' => true)
made.plan([job(4, 'cad', cho: [1])], NAMES) { nil }
check('làm thêm việc cần số của việc đã xong thì bảng cũ còn', made.list.map { |x| x['so'] } == [1, 2, 4] && go(made) && numbers(made) == [4])
made.find(4)['state'] = 'xong'
made.plan([job(1, 'cad', lam: 'công trình khác')], NAMES) { nil }
check('bảng cũ xong hết thì bảng mới thay hẳn', made.list.size == 1 && made.find(1)['state'] == 'cho' && made.find(1)['duyet'] == false)

abort "#{$bad} lỗi" if $bad.positive?
puts 'Đạt hết'
