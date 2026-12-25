# encoding: UTF-8

module VGD
  module ClaudeChat
    # Dựng nhiều khối hộp cùng lúc theo số đo mm, mỗi món một group. Một món đặt nhiều chỗ thì thành component.
    # Tất cả nằm trong một thao tác: sai một món thì huỷ hết, Ctrl+Z một lần là hết.
    class Builder
      MAX_ITEMS = 300
      # mm. Nhỏ hơn thì SketchUp không giữ được cạnh, lớn hơn thì chắc là gõ nhầm số
      SIZE = (0.5..100_000).freeze
      PLACE = (-10_000_000..10_000_000).freeze

      Item = Struct.new(:name, :size, :places, :tag, :material, keyword_init: true)

      class BadInput < StandardError; end

      # Đọc và kiểm hết các món trước khi đụng vào model
      def self.read(list)
        raise BadInput, 'Chưa có món nào trong mon.' unless list.is_a?(Array) && list.any?

        items = list.each_with_index.map { |item, i| read_item(item, i + 1) }
        count = items.sum { |i| i.places.size }
        raise BadInput, "Có #{count} món, mỗi lần dựng tối đa #{MAX_ITEMS}. Chia nhỏ ra." if count > MAX_ITEMS

        items
      end

      def self.read_item(item, number)
        raise BadInput, "Món #{number} không đúng dạng {ten, co, o}." unless item.is_a?(Hash)

        name = item['ten'].to_s.strip
        raise BadInput, "Món #{number} chưa có ten." if name.empty?

        size = numbers(item['co'])
        raise BadInput, "#{name}: co phải là [X, Y, Z] mm, từ #{SIZE.min} tới #{SIZE.max}." unless size && size.all? { |v| SIZE.cover?(v) }

        many = item['o'].is_a?(Array) && item['o'].first.is_a?(Array)
        places = (many ? item['o'] : [item['o']]).map { |place| numbers(place) }
        raise BadInput, "#{name}: o phải là [x, y, z] mm, hoặc danh sách nhiều điểm như vậy." unless places.any? && places.all? { |p| p && p.all? { |v| PLACE.cover?(v) } }

        Item.new(name: name[0, 80], size: size, places: places, tag: item['tag'].to_s.strip, material: item['vat_lieu'].to_s.strip)
      end

      # Số có thể tới dưới dạng chữ
      def self.numbers(value)
        return unless value.is_a?(Array) && value.size == 3

        found = value.map { |v| v.is_a?(String) ? Float(v, exception: false) : v }
        found.map(&:to_f) if found.all? { |v| v.is_a?(Numeric) && v.to_f.finite? }
      end

      attr_reader :notes, :made

      def initialize(model)
        @model = model
        @notes = []
        @made = []
      end

      # target: nơi chứa (Entities). wrap: tên nhóm bọc tất cả, rỗng thì không bọc. Khối được gọi ngay trước khi đóng thao tác
      def run(title, items, target, wrap)
        @model.start_operation(title, true)
        unless wrap.empty?
          outer = target.add_group
          outer.name = wrap
          target = outer.entities
        end
        items.each { |item| build(item, target) }
        yield if block_given?
        @model.commit_operation
        outer
      rescue StandardError
        @model.abort_operation
        raise
      end

      private

      def build(item, target)
        copies = item.places.size > 1 ? component(item, target) : [group(item, target)]
        tag = tag_named(item.tag) unless item.tag.empty?
        material = material_named(item.material) unless item.material.empty?
        copies.each do |copy|
          copy.name = item.name
          copy.layer = tag if tag
          copy.material = material if material
        end
        @made.concat(copies)
      end

      def group(item, target)
        group = target.add_group
        fill(group.entities, item.size)
        group.transformation = move_to(item.places[0])
        group
      end

      def component(item, target)
        definition = @model.definitions.add(item.name)
        fill(definition.entities, item.size)
        item.places.map { |place| target.add_instance(definition, move_to(place)) }
      end

      # Hộp nằm từ gốc toạ độ của món ra ba chiều dương, mặt ngoài quay ra ngoài
      def fill(entities, size)
        x, y, z = size.map(&:mm)
        face = entities.add_face([0, 0, 0], [x, 0, 0], [x, y, 0], [0, y, 0])
        face.reverse! if face.normal.z.negative?
        face.pushpull(z)
      end

      def move_to(place)
        Geom::Transformation.new(Geom::Point3d.new(*place.map(&:mm)))
      end

      def tag_named(name)
        found = @model.layers[name]
        return found if found

        note("Tag #{name} chưa có nên đã tạo mới#{', đang hiện ở mọi scene cũ' if @model.pages.size.positive?}.")
        @model.layers.add(name)
      end

      def material_named(name)
        found = @model.materials[name]
        note("Không có vật liệu #{name} trong file, để trống.") unless found
        found
      end

      def note(text)
        @notes << text unless @notes.include?(text)
      end
    end
  end
end
