# encoding: UTF-8
# Test tự cập nhật plugin lúc mở SketchUp (chạy từ plugins/VGD_Center: ruby dev/test_auto_update.rb).
# SketchUp, mạng và đồng hồ là giả; phần tải, kiểm gói, sao lưu, cài, khôi phục là mã thật chạy trên thư mục tạm.
require 'json'
require 'tmpdir'
require 'fileutils'
require 'zlib'
require 'digest'
$LOAD_PATH.unshift(File.join(__dir__, 'stub'))
require_relative '../vgd_center/main'

CENTER = VGD::Center
STATE = CENTER::InstallState
$pass = 0
$fail = []
def check(name, condition, detail = nil)
  condition ? $pass += 1 : $fail << name
  puts "#{condition ? 'OK  ' : 'LỖI '} #{name}#{detail && !condition ? " — #{detail}" : ''}"
end

# ---------- Giả lập mạng, đồng hồ, cài đặt, extension ----------
$net = {}      # url => nội dung, :down (không có mạng), :hang (không bao giờ trả lời)
$asked = []
$timers = []
$settings = {}
$off_in_manager = [] # tên extension bị bỏ tick trong Extension Manager

module Sketchup
  module Http
    Response = Struct.new(:status_code, :body)
    class Request
      attr_reader :cancelled
      def initialize(url); @url = url; end
      def set_download_progress_callback(&block); @progress = block; end
      def cancel; @cancelled = true; end
      def start(&block)
        $asked << @url
        answer = $net[@url]
        return true if answer == :hang
        return block.call(self, Response.new(0, '')) || true if answer.nil? || answer == :down
        @progress&.call(answer.bytesize, answer.bytesize)
        block.call(self, Response.new(200, answer))
        true
      end
    end
  end
  def self.read_default(_section, key, default = nil); $settings.fetch(key, default); end
  def self.write_default(_section, key, value); $settings[key] = value; end
  def self.extensions; $extensions; end
end
module UI
  Timer = Struct.new(:seconds, :repeat, :block)
  def self.start_timer(seconds, repeat = false, &block)
    $timers << Timer.new(seconds, repeat, block)
    $timers.last
  end
  def self.stop_timer(timer); $timers.delete(timer); end
end
Extension = Struct.new(:name, :version) do
  def load_on_start?; !$off_in_manager.include?(name); end
end
class Extensions
  def initialize(list); @list = list; end
  def [](name); @list.find { |extension| extension.name == name }; end
  def to_a; @list; end
end

def zip(files)
  body = ''.b
  central = ''.b
  files.each do |name, data|
    crc = Zlib.crc32(data.b)
    sizes = [data.bytesize, data.bytesize, name.bytesize]
    central << [0x02014b50, 20, 20, 0, 0, 0, 0, crc, *sizes, 0, 0, 0, 0, 0, body.bytesize].pack('VvvvvvvVVVvvvvvVV') + name.b
    body << [0x04034b50, 20, 0, 0, 0, 0, crc, *sizes, 0].pack('VvvvvvVVVvv') + name.b + data.b
  end
  body + central + [0x06054b50, 0, 0, files.size, files.size, central.bytesize, body.bytesize, 0].pack('VvvvvVVv')
end

NAMES = { 'dim' => 'VGD Dim', 'scenes' => 'VGD Scenes', 'library' => 'VGD Library', 'claude_chat' => 'VGD Claude Chat' }.freeze

def plugin_files(id, version)
  { "vgd_#{id}.rb" => "# version #{version}", "vgd_#{id}/main.rb" => "# main #{version}", "vgd_#{id}/new_#{version}.rb" => '# chỉ có ở bản này' }
end

def put_on_disk(id, version)
  plugin_files(id, version).each { |name, data| Sketchup.stub_write(name, data) }
end

def disk_version(id)
  main = File.join($stub_plugins_dir, "vgd_#{id}", 'main.rb')
  loader = File.join($stub_plugins_dir, "vgd_#{id}.rb")
  return nil unless File.file?(main) && File.file?(loader)
  versions = [File.read(loader)[/version (\S+)/, 1], File.read(main)[/main (\S+)/, 1]]
  versions.uniq.size == 1 ? versions.first : versions
