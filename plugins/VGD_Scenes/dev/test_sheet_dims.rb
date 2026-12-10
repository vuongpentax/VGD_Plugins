# LayOut dimensions: what SheetBuilder asks LayOut to draw, against a fake LinearDimension (the real API is not available here).
module Geom; class Point2d; attr_reader :x, :y; def initialize(x, y); @x = x.to_f; @y = y.to_f; end; end; end unless defined?(Geom::Point2d)
module Layout
  class LinearDimension
    class << self; attr_accessor :flip_side; end
    attr_reader :from, :to, :height
    attr_accessor :auto_scale, :scale
    # Pretends the dimension line sits on the "right-hand" side of from->to for a positive height, or the opposite side when flip_side is set.
    def initialize(from, to, height); @from = from; @to = to; @height = height; end
    def start_offset_point
      dx = @to.x - @from.x
      dy = @to.y - @from.y
      length = Math.sqrt(dx * dx + dy * dy)
      sign = (self.class.flip_side ? -1.0 : 1.0) * (@height >= 0 ? 1.0 : -1.0)
      Geom::Point2d.new(@from.x + sign * -dy / length * @height.abs, @from.y + sign * dx / length * @height.abs)
    end
  end
end
class FakeDimDoc
  attr_reader :added
  def initialize; @added = []; end
  def add_entity(entity, _layer, _page); @added << entity; end
end

builder = VGD::Scenes::SheetBuilder
entry = { 'name' => 'S1', 'label' => 'FRONT', 'scale' => 20.0, 'x' => 15.0, 'y' => 15.0, 'w' => 145.0, 'h' => 95.0, 'extent_mm' => [2000.0, 1000.0] }
[false, true].each do |flip|
  Layout::LinearDimension.flip_side = flip
  doc = FakeDimDoc.new
  builder.add_dimensions(doc, :layer, :page, entry)
  assert(doc.added.length == 2, 'Two dimensions per view expected')
  doc.added.zip(%w[width height]).each do |dim, name|
    spec = VGD::Scenes::SheetLayout.dimensions(entry)[name]
    line = dim.start_offset_point
    outward = (line.x - dim.from.x) * spec['outward'][0] + (line.y - dim.from.y) * spec['outward'][1]
    assert(outward > 0, "#{name} dimension line must lie outside the object (flip=#{flip})")
    assert(dim.auto_scale == false && near(dim.scale, 1.0 / 20.0), 'Dimension must carry the viewport scale, not auto scale')
    assert(near(dim.height.abs, spec['offset'] / 25.4), 'Offset must be converted to inches')
  end
end
assert(VGD::Scenes::SheetLayout.dimensions(entry.merge('label' => 'ISO')).nil?, 'ISO view must get no dimension')
module Layout; class SketchUpModel; VECTOR_RENDER = 1; HYBRID_RENDER = 2; RASTER_RENDER = 3; end; end unless defined?(Layout::SketchUpModel)
assert([nil, 'vector', 'hybrid', 'raster', 'bogus'].map { |name| builder.render_mode(name) } == [1, 1, 2, 3, 1], 'Render mode must map vector/hybrid/raster and fall back to vector')
puts 'PASS: LayOut dimensions — two per view, outside the object whichever side LayOut offsets to, viewport scale, mm to inches, ISO skipped, render mode mapping'
