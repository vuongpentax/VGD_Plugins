# frozen_string_literal: true

module VGD
  module Scenes
    # Layout, pure rules (no SketchUp, no LayOut): margin presets, scale sets, auto-text values and free-space zones.
    # Sizes are millimetres on paper, measured from the top-left corner.
    module LayoutDoc
      # ISO 5457 / TCVN 7285: left margin 20 mm (frame included, for filing), 10 mm on the other sides.
      MARGIN_PRESETS = { 'iso' => { 'top' => 10.0, 'bottom' => 10.0, 'left' => 20.0, 'right' => 10.0 }.freeze }.freeze
      MARGIN_MAX_MM = 300.0
      SIDES = %w[top bottom left right].freeze
      # The practical set of the plugin, and the ISO 5455 preferred set.
      ISO_SCALES = [1, 2, 5, 10, 20, 50, 100, 200].freeze
      SAVE_REMINDER = 'Hãy lưu file SketchUp để lấy tên dự án.'
      AUTO_KEYS = %w[project sheet page_name].freeze
      PAGE_NAME_MAX = 80
      ZONE_NAME_MAX = 40
      ZONE_NAME_DEFAULT = 'Vùng chừa'
      ZONE_MIN_MM = 5.0
      ZONES_MAX = 20

      PAPERS = %w[A4_L A4_P A3_L A3_P A2_L A2_P A1_L A1_P].freeze
      RENDERS = %w[vector hybrid raster].freeze
      DOC_VERSION = 1
      IDS_MAX = 200
      PAGE_NAMES_MAX = 20

      # Notes drawn on a page (Text and Dimension tools) and the caption under each view.
      CAPTION_MAX = 80
      ITEMS_MAX = 60
      TEXT_MAX = 300
      TEXT_SIZE_RANGE = (6.0..72.0).freeze
      DIM_OFFSET_MAX_MM = 200.0
      DIM_MIN_MM = 1.0
      DIM_SCALE_MAX = 1000.0
      # Layers of the drawing, as in LayOut: every view, caption, text and dimension sits on one; a layer can be hidden or locked.
      LAYERS_MAX = 12
      LAYER_NAME_MAX = 40
      DEFAULT_COLOR = '#000000'
      DIM_TEXT_SIZE_RANGE = (2.0..72.0).freeze
      DIM_TEXT_SIZE_DEFAULT = 8.0
      DIM_WEIGHT_RANGE = (0.1..5.0).freeze
      DIM_WEIGHT_DEFAULT = 0.5
      CAPTION_SIZE_DEFAULT = 10.0
      DEFAULT_LAYERS = [{ 'id' => 'views', 'name' => 'Views' }, { 'id' => 'captions', 'name' => 'Chú thích view' },
                        { 'id' => 'dims', 'name' => 'Dim' }, { 'id' => 'texts', 'name' => 'Text' }, { 'id' => 'shapes', 'name' => 'Hình' }].freeze
      # Auto-text words a note may hold; LayOut fills them in (see SheetBuilder).
      AUTO_TOKENS = %w[PageNumber PageCount PageName FileName Date].freeze
      # What the text under a view says unless the user types another: the kind of drawing, in Vietnamese.
      DEFAULT_CAPTIONS = { 'FRONT' => 'Mặt đứng trước', 'BACK' => 'Mặt đứng sau', 'LEFT' => 'Mặt đứng trái', 'RIGHT' => 'Mặt đứng phải',
                           'TOP' => 'Mặt bằng', 'BOTTOM' => 'Mặt bằng trần', 'ISO' => 'Phối cảnh' }.freeze

      # The document stored in the model: everything the Designer dialog edits except the plan itself.
      def self.default_doc
        { 'v' => DOC_VERSION, 'paper' => 'A3_L', 'margins' => preset('iso'), 'scale_set' => 'practical', 'one_per_sheet' => false,
          'zones' => [], 'ids' => [], 'project' => '', 'page_names' => [], 'name' => '', 'pdf' => true, 'dims' => false, 'render' => 'vector',
          'auto_dim' => 'off', 'dim_min_mm' => AutoDim::MIN_DEFAULT_MM, 'dim_exclude_tags' => [] }
      end

      # Rebuilds a document from untrusted data (the dialog, or a model written by another version): unknown keys are dropped,
      # missing ones take the default, bad values raise.
      def self.sanitize_doc(raw)
        raise ArgumentError, 'Bố cục không hợp lệ.' unless raw.is_a?(Hash)
        doc = default_doc
        if raw.key?('paper')
          raise ArgumentError, 'Khổ giấy không hợp lệ.' unless PAPERS.include?(raw['paper'])
          doc['paper'] = raw['paper']
        end
        doc['margins'] = margins(raw['margins']) if raw.key?('margins')
        if raw.key?('scale_set')
          scales(raw['scale_set'])
          doc['scale_set'] = raw['scale_set']
        end
        %w[one_per_sheet pdf dims].each { |key| doc[key] = raw[key] == true if raw.key?(key) }
        if raw.key?('render')
          raise ArgumentError, 'Kiểu vẽ viewport không hợp lệ.' unless RENDERS.include?(raw['render'])
          doc['render'] = raw['render']
        end
        if raw.key?('auto_dim')
          raise ArgumentError, 'Kiểu dim tự động không hợp lệ.' unless AutoDim::MODES.include?(raw['auto_dim'])
          doc['auto_dim'] = raw['auto_dim']
        end
        if raw.key?('dim_min_mm')
          min = number(raw['dim_min_mm'], 'Dim tối thiểu')
          raise ArgumentError, "Dim tối thiểu cần nằm trong #{AutoDim::MIN_RANGE.min.to_i}–#{AutoDim::MIN_RANGE.max.to_i} mm." unless AutoDim::MIN_RANGE.cover?(min)
          doc['dim_min_mm'] = min.round(1)
        end
        if raw.key?('dim_exclude_tags')
          raise ArgumentError, 'Danh sách tag loại trừ không hợp lệ.' unless raw['dim_exclude_tags'].is_a?(Array) && raw['dim_exclude_tags'].length <= AutoDim::TAGS_MAX
          doc['dim_exclude_tags'] = raw['dim_exclude_tags'].map { |tag| clean(tag, AutoDim::TAG_MAX) }.reject(&:empty?).uniq
        end
        paper = ScalePlan::PAPERS.fetch(doc['paper'])
        doc['zones'] = sanitize_zones(raw['zones'], paper)
        if raw.key?('ids')
          raise ArgumentError, 'Danh sách scene không hợp lệ.' unless raw['ids'].is_a?(Array) && raw['ids'].length <= IDS_MAX
          doc['ids'] = raw['ids'].map(&:to_s).uniq
        end
        doc['project'] = clean(raw['project'], PAGE_NAME_MAX)
        doc['name'] = clean(raw['name'], PAGE_NAME_MAX)
        if raw.key?('page_names')
          raise ArgumentError, 'Tên trang không hợp lệ.' unless raw['page_names'].is_a?(Array) && raw['page_names'].length <= PAGE_NAMES_MAX
          doc['page_names'] = raw['page_names'].map { |name| clean(name, PAGE_NAME_MAX) }
        end
        doc
      end

      # Auto text of every sheet: the file name unless typed by hand, "01/05", the page name typed for that sheet or the name of
      # the object on it. groups: the object name of each sheet (may be nil).
      def self.sheet_texts(doc, path, groups)
        count = groups.length
        groups.each_with_index.map do |group, index|
          overrides = { 'project' => doc['project'].to_s, 'page_name' => doc['page_names'][index].to_s }
          with_overrides(auto_values(path, index + 1, count, group), overrides)
        end
      end

      def self.number(value, label)
        result = Float(value)
        raise ArgumentError, "#{label} không hợp lệ." unless result.finite?
        result
      rescue ArgumentError, TypeError
        raise ArgumentError, "#{label} không hợp lệ."
      end

      def self.preset(name)
        MARGIN_PRESETS.fetch(name) { raise ArgumentError, 'Preset lề không tồn tại.' }.dup
      end

      # Margins typed by hand (a Page Setup style table): all four sides, 0 to 300 mm.
      def self.margins(raw)
        raise ArgumentError, 'Bảng lề không hợp lệ.' unless raw.is_a?(Hash)
        SIDES.to_h do |side|
          raise ArgumentError, "Thiếu lề #{side}." unless raw.key?(side)
          value = number(raw[side], "Lề #{side}")
          raise ArgumentError, "Lề #{side} cần nằm trong 0–#{MARGIN_MAX_MM.to_i} mm." unless value >= 0 && value <= MARGIN_MAX_MM
          [side, value]
        end
      end

      # The margins as options of SheetLayout.plan: no uniform paper margin, each side is its own free space.
      def self.plan_options(margins)
        { 'paper_margin' => 0.0 }.merge(SIDES.to_h { |side| ["reserve_#{side}_mm", margins.fetch(side)] })
      end

      def self.scales(name)
        case name
        when 'practical' then ScalePlan::STANDARD
        when 'iso' then ISO_SCALES
        else raise ArgumentError, 'Dãy tỷ lệ không tồn tại.'
        end
      end

      # "01/05": padded to two digits, wider when the set has 100 sheets or more.
      def self.sheet_number(index, count)
        raise ArgumentError, 'Số tờ không hợp lệ.' unless index.is_a?(Integer) && count.is_a?(Integer) && count >= 1 && index >= 1 && index <= count
        width = [2, count.to_s.length].max
        format("%0#{width}d/%0#{width}d", index, count)
      end

      def self.clean(text, limit)
        text.to_s.gsub(/[[:cntrl:]]/, ' ').squeeze(' ').strip[0, limit]
      end

      # Project = SketchUp file name, sheet = "01/05", page name = the model group's instance name (or "Trang N").
      # Dates come from LayOut's own auto text, not from here. needs_save: the model has no file yet.
      def self.auto_values(path, index, count, group_name)
        file = path.to_s.tr('\\', '/')
        name = clean(group_name, PAGE_NAME_MAX)
        { 'project' => file.empty? ? '' : File.basename(file, '.skp'), 'sheet' => sheet_number(index, count),
          'page_name' => name.empty? ? "Trang #{index}" : name, 'needs_save' => file.empty? }
      end

      # A value typed by hand wins; an empty one means "use the automatic value". Unknown keys are ignored.
      def self.with_overrides(auto, overrides)
        raise ArgumentError, 'Giá trị sửa tay không hợp lệ.' unless overrides.is_a?(Hash)
        result = auto.dup
        AUTO_KEYS.each do |key|
          next unless overrides.key?(key)
          raise ArgumentError, 'Giá trị sửa tay phải là chữ.' unless overrides[key].is_a?(String)
          text = clean(overrides[key], PAGE_NAME_MAX)
          result[key] = text unless text.empty?
        end
        result
      end

      # A free-space rectangle (title block, symbols): content is added later. Must lie on the paper.
      def self.sanitize_zone(raw, paper)
        raise ArgumentError, 'Vùng chừa không hợp lệ.' unless raw.is_a?(Hash)
        x, y, w, h = %w[x y w h].map { |key| number(raw[key], "Vùng chừa: #{key}") }
        raise ArgumentError, "Vùng chừa nhỏ hơn #{ZONE_MIN_MM.to_i} mm." unless w >= ZONE_MIN_MM && h >= ZONE_MIN_MM
        raise ArgumentError, 'Vùng chừa nằm ngoài khổ giấy.' unless x >= -0.01 && y >= -0.01 && x + w <= paper[0] + 0.01 && y + h <= paper[1] + 0.01
        name = clean(raw['name'], ZONE_NAME_MAX)
        { 'name' => name.empty? ? ZONE_NAME_DEFAULT : name, 'x' => x.round(2), 'y' => y.round(2), 'w' => w.round(2), 'h' => h.round(2) }
      end

      def self.sanitize_zones(raw, paper)
        return [] if raw.nil?
        raise ArgumentError, 'Danh sách vùng chừa không hợp lệ.' unless raw.is_a?(Array)
        raise ArgumentError, "Tối đa #{ZONES_MAX} vùng chừa." if raw.length > ZONES_MAX
        raw.map { |zone| sanitize_zone(zone, paper) }
      end

      def self.default_caption(role, label)
        return clean("Mặt cắt #{label}", CAPTION_MAX) if role == 'SECTION'
        DEFAULT_CAPTIONS.fetch(label.to_s.upcase) { clean(label, CAPTION_MAX) }
      end

      def self.in_paper?(x, y, paper)
        x >= -0.01 && y >= -0.01 && x <= paper[0] + 0.01 && y <= paper[1] + 0.01
      end

      # One note on a page. type 'text': position (top-left), size in points, content with optional auto-text words.
      # type 'dim': two points, offset of the dimension line (mm, signed), scale denominator (the value shown is paper length x scale).
      def self.default_layers
        DEFAULT_LAYERS.map { |layer| layer.merge('visible' => true, 'locked' => false) }
      end

      # Layers from the dialog (or nil: the default four). Codes are lowercase letters, digits and underscore; at least one layer stays.
      def self.sanitize_layers(raw)
        return default_layers if raw.nil?
        raise ArgumentError, 'Danh sách layer không hợp lệ.' unless raw.is_a?(Array) && !raw.empty? && raw.length <= LAYERS_MAX
        seen = {}
        raw.map do |layer|
          raise ArgumentError, 'Layer không hợp lệ.' unless layer.is_a?(Hash)
          id = layer['id'].to_s
          raise ArgumentError, 'Mã layer không hợp lệ.' unless id.match?(/\A[a-z0-9_]{1,12}\z/)
          raise ArgumentError, 'Hai layer trùng mã.' if seen[id]
          seen[id] = true
          name = clean(layer['name'], LAYER_NAME_MAX)
          { 'id' => id, 'name' => name.empty? ? id : name, 'visible' => layer['visible'] != false, 'locked' => layer['locked'] == true }
        end
      end

      # The layer a thing sits on: the one it names, else the preferred one, else the first.
      def self.layer_of(raw, layers, preferred)
        ids = layers.map { |layer| layer['id'] }
        ids.include?(raw) ? raw : (ids.include?(preferred) ? preferred : ids.first)
      end

      def self.sanitize_color(raw, label)
        return DEFAULT_COLOR if raw.nil?
        raise ArgumentError, "#{label}: màu cần dạng #rrggbb." unless raw.is_a?(String) && raw.match?(/\A#[0-9a-fA-F]{6}\z/)
        raw.downcase
      end

      def self.sanitize_size(raw, range, default, label)
        value = number(raw.nil? ? default : raw, label)
        raise ArgumentError, "#{label} cần nằm trong #{range.min}–#{range.max}." unless range.cover?(value)
        value.round(2)
      end

      def self.sanitize_item(raw, paper, layers = default_layers)
        raise ArgumentError, 'Ghi chú không hợp lệ.' unless raw.is_a?(Hash)
        id = raw['id'].to_s
        raise ArgumentError, 'Mã ghi chú không hợp lệ.' unless id.match?(/\A[A-Za-z0-9_-]{1,20}\z/)
        case raw['type']
        when 'text'
          x = number(raw['x'], 'Chữ: x')
          y = number(raw['y'], 'Chữ: y')
          raise ArgumentError, 'Chữ nằm ngoài khổ giấy.' unless in_paper?(x, y, paper)
          text = raw['text'].to_s.gsub(/\r\n?/, "\n").gsub(/[[:cntrl:]&&[^\n]]/, ' ').strip[0, TEXT_MAX]
          raise ArgumentError, 'Chữ ghi chú đang trống.' if text.empty?
          size = number(raw.fetch('size', 10), 'Cỡ chữ')
          raise ArgumentError, "Cỡ chữ cần nằm trong #{TEXT_SIZE_RANGE.min.to_i}–#{TEXT_SIZE_RANGE.max.to_i} pt." unless TEXT_SIZE_RANGE.cover?(size)
          { 'id' => id, 'type' => 'text', 'x' => x.round(2), 'y' => y.round(2), 'text' => text, 'size' => size.round(1),
            'color' => sanitize_color(raw['color'], 'Chữ'), 'layer' => layer_of(raw['layer'], layers, 'texts') }
        when 'dim'
          x1, y1, x2, y2 = %w[x1 y1 x2 y2].map { |key| number(raw[key], "Dim: #{key}") }
          raise ArgumentError, 'Dim nằm ngoài khổ giấy.' unless in_paper?(x1, y1, paper) && in_paper?(x2, y2, paper)
          raise ArgumentError, "Dim ngắn hơn #{DIM_MIN_MM.to_i} mm." unless Math.hypot(x2 - x1, y2 - y1) >= DIM_MIN_MM
          offset = number(raw.fetch('offset', 10), 'Khoảng đặt dim')
          raise ArgumentError, "Khoảng đặt dim tối đa #{DIM_OFFSET_MAX_MM.to_i} mm." unless offset.abs <= DIM_OFFSET_MAX_MM
          scale = number(raw.fetch('scale', 1), 'Tỷ lệ dim')
          raise ArgumentError, "Tỷ lệ dim cần nằm trong 1–#{DIM_SCALE_MAX.to_i}." unless scale >= 1 && scale <= DIM_SCALE_MAX
          { 'id' => id, 'type' => 'dim', 'x1' => x1.round(2), 'y1' => y1.round(2), 'x2' => x2.round(2), 'y2' => y2.round(2), 'offset' => offset.round(1), 'scale' => scale.round(2),
            'color' => sanitize_color(raw['color'], 'Dim'), 'size' => sanitize_size(raw['size'], DIM_TEXT_SIZE_RANGE, DIM_TEXT_SIZE_DEFAULT, 'Cỡ chữ dim'),
            'weight' => sanitize_size(raw['weight'], DIM_WEIGHT_RANGE, DIM_WEIGHT_DEFAULT, 'Nét dim'), 'layer' => layer_of(raw['layer'], layers, 'dims') }
        when 'line'
          x1, y1, x2, y2 = %w[x1 y1 x2 y2].map { |key| number(raw[key], "Đường: #{key}") }
          raise ArgumentError, 'Đường nằm ngoài khổ giấy.' unless in_paper?(x1, y1, paper) && in_paper?(x2, y2, paper)
          raise ArgumentError, "Đường ngắn hơn #{DIM_MIN_MM.to_i} mm." unless Math.hypot(x2 - x1, y2 - y1) >= DIM_MIN_MM
          { 'id' => id, 'type' => 'line', 'x1' => x1.round(2), 'y1' => y1.round(2), 'x2' => x2.round(2), 'y2' => y2.round(2),
            'color' => sanitize_color(raw['color'], 'Đường'), 'weight' => sanitize_size(raw['weight'], DIM_WEIGHT_RANGE, DIM_WEIGHT_DEFAULT, 'Nét đường'),
            'layer' => layer_of(raw['layer'], layers, 'shapes') }
        when 'rect'
          x, y, w, h = %w[x y w h].map { |key| number(raw[key], "Khung: #{key}") }
          raise ArgumentError, 'Khung nằm ngoài khổ giấy.' unless in_paper?(x, y, paper) && in_paper?(x + w, y + h, paper)
          raise ArgumentError, "Khung nhỏ hơn #{DIM_MIN_MM.to_i} mm." unless w >= DIM_MIN_MM && h >= DIM_MIN_MM
          { 'id' => id, 'type' => 'rect', 'x' => x.round(2), 'y' => y.round(2), 'w' => w.round(2), 'h' => h.round(2),
            'color' => sanitize_color(raw['color'], 'Khung'), 'weight' => sanitize_size(raw['weight'], DIM_WEIGHT_RANGE, DIM_WEIGHT_DEFAULT, 'Nét khung'),
            'fill' => raw['fill'].nil? ? nil : sanitize_color(raw['fill'], 'Màu tô'), 'layer' => layer_of(raw['layer'], layers, 'shapes') }
        else raise ArgumentError, 'Loại ghi chú không tồn tại.'
        end
      end

      # The notes of every sheet: a list per sheet (missing ones are empty), codes unique over the whole drawing.
      def self.sanitize_items(raw, sheet_count, paper, layers = default_layers)
        return Array.new(sheet_count) { [] } if raw.nil?
        raise ArgumentError, 'Danh sách ghi chú không hợp lệ.' unless raw.is_a?(Array) && raw.length <= sheet_count && raw.all?(Array)
        seen = {}
        lists = raw.map do |list|
          raise ArgumentError, "Tối đa #{ITEMS_MAX} ghi chú mỗi trang." if list.length > ITEMS_MAX
          list.map do |item|
            clean = sanitize_item(item, paper, layers)
            raise ArgumentError, 'Hai ghi chú trùng mã.' if seen[clean['id']]
            seen[clean['id']] = true
            clean
          end
        end
        lists + Array.new(sheet_count - lists.length) { [] }
      end

      # Names of the views that overlap a zone. Touching edges do not count. Reported, not blocked (a hand-placed view is allowed).
      def self.overlapping(entries, zones)
        entries.select do |entry|
          zones.any? do |zone|
            entry['x'] < zone['x'] + zone['w'] - 1e-6 && zone['x'] < entry['x'] + entry['w'] - 1e-6 &&
              entry['y'] < zone['y'] + zone['h'] - 1e-6 && zone['y'] < entry['y'] + entry['h'] - 1e-6
          end
        end.map { |entry| entry['name'] }
      end
    end
  end
end