end

def publish(versions, center: '1.0.0')
  products = versions.map do |id, version|
    file = "VGD_#{id}_v#{version}.rbz"
    url = "https://github.com/vuongpentax/VGD_Plugins/releases/download/#{id}/#{file}"
    data = zip(plugin_files(id, version))
    $net[url] = data
    { 'id' => id, 'name' => NAMES[id], 'extension_name' => NAMES[id], 'version' => version,
      'release_channel' => version[/-(alpha|beta)/, 1] || 'stable', 'minimum_sketchup' => '22.0.0',
      'download' => { 'filename' => file, 'url' => url, 'size' => data.bytesize, 'sha256' => Digest::SHA256.hexdigest(data) },
      'allowed_paths' => ["vgd_#{id}.rb", "vgd_#{id}/"] }
  end
  yield products if block_given?
  $net[CENTER::CATALOG_URL] = JSON.generate('schema_version' => 1, 'channel' => 'latest', 'products' => products)
  file = "VGD_Center_v#{center}.rbz"
  url = "https://github.com/vuongpentax/VGD_Plugins/releases/download/c/#{file}"
  data = zip('vgd_center.rb' => "# center #{center}", 'vgd_center/main.rb' => "# center main #{center}")
  $net[url] = data
  $net[CENTER::CENTER_UPDATE_URL] = JSON.generate(
    'schema_version' => 1, 'version' => center,
    'download' => { 'filename' => file, 'url' => url, 'size' => data.bytesize, 'sha256' => Digest::SHA256.hexdigest(data) }
  )
  products
end

def package_url(id)
  $net.keys.find { |url| url.include?("/download/#{id}/") }
end

# Mở SketchUp: quên mọi thứ trong bộ nhớ, đọc phiên bản plugin từ đĩa, rồi chạy tự cập nhật.
def open_sketchup(run: true)
  CENTER.instance_variables.each { |name| CENTER.remove_instance_variable(name) }
  $timers.clear
  $stub_messages.clear
  $stub_installs.clear
  $asked.clear
  $extensions = Extensions.new(NAMES.map do |id, name|
    loader = File.join($stub_plugins_dir, "vgd_#{id}.rb")
    File.file?(loader) ? Extension.new(name, File.read(loader)[/version (\S+)/, 1]) : nil
  end.compact)
  CENTER.auto_update_on_start if run
end

def scenario(title)
  puts "\n#{title}"
  Dir.mktmpdir('vgd-auto-') do |tmp|
    $stub_plugins_dir = File.join(tmp, 'Plugins')
    ENV['APPDATA'] = File.join(tmp, 'AppData')
    FileUtils.mkdir_p($stub_plugins_dir)
    $net.clear
    $settings.clear
    $off_in_manager.clear
    $stub_install = nil
    yield
  end
end

def messages; $stub_messages.join("\n---\n"); end
def leftovers; Dir.children(STATE.dir).grep(/installing_|backup_|\.tmp/); end

scenario 'Bình thường: nhiều plugin một lúc' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.6.2', 'library' => '1.2.2' })
  open_sketchup
  check 'cập nhật mọi plugin đã cài có bản mới', disk_version('dim') == '4.0.3' && disk_version('scenes') == '1.6.2'
  check 'không tự cài plugin chưa có trên máy', disk_version('library').nil?
  check 'báo đúng một lần, có tên, phiên bản và nhắc mở lại SketchUp',
        $stub_messages.size == 1 && messages.include?('VGD Dim 4.0.3, VGD Scenes 1.6.2') && messages.include?('mở lại SketchUp'), messages
  check 'có chỉ chỗ tắt tự cập nhật', messages.include?('mục Cài đặt')
  check 'xong thì nhả khóa và dọn bản sao lưu', !CENTER.busy? && leftovers.empty?, leftovers.inspect
  open_sketchup
  check 'lần mở sau: không tải, không cài, không báo gì', $stub_installs.empty? && $stub_messages.empty? && $asked.size == 2, $asked.inspect
