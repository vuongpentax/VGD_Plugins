# encoding: UTF-8
# Kiểm tra chỗ đứng của khung chat: bong bóng nổi, áp mép, đi theo cửa sổ SketchUp, kéo đổi cỡ, đổi bên, thu gọn, nhiều màn hình, nhiều tab.
#   ruby dev/test_dock.rb           (chạy từ plugins/VGD_AI_Chat, ngoài SketchUp)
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
    attr_accessor :scale_factor

    # Timer nhịp, timer kéo bong bóng, và timer chạy một lần
    def timers
      @timers ||= {}
    end

    def start_timer(_seconds, repeat, &block)
      @count = @count.to_i + 1
      timers[@count] = [block, repeat]
      @count
    end

    def stop_timer(id)
      timers.delete(id)
    end

    def run
      timers.to_a.each do |id, (block, repeat)|
        next unless timers.key?(id)

        timers.delete(id) unless repeat
        block.call
      end
    end
  end
  self.scale_factor = 1.0
end

%w[store win_window bubble dock].each { |name| require File.join(__dir__, '..', 'runtime', 'vgd_ai_chat', "#{name}.rb") }
REAL = VGD::AiChat::WinWindow

module AiChatDockTest
  C = VGD::AiChat
  PANEL = 7
  MAIN = 1
  VIEW = 2
  @fails = []

  # Các cửa sổ giả. Khung viền của hộp thoại: 8 điểm hai bên và dưới, 31 điểm phía trên, như Windows 11
  module Fake
    class << self
      attr_accessor :boxes, :hidden, :small, :mouse, :clip, :dpi, :moves, :least, :clips, :no_clip, :offscreen, :usable, :pointer, :shapes, :naked, :regrow, :late, :crooked

      def reset
        self.boxes = { MAIN => [0, 0, 1600, 900], VIEW => [50, 120, 1300, 860], PANEL => [500, 200, 920, 920] }
        self.hidden = []
        self.small = false
        self.mouse = false
        self.clip = self.shapes = nil
        self.pointer = [0, 0]
        self.naked = self.late = self.crooked = false
        self.regrow = nil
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
        window == PANEL && !naked ? [l + 8, t + 31, r - 8, b - 8] : [l, window == PANEL ? t : t + 60, r, b]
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
        self.late = !regrow.nil? && naked
        true
      end

      # Hộp thoại của SketchUp: đã bỏ viền rồi mà lát sau vẫn cộng thêm bề dày viền vào cỡ vừa đặt
      def settle
        return unless late

        self.late = false
        l, t, r, b = boxes[PANEL]
        boxes[PANEL] = [l, t, r + regrow[0], b + regrow[1]]
      end

      def upright(_)
        self.crooked = false
      end

      def cut(_, shapes)
        return false if no_clip

        self.shapes = shapes
        true
      end

      def bare(_, wanted)
        self.naked = wanted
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

      @shapes = nil if box.nil?
      @clip = box
      true
    end
    fake.define_singleton_method(:dpi) { |window = nil| window || true ? @dpi : nil }
    C.send(:remove_const, :WinWindow)
    C.const_set(:WinWindow, fake)
  end

  def self.setup(saved = nil, kind = C::Dock)
    Fake.reset
    UI.timers.clear
    C::Store.save_setting('tray', { 'side' => 'right' }.merge(saved || {}))
    Sketchup.active_model = Sketchup::Model.new(Sketchup::View.new(1250, 740))
    UI.scale_factor = 1.0
    @changes = 0
    @failed = 0
    @dock = kind.new('Khung', on_change: -> { @changes += 1 }, on_fail: ->(_why = nil) { @failed += 1 })
    @dock.open
    @dock
  end

  # Mỗi góc, mỗi tỉ lệ màn hình, mỗi lúc: cỡ cửa sổ và các hình được lộ, tính bằng điểm ảnh
  def self.cuts
    soft = Class.new(C::Dock) { define_method(:soft?) { true } }
    [1.0, 1.25, 1.5, 1.75, 2.0].product([[true, true], [true, false], [false, true], [false, false]]).flat_map do |scale, (right, bottom)|
      setup({ 'side' => 'bubble', 'spot' => { 'x' => 24, 'y' => 24, 'right' => right, 'bottom' => bottom } }, soft)
      Fake.dpi = 96 * scale
      Fake.boxes.merge!(MAIN => [0, 0, 3200, 2000], VIEW => [0, 0, 3200, 2000])
      Sketchup.active_model = Sketchup::Model.new(Sketchup::View.new((3200 / scale).round, (1940 / scale).round))
      { 'thu' => [true, false], 'loi_nhan' => [true, true], 'hoi_tat' => [true, [290, 150]], 'bung' => [false, false] }.map do |name, (folded, note)|
        @dock.fold(folded, scale)
        @dock.note = note
        look_again
        tick(3)
        box = panel
        { 'ti_le' => scale, 'goc' => @dock.value['corner'], 'luc' => name, 'cua_so' => [box[2] - box[0], box[3] - box[1]], 'hinh' => Fake.shapes }
      end
    end
  end

  def self.panel
    Fake.boxes[PANEL]
  end

  def self.tick(times = 1)
    times.times { UI.run }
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
    bubbles
    bubble_places
    surplus
    stretching
    long_run
    soft_bubbles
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
    check 'đóng khung thì thôi canh', UI.timers.empty?
    setup('side' => 'left', 'width' => 500)
    check 'mở lại thì nhớ bên và bề rộng', panel == [50, 120, 550, 860], panel
  end

  # Hình tròn trên màn hình: [trái, trên, phải, dưới]
  def self.round
    Fake.shapes[0][0, 4].each_with_index.map { |v, i| v + panel[i % 2] }
  end

  def self.big
    Fake.shapes[1][0, 4].each_with_index.map { |v, i| v + panel[i % 2] }
  end

  # Nhấn vào bong bóng, kéo đi, thả
  def self.pull(across, down)
    Fake.pointer = [1000, 700]
    Fake.mouse = true
    @dock.grab(1.0)
    Fake.pointer = [1000 + across / 2, 700 + down / 2]
    tick
    Fake.pointer = [1000 + across, 700 + down]
    tick
    during = round
    Fake.mouse = false
    tick(3)
    during
  end

  def self.bubbles
    setup('side' => nil)
    C.const_set(:Desk, Class.new { def self.installed?; true; end })
    check 'máy có bong bóng chung thì khung trong SketchUp áp mép phải, đã chọn thì theo người dùng', C::Dock.new('Khung', on_change: -> {}, on_fail: -> {}).side == 'right'
    C.send(:remove_const, :Desk)
    check 'chưa chọn gì: là bong bóng ở góc dưới phải vùng vẽ, khung đang bung', @dock.side == 'bubble' && round == [1220, 780, 1276, 836] && Fake.shapes[0][4] == 28 && Fake.shapes.size == 2, [Fake.shapes, panel]
    check 'khung nằm trên bong bóng, hở 10 điểm, không lộ thanh tiêu đề và viền', big == [876, 150, 1276, 770] && panel == [876, 150, 1276, 836], [big, panel]
    moves = Fake.moves
    tick(20)
    check 'đứng yên thì không dời gì nữa', Fake.moves == moves
    before = round
    pull(0, 0)
    check 'bấm bong bóng thì thu lại, bong bóng đứng nguyên chỗ', @dock.folded? && Fake.shapes.size == 1 && round == before && saved['spot'].nil?, [Fake.shapes, round]
    check 'thu lại thì không đổi cỡ cửa sổ, để trang khỏi xếp lại', panel[2] - panel[0] == 400 && panel[3] - panel[1] == 686, panel
    during = pull(-300, -100)
    check 'đang kéo thì bong bóng đi theo chuột', during == [920, 680, 976, 736], during
    check 'thả ra thì đứng đúng chỗ thả, vẫn thu gọn, có nhớ', @dock.folded? && round == during && saved['spot'] == { 'x' => 324, 'y' => 124, 'right' => true, 'bottom' => true }, [round, saved]
    pull(3, -2)
    check 'tay rung nhẹ vẫn là bấm: khung bung ra, đủ trong vùng vẽ', !@dock.folded? && big[0] >= 58 && big[1] >= 128 && big[2] <= 1292 && round[3] <= 852, [big, round]
    pull(0, 0)
    check 'thu lại thì bong bóng về đúng chỗ đã đặt', round == during, round
    pull(-800, -500)
    check 'kéo qua góc trên trái: khung sẽ bung xuống dưới, sang phải', @dock.value['corner'] == 'tl' && round == [120, 180, 176, 236], [round, @dock.value]
    pull(0, 0)
    check 'bung ở góc trên trái thì khung nằm dưới bong bóng', big[1] == round[3] + 10 && big[0] == round[0] && Fake.shapes.size == 2, [round, big]
    pull(-900, 900)
    check 'kéo ra ngoài vùng vẽ thì về lại mép', round[0] >= 50 && round[3] <= 860 && saved['spot']['x'].zero? && saved['spot']['y'].zero?, [round, saved]
    @changes = 0
    @dock.fold(true, 1.0)
    tick
    @dock.note = true
    tick
    note = Fake.shapes[1]
    check 'có lời nhắn thì lộ thêm ô chữ cạnh bong bóng', Fake.shapes.size == 2 && note[0] == Fake.shapes[0][2] + 10 && note[2] - note[0] == 196 && note[3] - note[1] == 38, Fake.shapes
    @dock.note = false
    tick
    check 'hết lời nhắn thì giấu ô đó', Fake.shapes.size == 1
    @dock.grab(1.0)
    @dock.close
    check 'đóng khung lúc đang kéo thì thôi hết', UI.timers.empty? && !@dock.folded?
    setup('side' => 'bubble', 'spot' => { 'x' => 0, 'y' => 0, 'right' => false, 'bottom' => true })
    check 'mở lại thì bong bóng ở chỗ cũ', @dock.value['corner'] == 'bl' && !@dock.folded?, @dock.value
  end

  # Cửa sổ trong suốt của bong bóng chung: nới 14 điểm mỗi phía cho bóng đổ, trang tự làm chuyển động
  def self.soft_bubbles
    soft = Class.new(C::Dock) { define_method(:soft?) { true } }
    setup({ 'side' => 'bubble' }, soft)
    circle = -> { round.each_with_index.map { |v, i| i < 2 ? v + 14 : v - 14 } }
    chat = -> { big.each_with_index.map { |v, i| i < 2 ? v + 14 : v - 14 } }
    check 'trong suốt: nút tròn và khung đứng đúng chỗ cũ, cửa sổ và hình cắt nới đều 14 điểm', circle.call == [1220, 780, 1276, 836] && chat.call == [876, 150, 1276, 770] && panel == [862, 136, 1290, 850] && Fake.shapes.map(&:last) == [16, 30] && @dock.value['soft'], [Fake.shapes, panel]
    @dock.fold(true, 1.0)
    check 'trong suốt: thu thì chờ trang thu xong mới cắt', @dock.folded? && @changes == 1 && Fake.shapes.size == 2
    @dock.note = true
    tick(2)
    check 'trong suốt: rồi mới cắt còn nút tròn và lời nhắn', Fake.shapes.size == 2 && Fake.shapes[1][2] - Fake.shapes[1][0] == 196 + 28 && circle.call == [1220, 780, 1276, 836], Fake.shapes
    @dock.note = [290, 160]
    tick(2)
    card = chat.call
    check 'trong suốt: bảng hỏi tắt nằm cạnh nút tròn, ngang đáy với nó', card == [1220 - 10 - 290, 836 - 160, 1210, 836], card
    @dock.note = [9000, -4]
    check 'trong suốt: cỡ bảng hỏi có giới hạn', @dock.instance_variable_get(:@note) == [340, 1]
    @dock.note = false
    tick(2)
    check 'trong suốt: đóng bảng hỏi thì chỉ còn nút tròn', Fake.shapes.size == 1
    @dock.fold(false, 1.0)
    before = chat.call
    @dock.wide = true
    tick
    wide = chat.call
    check 'xem ảnh, tệp thì khung rộng ra, nút tròn đứng yên, không ra ngoài màn hình', wide[2] - wide[0] > (before[2] - before[0]) * 1.5 && wide[2] == before[2] && circle.call == [1220, 780, 1276, 836] && wide[0] >= 50 && wide[1] >= 0, [before, wide]
    @dock.wide = false
    tick
    check 'đóng khung xem thì về đúng cỡ cũ', chat.call == before, chat.call
    @dock.wide = true
    @dock.fold(true, 1.0)
    tick(2)
    @dock.wide = false
    check 'đang thu gọn mà đổi thì bong bóng không động đậy', circle.call == [1220, 780, 1276, 836] && Fake.shapes.size == 1
    shapes = nil
    @dock.instance_variable_set(:@on_change, -> { shapes = Fake.shapes&.size })
    @dock.fold(false, 1.0)
    check 'trong suốt: bung thì lộ hết chỗ trước, rồi trang mới bung', shapes == 2 && !@dock.folded?, shapes
    @dock.fold(true, 1.0)
    @dock.fold(false, 1.0)
    tick(3)
    check 'trong suốt: đổi ý giữa chừng thì theo lần sau', Fake.shapes.size == 2 && !@dock.folded?
    @dock.fold(true, 1.0)
    tick(2)
    # Cửa sổ tự chạy theo chuột: ở đây không kéo nó về, không dời nó, thả ra mới nhớ
    Fake.mouse = true
    Fake.boxes[PANEL] = panel.each_with_index.map { |v, i| v + [-300, -100][i % 2] }
    tick(2)
    check 'trong suốt: vừa bắt đầu kéo mà trang chưa kịp báo thì không giật về', circle.call == [920, 680, 976, 736], circle.call
    @dock.grab(1.0)
    moves = Fake.moves
    tick(3)
    check 'trong suốt: đang kéo thì để cửa sổ tự chạy', Fake.moves == moves
    Fake.mouse = false
    tick(3)
    check 'trong suốt: thả ra thì đứng lại đó, có nhớ, vẫn thu gọn', @dock.folded? && circle.call == [920, 680, 976, 736] && saved['spot'] == { 'x' => 324, 'y' => 124, 'right' => true, 'bottom' => true }, [circle.call, saved]
    @dock.side = 'right'
    check 'trong suốt: áp mép thì không nới', panel == [900, 120, 1300, 860], panel
    setup({ 'side' => 'bubble', 'spot' => { 'x' => 420, 'y' => 24, 'right' => true, 'bottom' => true } }, soft)
    spot = circle.call
    @dock.wide = true
    tick
    check 'bong bóng ở giữa màn hình: khung chỉ rộng tới mép, nút tròn vẫn đứng yên', circle.call == spot && chat.call[2] == spot[2] && chat.call[0].between?(50, 80), [spot, chat.call]
  end

  def self.bubble_places
    setup('side' => 'bubble')
    Fake.boxes[VIEW] = [150, 220, 1400, 960]
    tick
    check 'bong bóng: dời cửa sổ thì đi theo góc', round == [1320, 880, 1376, 936], round
    Fake.dpi = 144
    @dock.fold(false, 1.5)
    tick
    check 'bong bóng: màn hình 150% thì to theo tỉ lệ', round[2] - round[0] == 84 && big[2] - big[0] == 600, [round, big]
    Fake.dpi = 96
    @dock.fold(false, 1.0)
    Fake.boxes[VIEW] = [150, 220, 1400, 810]
    tick(3)
    opened = round
    @dock.fold(true, 1.0)
    tick(2)
    check 'bong bóng: vùng vẽ hơi thấp thì khung thấp lại, bong bóng không nhảy khi thu, bung', opened == round && round[3] == 786 && panel[3] - panel[1] == 558, [opened, round, panel]
    @dock.fold(false, 1.0)
    Fake.boxes[VIEW] = [150, 220, 700, 600]
    tick(3)
    check 'bong bóng: vùng vẽ thấp thì khung thấp theo tới cỡ nhỏ nhất, vẫn bám đáy', round[3] == 592 && big[2] - big[0] == 330 && panel[3] - panel[1] == 400, [panel, round, big]
    @dock.side = 'right'
    check 'đổi qua áp mép thì lộ lại cả khung', Fake.shapes.nil? && Fake.clip.nil? && !Fake.naked && @dock.side == 'right' && panel[2] == 700, panel
    @dock.side = 'bubble'
    check 'đổi lại bong bóng', Fake.shapes&.size == 2 && saved['side'] == 'bubble'
    @dock.side = 'free'
    check 'đổi qua tự do thì lộ lại cả khung, về chỗ cũ', Fake.shapes.nil? && !Fake.naked && panel == [500, 200, 920, 920], panel
    Fake.boxes[VIEW] = [50, 120, 1300, 860]
    Fake.no_clip = true
    @dock.side = 'bubble'
    check 'Windows không cho cắt hình thì áp mép phải, báo một lần, không ghi nhớ', @dock.side == 'right' && @failed == 1 && !@dock.value['bubble'], @dock.value
    @dock.side = 'bubble'
    check 'và không cho chọn lại bong bóng nữa', @dock.side == 'right' && @failed == 1
  end

  # Chạy với đồng hồ giả
  def self.at(clock)
    real = Time.method(:now)
    Time.define_singleton_method(:now) { clock.call }
    yield
  ensure
    Time.define_singleton_method(:now, real)
  end

  # Hình cắt có khớp với cửa sổ đang có không: nút tròn sát góc dưới phải, khung chat không thừa không thiếu
  def self.fitting?
    box = panel
    width, height = box[2] - box[0], box[3] - box[1]
    Fake.shapes[0][2, 2] == [width, height] && Fake.shapes[1][0, 4] == [0, 0, width, height - 66]
  end

  # Ảnh lỗi 29/12: nút tròn hiện một mẩu khung chat, mép phải bị cắt, vì cửa sổ to thêm mà hình cắt vẫn theo cỡ cũ
  def self.surplus
    setup('side' => 'free')
    Fake.regrow = [16, 39]
    @dock.side = 'bubble'
    6.times do
      Fake.settle
      tick
    end
    check 'SketchUp cộng thêm viền thì hình cắt vẫn khớp cửa sổ, nút tròn đúng chỗ', fitting? && round == [1220, 780, 1276, 836] && panel == [876, 150, 1276, 836], [Fake.shapes, panel]
    moves = Fake.moves
    10.times { Fake.settle || tick }
    check 'rồi đứng yên', Fake.moves == moves
    Fake.boxes[VIEW] = [150, 220, 1400, 960]
    3.times { Fake.settle || tick }
    3.times { tick }
    check 'dời cửa sổ SketchUp thì vẫn khớp', fitting? && round == [1320, 880, 1376, 936], [round, panel]
    @dock.page_size(400, 686, 1.0)
    tick(2)
    check 'trang khớp cửa sổ thì không chừa gì', @dock.value['over'] == [0, 0]
    @dock.page_size(416, 725, 1.0)
    tick(2)
    now = Time.now
    at(-> { now + 2 }) { tick(2) }
    check 'trang rộng hơn cửa sổ thì báo trang chừa đúng phần thừa', @dock.value['over'] == [16, 39], @dock.value['over']
    @dock.side = 'right'
    check 'áp mép thì không chừa', @dock.value['over'] == [0, 0]
    setup('side' => 'bubble')
    5.times do
      Fake.boxes[PANEL][2] += 30
      tick
    end
    check 'cửa sổ cứ bị đổi cỡ hoài thì chịu cỡ đó, nhưng hình cắt theo cỡ thật', fitting?, [Fake.shapes, panel]
  end

  # Kéo mép khung: từ chỗ nhấn đi bao nhiêu điểm
  def self.tug(edge, across, down)
    Fake.pointer = [1000, 300]
    Fake.mouse = true
    @dock.stretch(edge, 1.0)
    whole = Fake.shapes.nil?
    Fake.pointer = [1000 + across, 300 + down]
    tick(2)
    Fake.mouse = false
    tick(3)
    whole
  end

  def self.stretching
    setup('side' => 'bubble')
    whole = tug('xy', -200, -10)
    check 'kéo góc khung: to ra theo chuột, bong bóng đứng nguyên, lúc kéo thì lộ hết cửa sổ', whole && round == [1220, 780, 1276, 836] && big == [676, 140, 1276, 770] && fitting?, [round, big]
    check 'nhớ cỡ vừa kéo', saved['panel'] == [600, 630], saved
    tug('x', 5000, 0)
    check 'kéo nhỏ quá thì dừng ở cỡ nhỏ nhất', big[2] - big[0] == 320 && big[3] - big[1] == 630, big
    tug('xy', -5000, -5000)
    check 'kéo to quá thì dừng ở mép vùng vẽ', big == [58, 128, 1276, 770] && round == [1220, 780, 1276, 836], big
    tug('y', 0, 5000)
    check 'kéo mép trên thì chỉ đổi bề cao', big[0] == 58 && big[3] - big[1] == 420, big
    @dock.send(:write, 'panel' => [500, 500])
    look_again
    @dock.big = true
    tick(3)
    check 'phóng to: hết chỗ trống tính từ bong bóng, có nhớ', big == [58, 128, 1276, 770] && @dock.value['big'] && saved['big'] == true, big
    @dock.big = false
    tick(3)
    check 'trả về cỡ đã kéo', big[2] - big[0] == 500 && big[3] - big[1] == 500 && !@dock.value['big'], big
    before = big
    tug('xy', 0, 0)
    check 'nhấn mép rồi thả thì không đổi gì', big == before && saved['panel'] == [500, 500] && fitting?
    @dock.fold(true, 1.0)
    tick(2)
    tug('xy', -50, -50)
    check 'đang thu gọn, hay mép lạ, thì không kéo', @dock.folded? && Fake.shapes.size == 1
    @dock.stretch('z', 1.0)
    check 'và không để lại timer', UI.timers.size == 1
    setup('side' => 'bubble', 'spot' => { 'x' => 100, 'y' => 60, 'right' => false, 'bottom' => false })
    spot = round
    tug('xy', 100, 40)
    check 'bong bóng ở góc trên trái thì kéo xuống, sang phải là to ra', round == spot && [big[2] - big[0], big[3] - big[1]] == [500, saved['panel'][1]] && big[0] == spot[0], [spot, big, saved]
    Fake.mouse = true
    @dock.stretch('x', 1.0)
    @dock.close
    check 'đóng khung lúc đang kéo mép thì thôi hết', UI.timers.empty?
    Fake.mouse = false
  end

  # Mở cả ngày: thỉnh thoảng Windows đẩy cửa sổ đi một chút
  def self.long_run
    setup('side' => 'bubble')
    clock = Time.now
    at(-> { clock }) do
      6.times do
        clock += 60
        Fake.boxes[PANEL] = panel.map { |v| v - 40 }
        tick(2)
      end
    end
    check 'cả ngày bị đẩy đi nhiều lần vẫn tự về chỗ', round == [1220, 780, 1276, 836], round
    setup('side' => 'free')
    Fake.crooked = true
    @dock.side = 'bubble'
    check 'khung tự do đang phóng to mà đổi qua bong bóng thì trả về cỡ thường trước', !Fake.crooked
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
    check 'kéo ra giữa thì thành khung tự do, đứng đúng chỗ thả', panel == [500, 300, 900, 1040] && @dock.side == 'free' && UI.timers.empty? && @dock.value['side'] == 'free', panel
  end

  def self.folding
    setup
    @dock.fold(true, 1.0)
    check 'thu gọn: chỉ lộ dải 44 điểm, sát mép phải, không lộ thanh tiêu đề', Fake.clip == [356, 0, 400, 740] && panel[2] == 1300 && Fake.naked && @dock.folded?, [Fake.clip, panel]
    moves = Fake.moves
    tick(10)
    check 'thu gọn rồi thì đứng yên', Fake.moves == moves
    Fake.boxes[VIEW] = [150, 120, 1400, 800]
    tick
    check 'thu gọn mà SketchUp đổi cỡ thì dải mỏng cao theo', panel[2] == 1400 && Fake.clip[3] == 680, [Fake.clip, panel]
    @dock.fold(false)
    check 'mở ra: lộ lại hết, đúng chỗ cũ, có lại thanh tiêu đề', Fake.clip.nil? && !Fake.naked && panel == [1000, 120, 1400, 800] && !@dock.folded?, panel
    @dock.side = 'left'
    @dock.fold(true, 1.5)
    check 'mép trái, màn hình 150%: dải mỏng dày theo tỉ lệ, nằm sát mép trái', Fake.clip[0].zero? && Fake.clip[2] - Fake.clip[0] == 66 && panel[0] == 150, [Fake.clip, panel]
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
    check 'về tự do: trả đúng chỗ và cỡ cũ, thôi canh, nhớ lựa chọn', panel == [500, 200, 920, 920] && UI.timers.empty? && saved['side'] == 'free', panel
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
    check 'lần sau mở vẫn tự do, không đụng tới khung', Fake.moves.zero? && UI.timers.empty?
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
    check 'không thấy cửa sổ khung chat thì thôi, báo một lần, thành khung tự do', @failed == 1 && UI.timers.empty? && @dock.value.slice('able', 'side', 'folded') == { 'able' => false, 'side' => 'free', 'folded' => false }
    check 'nhưng không ghi nhớ, lần sau mở SketchUp thử lại', saved['side'] == 'right'
    Fake.reset
    Fake.usable = false
    dock = C::Dock.new('Khung', on_change: -> {}, on_fail: -> { @failed += 1 })
    dock.open
    check 'máy không gọi được Windows thì là khung tự do, không báo lỗi', UI.timers.empty? && !dock.able? && @failed == 1
    setup
    Fake.define_singleton_method(:minimized?) { |_| raise 'hỏng' }
    tick(3)
    check 'lỗi thoáng qua thì chưa bỏ', @failed.zero?
    tick(20)
    check 'đang chạy tốt mà hỏng vài giây (khoá máy, rút màn hình) thì chưa bỏ', @failed.zero?
    tick(40)
    check 'lỗi hoài thì về khung tự do, SketchUp vẫn chạy', @failed == 1 && UI.timers.empty?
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
    C::Store.save_setting('tray', { 'side' => 'right' })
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
    frame = -> { Fiddle::Function.new(Fiddle.dlopen('user32')['GetWindowLongW'], [Fiddle::TYPE_LONG_LONG, Fiddle::TYPE_INT], Fiddle::TYPE_INT).call(panel, -16) & 0x00C40000 }
    framed = frame.call
    dock.fold(true, 1.0)
    region = "\0".b * 16
    kind = Fiddle::Function.new(Fiddle.dlopen('user32')['GetWindowRgnBox'], [Fiddle::TYPE_LONG_LONG, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
    shown = kind.call(panel, region) != 0 ? region.unpack('l4') : nil
    inner = REAL.inside(panel)
    check 'Windows thật: thu gọn chỉ còn dải 44 điểm sát mép', dock.folded? && shown && shown[2] - shown[0] == 44 && inner[2] == REAL.rect(view)[2] && shown[3] - shown[1] == inner[3] - inner[1], [shown, inner]
    under = Fiddle::Function.new(Fiddle.dlopen('user32')['WindowFromPoint'], [Fiddle::TYPE_LONG_LONG], Fiddle::TYPE_LONG_LONG)
    point = [inner[0] + 60, inner[1] + 60].pack('l2').unpack1('q')
    check 'Windows thật: phần đã giấu không nhận chuột', under.call(point) != panel
    check 'Windows thật: thu gọn thì không còn thanh tiêu đề, viền', frame.call.zero?
    dock.fold(false)
    check 'Windows thật: mở ra thì lộ lại hết, có lại thanh tiêu đề', kind.call(panel, region).zero? && !dock.folded? && framed.positive? && frame.call == framed
    dock.side = 'free'
    check 'Windows thật: về tự do đúng chỗ cũ', REAL.rect(panel) == C::Store.settings['tray']['free']
    dock.close
    check 'Windows thật: đọc được tỉ lệ hiển thị và nút chuột', REAL.dpi(panel) >= 96 && [true, false].include?(REAL.mouse_down?)
    check 'Windows thật: biết chỗ nào nằm ngoài màn hình', REAL.on_screen?([0, 0, 100, 100]) && !REAL.on_screen?([90_000, 90_000, 90_100, 90_100])
    Fiddle::Function.new(Fiddle.dlopen('user32')['DestroyWindow'], [Fiddle::TYPE_LONG_LONG], Fiddle::TYPE_INT).call(main)
    check 'Windows thật: cửa sổ mất rồi thì biết là mất', !REAL.alive?(panel) && REAL.rect(panel).nil?
  end
end

fails = AiChatDockTest.run
# Cho test_xem_ui.cjs: hình cắt của cửa sổ trong suốt, để soi xem trang có vẽ ra ngoài chỗ được lộ không
File.write(ENV['VGD_HINH'], JSON.generate(AiChatDockTest.cuts)) if ENV['VGD_HINH']
puts fails.empty? ? 'TẤT CẢ ĐẠT' : "CÓ #{fails.size} LỖI"
exit(fails.empty? ? 0 : 1)
