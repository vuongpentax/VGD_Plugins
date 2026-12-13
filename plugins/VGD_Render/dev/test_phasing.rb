# encoding: UTF-8
# Kiểm tra lưu và đọc segment (phasing.rb) bằng đối tượng giả lập SketchUp. Chạy từ plugins/VGD_Render: ruby dev/test_phasing.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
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

# Đổi tên Diagram thành VGD Render (0.20.0-beta.2): chủ dự án chọn đổi hẳn tên mục lưu trong model (không đọc dữ liệu Diagram cũ).
check('tên mục lưu trong model là VGD_RenderPhasing, VGD_Render') do
  expect VGD::Render::Phasing::DICT == 'VGD_RenderPhasing'
  expect File.read(File.expand_path('../runtime/vgd_render/core/model_io.rb', __dir__)).include?("DICT = 'VGD_Render'.freeze")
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
  data = VGD::Render::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  expect(data['segments'][0]['members'] == [{ 'pids' => [9001, 9002] }, { 'pids' => [9003] }], data['segments'][0]['members'].inspect)
  expect(data['missing'] == 1, "missing = #{data['missing']}")
  expect(data['format'] == 1, 'format sai')
end

check('mã hóa: thành viên "g..." ngoài phạm vi được giữ nguyên các bản (không mất dữ liệu)') do
  segments = [{ 'id' => 'a', 'members' => ['g9003-9004'] }]
  data = VGD::Render::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  expect(data['segments'][0]['members'] == [{ 'pids' => [9003, 9004] }], data['segments'][0]['members'].inspect)
  expect(data['missing'] == 0, 'không được đếm là thiếu')
end

check('giải mã: pid trong phạm vi thành khóa nhóm; pid ngoài phạm vi thành "g..."; pid đã mất bị bỏ và đếm') do
  data = { 'format' => 1, 'segments' => [{ 'id' => 'a', 'members' => [{ 'pids' => [9001, 7777] }, { 'pids' => [9003] }] }] }
  result = VGD::Render::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(result['segments'][0]['members'] == [1, 'g9003'], result['segments'][0]['members'].inspect)
  expect(result['missing'] == 1, "missing = #{result['missing']}")
end

check('giải mã: nhóm mà mọi bản đã mất thì bỏ hẳn thành viên') do
  data = { 'format' => 1, 'segments' => [{ 'id' => 'a', 'members' => [{ 'pids' => [7777] }] }] }
  result = VGD::Render::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(result['segments'][0]['members'] == [], result['segments'][0]['members'].inspect)
  expect(result['missing'] == 1)
end

check('mẫu chuyển động và các trường khác của segment đi qua mã hóa, giải mã không đổi') do
  segments = [{ 'id' => 'a', 'name' => 'A', 'template' => 'drop', 'easing' => 'linear', 'visibility' => { 'beforeStart' => false, 'afterEnd' => true }, 'members' => [1] }]
  back = VGD::Render::Phasing.decode(VGD::Render::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA), RESOLVE_LAMBDA)
  row = back['segments'][0]
  expect(row['template'] == 'drop' && row['easing'] == 'linear' && row['visibility'] == { 'beforeStart' => false, 'afterEnd' => true }, row.inspect)
end

check('mã hóa rồi giải mã: nhóm trong phạm vi quay lại đúng khóa; nhóm ngoài phạm vi giữ nguyên') do
  segments = [{ 'id' => 'a', 'members' => [1, 'g9003'] }]
  data = VGD::Render::Phasing.encode(segments, PIDS_OF_KEY_LAMBDA)
  back = VGD::Render::Phasing.decode(data, RESOLVE_LAMBDA)
  expect(back['segments'][0]['members'] == [1, 'g9003'], back['segments'][0]['members'].inspect)
end

check('giải mã: chưa có dữ liệu (nil) trả về danh sách rỗng, không lỗi') do
  result = VGD::Render::Phasing.decode(nil, RESOLVE_LAMBDA)
  expect(result == { 'segments' => [], 'missing' => 0 }, result.inspect)
end

check('giải mã: định dạng khác phiên bản thì báo lỗi rõ, không im lặng') do
  begin
    VGD::Render::Phasing.decode({ 'format' => 99, 'segments' => [] }, RESOLVE_LAMBDA)
    raise 'không báo lỗi'
  rescue ArgumentError => error
    expect(error.message.include?('không đọc được'), error.message)
  end
