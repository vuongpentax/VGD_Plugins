# encoding: UTF-8
# Mô hình thư viện của chế độ Render (0.20.0-beta.24): đọc file của mô hình Poly Haven theo khuôn API công khai (dữ liệu
# mẫu tự dựng ở đây, CHƯA so với máy chủ thật), cache giữ đường dẫn tương đối, file .gltf tự chứa; đặt hộp thay thế
# (core/render_assets.rb), xuất node mô hình (ModelExport), callback của giao diện.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_assets.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require 'tmpdir'
require_relative 'render_sample_model'
require 'render_library'
require 'render_assets'
require 'dialog'

module UI
  def self.start_timer(_seconds, _repeat, &_block)
    1
  end

  def self.stop_timer(_id); end
end

module Sketchup
  module Http
    GET = 'GET'.freeze
    Response = Struct.new(:status_code, :body)
    class Request
      class << self
        attr_accessor :responses, :log
      end
      attr_accessor :headers

      def initialize(url, _method = GET)
        @url = url
      end

      def start
        Request.log << @url
        code, body = Request.responses.fetch(@url, [404, ''])
        yield self, Response.new(code, body)
        true
      end
    end
  end

  def self.active_model
    $model
  end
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

def near(a, b, eps = 1e-6)
  a.zip(b).all? { |x, y| (x - y).abs < eps }
end

class FakeDialog
  attr_reader :sent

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

L = VGD::Render::RenderLibrary
RA = VGD::Render::RenderAssets
DL = 'https://dl.polyhaven.org/file/ph-assets/Models'

# --- Danh sách và file của mô hình Poly Haven
check 'danh sách mô hình: địa chỉ riêng', L.list_url('polyhaven_model', 'chair', 0) == 'https://api.polyhaven.com/assets?t=models'
files_json = { 'gltf' => { '1k' => { 'gltf' => { 'url' => "#{DL}/gltf/1k/ghe/ghe_1k.gltf", 'include' => {
  'ghe.bin' => { 'url' => "#{DL}/gltf/1k/ghe/ghe.bin" },
  'textures/ghe_diff_1k.jpg' => { 'url' => "#{DL}/jpg/1k/ghe/ghe_diff_1k.jpg" } } } } },
               'blend' => {} }.to_json
list = L.parse_polyhaven_model(files_json)
check 'file mô hình: .gltf trước, rồi file đi kèm theo đường dẫn tương đối',
      list.map { |f| f['name'] } == %w[ghe_1k.gltf ghe.bin textures/ghe_diff_1k.jpg] && list.all? { |f| L.allowed_url?(f['url']) }
[['đường dẫn lùi thư mục', { '../x.bin' => { 'url' => "#{DL}/x.bin" } }],
 ['đường dẫn tuyệt đối', { '/etc/x.bin' => { 'url' => "#{DL}/x.bin" } }],
 ['đuôi lạ', { 'x.exe' => { 'url' => "#{DL}/x.exe" } }],
 ['máy chủ lạ', { 'x.bin' => { 'url' => 'https://evil.com/x.bin' } }]].each do |name, include|
  raw = { 'gltf' => { '1k' => { 'gltf' => { 'url' => "#{DL}/a.gltf", 'include' => include } } } }.to_json
  bad = begin; L.parse_polyhaven_model(raw); false; rescue ArgumentError; true; end
  check "file mô hình: #{name} thì báo lỗi", bad
end
bad = begin; L.parse_polyhaven_model({ 'blend' => {} }.to_json); false; rescue ArgumentError => e; e.message.include?('không như dự kiến'); end
check 'không có glTF: báo lỗi', bad
check 'đường dẫn: chấp nhận thư mục con, không chấp nhận . hay ..', L.model_path?('a/b/c.png') && !L.model_path?('a/./c.png') &&
                                                                    !L.model_path?('a/../c.png') && !L.model_path?('a\\c.png')

# --- Cache và file .gltf tự chứa
gltf = { 'asset' => { 'version' => '2.0' }, 'buffers' => [{ 'uri' => 'ghe.bin', 'byteLength' => 3 }],
         'images' => [{ 'uri' => 'textures/ghe%5Fdiff_1k.jpg' }] }.to_json
