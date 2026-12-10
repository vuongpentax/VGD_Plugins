# frozen_string_literal: true

module VGD
  module Scenes
    # Automatic dimensions for the Layout's auto plan. Only what the view shows is measured: every part of the object becomes a
    # rectangle in the view plane, parts hidden behind nearer ones are dropped, parts on an excluded tag are ignored, and the
    # dimension chain is cut at the visible edges. Edges closer than the minimum are merged, so small gaps and thin backs add no
    # dimension. The result is ordinary dimension notes (plan 'items') that the user can still move, change or delete.
    #
    # The pure functions (visible, chain, items) take rectangles in model millimetres and are tested without SketchUp; `parts`
    # reads the model.
    module AutoDim
      MODES = %w[off outer two].freeze
      MIN_DEFAULT_MM = 10.0
      MIN_RANGE = (1.0..500.0).freeze
      TAGS_MAX = 20
      TAG_MAX = 60
      MAX_PARTS = 400
      DEPTH_TOLERANCE_MM = 0.5
      MM_PER_INCH = 25.4

      # part: { 'rect' => [u0, v0, u1, v1], 'depth' => [near, far] } in mm; depth grows away from the eye.
      # Parts whose rectangle is covered by the union of nearer parts are dropped. Nearer parts are widened by half the minimum,
      # so a gap smaller than the minimum (a door joint) does not make what is behind it "visible".
      def self.visible(parts, min_mm)
        parts.reject do |part|
          nearer = parts.select { |other| !other.equal?(part) && other['depth'][1] <= part['depth'][0] + DEPTH_TOLERANCE_MM }
          grow = min_mm / 2.0
          covers = nearer.map { |other| [other['rect'][0] - grow, other['rect'][1] - grow, other['rect'][2] + grow, other['rect'][3] + grow] }
          covered?(part['rect'], covers)
        end
      end

      def self.covered?(rect, covers)
        clipped = covers.map { |c| [[c[0], rect[0]].max, [c[1], rect[1]].max, [c[2], rect[2]].min, [c[3], rect[3]].min] }
                        .select { |c| c[0] < c[2] && c[1] < c[3] }
        return false if clipped.empty?
        xs = ([rect[0], rect[2]] + clipped.flat_map { |c| [c[0], c[2]] }).uniq.sort
        ys = ([rect[1], rect[3]] + clipped.flat_map { |c| [c[1], c[3]] }).uniq.sort
        xs.each_cons(2).all? do |x0, x1|
          ys.each_cons(2).all? do |y0, y1|
            next true if x1 - x0 < 1e-6 || y1 - y0 < 1e-6
            cx = (x0 + x1) / 2.0
            cy = (y0 + y1) / 2.0
            clipped.any? { |c| cx > c[0] && cx < c[2] && cy > c[1] && cy < c[3] }
          end
        end
      end

      # Cut points along one axis (0 = u, 1 = v) from the edges of the rectangles. Edges within the minimum of the first edge of
      # their group are merged; the lowest edge and the highest edge are kept as they are, so the chain spans the whole object.
      def self.chain(rects, axis, min_mm)
        values = rects.flat_map { |r| [r[axis], r[axis + 2]] }.sort
        return [] if values.empty?
        groups = []
        values.each do |value|
          if groups.empty? || value - groups.last.first > min_mm then groups << [value] else groups.last << value end
        end
        cuts = groups.each_with_index.map { |group, index| index == groups.length - 1 ? group.last : group.first }
        cuts.length < 2 ? [] : cuts
      end

      # Dimension notes for one placed view. entry: a plan entry (x, y, w, h, scale on paper in mm). found: { 'parts', 'frame' }
      # from `parts`; the frame is centred in the viewport, as the dialog and LayOut place the object. ids: yields a new code.
      def self.items(entry, found, mode, min_mm, paper)
        return [] unless MODES.include?(mode) && mode != 'off'
        scale = entry['scale'].to_f
        return [] unless scale > 0 && found && found['frame']
        shown = visible(found['parts'].reject { |part| part['excluded'] }, min_mm)
        return [] if shown.empty?
        rects = shown.map { |part| part['rect'] }
        frame = found['frame']
        uc = (frame[0] + frame[2]) / 2.0
        vc = (frame[1] + frame[3]) / 2.0
        px = ->(u) { entry['x'] + entry['w'] / 2.0 + (u - uc) / scale }
        py = ->(v) { entry['y'] + entry['h'] / 2.0 - (v - vc) / scale }
        left, bottom, right, top = rects.map { |r| r[0] }.min, rects.map { |r| r[1] }.min, rects.map { |r| r[2] }.max, rects.map { |r| r[3] }.max
        step = [[150.0 / scale, 5.0].max, 10.0].min
        notes = []
        add = lambda do |x1, y1, x2, y2, offset|
          next if Math.hypot(x2 - x1, y2 - y1) < LayoutDoc::DIM_MIN_MM
          next unless [x1, x2].all? { |x| x >= 0 && x <= paper[0] } && [y1, y2].all? { |y| y >= 0 && y <= paper[1] }
          notes << { 'type' => 'dim', 'x1' => x1.round(2), 'y1' => y1.round(2), 'x2' => x2.round(2), 'y2' => y2.round(2), 'offset' => offset.round(1), 'scale' => scale,
                    'color' => LayoutDoc::DEFAULT_COLOR, 'size' => LayoutDoc::DIM_TEXT_SIZE_DEFAULT, 'weight' => LayoutDoc::DIM_WEIGHT_DEFAULT, 'layer' => 'dims' }
        end
        yb = py.call(bottom)
        xr = px.call(right)
        if mode == 'two'
          [chain(rects, 0, min_mm), chain(rects, 1, min_mm)].each_with_index do |cuts, axis|
            next if cuts.length < 3   # one segment equals the overall dimension
            cuts.each_cons(2) do |a, b|
              axis.zero? ? add.call(px.call(a), yb, px.call(b), yb, step) : add.call(xr, py.call(a), xr, py.call(b), step)
            end
          end
        end
        outer = mode == 'two' ? step * 2 : step
        add.call(px.call(left), yb, px.call(right), yb, outer)
        add.call(xr, py.call(bottom), xr, py.call(top), outer)
        notes
      end

      # { 'parts' => [{ 'rect', 'depth', 'excluded' }], 'frame' => [u0, v0, u1, v1] } of the scene, or nil when it cannot be measured
      # (not a VGD scene, a perspective view). Hidden parts count for the frame only; parts on an excluded tag stay in 'parts' marked.
      def self.parts(model, page, exclude_tags)
        return nil if page.camera.perspective?
        paths = SceneStore.owned?(page) ? SceneStore.metadata(page)['paths'] : nil
        return nil unless paths.is_a?(Array) && !paths.empty?
        camera = page.camera
        axes = basis(camera)
        state = { page: page, axes: axes, exclude: exclude_tags.map { |tag| tag.to_s.downcase }, parts: [], frame: nil }
        paths.each do |ids|
          path, transform, entities = Geometry.resolve(model, ids)
          flags = { hidden: false, excluded: false }
          path.each { |entity| flags = merge_flags(state, entity, flags) }
          walk(entities, transform, flags, state, path.last)
        end
        return nil if state[:frame].nil?
        { 'parts' => state[:parts].first(MAX_PARTS), 'frame' => state[:frame] }
      end

      def self.basis(camera)
        direction = (camera.target - camera.eye).normalize
        right = direction.cross(camera.up).normalize
        up = right.cross(direction).normalize
        [right.to_a, up.to_a, direction.to_a]
      end

      def self.merge_flags(state, entity, flags)
        layer = entity.respond_to?(:layer) ? entity.layer : nil
        shown = layer.nil? ? true : (state[:page].respond_to?(:get_visibility) ? state[:page].get_visibility(layer) : layer.visible?)
        tag = layer && layer.respond_to?(:name) ? layer.name.to_s.downcase : ''
        { hidden: flags[:hidden] || (entity.respond_to?(:hidden?) && entity.hidden?) || !shown,
          excluded: flags[:excluded] || state[:exclude].include?(tag) }
      end

      def self.walk(entities, transform, flags, state, owner)
        children = entities.select { |entity| Geometry.instance?(entity) }
        if children.empty?
          leaf(owner, transform, flags, state)
          return
        end
        children.each do |child|
          inner = merge_flags(state, child, flags)
          below = child.is_a?(Sketchup::Group) ? child.entities : child.definition.entities
          walk(below, transform * child.transformation, inner, state, child)
        end
      end

      def self.leaf(entity, transform, flags, state)
        bounds = entity.definition.bounds
        return if bounds.empty?
        right, up, direction = state[:axes]
        coords = (0..7).map do |index|
          p = bounds.corner(index).transform(transform).to_a
          [right, up, direction].map { |axis| (p[0] * axis[0] + p[1] * axis[1] + p[2] * axis[2]) * MM_PER_INCH }
        end
        rect = [coords.map { |c| c[0] }.min, coords.map { |c| c[1] }.min, coords.map { |c| c[0] }.max, coords.map { |c| c[1] }.max]
        frame = state[:frame]
        state[:frame] = frame ? [[frame[0], rect[0]].min, [frame[1], rect[1]].min, [frame[2], rect[2]].max, [frame[3], rect[3]].max] : rect
        return if flags[:hidden]
        state[:parts] << { 'rect' => rect, 'depth' => [coords.map { |c| c[2] }.min, coords.map { |c| c[2] }.max], 'excluded' => flags[:excluded] }
      end
    end
  end
end
