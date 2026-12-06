# frozen_string_literal: true

module VGD
  module Scenes
    # Layout Designer, pure rules (no SketchUp, no LayOut): margin presets, scale sets, auto-text values and free-space zones.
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

      # The document stored in the model: everything the Designer dialog edits except the plan itself.
      def self.default_doc
        { 'v' => DOC_VERSION, 'paper' => 'A3_L', 'margins' => preset('iso'), 'scale_set' => 'practical', 'one_per_sheet' => false,
          'zones' => [], 'ids' => [], 'project' => '', 'page_names' => [], 'name' => '', 'pdf' => true, 'dims' => false, 'render' => 'vector' }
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