end

scenario 'Không hạ bản, beta và stable' do
  put_on_disk('dim', '4.1.0-beta.1')
  put_on_disk('scenes', '1.6.1')
  put_on_disk('claude_chat', '0.5.1-beta.16')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.7.0-beta.1', 'claude_chat' => '0.5.1-beta.17' })
  open_sketchup
  check 'máy đang có bản beta mới hơn: giữ nguyên', disk_version('dim') == '4.1.0-beta.1'
  check 'đang dùng stable: không tự lên beta', disk_version('scenes') == '1.6.1'
  check 'đang dùng beta: tự lên beta mới (id mới trong danh mục, như Claude Chat)', disk_version('claude_chat') == '0.5.1-beta.17'
  publish({ 'claude_chat' => '0.5.1' })
  open_sketchup
  check 'đang dùng beta: tự lên bản stable cùng số', disk_version('claude_chat') == '0.5.1'
  put_on_disk('claude_chat', '0.5.1-beta.17')
  open_sketchup
  check 'người dùng tự lùi về bản cũ: không bị kéo lên lại bản đó', disk_version('claude_chat') == '0.5.1-beta.17'
  publish({ 'claude_chat' => '0.5.2' })
  open_sketchup
  check 'có bản mới hơn nữa thì lại tự cập nhật', disk_version('claude_chat') == '0.5.2'
end

scenario 'Mạng' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  open_sketchup
  check 'không có mạng: im lặng, không cài theo danh mục đi kèm gói', $stub_messages.empty? && $stub_installs.empty? && !CENTER.busy?
  publish({ 'dim' => '4.0.3', 'scenes' => '1.6.2' })
  dim_package = $net[package_url('dim')]
  $net[package_url('dim')] = :down
  4.times { open_sketchup }
  check 'một gói không tải được: gói khác vẫn cập nhật', disk_version('scenes') == '1.6.2' && disk_version('dim') == '4.0.2'
  check 'lỗi mạng không báo và không tính là lần lỗi', $stub_messages.empty? && STATE.failures('dim', '4.0.3').zero?
  $net[package_url('dim')] = :hang
  open_sketchup
  timer = $timers.find(&:repeat)
  check 'đang tải: Center bận', CENTER.busy? && timer
  timer.block.call
  check 'chưa quá giờ thì vẫn chờ', CENTER.busy?
  real_now = Time.method(:now)
  Time.define_singleton_method(:now) { real_now.call + 120 }
  timer.block.call
  Time.define_singleton_method(:now) { real_now.call }
  check 'tải đứng quá lâu: bỏ, nhả khóa, dừng đồng hồ', !CENTER.busy? && $timers.none?(&:repeat) && $stub_messages.empty?
  $net[package_url('dim')] = dim_package
  open_sketchup
  check 'có mạng lại thì cập nhật', disk_version('dim') == '4.0.3'
end

