# encoding: UTF-8
# Kiểm tra lưu và đọc segment (phasing.rb) bằng đối tượng giả lập SketchUp. Chạy từ plugins/VGD_Diagram: ruby dev/test_phasing.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_diagram', __dir__)
require 'json'
require 'phasing'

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

# Giả lập model: thuộc tính, thao tác (start / commit / abort), tra cứu persistent_id.
class FakeModel
  attr_reader :attributes, :ops
  def initialize
    @attributes = {}
    @ops = []
    @fail_on_set = false
  end

  def get_attribute(dict, key)
    attributes[[dict, key]]
  end

  def set_attribute(dict, key, value)
    raise 'lỗi giả lập khi ghi' if @fail_on_set
    attributes[[dict, key]] = value
  end

  def fail_next_write!
    @fail_on_set = true
  end

  def start_operation(name, _disable)
    ops << [:start, name]
  end

  def commit_operation
    ops << [:commit]
  end

  def abort_operation
    ops << [:abort]
  end
end

# Nhóm 1 gồm hai bản (entityID 11, 12; pid 9001, 9002). Nhóm 2 có một bản (entityID 21; pid 9003).
PIDS_OF_KEY = { 1 => [9001, 9002], 2 => [9003] }.freeze
PIDS_OF_KEY_LAMBDA = ->(key) { PIDS_OF_KEY.fetch(key, []) }
# Bảng tra: pid -> [entityID, khóa nhóm trong phạm vi hiện tại]. Nhóm 2 nằm ngoài phạm vi (khóa nil).
RESOLVE = {
  9001 => [11, 1],
  9002 => [12, 1],
  9003 => [21, nil]
}.freeze
RESOLVE_LAMBDA = ->(pid) { RESOLVE[pid] }

check('mã hóa: khóa nhóm đổi thành danh sách persistent_id; nhóm không còn trong model được đếm') do
  segments = [{ 'id' => 'a', 'name' => 'A', 'members' => [1, 2, 99] }]
  data = VGD::Diagram::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  expect(data['segments'][0]['members'] == [{ 'pids' => [9001, 9002] }, { 'pids' => [9003] }], data['segments'][0]['members'].inspect)
  expect(data['missing'] == 1, "missing = #{data['missing']}")
  expect(data['format'] == 1, 'format sai')
end

check('mã hóa: thành viên "g..." ngoài phạm vi được giữ nguyên các bản (không mất dữ liệu)') do
  segments = [{ 'id' => 'a', 'members' => ['g9003-9004'] }]
  data = VGD::Diagram::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  expect(data['segments'][0]['members'] == [{ 'pids' => [9003, 9004] }], data['segments'][0]['members'].inspect)
  expect(data['missing'] == 0, 'không được đếm là thiếu')
end

check('giải mã: pid trong phạm vi thành khóa nhóm; pid ngoài phạm vi thành "g..."; pid đã mất bị bỏ và đếm') do
  data = { 'format' => 1, 'segments' => [{ 'id' => 'a', 'members' => [{ 'pids' => [9001, 7777] }, { 'pids' => [9003] }] }] }
  result = VGD::Diagram::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(result['segments'][0]['members'] == [1, 'g9003'], result['segments'][0]['members'].inspect)
  expect(result['missing'] == 1, "missing = #{result['missing']}")
end

check('giải mã: nhóm mà mọi bản đã mất thì bỏ hẳn thành viên') do
  data = { 'format' => 1, 'segments' => [{ 'id' => 'a', 'members' => [{ 'pids' => [7777] }] }] }
  result = VGD::Diagram::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(result['segments'][0]['members'] == [], result['segments'][0]['members'].inspect)
  expect(result['missing'] == 1)
end

