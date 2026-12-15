# encoding: UTF-8
# SketchUp giả lập tối thiểu cho test ModelExport (chỉ những gì exporter gọi). Không dùng trong plugin.
module Geom
  class Vector3d
    attr_reader :x, :y, :z

    def initialize(x, y, z)
      @x, @y, @z = x.to_f, y.to_f, z.to_f
    end

    def to_a; [x, y, z]; end
    def dot(o); x * o.x + y * o.y + z * o.z; end
    def cross(o); Vector3d.new(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x); end
    def length; Math.sqrt(dot(self)); end

    def normalize
      l = length
      Vector3d.new(x / l, y / l, z / l)
    end

    # Như SketchUp: hai trục vuông góc với vector, rồi chính vector.
    def axes
      helper = z.abs < 0.9 ? Vector3d.new(0, 0, 1) : Vector3d.new(1, 0, 0)
      xa = helper.cross(self).normalize
      [xa, cross(xa).normalize, normalize]
    end
  end

  class Point3d
    def initialize(x, y, z)
      @v = [x.to_f, y.to_f, z.to_f]
    end

    def to_a; @v.dup; end
  end

  # Như SketchUp: Transformation.new(gốc, trục z) chọn trục x, y theo quy tắc trục tùy ý (arbitrary axis).
  def self.arbitrary_axes(z)
    z = z.normalize
    helper = z.x.abs < 1.0 / 64 && z.y.abs < 1.0 / 64 ? Vector3d.new(0, 1, 0) : Vector3d.new(0, 0, 1)
    x = helper.cross(z).normalize
    [x, z.cross(x).normalize, z]
  end

  class Transformation
    def self.translation(x, y, z)
      new([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1])
    end

    def self.mirror_x(x)
      new([-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, 0, 0, 1])
    end

    def initialize(values = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], zaxis = nil)
      if values.is_a?(Point3d)
        x, y, z = zaxis ? Geom.arbitrary_axes(zaxis) : [[1, 0, 0], [0, 1, 0], [0, 0, 1]] # chỉ gốc: dời
        values = x.to_a + [0] + y.to_a + [0] + z.to_a + [0] + values.to_a + [1]
      end
      @values = values
    end

    def to_a; @values.dup; end
  end
end

require_relative 'fake_observers'