Dir.mktmpdir do |dir|
  ENV['VGD_RENDER_LIBRARY_DIR'] = dir
  check 'cache: chưa tải thì rỗng', L.cached_model('ghe').empty?
  got = [{ 'name' => 'ghe_1k.gltf', 'data' => gltf }, { 'name' => 'ghe.bin', 'data' => "\x01\x02\x03".b },
         { 'name' => 'textures/ghe_diff_1k.jpg', 'data' => 'JPG' }]
  stored = L.store_model('ghe', got)
  check 'cache: giữ đường dẫn tương đối, không còn file .part', stored.map { |f| f['name'] }.sort == %w[ghe.bin ghe_1k.gltf textures/ghe_diff_1k.jpg] &&
                                                             File.exist?(File.join(dir, 'polyhaven_model', 'ghe', 'textures', 'ghe_diff_1k.jpg')) &&
                                                             Dir.glob(File.join(dir, '**', '*.part')).empty?
  FileUtils.rm(File.join(dir, 'polyhaven_model', 'ghe', 'ghe_1k.gltf'))
  check 'cache: thiếu file .gltf (tải dở) thì coi như chưa có', L.cached_model('ghe').empty?
  L.store_model('ghe', got)
  text = L.embed_gltf(L.cached_model('ghe'))
  out = JSON.parse(text)
  check '.gltf tự chứa: buffer và ảnh thành data URI (tên có %5F đọc đúng)',
        out['buffers'][0]['uri'] == 'data:application/octet-stream;base64,AQID' && out['images'][0]['uri'] == 'data:image/jpeg;base64,SlBH'
  bad = begin; L.embed_gltf(got.first(2)); false; rescue ArgumentError => e; e.message.include?('thiếu file'); end
  check '.gltf tự chứa: thiếu ảnh thì báo', bad
  ENV.delete('VGD_RENDER_LIBRARY_DIR')
end

# --- Đặt hộp thay thế
model = SampleModel.build(chairs: 1)
$model = model
before = model.entities.to_a.size
asset = { 'id' => 'ghe', 'name' => 'Ghế gỗ', 'size' => [0.5, 0.9, 0.4] }
inst = RA.place(model, asset, [1.0, 0.0, -2.0])
check 'đặt: một thao tác có tên, thêm một bản đặt ở cấp ngoài cùng',
      model.operations == [[:start, 'VGD Render: thêm mô hình'], [:commit]] && model.entities.to_a.size == before + 1
