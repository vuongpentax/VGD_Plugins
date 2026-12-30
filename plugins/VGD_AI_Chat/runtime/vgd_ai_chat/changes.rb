# encoding: UTF-8

module VGD
  module AiChat
    # So model lúc bot làm xong lượt trước với lúc người dùng nhắn tin mới, để bot biết người dùng vừa tự sửa gì.
    module Changes
      # Quá chừng này món thì không so, để model nặng không bị chậm mỗi lần gửi tin
      LIMIT = 5_000
      SHOWN = 8
      PARTS = %i[place size name material tag hidden].freeze
      WORDS = { place: 'dời hoặc xoay', size: 'đổi cỡ hoặc nét bên trong', name: 'đổi tên', material: 'đổi vật liệu', tag: 'đổi tag', hidden: 'ẩn hoặc hiện' }.freeze

      # Bảng { mã món => thông tin }, nil khi model quá nhiều món
      def self.snapshot(model)
        return unless model

        definitions = model.definitions.reject(&:image?)
        return if definitions.sum { |d| d.instances.size } > LIMIT

        opened = model.active_path.to_a
        inside = opened.map(&:definition)
        definitions.each_with_object({}) do |definition, all|
          # Nhóm đang mở để sửa thì SketchUp trả số đo theo toạ độ chung, so sẽ ra khác giả
          size = inside.include?(definition) ? nil : size_of(definition)
          definition.instances.each { |e| all[e.persistent_id] = facts(e, size, opened, inside) }
        end
      end

      def self.facts(entity, size, opened, inside)
        unsure = opened.include?(entity) || inside.include?(entity.parent)
        { label: Pins.name_of(entity), place: unsure ? nil : entity.transformation.to_a.map { |v| v.round(3) }, size: size,
          name: [entity.name, entity.definition.name], material: entity.material&.name.to_s, tag: entity.layer.name, hidden: entity.hidden? }
      end

      def self.size_of(definition)
        box = definition.bounds
        [box.width, box.height, box.depth].map { |v| v.to_f.round(3) } + [definition.entities.size]
      end

      # Người dùng làm gì với model từ lúc bot làm xong: tự sửa tay, hay lùi phần bot vừa làm. undo: TurnUndo của lượt trước. nil khi không gì
      def self.since(undo, seen, model)
        case undo.outcome
        when :gone then 'Người dùng đã hoàn tác hết phần bot sửa ở lượt trước'
        when :part then 'Người dùng đã hoàn tác một phần những gì bot sửa ở lượt trước, xem lại model trước khi làm tiếp'
        else
          changes = seen && between(seen, snapshot(model))
          "Người dùng vừa tự sửa: #{changes}" if changes
        end
      end

      # Câu ngắn cho bot, nil khi không đổi gì
      def self.between(before, after)
        return if before.nil? || after.nil?

        lines = (after.keys - before.keys).map { |id| "thêm #{after[id][:label]} (id #{id})" }
        lines += (before.keys - after.keys).map { |id| "xoá #{before[id][:label]}" }
        lines += (after.keys & before.keys).map { |id| changed(id, before[id], after[id]) }.compact
        return if lines.empty?

        rest = lines.size - SHOWN
        lines.first(SHOWN).join('; ') + (rest.positive? ? "; và #{rest} món khác" : '')
      end

      def self.changed(id, before, after)
        parts = PARTS.reject { |k| before[k].nil? && k != :material || after[k].nil? || before[k] == after[k] }
        "#{after[:label]} (id #{id}): #{parts.map { |k| WORDS[k] }.join(', ')}" unless parts.empty?
      end

      private_class_method :facts, :size_of, :changed
    end
  end
end
