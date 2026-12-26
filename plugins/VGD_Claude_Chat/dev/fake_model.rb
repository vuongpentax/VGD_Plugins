# encoding: UTF-8
# Model SketchUp giả có Undo, thao tác và món trong model, dùng chung cho các test chạy ngoài SketchUp.
# Theo tài liệu Ruby API: mở thao tác mới thì thao tác đang mở tự đóng; thao tác không đổi gì thì không thành bước Undo;
# Undo trả lại cả hình lẫn bảng thuộc tính; sửa ngoài thao tác thì mỗi lần sửa là một bước.
module FakeAttributes
  def tables
    @tables ||= {}
  end

  def attribute_dictionary(name)
    tables[name]
  end

  def get_attribute(name, key)
    (tables[name] || {})[key]
  end

  def set_attribute(name, key, value)
    (tables[name] ||= {})[key] = value
  end

  def delete_attribute(name, key)
    tables[name].delete(key)
  end
end

class FakeModel
  Named = Struct.new(:name)
  Box = Struct.new(:width, :height, :depth)
  Move = Struct.new(:to_a)

  # Một món là một bản của một định nghĩa riêng; mọi số liệu nằm trong state của model để Undo trả lại được
  class Item
    attr_reader :persistent_id

    def initialize(model, id)
      @model = model
      @persistent_id = id
    end

    def facts
      @model.state[:items][persistent_id]
    end

    def valid?
      !facts.nil?
    end

    def typename
      'Group'
    end

    def name
      facts[:name]
    end

    def name=(value)
      @model.edit { facts[:name] = value }
    end

    def move(distance)
      @model.edit { facts[:place] += distance }
    end

    def erase!
      @model.edit { @model.state[:items].delete(persistent_id) }
    end

    def definition
      @model.definition(persistent_id)
    end

    def transformation
      Move.new([facts[:place].to_f])
    end

    def material
      nil
    end

    def layer
      Named.new('Untagged')
    end

    def bounds
      corner = Struct.new(:to_a)
      Struct.new(:min, :max).new(corner.new([facts[:place], 0, 0]), corner.new([facts[:place] + facts[:size], 10, 10]))
    end

    def hidden?
      false
    end

    def parent
      @model
    end

    def ==(other)
      other.is_a?(Item) && other.persistent_id == persistent_id
    end
  end

  class Definition
    attr_reader :name, :instances

    def initialize(item, size)
      @name = "Nhóm##{item.persistent_id}"
      @instances = [item]
      @size = size
    end

    def image?
      false
    end

    def bounds
      Box.new(@size, 10, 10)
    end

    def entities
      [1]
    end
  end

  class Items < Array
    def add_item(name)
      @model.add(name)
    end

    def owned_by(model)
      @model = model
      self
    end
  end

  attr_accessor :path, :state, :listener, :active_path, :copies, :copy_fails, :undo_works, :closed
  attr_reader :log

  def initialize(path = '')
    @path = path
    @state = { items: {}, tables: {} }
    @stack = []
    @back = []
    @log = []
    @copies = []
    @next = 100
    @undo_works = true
  end

  def tables
    @state[:tables]
  end
  include FakeAttributes

  def set_attribute(name, key, value)
    edit { super }
  end

  def delete_attribute(name, key)
    edit { super }
  end

  def valid?
    @closed != true
  end

  def modified?
    false
  end

  def selection
    []
  end

  def layers
    [Named.new('Untagged')]
  end

  def pages
    []
  end

  def entities
    Items.new(@state[:items].keys.map { |id| Item.new(self, id) }).owned_by(self)
  end

  def definitions
    entities.map(&:definition)
  end

  def definition(id)
    Definition.new(Item.new(self, id), @state[:items][id][:size])
  end

  def add(name)
    id = (@next += 1)
    edit { @state[:items][id] = { name: name, place: 0, size: 10 } }
    Item.new(self, id)
  end

  def edit
    return yield if @open

    start_operation('một bước lẻ')
    yield
    commit_operation
  end

  def copy
    Marshal.load(Marshal.dump(@state))
  end

  def start_operation(name, *_)
    commit_operation if @open
    @log << name
    @before = copy
    @open = true
  end

  def commit_operation
    return false unless @open

    @open = false
    return true if @before == @state

    @stack << @before
    @back.clear
    listener&.call(:committed)
    true
  end

  def abort_operation
    @open = false
    @state = @before
    listener&.call(nil)
    true
  end

  def undo
    return if @stack.empty? || !@undo_works

    @back << copy
    @state = @stack.pop
    listener&.call(:undone)
  end

  def redo
    return if @back.empty?

    @stack << copy
    @state = @back.pop
    listener&.call(:redone)
  end

  def save_copy(file)
    return false if @copy_fails

    File.binwrite(file, Marshal.dump(@state))
    @copies << file
    true
  end
end