scenario 'Gói sai hoặc cài lỗi' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.6.2' }) { |products| products[0]['download']['sha256'] = 'a' * 64 }
  open_sketchup
  check 'SHA-256 sai: không cài gói đó, gói sau vẫn cài', disk_version('dim') == '4.0.2' && disk_version('scenes') == '1.6.2' && $stub_installs.size == 1
  check 'báo chung một hộp thoại: cái được và cái chưa', $stub_messages.size == 1 && messages.include?('Đã cập nhật: VGD Scenes 1.6.2') && messages.include?('Chưa cập nhật được VGD Dim 4.0.3') && messages.include?('vẫn giữ nguyên'), messages
  open_sketchup
  check 'lỗi lần 2: thử lại nhưng không hiện hộp thoại nữa', $stub_messages.empty? && $asked.include?(package_url('dim'))
  open_sketchup
  check 'lỗi lần 3: báo sẽ không tự thử nữa', messages.include?('Đã lỗi 3 lần'), messages
  open_sketchup
  check 'từ lần 4: không tải lại bản đó', !$asked.include?(package_url('dim')) && $stub_messages.empty?
  publish({ 'dim' => '4.0.4' })
  open_sketchup
  check 'có phiên bản mới thì thử lại từ đầu', disk_version('dim') == '4.0.4'

  publish({ 'dim' => '4.0.5' })
  $stub_install = ->(_path) { Sketchup.stub_write('vgd_dim.rb', '# version 4.0.5'); raise 'đĩa đầy' }
  open_sketchup
  check 'cài lỗi giữa chừng: trả lại đủ bản cũ, dọn sạch', disk_version('dim') == '4.0.4' && leftovers.empty? && messages.include?('đĩa đầy'), messages
  $stub_install = lambda do |_path|
    Sketchup.stub_write('vgd_dim.rb', '# version 4.0.5')
    Sketchup.stub_write('vgd_dim/new_4.0.5.rb', '# chỉ')
    true
  end
  open_sketchup
  check 'SketchUp báo xong mà file chép thiếu: vẫn coi là lỗi và trả lại bản cũ',
        disk_version('dim') == '4.0.4' && !File.exist?(File.join($stub_plugins_dir, 'vgd_dim', 'new_4.0.5.rb')) && STATE.failures('dim', '4.0.5') == 2
  $stub_install = ->(path) { Sketchup.stub_unzip(path).each { |name, data| Sketchup.stub_write(name, data) }; raise SyntaxError, 'lỗi cú pháp' }
  open_sketchup
  check 'mã của gói lỗi cú pháp: trả lại bản cũ, không kẹt ở trạng thái bận', disk_version('dim') == '4.0.4' && !CENTER.busy?
end

scenario 'SketchUp tắt ngang lúc đang cài' do
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.3' })
  $stub_install = ->(_path) { Sketchup.stub_write('vgd_dim.rb', '# version 4.0.3'); throw :crash }
  catch(:crash) { open_sketchup }
  check 'chuẩn bị: loader mới đi với mã cũ, còn nhật ký', disk_version('dim') == ['4.0.3', '4.0.2'] && leftovers.size == 2
  $stub_install = nil
  open_sketchup
  check 'lần mở sau: trả về bản cũ và báo', disk_version('dim') == '4.0.2' && messages.include?('Đã khôi phục bản cũ') && messages.include?('VGD Dim'), messages
  check 'không cài lại ngay trong lần mở đó', $stub_installs.empty? && leftovers.empty?
  open_sketchup
  check 'lần mở kế tiếp thì cập nhật bình thường', disk_version('dim') == '4.0.3'

  publish({ 'dim' => '4.0.4' })
  $stub_install = ->(_path) { Sketchup.stub_write('vgd_dim.rb', '# version 4.0.4'); throw :crash }
  3.times do
    catch(:crash) { open_sketchup }
    open_sketchup
  end
  open_sketchup
  check 'bản cứ làm SketchUp văng thì thử 3 lần rồi thôi', $stub_installs.empty? && disk_version('dim') == '4.0.3'

  publish({ 'dim' => '4.0.5' })
  $stub_install = ->(path) { Sketchup.stub_unzip(path).each { |name, data| Sketchup.stub_write(name, data) }; throw :crash }
  catch(:crash) { open_sketchup }
  $stub_install = nil
  open_sketchup
  check 'tắt ngang ngay sau khi chép đủ: giữ bản mới, dọn nhật ký', disk_version('dim') == '4.0.5' && leftovers.empty? && $stub_messages.empty?, messages

  publish({ 'dim' => '4.0.6' })
  $stub_install = ->(_path) { Sketchup.stub_write('vgd_dim.rb', '# version 4.0.6'); throw :crash }
  catch(:crash) { open_sketchup }
  put_on_disk('dim', '4.0.9')
  $stub_install = nil
  open_sketchup
  check 'người dùng đã tự cài bản mới hơn: không đè bản cũ lên', disk_version('dim') == '4.0.9' && leftovers.empty?
  FileUtils.mkdir_p(File.join(STATE.dir, 'backup_abc123'))
  File.write(File.join(STATE.dir, 'installing_x.json'), '{hỏng')
  open_sketchup
  check 'nhật ký hỏng: bỏ qua và dọn', leftovers.empty? && disk_version('dim') == '4.0.9'
