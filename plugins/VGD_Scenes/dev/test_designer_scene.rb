# Layout Designer 3D data (fake SketchUp model with fake faces): triangles in world mm, materials, hidden objects, limits.
s = VGD::Scenes
module Sketchup
  class ComponentInstance; attr_accessor :material; end
  class Face < Drawingelement
    attr_accessor :material, :back_material, :points, :uv
    def initialize(points, material = nil); super(); @points = points; @material = material; @uv = [0.25, 0.5]; end
    def mesh(_flags); FakeMesh.new(@points, @uv); end
  end
  class FakeMesh
    def initialize(points, uv); @points = points; @uv = uv; end
    def polygons; [(1..@points.length).to_a]; end
    def point_at(index); Geom::Point3d.new(@points[index - 1]); end
    def uv_at(_index, _front); Geom::Point3d.new(@uv[0], @uv[1], 1.0); end
  end
  class Material
    attr_accessor :color, :alpha, :texture
    def initialize(color); @color = Struct.new(:red, :green, :blue).new(*color); @alpha = 1.0; @texture = nil; end
  end
end
inch = 1.0 / 25.4
m = Sketchup::Model.new; Sketchup.active_model = m
cabinet = product(m, 1000 * inch, 600 * inch, 800 * inch, 'Tủ bếp')
wood = Sketchup::Material.new([200, 160, 120])
# A front face of 1000 x 800 mm in the y = 0 plane (a quad, so two triangles) and a hidden one.
quad = [[0, 0, 0], [1000 * inch, 0, 0], [1000 * inch, 0, 800 * inch], [0, 0, 800 * inch]]
cabinet.definition.entities << Sketchup::Face.new(quad, wood)
hidden = Sketchup::Face.new(quad); hidden.hidden = true; cabinet.definition.entities << hidden
m.selection.add(cabinet)
result = s::SectionSet.apply(m, 'views' => %w[FRONT ISO], 'sections' => [], 'options' => { 'paper' => 'A3_L' })
ids = result[:ids]

data = s::DesignerScene.scenes(m, ids)
assert(data['views'].keys.sort == ids.sort && data['geoms'].length == 1, 'Both scenes share one geometry (same object): ' + data['geoms'].keys.inspect)
geometry = data['geoms'].values.first
assert(geometry['triangles'] == 2 && geometry['parts'].length == 1 && !geometry['truncated'], "A quad is two triangles, the hidden face is left out: #{geometry['triangles']}")
positions = geometry['parts'][0]['positions']
assert(positions.length == 18 && positions.each_slice(3).all? { |x, y, z| x >= -0.01 && x <= 1000.01 && y.abs < 0.01 && z >= -0.01 && z <= 800.01 }, 'Positions must be world millimetres: ' + positions.inspect)
assert(geometry['bounds'] == [[0.0, 0.0, 0.0], [1000.0, 0.0, 800.0]], 'Bounds wrong: ' + geometry['bounds'].inspect)
assert(geometry['materials'] == [{ 'color' => [200, 160, 120], 'alpha' => 1.0, 'texture' => nil }] && geometry['parts'][0]['mats'] == [0, 0], 'Material wrong: ' + geometry['materials'].inspect)
view = data['views'][ids.first]
assert(view['camera']['eye'].length == 3 && view['camera']['up'].length == 3 && view['perspective'] == false || view['perspective'] == true, 'Camera must carry eye, target and up')
assert(view['camera']['eye'].all? { |v| v.is_a?(Numeric) }, 'Camera values are numbers in millimetres')

# The object moved by its own transformation: positions follow it.
cabinet.transformation = Geom::Transformation.translation(2000 * inch, 0, 0)
moved = s::DesignerScene.scenes(m, ids)['geoms'].values.first
assert(moved['bounds'][0][0] == 2000.0 && moved['bounds'][1][0] == 3000.0, 'The instance transformation must apply: ' + moved['bounds'].inspect)
cabinet.hidden = true
assert(s::DesignerScene.scenes(m, ids)['geoms'].values.first['triangles'] == 0, 'A hidden object draws nothing')
cabinet.hidden = false

# Limits: too many scenes, and a triangle budget.
rejects('too many scenes') { s::DesignerScene.scenes(m, (1..21).map(&:to_s)) }
small = s::DesignerScene.geometry(m, JSON.parse(data['geoms'].keys.first), 1)
assert(small['truncated'] && small['triangles'] == 1, 'The triangle budget must cut the geometry and say so')
# A scene that VGD did not make has no source: it is skipped, not an error.
other = m.pages.add('Scene ngoài')
assert(s::DesignerScene.scenes(m, [other.persistent_id.to_s])['views'].empty?, 'A scene without a recorded source is left out')
# Designer.handle answers the geometry request.
answer = s::Designer.handle(JSON.generate('action' => 'geometry', 'model' => m.object_id.to_s, 'ids' => ids))
assert(answer[:success] && answer[:views].length == 2 && answer[:geoms].length == 1, 'The dialog request must be answered')
puts 'PASS: designer 3D data — world mm triangles, shared geometry per object, materials, hidden objects, instance transform, triangle budget, scenes without source skipped'
