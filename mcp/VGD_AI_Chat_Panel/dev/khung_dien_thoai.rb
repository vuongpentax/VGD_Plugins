# encoding: UTF-8
# Chạy bản đã cài trên Windows nhưng nói chuyện với Telegram giả của bài test. Chỉ trên máy test: bản thật không có cách nào đổi địa chỉ Telegram.
#   rubyw khung_dien_thoai.rb <thư mục app đã cài> <địa chỉ Telegram giả>
app, base = ARGV.shift(2)
app = app.dup.force_encoding('UTF-8').tr('\\', '/')
%w[web telegram].each { |name| require File.join(app, 'phone', "#{name}.rb") }
VGD::AiChat::PhoneLink::Telegram.base = base
load File.join(app, 'khung.rb')
