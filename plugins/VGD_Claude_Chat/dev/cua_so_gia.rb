# encoding: UTF-8
# Một cửa sổ SketchUp thứ hai, chạy bằng tiến trình riêng, cho test_outside.rb thử việc chọn cửa sổ theo tên file.
#   ruby dev/cua_so_gia.rb <đường dẫn .skp>     nhận từng dòng JSON [lệnh, tham số] ở stdin, trả lời từng dòng ở stdout
# Đường nối và việc chuyển qua lại là thật; SketchUp và hộp thoại là giả.
require 'json'
require 'tmpdir'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
require File.join(__dir__, 'fake_sketchup.rb')

module VGD
  module ClaudeChat
    class << self
      attr_accessor :current_chat

      def chat
        self.current_chat ||= Chat.new.tap do |chat|
          setup = chat.instance_variable_get(:@setup)
          setup.define_singleton_method(:check) {}
          setup.define_singleton_method(:state) { 'ready' }
        end
      end
    end
  end
end

C = VGD::ClaudeChat
$stdin.set_encoding('UTF-8')
$stdout.set_encoding('UTF-8')
$stdout.sync = true
C::WinProcess.prompts = []
C::WinProcess.commands = []
outside = C::Outside.current
open_model = lambda do |path|
  Sketchup.active_model = model = Sketchup::Model.new(path)
  model.listener = ->(what) { outside.model_changed(what, model) }
end
open_model.call(ARGV.fetch(0).dup.force_encoding('UTF-8'))
outside.start
asked = Queue.new
Thread.new do
  $stdin.each_line { |line| asked << JSON.parse(line) }
  asked << ['quit']
end
stopped = false
puts JSON.generate(Process.pid)
loop do
  UI.timer&.call unless stopped
  sleep 0.002
  next if asked.empty?

  order, value = asked.pop
  answer = case order
           when 'names' then Sketchup.active_model.entities.map(&:name)
           when 'open' then open_model.call(value) && true
           when 'where' then outside.where
           when 'asks' then outside.value['asks'].map { |ask| ask['model'] }
           when 'press' then outside.answer(outside.value['asks'].last['id'], value) && true
           when 'freeze' then stopped = value
           when 'recent' then outside.value['recent'].size
           when 'undo_ready' then outside.value['undo']
           when 'quit' then outside.shutdown
           end
  puts JSON.generate(answer)
  break if order == 'quit'
end