check('mẫu chuyển động và các trường khác của segment đi qua mã hóa, giải mã không đổi') do
  segments = [{ 'id' => 'a', 'name' => 'A', 'template' => 'drop', 'easing' => 'linear', 'visibility' => { 'beforeStart' => false, 'afterEnd' => true }, 'members' => [1] }]
  back = VGD::Diagram::Phasing.decode(VGD::Diagram::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA), RESOLVE_LAMBDA)
  row = back['segments'][0]
  expect(row['template'] == 'drop' && row['easing'] == 'linear' && row['visibility'] == { 'beforeStart' => false, 'afterEnd' => true }, row.inspect)
end

check('mã hóa rồi giải mã: nhóm trong phạm vi quay lại đúng khóa; nhóm ngoài phạm vi giữ nguyên') do
  segments = [{ 'id' => 'a', 'members' => [1, 'g9003'] }]
  data = VGD::Diagram::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  back = VGD::Diagram::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(back['segments'][0]['members'] == [1, 'g9003'], back['segments'][0]['members'].inspect)
end

check('giải mã: chưa có dữ liệu (nil) trả về danh sách rỗng, không lỗi') do
  result = VGD::Diagram::Phasing.decode(nil, RESOLVE_LAMBDA)
  expect(result == { 'segments' => [], 'missing' => 0 }, result.inspect)
end

check('giải mã: định dạng khác phiên bản thì báo lỗi rõ, không im lặng') do
  begin
    VGD::Diagram::Phasing.decode({ 'format' => 99, 'segments' => [] }, RESOLVE_LAMBDA)
    raise 'không báo lỗi'
  rescue ArgumentError => error
    expect(error.message.include?('không đọc được'), error.message)
  end
end

check('giải mã: danh sách segment không phải mảng thì báo lỗi') do
  begin
    VGD::Diagram::Phasing.decode({ 'format' => 1, 'segments' => 'hỏng' }, RESOLVE_LAMBDA)
    raise 'không báo lỗi'
  rescue ArgumentError
    nil
  end
end

check('ghi rồi đọc lại: dữ liệu giống hệt (khứ hồi JSON)') do
  model = FakeModel.new
  data = VGD::Diagram::Phasing.encode(
    [{ 'id' => 'seg-1', 'name' => 'Đáy', 'start' => 0.5, 'duration' => 3.0, 'members' => [1, 2],
       'sort' => 'x', 'reverse' => true, 'interval' => 0.25, 'easing' => 'linear', 'lane' => 1,
       'visibility' => { 'beforeStart' => false, 'afterEnd' => true } }],
    PIDS_OF_KEY_LAMBDA
  )
  VGD::Diagram::Phasing.write(model, data)
  back = VGD::Diagram::Phasing.read(model)
  expect(back == data, "khác: #{back.inspect}")
  expect(model.ops == [[:start, 'VGD Diagram: chuyển động'], [:commit]], model.ops.inspect)
end

check('đọc khi chưa có dữ liệu: trả về nil') do
  expect(VGD::Diagram::Phasing.read(FakeModel.new).nil?)
end

check('đọc chuỗi hỏng: báo lỗi rõ, không làm sập') do
  model = FakeModel.new
  model.set_attribute(VGD::Diagram::Phasing::DICT, VGD::Diagram::Phasing::KEY, '{hỏng')
  begin
    VGD::Diagram::Phasing.read(model)
    raise 'không báo lỗi'
  rescue ArgumentError => error
    expect(error.message.include?('bị hỏng'), error.message)
  end
end

check('ghi lỗi: hủy thao tác (abort), model không đổi') do
  model = FakeModel.new
  model.fail_next_write!
  begin
    VGD::Diagram::Phasing.write(model, { 'format' => 1, 'segments' => [] })
    raise 'không ném lỗi'
  rescue RuntimeError => error
    expect(error.message == 'lỗi giả lập khi ghi', error.message)
  end
  expect(model.ops.last == [:abort], model.ops.inspect)
  expect(model.get_attribute(VGD::Diagram::Phasing::DICT, VGD::Diagram::Phasing::KEY).nil?, 'model đã đổi')
end

puts "\n#{$passed} đạt, #{$failed} lỗi"
exit(1) if $failed.positive?
puts "TẤT CẢ ĐẠT (#{$passed})"
