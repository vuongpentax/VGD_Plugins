# encoding: UTF-8
# Chạy khung.rb ở máy không phải Windows để test: chỉ thay chỗ mở chương trình con, gọi mạng và khoá dữ liệu, còn lại là mã thật.
require File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
require File.join(__dir__, 'win_process_linux.rb')
%w[web telegram].each { |name| require File.expand_path("../app/phone/#{name}.rb", __dir__) }
require File.join(__dir__, 'web_linux.rb')
VGD::AiChat::PhoneLink::Telegram.base = ENV['VGD_TEST_TELEGRAM'] if ENV['VGD_TEST_TELEGRAM']
load File.expand_path('../app/khung.rb', __dir__)
