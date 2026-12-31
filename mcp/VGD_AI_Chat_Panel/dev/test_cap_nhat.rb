# encoding: UTF-8
# Cập nhật khung chat: chọn bản trên GitHub, kiểm gói, và trình cài (cất, cài, chờ bản mới sống, trả lại) với tệp thật trong thư mục tạm; Windows và CAI_DAT.BAT là giả.
#   ruby dev/test_cap_nhat.rb
require 'minitest/autorun'
require 'tmpdir'
require 'zlib'
Encoding.default_external = 'UTF-8'

CHAT = File.expand_path('../../../plugins/VGD_AI_Chat/runtime/vgd_ai_chat', __dir__)
%w[store office].each { |name| require File.join(CHAT, "#{name}.rb") }
%w[ban may cai].each { |name| require File.expand_path("../app/cap_nhat/#{name}.rb", __dir__) }

U = VGD::AiChat::Updates

# Gói zip không nén, đủ cho bộ đọc của khung chat
def zip(files)
  body, list = ''.b, ''.b
  files.each do |name, text|
    text = text.b
    head = [20, 0, 0, 0, 0, Zlib.crc32(text), text.bytesize, text.bytesize, name.bytesize, 0]
    list << ['PK', 1, 2, 20, *head, 0, 0, 0, 0, body.bytesize].pack('a2CCvvvvvvVVVvvvvvVV') << name.b
    body << ['PK', 3, 4, *head].pack('a2CCvvvvvVVVvv') << name.b << text
  end
  body + list + ['PK', 5, 6, 0, 0, files.size, files.size, list.bytesize, body.bytesize, 0].pack('a2CCvvvvVVv')
end

def pack_of(version, more = {})
  zip({ 'CAI_DAT.BAT' => 'x', 'tep_cai/khung/app/khung.rb' => 'y', 'tep_cai/khung/app/cap_nhat/chay.rb' => 'z', 'tep_cai/khung/chat/version.rb' => "VERSION = '#{version}'" }.merge(more))
end

SHA = 'ab' * 32

def release(version, more = {})
  { 'tag_name' => "vgd-ai-chat-v#{version}", 'draft' => false, 'prerelease' => version.include?('beta'), 'body' => "Lời đầu\n\n- **Mới** một\n* hai [xem](http://a)\n\nSHA-256: `#{SHA}`\n",
    'assets' => [{ 'name' => "VGD_AI_Chat_v#{version}_261231.zip", 'size' => 5_000_000, 'digest' => "sha256:#{SHA}", 'state' => 'uploaded' }] }.merge(more)
end

