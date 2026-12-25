# encoding: UTF-8

module VGD
  module ClaudeChat
    # Tạo scene hàng loạt: mặt bằng, trần nhìn lên, bốn mặt đứng và phối cảnh từng phòng. Mỗi mặt bằng, mặt đứng có một mặt cắt riêng.
    # Không sửa, không xoá scene hay mặt cắt của người dùng. Xong thì trả lại góc nhìn, tag, mặt cắt, scene đang mở như trước khi chạy.
    class Scenes
      TABLE = 'VGD_ClaudeChat_Scene'.freeze
      KEY = 'tao'.freeze
      KINDS = %w[mat_bang tran mat_dung phoi_canh].freeze
      MM = 1 / 25.4
      MAX = 80
      EYE = 1600 * MM
      # Đồ sát tường sau lưng người nhìn thì cắt bỏ, để không che mặt đứng
      BEHIND = 1100 * MM
      # Sàn có thể chạy dưới chân tường dày chừng này
      WALL = 450 * MM

      attr_reader :made, :notes, :removed

      def initialize(model, survey)
        @model = model
        @survey = survey
        @made = []
        @notes = []
        @removed = 0
      end

      # Tên các scene sẽ tạo, để hỏi trước
      def plan(kinds, rooms)
        floors(rooms).flat_map { |name, _| [("Mặt bằng#{name}" if kinds.include?('mat_bang')), ("Trần nhìn lên#{name}" if kinds.include?('tran'))] }.compact +
          rooms.flat_map { |r| (kinds.include?('mat_dung') ? %w[A B C D].map { |l| "#{r.name} - Mặt đứng #{l}" } : []) + (kinds.include?('phoi_canh') ? ["#{r.name} - Phối cảnh"] : []) }
      end

      # height: cao độ cắt mặt bằng tính từ sàn (mm). again: bỏ scene cùng tên do công cụ này tạo lần trước rồi làm lại
      def run(kinds, rooms, height, again)
        before = snapshot
        @model.start_operation('Tạo scene', true)
        begin
          drop_old(plan(kinds, rooms)) if again
          floors(rooms).each do |name, group|
            seen_from_above("Mặt bằng#{name}", group, height, -1) if kinds.include?('mat_bang')
            seen_from_above("Trần nhìn lên#{name}", group, height, 1) if kinds.include?('tran')
          end
          rooms.each do |room|
            %w[A B C D].each_with_index { |letter, i| elevation(room, letter, i) } if kinds.include?('mat_dung')
            perspective(room) if kinds.include?('phoi_canh')
          end
        ensure
          restore(before)
        end
        yield if block_given?
        @model.commit_operation
      rescue StandardError
        @model.abort_operation
        raise
      end

      private

      # Các phòng cùng tầng: [[đuôi tên, các phòng]]
      def floors(rooms)
        groups = []
        rooms.sort_by { |r| @survey.floor_level(r) }.each do |room|
          last = groups.last
          last && @survey.floor_level(room) - @survey.floor_level(last[0]) < Survey::STOREY ? last << room : groups << [room]
        end
        groups.size == 1 ? [['', groups[0]]] : groups.each_with_index.map { |g, i| [" tầng #{i + 1}", g] }
      end

      # ---- từng loại

      def seen_from_above(name, rooms, height, way)
        level = rooms.map { |r| @survey.floor_level(r) }.min
        low, high = reach(rooms.flat_map(&:things))
        center = [(low[0] + high[0]) / 2, (low[1] + high[1]) / 2, level + height * MM]
        look = [0, 0, way]
        section = cut(center, look, name)
        far = high[2] - low[2] + 1000
        frame(center, look, [0, 1, 0], high[0] - low[0], high[1] - low[1], far)
        add(name, section)
      end

      # Mặt đứng A nhìn theo chiều dài trục phòng, B, C, D quay tiếp theo chiều kim đồng hồ
      def elevation(room, letter, turn)
        u, v = frame_of(room)
        look = [v, u, v.map { |c| -c }, u.map { |c| -c }][turn]
        side = Solids.cross(look, [0, 0, 1])
        floor = @survey.floor_level(room)
        points = body(room)
        near, away = Solids.span(points, look)
        left, right = Solids.span(points, side)
        around = @survey.around(room)
        top = [around.map { |t| @survey.box(t).high[2] }.max, floor + 1000 * MM].max
        place = near + cut_depth(around, look, near, away)
        center = [0, 1, 2].map { |i| look[i] * place + side[i] * (left + right) / 2 + (i == 2 ? (floor + top) / 2 : 0) }
        name = "#{room.name} - Mặt đứng #{letter}"
        section = cut(center, look, name)
        frame(center, look, [0, 0, 1], right - left, top - floor, away - near + 1000)
        add(name, section)
      end

      # Lùi mặt cắt qua khỏi tường sau lưng rồi qua khỏi đồ sát tường đó, không quá nửa phòng.
      # Tường xét từng mặt, vì cả bốn tường của phòng có thể là một khối
      def cut_depth(things, look, near, away)
        limit = (away - near) / 2
        wall = things.select { |t| t.kind == 'tuong' }.flat_map { |t| @survey.faces(t) }.select { |s| Solids.dot(s.normal, look).abs > 0.98 }
                     .map { |s| Solids.dot(s.loops[0][0], look) - near }.select { |d| d.between?(0, [WALL, limit].min) }.max.to_f
        fronts = things.select { |t| %w[do cua cua_so len].include?(t.kind) }.map do |thing|
          low, high = Solids.span(@survey.box(thing).points, look).map { |d| d - near }
          high if low < wall + 200 * MM && high.between?(wall, wall + BEHIND)
        end.compact
        [[(fronts + [wall]).max + 10 * MM, 30 * MM].max, limit].min
      end

      def perspective(room)
        u, v = frame_of(room)
        points = body(room)
        a = Solids.span(points, u)
        b = Solids.span(points, v)
        eye_level = @survey.floor_level(room) + EYE
        at = ->(s, t) { p = Solids.plus(u.map { |c| c * (a[0] + (a[1] - a[0]) * s) }, v.map { |c| c * (b[0] + (b[1] - b[0]) * t) }); [p[0], p[1], eye_level] }
        corners = [[0.12, 0.12], [0.88, 0.12], [0.88, 0.88], [0.12, 0.88]]
        free = corners.select { |s, t| open?(room, at[s, t]) }
        @notes << "#{room.name}: góc nào cũng vướng đồ, phối cảnh có thể bị che." if free.empty?
        s, t = free.first || corners.first
        camera(at[s, t], Solids.plus(at[1 - s, 1 - t], [0, 0, -300 * MM]), [0, 0, 1]) { |c| c.fov = 60.0 }
        @model.entities.active_section_plane = nil
        add("#{room.name} - Phối cảnh", nil)
      end

      # Đứng trong phòng và không nằm trong món nào
      def open?(room, point)
        return false if room.floors.any? && !@survey.inside?(room, point)

        room.things.none? do |thing|
          next if %w[san tran tuong khac].include?(thing.kind)

          box = @survey.box(thing)
          box.axes.all? { |axis| Solids.span(box.points, axis).then { |low, high| Solids.dot(point, axis).between?(low - 100 * MM, high + 100 * MM) } }
        end
      end

      # Hai trục của phòng, theo cạnh dài nhất của mặt sàn, để phòng xoay chéo vẫn nhìn thẳng góc. Trục v gần hướng +Y nhất
      def frame_of(room)
        edges = @survey.outline(room).flat_map { |loops| loops[0].each_with_index.map { |p, i| Solids.minus(loops[0][(i + 1) % loops[0].size] + [0], p + [0]) } }
        long = Solids.unit(edges.max_by { |e| Solids.length(e) } || [1, 0, 0]) || [1, 0, 0]
        options = [long, [-long[1], long[0], 0]].flat_map { |a| [a, a.map { |c| -c }] }
        v = options.max_by { |a| a[1].round(6) }
        [[v[1], -v[0], 0], v]
      end

      # Mặt sàn cho đúng lòng phòng; không có sàn thì lấy hộp bao các món
      def body(room)
        flat = @survey.outline(room).flat_map { |loops| loops[0].map { |p| [p[0], p[1], 0] } }
        return flat if flat.any?

        low, high = reach(room.things)
        [[low[0], low[1], 0], [high[0], low[1], 0], [high[0], high[1], 0], [low[0], high[1], 0]]
      end

      def reach(things)
        Solids.limits(things.flat_map { |t| [@survey.box(t).low, @survey.box(t).high] })
      end

      # ---- mặt cắt, góc nhìn, scene

      def cut(point, look, name)
        plane = @model.entities.add_section_plane([Geom::Point3d.new(*point), Geom::Vector3d.new(*look)])
        plane.name = name if plane.respond_to?(:name=)
        plane.set_attribute(TABLE, KEY, name)
        # Ẩn khung mặt cắt cho khỏi rối, vẫn cắt như thường (VGD Scenes cũng làm vậy)
        plane.hidden = true
        @model.entities.active_section_plane = plane
        @model.rendering_options['DisplaySectionCuts'] = true
        plane
      end

      # Nhìn song song, vừa khung với 10% lề
      def frame(center, look, up, width, height, far)
        view = @model.active_view
        aspect = view.vpwidth.to_f / [view.vpheight, 1].max
        eye = 3.times.map { |i| center[i] - look[i] * far }
        camera(eye, center, up) do |c|
          c.perspective = false
          c.height = [height, width / aspect].max * 1.1
        end
      end

      def camera(eye, target, up)
        camera = Sketchup::Camera.new(Geom::Point3d.new(*eye), Geom::Point3d.new(*target), Geom::Vector3d.new(*up))
        yield camera
        @model.active_view.camera = camera
      end

      def add(name, section)
        name = free_name(name)
        section.name = name if section.respond_to?(:name=)
        page = @model.pages.add(name)
        section&.set_attribute(TABLE, KEY, name)
        page.set_attribute(TABLE, KEY, name)
        page.set_attribute(TABLE, 'goc', signature(page.camera))
        @made << name
      end

      # Trùng tên với scene đang có thì thêm số, không đè
      def free_name(name)
        names = @model.pages.map(&:name)
        return name unless names.include?(name)

        number = 2
        number += 1 while names.include?("#{name} (#{number})")
        "#{name} (#{number})"
      end

      # Chỉ bỏ scene do công cụ này tạo, còn đúng tên và đúng góc nhìn như lúc tạo; người dùng đã chỉnh thì để nguyên
      def drop_old(names)
        base = ->(name) { name.to_s.sub(/ \(\d+\)\z/, '') }
        mine = @model.pages.select { |page| names.include?(base[page.get_attribute(TABLE, KEY)]) }
        kept, gone = mine.partition { |page| page.name != page.get_attribute(TABLE, KEY) || page.get_attribute(TABLE, 'goc') != signature(page.camera) }
        cuts = gone.map(&:name)
        gone.each { |page| @model.pages.erase(page) }
        @model.entities.select { |e| e.respond_to?(:get_plane) && cuts.include?(e.get_attribute(TABLE, KEY)) }.each(&:erase!)
        @removed = gone.size
        @notes << "Giữ nguyên #{kept.size} scene cũ vì đã được chỉnh tay: #{kept.map(&:name).join(', ')}." if kept.any?
      end

      def signature(camera)
        [camera.eye, camera.target].flat_map { |p| p.to_a.map { |v| v.to_f.round(1) } }.join(',')
      end

      # ---- trạng thái của người dùng

      def snapshot
        view = @model.active_view
        options = page_options
        { camera: copy(view.camera), tags: @model.layers.map { |l| [l, l.visible?] }, section: @model.entities.active_section_plane, page: @model.pages.selected_page,
          render: @model.rendering_options.map { |k, v| [k, v] }, hidden: hidden, move: options && options['ShowTransition'] }
      end

      def page_options
        @model.options['PageOptions']
      end

      # Nhóm nào đang ẩn; mở lại scene cũ có thể làm đổi
      def hidden
        ([@model.entities] + @model.definitions.reject(&:image?).map(&:entities)).flat_map { |list| list.select { |e| e.respond_to?(:definition) } }.map { |e| [e, e.hidden?] }
      end

      def restore(before)
        options = page_options
        options['ShowTransition'] = false if options
        pages = @model.pages
        # Mở lại scene cũ làm đổi góc nhìn, tag, kiểu hiển thị, nên phải làm trước rồi mới trả các phần kia
        pages.selected_page = before[:page] if before[:page] && !before[:page].equal?(pages.selected_page)
        before[:render].each { |key, value| @model.rendering_options[key] = value if @model.rendering_options[key] != value }
        before[:hidden].each { |entity, was| entity.hidden = was if entity.valid? && entity.hidden? != was }
        before[:tags].each { |tag, was| tag.visible = was if tag.valid? && tag.visible? != was }
        section = before[:section]
        @model.entities.active_section_plane = section && section.valid? ? section : nil
        @model.active_view.camera = before[:camera]
        options['ShowTransition'] = before[:move] if options
      end

      def copy(camera)
        same = Sketchup::Camera.new(camera.eye, camera.target, camera.up, camera.perspective?)
        same.aspect_ratio = camera.aspect_ratio unless camera.aspect_ratio.zero?
        camera.perspective? ? same.fov = camera.fov : same.height = camera.height
        same
      end
    end
  end
end
