# encoding: UTF-8
# SketchUp giả có hình học thật (mặt, đỉnh, phép dời), scene, mặt cắt, góc nhìn. Dùng chung cho test_solids.rb và test_survey.rb.
# Làm theo tài liệu Ruby API; chưa đối chiếu với SketchUp thật.

class Numeric
  def mm
    self / 25.4
  end

  def to_mm
    self * 25.4
  end
end

module Geom
  Vector3d = Struct.new(:x, :y, :z)
  Point3d = Struct.new(:x, :y, :z) do
    def transform(move)
      Point3d.new(*move.apply(to_a))
    end
  end

  # Ma trận 3 x 3 (cột là hướng trục) và điểm gốc
  class Transformation
    attr_reader :axes, :origin

    def initialize(point = nil, axes = [[1, 0, 0], [0, 1, 0], [0, 0, 1]])
      @origin = point ? point.to_a : [0, 0, 0]
      @axes = axes
    end

    # Xoay quanh trục Z rồi giãn theo từng trục
    def self.turn(degrees, at = [0, 0, 0], scale = [1, 1, 1])
      c = Math.cos(degrees * Math::PI / 180)
      s = Math.sin(degrees * Math::PI / 180)
      new(at, [[c * scale[0], s * scale[0], 0], [-s * scale[1], c * scale[1], 0], [0, 0, scale[2]]])
    end

    def turned(p)
      3.times.map { |i| 3.times.sum { |k| axes[k][i] * p[k] } }
    end

    def apply(p)
      turned(p).zip(origin).map(&:sum)
    end

    def inspect
      "#{origin} #{axes}"
    end

    def *(other)
      Transformation.new(apply(other.origin), other.axes.map { |a| turned(a) })
    end
  end
end

