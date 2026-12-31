# encoding: UTF-8
# Nạp trước khung.rb: màn hình của máy test là giả. Tệp VGD_TEST_MAN_HINH ghi cửa sổ nào đang mở, hộp thoại nào đang chặn (man_hinh_gia.py); mở file thì chỉ ghi lại vào <tệp đó>.mo.
TracePoint.new(:class) do |trace|
  next unless trace.self.name == 'VGD::AiChat::Host'

  trace.disable
  chat = VGD::AiChat
  chat::ManHinh.tester = "\"#{ENV['VGD_TEST_PYTHON']}\" \"#{File.join(__dir__, 'man_hinh_gia.py')}\""
  chat::Places.runner = ->(file, params) { File.open("#{ENV['VGD_TEST_MAN_HINH']}.mo", 'a:UTF-8') { |f| f.puts([file, params].compact.join(' ')) } }
  # Khỏi chờ lâu
  { chat::Phone => { LOOK_EVERY: 0.5 }, chat::KeepGoing => { WAIT: 3 }, chat::Diary => { EVERY: 0.3 } }.each do |place, numbers|
    numbers.each do |name, value|
      place.send(:remove_const, name)
      place.const_set(name, value)
    end
  end
end.enable