end

scenario 'File đang bị giữ' do
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.3' })
  loader = File.join($stub_plugins_dir, 'vgd_dim.rb')
  # Thư mục trùng tên file thay cho file bị khóa: ghi đè và trả lại đều thất bại
  $stub_install = ->(_path) { File.delete(loader); Dir.mkdir(loader); raise 'file đang được dùng' }
  open_sketchup
  check 'chưa trả lại hết: giữ bản sao lưu và nhắc mở lại SketchUp', leftovers.size == 2 && messages.include?('khôi phục nốt'), messages
  FileUtils.rm_rf(loader)
  $stub_install = nil
  open_sketchup
  check 'mở lại SketchUp: khôi phục nốt bản cũ', disk_version('dim') == '4.0.2' && leftovers.empty?
end

scenario 'Hai cửa sổ SketchUp mở cùng lúc' do
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.3' })
  FileUtils.mkdir_p(STATE.dir)
  File.open(File.join(STATE.dir, 'install.lock'), File::RDWR | File::CREAT) do |other|
    other.flock(File::LOCK_EX)
    open_sketchup
    check 'cửa sổ kia đang cài: cửa sổ này bỏ qua, không báo lỗi', $stub_installs.empty? && $stub_messages.empty? && !CENTER.busy?
  end
  open_sketchup(run: false)
  STATE.record_success('dim', '4.0.3') # cửa sổ kia vừa cài xong
  CENTER.auto_update_on_start
  check 'cửa sổ kia vừa cài xong bản đó: không cài lại', $stub_installs.empty? && $stub_messages.empty?
end

scenario 'Plugin người dùng đã tắt' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.6.2' })
  $off_in_manager << 'VGD Scenes'
  open_sketchup(run: false)
  disabled = File.join(STATE.dir, 'disabled')
  FileUtils.mkdir_p(disabled)
  %w[vgd_dim.rb vgd_dim].each { |name| FileUtils.mv(File.join($stub_plugins_dir, name), disabled) }
  CENTER.auto_update_on_start
  check 'tắt ở tab Quản lý: không cài lại vào Plugins', disk_version('dim').nil?
  check 'bỏ tick trong Extension Manager: không đụng tới', disk_version('scenes') == '1.6.1'
  check 'không báo gì', $stub_messages.empty?
end

scenario 'Center đang bận việc người dùng bấm' do
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.3' })
  open_sketchup(run: false)
  CENTER.instance_variable_set(:@busy, true)
  CENTER.auto_update_on_start
  retry_timer = $timers.last
  check 'chờ rồi thử lại, không giành khóa', disk_version('dim') == '4.0.2' && CENTER.busy? && retry_timer && !retry_timer.repeat
  CENTER.instance_variable_set(:@busy, false)
  2.times { retry_timer.block.call } # SketchUp có thể gọi lại khối hẹn giờ khi hộp thoại đang mở
  check 'hết bận thì cập nhật, đúng một lần', disk_version('dim') == '4.0.3' && $stub_installs.size == 1 && $stub_messages.size == 1
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.4' })
  open_sketchup(run: false)
  CENTER.instance_variable_set(:@busy, true)
  CENTER.auto_update_on_start
  10.times { $timers.pop&.block&.call }
  check 'bận mãi thì thôi, vẫn để nguyên khóa của người dùng', CENTER.busy? && $timers.empty? && $stub_installs.empty?
end

