# encoding: UTF-8
require_relative 'model_io'

module VGD
  module Render
    # Chọn đối tượng SketchUp trong khung render (từ 0.20.0-beta.31): giao diện gửi persistent_id của đối tượng ngoài cùng
    # (model_export ghi vào extras.pid), ở đây tìm lại đối tượng đó và đọc thông tin hiện ở Thuộc tính.
    module RenderObjects
      MM_PER_INCH = 25.4

      # Đối tượng ngoài cùng (nhóm / component nằm thẳng trong model) có persistent_id = pid, hoặc nil.
      def self.find(model, pid)
        return nil unless pid.is_a?(Integer)
        model.entities.find { |entity| ModelIO.instance?(entity) && entity.persistent_id == pid }
      end

      def self.info(entity)
        bounds = entity.bounds
        layer = entity.layer
        {
          'pid' => entity.persistent_id,
          'name' => entity.name.to_s,
          'kind' => entity.is_a?(Sketchup::Group) ? 'group' : 'component',
          'definition' => entity.definition.name.to_s,
          'tag' => layer.nil? || layer.name == 'Layer0' ? '' : layer.name.to_s,
          'material' => entity.material ? entity.material.display_name.to_s : '',
          'size' => [bounds.width, bounds.height, bounds.depth].map { |v| (v * MM_PER_INCH).round },
          'copies' => entity.definition.count_used_instances
        }
      end
    end
  end
end
