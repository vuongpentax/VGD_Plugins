# encoding: UTF-8
# Chạy bản đã cài trên Windows nhưng nói chuyện với Telegram giả của bài test. Chỉ trên máy test: bản thật không có cách nào đổi địa chỉ Telegram.
#   rubyw khung_dien_thoai.rb <thư mục app đã cài> <địa chỉ Telegram giả>
app, base = ARGV.shift(2)
app = app.dup.force_encoding('UTF-8').tr('\\', '/')
%w[web telegram].each { |name| require File.join(app, 'phone', "#{name}.rb") }
VGD::AiChat::PhoneLink::Telegram.base = base
# Bao lâu không ai đụng máy thì bài test ghi trong tệp
VGD::AiChat::PhoneLink::Idle.define_singleton_method(:seconds) { ENV['VGD_TEST_IDLE'] ? File.read(ENV['VGD_TEST_IDLE']).to_f : 0.0 }
require File.join(__dir__, 'man_hinh_gia.rb') if ENV['VGD_TEST_MAN_HINH']
require File.join(__dir__, 'thiet_ke_gia.rb') if ENV['VGD_TEST_COREL']
require File.join(__dir__, 'cap_nhat_gia.rb') if ENV['VGD_TEST_GITHUB']
require File.join(__dir__, 'nghe_gia.rb') if ENV['VGD_TEST_NGHE']
load File.join(app, 'khung.rb')