scenario 'Công tắc trong Cài đặt' do
  put_on_disk('dim', '4.0.2')
  publish({ 'dim' => '4.0.3' }, center: '99.0.0')
  $settings['auto_update_plugins'] = false
  open_sketchup
  check 'tắt phần plugin: chỉ cập nhật Center, không hỏi danh mục', disk_version('dim') == '4.0.2' && messages.include?('VGD Center 99.0.0') && !$asked.include?(CENTER::CATALOG_URL)
  $settings['auto_update_plugins'] = true
  $settings['auto_update'] = false
  FileUtils.rm_f(File.join(STATE.dir, 'installs.json'))
  open_sketchup
  check 'tắt phần Center: chỉ cập nhật plugin', disk_version('dim') == '4.0.3' && !messages.include?('Center 99.0.0')
  put_on_disk('dim', '4.0.2')
  $settings.delete('auto_update_plugins')
  FileUtils.rm_f(File.join(STATE.dir, 'installs.json'))
  open_sketchup
  check 'trước đây đã tắt tự cập nhật Center: plugin cũng không tự cập nhật, không gọi mạng', disk_version('dim') == '4.0.2' && $asked.empty?
  $settings.clear
  $settings['language'] = 'en'
  open_sketchup
  check 'cả hai cùng có bản mới: một hộp thoại, Center trước', $stub_messages.size == 1 && messages.include?('Updated: VGD Center 99.0.0, VGD Dim 4.0.3.'), messages
  check 'chọn tiếng Anh thì báo tiếng Anh', messages !~ /[ạảấầẩẫậắằẳẵặẹẻẽếềểễệịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹđ]/, messages
  check 'mọi câu có đủ hai thứ tiếng, cùng chỗ điền',
        CENTER::AutoUpdate::TEXT.values.all? { |entry| entry.keys == %i[vi en] && entry[:vi].scan(/%\{\w+\}/).sort == entry[:en].scan(/%\{\w+\}/).sort }
end

scenario 'Cửa sổ Center đang mở' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.6.2' })
  open_sketchup(run: false)
  scripts = []
  dialog = Object.new
  dialog.define_singleton_method(:execute_script) { |script| scripts << script }
  CENTER.instance_variable_set(:@dialog, dialog)
  CENTER.auto_update_on_start
  check 'không che cửa sổ bằng khung tiến độ, chỉ ghi ở thanh dưới', scripts.none? { |s| s.include?('VGD.progress(') } && scripts.any? { |s| s.include?('Đang tự cập nhật VGD Dim') }
  check 'báo kết quả trong cửa sổ, không hiện hộp thoại riêng', $stub_messages.empty? && scripts.count { |s| s.include?('VGD.notify(') } == 1
  state = JSON.parse(scripts.reverse.find { |s| s.include?('receiveState') }[/receiveState\((.*)\);/m, 1])
  check 'giao diện nhận trạng thái công tắc và phiên bản mới',
        state['settings']['auto_update_plugins'] == true && state['products'].all? { |item| item['action'].nil? }
end

scenario 'Nút Cập nhật bấm tay vẫn như cũ' do
  put_on_disk('dim', '4.0.2')
  put_on_disk('scenes', '1.6.1')
  publish({ 'dim' => '4.0.3', 'scenes' => '1.7.0-beta.1' })
  $settings['auto_update'] = false
  open_sketchup
  CENTER.refresh_catalog
  CENTER.queue_plugins(%w[dim scenes])
  check 'cài được cả bản beta khi tự bấm', disk_version('dim') == '4.0.3' && disk_version('scenes') == '1.7.0-beta.1' && messages.include?('Đã cài hoặc cập nhật 2 plugin')
  publish({ 'dim' => '4.0.4', 'scenes' => '1.7.0' }) { |products| products[0]['download']['sha256'] = 'b' * 64 }
  open_sketchup
  CENTER.refresh_catalog
  CENTER.queue_plugins(%w[dim scenes])
  check 'lỗi thì dừng hàng đợi và báo', disk_version('scenes') == '1.7.0-beta.1' && messages.include?('SHA-256') && !CENTER.busy?, messages
  $stub_install = ->(_path) { Sketchup.stub_write('vgd_scenes.rb', '# version 1.7.0'); throw :crash }
  catch(:crash) { CENTER.queue_plugins(%w[scenes]) }
  $stub_install = nil
  open_sketchup
  check 'bấm tay mà SketchUp tắt ngang: vẫn được khôi phục dù đã tắt tự cập nhật', disk_version('scenes') == '1.7.0-beta.1' && messages.include?('Đã khôi phục bản cũ')
end

puts $fail.empty? ? "\nTẤT CẢ ĐẠT (#{$pass})" : "\nCÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
