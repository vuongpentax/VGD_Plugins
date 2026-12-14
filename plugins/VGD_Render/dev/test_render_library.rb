# encoding: UTF-8
# Thư viện vật liệu CC0 (core/render_library.rb): địa chỉ, đọc danh sách / file Poly Haven và ambientCG theo khuôn API
# công khai (dữ liệu mẫu tự dựng ở đây, CHƯA so với máy chủ thật), đọc zip, cache trên máy.
# Chạy từ plugins/VGD_Render: ruby dev/test_render_library.rb
require 'json'
require 'zlib'
require 'tmpdir'
require 'fileutils'
require_relative '../runtime/vgd_render/core/render_library'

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

L = VGD::Render::RenderLibrary

# Zip tối thiểu: mỗi mục [tên, dữ liệu, nén?].
def zip(entries)
  body = ''.b
  central = ''.b
  entries.each do |name, data, deflate|
    packed = deflate ? Zlib::Deflate.new(Zlib::DEFAULT_COMPRESSION, -Zlib::MAX_WBITS).then { |z| z.deflate(data, Zlib::FINISH) } : data
    crc = Zlib.crc32(data)
    head = [0x04034b50, 20, 0, deflate ? 8 : 0, 0, 0, crc, packed.bytesize, data.bytesize, name.bytesize, 0].pack('VvvvvvVVVvv')
    central << [0x02014b50, 20, 20, 0, deflate ? 8 : 0, 0, 0, crc, packed.bytesize, data.bytesize, name.bytesize, 0, 0, 0, 0, 0,
                body.bytesize].pack('VvvvvvvVVVvvvvvVV') << name.b
    body << head << name.b << packed
  end
  body + central + [0x06054b50, 0, 0, entries.size, entries.size, central.bytesize, body.bytesize, 0].pack('VvvvvVVv')
end

# --- Địa chỉ
check 'Poly Haven: danh sách mọi texture', L.list_url('polyhaven', 'gỗ', 0) == 'https://api.polyhaven.com/assets?t=textures'
url = L.list_url('ambientcg', 'wood floor"<x>', 2)
check 'ambientCG: tìm theo chữ, trang 3, bỏ ký tự lạ', url.start_with?('https://ambientcg.com/api/v2/full_json?') &&
                                                      url.include?('offset=48') && url.end_with?('&q=wood+floorx')
check 'nguồn sai, mã sai: báo lỗi', (begin; L.list_url('x', '', 0); false; rescue ArgumentError; true; end) &&
                                    (begin; L.files_url('../a'); false; rescue ArgumentError; true; end)
check 'máy chủ được tải: đúng tên và tên con, https', L.allowed_url?('https://dl.polyhaven.org/file/a.jpg') &&
                                                     L.allowed_url?('https://ambientcg.com/get?file=a.zip') &&
                                                     !L.allowed_url?('http://dl.polyhaven.org/a.jpg') &&
                                                     !L.allowed_url?('https://dl.polyhaven.org.evil.com/a.jpg') &&
                                                     !L.allowed_url?('https://evil.com/?https://ambientcg.com/')

# --- Poly Haven
list = { 'wood_floor' => { 'name' => 'Wood Floor', 'categories' => ['wood', 'floor'], 'tags' => ['oak'] },
         'red_brick' => { 'name' => 'Red Brick', 'categories' => ['brick'], 'tags' => [] },
         'bad id!' => { 'name' => 'X' }, 'oak_veneer' => { 'name' => 'Oak Veneer', 'tags' => %w[wood oak] } }.to_json
r = L.parse_polyhaven_list(list, 'oak', 0)
check 'Poly Haven: lọc theo chữ (tên, nhóm, thẻ), xếp theo tên, kèm ảnh nhỏ, bỏ mã sai',
      r['items'].map { |i| i['id'] } == %w[oak_veneer wood_floor] && !r['more'] && r['items'][0]['thumb'].include?('oak_veneer')
check 'Poly Haven: không chữ tìm thì đủ cả', L.parse_polyhaven_list(list, '', 0)['items'].size == 3
check 'Poly Haven: JSON sai khuôn thì báo', (begin; L.parse_polyhaven_list('[]', '', 0); false; rescue ArgumentError; true; end)
files = { 'Diffuse' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/oak/oak_diff_1k.jpg' } } },
          'nor_gl' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/oak/oak_nor_gl_1k.jpg' } } },
          'nor_dx' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/x/oak_nor_dx_1k.jpg' } } },
          'Rough' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/x/oak_rough_1k.jpg' } } },
          'arm' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/x/oak_arm_1k.jpg' } } },
          'AO' => { '1k' => { 'png' => { 'url' => 'https://evil.com/oak_ao_1k.png' } } },
          'Displacement' => { '1k' => { 'jpg' => { 'url' => 'https://dl.polyhaven.org/x/oak_disp_1k.jpg' } } } }.to_json
