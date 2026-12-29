# encoding: UTF-8
# Phần Ruby cho test_bong_bong.py: đúng mã dock.rb, bubble.rb, win_window.rb, chạy với cửa sổ do bong_bong_cua_so.py mở.
#   ruby dev/bong_bong_dieu_khien.rb <rộng> <cao của vùng vẽ> <số tiến trình của cửa sổ>     stdin: GOI <JSON> từ trang. stdout: tin JSON cho trang
require 'json'
require 'tmpdir'
abort 'Test này chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir
$stdout.sync = true

module Sketchup
  View = Struct.new(:vpwidth, :vpheight)
  Model = Struct.new(:active_view)
  class << self
    attr_accessor :active_model
  end
end

module UI
  TIMERS = {}
  class << self
    def scale_factor
      1.0
    end

    def start_timer(seconds, repeat, &block)
      @count = @count.to_i + 1
      TIMERS[@count] = [Time.now + seconds, repeat && seconds, block]
      @count
    end

    def stop_timer(id)
      TIMERS.delete(id)
    end
  end
end

%w[store win_window bubble dock].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb") }
module VGD
  module AiChat
    module WinWindow
      class << self
        # Trong SketchUp, hộp thoại cùng tiến trình với plugin; ở đây là tiến trình khác
        def ours?(window)
          pid = "\0".b * 4
          call('GetWindowThreadProcessId', [WinWindow::LONG, WinWindow::PTR], WinWindow::INT, window, pid)
          pid.unpack1('L') == ARGV[2].to_i
        end
      end
    end
  end
end

Fiddle::Function.new(Fiddle.dlopen('user32')['SetProcessDPIAware'], [], Fiddle::TYPE_INT).call
Sketchup.active_model = Sketchup::Model.new(Sketchup::View.new(*ARGV.first(2).map(&:to_i)))
dock = nil
tell = -> { puts JSON.generate({ 'type' => 'tray' }.merge(dock.value)) }
dock = VGD::AiChat::Dock.new('VGD AI Chat', on_change: tell, on_fail: ->(why = 'Không áp được') { warn why })
lines = Queue.new
Thread.new do
  while (line = $stdin.gets)
    lines << line.dup.force_encoding('UTF-8')
  end
  lines << nil
end
loop do
  until lines.empty?
    line = lines.pop
    exit unless line
    name, args = JSON.parse(line[/\{.*|\[.*/m])
    case name
    when 'ready'
      puts JSON.generate('type' => 'state', 'tab' => 't', 'app' => 'su', 'file' => 'Bep.skp', 'folder' => 'D:/Bep', 'running' => false, 'log' => [], 'old' => [])
      dock.open
      tell.call
    when 'grab' then dock.grab(args[0])
    when 'stretch' then dock.stretch(args[0], args[1])
    when 'big' then dock.big = args[0] == true
    when 'page_size' then dock.page_size(*args)
    when 'fold' then dock.fold(args[0] == true, args[1])
    when 'bubble_note' then dock.note = args[0] == true
    when 'tray' then dock.side = args[0]
    end
  end
  UI::TIMERS.to_a.each do |id, (at, every, block)|
    next unless UI::TIMERS.key?(id) && at <= Time.now

    every ? UI::TIMERS[id][0] = Time.now + every : UI::TIMERS.delete(id)
    block.call
  end
  sleep 0.003
end
