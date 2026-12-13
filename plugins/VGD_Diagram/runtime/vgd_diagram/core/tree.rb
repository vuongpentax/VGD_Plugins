# encoding: UTF-8
# Logic thuần của sơ đồ: gom cấu kiện giống nhau, sắp theo thứ tự lắp, kiểm tra số thứ tự, xuất SVG.
# Không gọi API SketchUp nên test được bằng Ruby thường (dev/test_tree.rb).
module VGD
  module Diagram
    module Tree
      extend self

      MAX_ORDER = 9999
      MIN_WIDTH = 240
      ROW_HEIGHT = 30
      INDENT = 24
      PADDING = 16
      CHAR_WIDTH = 8
      LINE_COLOR = '#A47D5C'.freeze

      # raw: [{'id', 'name', 'order', 'children' => [raw]}], đọc từ model, chưa gom.
      # Trả về các nút đã gom, sắp theo thứ tự lắp (chưa đặt xếp cuối, rồi theo tên).
      def build(raw_nodes)
        raw_nodes.group_by { |node| signature(node) }
                 .values
                 .map { |members| node_for(members) }
                 .sort_by { |node| [node['order'] ? 0 : 1, node['order'] || 0, node['name']] }
      end

      # Hai cấu kiện giống nhau khi cùng tên và cùng cấu trúc con.
      def signature(node)
        [node['name'], node['children'].map { |child| signature(child) }]
      end

      def node_for(members)
        representative = members.first
        ids = members.map { |member| member['id'] }
        orders = members.map { |member| member['order'] }.uniq
        {
          'key' => ids.first,
          'name' => representative['name'],
          'count' => members.size,
          'ids' => ids,
          # Nil nghĩa là chưa đặt, hoặc các bản trong nhóm có thứ tự khác nhau ('mixed').
          'order' => orders.size == 1 ? orders.first : nil,
          'mixed' => orders.size > 1,
          # Con của MỌI bản trong nhóm (không chỉ bản đầu): hai cánh có Kính riêng thì Kính × 2, đủ id để ghi số cho cả hai.
          # Số lượng của con là tổng trong mọi bản cha (Tủ × 2, mỗi tủ 4 chân → Chân × 8).
          'children' => build(members.flat_map { |member| member['children'] })
        }
      end

      def find(nodes, key)
        nodes.each do |node|
          return node if node['key'] == key
          found = find(node['children'], key)
          return found if found
        end
        nil
      end

      # Chuyển giá trị người dùng nhập thành số thứ tự (Integer) hoặc nil khi để trống.
      def parse_order(value)
        text = value.to_s.strip
        return nil if text.empty?
        raise ArgumentError, 'Thứ tự phải là số nguyên.' unless text.match?(/\A\d+\z/)
        number = text.to_i
        raise ArgumentError, "Thứ tự phải từ 1 đến #{MAX_ORDER}." unless (1..MAX_ORDER).cover?(number)
        number
      end

      # Kiểm tra toàn bộ thay đổi trước khi ghi model. changes: {key => giá trị nhập}.
      # Trả về {key => số thứ tự đã chuẩn hóa}. Ném ArgumentError nếu có lỗi.
      # Số thứ tự là MỘT dãy chung cho mọi cấp; các cấu kiện cùng số là cùng một bước lắp, nên số trùng được phép.
      def plan(nodes, changes)
        normalized = changes.to_h { |key, value| [key, parse_order(value)] }
        normalized.each_key do |key|
          raise ArgumentError, 'Không tìm thấy cấu kiện, hãy làm mới sơ đồ.' unless find(nodes, key)
        end
        normalized
      end

      # Gán số 1, 2, 3... (theo thứ tự cây, từ trên xuống) cho các nhóm có hình học trong model.
      # Nhóm không có hình học (ví dụ Group chỉ chứa nhóm con) không được số. Trả về bản sao cây.
      def number(nodes, geometry_ids, counter = [0])
        nodes.map do |node|
          label_no = nil
          if (node['ids'] & geometry_ids).any?
            counter[0] += 1
            label_no = counter[0]
          end
          node.merge('number' => label_no, 'children' => number(node['children'], geometry_ids, counter))
        end
      end

      # Độ chênh cao tối đa (cùng đơn vị với positions: inch trong SketchUp, khoảng 5 mm) để hai cấu kiện coi như cùng độ cao.
      Z_TOLERANCE = 0.2

      # Đề xuất MỘT dãy thứ tự chung cho các nhóm có hình học (đã đánh số bằng Tree.number), từ dưới lên theo độ cao
      # thấp nhất. Các nhóm chênh cao không quá Z_TOLERANCE (tính từ đầu bước, không nối chuỗi) cùng một bước.
      # Nhóm không có hình học không được số. positions: {key => [z, x, y]}. Trả về {key => số thứ tự}.
      def suggest(nodes, positions)
        heights = numbered_list(nodes).map { |node| [positions.fetch(node['key'], [0.0, 0.0, 0.0]).first, node['key']] }
        result = {}
        step = 0
        step_start = nil
        heights.sort.each do |z, key|
          if step_start.nil? || z - step_start > Z_TOLERANCE
            step += 1
            step_start = z
          end
          result[key] = step
        end
        result
      end

      # Bảng danh sách CSV (UTF-8 có BOM để Excel đọc đúng tiếng Việt) của các nhóm đã được đánh số.
      def csv(nodes)
        lines = ['Số,Tên,Số lượng,Thứ tự lắp']
        numbered_list(nodes).each do |node|
          lines << [node['number'], node['name'], node['count'], node['order']].map { |value| csv_cell(value) }.join(',')
        end
        "﻿" + lines.join("\r\n") + "\r\n"
      end

      def numbered_list(nodes)
        nodes.flat_map { |node| (node['number'] ? [node] : []) + numbered_list(node['children']) }
      end

      # Ô bắt đầu bằng = + - @ (hoặc tab, xuống dòng) bị Excel hiểu là công thức: thêm dấu nháy đơn phía trước.
      def csv_cell(value)
        text = value.to_s
        text = "'#{text}" if text.match?(/\A[=+\-@\t\r]/)
        text.match?(/[",\r\n]/) ? %("#{text.gsub('"', '""')}") : text
      end

      def label(node)
        text = node['order'] ? "#{node['order']}. #{node['name']}" : node['name']
        node['count'] > 1 ? "#{text} × #{node['count']}" : text
      end

      def svg(nodes)
        rows = []
        flatten(nodes, 0, rows)
        width = [MIN_WIDTH, *rows.map { |depth, node| row_right(depth, node) + PADDING }].max
        height = [rows.size, 1].max * ROW_HEIGHT + 2 * PADDING
        body = if rows.empty?
                 [%(<text x="#{PADDING}" y="#{PADDING + 18}" fill="#222222">Chưa có cấu kiện nào</text>)]
               else
                 rows.each_with_index.map { |(depth, node), index| svg_row(depth, node, index) }
               end
        <<~SVG
          <?xml version="1.0" encoding="UTF-8"?>
          <svg xmlns="http://www.w3.org/2000/svg" width="#{width}" height="#{height}" viewBox="0 0 #{width} #{height}" font-family="Segoe UI, Arial, sans-serif" font-size="14">
          #{body.join("\n")}
          </svg>
        SVG
      end

      private

      def flatten(nodes, depth, rows)
        nodes.each do |node|
          rows << [depth, node]
          flatten(node['children'], depth + 1, rows)
        end
      end

      def row_left(depth)
        PADDING + depth * INDENT
      end

      def row_width(node)
        label(node).length * CHAR_WIDTH + 2 * PADDING
      end

      def row_right(depth, node)
        row_left(depth) + row_width(node)
      end

      def svg_row(depth, node, index)
        top = PADDING + index * ROW_HEIGHT
        middle = top + ROW_HEIGHT / 2
        left = row_left(depth)
        parts = []
        # Nét nối từ mép trên dòng xuống giữa dòng, rồi sang phải tới ô cấu kiện.
        if depth > 0
          elbow = left - INDENT / 2
          parts << %(<path d="M#{elbow} #{top} V#{middle} H#{left}" fill="none" stroke="#{LINE_COLOR}"/>)
        end
        parts << %(<rect x="#{left}" y="#{top + 4}" width="#{row_width(node)}" height="#{ROW_HEIGHT - 8}" rx="6" fill="#F7F7F5" stroke="#{LINE_COLOR}"/>)
        parts << %(<text x="#{left + PADDING}" y="#{middle + 5}" fill="#222222">#{escape(label(node))}</text>)
        parts.join("\n")
      end

      def escape(text)
        text.to_s.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;').gsub('"', '&quot;')
      end
    end
  end
end