f = L.parse_polyhaven_files(files)
check 'Poly Haven files: ảnh màu, Normal GL, nhám; bỏ DX, ảnh độ cao, ảnh gộp (đã có nhám riêng), máy chủ lạ',
      f.map { |x| x['name'] } == %w[oak_diff_1k.jpg oak_nor_gl_1k.jpg oak_rough_1k.jpg]
check 'Poly Haven files: không có ảnh dùng được thì báo', (begin; L.parse_polyhaven_files('{}'); false; rescue ArgumentError; true; end)
# HDRI (0.20.0-beta.13)
check 'Poly Haven HDRI: danh sách mọi HDRI', L.list_url('polyhaven_hdri', 'sky', 0) == 'https://api.polyhaven.com/assets?t=hdris'
hfiles = { 'hdri' => { '1k' => { 'hdr' => { 'url' => 'https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/1k/sky_1k.hdr' },
                                 'exr' => { 'url' => 'https://dl.polyhaven.org/x/sky_1k.exr' } },
                       '2k' => { 'hdr' => { 'url' => 'https://dl.polyhaven.org/x/sky_2k.hdr' } } } }.to_json
check 'Poly Haven HDRI files: lấy bản .hdr 1K', L.parse_polyhaven_hdri(hfiles) == [{ 'name' => 'sky_1k.hdr', 'url' => 'https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/1k/sky_1k.hdr' }]
check 'Poly Haven HDRI files: thiếu .hdr hoặc máy chủ lạ thì báo',
      (begin; L.parse_polyhaven_hdri('{"hdri":{"1k":{"exr":{}}}}'); false; rescue ArgumentError; true; end) &&
      (begin; L.parse_polyhaven_hdri({ 'hdri' => { '1k' => { 'hdr' => { 'url' => 'https://evil.com/a.hdr' } } } }.to_json); false; rescue ArgumentError; true; end)
check 'data URL của ảnh .hdr', L.data_url('name' => 'a.hdr', 'data' => '#?RADIANCE').start_with?('data:image/vnd.radiance;base64,Iz9')

# --- ambientCG
acg = { 'foundAssets' => [
  { 'assetId' => 'Wood049', 'displayName' => 'Wood 049', 'previewImage' => { '128-PNG' => 'https://x/128.png', '256-PNG' => 'https://x/256.png' },
    'downloadFolders' => { 'default' => { 'downloadFiletypeCategories' => { 'zip' => { 'downloads' => [
      { 'attribute' => '2K-JPG', 'fullDownloadPath' => 'https://ambientcg.com/get?file=Wood049_2K-JPG.zip' },
      { 'attribute' => '1K-JPG', 'fullDownloadPath' => 'https://ambientcg.com/get?file=Wood049_1K-JPG.zip' }] } } } } },
  { 'assetId' => 'NoZip', 'downloadFolders' => {} },
  { 'assetId' => 'Evil', 'downloadFolders' => { 'default' => { 'downloadFiletypeCategories' => { 'zip' => { 'downloads' => [
    { 'attribute' => '1K-JPG', 'fullDownloadPath' => 'https://evil.com/a.zip' }] } } } } }], 'nextPageHttp' => 'https://next' }.to_json
a = L.parse_ambientcg_list(acg)
check 'ambientCG: mục có zip 1K-JPG ở máy chủ ambientCG, ảnh nhỏ 256, còn trang sau; bỏ mục không zip hay máy chủ lạ',
      a['items'].size == 1 && a['items'][0]['zip'].end_with?('Wood049_1K-JPG.zip') && a['items'][0]['thumb'] == 'https://x/256.png' && a['more']
check 'ambientCG: JSON sai khuôn thì báo', (begin; L.parse_ambientcg_list('{}'); false; rescue ArgumentError; true; end)

