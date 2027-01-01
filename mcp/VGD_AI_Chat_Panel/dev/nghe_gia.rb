# encoding: UTF-8
# Nạp trước khung.rb khi test: chương trình nghe, đọc là nghe_gia.py, doc_gia.py; gói tiếng Việt, gói giọng tải từ VGD_TEST_NGHE (địa chỉ máy chủ giả), VGD_TEST_NGHE_SHA là SHA-256 của tệp nó phát.
TracePoint.new(:class) do |trace|
  next unless trace.self.name == 'VGD::AiChat::Host'

  trace.disable
  chat = VGD::AiChat
  chat::Listen.tester = "\"#{ENV['VGD_TEST_PYTHON']}\" \"#{File.join(__dir__, 'nghe_gia.py')}\""
  chat::Speak.tester = "\"#{ENV['VGD_TEST_PYTHON']}\" \"#{File.join(__dir__, 'doc_gia.py')}\""
  chat::Sound::Pack.site = ENV['VGD_TEST_NGHE']
  [chat::Listen, chat::Speak].each { |part| part::PACK.instance_variable_get(:@files).each_value { |file| file[1] = ENV['VGD_TEST_NGHE_SHA'] } }
end.enable
