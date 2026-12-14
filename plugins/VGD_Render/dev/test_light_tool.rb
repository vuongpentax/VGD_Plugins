# encoding: UTF-8
# Công cụ Đặt đèn trong SketchUp (ui/light_tool.rb, từ 0.20.0-beta.15) bằng SketchUp giả lập: chọn loại đèn (1, 2, 3),
# điểm và pháp tuyến dưới con trỏ (trong component, quay về phía máy ảnh), đặt đèn, báo khung Render, nút của tab Đèn.
# Chạy từ plugins/VGD_Render: ruby dev/test_light_tool.rb
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/core', __dir__)
$LOAD_PATH.unshift File.expand_path('../runtime/vgd_render/ui', __dir__)
require 'json'
require_relative 'render_sample_model'
require 'dialog'
require 'light_tool'

::GL_LINES = 1 unless defined?(::GL_LINES)

module UI
  @beeps = 0
  @boxes = []
  class << self
    attr_reader :beeps, :boxes
  end

  def self.beep
    @beeps += 1
  end

  def self.messagebox(text)
    @boxes << text
  end

  def self.start_timer(_seconds, _repeat, &_block)
    1
  end

  def self.stop_timer(_id); end
end

# Phần SketchUp mà công cụ gọi, chỉ cho test này.
module Geom
  class Vector3d
    def transform(t)
      m = t.to_a
      Vector3d.new(m[0] * x + m[4] * y + m[8] * z, m[1] * x + m[5] * y + m[9] * z, m[2] * x + m[6] * y + m[10] * z)
    end

    def reverse!
      @x, @y, @z = -x, -y, -z
      self
    end
  end

  class Point3d
    def offset(v, length)
      u = v.normalize
      Point3d.new(*to_a.zip([u.x, u.y, u.z]).map { |a, b| a + b * length })
    end
  end

  class BoundingBox
    attr_reader :items

    def initialize
      @items = []
    end

    def add(*items)
      @items.concat(items)
      self
    end
  end
end

module Sketchup
  @tool = :none
  @status = nil
  @vcb = []
  class << self
    attr_accessor :status_text, :tool
    attr_reader :vcb

    def vcb_label=(text)
      @vcb[0] = text
    end

    def vcb_value=(text)
      @vcb[1] = text
    end

    def active_model
      $model
    end
  end

  class InputPoint
    attr_accessor :face, :position, :transformation

    def pick(_view, x, y)
      hit = $hits[[x, y]]
      @face, @position, @transformation = hit || [nil, nil, nil]
    end

    def valid?
      !@position.nil?
    end
  end

  class Model
    def select_tool(tool)
      Sketchup.tool = tool
    end

    def bounds
      :model_bounds
    end
  end
end

$pass = 0
$fail = []
def check(name, ok)
  if ok
    $pass += 1
    puts "OK   #{name}"
  else
    $fail << name
    puts "FAIL #{name}"
  end
end

def near(a, b, eps = 1e-6)
  a.zip(b).all? { |x, y| (x - y).abs < eps }
end

FakeFace = Struct.new(:normal)
FakeCamera = Struct.new(:direction)

class FakeView
  attr_accessor :tooltip, :line_width, :drawing_color
  attr_reader :model, :camera, :drawn, :invalidated

  def initialize(model, direction)
    @model = model
    @camera = FakeCamera.new(direction)
    @drawn = []
    @invalidated = 0
  end

  def invalidate
    @invalidated += 1
  end

  def draw(mode, points)
    @drawn << [mode, points.map(&:to_a)]
  end

  def draw_points(points, *_args)
    @drawn << [:points, points.map(&:to_a)]
  end
end

class FakeDialog
  attr_reader :sent

  def initialize
    @sent = []
  end

  def visible?; true; end

  def execute_script(script)
    @sent << script.sub(/\AVGD\./, '')
  end

  def calls(name)
    @sent.select { |line| line.start_with?("#{name}(") }.map { |line| JSON.parse(line[name.size + 1..-2]) }
  end
end

LT = VGD::Render::LightTool
RL = VGD::Render::RenderLights
$model = SampleModel.build(chairs: 1)
view = FakeView.new($model, Geom::Vector3d.new(0, 0, -1)) # nhìn từ trên xuống
identity = Geom::Transformation.new
# Trần ở cao 100 inch, mặt có pháp tuyến hướng lên (phía sau, không thấy từ dưới) và hướng xuống.
rotated = Geom::Transformation.new([0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]) # quay 90° quanh Z
$hits = {
  [10, 10] => [FakeFace.new(Geom::Vector3d.new(0, 0, 2)), Geom::Point3d.new(10, 20, 30), identity],
  [20, 20] => [FakeFace.new(Geom::Vector3d.new(1, 0, 0)), Geom::Point3d.new(0, 0, 40), rotated],
  [30, 30] => [FakeFace.new(Geom::Vector3d.new(0, 0, -1)), Geom::Point3d.new(5, 5, 100), identity]
}

