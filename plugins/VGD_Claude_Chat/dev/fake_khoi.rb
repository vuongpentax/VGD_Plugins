# encoding: UTF-8
# Thêm cho fake_hinh.rb phần cộng trừ khối thật (cây BSP trên các mặt phẳng), vòng tròn, đùn theo mọi hướng, tách component, thể tích.
# Tên hàm và ý nghĩa theo tài liệu Ruby API: a.trim(b) trả về b đã bị a cắt, a còn nguyên; hai khối đều phải kín.
# Mặt do phép cắt tạo ra bị chia nhỏ hơn SketchUp thật, nên khối kín được xét bằng tổng véc tơ diện tích.
require_relative 'fake_hinh'

module Bsp
  EPS = 1e-6
  V = VGD::ClaudeChat::Solids rescue nil

  def self.v
    VGD::ClaudeChat::Solids
  end

  Poly = Struct.new(:points, :normal, :w) do
    def self.make(points)
      normal = VGD::ClaudeChat::Shape.normal(points)
      normal && new(points, normal, Bsp.v.dot(normal, points[0]))
    end

    def flip
      Poly.new(points.reverse, normal.map(&:-@), -w)
    end
  end

  class Node
    attr_accessor :polys, :front, :back, :normal, :w

    def initialize(list = [])
      @polys = []
      build(list) if list.any?
    end

    def invert
      @polys.map!(&:flip)
      @normal = @normal&.map(&:-@)
      @w = -@w if @w
      front&.invert
      back&.invert
      @front, @back = back, front
      self
    end

    def clip(list)
      return list unless normal

      f = []
      b = []
      list.each { |p| cut(p, f, b, f, b) }
      f = front.clip(f) if front
      (back ? f + back.clip(b) : f)
    end

    def clip_to(other)
      @polys = other.clip(@polys)
      front&.clip_to(other)
      back&.clip_to(other)
      self
    end

    def all
      @polys + (front ? front.all : []) + (back ? back.all : [])
    end

    def build(list)
      return if list.empty?

      @normal ||= list[0].normal
      @w ||= list[0].w
      f = []
      b = []
      list.each { |p| cut(p, @polys, @polys, f, b) }
      (@front ||= Node.new).build(f) if f.any?
      (@back ||= Node.new).build(b) if b.any?
    end

    def cut(poly, same, against, f, b)
      far = poly.points.map { |p| Bsp.v.dot(normal, p) - w }
      kinds = far.map { |d| d > EPS ? 1 : d < -EPS ? 2 : 0 }
      case kinds.reduce(:|)
      when 0 then (Bsp.v.dot(normal, poly.normal).positive? ? same : against) << poly
      when 1 then f << poly
      when 2 then b << poly
      else
        fs = []
        bs = []
        poly.points.each_index do |i|
          j = (i + 1) % poly.points.size
          a, c = poly.points.values_at(i, j)
          fs << a unless kinds[i] == 2
          bs << a unless kinds[i] == 1
          next unless (kinds[i] | kinds[j]) == 3

          t = far[i] / (far[i] - far[j])
          at = a.zip(c).map { |u, x| u + (x - u) * t }
          fs << at
          bs << at
        end
        f << Poly.new(fs, poly.normal, poly.w) if fs.size >= 3
        b << Poly.new(bs, poly.normal, poly.w) if bs.size >= 3
      end
    end
  end

  def self.minus(a, b)
    a = Node.new(a).invert
    b = Node.new(b)
    a.clip_to(b)
    b.clip_to(a).invert
    b.clip_to(a).invert
    a.build(b.all)
    a.invert.all
  end

  def self.plus(a, b)
    a = Node.new(a)
    b = Node.new(b)
    a.clip_to(b)
    b.clip_to(a).invert
    b.clip_to(a).invert
    a.build(b.all)
    a.all
  end

  def self.volume(list)
    list.sum { |p| (1...p.points.size - 1).sum { |i| v.dot(p.points[0], v.cross(p.points[i], p.points[i + 1])) } } / 6.0
  end

  def self.closed?(list)
    areas = list.map { |p| (1...p.points.size - 1).map { |i| v.cross(v.minus(p.points[i], p.points[0]), v.minus(p.points[i + 1], p.points[0])) }.reduce { |a, b| v.plus(a, b) } }
    whole = areas.sum { |a| v.length(a) }
    list.size >= 4 && v.length(areas.reduce { |a, b| v.plus(a, b) }) < whole * 1e-6
  end
