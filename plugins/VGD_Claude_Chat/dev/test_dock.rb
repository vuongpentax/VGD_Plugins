# encoding: UTF-8
# Kiểm tra khung chat nằm như tray: áp mép, đi theo cửa sổ SketchUp, kéo đổi cỡ, đổi bên, thu gọn, nhiều màn hình, nhiều tab.
#   ruby dev/test_dock.rb           (chạy từ plugins/VGD_Claude_Chat, ngoài SketchUp)
# Phần đầu dùng cửa sổ giả. Trên Windows thì chạy thêm win_window.rb với cửa sổ Windows thật.
require 'json'
require 'tmpdir'
require 'fileutils'
abort 'Test này dùng SketchUp giả, chỉ chạy ngoài SketchUp.' if defined?(Sketchup)
ENV['LOCALAPPDATA'] = Dir.mktmpdir

module Sketchup
  View = Struct.new(:vpwidth, :vpheight)
  Model = Struct.new(:active_view)
  class << self
    attr_accessor :active_model
  end
end

module UI
  class << self
    attr_accessor :timer, :scale_factor

    def start_timer(_seconds, _repeat, &block)
      @timer = block
      1
    end

    def stop_timer(_)
      @timer = nil
    end
  end
  self.scale_factor = 1.0
end

%w[store win_window dock].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_claude_chat', "#{name}.rb") }
REAL = VGD::ClaudeChat::WinWindow