class TestReleases < Minitest::Test
  def newest(list, now = '0.6.0-beta.10', trial = true)
    U.newest(list, now, trial)&.version
  end

  def test_order
    in_order = %w[0.5.1-beta.45 0.5.1 0.6.0-beta.2 0.6.0-beta.9 0.6.0-beta.10 0.6.0 0.6.1-beta.1 0.10.0]
    assert_equal in_order, in_order.shuffle(random: Random.new(1)).sort_by { |v| U.rank(v) }
    refute U.newer?('0.6.0-beta.10', '0.6.0-beta.10')
    refute U.newer?('lạ', '0.6.0')
    assert_nil U.rank("0.6.0\n9")
  end

  def test_picks_the_newest_of_this_program
    list = [release('0.6.0-beta.11'), release('0.6.0-beta.12'), release('0.6.0-beta.2'), release('0.7.0', 'tag_name' => 'vgd-center-v9.9.9'), 'rác', { 'tag_name' => nil }]
    assert_equal '0.6.0-beta.12', newest(list)
    assert_nil newest(list, '0.6.0-beta.12')
    assert_nil newest(list, '0.6.0')
    found = U.newest(list, '0.6.0-beta.10', true)
    assert_equal ['Mới một', 'hai xem'], found.notes
    assert_equal '/vuongpentax/VGD_Plugins/releases/download/vgd-ai-chat-v0.6.0-beta.12/VGD_AI_Chat_v0.6.0-beta.12_261231.zip', found.path
  end

  def test_trial_switch
    list = [release('0.6.1-beta.1'), release('0.6.0')]
    assert_equal '0.6.1-beta.1', newest(list)
    assert_equal '0.6.0', newest(list, '0.6.0-beta.10', false)
    # Số bản không ghi beta mà GitHub đánh dấu bản thử thì cũng là bản thử
    assert_nil newest([release('0.6.0', 'prerelease' => true)], '0.5.1', false)
  end

  def test_refuses_what_does_not_match
    asset = release('0.6.0')['assets'].first
    { 'nháp' => { 'draft' => true }, 'thiếu mã' => { 'body' => '- không có mã' }, 'không có tệp' => { 'assets' => [] },
      'tên khác' => { 'assets' => [asset.merge('name' => 'VGD_AI_Chat_v0.6.1.zip')] }, 'tên có đường dẫn' => { 'assets' => [asset.merge('name' => '../VGD_AI_Chat_v0.6.0.zip')] },
      'tệp bị thay' => { 'assets' => [asset.merge('digest' => "sha256:#{'cd' * 32}")] }, 'đang tải lên dở' => { 'assets' => [asset.merge('state' => 'starter')] },
      'lớn quá' => { 'assets' => [asset.merge('size' => 90_000_000)] }, 'thẻ lạ' => { 'tag_name' => 'vgd-ai-chat-v0.6.0/../x' } }.each { |why, more| assert_nil newest([release('0.6.0', more)]), why }
    assert_equal '0.6.0', newest([release('0.6.0', 'assets' => [asset.reject { |key, _| key == 'digest' }])])
  end
end

class TestPack < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def unpack(bytes, version = '0.6.0', sha = Digest::SHA256.hexdigest(bytes))
    file = File.join(@dir, 'goi.zip')
    File.binwrite(file, bytes)
    FileUtils.mkdir_p(File.join(@dir, 'goi'))
    File.write(File.join(@dir, 'goi/sot.txt'), 'cũ')
    U.unpack(file, U::Release.new(version: version, sha: sha), File.join(@dir, 'goi'))
  end

  def test_good
    unpack(pack_of('0.6.0'))
    assert_equal %w[CAI_DAT.BAT tep_cai], Dir.children(File.join(@dir, 'goi')).sort
    assert_equal '0.6.0', U.version_in(File.join(@dir, 'goi'))
  end

  def test_bad
    good = pack_of('0.6.0')
    { 'sai mã' => [good, '0.6.0', SHA], 'bản khác' => [good, '0.6.1'], 'không phải zip' => ['rác'], 'cụt' => [good[0, 300]], 'thiếu bộ cài' => [zip('tep_cai/khung/chat/version.rb' => "VERSION = '0.6.0'")] }
      .each { |why, args| assert_raises(U::BadPack, why) { unpack(*args) } }
    ['../ra_ngoai.txt', '/a.txt', 'C:/a.txt', 'a\\b.txt', 'a/../../b', 'tệp.txt'].each { |name| assert_raises(U::BadPack, name) { unpack(pack_of('0.6.0', name => 'x')) } }
    refute File.exist?(File.join(@dir, '../ra_ngoai.txt'))
  end
end

# Máy giả: ghi lại những gì được nhờ. up: khung chat bản nào mở lên thì sống
class FakeBox
  attr_reader :did
  attr_accessor :open, :code, :after, :up, :holding

  def initialize(folder, install)
    @folder, @install = folder, install
    @did, @open, @code, @up = [], {}, 0, true
    @alive = { 11 => true, 12 => true }
  end

  def running
    @open
  end

  def alive?(pid)
    @alive[pid] = false if @alive[pid] && !@holding && pid < 13
    @alive[pid] == true
  end

  def install(parts, _log)
    @did << [:cai, parts]
    raise 'thay tệp lúc khung chat còn chạy' if parts.include?('bb') && @alive.values_at(11, 12).any?

    @install.call(parts)
    @code
  end

  def start(how)
    @did << [:mo, how]
    @alive[13] = true
    now = File.read(File.join(ENV['LOCALAPPDATA'], 'Programs/VGD_AI_Chat/chat/version.rb'))
    File.write(File.join(@folder, 'song.json'), JSON.generate('ban' => now)) if @up || now != 'mới'
    13
  end

  def quit
    @did << [:tat]
    @alive.transform_values! { false } unless @holding
  end

  def busy(on)
    @did << [:ban, on]
  end