end

check('giải mã: danh sách segment không phải mảng thì báo lỗi') do
  begin
    VGD::Render::Phasing.decode({ 'format' => 1, 'segments' => 'hỏng' }, RESOLVE_LAMBDA)
    raise 'không báo lỗi'
  rescue ArgumentError
    nil
  end
end

check('ghi rồi đọc lại: dữ liệu giống hệt (khứ hồi JSON)') do
  model = FakeModel.new
  data = VGD::Render::Phasing.encode(
    [{ 'id' => 'seg-1', 'name' => 'Đáy', 'start' => 0.5, 'duration' => 3.0, 'members' => [1, 2],
       'sort' => 'x', 'reverse' => true, 'interval' => 0.25, 'easing' => 'linear', 'lane' => 1,
       'visibility' => { 'beforeStart' => false, 'afterEnd' => true } }],
    PIDS_OF_KEY_LAMBDA
  )
  VGD::Render::Phasing.write(model, data)
  back = VGD::Render::Phasing.read(model)
  expect(back == data, "khác: #{back.inspect}")
  expect(model.ops == [[:start, 'VGD Render: chuyển động'], [:commit]], model.ops.inspect)
end

check('đọc khi chưa có dữ liệu: trả về nil') do
  expect(VGD::Render::Phasing.read(FakeModel.new).nil?)
end

check('đọc chuỗi hỏng: báo lỗi rõ, không làm sập') do
  model = FakeModel.new
  model.set_attribute(VGD::Render::Phasing::DICT, VGD::Render::Phasing::KEY, '{hỏng')
  begin
    VGD::Render::Phasing.read(model)
    raise 'không báo lỗi'
  rescue ArgumentError => error
    expect(error.message.include?('bị hỏng'), error.message)
  end
end

check('ghi lỗi: hủy thao tác (abort), model không đổi') do
  model = FakeModel.new
  model.fail_next_write!
  begin
    VGD::Render::Phasing.write(model, { 'format' => 1, 'segments' => [] })
    raise 'không ném lỗi'
  rescue RuntimeError => error
    expect(error.message == 'lỗi giả lập khi ghi', error.message)
  end
  expect(model.ops.last == [:abort], model.ops.inspect)
  expect(model.get_attribute(VGD::Render::Phasing::DICT, VGD::Render::Phasing::KEY).nil?, 'model đã đổi')
end

check('hiệu ứng phụ: rotate và bounce được lưu và đọc lại nguyên vẹn') do
  rows = [{ 'id' => 'a', 'members' => [1], 'rotate' => true, 'bounce' => false }]
  data = VGD::Render::Phasing.encode(rows, ->(_key) { [101] })
  back = VGD::Render::Phasing.decode(JSON.parse(JSON.generate(data)), ->(pid) { [pid, 1] })['segments'].first
  expect(back['rotate'] == true && back['bounce'] == false, back.inspect)
end

check('số bước (step) của segment được lưu và đọc lại nguyên vẹn') do
  rows = [{ 'id' => 'a', 'members' => [1], 'step' => 3 }, { 'id' => 'b', 'members' => [1], 'step' => nil }]
  data = VGD::Render::Phasing.encode(rows, ->(_key) { [101] })
  back = VGD::Render::Phasing.decode(JSON.parse(JSON.generate(data)), ->(pid) { [pid, 1] })['segments']
  expect(back[0]['step'] == 3 && back[1]['step'].nil?, back.inspect)
end

# ---- Scene (góc nhìn + nhóm đang ẩn), lưu riêng khỏi segment ----
check('scene: nhóm ẩn lưu bằng persistent_id, đọc lại thành khóa nhóm; trường khác giữ nguyên') do
  scenes = [{ 'id' => 'sc1', 'name' => 'Mặt trước', 'theta' => 0.8, 'phi' => 1.1, 'dist' => 5000, 'target' => [1, 2, 3], 'hidden' => [7, 'g50-51'], 'thumb' => 'data:image/jpeg;base64,AA' }]
  data = VGD::Render::Phasing.encode_scenes(scenes, ->(key) { key == 7 ? [700, 701] : [] })
  expect(data['scenes'][0]['hidden'] == [{ 'pids' => [700, 701] }, { 'pids' => [50, 51] }], data.inspect)
  expect(!data['scenes'][0].key?('members'), 'không để lộ trường members')
  back = VGD::Render::Phasing.decode_scenes(JSON.parse(JSON.generate(data)), ->(pid) { pid == 700 ? [pid, 7] : (pid == 50 || pid == 51 ? [pid, nil] : nil) })
  row = back['scenes'][0]
  expect(row['name'] == 'Mặt trước' && row['target'] == [1, 2, 3] && row['thumb'] == 'data:image/jpeg;base64,AA', row.inspect)
  expect(row['hidden'] == [7, 'g50-51'], row['hidden'].inspect)
