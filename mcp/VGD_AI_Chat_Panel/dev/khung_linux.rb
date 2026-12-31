# encoding: UTF-8
# Chạy khung.rb ở máy không phải Windows để test: chỉ thay chỗ mở chương trình con, gọi mạng và khoá dữ liệu, còn lại là mã thật.
require File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
require File.join(__dir__, 'win_process_linux.rb')
%w[web telegram].each { |name| require File.expand_path("../app/phone/#{name}.rb", __dir__) }
require File.join(__dir__, 'web_linux.rb')
# Bao lâu không ai đụng máy thì bài test ghi trong tệp
VGD::AiChat::PhoneLink::Idle.define_singleton_method(:seconds) { ENV['VGD_TEST_IDLE'] ? File.read(ENV['VGD_TEST_IDLE']).to_f : 0.0 }
VGD::AiChat::PhoneLink::Telegram.base = ENV['VGD_TEST_TELEGRAM'] if ENV['VGD_TEST_TELEGRAM']
require File.join(__dir__, 'man_hinh_gia.rb') if ENV['VGD_TEST_MAN_HINH']
require File.join(__dir__, 'thiet_ke_gia.rb') if ENV['VGD_TEST_COREL']
require File.join(__dir__, 'cap_nhat_gia.rb') if ENV['VGD_TEST_GITHUB']
require File.join(__dir__, 'nghe_gia.rb') if ENV['VGD_TEST_NGHE']
load File.expand_path('../app/khung.rb', __dir__)