# --- Loại đèn
tool = LT.new
check 'mặc định: đèn rọi', tool.type == 'spot'
tool.activate
check 'bật công cụ: dòng trạng thái và ô Measurements', Sketchup.status_text.include?('đèn rọi') && Sketchup.vcb == ['Loại đèn', '2']
tool.onUserText('1', view)
check 'gõ 1: đèn điểm, nhớ cho lần sau', tool.type == 'point' && LT.last_type == 'point' && Sketchup.vcb[1] == '1' &&
                                       LT.new.type == 'point'
tool.onUserText('4', view)
check 'gõ 4: đèn dải (0.20.0-beta.29)', tool.type == 'strip' && Sketchup.vcb[1] == '4' && Sketchup.status_text.include?('4 đèn dải')
tool.onUserText('1', view)
tool.onUserText('9', view)
check 'gõ số lạ: kêu bíp, giữ loại', tool.type == 'point' && UI.beeps == 1
check 'loại do tab Đèn gửi: dùng loại đó', LT.new('rect').type == 'rect' && LT.new('lạ').type == 'point'

# --- Điểm và pháp tuyến
tool.onMouseMove(0, 10, 10, view)
check 'rê lên mặt: pháp tuyến quay về phía máy ảnh (mặt hướng lên, nhìn từ trên)', near(tool.target(view)[1].to_a, [0, 0, 1]) &&
                                                                                    view.tooltip == 'Đặt đèn điểm'
tool.draw(view)
check 'vẽ xem trước: vạch theo pháp tuyến dài 8 inch và điểm', view.drawn[0] == [GL_LINES, [[10, 20, 30], [10, 20, 38]]] && view.drawn[1][0] == :points
check 'vùng vẽ gồm model và vạch xem trước', tool.getExtents.items.first == :model_bounds && tool.getExtents.items.size == 3
under = FakeView.new($model, Geom::Vector3d.new(0, 0, 1)) # nhìn từ dưới lên
tool.onMouseMove(0, 10, 10, under)
check 'nhìn từ dưới: lật pháp tuyến xuống', near(tool.target(under)[1].to_a, [0, 0, -1])
tool.onMouseMove(0, 20, 20, view)
check 'mặt trong component quay: pháp tuyến theo phép biến đổi', near(tool.target(view)[1].to_a, [0, 1, 0])
tool.onMouseMove(0, 99, 99, view)
check 'rê ra ngoài: không xem trước', tool.target(view).nil? && view.tooltip == '' && (view.drawn.clear; tool.draw(view); view.drawn.empty?)

# --- Đặt đèn
count = $model.entities.to_a.size
tool.onLButtonDown(0, 99, 99, view)
check 'bấm ra ngoài: không đặt, nhắc trên dòng trạng thái', $model.entities.to_a.size == count && Sketchup.status_text.include?('Bấm lên một mặt')
tool.onUserText('2', view)
tool.onLButtonDown(0, 30, 30, under)
light = $model.entities.to_a.last
m = light.transformation.to_a
check 'bấm lên trần (nhìn từ dưới): thêm đèn rọi chiếu xuống, cách mặt 2 cm', $model.entities.to_a.size == count + 1 && RL.type_of(light) == 'spot' &&
                                                                         near(m[8, 3].map(&:-@), [0, 0, -1]) && near(m[12, 3], [5, 5, 100 - 0.02 / 0.0254])
check 'một thao tác Ctrl+Z được', $model.operations.last(2) == [[:start, 'VGD Render: thêm đèn'], [:commit]]

# --- Khung Render
D = VGD::Render::Dialog
dlg = FakeDialog.new
D.instance_variable_set(:@dlg, dlg)
D.render_mode(true)
D.send_render_model(true)
dlg.sent.clear
tool.onLButtonDown(0, 10, 10, view)
placed = $model.entities.to_a.last
check 'đặt khi khung Render mở: chọn đèn đó, gửi phần đổi ngay', dlg.calls('onRenderLightResult') == [{ 'pid' => placed.persistent_id }] &&
                                                             dlg.sent.any? { |line| line.start_with?('onRenderBegin') }
D.render_mode(false)
dlg.sent.clear
tool.onLButtonDown(0, 10, 10, view)
check 'đang ở sơ đồ: không gửi gì', dlg.sent.empty?
D.render_mode(true)
D.light_tool('type' => 'rect')
check 'nút Đặt trong SketchUp của tab Đèn: bật công cụ với loại đang chọn', Sketchup.tool.is_a?(LT) && Sketchup.tool.type == 'rect'
Sketchup.tool.onCancel(0, view)
check 'Esc: thoát công cụ', Sketchup.tool.nil?

def $model.start_operation(*_args)
  raise 'khóa'
end
tool.onLButtonDown(0, 10, 10, view)
check 'đặt lỗi: báo bằng hộp thoại, không vỡ công cụ', UI.boxes.last.to_s.start_with?('Không thêm được đèn')

puts
puts "#{$pass} đạt, #{$fail.size} lỗi"
exit($fail.empty? ? 0 : 1)
