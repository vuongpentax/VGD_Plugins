# encoding: UTF-8
# SketchUp giả có khung chat riêng thật và chỗ nhận việc từ bong bóng chung thật (desk.rb), chạy bằng tiến trình riêng, cho test_chung.py.
#   ruby sketchup_gia.rb <đường dẫn .skp> [moi]     moi: nhận mọi chương trình gọi vào, khi bong bóng chạy từ mã nguồn
# Nhận từng dòng JSON ở stdin, trả lời từng dòng ở stdout: ["goi", việc của trang, tham số...], ["tin", từ số thứ mấy], ["mon"] tên các món trong model, ["them", tên] người dùng tự vẽ, ["tat"]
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

    class << self
      attr_accessor :current_chat

      def chat
        current_chat
      end
    end
  end
end

C = VGD::AiChat
$stdin.set_encoding('UTF-8')
$stdout.set_encoding('UTF-8')
$stdout.sync = true
C::Peer.define_singleton_method(:panel?) { |*| true } if ARGV[1] == 'moi'
Sketchup.active_model = model = Sketchup::Model.new(ARGV.fetch(0).dup.force_encoding('UTF-8'))
# Khung nhìn từ trên xuống, 100 x 50 inch; dưới đó có một món nằm từ 0 tới 40 inch
module Geom
  Vector3d = Struct.new(:x, :y, :z) unless const_defined?(:Vector3d)
end
view = Object.new
view.define_singleton_method(:vpwidth) { 1000 }
view.define_singleton_method(:vpheight) { 500 }
view.define_singleton_method(:camera) { Struct.new(:perspective?).new(false) }
view.define_singleton_method(:pickray) { |x, y| [Geom::Point3d.new(x / 10.0, 50 - y / 10.0, 300.0), Geom::Vector3d.new(0.0, 0.0, -1.0)] }
view.define_singleton_method(:write_image) { |options| File.binwrite(options[:filename], "\xFF\xD8anh".b) }
model.define_singleton_method(:active_view) { view }
model.define_singleton_method(:bounds) { Struct.new(:diagonal) { def empty?; false; end }.new(100.0) }
model.define_singleton_method(:raytest) do |ray, _hidden|
  spot = ray[0].to_a
  [Geom::Point3d.new(spot[0], spot[1], 0.0), [Struct.new(:name, :typename, :persistent_id).new('Tủ dưới', 'Group', 5)]] if spot[0] < 40
end
C.current_chat = chat = C::Chat.new
chat.show
dialog = chat.instance_variable_get(:@dialog)
model.listener = lambda do |what|
  C::Desk.current.model_changed(what, model)
  chat.model_changed(what, model)
end
C::Desk.current.start
orders = Queue.new
Thread.new do
  $stdin.each_line { |line| orders << JSON.parse(line) }
  orders << ['tat']
end
puts JSON.generate(Process.pid)
loop do
  UI.instance_variable_get(:@timers).to_h.each_value(&:call)
  sleep 0.01
  next if orders.empty?

  order, *args = orders.pop
  answer = case order
           when 'goi' then dialog.callbacks.fetch(args.shift).call(nil, *args) && true
           when 'tin' then dialog.events[args[0]..-1]
           when 'mon' then model.entities.map(&:name)
           when 'them' then model.add(args[0]) && true
           when 'tat' then chat.shutdown || true
           end
  puts JSON.generate(answer)
  break if order == 'tat'
end
C::Desk.current.shutdown