module Sketchup
  Layer = Struct.new(:name, :shown, :folder) do
    def visible?
      shown != false
    end

    def visible=(value)
      self.shown = value
    end

    def valid?
      true
    end
  end

  # Thuộc tính gắn vào món, scene
  module Marked
    def set_attribute(table, key, value)
      (@marked ||= {})[[table, key]] = value
    end

    def get_attribute(table, key, default = nil)
      (@marked ||= {}).fetch([table, key], default)
    end
  end

  class Camera
    attr_accessor :eye, :target, :up, :fov, :height, :aspect_ratio
    attr_writer :perspective

    def initialize(eye, target, up, perspective = true)
      @eye = eye
      @target = target
      @up = up
      @perspective = perspective
      @fov = 35.0
      @height = 100.0
      @aspect_ratio = 0.0
    end

    def perspective?
      @perspective
    end

    def state
      [eye.to_a, target.to_a, up.to_a, perspective?, perspective? ? fov : height]
    end
  end

  class View
    attr_accessor :camera

    def initialize
      @camera = Camera.new(Geom::Point3d.new(9, 9, 9), Geom::Point3d.new(0, 0, 0), Geom::Vector3d.new(0, 0, 1))
    end

    def vpwidth
      1600
    end

    def vpheight
      900
    end
  end

  class SectionPlane
    include Marked
    attr_accessor :name, :hidden
    attr_reader :place, :home

    def initialize(home, place)
      @home = home
      @place = place
    end

    def get_plane
      place
    end

    def hidden?
      hidden == true
    end

    def valid?
      home.include?(self)
    end

    def erase!
      home.delete(self)
    end
  end

  # Scene nhớ góc nhìn, mặt cắt, tag, kiểu hiển thị lúc tạo; chọn scene thì trả lại các thứ đó
  class Page
    include Marked
    attr_accessor :name
    attr_reader :camera, :section, :tags, :render

    def initialize(name, model)
      @name = name
      @camera = model.active_view.camera
      @section = model.entities.active_section_plane
      @tags = model.layers.map { |l| [l, l.visible?] }.to_h
      @render = model.rendering_options.dup
    end
  end

  class Pages < Array
    attr_accessor :model
    attr_reader :selected_page

    def add(name)
      self << Page.new(name, model)
      @selected_page = last
    end

    def erase(page)
      delete(page)
      @selected_page = nil if @selected_page.equal?(page)
    end

    def selected_page=(page)
      @selected_page = page
      model.active_view.camera = page.camera
      model.entities.active_section_plane = page.section
      page.tags.each { |tag, shown| tag.visible = shown }
      model.rendering_options.replace(page.render)
    end
  end
  Material = Struct.new(:name)
  Vertex = Struct.new(:position)
  Loop = Struct.new(:vertices)

  class << self
    attr_accessor :active_model
  end

  class Face
    attr_reader :holes
    attr_accessor :layer

    def initialize(home, vertices, holes = [])
      @home = home
      @vertices = vertices
      @holes = holes
      @layer = home.model.layers[0]
    end

    def vertices
      @vertices + holes.flatten
    end

    def loops
      [outer_loop] + holes.map { |h| Loop.new(h) }
    end

    def outer_loop
      Loop.new(@vertices)
    end

    def normal
      a, b, c = vertices.first(3).map { |v| v.position.to_a }
      Geom::Point3d.new(*VGD::ClaudeChat::Solids.cross(VGD::ClaudeChat::Solids.minus(b, a), VGD::ClaudeChat::Solids.minus(c, a)))
    end

    def reverse!
      @vertices = @vertices.reverse
    end

    # Đùn theo hướng mặt, chỉ dùng cho mặt nằm ngang
    def pushpull(height)
      up = normal.z.positive? ? height : -height
      top = vertices.map { |v| Vertex.new(Geom::Point3d.new(v.position.x, v.position.y, v.position.z + up)) }
      vertices.each_index { |i| k = (i + 1) % vertices.size; @home << Face.new(@home, [vertices[i], vertices[k], top[k], top[i]]) }
      @home << Face.new(@home, top)
    end
  end

  class Entities < Array
    attr_accessor :model

    def add_face(*points)
      points = points.first if points.size == 1
      face = Face.new(self, points.map { |p| Vertex.new(Geom::Point3d.new(*p.map(&:to_f))) })
      self << face
      face
    end

    # Mặt có lỗ, thêm cho test
    def add_holed(points, holes)
      vertices = ->(list) { list.map { |p| Vertex.new(Geom::Point3d.new(*p.map(&:to_f))) } }
      self << Face.new(self, vertices[points], holes.map(&vertices))
      last
    end

    attr_accessor :active_section_plane, :owner

    def add_section_plane(place)
      self << SectionPlane.new(self, place)
      last
    end

    def add_group
      add_instance(model.definitions.add('Group'), Geom::Transformation.new, 'Group')
    end

    def add_instance(definition, move, kind = 'ComponentInstance')
      item = Instance.new(model, definition, move, kind)
      item.parent = owner || model
      definition.instances << item
      self << item
      item
    end
  end

  class Bounds
    def initialize(points)
      @low, @high = VGD::ClaudeChat::Solids.limits(points.empty? ? [[0, 0, 0]] : points)
    end

    def width; @high[0] - @low[0]; end
    def height; @high[1] - @low[1]; end
    def depth; @high[2] - @low[2]; end

    def corner(i)
      Geom::Point3d.new(i[0].zero? ? @low[0] : @high[0], i[1].zero? ? @low[1] : @high[1], i[2].zero? ? @low[2] : @high[2])
    end
  end

  class Definition
    attr_reader :name, :entities, :instances

    def initialize(model, name)
      @name = name
      @entities = Entities.new.tap { |e| e.model = model; e.owner = self }
      @instances = []
    end

    def image?
      false
    end

    def points
      entities.flat_map { |e| e.is_a?(Face) ? e.vertices.map { |v| v.position.to_a } : !e.is_a?(Instance) ? [] : e.definition.points.map { |p| e.transformation.apply(p) } }
    end

    def bounds
      Bounds.new(points)
    end
  end

  class Instance
    include Marked
    attr_accessor :name, :transformation, :layer, :material, :hidden, :parent
    attr_reader :persistent_id, :definition, :typename

    def initialize(model, definition, move, kind)
      @definition = definition
      @transformation = move
      @typename = kind
      @name = ''
      @layer = model.layers[0]
      @persistent_id = model.next_id
    end

    def entities
      definition.entities
    end

    def hidden?
      hidden == true
    end

    def valid?
      true
    end

    def manifold?
      entities.grep(Face).size >= 4 && entities.grep(Instance).empty?
    end
  end

  class NamedList < Array
    def initialize(kind)
      super()
      @kind = kind
    end

    def [](key)
      key.is_a?(String) ? find { |i| i.name == key } : super
    end

    def add(name)
      self << @kind.new(name)
      last
    end
  end

  class Definitions < Array
    attr_accessor :model

    def add(name)
      self << Definition.new(model, name)
      last
    end
  end

  class Model
    attr_reader :entities, :definitions, :layers, :materials, :pages, :log, :active_view, :rendering_options, :options
    attr_accessor :selection, :active_path

    def initialize
      @definitions = Definitions.new.tap { |d| d.model = self }
      @entities = Entities.new.tap { |e| e.model = self }
      @layers = NamedList.new(Layer)
      @layers.add('Untagged')
      @materials = NamedList.new(Material)
      @pages = Pages.new.tap { |p| p.model = self }
      @active_view = View.new
      @rendering_options = { 'DisplaySectionCuts' => false, 'RenderMode' => 2 }
      @options = { 'PageOptions' => { 'ShowTransition' => true } }
      @selection = []
      @log = []
    end

    def next_id
      @id = @id.to_i + 1
    end

    def path
      ''
    end

    def start_operation(name, _fast)
      @log << name
      @before = [entities.dup, layers.dup, pages.dup]
    end

    def commit_operation
      @log << :commit
    end

    def abort_operation
      @log << :abort
      entities.replace(@before[0])
      layers.replace(@before[1])
      pages.replace(@before[2])
    end
  end
end