module Sketchup
  @defaults = {}
  def self.read_default(section, key, default = nil)
    @defaults.fetch([section, key], default)
  end

  def self.write_default(section, key, value)
    @defaults[[section, key]] = value
  end

  # Danh sách observer đã gắn (LiveSync gắn / gỡ, test gọi thẳng hàm của observer để giả lập SketchUp báo).
  module Observable
    def observers
      @observers ||= []
    end

    def add_observer(observer)
      observers << observer
      true
    end

    def remove_observer(observer)
      observers.delete(observer) ? true : false
    end
  end

  class Layer
    @@next_id = 5000
    attr_accessor :visible, :folder
    attr_reader :entityID

    def initialize(visible = true)
      @entityID = (@@next_id += 1)
      @visible = visible
      @folder = nil
    end

    def visible?; @visible; end
  end

  DEFAULT_LAYER = Layer.new

  class Color
    attr_reader :red, :green, :blue

    def initialize(r, g, b)
      @red, @green, @blue = r, g, b
    end
  end

  class Texture
    attr_reader :filename, :width, :height, :image_width, :image_height

    # Cỡ ảnh đọc từ đầu file PNG (khác thì 100 x 100); cỡ ô mặc định 1 m như SketchUp đặt theo ảnh (đủ cho test).
    def initialize(filename, bytes)
      @filename = filename
      @bytes = bytes
      png = bytes.to_s.b
      @image_width, @image_height = png.start_with?("\x89PNG".b) && png.size >= 24 ? png[16, 8].unpack('NN') : [100, 100]
      @width = @height = 39.37
    end

    def size=(value)
      @width, @height = value
    end

    def write(path)
      File.binwrite(path, @bytes)
      true
    end
  end

  class Material
    @@next_id = 1
    attr_reader :entityID, :color, :alpha, :texture, :display_name, :name, :persistent_id

    def initialize(name, rgb, alpha: 1.0, texture: nil, pid: nil)
      @entityID = (@@next_id += 1)
      @persistent_id = pid || @entityID + 100
      @display_name = name
      @name = name
      @color = Color.new(*rgb)
      @alpha = alpha
      @texture = texture
    end

    def color=(value)
      @color = value
    end

    # Như SketchUp: gán đường dẫn ảnh; file không có thì không đổi.
    def texture=(path)
      @texture = Texture.new(File.basename(path), File.binread(path)) if File.exist?(path)
    end
  end

  class Edge
    def initialize(smooth)
      @smooth = smooth
    end

    def smooth?; @smooth; end
    def soft?; false; end
  end

  # Lưới của một mặt: đa giác lồi (quạt), điểm 1-based như SketchUp.
  class PolygonMesh
    def initialize(points, normal)
      @points = points
      @normal = normal
    end

    def count_points; @points.size; end
    def point_at(i); Geom::Point3d.new(*@points[i - 1]); end
    def normal_at(_i); @normal; end

    def uv_at(i, _front)
      p = @points[i - 1]
      Geom::Point3d.new(p[0] / 10.0, p[1] / 10.0, 1.0)
    end

    def polygons
      (2...@points.size).map { |k| [1, -k, k + 1] } # chỉ số âm = cạnh ẩn, exporter lấy trị tuyệt đối
    end
  end

  class Face
    attr_accessor :material, :back_material, :hidden, :layer
    attr_reader :normal, :mesh_calls

    def initialize(points, normal, smooth: false)
      @points = points
      @normal = Geom::Vector3d.new(*normal)
      @smooth = smooth
      @layer = DEFAULT_LAYER
      @hidden = false
      @mesh_calls = []
    end

    def hidden?; @hidden; end
    def edges; [Edge.new(@smooth)]; end

    def mesh(flags)
      @mesh_calls << flags
      PolygonMesh.new(@points, @normal)
    end
  end

  class Entities
    include Enumerable
    include Observable
    attr_accessor :parent

    def initialize(items = [], parent = nil)
      @items = items
      @parent = parent
    end

    def delete(item)
      @items.delete(item)
    end

    def <<(item)
      @items << item
      item.parent_entities = self if item.respond_to?(:parent_entities=)
      self
    end

    def each(&block)
      @items.each(&block)
    end

    def add_instance(definition, transformation)
      instance = ComponentInstance.new(definition, transformation)
      self << instance
      instance
    end

    def add_face(points)
      face = Face.new(points.map(&:to_a), [0, 0, 1])
      @items << face
      face
    end
  end

  # Thuộc tính của entity (get / set / delete_attribute), như Sketchup::Entity.
  module Attributes
    def attribute_store
      @attribute_store ||= {}
    end

    def get_attribute(dict, key, default = nil)
      attribute_store.fetch([dict, key], default)
    end

    def set_attribute(dict, key, value)
      attribute_store[[dict, key]] = value
    end

    def delete_attribute(dict, key)
      attribute_store.delete([dict, key])
    end

    def deleted?
      @deleted ? true : false
    end
  end

  class ComponentDefinition
    @@next_id = 1000
    include Attributes
    attr_reader :entityID, :entities, :name

    def initialize(name, items = [])
      @entityID = (@@next_id += 1)
      @name = name
      @entities = Entities.new(items, self)
    end
  end

  class ComponentInstance
    include Attributes
    @@next_pid = 5000
    attr_accessor :material, :hidden, :layer, :name, :parent_entities
    attr_reader :definition, :transformation, :persistent_id

    def initialize(definition, transformation, name: '')
      @definition = definition
      @transformation = transformation
      @name = name
      @layer = DEFAULT_LAYER
      @hidden = false
      @persistent_id = (@@next_pid += 1)
    end

    def hidden?; @hidden; end

    def erase!
      @parent_entities.delete(self) if @parent_entities
      @deleted = true
    end
  end

  class Group < ComponentInstance; end

  class Camera
    attr_reader :fov

    def initialize(eye = [100, -200, 60], target = [0, 0, 20], fov: 35.0, perspective: true)
      @eye, @target, @fov, @perspective = eye, target, fov, perspective
    end

    def eye; Geom::Point3d.new(*@eye); end
    def target; Geom::Point3d.new(*@target); end
    def up; Geom::Vector3d.new(0, 0, 1); end
    def perspective?; @perspective; end
    def fov_is_height?; true; end
  end

  # Scene (trang) của SketchUp: tên, có lưu camera không, camera.
  class Page
    include Attributes
    attr_accessor :name, :camera

    def initialize(name, camera = Camera.new, use_camera: true)
      @name, @camera, @use_camera = name, camera, use_camera
    end

    def use_camera?; @use_camera; end
  end

  class View
    include Observable
    attr_writer :camera
    def camera; @camera || Camera.new; end
  end

  # Bộ sưu tập (definitions, materials, layers) có observer.
  class Collection
    include Enumerable
    include Observable

    def initialize(items)
      @items = items
    end

    def each(&block)
      @items.each(&block)
    end

    def to_a
      @items.dup
    end

    def <<(item)
      @items << item
      self
    end

    def delete(item)
      @items.delete(item)
    end

    # Như DefinitionList#add (chỉ dùng cho model.definitions).
    def add(name)
      definition = ComponentDefinition.new(name)
      @items << definition
      definition
    end
  end

  # Như Sketchup::ShadowInfo: đọc bằng [] (Latitude, Longitude, TZOffset, NorthAngle, City, Country, ShadowTime,
  # SunDirection), gắn observer (onShadowInfoChanged). Mặc định: Boulder (Colorado), như model mới của SketchUp.
  class ShadowInfo
    include Observable

    def initialize(values = {})
      @values = {
        'Latitude' => 40.01, 'Longitude' => -105.28, 'TZOffset' => -7.0, 'NorthAngle' => 0.0,
        'City' => 'Boulder', 'Country' => 'USA', 'ShadowTime' => Time.utc(2002, 11, 8, 13, 30),
        'SunDirection' => Geom::Vector3d.new(-0.3, -0.6, 0.74)
      }.merge(values)
    end

    def [](key)
      @values[key]
    end

    def []=(key, value)
      @values[key] = value
    end
  end

  class Selection < Array
    def observers
      @observers ||= []
    end

    def add_observer(observer)
      observers << observer
      true
    end

    def remove_observer(observer)
      observers.delete(observer)
      true
    end
  end

  class Model
    include Observable
    attr_reader :entities, :active_view

    def initialize(items = [])
      @entities = Entities.new(items, self)
      items.each { |item| item.parent_entities = @entities if item.respond_to?(:parent_entities=) }
      @active_view = View.new
    end

    def find_entity_by_persistent_id(pid)
      find_pid(@entities, pid)
    end

    # Vùng chọn (Sketchup::Selection chỉ cần to_a ở đây): mảng thường, thêm observer như Sketchup::Selection.
    def selection
      @selection ||= Selection.new
    end

    # Mọi định nghĩa có trong cây (tính khi gọi, như model.definitions của SketchUp).
    def definitions
      @definitions ||= Collection.new(collect_definitions(@entities, []))
    end

    def materials
      @materials ||= Collection.new([])
    end

    def layers
      @layers ||= Collection.new([DEFAULT_LAYER])
    end

    def pages
      @pages ||= Collection.new([])
    end

    def shadow_info
      @shadow_info ||= ShadowInfo.new
    end

    def georeferenced?
      @georeferenced ? true : false
    end

    attr_writer :georeferenced

    # Thuộc tính model và thao tác (Ctrl+Z): ghi lại để test kiểm tra số lần mở / chốt / hủy.
    def attributes
      @attributes ||= {}
    end

    def get_attribute(dict, key, default = nil)
      attributes.fetch([dict, key], default)
    end

    def set_attribute(dict, key, value)
      attributes[[dict, key]] = value
    end

    def delete_attribute(dict, key)
      attributes.delete([dict, key])
    end

    # Như Sketchup::AttributeDictionary: chỉ cần keys (nil khi mục chưa có).
    def attribute_dictionary(dict, _create = false)
      keys = attributes.keys.select { |d, _k| d == dict }.map(&:last)
      keys.empty? ? nil : Struct.new(:keys).new(keys)
    end

    def operations
      @operations ||= []
    end

    def start_operation(name, _disable_ui = false, *_transparent)
      operations << [:start, name]
      true
    end

    def commit_operation
      operations << [:commit]
      true
    end

    def abort_operation
      operations << [:abort]
      true
    end

    private

    def find_pid(entities, pid)
      entities.each do |entity|
        next unless entity.is_a?(ComponentInstance)
        return entity if entity.persistent_id == pid
        found = find_pid(entity.definition.entities, pid)
        return found if found
      end
      nil
    end

    def collect_definitions(entities, found)
      entities.each do |entity|
        next unless entity.is_a?(ComponentInstance)
        next if found.include?(entity.definition)
        found << entity.definition
        collect_definitions(entity.definition.entities, found)
      end
      found
    end
  end

  # Hộp chữ nhật gồm 6 mặt (tọa độ inch, gốc ở 0).
  def self.box_faces(w, d, h)
    [
      Face.new([[0, 0, 0], [0, d, 0], [w, d, 0], [w, 0, 0]], [0, 0, -1]),
      Face.new([[0, 0, h], [w, 0, h], [w, d, h], [0, d, h]], [0, 0, 1]),
      Face.new([[0, 0, 0], [w, 0, 0], [w, 0, h], [0, 0, h]], [0, -1, 0]),
      Face.new([[0, d, 0], [0, d, h], [w, d, h], [w, d, 0]], [0, 1, 0]),
      Face.new([[0, 0, 0], [0, 0, h], [0, d, h], [0, d, 0]], [-1, 0, 0]),
      Face.new([[w, 0, 0], [w, d, 0], [w, d, h], [w, 0, h]], [1, 0, 0])
    ]
  end
end