end

module Geom
  class Transformation
    def self.translation(way)
      new(way)
    end

    def self.scaling(point, x, y, z)
      new([point.x * (1 - x), point.y * (1 - y), point.z * (1 - z)], [[x, 0, 0], [0, y, 0], [0, 0, z]])
    end

    def self.rotation(point, way, angle)
      m = Bsp.v
      k = m.unit(way.to_a)
      axes = [[1, 0, 0], [0, 1, 0], [0, 0, 1]].map do |a|
        m.plus(m.plus(a.map { |n| n * Math.cos(angle) }, m.cross(k, a).map { |n| n * Math.sin(angle) }), k.map { |n| n * m.dot(k, a) * (1 - Math.cos(angle)) })
      end
      turn = new(nil, axes)
      new(m.minus(point.to_a, turn.apply(point.to_a)), axes)
    end

    def inverse
      m = Bsp.v
      a, b, c = axes
      det = m.dot(a, m.cross(b, c)).to_f
      rows = [m.cross(b, c), m.cross(c, a), m.cross(a, b)].map { |r| r.map { |n| n / det } }
      back = Transformation.new(nil, rows.transpose)
      Transformation.new(back.apply(origin).map(&:-@), rows.transpose)
    end
  end
end

module Sketchup
  FakeEdge = Struct.new(:home, :start, :end, :layer, :soft, :smooth) do
    def typename
      'Edge'
    end

    def equal_points
      [start, self.end].map { |v| v.position.to_a }
    end
  end

  class Face
    def typename
      'Face'
    end

    def normal
      Geom::Vector3d.new(*VGD::ClaudeChat::Shape.normal(@vertices.map { |v| v.position.to_a }))
    end

    def poly
      Bsp::Poly.make(@vertices.map { |v| v.position.to_a.map(&:to_f) })
    end

    # Đùn theo hướng mặt, dương là theo hướng mặt đang quay
    def pushpull(height)
      raise 'mặt có lỗ' if holes.any?

      way = normal.to_a.map { |n| n * height }
      list = @vertices.dup
      list.reverse! if height.positive?
      # Mặt đáy phải quay ra ngoài khối
      @vertices = list
      base = list.map { |v| v.position.to_a }
      top = base.map { |p| Bsp.v.plus(p, way) }
      faces = [top.reverse]
      base.each_index { |i| k = (i + 1) % base.size; faces << [base[k], base[i], top[i], top[k]] }
      faces.each { |points| @home << Face.new(@home, points.map { |p| Vertex.new(Geom::Point3d.new(*p)) }) }
    end
  end

  class Entities
    def add_circle(centre, way, radius, sides)
      m = Bsp.v
      k = m.unit(way.to_a)
      u = m.unit(m.cross(k, k[2].abs < 0.9 ? [0, 0, 1] : [1, 0, 0]))
      w = m.cross(k, u)
      points = (0...sides).map { |i| t = 2 * Math::PI * i / sides; m.plus(centre.to_a, m.plus(u.map { |n| n * radius * Math.cos(t) }, w.map { |n| n * radius * Math.sin(t) })) }
      @ring = points
      points.each_index.map { |i| FakeEdge.new(self, Vertex.new(Geom::Point3d.new(*points[i])), Vertex.new(Geom::Point3d.new(*points[(i + 1) % sides]))) }
    end

    alias add_face_of_points add_face
    def add_face(*points)
      points = points.first if points.size == 1
      points = points.map { |e| e.start.position } if points.first.is_a?(FakeEdge)
      add_face_of_points(*points.map(&:to_a))
    end

    def erase_entities(list)
      list.each { |e| delete_if { |i| i.equal?(e) } }
    end

    # Lấy hình của khối vào, mỗi đoạn của mặt là một cạnh. Cạnh nằm giữa hai mặt thẳng hàng thì bỏ qua cho gọn
    def take(polys)
      polys.each { |p| self << Face.new(self, p.points.map { |q| Vertex.new(Geom::Point3d.new(*q)) }) }
      polys.flat_map { |p| p.points.each_index.map { |i| [p.points[i], p.points[(i + 1) % p.points.size]] } }.uniq { |pair| pair.map { |q| q.map { |n| n.round(4) } }.sort }.each do |a, b|
        self << FakeEdge.new(self, Vertex.new(Geom::Point3d.new(*a)), Vertex.new(Geom::Point3d.new(*b)))
      end
    end
  end

  class Definition
    def polys(move = Geom::Transformation.new)
      mirrored = Bsp.v.dot(move.axes[0], Bsp.v.cross(move.axes[1], move.axes[2])).negative?
      entities.grep(Face).map(&:poly).compact.map do |p|
        points = p.points.map { |q| move.apply(q) }
        Bsp::Poly.make(mirrored ? points.reverse : points)
      end.compact
    end
  end

  class Instance
    attr_accessor :locked

    def locked?
      locked == true
    end

    def manifold?
      entities.none? { |e| e.is_a?(Instance) } && Bsp.closed?(definition.polys)
    end

    def volume
      manifold? ? Bsp.volume(definition.polys(transformation)).abs : -1.0
    end

    def transform!(move)
      self.transformation = move * transformation
    end

    def home
      parent.entities
    end

    def erase!
      definition.instances.delete_if { |i| i.equal?(self) }
      home.erase_entities([self])
      @erased = true
    end

    def valid?
      @erased != true
    end

    def make_unique
      return self if definition.instances.size < 2

      old = definition
      old.instances.delete_if { |i| i.equal?(self) }
      @definition = model.definitions.add("#{old.name}#1")
      @definition.instances << self
      old.entities.each do |e|
        case e
        when Instance then @definition.entities.add_instance(e.definition, e.transformation, e.typename).tap { |i| i.name = e.name; i.layer = e.layer }
        when Face then @definition.entities << Face.new(@definition.entities, e.outer_loop.vertices, e.holes)
        else @definition.entities << e.dup
        end
      end
      self
    end

    attr_reader :model

    def explode
      place = home
      place.take(definition.polys(transformation))
      definition.entities.grep(Instance).each { |e| place.add_instance(e.definition, transformation * e.transformation, e.typename) }
      erase!
      true
    end

    def trim(other)
      return unless manifold? && other.manifold?

      other.replaced(Bsp.minus(other.definition.polys(other.transformation), definition.polys(transformation)))
    end

    def union(other)
      return unless manifold? && other.manifold?

      result = replaced(Bsp.plus(definition.polys(transformation), other.definition.polys(other.transformation)))
      other.erase!
      result
    end

    def replaced(polys)
      result = home.add_group
      result.entities.take(polys)
      erase!
      result
    end
  end

  class Instance
    alias start_with initialize
    def initialize(model, *rest)
      @model = model
      start_with(model, *rest)
    end
  end

  # Huỷ thao tác thì trả lại cả hình bên trong các định nghĩa, để kiểm được là không để lại gì
  class Model
    alias start_flat start_operation
    def start_operation(name, fast)
      @deep = definitions.map { |d| [d, d.entities.dup, d.instances.dup, d.entities.grep(Instance).map { |i| [i, keep(i)] }] }
      @kept = entities.grep(Instance).map { |i| [i, keep(i)] }
      @lists = [definitions.dup, materials.dup]
      start_flat(name, fast)
    end

    alias abort_flat abort_operation
    def abort_operation
      abort_flat
      definitions.replace(@lists[0])
      @deep.each do |d, inside, copies, items|
        d.entities.replace(inside)
        d.instances.replace(copies)
        items.each { |i, facts| restore(i, facts) }
      end
      @kept.each { |i, facts| restore(i, facts) }
    end

    KEPT = %i[@name @transformation @layer @material @definition @erased].freeze

    def keep(item)
      KEPT.map { |k| [k, item.instance_variable_get(k)] }.to_h
    end

    def restore(item, facts)
      facts.each { |k, v| item.instance_variable_set(k, v) }
    end
  end
end
