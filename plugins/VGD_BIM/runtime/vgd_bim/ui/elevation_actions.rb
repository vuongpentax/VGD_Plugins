require 'json'

module VGD
  module BIM
    module UI
      # Phần của cửa sổ BIM lo cho việc nhập cao độ trong Bảng khối lượng: dời món lên / xuống theo trục Z tới đúng cao độ đã nhập.
      # ĐỔI HÌNH HỌC model (xem Elevation, và mục "Nhập cao độ" của CLAUDE.md). Trộn vào UI::Dialog (dùng @model, @table_records...).
      module ElevationActions
        OPERATION_NAME = 'VGD_BIM · Đặt cao độ'.freeze

        def register_elevation_callbacks
          @dialog.add_action_callback('table_set_elevation') { |_ctx, payload| safely { table_set_elevation(JSON.parse(payload)) } }
        end

        # payload: {'indexes' => [...], 'field' => 'elev_origin' | 'elev_level', 'value' => cao độ đích (số, mm)}.
        # Vị trí và cao độ sàn tầng đọc lại từ model lúc này (không tin số trong bảng nếu bảng đã cũ); cả đợt là một bước hoàn tác.
        def table_set_elevation(payload)
          check_model!
          field = payload['field']
          raise ArgumentError, 'Cột này không nhập cao độ được.' unless Elevation::FIELDS.include?(field)
          value = Elevation.value!(payload['value'])
          indexes = table_indexes(payload)
          raise "Mỗi lần nhập cao độ tối đa #{Elevation::MAX_BATCH} đối tượng. Hãy chọn ít hơn." if indexes.size > Elevation::MAX_BATCH
          records = indexes.to_h { |index| [index, @table_records.fetch(index) { raise 'Bảng đã cũ. Hãy làm mới bảng.' }] }
          raise 'Đối tượng không còn tồn tại. Hãy làm mới bảng.' unless records.values.all? { |record| record[:path].all?(&:valid?) }
          floors = Levels.read(@model).to_h { |level| [level['id'], level['elevation']] }
          items = records.map { |index, record| elevation_item(index, record, floors) }
          plan = Elevation.plan(items, field, value)
          notes = Elevation.notes(plan)
          if plan[:moves].empty?
            raise "Không dời được món nào.#{notes}" if plan[:same].empty?
            return emit('message', {text: "Các món đã ở đúng cao độ đó, không cần dời.#{notes}"})
          end
          return unless elevation_confirmed?(plan[:moves].size, field, value)
          Data.transaction(@model, OPERATION_NAME) { elevation_apply(records, plan[:moves] + plan[:same]) }
          table_build
          show_outline
          emit('message', {text: "Đã dời #{plan[:moves].size} món tới cao độ #{Elevation.mm_text(value)} mm #{field == 'elev_level' ? 'so với sàn tầng' : 'so với cốt 0'}.#{notes}"})
        end

        private

        # Hỏi xác nhận khi dời nhiều món một lúc (tránh dời nhầm hàng loạt, nhất là nhầm đơn vị).
        def elevation_confirmed?(count, field, value)
          return true if count < Elevation::CONFIRM_FROM
          base = field == 'elev_level' ? 'so với sàn tầng của từng món' : 'so với cốt 0'
          ::UI.messagebox("Dời #{count} món tới cao độ gốc trục #{Elevation.mm_text(value)} mm #{base}?\n\nBấm Hoàn tác (Ctrl+Z) một lần để trả lại cả đợt.", ::MB_YESNO) == ::IDYES
        end

        # Biến đổi thế giới của phần tử cha (tích các phần tử trong đường dẫn trừ chính nó), tính lại lúc này.
        def elevation_parent(record)
          Geometry.path_transform(record[:path][0...-1])
        end

        # Gốc trục của món trong hệ thế giới, tính lại lúc này (inch).
        def elevation_origin(record)
          (elevation_parent(record) * record[:entity].transformation).origin
        end

        def elevation_item(index, record, floors)
          {index: index, z: elevation_origin(record).z.to_f * Geometry::INCH_MM,
           floor: floors[Levels.entity_level(record[:entity])],
           locked: record[:path].any? { |node| node.respond_to?(:locked?) && node.locked? },
           shared: record[:path][0...-1].any? { |node| Geometry.definition(node).instances.size > 1 }}
        end

        # Dời từng món: cha (cấp nông) trước con (cấp sâu) để món con không bị cha kéo lệch sau khi đã đặt. Mỗi món tính độ dời từ vị
        # trí lúc này; sau khi đặt kiểm tra Z đúng cao độ đích và X, Y không đổi, sai thì ném lỗi để hủy cả thao tác.
        def elevation_apply(records, moves)
          ordered = moves.sort_by { |move| records[move[:index]][:path].size }
          ordered.each do |move|
            record = records[move[:index]]
            entity = record[:entity]
            parent = elevation_parent(record)
            before = elevation_origin(record)
            dz = move[:target] - before.z.to_f * Geometry::INCH_MM
            next if dz.abs < Elevation::TOLERANCE_MM
            lift = ::Geom::Transformation.translation([0, 0, dz / Geometry::INCH_MM])
            entity.transformation = parent.inverse * lift * parent * entity.transformation
            after = elevation_origin(record)
            drift = [(after.x - before.x).abs, (after.y - before.y).abs].max * Geometry::INCH_MM
            raise 'Kiểm tra sau khi dời không khớp (vị trí ngang bị lệch). Đã hủy, model không đổi.' if drift > Elevation::CHECK_MM
          end
          wrong = ordered.count { |move| (elevation_origin(records[move[:index]]).z.to_f * Geometry::INCH_MM - move[:target]).abs > Elevation::CHECK_MM }
          raise 'Kiểm tra sau khi dời không khớp (cao độ không đúng). Đã hủy, model không đổi.' if wrong.positive?
        end
      end
    end
  end
end
