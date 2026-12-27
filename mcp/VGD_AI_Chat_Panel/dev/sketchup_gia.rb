# encoding: UTF-8
# SketchUp giả có khung chat thật, chạy bằng tiến trình riêng, cho test_ba_ben.py.
#   ruby sketchup_gia.rb <đường dẫn .skp>     nhận từng dòng JSON ở stdin: ["goi", việc của trang, tham số...], ["tin", từ số thứ mấy], ["tat"]; trả lời từng dòng ở stdout
require 'json'
PLUGIN = File.expand_path('../../../plugins/VGD_AI_Chat', __dir__)
require File.join(PLUGIN, 'dev', 'fake_sketchup.rb')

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
Sketchup.active_model = Sketchup::Model.new(ARGV.fetch(0).dup.force_encoding('UTF-8'))
C.current_chat = chat = C::Chat.new
chat.show
dialog = chat.instance_variable_get(:@dialog)
C::Outside.current.start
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
           when 'tat' then chat.shutdown || true
           end
  puts JSON.generate(answer)
  break if order == 'tat'
end
C::Outside.current.shutdown
