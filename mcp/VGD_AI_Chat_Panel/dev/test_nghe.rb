# encoding: UTF-8
# Phần giọng nói không cần mở khung chat: đổi tên phần mềm nghe theo âm, bắt số và lời xoá, tải gói một lần.
#   ruby dev/test_nghe.rb          Đặt VGD_NGHE_THAT thì tải gói thật rồi nghe, đọc bằng hai chương trình trong nghe/win, doc/win (Windows)
require 'minitest/autorun'
require 'socket'
require 'tmpdir'
require 'zlib'
Encoding.default_external = 'UTF-8'

HERE = File.expand_path('../app', __dir__)
module UI
  def self.start_timer(_seconds, _repeat = false, &run)
    (@timers ||= {})[@count = @count.to_i + 1] = run
    @count
  end

  def self.stop_timer(id)
    @timers.delete(id)
  end

  def self.spin(seconds = 10)
    till = Time.now + seconds
    until yield
      raise 'chờ quá lâu' if Time.now > till

      @timers.values.each(&:call)
      sleep 0.01
    end
  end
end
CHAT = File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat', __dir__)
if RUBY_PLATFORM.match?(/mingw|mswin/)
  require File.join(CHAT, 'win_process.rb')
else
  require File.join(__dir__, 'win_process_linux.rb')
end
require File.join(HERE, 'phone/web.rb')
require File.join(HERE, 'phone/words.rb')
require File.join(__dir__, 'web_linux.rb') unless RUBY_PLATFORM.match?(/mingw|mswin/)
module VGD
  module AiChat
    module Store
      class << self
        attr_accessor :root

        def run_dir
          root
        end

        def settings
          {}
        end
      end
    end
  end
end
require File.join(HERE, 'nghe.rb')
require File.join(HERE, 'doc.rb')
Heard, Sound, Store = VGD::AiChat::Heard, VGD::AiChat::Sound, VGD::AiChat::Store

class TestHeard < Minitest::Test
  # TinyASR ghi ra vậy khi nghe 6 giọng máy đọc
  NAMES = {
    'Mở file sờ két up rồi vẽ cái tủ cao 2400' => 'Mở file SketchUp rồi vẽ cái tủ cao 2400', 'mở xì két áp lên' => 'Mở SketchUp lên', 'Mở file sờ sờ ketup rồi vẽ' => 'Mở file SketchUp rồi vẽ',
    'cho giống Benxi két up' => 'Cho giống bên SketchUp', 'Trong ba đê ét mác đổi vật liệu' => 'Trong 3ds Max đổi vật liệu', 'Qua ba đê mắc dựng lại' => 'Qua 3ds Max dựng lại',
    'Trong ba d ép mác đổi' => 'Trong 3ds Max đổi', 'Mở ô tô cát vẽ tường' => 'Mở AutoCAD vẽ tường', 'Mở auto cát vẽ' => 'Mở AutoCAD vẽ', 'Dùng phô tô xô xốp chỉnh ảnh' => 'Dùng Photoshop chỉnh ảnh',
    'Vô cô réo vẽ bảng hiệu' => 'Vô Corel vẽ bảng hiệu', 'Trong cô ren đờ rò rò đổi chữ' => 'Trong CorelDRAW đổi chữ', 'Mở in lớt chây tơ' => 'Mở Illustrator', 'Mở ác chi cát xem' => 'Mở Archicad xem',
    'bảng giá vô ích sell cột' => 'Bảng giá vô Excel cột', 'Viết báo giá trong quật rồi lưu' => 'Viết báo giá trong Word rồi lưu', 'trong bao poi mười trang' => 'Trong PowerPoint mười trang',
    'Xuất bản vẽ lay ao khổ a ba da bê đê ép rồi gửi cho anh qua telegam.' => 'Xuất bản vẽ LayOut khổ A3 da PDF rồi gửi cho anh qua Telegram.', 'rồi ren đưa góc cam số bốn' => 'Rồi render góc cam số bốn',
    'Lưu phai lại' => 'Lưu file lại', 'mấy cái compô lần thừa trong mô đồ' => 'Mấy cái component thừa trong model', 'phòng ngủ mát tơ' => 'Phòng ngủ master'
  }.freeze

  def test_names
    NAMES.each { |heard, wanted| assert_equal wanted, Heard.fix(heard) }
  end

  def test_leaves_everyday_words_alone
    ['Có lợi ích theo từng năm.', 'Ba mắc áo treo sau cửa.', 'Đưa cái ô tô các hãng ra ngoài sân.', 'Cô ấy gọi ba đi ăn.', 'Kê lại cái ghế sofa cho sát vách.', 'Mô đồ gỗ để trong kho.', 'Lưu phải đi về sớm.'].each { |text| assert_equal text, Heard.fix(text) }
  end

  def test_numbers
    { 'Vẽ tủ cao 2400 rộng 126600.' => %w[2400 126600], 'Trần cao hai mét bảy lăm' => ['hai mét bảy lăm'], 'Sàn âm năm mươi, dài 4 mét rưỡi' => ['âm năm mươi', '4 mét rưỡi'],
      'dày 200mm dài 4m4 rưỡi.' => ['200mm', '4m4 rưỡi'], 'Dài ba nghìn bốn trăm năm mươi' => ['ba nghìn bốn trăm năm mươi'], 'Đơn giá là 250.000.' => ['250.000'], 'Tỷ lệ một trên năm mươi' => ['một trên năm mươi'],
      'Sơn mã S0502' => ['S0502'], 'Thêm ba cái đèn' => ['ba'], 'Qua 3ds Max xuất khổ A3 ra PDF' => [], 'Vẽ một cái tủ, không cần cánh' => [], 'Tư vấn giúp anh' => [] }.each { |text, wanted| assert_equal wanted, Heard.numbers(text), text }
  end

  def test_what_must_be_asked_again
    ['Xoá hết mấy cái thừa', 'xóa phòng ngủ', 'Lưu đè lên file cũ', 'Cao 2400'].each { |text| assert Heard.check?(text), text }
    ['Mở SketchUp lên', 'Chụp màn hình gửi anh coi thử', 'Đổi sàn sang gỗ sồi'].each { |text| refute Heard.check?(text), text }
  end

  def test_bold_is_safe_html
    assert_equal 'Cao <b>2400</b> &lt;b&gt; &amp; sâu <b>sáu trăm</b>.', Heard.bold('Cao 2400 <b> & sâu sáu trăm.')
  end
