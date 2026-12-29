# encoding: UTF-8
# SketchUp giả có chỗ nhận việc từ bong bóng chung thật (desk.rb) và đường nối thật cho Claude bên ngoài (outside.rb), chạy bằng tiến trình riêng, cho test_chung.py.
#   ruby sketchup_gia.rb <đường dẫn .skp> [moi]     moi: nhận mọi chương trình gọi vào, khi bong bóng chạy từ mã nguồn
# Nhận từng dòng JSON ở stdin, trả lời từng dòng ở stdout: ["mon"] tên các món trong model, ["them", tên] người dùng tự vẽ, ["mo", đường dẫn] mở file khác,
# ["luu", đường dẫn] lưu với tên đó, ["cong_cu"] đang bật công cụ Comment không, ["cham", tên món] bấm vào món để đặt comment, ["bam", số thứ tự] bấm vào comment, ["comment"] các comment, ["tat"]
require 'json'
PLUGIN = File.expand_path('../../../plugins/VGD_AI_Chat', __dir__)
require File.join(PLUGIN, 'dev', 'fake_sketchup.rb')

class Numeric
  def to_mm
    self * 25.4
  end
end

module VGD
  module AiChat
    # Bộ giả thay chương trình của hãng bằng kịch bản; ở đây chạy chương trình thật (claude_gia.py)
    remove_const(:WinProcess)
    if Gem.win_platform?
      load File.join(PLUGIN, 'runtime', 'vgd_ai_chat', 'win_process.rb')
    else
      load File.join(__dir__, 'win_process_linux.rb')
    end
  end
end

C = VGD::AiChat
$stdin.set_encoding('UTF-8')
$stdout.set_encoding('UTF-8')
$stdout.sync = true
C::Peer.define_singleton_method(:panel?) { |*| true } if ARGV[1] == 'moi'
# Khung nhìn từ trên xuống, 100 x 50 inch; dưới đó có một món nằm từ 0 tới 40 inch
module Geom
  Vector3d = Struct.new(:x, :y, :z) unless const_defined?(:Vector3d)
end
view = Object.new
view.define_singleton_method(:invalidate) { nil }
view.define_singleton_method(:vpwidth) { 1000 }
view.define_singleton_method(:vpheight) { 500 }
view.define_singleton_method(:camera) { Struct.new(:perspective?).new(false) }
view.define_singleton_method(:pickray) { |x, y| [Geom::Point3d.new(x / 10.0, 50 - y / 10.0, 300.0), Geom::Vector3d.new(0.0, 0.0, -1.0)] }
view.define_singleton_method(:write_image) { |options| File.binwrite(options[:filename], "\xFF\xD8anh".b) }
desk = C::Desk.current
outside = C::Outside.current
Sketchup::InputPoint = Class.new
tool = nil
opened = lambda do |path|
  model = Sketchup::Model.new(path.dup.force_encoding('UTF-8'))
  model.define_singleton_method(:active_view) { view }
  model.define_singleton_method(:select_tool) { |one| tool = one }
  model.define_singleton_method(:bounds) { Struct.new(:diagonal) { def empty?; false; end }.new(100.0) }
  model.define_singleton_method(:raytest) do |ray, _hidden|
    spot = ray[0].to_a
    [Geom::Point3d.new(spot[0], spot[1], 0.0), [Struct.new(:name, :typename, :persistent_id).new('Tủ dưới', 'Group', 5)]] if spot[0] < 40
  end
  model.listener = lambda do |what|
    C::Pins.refresh
    [outside, desk].each { |door| door.model_changed(what, model) }
  end
  Sketchup.active_model = model
end
opened.call(ARGV.fetch(0))
pins = desk.instance_variable_get(:@pins)
# Bong bóng trong test đang chạy sẵn, nó tự thấy câu hỏi
C::Desk.define_singleton_method(:need_bubble) { nil }
[outside, desk].each(&:start)
orders = Queue.new
Thread.new do
  $stdin.each_line { |line| orders << JSON.parse(line) }
  orders << ['tat']
end
puts JSON.generate(Process.pid)
loop do
  UI.instance_variable_get(:@timers).to_h.values.each(&:call)
  sleep 0.01
  next if orders.empty?

  order, *args = orders.pop
  answer = case order
           when 'mon' then Sketchup.active_model.entities.map(&:name)
           when 'them' then Sketchup.active_model.add(args[0]) && true
           when 'mo'
             opened.call(args[0])
             [outside, desk].each { |door| door.model_opened(Sketchup.active_model) } && true
           when 'luu'
             Sketchup.active_model.instance_variable_set(:@path, args[0])
             desk.model_saved(Sketchup.active_model) && true
           when 'cong_cu' then tool.is_a?(C::PinTool)
           when 'cham' then pins.placed({ 'path' => '', 'names' => [args[0]], 'world' => [0.0, 0.0, 0.0], 'local' => [0.0, 0.0, 0.0], 'camera' => nil }, Sketchup.active_model) || true
           when 'bam' then pins.clicked(C::Pins.current.all[args[0]]) || true
           when 'comment' then C::Pins.current.all.map { |pin| [pin['text'], !pin['done'].nil?] }
           when 'tat' then true
           end
  puts JSON.generate(answer)
  break if order == 'tat'
end
[outside, desk].each(&:shutdown)
