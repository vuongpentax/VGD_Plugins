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
