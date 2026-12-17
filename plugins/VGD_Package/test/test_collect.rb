# encoding: UTF-8
# Test Collect (gom texture), đọc map phụ Enscape và ghi zip bằng dữ liệu giả lập (không cần SketchUp hay Enscape).
# Chạy từ plugins/VGD_Package: ruby test/test_collect.rb. Cấu trúc XML Enscape dựng theo research/PHASE0_ENSCAPE_FINDINGS.md, chưa đối chiếu Enscape thật.
require 'tmpdir'
require 'fileutils'
require 'json'
require 'digest'
require 'time'
require 'base64'
$LOADED_FEATURES << 'sketchup.rb'
module Sketchup
  def self.version; '24.0.0'; end
  class Material; end
  class Texture; end
end
module VGD; module Pack; PLUGIN_VERSION = 'test'; end; end
%w[compatibility asset adapters/sketchup_texture adapters/sketchup_pbr adapters/enscape_files scanner zip_writer collector scanner].each do |f|
  require File.expand_path("../vgd_package/#{f}", __dir__)
end
$pass = 0; $fail = []
def check(name, cond); cond ? ($pass += 1) : ($fail << name); puts "#{cond ? 'OK  ' : 'FAIL'} #{name}"; end

class FakeDict
  def initialize(h); @h = h; end
  def [](k); @h[k]; end
  def each_pair(&b); @h.each_pair(&b); end
end
class FakeTexture
  attr_reader :filename
  def initialize(filename, bytes = nil); @filename = filename; @bytes = bytes; end
  def write(path, *); File.binwrite(path, @bytes); end
  def valid?; true; end
end
class FakeMaterial
  attr_reader :name, :texture
  def initialize(name, texture: nil, dicts: {}); @name = name; @texture = texture; @dicts = dicts; end
  def attribute_dictionary(n); @dicts[n] && FakeDict.new(@dicts[n]); end
  def set_attribute(d, k, v); @dicts[d][k] = v; end
end
class FakeModel
  attr_reader :path, :materials, :ops
  def initialize(path, materials); @path = path; @materials = materials; @ops = []; end
  def start_operation(*); @ops << :start; end
  def commit_operation; @ops << :commit; end
  def abort_operation; @ops << :abort; end
  def save_copy(to); File.binwrite(to, "SKP:#{@materials.map { |m| m.attribute_dictionary('Enscape.Material') && m.attribute_dictionary('Enscape.Material')['MaterialData'] }.join('|')}"); end
end

def enscape_xml(channels)
  nodes = channels.map { |tag, path| "<#{tag}><Filepath>#{path}</Filepath></#{tag}>" }.join
  "<MaterialData><Textures>#{nodes}</Textures><BumpMapType>Normal</BumpMapType></MaterialData>"
end