# --- zip
color = 'JPEGDATA' * 50
z = zip([['Wood049_1K-JPG_Color.jpg', color, true], ['Wood049_1K-JPG_NormalGL.jpg', 'NNN', false],
         ['Wood049.usdc', 'usd', false], ['Wood049_1K-JPG.mtlx', '<x/>', true], ['Wood049_PREVIEW.jpg', 'p', false]])
imgs = L.zip_images(z)
check 'zip: lấy ảnh jpg (nén và không nén), bỏ file khác và ảnh xem trước',
      imgs.map { |i| i['name'] } == %w[Wood049_1K-JPG_Color.jpg Wood049_1K-JPG_NormalGL.jpg] && imgs[0]['data'] == color
check 'zip hỏng: báo', (begin; L.zip_images('khong phai zip'); false; rescue ArgumentError; true; end)

# --- cache
Dir.mktmpdir do |dir|
  ENV['VGD_RENDER_LIBRARY_DIR'] = dir
  check 'cache: chưa tải thì rỗng', L.cached('polyhaven', 'oak').empty?
  got = L.store('polyhaven', 'oak', [{ 'name' => 'oak_diff_1k.jpg', 'data' => 'abc' }, { 'name' => '../x.jpg', 'data' => 'z' },
                                     { 'name' => 'a.exe', 'data' => 'z' }])
  check 'cache: ghi ảnh vào thư mục riêng của vật liệu, tên lạ hay đường dẫn ra ngoài thì không theo',
        got.map { |g| g['name'] }.sort == %w[oak_diff_1k.jpg x.jpg] && !File.exist?(File.join(dir, 'polyhaven', 'x.jpg')) &&
        Dir.glob(File.join(dir, '**', '*.part')).empty?
  check 'cache: đọc lại', L.cached('polyhaven', 'oak').find { |g| g['name'] == 'oak_diff_1k.jpg' }['data'] == 'abc'
  check 'cache: mã sai thì báo', (begin; L.cache_dir('polyhaven', '../../x'); false; rescue ArgumentError; true; end)
  ENV.delete('VGD_RENDER_LIBRARY_DIR')
end
check 'data URL: theo đuôi file', L.data_url('name' => 'a.png', 'data' => 'x') == 'data:image/png;base64,eA==' &&
                                  L.data_url('name' => 'a.jpg', 'data' => 'x').start_with?('data:image/jpeg;base64,')

# --- Dialog: tìm và tải qua Sketchup::Http (giả lập trả lời ngay)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require_relative 'render_sample_model'
require 'dialog'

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
        Request.log << [@url, headers]
        code, body = Request.responses.fetch(@url, [404, ''])
        yield self, Response.new(code, body)
        true
      end
    end
  end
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

D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
Http = Sketchup::Http::Request
Http.log = []
Http.responses = { 'https://api.polyhaven.com/assets?t=textures' => [200, list] }
D.library_search('source' => 'polyhaven', 'query' => 'oak', 'page' => 0, 'seq' => 1)
D.library_search('source' => 'polyhaven', 'query' => 'brick', 'page' => 0, 'seq' => 2)
out = dlg.calls('onRenderLibrary')
check 'tìm Poly Haven: tải danh sách một lần (lần sau lọc trên máy), trả kết quả kèm seq, gửi User-Agent riêng',
      Http.log.size == 1 && out.map { |o| o['seq'] } == [1, 2] && out[0]['items'].size == 2 && out[1]['items'][0]['id'] == 'red_brick' &&
      Http.log[0][1]['User-Agent'].start_with?('VGD Render')
Http.responses['https://ambientcg.com/api/v2/full_json?type=Material&include=downloadData,imageData&limit=24&offset=0&q=wood'] = [500, '']
dlg.sent.clear
D.library_search('source' => 'ambientcg', 'query' => 'wood', 'page' => 0, 'seq' => 3)
out = dlg.calls('onRenderLibrary')
check 'tìm ambientCG lỗi mạng: báo lỗi kèm mã HTTP', out.size == 1 && out[0]['error'].include?('HTTP 500') && out[0]['seq'] == 3