end

check('scene: nhóm ẩn không còn trong model bị bỏ và đếm; dữ liệu khác định dạng báo lỗi rõ') do
  scenes = [{ 'id' => 'sc1', 'name' => 'a', 'hidden' => [9] }]
  data = VGD::Render::Phasing.encode_scenes(scenes, ->(_key) { [] })
  expect(data['missing'] == 1 && data['scenes'][0]['hidden'] == [], data.inspect)
  expect(VGD::Render::Phasing.decode_scenes(nil, ->(_p) { nil })['scenes'] == [])
  begin
    VGD::Render::Phasing.decode_scenes({ 'format' => 99, 'scenes' => [] }, ->(_p) { nil })
    expect(false, 'phải báo lỗi')
  rescue ArgumentError => error
    expect(error.message.include?('Scene'), error.message)
  end
end

check('scene: ghi và đọc trong một thao tác, KHÔNG đụng segment đã lưu (hai khóa riêng)') do
  model = FakeModel.new
  VGD::Render::Phasing.write(model, { 'format' => 1, 'segments' => [{ 'id' => 'a' }], 'missing' => 0 })
  before = model.get_attribute(VGD::Render::Phasing::DICT, VGD::Render::Phasing::KEY)
  VGD::Render::Phasing.write_scenes(model, { 'format' => 1, 'scenes' => [{ 'id' => 'sc1' }], 'missing' => 0 })
  expect(model.get_attribute(VGD::Render::Phasing::DICT, VGD::Render::Phasing::KEY) == before, 'segment bị đổi')
  expect(VGD::Render::Phasing.read_scenes(model)['scenes'] == [{ 'id' => 'sc1' }])
  expect(VGD::Render::Phasing.read_scenes(FakeModel.new).nil?)
  expect(model.ops.last == [:commit], model.ops.inspect)
end

check('scene: ghi lỗi thì hủy thao tác, model giữ nguyên') do
  model = FakeModel.new
  model.fail_next_write!
  begin
    VGD::Render::Phasing.write_scenes(model, { 'format' => 1, 'scenes' => [] })
    expect(false, 'phải báo lỗi')
  rescue StandardError => error
    expect(error.message == 'lỗi giả lập khi ghi', error.message)
  end
  expect(model.ops.last == [:abort], model.ops.inspect)
end

# ---- Shot (scene đặt lên timeline), lưu cùng khóa với Scene ----
check('shot: ghi cùng scene, đọc lại đủ; dòng sai (không phải hash, thiếu scene, số lạ) bị bỏ, trường lạ không lọt vào model') do
  shots = [{ 'id' => 'sh1', 'scene' => 'sc1', 'start' => 0, 'duration' => 4, 'move' => 2, 'junk' => 'x' },
           'rác', { 'id' => 'sh2', 'scene' => '', 'start' => 1, 'duration' => 1, 'move' => 0 },
           { 'id' => 'sh3', 'scene' => 'sc1', 'start' => 'x', 'duration' => 3, 'move' => 1 },
           { 'id' => 'sh4', 'scene' => 'sc1', 'start' => 4.5, 'duration' => 3, 'move' => 1 }]
  data = VGD::Render::Phasing.encode_scenes([{ 'id' => 'sc1', 'name' => 'a', 'hidden' => [] }], ->(_key) { [] }, shots)
  expect(data['shots'].map { |s| s['id'] } == %w[sh1 sh4], data['shots'].inspect)
  expect(!data['shots'][0].key?('junk'), 'không lưu trường lạ')
  back = VGD::Render::Phasing.decode_scenes(JSON.parse(JSON.generate(data)), ->(_p) { nil })
  expect(back['shots'] == data['shots'], back['shots'].inspect)
end

