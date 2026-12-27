# encoding: UTF-8
# Chạy khung.rb ở máy không phải Windows để test: chỉ thay chỗ mở chương trình con, còn lại là mã thật.
require File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat/win_process.rb', __dir__)
require File.join(__dir__, 'win_process_linux.rb')
load File.expand_path('../app/khung.rb', __dir__)