Dir.mktmpdir do |root|
  a = File.join(root, 'a'); b = File.join(root, 'b'); out = File.join(root, 'out')
  [a, b, out].each { |d| Dir.mkdir(d) }
  File.binwrite(File.join(a, 'wood.jpg'), 'WOOD-A')
  File.binwrite(File.join(b, 'wood.jpg'), 'WOOD-B')
  File.binwrite(File.join(a, 'rough.png'), 'ROUGH')
  File.binwrite(File.join(a, 'mask.png'), 'MASK')
  skp = File.join(a, 'room.skp')
  embedded = Base64.strict_encode64('EMBEDDED-HEIGHT')
  tex_xml = "<SerializedEmbeddedTexture><FilenameHint>C:\\old\\height_map.jpg</FilenameHint><Base64Content>#{embedded}</Base64Content></SerializedEmbeddedTexture>"
  m1 = FakeMaterial.new('Gỗ', texture: FakeTexture.new(File.join(a, 'wood.jpg')),
    dicts: { 'Enscape.Material' => { 'MaterialData' => enscape_xml('RoughnessTexture' => 'rough.png', 'MaskTexture' => 'mask.png', 'BumpTexture' => 'C:\\missing\\bump.jpg') },
             'Enscape.TextureData' => { 'HeightTextureData' => tex_xml } })
  m2 = FakeMaterial.new('Sàn', texture: FakeTexture.new(File.join(b, 'wood.jpg')))
  m3 = FakeMaterial.new('Nhúng', texture: FakeTexture.new('C:\\gone\\inside.png', 'INSIDE'))
  model = FakeModel.new(skp, [m1, m2, m3])

  refs = VGD::Pack::Adapters::EnscapeFiles.file_references(m1)
  check 'Enscape: đọc 3 đường dẫn kênh phụ', refs.map { |r| r[:channel] }.sort == %w[bump mask roughness]
  check 'Enscape: vật liệu không có dữ liệu → rỗng', VGD::Pack::Adapters::EnscapeFiles.file_references(m2) == []
  check 'Enscape: ảnh nhúng giải mã Base64', VGD::Pack::Adapters::EnscapeFiles.embedded_images(m1).first[:data] == 'EMBEDDED-HEIGHT'
  bad = FakeMaterial.new('Hỏng', dicts: { 'Enscape.Material' => { 'MaterialData' => '<không đóng' } })
  check 'Enscape: XML hỏng không gây lỗi', VGD::Pack::Adapters::EnscapeFiles.file_references(bad) == []

  plan = VGD::Pack::Collector.plan(model)
  names = plan[:items].select { |i| i[:status] == 'OK' }.map { |i| File.basename(i[:source]) }.sort
  check 'plan: gom đủ file có thật (cả nhúng SketchUp và nhúng Enscape)', names == %w[height_map.jpg inside.png mask.png rough.png wood.jpg wood.jpg]
  check 'plan: file Enscape thiếu được báo', plan[:missing].map { |i| i[:channel] } == ['bump']
  check 'plan: phát hiện trùng tên khác nội dung', plan[:conflicts].map { |c| c[:name] } == ['wood.jpg']
  check 'plan: tính dung lượng', plan[:total_bytes] == 'WOOD-A'.size + 'WOOD-B'.size + 5 + 4 + 15 + 6
  before = Dir.glob(File.join(root, '**', '*')).reject { |p| p.start_with?(plan[:tmpdir]) }.sort
  result = VGD::Pack::Collector.run(plan, out, on_conflict: :overwrite, zip: true)
  maps = File.join(out, 'maps')
  check 'run: tạo thư mục maps với file đã gom', %w[_vgd_collect.json _vgd_collect.log height_map.jpg inside.png mask.png rough.png wood.jpg] == Dir.children(maps).sort
  check 'run: ghi đè khi trùng tên (file sau thắng)', File.binread(File.join(maps, 'wood.jpg')) == 'WOOD-B'
  check 'run: không đụng file gốc', File.binread(File.join(a, 'wood.jpg')) == 'WOOD-A' && Dir.glob(File.join(root, '**', '*')).reject { |p| p.start_with?(out) || p.start_with?(plan[:tmpdir]) }.sort == before.reject { |p| p.start_with?(out) }
  check 'run: dọn thư mục tạm', !Dir.exist?(plan[:tmpdir])
  manifest = JSON.parse(File.read(File.join(maps, '_vgd_collect.json'), encoding: 'UTF-8'))
  check 'manifest: có đủ mục, file thiếu để trống', manifest['entries'].size == 7 && manifest['entries'].count { |e| e['file'].nil? } == 1 && manifest['entries'].any? { |e| e['file'] == 'maps/rough.png' }
  check 'run: có file zip', File.file?(File.join(out, 'maps.zip')) && result[:zip] == File.join(out, 'maps.zip')
  if system('which unzip > /dev/null 2>&1')
    check 'zip: unzip -t báo hợp lệ', system('unzip', '-tq', File.join(out, 'maps.zip'), out: File::NULL)
    listing = `unzip -Z1 #{File.join(out, 'maps.zip')}`.split("\n").sort
    check 'zip: tên bên trong có tiền tố maps/', listing.include?('maps/rough.png') && listing.all? { |n| n.start_with?('maps/') }
    Dir.mktmpdir { |x| system('unzip', '-q', File.join(out, 'maps.zip'), '-d', x); check 'zip: giải nén đúng nội dung', File.binread(File.join(x, 'maps', 'height_map.jpg')) == 'EMBEDDED-HEIGHT' }
  else
    puts 'BỎ QUA kiểm tra zip bằng unzip (máy không có unzip)'
  end

  out2 = File.join(root, 'out2'); Dir.mkdir(out2)
  VGD::Pack::Collector.run(VGD::Pack::Collector.plan(model), out2, on_conflict: :rename)
  check 'run :rename: giữ cả hai file wood', File.binread(File.join(out2, 'maps', 'wood.jpg')) == 'WOOD-A' && File.binread(File.join(out2, 'maps', 'wood_2.jpg')) == 'WOOD-B'
  VGD::Pack::Collector.run(VGD::Pack::Collector.plan(model), out2, on_conflict: :overwrite)
  check 'chạy lại vào cùng thư mục: không lỗi', File.exist?(File.join(out2, 'maps', 'wood.jpg'))
  # Đổi đường dẫn Enscape + zip kèm .skp
  out3 = File.join(root, 'out3'); Dir.mkdir(out3)
  m4 = FakeMaterial.new('Dùng chung', dicts: { 'Enscape.Material' => { 'MaterialData' => enscape_xml('RoughnessTexture' => 'rough.png') } })
  rmodel = FakeModel.new(skp, [m1, m4])
  rplan = VGD::Pack::Collector.plan(rmodel)
  rres = VGD::Pack::Collector.run(rplan, out3, zip: true, relink: rmodel)
  after = m1.attribute_dictionary('Enscape.Material')['MaterialData']
  check 'relink: đổi đường dẫn tồn tại về maps/<tên>', after.include?('<Filepath>maps/rough.png</Filepath>') && after.include?('<Filepath>maps/mask.png</Filepath>')
  check 'relink: giữ nguyên đường dẫn thiếu và phần XML khác', after.include?('C:\\missing\\bump.jpg') && after.include?('<BumpMapType>Normal</BumpMapType>')
  check 'relink: vật liệu dùng chung file cũng được đổi', m4.attribute_dictionary('Enscape.Material')['MaterialData'].include?('maps/rough.png') && rres[:relinked] == 3
  check 'relink: gói trong một bước hoàn tác', rmodel.ops == [:start, :commit]
  if system('which unzip > /dev/null 2>&1')
    Dir.mktmpdir do |x|
      system('unzip', '-q', File.join(out3, 'maps.zip'), '-d', x)
      check 'zip: có file .skp đã đổi đường dẫn cạnh thư mục maps', File.read(File.join(x, 'room.skp')).include?('maps/rough.png') && File.file?(File.join(x, 'maps', 'rough.png'))
    end
  end
  check 'relink: bảng rỗng không đổi gì', VGD::Pack::Adapters::EnscapeFiles.relink(m1, {}) == 0
  x_material = FakeMaterial.new('Ký tự', dicts: { 'Enscape.Material' => { 'MaterialData' => enscape_xml('MaskTexture' => 'D:\\a&amp;b\\m.png') } })
  check 'relink: đường dẫn có &amp; so khớp đúng', VGD::Pack::Adapters::EnscapeFiles.relink(x_material, 'D:\\a&b\\m.png' => 'maps/m.png') == 1 && x_material.attribute_dictionary('Enscape.Material')['MaterialData'].include?('<Filepath>maps/m.png</Filepath>')
  # Tìm và nối lại map thiếu (máy nhận)
  recv = File.join(root, 'recv'); Dir.mkdir(recv); FileUtils.mkdir_p(File.join(recv, 'maps', 'sub'))
  File.binwrite(File.join(recv, 'maps', 'ROUGH.png'), 'R'); File.binwrite(File.join(recv, 'maps', 'sub', 'mask.png'), 'M')
  m5 = FakeMaterial.new('Máy khác', dicts: { 'Enscape.Material' => { 'MaterialData' => enscape_xml('RoughnessTexture' => 'maps/rough.png', 'MaskTexture' => 'D:\\old\\mask.png', 'BumpTexture' => 'D:\\old\\none.png') } })
  rmodel2 = FakeModel.new(File.join(recv, 'x.skp'), [m5])
  dry = VGD::Pack::Collector.resolve(rmodel2, File.join(recv, 'maps'), subfolders: true)
  check 'resolve (xem trước): tìm thấy 2, còn thiếu 1, chưa đổi gì', dry == { found: 2, still_missing: 1 } && rmodel2.ops.empty?
  check 'resolve: không tìm thư mục con khi tắt', VGD::Pack::Collector.resolve(rmodel2, File.join(recv, 'maps'), subfolders: false)[:found] == 1
  done = VGD::Pack::Collector.resolve(rmodel2, File.join(recv, 'maps'), subfolders: true, apply: true)
  xml5 = m5.attribute_dictionary('Enscape.Material')['MaterialData']
  check 'resolve: đổi sang đường dẫn đầy đủ của file tìm thấy (không phân biệt hoa thường)', done[:relinked] == 2 && xml5.include?(File.join(recv, 'maps', 'ROUGH.png')) && xml5.include?(File.join(recv, 'maps', 'sub', 'mask.png')) && xml5.include?('D:\\old\\none.png')
  check 'resolve: một bước hoàn tác', rmodel2.ops == [:start, :commit]
  rep = VGD::Pack::Scanner.new.report(rmodel2)
  check 'scan: có dòng Enscape với trạng thái OK/MISSING', rep['assets'].count { |a| a['source_type'] == 'enscape' } == 3 && rep['summary']['MISSING'] == 1 && rep['summary']['OK'] == 2
  # Giai đoạn 1: trùng tên theo từng file, giữ file cũ, bỏ qua, tiến độ, nhật ký, copy .skp, gom theo vật liệu chọn
  seen = []
  out4 = File.join(root, 'out4'); FileUtils.mkdir_p(File.join(out4, 'maps'))
  File.binwrite(File.join(out4, 'maps', 'wood.jpg'), 'OLD-ON-DISK')
  p4 = VGD::Pack::Collector.plan(model)
  check 'existing_conflicts: đếm file đã có trong maps khác nội dung', VGD::Pack::Collector.existing_conflicts(p4, out4) == 2
  steps = []
  r4 = VGD::Pack::Collector.run(p4, out4, on_conflict: ->(i) { seen << i[:name]; seen.size == 1 ? :keep : :skip }, progress: ->(d, t, n) { steps << [d, t] })
  check 'resolver: được hỏi cho từng file trùng (có tên)', seen == ['wood.jpg', 'wood.jpg']
  check 'resolver :keep giữ file cũ trên đĩa', File.binread(File.join(out4, 'maps', 'wood.jpg')) == 'OLD-ON-DISK'
  check 'tiến độ gọi cho từng mục', steps.last == [steps.size, steps.size] && steps.size == p4[:items].size
  check 'nhật ký: có file log và các mục chính', File.file?(r4[:log_file]) && r4[:log].any? { |l| l.start_with?('BỎ QUA') } && r4[:log].any? { |l| l.start_with?('THIẾU') } && r4[:log].last.start_with?('Xong')
  out5 = File.join(root, 'out5'); Dir.mkdir(out5)
  skpmodel = FakeModel.new(File.join(root, 'x', 'room.skp'), [m1, m2])
  r5 = VGD::Pack::Collector.run(VGD::Pack::Collector.plan(skpmodel), out5, copy_skp: true, model: skpmodel)
  check 'copy_skp: có bản sao .skp trong thư mục đích', File.file?(File.join(out5, 'room.skp')) && r5[:skp] == File.join(out5, 'room.skp')
  same = FakeModel.new(File.join(out5, 'room.skp'), [m2])
  File.write(File.join(out5, 'room.skp'), 'ĐANG MỞ')
  r6 = VGD::Pack::Collector.run(VGD::Pack::Collector.plan(same), out5, copy_skp: true, model: same)
  check 'copy_skp: không đè lên chính file đang mở', File.read(File.join(out5, 'room.skp'), encoding: 'UTF-8') == 'ĐANG MỞ' && r6[:skp].nil? && r6[:log].any? { |l| l.include?('trùng đúng file đang mở') }
  Ent = Struct.new(:material, :back_material, :entities, :definition)
  Defn = Struct.new(:entities)
  inner = Ent.new(m2, nil, nil, nil)
  group = Ent.new(nil, nil, [inner], nil)
  comp = Ent.new(m3, nil, nil, Defn.new([Ent.new(m1, nil, nil, nil)]))
  found = VGD::Pack::Collector.materials_of([group, comp])
  check 'materials_of: đi vào group và component, không trùng lặp', found.map(&:name).sort == %w[Gỗ Nhúng Sàn].sort
  sel_plan = VGD::Pack::Collector.plan(model, only: [m2])
  check 'plan(only:): chỉ gom vật liệu được chọn', sel_plan[:items].map { |i| i[:material] } == ['Sàn']
  VGD::Pack::Collector.discard(sel_plan)
  # Giai đoạn 2: sửa hàng loạt + CSV
  mk = ->(n) { FakeMaterial.new(n, dicts: { 'Enscape.Material' => { 'MaterialData' => enscape_xml('RoughnessTexture' => File.join(a, 'rough.png'), 'BumpTexture' => 'D:\\\\gone\\\\b.jpg') } }) }
  bm = mk.call('BM'); bmodel = FakeModel.new(skp, [bm])
  check 'bulk xóa file thiếu: xem trước đếm 1, chưa đổi', VGD::Pack::Collector.bulk_paths(bmodel, :delete_missing)[:count] == 1 && bm.attribute_dictionary('Enscape.Material')['MaterialData'].include?('gone')
  VGD::Pack::Collector.bulk_paths(bmodel, :delete_missing, apply: true)
  x = bm.attribute_dictionary('Enscape.Material')['MaterialData']
  check 'bulk xóa file thiếu: chỉ xóa đường dẫn thiếu', x.include?('<BumpTexture><Filepath></Filepath>') && x.include?(File.join(a, 'rough.png')) && bmodel.ops == [:start, :commit]
  VGD::Pack::Collector.bulk_paths(bmodel, :strip, apply: true)
  check 'bulk strip: chỉ còn tên file', bm.attribute_dictionary('Enscape.Material')['MaterialData'].include?('<RoughnessTexture><Filepath>rough.png</Filepath>')
  r = VGD::Pack::Collector.bulk_paths(bmodel, :set_path, folder: '/new/dir', apply: true)
  check 'bulk set_path: đặt về thư mục', r[:count] == 1 && bm.attribute_dictionary('Enscape.Material')['MaterialData'].include?('<Filepath>/new/dir/rough.png</Filepath>')
  check 'bulk: chế độ lạ báo lỗi', (VGD::Pack::Collector.bulk_paths(bmodel, :xoa) rescue :loi) == :loi
  csv = VGD::Pack::Scanner.to_csv('assets' => [{ 'material_name' => 'A"B', 'channel' => 'diffuse', 'source_type' => 'sketchup', 'status' => 'OK', 'filename' => 'a.jpg', 'filesize' => 5, 'current_path' => 'C:/a,b.jpg' }])
  check 'CSV: BOM, tiêu đề, dấu ngoặc kép được thoát', csv.start_with?("\uFEFF\"material_name\"") && csv.include?('"A""B"') && csv.include?('"C:/a,b.jpg"')
  empty = VGD::Pack::Collector.plan(FakeModel.new('', []))
  check 'model không texture: plan rỗng', empty[:items].empty? && empty[:conflicts].empty?
  VGD::Pack::Collector.discard(empty)
end
puts $fail.empty? ? "TẤT CẢ ĐẠT (#{$pass})" : "CÓ #{$fail.size} LỖI: #{$fail.inspect}"
exit($fail.empty? ? 0 : 1)