Dir.mktmpdir do |dir|
  ENV['VGD_RENDER_LIBRARY_DIR'] = dir
  Http.log.clear
  Http.responses['https://api.polyhaven.com/files/oak'] = [200, files]
  Http.responses['https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/oak/oak_diff_1k.jpg'] = [200, 'D' * 10]
  Http.responses['https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/oak/oak_nor_gl_1k.jpg'] = [200, 'N' * 10]
  Http.responses['https://dl.polyhaven.org/x/oak_rough_1k.jpg'] = [200, 'R' * 10]
  dlg.sent.clear
  D.library_get('source' => 'polyhaven', 'id' => 'oak', 'seq' => 4)
  parts = dlg.calls('onRenderLibraryFile')
  check 'tải Poly Haven: đọc danh sách file, tải từng ảnh, lưu cache, gửi từng ảnh (index / count) cho giao diện',
        Http.log.size == 4 && parts.map { |p| p['name'] } == %w[oak_diff_1k.jpg oak_nor_gl_1k.jpg oak_rough_1k.jpg] &&
        parts.all? { |p| p['count'] == 3 && p['done'] && p['seq'] == 4 } && parts[0]['data'] == 'data:image/jpeg;base64,' + ['D' * 10].pack('m0') &&
        File.exist?(File.join(dir, 'polyhaven', 'oak', 'oak_rough_1k.jpg'))
  Http.log.clear
  dlg.sent.clear
  D.library_get('source' => 'polyhaven', 'id' => 'oak', 'seq' => 5)
  check 'tải lại vật liệu đã có: lấy từ cache, không gọi mạng', Http.log.empty? && dlg.calls('onRenderLibraryFile').size == 3
  Http.responses['https://dl.polyhaven.org/x/oak_rough_1k.jpg'] = [404, '']
  dlg.sent.clear
  D.library_get('source' => 'polyhaven', 'id' => 'oak2', 'seq' => 6)
  e = dlg.calls('onRenderLibraryFile')
  check 'tải lỗi: báo lỗi kèm seq, không lưu bộ dở vào cache', e.size == 1 && e[0]['error'].include?('Không tải được') && e[0]['seq'] == 6 &&
                                                               !File.directory?(File.join(dir, 'polyhaven', 'oak2'))
  Http.responses['https://ambientcg.com/get?file=Wood049_1K-JPG.zip'] = [200, z]
  dlg.sent.clear
  D.library_get('source' => 'ambientcg', 'id' => 'Wood049', 'zip' => 'https://ambientcg.com/get?file=Wood049_1K-JPG.zip', 'seq' => 7)
  parts = dlg.calls('onRenderLibraryFile')
  check 'tải ambientCG: tải zip, lấy ảnh, lưu cache, gửi giao diện', parts.map { |p| p['name'] } == %w[Wood049_1K-JPG_Color.jpg Wood049_1K-JPG_NormalGL.jpg]
  dlg.sent.clear
  Http.log.clear
  D.library_get('source' => 'ambientcg', 'id' => 'X1', 'zip' => 'https://evil.com/x.zip', 'seq' => 8)
  e = dlg.calls('onRenderLibraryFile')
  check 'địa chỉ zip ngoài ambientCG: không tải, báo lỗi', Http.log.empty? && e.size == 1 && e[0]['error'].include?('ambientCG')
  # HDRI: danh sách riêng (không lẫn với texture), tải .hdr, lưu cache.
  Http.log.clear
  Http.responses['https://api.polyhaven.com/assets?t=hdris'] = [200, { 'sky_a' => { 'name' => 'Sky A', 'tags' => ['sky'] } }.to_json]
  dlg.sent.clear
  D.library_search('source' => 'polyhaven_hdri', 'query' => 'sky', 'page' => 0, 'seq' => 9)
  out = dlg.calls('onRenderLibrary')
  check 'tìm HDRI: tải danh sách HDRI riêng', Http.log.size == 1 && out[0]['source'] == 'polyhaven_hdri' && out[0]['items'].map { |i| i['id'] } == ['sky_a']
  Http.responses['https://api.polyhaven.com/files/sky_a'] = [200, hfiles]
  Http.responses['https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/1k/sky_1k.hdr'] = [200, '#?RADIANCE' + 'x' * 20]
  dlg.sent.clear
  D.library_get('source' => 'polyhaven_hdri', 'id' => 'sky_a', 'seq' => 10)
  parts = dlg.calls('onRenderLibraryFile')
  check 'tải HDRI: một file .hdr, data URL Radiance, lưu cache', parts.size == 1 && parts[0]['name'] == 'sky_1k.hdr' &&
        parts[0]['data'].start_with?('data:image/vnd.radiance;base64,Iz9') && File.exist?(File.join(dir, 'polyhaven_hdri', 'sky_a', 'sky_1k.hdr'))
  ENV.delete('VGD_RENDER_LIBRARY_DIR')
end

puts "\n#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
