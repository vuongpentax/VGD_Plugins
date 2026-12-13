# encoding: UTF-8
require 'json'
require_relative 'render_lights'
require_relative 'render_assets'
# Vùng rải của chế độ Render (giai đoạn 6 kế hoạch VGD Render, như Scatter của D5, từ 0.20.0-beta.25): một nhóm (hoặc
# component) có mặt trong model SketchUp, thiết lập JSON ở thuộc tính của bản đặt (mục VGD_RenderScatter, khóa
# scatter): các mô hình thư viện (id, name, size như RenderAssets), mật độ, cỡ, xoay, kiểu rải. Model SketchUp chỉ giữ
# mặt của vùng; khung render rải mô hình thật lên các mặt nằm ngang của vùng (anim/render_scatter.js, cùng giới hạn;
# dữ liệu chung dev/render_scatter_cases.json). Tạo, sửa, bỏ là MỘT thao tác (Ctrl+Z được).
module VGD
  module Render
    module RenderScatter
      extend self

      DICT = 'VGD_RenderScatter'.freeze
      KEY = 'scatter'.freeze
      # [nhỏ nhất, lớn nhất, bước, mặc định], như FIELDS của render_scatter.js.
      FIELDS = {
        'density' => [0.05, 20, 0.05, 2],
        'scaleMin' => [20, 300, 5, 80],
        'scaleMax' => [20, 300, 5, 120],
        'seed' => [1, 9999, 1, 1]
      }.freeze
      MAX_ITEMS = 6
      ID_PATTERN = /\A[A-Za-z0-9_-]{1,80}\z/.freeze

      def defaults
        { 'items' => [], 'rotate' => true }.merge(FIELDS.transform_values { |range| range[3] })
      end

      def clean(raw)
        src = raw.is_a?(Hash) ? raw : {}
        out = defaults
        out['items'] = clean_items(src['items'])
        out['rotate'] = src['rotate'] != false
        FIELDS.each { |key, range| out[key] = clamp(range, src[key]) }
        out['scaleMax'] = out['scaleMin'] if out['scaleMax'] < out['scaleMin']
        out
      end

      # Thiết lập của một bản đặt là vùng rải, hoặc nil.
      def settings(entity)
        return nil unless entity.respond_to?(:definition) && entity.respond_to?(:get_attribute)
        text = entity.get_attribute(DICT, KEY)
        return nil unless text.is_a?(String) && !text.empty?
        clean(JSON.parse(text))
      rescue JSON::ParserError
        defaults
      end

      # Biến nhóm đang chọn trong SketchUp thành vùng rải (đã là vùng rải thì giữ thiết lập cũ). Trả về bản đặt.
      def create(model, raw)
        picked = model.selection.to_a
        entity = picked.first
        unless picked.size == 1 && area?(entity)
          raise ArgumentError, 'Hãy chọn đúng một nhóm (hoặc component) có mặt trong SketchUp, ví dụ nhóm bãi cỏ, rồi bấm lại.'
        end
        return entity if settings(entity)
        write_entity(model, entity, clean(raw), 'VGD Render: tạo vùng rải')
        entity
      end

      def write(model, pid, raw)
        data = clean(raw)
        write_entity(model, find(model, pid), data, 'VGD Render: sửa vùng rải')
        data
      end

      # Bỏ vùng rải: xóa thuộc tính, giữ nguyên nhóm và mặt.
      def delete(model, pid)
        entity = find(model, pid)
        model.start_operation('VGD Render: bỏ vùng rải', true)
        begin
          entity.delete_attribute(DICT, KEY)
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
      end

      def find(model, pid)
        entity = pid.is_a?(Integer) ? model.find_entity_by_persistent_id(pid) : nil
        raise ArgumentError, 'Không thấy vùng rải này trong model (có thể đã bị xóa).' unless entity && !entity.deleted? && settings(entity)
        entity
      end

      private

      # Nhóm hoặc component thường (không phải đèn, hộp thay thế của mô hình thư viện).
      def area?(entity)
        (entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)) && !entity.deleted? &&
          !RenderLights.type_of(entity) && !RenderAssets.asset_of(entity)
      end

      def write_entity(model, entity, data, name)
        model.start_operation(name, true)
        begin
          entity.set_attribute(DICT, KEY, JSON.generate(data))
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
      end

      def clean_items(raw)
        out = []
        Array(raw.is_a?(Array) ? raw : nil).each do |item|
          break if out.size >= MAX_ITEMS
          next unless item.is_a?(Hash) && item['id'].is_a?(String) && item['id'].match?(ID_PATTERN)
          next if out.any? { |o| o['id'] == item['id'] }
          size = clean_size(item['size'])
          next unless size
          name = item['name'].is_a?(String) ? item['name'].strip[0, 80] : ''
          out << { 'id' => item['id'], 'name' => name.empty? ? item['id'] : name, 'size' => size }
        end
        out
      end

      # Như size của render_scatter.js: làm tròn 4 chữ số rồi mới so giới hạn.
      def clean_size(value)
        return nil unless value.is_a?(Array) && value.size == 3 && value.all? { |v| v.is_a?(Numeric) && v.to_f.finite? }
        v = value.map { |x| x.to_f.round(4) }
        v.all? { |x| x > 1e-4 && x <= 1000 } ? v : nil
      end

      def clamp(range, value)
        return range[3] unless value.is_a?(Numeric) && value.to_f.finite?
        v = [[value.to_f, range[0]].max, range[1]].min
        stepped = (((v - range[0]) / range[2]).round * range[2]).round(6) + range[0]
        range.all? { |r| r == r.to_i } ? stepped.round : stepped
      end
    end
  end
end