end

class TestSpoken < Minitest::Test
  def parts(text)
    VGD::AiChat::Spoken.parts(text)
  end

  def test_markdown_becomes_speech
    assert_equal ['Đã dựng xong tủ bếp trong 3ds Max: Tủ dưới: 2400 nhân 600 nhân 820 mi li mét. Mặt đá dày 20 mi li mét. Xem ở đây. Soi lại cánh. Trần cao 2.75 mét, sơn 85 phần trăm.'],
                 parts("Đã dựng xong **tủ bếp** trong `3ds Max`:\n\n- Tủ dưới: 2400 x 600 x 820 mm\n- Mặt đá dày 20mm\n\n| a | b |\n|---|---|\n\n```ruby\nputs 1\n```\nXem [ở đây](https://a.b/c).\n1. Soi lại cánh 👍\n2. Trần cao 2.75m, sơn 85%")
  end

  def test_only_the_file_name_of_a_path
    assert_equal ['Lưu ở Tủ áo.skp rồi, bản kia x.max và bên/ngoài, tỷ lệ 1/50.'], parts('Lưu ở C:\\Dự án\\Nhà A\\Tủ áo.skp rồi, bản kia D:/x.max và bên/ngoài, tỷ lệ 1/50')
  end

  def test_long_answers_are_cut
    found = parts('Câu này khá dài để thử. ' * 60)
    assert found.sum(&:size) < 760
    assert found.last.end_with?('Phần còn lại xem trong khung chat.')
    assert_empty parts("```\nx\n```")
  end
end

