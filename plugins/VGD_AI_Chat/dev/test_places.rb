# encoding: UTF-8
# Kiểm tra bấm mở file, thư mục bot nhắc tới (places.rb). Không mở gì thật.
#   ruby dev/test_places.rb           (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp)
require 'tmpdir'
require 'fileutils'
%w[store sent_files places].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb") }

P = VGD::AiChat::Places
@fails = 0
def check(name, ok, detail = nil)
  puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
  @fails += 1 unless ok
end

Dir.mktmpdir do |root|
  root = File.realpath(root).tr('\\', '/')
  folder = File.join(root, 'D U A N mẫu', '2026.01.02 bộ cửa')
  FileUtils.mkdir_p(folder)
  %w[Mặt\ bằng\ (tầng\ 1).pdf chay.exe macro.xlsm loi_tat.lnk canh.max 100%.pdf].each { |name| File.write(File.join(folder, name), 'x') }
  pdf = File.join(folder, 'Mặt bằng (tầng 1).pdf')
  ran = []
  P.runner = ->(file, params) { ran << [file, params] }
  address = Gem.win_platform? ? "file:///#{pdf}" : "file://#{pdf}"
  coded = address.gsub(/[^\x21-\x7e]/) { |c| c.bytes.map { |b| format('%%%02X', b) }.join }

  [pdf, address, coded, (pdf.tr('/', '\\') if Gem.win_platform?)].compact.each { |text| check "nhận: #{text[0, 30]}", P.find(text) == { 'path' => pdf, 'folder' => false, 'opens' => true }, P.find(text) }
  check 'tên có dấu % thì để nguyên', P.find(File.join(folder, '100%.pdf')).to_h['path'].to_s.end_with?('100%.pdf')
  check 'thư mục, có hay không có gạch cuối', [folder, "#{folder}/"].all? { |text| P.find(text) == { 'path' => folder, 'folder' => true, 'opens' => false } }
  check 'chỉ có tên thì tìm trong các thư mục đang làm', P.find('canh.max', [root, folder])['path'] == File.join(folder, 'canh.max') && P.find('canh.max', [root]).nil?
  bad = ["#{folder}/khong_co.pdf", "#{folder}/../2026.01.02 bộ cửa/canh.max", '../canh.max', "#{folder}/a\0b.pdf", "#{folder}\n/canh.max", '//may_la/chung/a.pdf', '\\\\may_la\\chung\\a.pdf', 'file://may_la/chung/a.pdf', "#{folder}/\"a\".pdf", '', 'a' * 2000]
  bad.each { |text| check "không nhận: #{text[0, 40].inspect}", P.find(text, [folder]).nil?, P.find(text, [folder]) }
  check 'hỏi nhiều chỗ một lần, chỉ trả chỗ có thật', P.among([pdf, 'x.pdf', 'canh.max'], [folder]).keys == [pdf, 'canh.max']

  windows = ->(file) { file.tr('/', '\\') }
  P.open(pdf, false)
  P.open(pdf, true)
  P.open(folder, false)
  check 'mở file, chỉ chỗ nằm, mở thư mục', ran == [[windows[pdf], nil], ['explorer.exe', "/select,\"#{windows[pdf]}\""], ['explorer.exe', "\"#{windows[folder]}\""]], ran
  ran.clear
  %w[chay.exe macro.xlsm loi_tat.lnk].each { |name| P.open(File.join(folder, name), false) }
  check 'file chạy được, có macro, lối tắt: không bao giờ mở, chỉ chỉ chỗ nằm', ran.size == 3 && ran.all? { |file, params| file == 'explorer.exe' && params.start_with?('/select,') }, ran
  File.delete(pdf)
  check 'bấm mà file vừa bị dời thì báo', P.open(pdf, false) == false
end
puts @fails.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{@fails} LỖI"
exit(@fails.zero? ? 0 : 1)
