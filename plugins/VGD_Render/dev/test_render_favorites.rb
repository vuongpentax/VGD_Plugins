# encoding: UTF-8
# Mục yêu thích của thư viện (core/render_favorites.rb + Dialog, từ 0.20.0-beta.35): lưu trên máy trong favorites.json
# cạnh các thư mục tải về (RenderLibrary.root), làm sạch khi đọc / ghi, ghi qua file tạm. Chạy từ plugins/VGD_Render:
# ruby dev/test_render_favorites.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require 'tmpdir'
require_relative 'render_sample_model'
require 'dialog'

module UI
  def self.start_timer(*); end
  def self.stop_timer(*); end
end

$pass = 0
$fail = []
def check(name, ok)
  if ok
    $pass += 1
    puts "OK   #{name}"
  else
    $fail << name
    puts "FAIL #{name}"
  end
end

class FakeDialog
  def initialize
    @sent = []
  end

  def visible?; true; end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

RF = VGD::Render::RenderFavorites
RL = VGD::Render::RenderLibrary
D = VGD::Render::Dialog
dir = Dir.mktmpdir('vgd-fav')
ENV['VGD_RENDER_LIBRARY_DIR'] = dir

check 'nơi lưu: favorites.json cạnh các thư mục tải về của thư viện', RF.path == File.join(dir, 'favorites.json') &&
                                                                     RL.root == dir && RL.cache_dir('polyhaven', 'wood') == File.join(dir, 'polyhaven', 'wood')
check 'chưa có file: rỗng', RF.read == []

wood = { 'source' => 'polyhaven', 'id' => 'wood_floor', 'name' => 'Wood Floor', 'thumb' => 'https://cdn.polyhaven.com/a.png' }
brick = { 'source' => 'ambientcg', 'id' => 'Bricks001', 'name' => 'Bricks 001', 'thumb' => '',
          'zip' => 'https://ambientcg.com/get?file=Bricks001_1K-JPG.zip' }
sky = { 'source' => 'polyhaven_hdri', 'id' => 'sunset', 'name' => 'Sunset', 'thumb' => 'https://cdn.polyhaven.com/s.png' }
chair = { 'source' => 'polyhaven_model', 'id' => 'chair_01', 'name' => 'Chair', 'thumb' => 'https://cdn.polyhaven.com/c.png' }
saved = RF.write([wood, brick, sky, chair])
check 'ghi: đủ 4 mục (vật liệu 2 nguồn, HDRI, mô hình), file có trên máy', saved.size == 4 && File.file?(RF.path) &&
                                                                          JSON.parse(File.read(RF.path))['items'].size == 4
check 'ghi qua file tạm: không còn file tạm', Dir.children(dir).sort == ['favorites.json']
check 'đọc lại đúng thứ tự, giữ địa chỉ tải ambientCG', RF.read == [wood, brick, sky, chair]

bad = [
  wood,
  { 'source' => 'lạ', 'id' => 'x', 'name' => 'x' },
  { 'source' => 'polyhaven', 'id' => '../x', 'name' => 'x' },
  { 'source' => 'ambientcg', 'id' => 'NoZip', 'name' => 'x' },
  { 'source' => 'ambientcg', 'id' => 'BadZip', 'name' => 'x', 'zip' => 'https://ke-xau.example/x.zip' },
  'không phải mục',
  wood.merge('name' => 'Trùng'),
  { 'source' => 'polyhaven', 'id' => 'plain', 'name' => 'n' * 300, 'thumb' => 'http://khong-an-toan/a.png' }
]
clean = RF.clean(bad)
check 'làm sạch: bỏ nguồn lạ, mã sai, ambientCG thiếu / sai địa chỉ tải, mục trùng (giữ mục đầu)',
      clean.map { |it| it['id'] } == %w[wood_floor plain] && clean[0]['name'] == 'Wood Floor'
check 'ảnh nhỏ không phải https: bỏ ảnh; tên dài: cắt 200 ký tự', clean[1]['thumb'] == '' && clean[1]['name'].size == 200
check 'tối đa 500 mục', RF.clean(Array.new(600) { |i| { 'source' => 'polyhaven', 'id' => "m#{i}", 'name' => 'm' } }).size == 500
File.write(RF.path, '{hỏng')
check 'file hỏng: rỗng, không lỗi', RF.read == []

dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
RF.write([sky])
D.push_favorites
check 'gửi giao diện mục yêu thích', dlg.calls('onRenderFavorites').last == { 'items' => [sky] }
D.save_favorites('items' => [chair, wood])
check 'giao diện lưu: ghi file, không gửi lại', RF.read == [chair, wood] && dlg.calls('onRenderFavorites').size == 1
ENV['VGD_RENDER_LIBRARY_DIR'] = RF.path # là file, không tạo được thư mục
D.save_favorites('items' => [sky])
check 'không ghi được: báo giao diện', dlg.calls('onRenderFavorites').last['error'].to_s.include?('Không lưu được mục yêu thích')
ENV['VGD_RENDER_LIBRARY_DIR'] = File.join(dir, 'moi', 'sau')
RF.write([sky])
check 'thư mục chưa có: tự tạo', RF.read == [sky]

FileUtils.rm_rf(dir)
puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