check('shot: dữ liệu cũ không có shots đọc ra rỗng; shots không phải mảng báo lỗi Scene') do
  old = { 'format' => 1, 'scenes' => [] }
  expect(VGD::Render::Phasing.decode_scenes(old, ->(_p) { nil })['shots'] == [])
  expect(VGD::Render::Phasing.encode_scenes([], ->(_k) { [] })['shots'] == [], 'không truyền shots thì rỗng')
  begin
    VGD::Render::Phasing.decode_scenes({ 'format' => 1, 'scenes' => [], 'shots' => 5 }, ->(_p) { nil })
    expect(false, 'phải báo lỗi')
  rescue ArgumentError => error
    expect(error.message.include?('Scene'), error.message)
  end
end

check('shot: easing camera lưu và đọc lại; thiếu hoặc lạ thì về ease_in_out') do
  shots = [{ 'id' => 'sh1', 'scene' => 'sc1', 'start' => 0, 'duration' => 4, 'move' => 2, 'ease' => 'linear' },
           { 'id' => 'sh2', 'scene' => 'sc1', 'start' => 4, 'duration' => 4, 'move' => 2 },
           { 'id' => 'sh3', 'scene' => 'sc1', 'start' => 8, 'duration' => 4, 'move' => 2, 'ease' => 'bay_vu_vu' }]
  data = VGD::Render::Phasing.encode_scenes([{ 'id' => 'sc1', 'name' => 'a', 'hidden' => [] }], ->(_key) { [] }, shots)
  expect(data['shots'].map { |s| s['ease'] } == %w[linear ease_in_out ease_in_out], data['shots'].inspect)
  back = VGD::Render::Phasing.decode_scenes(JSON.parse(JSON.generate(data)), ->(_p) { nil })
  expect(back['shots'].map { |s| s['ease'] } == %w[linear ease_in_out ease_in_out])
end

check('shot: chuyển động camera lưu và đọc lại; thiếu hoặc lạ thì về none') do
  shots = [{ 'id' => 'sh1', 'scene' => 'sc1', 'start' => 0, 'duration' => 4, 'move' => 2, 'motion' => 'orbit_left' },
           { 'id' => 'sh2', 'scene' => 'sc1', 'start' => 4, 'duration' => 4, 'move' => 2 },
           { 'id' => 'sh3', 'scene' => 'sc1', 'start' => 8, 'duration' => 4, 'move' => 2, 'motion' => 'quay_tit' }]
  data = VGD::Render::Phasing.encode_scenes([{ 'id' => 'sc1', 'name' => 'a', 'hidden' => [] }], ->(_key) { [] }, shots)
  expect(data['shots'].map { |s| s['motion'] } == %w[orbit_left none none], data['shots'].inspect)
  back = VGD::Render::Phasing.decode_scenes(JSON.parse(JSON.generate(data)), ->(_p) { nil })
  expect(back['shots'].map { |s| s['motion'] } == %w[orbit_left none none])
end

check('clip: danh sách clip và clip của shot lưu, đọc lại; dữ liệu cũ thiếu clip thì shot về c1, danh sách rỗng') do
  shots = [{ 'id' => 'sh1', 'scene' => 'sc1', 'start' => 0, 'duration' => 4, 'move' => 2, 'clip' => 'c2' },
           { 'id' => 'sh2', 'scene' => 'sc1', 'start' => 4, 'duration' => 4, 'move' => 2 }]
  clips = [{ 'id' => 'c1', 'name' => 'Toàn cảnh' }, { 'id' => 'c2', 'name' => '  ' }, { 'id' => 'c2', 'name' => 'trùng' }, 'rác', { 'name' => 'thiếu id' }]
  data = VGD::Render::Phasing.encode_scenes([{ 'id' => 'sc1', 'name' => 'a', 'hidden' => [] }], ->(_key) { [] }, shots, clips)
  expect(data['shots'].map { |s| s['clip'] } == %w[c2 c1], data['shots'].inspect)
  expect(data['clips'] == [{ 'id' => 'c1', 'name' => 'Toàn cảnh' }, { 'id' => 'c2', 'name' => 'c2' }], data['clips'].inspect)
  back = VGD::Render::Phasing.decode_scenes(JSON.parse(JSON.generate(data)), ->(_p) { nil })
  expect(back['clips'] == data['clips'] && back['shots'].map { |s| s['clip'] } == %w[c2 c1])
  old = { 'format' => 1, 'scenes' => [], 'shots' => [{ 'id' => 'x', 'scene' => 'sc1', 'start' => 0, 'duration' => 1, 'move' => 1 }] }
  read = VGD::Render::Phasing.decode_scenes(old, ->(_p) { nil })
  expect(read['clips'] == [] && read['shots'][0]['clip'] == 'c1', read.inspect)
