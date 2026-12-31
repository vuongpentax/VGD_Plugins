# encoding: UTF-8
# GitHub giả và trình cài giả cho test_cap_nhat.py: việc giao cho trình cài được chép vào tệp để bài test xem, không cài gì.
#   VGD_TEST_GITHUB: địa chỉ GitHub giả. VGD_TEST_CAP_NHAT: tệp ghi việc được giao; cạnh đó tệp .dang_mo ghi tên phần mềm đang chạy, mỗi dòng một tên
app = [File.expand_path('../app', __dir__), ENV['VGD_TEST_APP']].compact.last
%w[ban may].each { |name| require File.join(app, 'cap_nhat', "#{name}.rb") }
updates = VGD::AiChat::Updates
updates.api = updates.site = ENV['VGD_TEST_GITHUB']
updates.first = 0.5
place = ENV['VGD_TEST_CAP_NHAT']
updates::Machine.tester = -> { File.file?("#{place}.dang_mo") ? File.read("#{place}.dang_mo").split("\n").each_with_index.map { |name, i| [i + 1, name] } : [] }
updates.launcher = lambda do |pack, folder|
  order = JSON.parse(File.read(File.join(folder, 'viec.json'), encoding: 'UTF-8'))
  File.write(place, "#{JSON.generate(order.merge('goi' => File.basename(pack), 'tep' => Dir.children(pack).sort))}\n", mode: 'a', encoding: 'UTF-8')
  raise 'bị chặn' if File.file?("#{place}.chan")

  File.write(File.join(folder, 'bat_dau'), '')
end
