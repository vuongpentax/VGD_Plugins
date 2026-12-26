# encoding: UTF-8
# LayOut giả cho test: file .layout là gói zip thật (có bản .skp nhúng), đối tượng trả bản sao kiểu và chữ, layer và đối tượng khoá thì báo lỗi.
# Tên hàm và ý nghĩa theo tài liệu LayOut Ruby API. Cần nạp store, office, mcpb của plugin trước.
module Geom
  Point2d = Struct.new(:x, :y)
  Vector2d = Struct.new(:x, :y)
  class Bounds2d
    attr_reader :upper_left, :width, :height

    def initialize(x, y, width, height)
      @upper_left = Point2d.new(x.to_f, y.to_f)
      @width = width.to_f
      @height = height.to_f
    end

    def moved(way)
      Bounds2d.new(upper_left.x + way.x, upper_left.y + way.y, width, height)
    end
  end
  Transformation2d = Struct.new(:way) do
    def self.translation(way)
      new(way)
    end
  end
end

module Layout
  class LockedEntityError < ArgumentError; end
  class LockedLayerError < ArgumentError; end

  def self.copy(thing)
    Marshal.load(Marshal.dump(thing))
  end

  class PageInfo
    RESOLUTION_HIGH = 3
    attr_accessor :width, :height, :output_resolution, :display_resolution
  end

  class Style
    %w[DIMENSION_START_EXTENSION_LINE DIMENSION_END_EXTENSION_LINE DIMENSION_LINE DIMENSION_TEXT ARROW_SLASH_RIGHT ARROW_FILLED_CIRCLE ARROW_FILLED_TRIANGLE ARROW_OPEN_ARROW_90 ARROW_NONE].each_with_index { |n, i| const_set(n, i + 10) }
    attr_accessor :font_size, :font_family, :stroke_width, :start_arrow_type, :end_arrow_type, :start_arrow_size
    attr_reader :end_arrow_size

    def initialize(**facts)
      facts.each { |k, v| instance_variable_set("@#{k}", v) }
      @subs = {}
    end

    def end_arrow_size=(size)
      raise ArgumentError, 'arrow size' if size < 0.25

      @end_arrow_size = size
    end

    def get_sub_style(type)
      Layout.copy(@subs[type])
    end

    def set_sub_style(type, style)
      @subs[type] = Layout.copy(style)
    end
  end

  class Layer
    attr_accessor :locked, :shared, :name

    def initialize(name, shared = false)
      @name = name
      @shared = shared
    end

    def locked?
      @locked == true
    end
  end
  LayerInstance = Struct.new(:definition)

  class Entity
    attr_accessor :layer, :group, :locked, :id
    attr_reader :bounds

    def locked?
      @locked == true
    end

    def locked=(value)
      raise LockedLayerError, 'layer locked' if layer&.locked?

      @locked = value
    end

    def ==(other)
      other.is_a?(Entity) && id == other.id
    end

    def layer_instance
      is_a?(Group) ? nil : LayerInstance.new(layer)
    end

    def on_shared_layer?
      !layer.nil? && layer.shared == true
    end

    def style
      Layout.copy(@style)
    end

    def style=(style)
      change!
      @style = Layout.copy(style)
    end

    def transform!(move)
      change!
      @bounds = @bounds.moved(move.way)
    end

    def change!
      raise LockedLayerError, 'layer locked' if layer&.locked?
      raise LockedEntityError, 'entity locked' if locked? || group&.locked?
    end
  end

  class Group < Entity
    attr_reader :entities

    def initialize(entities)
      @entities = entities
      entities.each { |e| e.group = self }
    end
  end

  class Path < Entity
    attr_reader :start_point, :end_point

    def initialize(a, b)
      @start_point = a
      @end_point = b
      @bounds = Geom::Bounds2d.new([a.x, b.x].min, [a.y, b.y].min, (a.x - b.x).abs, (a.y - b.y).abs)
    end
  end

  class FormattedText < Entity
    attr_reader :plain_text

    def initialize(text, bounds, style = Style.new(font_size: 12.0, font_family: 'Arial'))
      @plain_text = text
      @bounds = bounds
      @style = style
    end

    def display_text(page = nil)
      plain_text.sub('<PageName>', page ? page.name : '?').sub('<FileName>', $layout_file.to_s)
    end

    # Như LayOut thật: thay chữ là mất cỡ chữ và font
    def plain_text=(text)
      raise ArgumentError, 'empty' if text.empty?

      change!
      @plain_text = text
      @style = Style.new(font_size: 12.0, font_family: 'Arial')
    end

    def apply_style(style)
      change!
      @style = Layout.copy(style)
    end

    def style(_from = 0, _count = 1)
      Layout.copy(@style)
    end
  end

  class Label < Entity
    def initialize(text, from, to)
      @text = text
      @line = Path.new(from, to)
      @bounds = text.bounds
    end

    def text
      Layout.copy(@text)
    end

    def text=(text)
      change!
      @text = Layout.copy(text)
      @bounds = text.bounds
    end

    def leader_line
      Layout.copy(@line)
    end

    def leader_line=(line)
      change!
      @line = Layout.copy(line)
    end

    def transform!(move)
      super
      @text = FormattedText.new(@text.plain_text, @text.bounds.moved(move.way), @text.style)
      a, b = [@line.start_point, @line.end_point].map { |p| Geom::Point2d.new(p.x + move.way.x, p.y + move.way.y) }
      @line = Path.new(a, b)
    end
  end

  class LinearDimension < Entity
    attr_reader :offsets

    def initialize(words, bounds, overshoot = 7.0)
      @words = words
      @bounds = bounds
      @offsets = [0.1, 0.1]
      @style = Style.new
      [Style::DIMENSION_START_EXTENSION_LINE, Style::DIMENSION_END_EXTENSION_LINE].each { |t| @style.set_sub_style(t, Style.new(end_arrow_size: overshoot, stroke_width: 0.5)) }
      @style.set_sub_style(Style::DIMENSION_LINE, Style.new(stroke_width: 0.5, end_arrow_size: 4.0, end_arrow_type: Style::ARROW_FILLED_TRIANGLE))
      @style.set_sub_style(Style::DIMENSION_TEXT, Style.new(font_size: 10.0, font_family: 'Arial'))
    end

    def text
      FormattedText.new(@words, bounds)
    end

    def start_offset_length=(value)
      change!
      @offsets[0] = value
    end

    def end_offset_length=(value)
      change!
      @offsets[1] = value
    end
  end

  class AngularDimension < LinearDimension; end
  class Rectangle < Entity
    def initialize(bounds)
      @bounds = bounds
    end
  end

  class SketchUpModel < Entity
    RASTER_RENDER, HYBRID_RENDER, VECTOR_RENDER = 0, 1, 2
    attr_reader :scene_name, :scale, :render_mode, :drawn
    attr_accessor :model

    def initialize(scene, bounds, scale: nil, mode: RASTER_RENDER)
      @scene_name = scene
      @bounds = bounds
      @scale = scale
      @render_mode = mode
    end

    def scenes
      model.fetch('scenes')
    end

    def current_scene
      scenes.index(@scene_name) or raise ArgumentError, 'scene gone'
    end

    def current_scene=(index)
      change!
      @scene_name = scenes.fetch(index)
      @drawn = nil
    end

    def perspective?
      @scale.nil?
    end

    def scale=(value)
      change!
      raise ArgumentError, 'not orthographic' if perspective?

      @scale = value
      @drawn = nil
    end

    def render_mode=(mode)
      change!
      @render_mode = mode
      @drawn = nil
    end

    # drawn: hình đang hiện là của bản model nào
    def render
      change!
      @drawn = model.fetch('ban')
    end

    def camera_modified?
      false
    end
  end

  class Page
    attr_accessor :name, :own, :document

    def initialize(name, own)
      @name = name
      @own = own
    end

    def entities
      own + document.shared
    end
  end

  class Document
    attr_reader :path, :pages, :shared, :page_info, :layers

    class << self
      attr_accessor :exports, :opened, :drop
    end
    self.exports = []
    self.opened = []

    def initialize(pages, shared, layers)
      @pages = pages
      @shared = shared
      @layers = layers
      @page_info = PageInfo.new.tap { |i| i.width = 420 / 25.4; i.height = 297 / 25.4 }
      number = 0
      number_all = lambda do |list|
        list.each do |e|
          e.id = number += 1
          number_all.call(e.entities) if e.is_a?(Group)
        end
      end
      [*pages.map(&:own), shared].each { |list| number_all.call(list) }
      pages.each { |p| p.document = self }
    end

    def frames
      walk = ->(list) { list.flat_map { |e| e.is_a?(Group) ? walk.call(e.entities) : [e] } }
      walk.call(pages.flat_map(&:own) + shared).grep(SketchUpModel)
    end

    def self.open(path)
      raise ArgumentError, 'no file' unless File.file?(path)

      opened << path
      zip = VGD::ClaudeChat::Office::Zip.new(path)
      doc = Marshal.load(zip.bytes('doc.bin'))
      doc.pack(path, zip)
    end

    # Mở ra: các khung đọc bản .skp nhúng trong gói
    def pack(path, zip)
      @path = path
      @parts = zip.names.reject { |n| n == 'doc.bin' }.map { |n| [n, zip.bytes(n)] }.to_h
      skp = @parts.keys.find { |n| n.end_with?('.skp') }
      model = skp ? JSON.parse(@parts[skp].dup.force_encoding('UTF-8')) : { 'scenes' => [], 'ban' => 0 }
      frames.each { |f| f.model = model }
      self
    end

    def save(path = @path)
      raise ArgumentError, 'open in LayOut' if File.exist?(path) && path == $layout_locked

      File.binwrite(path, Document.bundle(self, @parts))
      @path = path
    end

    def self.bundle(doc, parts)
      doc = Layout.copy(doc)
      drop&.call(doc)
      VGD::ClaudeChat::Mcpb.send(:zip, parts.merge('doc.bin' => Marshal.dump(doc)))
    end

    def export(file, options = nil)
      File.binwrite(file, '%PDF giả')
      Document.exports << { file: file, options: options, frames: Layout.copy(frames), dims: Layout.copy(pages.flat_map(&:own).grep(LinearDimension)), title: @path }
    end
  end
end