end

# ---- Phạm vi: chọn món mới thì timeline chỉ có segment của món đó ----
check('partition: segment có thành viên trong phạm vi ở lại, segment chỉ có thành viên ngoài phạm vi bị ẩn') do
  rows = [
    { 'id' => 'a', 'members' => [1, 2] },
    { 'id' => 'b', 'members' => ['g500-501'] },
    { 'id' => 'c', 'members' => ['g600', 3] },
    { 'id' => 'd', 'members' => [] }
  ]
  shown, hidden = VGD::Render::Phasing.partition(rows)
  expect(shown.map { |r| r['id'] } == %w[a c d], shown.inspect)
  expect(hidden.map { |r| r['id'] } == ['b'], hidden.inspect)
end

check('partition: không có segment thì cả hai danh sách rỗng') do
  shown, hidden = VGD::Render::Phasing.partition([])
  expect(shown.empty? && hidden.empty?)
end

check('merge_hidden: ghép lại segment ẩn khi lưu, giữ nguyên thứ tự: segment hiện trước, ẩn sau') do
  hidden = [{ 'id' => 'b', 'members' => ['g500'] }]
  merged = VGD::Render::Phasing.merge_hidden([{ 'id' => 'x', 'members' => [1] }], hidden)
  expect(merged.map { |r| r['id'] } == %w[x b], merged.inspect)
end

check('merge_hidden: id trùng với segment ẩn thì đổi id của segment đang sửa, id lạ giữ nguyên') do
  hidden = [{ 'id' => 'step-1', 'members' => ['g500'] }, { 'id' => 'step-1-2', 'members' => ['g501'] }]
  shown = [{ 'id' => 'step-1', 'members' => [1] }, { 'id' => 'khac', 'members' => [2] }]
  merged = VGD::Render::Phasing.merge_hidden(shown, hidden)
  ids = merged.map { |r| r['id'] }
  expect(ids.uniq.size == ids.size, "id trùng: #{ids.inspect}")
  expect(ids.include?('khac'), ids.inspect)
  expect(merged.find { |r| r['members'] == [1] }['id'] != 'step-1', 'không đổi id trùng')
  expect(shown.first['id'] == 'step-1', 'sửa đè dữ liệu gốc')
end

check('ghi rồi đọc hai món khác nhau: món B không thấy segment của món A, lưu B không làm mất A') do
  model = FakeModel.new
  pid_of = { 1 => 101, 2 => 102, 3 => 103 }                    # key nhóm -> persistent_id
  in_scope = ->(keys) { ->(key) { keys.include?(key) ? [pid_of[key]] : [] } }
  # Món A (nhóm 1, 2) lưu segment 'a'
  data = VGD::Render::Phasing.encode([{ 'id' => 'a', 'members' => [1, 2] }], in_scope.call([1, 2]))
  VGD::Render::Phasing.write(model, data)
  # Mở món B (nhóm 3): đọc thấy segment 'a' nhưng thành viên ngoài phạm vi
  resolve_b = ->(pid) { pid == 103 ? [pid, 3] : [pid, nil] }
  decoded = VGD::Render::Phasing.decode(VGD::Render::Phasing.read(model), resolve_b)
  shown, hidden = VGD::Render::Phasing.partition(decoded['segments'])
  expect(shown.empty? && hidden.size == 1, "shown=#{shown.inspect} hidden=#{hidden.inspect}")
  # Lưu món B: thêm segment mới, segment A vẫn còn trong model
  merged = VGD::Render::Phasing.merge_hidden([{ 'id' => 'b1', 'members' => [3] }], hidden)
  VGD::Render::Phasing.write(model, VGD::Render::Phasing.encode(merged, in_scope.call([3])))
  stored = VGD::Render::Phasing.read(model)['segments']
  expect(stored.map { |r| r['id'] } == %w[b1 a], stored.inspect)
  expect(stored.last['members'] == [{ 'pids' => [101] }, { 'pids' => [102] }], stored.last.inspect)
end