class TestPack < Minitest::Test
  def setup
    Store.root = Dir.mktmpdir
    @served = { '/a.gz' => Zlib.gzip('một'), '/b' => 'hai' }
    @asked = []
    @server = TCPServer.new('127.0.0.1', 0)
    @thread = Thread.new do
      loop do
        client = @server.accept
        path = client.gets.split[1]
        nil until client.gets.strip.empty?
        @asked << path
        body = @served[path]
        client.write("HTTP/1.1 #{body ? 200 : 404} X\r\nContent-Length: #{body.to_s.bytesize}\r\nConnection: close\r\n\r\n")
        client.write(body.to_s)
        client.close
      end
    end
  end

  def teardown
    @thread.kill
    @server.close
    FileUtils.rm_rf(Store.root)
  end

  def pack(sum = Digest::SHA256.hexdigest(@served['/b']))
    Sound::Pack.new('thu', "http://127.0.0.1:#{@server.addr[1]}", 'a' => ['/a.gz', Digest::SHA256.hexdigest(@served['/a.gz']), 100], 'b' => ['/b', sum, 100])
  end

  def test_downloads_once_for_everyone_waiting
    one, said = pack, []
    2.times { one.fetch { |why| said << why } }
    assert one.loading?
    UI.spin { said.size == 2 }
    assert_equal [nil, nil], said
    assert_equal ['một', 'hai'], %w[a b].map { |name| File.read(File.join(one.folder, name), encoding: 'UTF-8') }
    assert pack.ready?
    pack.fetch { |why| said << why }
    assert_equal [3, 2], [said.size, @asked.size]
  end

  def test_wrong_bytes_are_never_kept
    one, said = pack('0' * 64), []
    one.fetch { |why| said << why }
    UI.spin { said.any? }
    assert_includes said[0], 'không đúng bản'
    refute one.ready?
    refute File.exist?(one.folder)
  end

  def test_no_network_then_again
    one, said = pack, []
    kept = @served.delete('/b')
    one.fetch { |why| said << why }
    UI.spin { said.any? }
    assert_includes said[0], '404'
    @served['/b'] = kept
    one.fetch { |why| said << why }
    UI.spin { said.size == 2 }
    assert_nil said[1]
  end

  def test_too_big_is_dropped
    @served['/b'] = 'x' * 200
    one, said = pack, []
    one.fetch { |why| said << why }
    UI.spin { said.any? }
    refute_nil said[0]
  end
end

class TestRunner < Minitest::Test
  def test_one_at_a_time_and_too_slow_is_stopped
    Store.root = Dir.mktmpdir
    runner, said, ruby = Sound::Runner.new, [], RbConfig.ruby
    slow, quick = %w[30 0].map { |seconds| %("#{ruby}" --disable=gems -e "sleep #{seconds}") }
    runner.run(slow, 0.5) { |well| said << [:slow, well] }
    runner.run(quick, 20) { |well| said << [:quick, well] }
    assert runner.busy?
    UI.spin(25) { said.size == 2 }
    assert_equal [[:slow, false], [:quick, true]], said
    refute runner.busy?
  end
end

class TestReal < Minitest::Test
  def test_hears_a_real_voice
    skip 'chỉ chạy khi đặt VGD_NGHE_THAT' unless ENV['VGD_NGHE_THAT']

    Store.root = Dir.mktmpdir
    said = nil
    VGD::AiChat::Listen.hear(File.binread(File.expand_path('../nghe/mau/cau_thu.ogg', __dir__))) { |text, why| said = [text, why] }
    UI.spin(120) { said }
    assert_nil said[1]
    assert_equal ['ba nghìn bốn trăm năm mươi', '820'], Heard.numbers(said[0]), said[0]
    assert_empty Dir.children(Store.root) - ['nghe'], 'tệp tiếng phải xoá'
  end

  # Đọc ra tiếng rồi cho phần nghe nghe lại
  def test_speaks_and_hears_itself
    skip 'chỉ chạy khi đặt VGD_NGHE_THAT' unless ENV['VGD_NGHE_THAT']

    Store.root = Dir.mktmpdir
    speak, listen, why, said = VGD::AiChat::Speak, VGD::AiChat::Listen, :chua, nil
    speak::PACK.fetch { |error| why = error }
    UI.spin(120) { why != :chua }
    assert_nil why
    speak.say(VGD::AiChat::Spoken.parts('Đã dựng xong **tủ bếp**, dài 2400 mm.').first) do |sound|
      samples = sound.byteslice(44..-1).unpack('s<*')
      listen.hear(samples.each_slice(3).map(&:first).pack('s<*')) { |text, error| said = [text, error] }
    end
    UI.spin(120) { said }
    assert_nil said[1]
    assert_match(/tủ bếp.*2400/i, said[0])
    refute speak.busy?
    assert_empty Dir.children(Store.root) - ['nghe'], 'tệp tiếng phải xoá'
  end
end
