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

PIDS = { 1 => 9001, 2 => 9002, 3 => 9003 }.freeze
PID_OF = ->(id) { PIDS[id] }
ENTITY_OF = ->(pid) { PIDS.key(pid) }

check('mã hóa: entityID đổi thành persistent_id, đếm đúng cấu kiện không có pid') do
  segments = [{ 'id' => 'a', 'name' => 'A', 'members' => [1, 2, 99] }]
  data = VGD::Diagram::Phasing.encode(segments, PID_OF)
  expect(data['segments'][0]['members'] == [9001, 9002], 'members sai')
  expect(data['missing'] == 1, "missing = #{data['missing']}")
  expect(data['format'] == 1, 'format sai')
end

check('giải mã: persistent_id đổi lại entityID; pid không còn trong model bị bỏ và đếm') do
  data = { 'format' => 1, 'segments' => [{ 'id' => 'a', 'members' => [9001, 7777, 9003] }] }
  result = VGD::Diagram::Phasing.decode(data, ENTITY_OF)
  expect(result['segments'][0]['members'] == [1, 3], result['segments'][0]['members'].inspect)
  expect(result['missing'] == 1, "missing = #{result['missing']}")
end

check('giải mã: chưa có dữ liệu (nil) trả về danh sách rỗng, không lỗi') do
  result = VGD::Diagram::Phasing.decode(nil, ENTITY_OF)
  expect(result == { 'segments' => [], 'missing' => 0 }, result.inspect)
end

check('giải mã: định dạng khác phiên bản thì báo lỗi rõ, không im lặng') do
  begin
    VGD::Diagram::Phasing.decode({ 'format' => 99, 'segments' => [] }, ENTITY_OF)
    raise 'không báo lỗi'
  rescue ArgumentError => error
    expect(error.message.include?('không đọc được'), error.message)
  end
end

check('giải mã: danh sách segment không phải mảng thì báo lỗi') do
  begin
    VGD::Diagram::Phasing.decode({ 'format' => 1, 'segments' => 'hỏng' }, ENTITY_OF)
    raise 'không báo lỗi'
  rescue ArgumentError
    nil
  end
end

check('ghi rồi đọc lại: dữ liệu giống hệt (khứ hồi JSON)') do
  model = FakeModel.new
  data = VGD::Diagram::Phasing.encode(
    [{ 'id' => 'seg-1', 'name' => 'Đáy', 'start' => 0.5, 'duration' => 3.0, 'members' => [1, 2],
       'sort' => 'x', 'reverse' => true, 'interval' => 0.25, 'easing' => 'linear',
       'visibility' => { 'beforeStart' => false, 'afterEnd' => true } }],
    PID_OF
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