end

class TestInstaller < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
    ENV['LOCALAPPDATA'], ENV['APPDATA'] = %w[local roaming].map { |name| File.join(@dir, name) }
    @folder = File.join(@dir, 'local/VGD_AI_Chat/cap_nhat')
    @keeper = U::Keeper.new(File.join(@folder, 'ban_cu'), ENV['LOCALAPPDATA'], ENV['APPDATA'])
    @plugins = File.join(@dir, 'roaming/SketchUp/SketchUp 2024/SketchUp/Plugins')
    put('local/Programs/VGD_AI_Chat/chat/version.rb', 'cũ')
    put('local/Programs/VGD_AI_Chat/app/chi_ban_cu_co.rb', 'cũ')
    put('local/Programs/VGD_AI_Chat/VGD_AI_Chat.exe', 'cũ')
    put('local/VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe', 'cũ')
    put('local/VGD_AutoCAD_MCP/cai_dat.json', 'của người dùng')
    put('local/VGD_AI_Chat/settings.json', '{}')
    put('roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat.rb', 'cũ')
    put('roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/version.rb', 'cũ')
    put('roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/khac.rb', 'plugin khác')
    put('roaming/Autodesk/ApplicationPlugins/VGD_3dsMax_MCP/a.py', 'cũ')
    @before = all
    @box = FakeBox.new(@folder, method(:install))
    order('tu' => 'cũ', 'len' => 'mới', 'pid' => [11, 12], 'mo' => 'desktop', 'boi' => 'may', 'nhap' => { 'text' => 'đang gõ' })
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def put(name, text)
    FileUtils.mkdir_p(File.dirname(File.join(@dir, name)))
    File.write(File.join(@dir, name), text)
  end

  # Mọi tệp ngoài chỗ làm việc của việc cập nhật
  def all
    Dir.glob('**/*', base: @dir).select { |name| File.file?(File.join(@dir, name)) }.reject { |name| name.include?('/cap_nhat/') }.map { |name| [name, File.read(File.join(@dir, name))] }.to_h
  end

  def install(parts)
    if parts.include?('bb')
      put('local/Programs/VGD_AI_Chat/chat/version.rb', 'mới')
      put('local/Programs/VGD_AI_Chat/VGD_AI_Chat.exe', 'mới')
      put('local/Programs/VGD_AI_Chat/app/chi_ban_moi_co.rb', 'mới')
      FileUtils.rm_f(File.join(@dir, 'local/Programs/VGD_AI_Chat/app/chi_ban_cu_co.rb'))
    end
    put('roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/version.rb', 'mới') if parts.include?('su')
    # Bản SketchUp vừa cài thêm, chưa có plugin
    put('roaming/SketchUp/SketchUp 2026/SketchUp/Plugins/vgd_ai_chat.rb', 'mới') if parts.include?('su')
    put('roaming/Autodesk/ApplicationPlugins/VGD_3dsMax_MCP/a.py', 'mới') if parts.include?('max')
    put('local/VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe', 'mới') if parts.include?('cad')
  end

  def order(data)
    FileUtils.mkdir_p(@folder)
    File.write(File.join(@folder, 'viec.json'), JSON.generate(data))
  end

  def run_it
    U::Installer.new(@folder, @box, @keeper, gone: 0.5, alive: 0.5).run
    JSON.parse(File.read(File.join(@folder, 'ket_qua.json')))
  end

  def left
    Dir.children(@folder).sort - %w[bat_dau ket_qua.json nhat_ky.txt]
  end

  def test_whole
    said = run_it
    assert said['xong']
    assert_equal ['may', [], 'đang gõ'], [said['boi'], said['cho'], said['nhap']['text']]
    assert_equal [[:ban, true], [:cai, %w[bb su max cad]], [:ban, false], [:mo, 'desktop']], @box.did
    assert_equal 'mới', all['roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/version.rb']
    assert_empty left
  end

  def test_open_program_waits
    @box.open = { 'su' => [5] }
    said = run_it
    assert_equal [true, ['su']], said.values_at('xong', 'cho')
    assert_equal [:cai, %w[bb max cad]], @box.did[1]
    assert_equal 'cũ', all['roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/version.rb']
    assert_equal({ 'ban' => 'mới', 'phan' => ['su'] }, JSON.parse(File.read(File.join(@folder, 'cho.json'))))
    # SketchUp đóng rồi: chỉ thay phần đó, không đụng khung chat đang chạy
    @box.open = {}
    order('tu' => 'mới', 'len' => 'mới', 'phan' => ['su'])
    @box.did.clear
    said = run_it
    assert_equal [true, [], ['su']], said.values_at('xong', 'cho', 'phan')
    assert_equal [[:cai, ['su']]], @box.did
    assert_equal 'mới', all['roaming/SketchUp/SketchUp 2024/SketchUp/Plugins/vgd_ai_chat/version.rb']
  end

  def test_program_opened_again
    order('tu' => 'mới', 'len' => 'mới', 'phan' => ['su'])
    @box.open = { 'su' => [5] }
    refute run_it['xong']
    assert_empty @box.did
    assert_equal @before, all
  end

  def test_installer_fails
    @box.code = 1
    said = run_it
    assert_equal [false, 'bộ cài báo lỗi'], said.values_at('xong', 'ly_do')
    assert_equal @before, all
    assert_equal [:mo, 'desktop'], @box.did.last
    assert_equal [:ban, false], @box.did[-2]
    assert_empty left
  end

  def test_new_version_does_not_come_up
    @box.up = false
    said = run_it
    assert_match(/bản mới mở lên không chạy được/, said['ly_do'])
    assert_equal @before, all
    assert_equal [[:mo, 'desktop'], [:tat], [:ban, true], [:ban, false], [:mo, 'desktop']], @box.did.last(5)
    assert_empty left
  end

  def test_install_blows_up_halfway
    @box = FakeBox.new(@folder, ->(parts) { install(parts) && raise(Errno::ENOSPC) })
    refute run_it['xong']
    assert_equal @before, all
  end

  def test_part_fails
    order('tu' => 'mới', 'len' => 'mới', 'phan' => ['max'])
    @box.code = 1
    refute run_it['xong']
    assert_equal @before, all
    # Khung chat đang chạy thì không tắt, không mở thêm
    assert_equal [[:cai, ['max']]], @box.did
  end

  def test_bubble_does_not_close
    @box.holding = true
    said = run_it
    assert_match(/chưa tắt được/, said['ly_do'])
    assert_equal [[:tat]], @box.did
    assert_equal @before, all
  end

  def test_nothing_to_do_without_an_order
    FileUtils.rm_f(File.join(@folder, 'viec.json'))
    assert_raises(Errno::ENOENT) { U::Installer.new(@folder, @box, @keeper).run }
    assert_empty @box.did
  end
end

class TestMachine < Minitest::Test
  def test_running
    U::Machine.tester = -> { [[5, 'SketchUp.exe'], [6, 'sketchup.exe'], [7, 'acadlt.exe'], [8, 'sketchup_webhelper.exe']] }
    assert_equal({ 'su' => [5, 6], 'cad' => [7] }, U::Machine.running)
  ensure
    U::Machine.tester = nil
  end

  # Trên Windows: hỏi thật, phải thấy chính Ruby này
  def test_real
    skip 'chỉ Windows' unless RUBY_PLATFORM =~ /mingw|mswin/
    assert_includes U::Machine.send(:programs).map(&:first), Process.pid
  end
end