module ClaudeChatDockTest
  C = VGD::ClaudeChat
  PANEL = 7
  MAIN = 1
  VIEW = 2
  @fails = []

  # Các cửa sổ giả. Khung viền của hộp thoại: 8 điểm hai bên và dưới, 31 điểm phía trên, như Windows 11
  module Fake
    class << self
      attr_accessor :boxes, :hidden, :small, :mouse, :clip, :dpi, :moves, :least, :clips, :no_clip, :offscreen, :usable

      def reset
        self.boxes = { MAIN => [0, 0, 1600, 900], VIEW => [50, 120, 1300, 860], PANEL => [500, 200, 920, 920] }
        self.hidden = []
        self.small = false
        self.mouse = false
        self.clip = nil
        self.dpi = 96
        self.moves = 0
        self.least = [320, 400]
        self.no_clip = false
        self.offscreen = false
        self.usable = true
      end

      def usable?
        usable
      end

      def find(title)
        PANEL if title == 'Khung' && boxes[PANEL] && !hidden.include?(PANEL)
      end

      def main_of(_)
        MAIN
      end

      def alive?(window)
        !boxes[window].nil?
      end

      def shown?(window)
        !hidden.include?(window)
      end

      def minimized?(_)
        small
      end

      def rect(window)
        boxes[window]&.dup
      end

      def inside(window)
        l, t, r, b = boxes[window]
        window == PANEL ? [l + 8, t + 31, r - 8, b - 8] : [l, t + 60, r, b]
      end

      def dpi_of
        dpi
      end

      def fits?(box, sizes)
        REAL.fits?(box, sizes)
      end

      def child_sized(_, sizes)
        boxes.keys.find { |w| w != MAIN && w != PANEL && shown?(w) && fits?(boxes[w], sizes) }
      end

      def move(window, left, top, width, height)
        self.moves += 1
        width = [width, (least[0] * dpi / 96.0).round].max
        height = [height, (least[1] * dpi / 96.0).round].max
        boxes[window] = [left, top, left + width, top + height]
        true
      end

      def mouse_down?
        mouse
      end

      def on_screen?(_)
        !offscreen
      end
    end
  end

  def self.check(name, ok, detail = nil)
    puts "#{ok ? 'OK  ' : 'FAIL'} #{name}#{" #{detail.inspect}" unless ok || detail.nil?}"
    @fails << name unless ok
  end

  # Thay lớp hỏi Windows bằng lớp giả
  def self.use_fake
    fake = Fake
    fake.define_singleton_method(:clip) do |window = nil, box = nil|
      next @clip if window.nil?
      next false if no_clip

      @clip = box
      true
    end
    fake.define_singleton_method(:dpi) { |window = nil| window || true ? @dpi : nil }
    C.send(:remove_const, :WinWindow)
    C.const_set(:WinWindow, fake)
  end

  def self.setup(saved = nil)
    Fake.reset
    C::Store.save_setting('tray', saved || {})
    Sketchup.active_model = Sketchup::Model.new(Sketchup::View.new(1250, 740))
    UI.scale_factor = 1.0
    @changes = 0
    @failed = 0
    @dock = C::Dock.new('Khung', on_change: -> { @changes += 1 }, on_fail: -> { @failed += 1 })
    @dock.open
    @dock
  end

  def self.panel
    Fake.boxes[PANEL]
  end

  def self.tick(times = 1)
    times.times { UI.timer&.call }
  end

  def self.look_again
    @dock.instance_variable_set(:@look_at, nil)
    tick
  end

  def self.saved
    C::Store.settings['tray']
  end

  def self.drag(box)
    Fake.mouse = true
    Fake.boxes[PANEL] = box
    tick(2)
    during = panel
    Fake.mouse = false
    tick
    during
  end

  def self.run
    use_fake
    docking
    following
    dragging
    folding
    freeing
    odd_places
    failing
    windows if Gem.win_platform?
    @fails
  ensure
    FileUtils.rm_rf(ENV['LOCALAPPDATA'])
  end

  def self.docking
    setup
    check 'lần đầu mở: áp mép phải vùng vẽ, cao bằng vùng vẽ, không che tray và menu', panel == [900, 120, 1300, 860], panel
    check 'nhớ chỗ cũ của khung để còn trả về', saved['free'] == [500, 200, 920, 920]
    moves = Fake.moves
    tick(20)
    check 'đứng yên thì không dời gì nữa', Fake.moves == moves
    @dock.side = 'left'
    check 'chọn mép trái', panel == [50, 120, 450, 860] && saved['side'] == 'left' && @changes == 1, panel
    @dock.close
    check 'đóng khung thì thôi canh', UI.timer.nil?
    setup('side' => 'left', 'width' => 500)
    check 'mở lại thì nhớ bên và bề rộng', panel == [50, 120, 550, 860], panel
  end

  def self.following
    setup
    Fake.boxes[VIEW] = [150, 220, 1400, 960]
    tick
    check 'dời cửa sổ SketchUp thì đi theo', panel == [1000, 220, 1400, 960], panel
    Fake.mouse = true
    Fake.boxes[VIEW] = [160, 230, 1410, 970]
    tick
    check 'đang kéo cửa sổ SketchUp bằng chuột cũng đi theo', panel == [1010, 230, 1410, 970], panel
    Fake.mouse = false
    Fake.boxes[VIEW] = [160, 230, 760, 970]
    tick
    check 'vùng vẽ hẹp: không che quá 60%, nhưng không hẹp hơn cỡ nhỏ nhất', panel == [400, 230, 760, 970], panel
    Fake.boxes[VIEW] = [160, 230, 560, 500]
    tick
    check 'vùng vẽ quá nhỏ: khung giữ cỡ nhỏ nhất, vẫn sát mép phải', panel[2] == 560 && panel[2] - panel[0] == 320 && panel[3] - panel[1] == 400, panel
    moves = Fake.moves
    tick(10)
    check 'và không dời tới dời lui', Fake.moves == moves
    Fake.small = true
    Fake.boxes[VIEW] = [-32_000, -32_000, -31_000, -31_500]
    tick
    check 'thu SketchUp xuống thì để yên', Fake.moves == moves
    Fake.small = false
    Fake.boxes[VIEW] = [0, 100, 1900, 1000]
    tick
    check 'mở lên hay phóng to thì khớp lại', panel == [1500, 100, 1900, 1000], panel
  end

  def self.dragging
    setup
    during = drag([850, 120, 1300, 860])
    check 'đang kéo mép thì không giật lại', during == [850, 120, 1300, 860]
    check 'thả ra thì nhớ bề rộng mới', saved['width'] == 450 && panel == [850, 120, 1300, 860]
    drag([200, 120, 1300, 860])
    check 'kéo quá rộng thì giữ ở 60% vùng vẽ', panel == [550, 120, 1300, 860], panel
    @dock.send(:write, 'width' => 400)
    look_again
    Fake.boxes[VIEW] = [50, 121, 1300, 861]
    tick
    drag([880, 160, 1280, 900])
    check 'kéo nhích nhẹ thì về lại mép', panel == [900, 121, 1300, 861] && @dock.side == 'right', panel
    drag([60, 130, 460, 870])
    check 'kéo hẳn sang mép kia thì áp mép kia', panel == [50, 121, 450, 861] && @dock.side == 'left' && saved['side'] == 'left', panel
    drag([500, 300, 900, 1040])
    check 'kéo ra giữa thì thành khung tự do, đứng đúng chỗ thả', panel == [500, 300, 900, 1040] && @dock.side == 'free' && UI.timer.nil? && @dock.value['side'] == 'free', panel
  end

  def self.folding
    setup
    @dock.fold(true, 1.0)
    check 'thu gọn: chỉ lộ dải 44 điểm, sát mép phải, không lộ thanh tiêu đề', Fake.clip == [348, 31, 392, 732] && panel[2] == 1308 && @dock.folded?, [Fake.clip, panel]
    moves = Fake.moves
    tick(10)
    check 'thu gọn rồi thì đứng yên', Fake.moves == moves
    Fake.boxes[VIEW] = [150, 120, 1400, 800]
    tick
    check 'thu gọn mà SketchUp đổi cỡ thì dải mỏng cao theo', panel[2] == 1408 && Fake.clip[3] == 672, [Fake.clip, panel]
    @dock.fold(false)
    check 'mở ra: lộ lại hết, đúng chỗ cũ', Fake.clip.nil? && panel == [1000, 120, 1400, 800] && !@dock.folded?, panel
    @dock.side = 'left'
    @dock.fold(true, 1.5)
    check 'mép trái, màn hình 150%: dải mỏng dày theo tỉ lệ, nằm sát mép trái', Fake.clip[0] == 8 && Fake.clip[2] - Fake.clip[0] == 66 && panel[0] == 142, [Fake.clip, panel]
    @dock.side = 'free'
    check 'đang thu gọn mà chọn tự do thì lộ lại hết', Fake.clip.nil? && !@dock.folded?
    @dock.fold(true, 1.0)
    check 'khung tự do thì không thu gọn', !@dock.folded? && Fake.clip.nil?
    setup
    @dock.fold(true, 1.0)
    @dock.close
    check 'đóng rồi mở lại thì là khung đầy đủ', !@dock.folded?
    setup
    Fake.no_clip = true
    @dock.fold(true, 1.0)
    check 'Windows không cho cắt cửa sổ thì khung giữ nguyên', !@dock.folded? && @dock.value['folded'] == false
  end

  def self.freeing
    setup
    @dock.side = 'free'
    check 'về tự do: trả đúng chỗ và cỡ cũ, thôi canh, nhớ lựa chọn', panel == [500, 200, 920, 920] && UI.timer.nil? && saved['side'] == 'free', panel
    Fake.boxes[PANEL] = [600, 300, 1000, 1000]
    @dock.side = 'right'
    @dock.side = 'free'
    check 'dời khung tự do rồi áp mép, về lại thì đúng chỗ mới', panel == [600, 300, 1000, 1000], panel
    @dock.side = 'right'
    Fake.offscreen = true
    before = panel
    @dock.side = 'free'
    check 'chỗ cũ nằm ở màn hình đã rút ra thì không ném khung ra ngoài', panel == before
    @dock.side = 'lạ'
    check 'lựa chọn lạ thì bỏ qua', @dock.side == 'free'
    setup('side' => 'free')
    check 'lần sau mở vẫn tự do, không đụng tới khung', Fake.moves.zero? && UI.timer.nil?
  end

  # Tỉ lệ hiển thị, màn hình phụ, tab, không tìm ra vùng vẽ
  def self.odd_places
    setup
    Fake.dpi = 144
    tick
    check 'kéo sang màn hình 150% thì bề rộng theo tỉ lệ', panel == [700, 120, 1300, 860], panel
    Fake.boxes[VIEW] = [-1870, -200, -620, 540]
    tick
    check 'màn hình phụ bên trái (toạ độ âm)', panel == [-1220, -200, -620, 540], panel
    Fake.boxes[PANEL] = [-1220, -200, -500, 700]
    tick
    check 'Windows tự đổi cỡ khung thì đặt lại, không coi là người dùng kéo', panel == [-1220, -200, -620, 540] && saved['width'].nil?, panel

    setup
    UI.scale_factor = 1.5
    Sketchup.active_model.active_view = Sketchup::View.new(833, 493)
    look_again
    check 'SketchUp 2025 báo cỡ vùng vẽ theo đơn vị đã chia tỉ lệ thì vẫn nhận ra', panel[2] == 1300 && panel[1] == 120, panel

    setup
    Fake.hidden << VIEW
    Fake.boxes[3] = [50, 150, 1300, 890]
    look_again
    check 'đổi tab: vùng vẽ là cửa sổ con khác thì tìm lại', panel == [900, 150, 1300, 890], panel
    Fake.hidden << 3
    look_again
    check 'không thấy riêng vùng vẽ thì tính theo cửa sổ chính, chừa thanh trạng thái', panel == [1200, 134, 1600, 874], panel
    Sketchup.active_model = nil
    before = panel
    tick
    check 'không có model thì để yên', panel == before
  end

  def self.failing
    setup
    Fake.hidden << PANEL
    @dock.close
    @dock.open
    tick(40)
    check 'không thấy cửa sổ khung chat thì thôi, báo một lần, thành khung tự do', @failed == 1 && UI.timer.nil? && @dock.value == { 'able' => false, 'side' => 'free', 'folded' => false }
    check 'nhưng không ghi nhớ, lần sau mở SketchUp thử lại', saved['side'].nil?
    Fake.reset
    Fake.usable = false
    dock = C::Dock.new('Khung', on_change: -> {}, on_fail: -> { @failed += 1 })
    dock.open
    check 'máy không gọi được Windows thì là khung tự do, không báo lỗi', UI.timer.nil? && !dock.able? && @failed == 1
    setup
    Fake.define_singleton_method(:minimized?) { |_| raise 'hỏng' }
    tick(3)
    check 'lỗi thoáng qua thì chưa bỏ', @failed.zero?
    tick(6)
    check 'lỗi hoài thì về khung tự do, SketchUp vẫn chạy', @failed == 1 && UI.timer.nil?
    Fake.define_singleton_method(:minimized?) { |_| small }
  end

  # ---- cửa sổ Windows thật: một cửa sổ chính, một vùng vẽ con, một hộp thoại thuộc cửa sổ chính

  def self.make(name, title, style, box, owner)
    create = Fiddle::Function.new(Fiddle.dlopen('user32')['CreateWindowExW'], [Fiddle::TYPE_INT, Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP, Fiddle::TYPE_INT] + [Fiddle::TYPE_INT] * 4 + [Fiddle::TYPE_LONG_LONG] * 4, Fiddle::TYPE_LONG_LONG)
    wide = ->(text) { "#{text}\0".encode('UTF-16LE').b }
    create.call(0, wide[name], wide[title], style, *box, owner, 0, 0, 0)
  end

  def self.windows
    C.send(:remove_const, :WinWindow)
    C.const_set(:WinWindow, REAL)
    visible = 0x10000000
    frame = 0x00CF0000
    main = make('STATIC', 'SketchUp gia', visible | frame, [100, 50, 1000, 650], 0)
    view = make('STATIC', '', visible | 0x40000000, [40, 90, 700, 420], main)
    panel = make('STATIC', 'Khung', visible | 0x00CC0000 - 0x00020000, [300, 300, 420, 500], main)
    check 'Windows thật: tạo được cửa sổ để thử', [main, view, panel].none?(&:zero?)
    check 'Windows thật: tìm ra khung chat và cửa sổ chính', REAL.usable? && REAL.find('Khung') == panel && REAL.main_of(panel) == main && REAL.find('Không có').nil?
    check 'Windows thật: tìm ra vùng vẽ theo cỡ', REAL.child_sized(main, [[1, 1], [700, 420]]) == view && REAL.child_sized(main, [[5, 5]]).nil?
    C::Store.save_setting('tray', {})
    Sketchup.active_model = Sketchup::Model.new(Sketchup::View.new(700, 420))
    front = -> { Fiddle::Function.new(Fiddle.dlopen('user32')['GetForegroundWindow'], [], Fiddle::TYPE_LONG_LONG).call }
    before = front.call
    main_box = REAL.rect(main)
    dock = C::Dock.new('Khung', on_change: -> {}, on_fail: -> { @fails << 'dock' })
    dock.open
    box, area = REAL.rect(panel), REAL.rect(view)
    check 'Windows thật: áp sát mép phải, cao bằng vùng vẽ', box[2] == area[2] && box[1] == area[1] && box[3] == area[3], [box, area]
    check 'Windows thật: không giành con trỏ, không đụng cửa sổ chính', front.call == before && REAL.rect(main) == main_box
    REAL.move(main, 160, 80, 1000, 650)
    dock.tick
    check 'Windows thật: dời cửa sổ chính thì đi theo', REAL.rect(panel)[2] == REAL.rect(view)[2] && REAL.rect(panel) != box
    dock.fold(true, 1.0)
    region = "\0".b * 16
    kind = Fiddle::Function.new(Fiddle.dlopen('user32')['GetWindowRgnBox'], [Fiddle::TYPE_LONG_LONG, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
    shown = kind.call(panel, region) != 0 ? region.unpack('l4') : nil
    inner = REAL.inside(panel)
    check 'Windows thật: thu gọn chỉ còn dải 44 điểm sát mép', dock.folded? && shown && shown[2] - shown[0] == 44 && inner[2] == REAL.rect(view)[2] && shown[3] - shown[1] == inner[3] - inner[1], [shown, inner]
    under = Fiddle::Function.new(Fiddle.dlopen('user32')['WindowFromPoint'], [Fiddle::TYPE_LONG_LONG], Fiddle::TYPE_LONG_LONG)
    point = [inner[0] + 60, inner[1] + 60].pack('l2').unpack1('q')
    check 'Windows thật: phần đã giấu không nhận chuột', under.call(point) != panel
    dock.fold(false)
    check 'Windows thật: mở ra thì lộ lại hết', kind.call(panel, region).zero? && !dock.folded?
    dock.side = 'free'
    check 'Windows thật: về tự do đúng chỗ cũ', REAL.rect(panel) == C::Store.settings['tray']['free']
    dock.close
    check 'Windows thật: đọc được tỉ lệ hiển thị và nút chuột', REAL.dpi(panel) >= 96 && [true, false].include?(REAL.mouse_down?)
    check 'Windows thật: biết chỗ nào nằm ngoài màn hình', REAL.on_screen?([0, 0, 100, 100]) && !REAL.on_screen?([90_000, 90_000, 90_100, 90_100])
    Fiddle::Function.new(Fiddle.dlopen('user32')['DestroyWindow'], [Fiddle::TYPE_LONG_LONG], Fiddle::TYPE_INT).call(main)
    check 'Windows thật: cửa sổ mất rồi thì biết là mất', !REAL.alive?(panel) && REAL.rect(panel).nil?
  end
end

fails = ClaudeChatDockTest.run
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
