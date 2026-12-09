# encoding: UTF-8
# Kiểm tra việc gửi hình học sang hộp thoại (Dialog.send_scene): model nhỏ gửi một lần, model lớn chia nhiều đợt, ghép lại đủ.
# Chạy từ plugins/VGD_Diagram: ruby dev/test_scene_send.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_diagram/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_diagram/ui', __dir__)
require 'json'
require 'dialog'

$failed = 0
$passed = 0
def check(name)
  yield
  $passed += 1
  puts "OK   #{name}"
rescue StandardError => error
  $failed += 1
  puts "FAIL #{name}\n     #{error.class}: #{error.message}"
end

def expect(condition, message = 'điều kiện sai')
  raise message unless condition
end

class FakeDialog
  attr_reader :sent
  def initialize
    @sent = []
  end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end
end

D = VGD::Diagram::Dialog
NAMES = ->(dlg) { dlg.sent.map { |line| line[/\A\w+/] } }

def scene_of(part_count, numbers_per_part, triangles)
  parts = (1..part_count).map { |i| { 'id' => i, 'name' => "P#{i}", 'order' => nil, 'tags' => [], 'positions' => Array.new(numbers_per_part) { |k| (k % 97) * 1.25 } } }
  { 'parts' => parts, 'materials' => [{ 'color' => [1, 2, 3], 'alpha' => 1, 'texture' => nil }], 'triangles' => triangles, 'truncated' => false }
end

check('model nhỏ: gửi một lần bằng onScene như cũ') do
  dlg = FakeDialog.new
  D.instance_variable_set(:@dlg, dlg)
  D.send_scene(scene_of(3, 9, 3))
  expect(NAMES.call(dlg) == ['onScene'], dlg.sent.map { |l| l[0, 30] }.inspect)
end

check('model lớn: chia nhiều đợt, mỗi đợt không vượt giới hạn, theo thứ tự Begin, Chunk, End') do
  dlg = FakeDialog.new
  D.instance_variable_set(:@dlg, dlg)
  scene = scene_of(12, 30_000, 30_000)
  D.send_scene(scene)
  names = NAMES.call(dlg)
  expect(names.first == 'onSceneBegin' && names.last == 'onSceneEnd', names.inspect)
  chunks = dlg.sent.select { |l| l.start_with?('onSceneChunk') }
  expect(chunks.size >= 3, "chỉ #{chunks.size} đợt")
  expect(chunks.all? { |l| l.bytesize <= D::SCENE_CHUNK_BYTES + 400_000 }, 'có đợt quá lớn')
end

check('model lớn: ghép lại đủ mọi mảnh và vật liệu, đúng thứ tự, kèm tổng tam giác và truncated') do
  dlg = FakeDialog.new
  D.instance_variable_set(:@dlg, dlg)
  scene = scene_of(12, 30_000, 123_456)
  scene['truncated'] = true
  D.send_scene(scene)
  parts = []
  materials = []
  end_data = nil
  dlg.sent.each do |line|
    next unless line =~ /\A(\w+)\((.*)\)\z/m
    data = JSON.parse(Regexp.last_match(2))
    parts.concat(data['parts']) if Regexp.last_match(1) == 'onSceneChunk' && data['parts']
    materials.concat(data['materials']) if Regexp.last_match(1) == 'onSceneChunk' && data['materials']
    end_data = data if Regexp.last_match(1) == 'onSceneEnd'
  end
  expect(parts.map { |p| p['id'] } == (1..12).to_a, parts.map { |p| p['id'] }.inspect)
  expect(parts.first['positions'] == scene['parts'].first['positions'], 'dữ liệu mảnh bị đổi')
  expect(materials.size == 1, 'thiếu vật liệu')
  expect(end_data == { 'triangles' => 123_456, 'truncated' => true }, end_data.inspect)
end

check('giới hạn tam giác của Scene đã nâng lên 1.000.000') do
  require 'scene'
  expect(VGD::Diagram::Scene::MAX_TRIANGLES == 1_000_000)
end

puts "\n#{$failed.zero? ? 'TẤT CẢ ĐẠT' : "CÓ #{$failed} LỖI"} (#{$passed})"
exit($failed.zero? ? 0 : 1)