check 'đặt: gốc tại điểm bấm, đổi về trục SketchUp (x, -z, y), không xoay',
      near(inst.transformation.to_a[12, 3].map { |v| v * 0.0254 }, [1.0, 2.0, 0.0]) && inst.transformation.to_a[0, 11] == [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
defn = inst.definition
pts = defn.entities.to_a.flat_map { |f| f.instance_variable_get(:@points).map(&:to_a) }
xs, ys, zs = pts.transpose
check 'hộp thay thế: 6 mặt, rộng 0,5 m (X), sâu 0,4 m (Y), cao 0,9 m (Z), gốc ở giữa đáy',
      defn.entities.to_a.size == 6 && near([xs.min, xs.max, ys.min, ys.max, zs.min, zs.max].map { |v| v * 0.0254 }, [-0.25, 0.25, -0.2, 0.2, 0, 0.9]) &&
      defn.name == 'VGD Mô hình: Ghế gỗ'
check 'đọc lại: mô hình của bản đặt', RA.asset_of(inst) == { 'source' => 'polyhaven_model', 'id' => 'ghe', 'name' => 'Ghế gỗ', 'size' => [0.5, 0.9, 0.4] }
again = RA.place(model, asset.merge('size' => [9, 9, 9]), [0, 0, 0])
check 'đặt lần hai: dùng lại định nghĩa (giữ cỡ cũ)', again.definition.equal?(defn) && RA.asset_of(again)['size'] == [0.5, 0.9, 0.4]
chair = model.entities.to_a.find { |e| e.is_a?(Sketchup::ComponentInstance) && !RA.asset_of(e) }
check 'bản đặt thường: không phải mô hình', !chair.nil? && RA.asset_of(model.entities.to_a.first).nil?
[['mã lạ', asset.merge('id' => 'a/b'), [0, 0, 0]], ['cỡ 0', asset.merge('size' => [0, 1, 1]), [0, 0, 0]],
 ['cỡ quá lớn', asset.merge('size' => [1, 5000, 1]), [0, 0, 0]], ['điểm thiếu', asset, [0, 0]],
 ['điểm lạ', asset, [0, Float::NAN, 0]]].each do |name, data, point|
  model.operations.clear
  bad = begin; RA.place(model, data, point); false; rescue ArgumentError; true; end
  check "đặt: #{name} thì báo, không mở thao tác", bad && model.operations.empty?
end

# --- Xuất: node mô hình có extras, không xuất hình hộp
data, stats, = VGD::Render::ModelExport.build(model)
glb = VGD::Render::GlbWriter.build(**data)
json_len = glb[12, 4].unpack1('V')
doc = JSON.parse(glb[20, json_len])
nodes = doc['nodes'].select { |n| n['extras'] && n['extras']['asset'] }
check 'xuất: mỗi bản đặt một node có extras.asset và pid', nodes.size == 2 && stats['assets'] == 2 &&
                                                       nodes.map { |n| n['extras']['pid'] }.sort == [inst, again].map(&:persistent_id).sort &&
                                                       nodes[0]['extras']['asset']['size'] == [0.5, 0.9, 0.4]
check 'xuất: node mô hình không có hình, không con; hộp không thành mesh',
      nodes.all? { |n| n['mesh'].nil? && (n['children'] || []).empty? } && (doc['meshes'] || []).none? { |m| m['name'].to_s.start_with?('VGD Mô hình') }
check 'xuất: mô hình không tính vào số bản đặt', stats['instances'] == SampleModel.glb(SampleModel.build(chairs: 1))[1]['instances']

# --- Dialog
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
Http = Sketchup::Http::Request
Http.log = []
Dir.mktmpdir do |dir|
  ENV['VGD_RENDER_LIBRARY_DIR'] = dir
  Http.responses = { 'https://api.polyhaven.com/files/ghe' => [200, files_json],
                     "#{DL}/gltf/1k/ghe/ghe_1k.gltf" => [200, gltf.sub('textures/ghe%5Fdiff_1k.jpg', 'textures/ghe_diff_1k.jpg')],
                     "#{DL}/gltf/1k/ghe/ghe.bin" => [200, "\x01\x02\x03"],
                     "#{DL}/jpg/1k/ghe/ghe_diff_1k.jpg" => [200, 'JPG'] }
  D.asset_get('id' => 'ghe')
  out = dlg.calls('onRenderAsset')
  text = out.map { |o| o['data'] }.join
  check 'tải mô hình: hỏi file, tải 3 file, gửi .gltf tự chứa từng đoạn, lưu cache', Http.log.size == 4 && out.last['done'] && out.all? { |o| o['id'] == 'ghe' } &&
                                                                                     JSON.parse(text)['buffers'][0]['uri'].start_with?('data:') &&
                                                                                     !L.cached_model('ghe').empty?
  Http.log.clear
  dlg.sent.clear
  D.asset_get('id' => 'ghe')
  check 'tải lại: lấy từ cache, không gọi mạng', Http.log.empty? && dlg.calls('onRenderAsset').last['done']
  dlg.sent.clear
  D.asset_get('id' => 'khac')
  out = dlg.calls('onRenderAsset')
  check 'tải lỗi: báo lỗi kèm id', out.size == 1 && out[0]['id'] == 'khac' && out[0]['error'].include?('Không tải được mô hình')
  ENV.delete('VGD_RENDER_LIBRARY_DIR')
end
D.render_mode(true)
D.send_render_model(true)
dlg.sent.clear
count = model.entities.to_a.size
D.add_render_asset('id' => 'ghe', 'name' => 'Ghế gỗ', 'size' => [0.5, 0.9, 0.4], 'point' => [0, 0, 0])
out = dlg.calls('onRenderAssetResult')
added = model.entities.to_a.last
check 'thêm từ giao diện: đặt hộp, báo pid, gửi lại model', model.entities.to_a.size == count + 1 && out == [{ 'pid' => added.persistent_id }] &&
                                                       dlg.sent.any? { |line| line.start_with?('onRenderBegin') } && !D.busy?
dlg.sent.clear
D.add_render_asset('id' => 'ghe', 'size' => 'x', 'point' => [0, 0, 0])
out = dlg.calls('onRenderAssetResult')
check 'thêm lỗi: báo lỗi, không thêm', out.size == 1 && out[0]['error'].include?('Không thêm được mô hình') && model.entities.to_a.size == count + 1

puts
puts "#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
