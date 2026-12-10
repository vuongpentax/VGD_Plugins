# frozen_string_literal: true

require 'fileutils'

module VGD
  module Scenes
    # Builds a LayOut document from a SheetLayout plan: one LayOut page per sheet, an optional title-block
    # image behind the viewports, one viewport per scene at the planned scale and position.
    module SheetBuilder
      PAPER_MM = { 'A4_L' => [297.0, 210.0], 'A4_P' => [210.0, 297.0], 'A3_L' => [420.0, 297.0], 'A3_P' => [297.0, 420.0],
                   'A2_L' => [594.0, 420.0], 'A2_P' => [420.0, 594.0], 'A1_L' => [841.0, 594.0], 'A1_P' => [594.0, 841.0] }.freeze
      LABEL_HEIGHT_MM = 6.0

      def self.available?
        defined?(::Layout::Document) && ::Layout::Document.instance_methods.include?(:export)
      end

      RENDER_MODES = { 'vector' => :VECTOR_RENDER, 'hybrid' => :HYBRID_RENDER, 'raster' => :RASTER_RENDER }.freeze

      # Vector is the default (sharpest, but its cache makes heavy models large); anything unknown falls back to it.
      def self.render_mode(name)
        ::Layout::SketchUpModel.const_get(RENDER_MODES.fetch(name.to_s, :VECTOR_RENDER))
      end

      def self.inches(mm)
        mm.to_f / 25.4
      end

      def self.safe_name(text)
        text.to_s.gsub(/[\\\/:*?"<>|]/, '_').strip[0, 80]
      end

      CLEAN_KEYS = { 'DrawGround' => false, 'DrawHorizon' => false, 'DisplaySky' => false }.freeze

      # Sky, ground and horizon would print as coloured bands behind every view. They are switched off
      # only while the copy for LayOut is saved; rendering options are not undoable, so each value is restored by hand.
      def self.save_clean_copy(model, path)
        saved = []
        begin
          ([model] + model.pages.to_a).each do |holder|
            options = holder.rendering_options
            keys = []
            options.each_key { |key| keys << key }
            changes = CLEAN_KEYS.select { |key, _| keys.include?(key) }
            changes = changes.merge('BackgroundColor' => ::Sketchup::Color.new(255, 255, 255)) if keys.include?('BackgroundColor')
            saved << [options, changes.keys.map { |key| [key, options[key]] }]
            changes.each { |key, value| options[key] = value }
          end
          model.save_copy(path)
        ensure
          saved.each { |options, values| values.each { |key, value| options[key] = value } }
        end
      end

      # plan: result of SheetLayout.plan. folder: where the .skp copy, .layout and .pdf are written.
      # options: 'name' (file base name), 'title_block' (TitleBlock.import result or nil), 'pdf' (export a PDF), 'render' ('vector' default, 'hybrid' or 'raster'),
      # 'dims' (add overall width/height dimensions in LayOut).
      # Returns { 'layout', 'pdf', 'skp', 'sheets', 'warnings' }.
      def self.build(model, plan, folder, options = {})
        raise 'SketchUp này không có LayOut API.' unless available?
        raise ArgumentError, 'Không có trang nào để dựng.' if Array(plan['sheets']).empty?
        paper = PAPER_MM[plan['paper']] or raise ArgumentError, 'Khổ giấy không hợp lệ.'
        FileUtils.mkdir_p(folder)
        base = safe_name(options['name']).empty? ? 'VGD_Sheets' : safe_name(options['name'])
        skp = File.join(folder, "#{base}.skp")
        raise 'Không lưu được bản sao model cho LayOut.' unless save_clean_copy(model, skp)
        scene_names = ['Last saved SketchUp View'] + model.pages.map(&:name)
        warnings = []
        skipped = []
        title = options['title_block']
        if title && title['paper'] && title['paper'] != plan['paper']
          warnings << "Khung tên là khổ #{title['paper']} nhưng bộ đang dàn ở #{plan['paper']}; ảnh khung tên bị co giãn theo trang."
        end

        doc = ::Layout::Document.new
        items = Array(plan['items'])
        has_dim = items.flatten.any? { |item| item['type'] == 'dim' }
        tags = auto_text_tags(doc) if items.flatten.any? { |item| item['type'] == 'text' }
        info = doc.page_info
        info.width = inches(paper[0])
        info.height = inches(paper[1])
        info.top_margin = info.bottom_margin = info.left_margin = info.right_margin = 0
        layers = build_layers(doc, plan['layers'] || LayoutDoc.default_layers, warnings)
        layer = layers.values.first
        if options['dims'] || has_dim
          doc.units = ::Layout::Document::DECIMAL_MILLIMETERS
          doc.precision = 1.0
        end
        render = render_mode(options['render'])

        plan['sheets'].each_with_index do |entries, index|
          page_name = Array(plan['page_names'])[index].to_s
          page_name = "Sheet #{index + 1}" if page_name.empty?
          page = index.zero? ? doc.pages.first : doc.pages.add(page_name)
          page.name = page_name if page.respond_to?(:name=)
          if title
            image = ::Layout::Image.new(title['png'], ::Geom::Bounds2d.new(0, 0, inches(paper[0]), inches(paper[1])))
            doc.add_entity(image, layer, page)
          end
          entries.each do |entry|
            next unless add_viewport(doc, layers, page, skp, scene_names, entry, paper, render, warnings)
            next unless options['dims']
            if SheetLayout.dimensions(entry)
              add_dimensions(doc, layers['dims'] || layer, page, entry)
            else
              skipped << entry['name']
            end
          end
          Array(items[index]).each do |item|
            target = layers[item['layer']] || layer
            case item['type']
            when 'text' then add_text(doc, target, page, item, tags || {}, warnings)
            when 'line' then add_line(doc, target, page, item, warnings)
            when 'rect' then add_rect(doc, target, page, item, warnings)
            else add_free_dimension(doc, target, page, item, warnings)
            end
          end
        end
        lock_layers(layers, plan['layers'] || LayoutDoc.default_layers)

        warnings << "Không thêm dim cho: #{skipped.join(', ')} (view ISO hoặc scene chưa có kích thước)." unless skipped.empty?
        layout_path = File.join(folder, "#{base}.layout")
        doc.save(layout_path)
        result = { 'layout' => layout_path, 'skp' => skp, 'sheets' => plan['sheets'].length, 'warnings' => warnings }
        if options['pdf']
          pdf_path = File.join(folder, "#{base}.pdf")
          doc.export(pdf_path)
          raise 'LayOut không xuất được PDF.' unless File.file?(pdf_path) && File.size(pdf_path) > 0
          result['pdf'] = pdf_path
        end
        result
      end

      # LayOut layers from the plan's layers: the document's first layer is renamed to the first one, the others are added. Hidden
      # layers stay in the file but are not drawn (nor exported to PDF). Returns { id => Layout::Layer }. Locking waits until
      # everything is added (see lock_layers).
      def self.build_layers(doc, defs, warnings)
        map = {}
        defs.each_with_index do |definition, index|
          layer = index.zero? ? doc.layers.first : doc.layers.add(definition['name'])
          begin
            layer.name = definition['name'] if layer.respond_to?(:name=)
            layer.visible = definition['visible'] if layer.respond_to?(:visible=)
          rescue StandardError
            warnings << "Không đặt được tên hoặc ẩn/hiện cho layer #{definition['name']}."
          end
          map[definition['id']] = layer
        end
        map
      end

      def self.lock_layers(layers, defs)
        defs.each do |definition|
          next unless definition['locked']
          layer = layers[definition['id']]
          layer.locked = true if layer && layer.respond_to?(:locked=)
        rescue StandardError
          next
        end
      end

      def self.color_of(hex)
        ::Sketchup::Color.new(*hex.to_s.delete('#').scan(/../).map { |pair| pair.to_i(16) })
      end

      def self.add_viewport(doc, layers, page, skp, scene_names, entry, paper, render, warnings)
        index = scene_names.index(entry['name'])
        unless index
          warnings << "#{entry['name']}: không thấy scene trong model nên bỏ qua."
          return false
        end
        bounds = ::Geom::Bounds2d.new(inches(entry['x']), inches(entry['y']), inches(entry['w']), inches(entry['h']))
        viewport = ::Layout::SketchUpModel.new(skp, bounds)
        layer = layers[entry['layer']] || layers.values.first
        doc.add_entity(viewport, layer, page)
        viewport.current_scene = index
        viewport.perspective = false
        viewport.scale = 1.0 / entry['scale'].to_f
        viewport.render_mode = render
        viewport.render if viewport.render_needed?
        caption = caption_text(entry)
        unless caption.empty?
          top = [inches(entry['y'] + entry['h'] + 1.0), inches(paper[1] - LABEL_HEIGHT_MM)].min
          text = ::Layout::FormattedText.new(caption, ::Geom::Point2d.new(inches(entry['x']), top), ::Layout::FormattedText::ANCHOR_TYPE_TOP_LEFT)
          style_text(text, entry['cap_size'], entry['cap_color'], warnings)
          doc.add_entity(text, layers[entry['cap_layer']] || layer, page)
        end
        true
      end

      # The text under a view: what the user typed ("Mặt bằng") and the scale, or the old "name  1:20" when no caption was set.
      def self.caption_text(entry)
        scale = "1:#{SheetLayout.format_scale(entry['scale'])}"
        return "#{entry['label']}  #{scale}" if entry['caption'].nil?
        [entry['caption'].to_s, entry['show_scale'] == false ? '' : scale].reject(&:empty?).join('  ')
      end

      AUTO_TEXT_TYPES = { 'PageNumber' => :TYPE_PAGE_NUMBER, 'PageCount' => :TYPE_PAGE_COUNT, 'PageName' => :TYPE_PAGE_NAME,
                          'FileName' => :TYPE_FILE, 'Date' => :TYPE_DATE_CURRENT }.freeze

      # The tag LayOut uses for each auto-text word of the notes, read from the document's own definitions (looked up by type, so no
      # tag spelling is assumed). A word whose definition cannot be found or made is left out: its text stays as typed.
      def self.auto_text_tags(doc)
        collect_auto_text_tags(doc)
      rescue StandardError
        {}
      end

      def self.collect_auto_text_tags(doc)
        definitions = doc.auto_text_definitions
        listed = []
        definitions.each { |definition| listed << definition }
        AUTO_TEXT_TYPES.each_with_object({}) do |(word, const), tags|
          next unless ::Layout::AutoTextDefinition.const_defined?(const)
          type = ::Layout::AutoTextDefinition.const_get(const)
          found = listed.find { |definition| definition.type == type }
          found ||= definitions.add(word, type)
          tags[word] = found.tag
        rescue StandardError
          next
        end
      end

      def self.expand_auto_text(text, tags, warnings)
        text.gsub(/<(#{LayoutDoc::AUTO_TOKENS.join('|')})>/) do
          tags[Regexp.last_match(1)] || begin
            warnings << "Không tạo được chữ tự động <#{Regexp.last_match(1)}>; chữ giữ nguyên như đã gõ."
            Regexp.last_match(0)
          end
        end
      end

      # A note typed on the page. Size is a style on the whole text; if LayOut refuses it the text still goes in, at its default size.
      def self.add_text(doc, layer, page, item, tags, warnings)
        content = expand_auto_text(item['text'], tags, warnings)
        text = ::Layout::FormattedText.new(content, ::Geom::Point2d.new(inches(item['x']), inches(item['y'])), ::Layout::FormattedText::ANCHOR_TYPE_TOP_LEFT)
        style_text(text, item['size'], item['color'], warnings)
        doc.add_entity(text, layer, page)
      end

      # Size and colour are a style on the whole text; if LayOut refuses it the text still goes in, with its default look.
      def self.style_text(text, size, color, warnings)
        length = text.plain_text.length
        style = text.style(0, length)
        style.font_size = size.to_f if size
        style.text_color = color_of(color) if color
        text.apply_style(style, 0, length)
      rescue StandardError
        warnings << 'Không đặt được cỡ chữ hoặc màu cho một chữ; LayOut dùng kiểu mặc định.'
      end

      # A dimension drawn by hand on the page: the offset side is the one the dialog shows (the normal of from->to turned left on screen).
      def self.add_free_dimension(doc, layer, page, item, warnings = [])
        dx = item['x2'] - item['x1']
        dy = item['y2'] - item['y1']
        length = Math.hypot(dx, dy)
        side = item['offset'] >= 0 ? 1.0 : -1.0
        spec = { 'from' => [item['x1'], item['y1']], 'to' => [item['x2'], item['y2']], 'offset' => item['offset'].abs,
                 'outward' => [side * -dy / length, side * dx / length] }
        dim = linear_dimension(spec, item['scale'].to_f)
        style_dimension(dim, item, warnings)
        doc.add_entity(dim, layer, page)
      end

      # A line drawn on the page: a straight path with the colour and weight picked in the dialog.
      def self.add_line(doc, layer, page, item, warnings)
        path = ::Layout::Path.new(::Geom::Point2d.new(inches(item['x1']), inches(item['y1'])), ::Geom::Point2d.new(inches(item['x2']), inches(item['y2'])))
        style_shape(path, item, false, warnings)
        doc.add_entity(path, layer, page)
      end

      # A rectangle drawn on the page: an outline, filled when the dialog gave a fill colour.
      def self.add_rect(doc, layer, page, item, warnings)
        rectangle = ::Layout::Rectangle.new(::Geom::Bounds2d.new(inches(item['x']), inches(item['y']), inches(item['w']), inches(item['h'])))
        style_shape(rectangle, item, true, warnings)
        doc.add_entity(rectangle, layer, page)
      end

      def self.style_shape(entity, item, closed, warnings)
        style = entity.style
        style.stroke_color = color_of(item['color'])
        style.stroke_width = item['weight'].to_f
        if closed
          style.solid_filled = !item['fill'].nil?
          style.fill_color = color_of(item['fill']) if item['fill']
          style.pattern_filled = false
        end
        entity.style = style
      rescue StandardError
        warnings << 'Không đặt được màu hoặc nét cho một hình; LayOut dùng kiểu mặc định.'
      end

      # Colour (lines and numbers), number size and line weight of a dimension.
      def self.style_dimension(dim, item, warnings)
        style = dim.style
        style.text_color = color_of(item['color'])
        style.stroke_color = color_of(item['color'])
        style.font_size = item['size'].to_f
        style.stroke_width = item['weight'].to_f
        dim.style = style
      rescue StandardError
        warnings << 'Không đặt được màu, cỡ chữ hoặc nét cho một dim; LayOut dùng kiểu mặc định.'
      end

      # Overall width and height dimensions drawn in LayOut (so the user can edit them there). The dimension shows the model
      # length: it carries the viewport scale instead of the paper length.
      def self.add_dimensions(doc, layer, page, entry)
        SheetLayout.dimensions(entry).each_value do |spec|
          doc.add_entity(linear_dimension(spec, entry['scale'].to_f), layer, page)
        end
      end

      # Which side of the points a positive height lands on is not documented, so it is measured: if the dimension line
      # falls on the object's side, the dimension is made again with a negative height.
      def self.linear_dimension(spec, scale)
        from = ::Geom::Point2d.new(inches(spec['from'][0]), inches(spec['from'][1]))
        to = ::Geom::Point2d.new(inches(spec['to'][0]), inches(spec['to'][1]))
        height = inches(spec['offset'])
        dim = ::Layout::LinearDimension.new(from, to, height)
        begin
          line = dim.start_offset_point
          moved = (line.x - from.x) * spec['outward'][0] + (line.y - from.y) * spec['outward'][1]
          dim = ::Layout::LinearDimension.new(from, to, -height) if moved < 0
        rescue StandardError
          nil
        end
        dim.auto_scale = false
        dim.scale = 1.0 / scale
        dim
      end
    end
  end
end