P = VGD::Render::Phasing
check('môi trường: chưa lưu thì đọc ra mặc định (mặt trời 297° / 53°, không đổ bóng, chưa chỉnh vật liệu)') do
  env = P.read_env(FakeModel.new)
  expect(env == P::ENV_DEFAULT.merge('materials' => {}), env.inspect)
end

check('môi trường: giới hạn số, bỏ giá trị sai, vật liệu theo tên, màu chuẩn hóa chữ thường') do
  env = P.clean_env('azimuth' => 400, 'elevation' => 1, 'sun' => 'x', 'ambient' => 1.2, 'shadows' => 'yes',
                    'materials' => { 'Gỗ' => { 'color' => '#AABBCC', 'roughness' => 2, 'metalness' => -1, 'opacity' => 0 },
                                     'Sai' => { 'color' => 'red' }, '' => { 'roughness' => 0.5 }, 'Kính' => 'x' })
  expect(env['azimuth'] == 360 && env['elevation'] == 5 && env['sun'] == 0.7 && env['ambient'] == 1.2 && env['shadows'] == false, env.inspect)
  expect(env['materials'] == { 'Gỗ' => { 'color' => '#aabbcc', 'roughness' => 1.0, 'metalness' => 0.0, 'opacity' => 0.05 } }, env['materials'].inspect)
end

check('môi trường: bóng mềm mặc định bật; bump, phát sáng, ảnh bump được giữ khi đúng, bỏ khi sai') do
  expect(P.clean_env(nil)['softShadows'] == true && P.clean_env('softShadows' => false)['softShadows'] == false)
  env = P.clean_env('materials' => { 'Đá' => { 'bump' => -3, 'bumpSize' => 5, 'bumpType' => 'normal', 'bumpImage' => 'img1',
                                               'emissive' => '#FFCC00', 'emissiveIntensity' => 20 },
                                     'Sai' => { 'bumpType' => 'x', 'bumpImage' => '../a.png', 'emissive' => 'vàng' } })
  expect(env['materials'] == { 'Đá' => { 'emissive' => '#ffcc00', 'bumpImage' => 'img1', 'bumpType' => 'normal', 'bump' => -1.0,
                                         'bumpSize' => 10.0, 'emissiveIntensity' => 10.0 } }, env['materials'].inspect)
end

check('môi trường: ghi trong một thao tác, không đụng segment và scene; JSON hỏng thì dùng mặc định') do
  model = FakeModel.new
  P.write_scenes(model, { 'format' => 1, 'scenes' => [{ 'id' => 'sc1' }], 'missing' => 0 })
  P.write_env(model, 'sun' => 1.5, 'shadows' => true, 'materials' => { 'Gỗ' => { 'roughness' => 0.3 } })
  expect(P.read_scenes(model)['scenes'] == [{ 'id' => 'sc1' }])
  env = P.read_env(model)
  expect(env['sun'] == 1.5 && env['shadows'] == true && env['materials'] == { 'Gỗ' => { 'roughness' => 0.3 } }, env.inspect)
  expect(model.ops.last == [:commit] && model.ops.include?([:start, 'VGD Render: môi trường']), model.ops.inspect)
  model.set_attribute(P::DICT, P::ENV_KEY, '{hỏng')
  expect(P.read_env(model)['sun'] == 0.7)
end

check('môi trường: ảnh bump lưu khóa riêng, chỉ giữ ảnh còn dùng và đúng dạng; lưu không kèm ảnh thì giữ ảnh cũ') do
  model = FakeModel.new
  url = 'data:image/jpeg;base64,QUJD'
  P.write_env(model, { 'materials' => { 'Đá' => { 'bump' => 0.5, 'bumpImage' => 'b1' } } },
              'b1' => url, 'b2' => url, 'b3' => 'javascript:x')
  expect(P.read_env_images(model) == { 'b1' => url }, P.read_env_images(model).inspect)
  P.write_env(model, 'sun' => 1, 'materials' => { 'Đá' => { 'bump' => 0.5, 'bumpImage' => 'b1' } })
  expect(P.read_env_images(model) == { 'b1' => url })
  P.write_env(model, 'materials' => {})
  expect(P.read_env_images(model).empty?)
  model.set_attribute(P::DICT, P::ENV_IMAGES_KEY, '{hỏng')
  expect(P.read_env_images(model) == {})
end

puts "\n#{$passed} đạt, #{$failed} lỗi"
exit(1) if $failed.positive?
puts "TẤT CẢ ĐẠT (#{$passed})"
