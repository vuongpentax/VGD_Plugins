# encoding: UTF-8
# Lên từ bản còn tên VGD Claude Chat: dữ liệu cũ dùng tiếp được, máy mới thì dùng thư mục tên mới.
#   ruby dev/test_ten_cu.rb          (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp vì dùng SketchUp giả)
# Dữ liệu cũ mặc định do mã hiện tại ghi vào thư mục tên cũ. Có bản cũ thật thì đặt VGD_BAN_CU=<thư mục plugin cũ> để chính nó ghi.
require 'json'
require 'open3'
require 'tmpdir'
require 'fileutils'

# Tiến trình con: nạp mã ở một thư mục plugin rồi ghi hoặc đọc
if ARGV[0] == 'con'
  _, viec, plugin = ARGV
  $stdout.set_encoding('UTF-8')
  require File.join(plugin, 'dev', 'fake_sketchup.rb')
  c = VGD.const_defined?(:AiChat) ? VGD::AiChat : VGD::ClaudeChat
  model = Sketchup.active_model = Sketchup::Model.new('C:/Nhà mẫu/Bếp.skp')
  bang = File.join(ENV['LOCALAPPDATA'], 'bang.json')
  anchor = { 'path' => '', 'world' => [1.0, 2.0, 3.0], 'local' => [1.0, 2.0, 3.0], 'camera' => nil, 'names' => ['Tủ'] }
  if viec == 'ghi'
    c::Store.save_setting('mode', 'plan')
    c::Store.save_setting('outside', 'on' => true, 'port' => 50_123, 'key' => 'k')
    c::Store.save_chat(model.path, c::Store.new_chat.merge('log' => [%w[user xin]], 'sessions' => { 'claude' => 'phien-1' }))
    c::Rules.add('Ván dày 17.5')
    c::Pins.new(model).add(anchor, 'Hạ tủ xuống 50')
    File.write(bang, JSON.generate('ten' => c::Pins::TABLE, 'du_lieu' => model.attribute_dictionary(c::Pins::TABLE).map { |k, v| [k, v] }))
  else
    saved = JSON.parse(File.read(bang, encoding: 'UTF-8'))
    saved['du_lieu'].each { |key, value| model.set_attribute(saved['ten'], key, value) }
    pins = c::Pins.new(model)
    puts JSON.generate('root' => File.basename(c::Store.root), 'mode' => c::Store.settings['mode'], 'chat' => c::Store.load_chat(model.path).slice('log', 'sessions'),
                       'rules' => c::Rules.list.to_s, 'pins' => pins.all.map { |p| [p['text'], pins.mine?(p)] }, 'port' => c::Store.settings.dig('outside', 'port'))
  end
  exit
end

ROOT = File.expand_path('..', __dir__)
@fails = []

def check(name, ok, detail = nil)
  puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
  @fails << name unless ok
end

def con(local, viec, plugin = ROOT)
  said, status = Open3.capture2e({ 'LOCALAPPDATA' => local, 'USERPROFILE' => local }, RbConfig.ruby, '-W0', __FILE__, 'con', viec, plugin)
  said.force_encoding('UTF-8')
  abort "#{viec} hỏng:\n#{said}" unless status.success?
  said
end

old = Dir.mktmpdir('máy cũ ')
FileUtils.mkdir_p(File.join(old, 'VGD_Claude_Chat'))
con(old, 'ghi', ENV['VGD_BAN_CU'] || ROOT)
now = JSON.parse(con(old, 'doc'))
check 'máy đã dùng bản tên cũ: giữ thư mục cũ, không sinh thư mục mới', now['root'] == 'VGD_Claude_Chat' && !File.exist?(File.join(old, 'VGD_AI_Chat')), now
check 'còn cài đặt', now['mode'] == 'plan' && now['port'] == 50_123, now
check 'còn đoạn chat và phiên của hãng', now['chat'] == { 'log' => [%w[user xin]], 'sessions' => { 'claude' => 'phien-1' } }, now
check 'còn quy tắc', now['rules'].include?('17.5'), now
check 'còn comment trong file, vẫn tính là của mình', now['pins'] == [['Hạ tủ xuống 50', true]], now

fresh = Dir.mktmpdir('máy mới ')
con(fresh, 'ghi')
now = JSON.parse(con(fresh, 'doc'))
check 'máy mới: dùng thư mục tên mới', now['root'] == 'VGD_AI_Chat' && !File.exist?(File.join(fresh, 'VGD_Claude_Chat')), now
FileUtils.mkdir_p(File.join(fresh, 'VGD_Claude_Chat'))
check 'có cả hai thư mục thì theo thư mục mới', JSON.parse(con(fresh, 'doc'))['root'] == 'VGD_AI_Chat'

# Gói đã cài trong app Claude tìm đúng thư mục
if system('node --version', out: File::NULL, err: File::NULL)
  bridge = File.read(File.join(ROOT, 'runtime', 'vgd_ai_chat', 'outside', 'bridge.js'), encoding: 'UTF-8')
  script = "const fs = require('fs'), os = require('os'), path = require('path');\n#{bridge[/^const local = .*?^const settings = [^\n]+/m]}\nconsole.log(path.basename(path.dirname(settings)));"
  where = ->(local) { Open3.capture2({ 'LOCALAPPDATA' => local }, 'node', '-e', script)[0].strip }
  check 'cầu nối của app Claude theo cùng thư mục', [where[old], where[fresh]] == %w[VGD_Claude_Chat VGD_AI_Chat], [where[old], where[fresh]]
end

[old, fresh].each { |dir| FileUtils.rm_rf(dir) }
puts @fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{@fails.size} LỖI"
exit(@fails.empty? ? 0 : 1)
