# encoding: UTF-8
# Nạp trước khung.rb: màn hình của máy test là giả. Tệp VGD_TEST_MAN_HINH ghi cửa sổ nào đang mở, hộp thoại nào đang chặn (man_hinh_gia.py); mở file thì chỉ ghi lại vào <tệp đó>.mo.
TracePoint.new(:class) do |trace|
  next unless trace.self.name == 'VGD::AiChat::Host'

  trace.disable
  chat = VGD::AiChat
  chat::ManHinh.tester = "\"#{ENV['VGD_TEST_PYTHON']}\" \"#{File.join(__dir__, 'man_hinh_gia.py')}\""
  chat::Places.runner = ->(file, params) { File.open("#{ENV['VGD_TEST_MAN_HINH']}.mo", 'a:UTF-8') { |f| f.puts([file, params].compact.join(' ')) } }
  # Ổ đĩa giả: VGD_TEST_O_DIA là tệp JSON {"o": [[gốc, nhãn]], "trong": số byte còn trống}
  if ENV['VGD_TEST_O_DIA']
    disks = -> { JSON.parse(File.read(ENV['VGD_TEST_O_DIA'], encoding: 'UTF-8')) }
    chat::Courier.volumes = -> { disks.call['o'] }
    chat::Courier.space = ->(_dir) { disks.call['trong'] }
    chat::Courier.send(:remove_const, :LOOK)
    chat::Courier.const_set(:LOOK, 0)
  end
  # Khỏi chờ lâu
  { chat::Phone => { LOOK_EVERY: 0.5 }, chat::KeepGoing => { WAIT: 3 }, chat::Diary => { EVERY: 0.3 } }.each do |place, numbers|
    numbers.each do |name, value|
      place.send(:remove_const, name)
      place.const_set(name, value)
    end
  end
end.enable
