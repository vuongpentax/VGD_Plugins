# frozen_string_literal: true

module VGD
  module Scenes
    # Arranges the scenes of a set on drawing sheets. Pure geometry: sizes in millimetres on paper,
    # positions measured from the top-left corner of the paper.
    module SheetLayout
      GAP_MM = 10.0
      # Room for dimension lines and their text around the object, in model millimetres per side.
      DIM_PAD_MODEL_MM = 450.0
      MIN_AREA_MM = 50.0

      # Reads the scenes' recorded sizes. Raises when a scene has no size (it was made by an older version).
      def self.items(model, ids)
        pages = ids.map { |id| SceneStore.find(model, id) }
        raise ArgumentError, 'Chọn ít nhất một scene để dàn trang.' if pages.empty?
        pages.map do |page|
          scale = (JSON.parse(page.get_attribute(DICT, 'scale', '{}')) rescue {})
          extent = scale['extent_mm']
          unless extent.is_a?(Array) && extent.length == 2 && extent.all? { |value| value.is_a?(Numeric) && value > 0 }
            raise ArgumentError, "#{page.name}: chưa có kích thước. Hãy tạo lại scene bằng bản VGD Scenes này."
          end
          sheet = SectionSet.sheet(page)
          { 'id' => page.persistent_id.to_s, 'name' => page.name, 'role' => sheet['role'] || 'VIEW', 'label' => sheet['name'] || page.name,
            'extent_mm' => extent }
        end
      end

      # Viewport size on paper for an item at 1:denominator.
      def self.size(item, denominator, pad)
        [(item['extent_mm'][0] + 2 * pad) / denominator, (item['extent_mm'][1] + 2 * pad) / denominator]
      end

      # Shelf packing: left to right, a new row when the width is used, a new page when the height is.
      def self.pack(entries, width, height)
        pages = [[]]
        x = 0.0
        y = 0.0
        row = 0.0
        entries.each do |entry|
          w, h = entry[:size]
          if x > 0 && x + w > width + 1e-6
            x = 0.0
            y += row + GAP_MM
            row = 0.0
          end
          if y > 0 && y + h > height + 1e-6
            pages << []
            x = 0.0
            y = 0.0
            row = 0.0
          end
          pages.last << entry.merge(x: x, y: y)
          x += w + GAP_MM
          row = [row, h].max
        end
        pages
      end

      # items: from .items (each may carry its own 'scale' denominator). options as in Scenes.options plus
      # 'reserve_bottom_mm' (kept free, e.g. for a title block) and 'pad_model_mm'.
      def self.plan(items, options)
        raise ArgumentError, 'Không có scene để dàn trang.' if items.empty?
        frame = frame_of(options)
        area_w = frame[:w]
        usable_h = frame[:h]
        pad = options.fetch('pad_model_mm', DIM_PAD_MODEL_MM).to_f
        return plan_one_per_sheet(items, options, frame, pad) if options['one_per_sheet']
        free = items.reject { |item| item['scale'] }
        fits = lambda { |d| free.all? { |item| w, h = size(item, d, pad); w <= area_w + 1e-6 && h <= usable_h + 1e-6 } }
        if options['scale_mode'] == 'fixed'
          base = options['scale_denominator'].to_f
          raise ArgumentError, 'Tỷ lệ cố định cần mẫu số lớn hơn 0.' unless base > 0
        else
          scales = scale_set(options)
          smallest = scales.find { |d| fits.call(d) } || scales.last
          single_page = scales.select { |d| d >= smallest }.find do |d|
            pack(items.map { |item| { size: size(item, item['scale'] || d, pad) } }, area_w, usable_h).length == 1
          end
          base = (single_page || smallest).to_f
        end
        entries = items.map { |item| { item: item, denominator: (item['scale'] || base).to_f, size: size(item, (item['scale'] || base).to_f, pad) } }
        pages = pack(entries, area_w, usable_h)
        warnings = []
        sheets = pages.each_with_index.map do |page, index|
          page.map do |entry|
            w, h = entry[:size]
            if w > area_w + 1e-6 || h > usable_h + 1e-6
              warnings << "#{entry[:item]['name']}: không vừa khổ giấy ở 1:#{format_scale(entry[:denominator])}. Hãy chọn khổ lớn hơn hoặc tỷ lệ nhỏ hơn."
            end
            { 'id' => entry[:item]['id'], 'name' => entry[:item]['name'], 'role' => entry[:item]['role'], 'label' => entry[:item]['label'],
              'scale' => entry[:denominator], 'x' => (frame[:x] + entry[:x]).round(2), 'y' => (frame[:y] + entry[:y]).round(2),
              'w' => w.round(2), 'h' => h.round(2), 'sheet' => index + 1, 'extent_mm' => entry[:item]['extent_mm'] }
          end
        end
        warnings << "Bộ này cần #{sheets.length} trang ở tỷ lệ 1:#{format_scale(base)}." if sheets.length > 1
        plan_result(options, base, sheets, warnings, frame, pad)
      end

      # Denominators the planner may choose from: the option 'scales' (Layout) or the plugin's practical set.
      def self.scale_set(options)
        scales = options['scales'] || ScalePlan::STANDARD
        raise ArgumentError, 'Dãy tỷ lệ không hợp lệ.' unless scales.is_a?(Array) && !scales.empty? && scales.all? { |d| d.is_a?(Numeric) && d > 0 }
        scales.sort
      end

      # Printable frame on paper: the paper margin plus the free space asked for on each side (title block, symbols).
      def self.frame_of(options)
        area_w, area_h = ScalePlan.drawing_area(options)
        margin = options['paper_margin'].to_f
        free = %w[top bottom left right].each_with_object({}) do |side, hash|
          value = options.fetch("reserve_#{side}_mm", 0.0).to_f
          raise ArgumentError, 'Phần chừa lề không được âm.' unless value >= 0
          hash[side.to_sym] = value
        end
        width = area_w - free[:left] - free[:right]
        height = area_h - free[:top] - free[:bottom]
        raise ArgumentError, 'Vùng chừa lề quá lớn so với khổ giấy.' if width < MIN_AREA_MM || height < MIN_AREA_MM
        { x: margin + free[:left], y: margin + free[:top], w: width, h: height, margin: margin, free: free }
      end

      def self.plan_result(options, denominator, sheets, warnings, frame, pad)
        { 'paper' => options['paper'], 'denominator' => denominator, 'sheets' => sheets, 'warnings' => warnings,
          'area' => [frame[:x], frame[:y], frame[:w], frame[:h]], 'margin_mm' => frame[:margin], 'reserve_top_mm' => frame[:free][:top],
          'reserve_bottom_mm' => frame[:free][:bottom], 'reserve_left_mm' => frame[:free][:left], 'reserve_right_mm' => frame[:free][:right],
          'pad_model_mm' => pad }
      end

      # One view per sheet: each view is placed at the margin corner of its own sheet. In auto mode it gets the smallest
      # standard scale at which it fits (the largest one, with a warning, when none fits); in fixed mode the fixed
      # denominator. A scale stored on the scene is kept, as in the packed layout.
      def self.plan_one_per_sheet(items, options, frame, pad)
        area_w = frame[:w]
        usable_h = frame[:h]
        if items.length > MAX_SHEETS
          raise ArgumentError, "Chế độ mỗi view một trang tối đa #{MAX_SHEETS} trang; bộ này có #{items.length} view. Hãy chia thành nhiều bộ."
        end
        fixed = options['scale_mode'] == 'fixed'
        if fixed
          base = options['scale_denominator'].to_f
          raise ArgumentError, 'Tỷ lệ cố định cần mẫu số lớn hơn 0.' unless base > 0
        end
        scales = scale_set(options)
        warnings = []
        sheets = items.each_with_index.map do |item, index|
          denominator = (item['scale'] || (fixed ? base : nil) ||
            scales.find { |d| w, h = size(item, d, pad); w <= area_w + 1e-6 && h <= usable_h + 1e-6 } ||
            scales.last).to_f
          w, h = size(item, denominator, pad)
          if w > area_w + 1e-6 || h > usable_h + 1e-6
            warnings << "#{item['name']}: không vừa khổ giấy ở 1:#{format_scale(denominator)}. Hãy chọn khổ lớn hơn hoặc tỷ lệ nhỏ hơn."
          end
          [{ 'id' => item['id'], 'name' => item['name'], 'role' => item['role'], 'label' => item['label'], 'scale' => denominator,
             'x' => frame[:x].round(2), 'y' => frame[:y].round(2), 'w' => w.round(2), 'h' => h.round(2), 'sheet' => index + 1,
             'extent_mm' => item['extent_mm'] }]
        end
        plan_result(options, sheets.first.first['scale'], sheets, warnings, frame, pad)
      end

      MAX_SHEETS = 20
      MAX_ENTRIES = 60

      # Checks a plan that came back from the dialog (the user may have dragged boxes around) and rebuilds it
      # from trusted data: scene names come from the model, numbers must be finite and inside the paper.
      def self.sanitize(model, raw)
        raise ArgumentError, 'Bản dàn trang không hợp lệ.' unless raw.is_a?(Hash) && raw['sheets'].is_a?(Array)
        paper = SheetBuilder::PAPER_MM[raw['paper']] or raise ArgumentError, 'Khổ giấy không hợp lệ.'
        raise ArgumentError, 'Chưa có trang nào để xuất.' if raw['sheets'].empty?
        raise ArgumentError, "Tối đa #{MAX_SHEETS} trang." if raw['sheets'].length > MAX_SHEETS
        seen = {}
        layers = LayoutDoc.sanitize_layers(raw['layers'])
        sheets = raw['sheets'].each_with_index.map do |entries, index|
          raise ArgumentError, 'Bản dàn trang không hợp lệ.' unless entries.is_a?(Array)
          raise ArgumentError, "Trang #{index + 1} có quá nhiều view." if entries.length > MAX_ENTRIES
          entries.map do |entry|
            raise ArgumentError, 'Bản dàn trang không hợp lệ.' unless entry.is_a?(Hash)
            page = SceneStore.find(model, entry['id'].to_s)
            raise ArgumentError, "#{page.name}: xuất hiện hai lần trong bản dàn trang." if seen[page.persistent_id]
            seen[page.persistent_id] = true
            values = %w[scale x y w h].map { |key| Float(entry[key]) rescue raise(ArgumentError, "#{page.name}: #{key} không hợp lệ.") }
            scale, x, y, w, h = values
            raise ArgumentError, "#{page.name}: số liệu không hợp lệ." unless values.all?(&:finite?)
            raise ArgumentError, "#{page.name}: tỷ lệ cần nằm trong 1–1000." unless scale >= 1 && scale <= 1000
            raise ArgumentError, "#{page.name}: khung view phải lớn hơn 0." unless w > 0 && h > 0
            unless x >= -0.01 && y >= -0.01 && x + w <= paper[0] + 0.01 && y + h <= paper[1] + 0.01
              raise ArgumentError, "#{page.name}: nằm ngoài khổ giấy #{raw['paper']}."
            end
            sheet = SectionSet.sheet(page)
            { 'id' => page.persistent_id.to_s, 'name' => page.name, 'role' => sheet['role'] || 'VIEW', 'label' => sheet['name'] || page.name,
              'scale' => scale, 'x' => x.round(2), 'y' => y.round(2), 'w' => w.round(2), 'h' => h.round(2), 'sheet' => index + 1,
              'extent_mm' => recorded_extent(page), 'caption' => entry['caption'].is_a?(String) ? LayoutDoc.clean(entry['caption'], LayoutDoc::CAPTION_MAX) : nil,
              'show_scale' => entry['show_scale'] != false, 'layer' => LayoutDoc.layer_of(entry['layer'], layers, 'views'),
              'cap_layer' => LayoutDoc.layer_of(entry['cap_layer'], layers, 'captions'), 'cap_color' => LayoutDoc.sanitize_color(entry['cap_color'], 'Chú thích'),
              'cap_size' => LayoutDoc.sanitize_size(entry['cap_size'], LayoutDoc::TEXT_SIZE_RANGE, LayoutDoc::CAPTION_SIZE_DEFAULT, 'Cỡ chữ chú thích') }
          end
        end
        raise ArgumentError, 'Chưa có view nào trên bản dàn trang.' if sheets.all?(&:empty?)
        { 'paper' => raw['paper'], 'denominator' => raw['denominator'].to_f, 'sheets' => sheets, 'warnings' => [],
          'layers' => layers, 'items' => LayoutDoc.sanitize_items(raw['items'], sheets.length, paper, layers), 'page_names' => sanitize_page_names(raw['page_names'], sheets.length) }
      end

      # Page names that LayOut will show (and fill into its <PageName> text); blank means "Sheet N".
      def self.sanitize_page_names(raw, count)
        raise ArgumentError, 'Tên trang không hợp lệ.' unless raw.nil? || (raw.is_a?(Array) && raw.length <= count)
        names = Array(raw).map { |name| LayoutDoc.clean(name, LayoutDoc::PAGE_NAME_MAX) }
        names + Array.new(count - names.length, '')
      end

      # The size the scene recorded for itself, or nil (the dialog's own number is never trusted).
      def self.recorded_extent(page)
        extent = (JSON.parse(page.get_attribute(DICT, 'scale', '{}')) rescue {})['extent_mm']
        extent if extent.is_a?(Array) && extent.length == 2 && extent.all? { |value| value.is_a?(Numeric) && value > 0 }
      end

      DIM_OFFSET_MIN_MM = 3.0
      DIM_OFFSET_MAX_MM = 10.0

      # Overall width and height dimensions for one placed view, in paper millimetres from the top-left corner. The object is
      # centred in its viewport. 'outward' points away from the object (y grows downwards). Returns nil when there is no real
      # size to show: ISO views (their projected size is not a dimension), a scene without a recorded size, or a bad scale.
      def self.dimensions(entry)
        extent = entry['extent_mm']
        scale = entry['scale'].to_f
        return nil unless extent.is_a?(Array) && extent.length == 2 && extent.all? { |value| value.is_a?(Numeric) && value > 0 } && scale > 0
        return nil if entry['label'].to_s.upcase == 'ISO'
        ow = extent[0] / scale
        oh = extent[1] / scale
        left = entry['x'].to_f + (entry['w'].to_f - ow) / 2.0
        top = entry['y'].to_f + (entry['h'].to_f - oh) / 2.0
        offset = [[DIM_PAD_MODEL_MM / scale / 2.0, DIM_OFFSET_MIN_MM].max, DIM_OFFSET_MAX_MM].min
        { 'width' => { 'from' => [left, top + oh], 'to' => [left + ow, top + oh], 'length_mm' => extent[0], 'offset' => offset, 'outward' => [0.0, 1.0] },
          'height' => { 'from' => [left, top + oh], 'to' => [left, top], 'length_mm' => extent[1], 'offset' => offset, 'outward' => [-1.0, 0.0] } }
      end

      def self.format_scale(value)
        value == value.to_i ? value.to_i.to_s : value.to_s
      end
    end
  end
end
