require 'json'
require_relative 'storage'
require_relative 'model_settings'
require_relative 'images'
require_relative 'preset'
require_relative 'front'
require_relative 'measure'
require_relative 'custom_columns'
require_relative 'vgd_id'
require_relative 'structure_source'
require_relative 'object_code'
require_relative 'levels'
require_relative 'rooms'
require_relative 'material_library'

module VGD
  module BIM
    # Bảng đối tượng kiểu Auto Info: mỗi group / component là một dòng.
    # Đơn vị: chiều dài mm; diện tích m²; thể tích m³; số lượng cái.
    # Diện tích (X*Z), (X*Y) là theo khung bao quanh đối tượng (bounding box).
    module Table
      SECTION = 'VGD_BIM'.freeze
      PRESET_KEY = 'table_presets'.freeze
      UNTAGGED_GROUP = 'Chưa phân loại'.freeze
      MM3_PER_IN3 = 25.4**3

      # Thứ tự cột theo Auto Info. kind: text | number | sum | status.
      # editable: name / description / status (sửa trực tiếp trong bảng).
      COLUMNS = [
        {key: 'ordinal', label: '#', kind: 'text'},
        {key: 'image', label: 'Ảnh', kind: 'image'},
        {key: 'image_location', label: 'Ảnh vị trí', kind: 'image_location'},
        {key: 'image_extra1', label: 'Ảnh 3', kind: 'image_extra1'},
        {key: 'image_extra2', label: 'Ảnh 4', kind: 'image_extra2'},
        {key: 'entity', label: 'Loại', kind: 'text'},
        {key: 'definition', label: 'Họ', kind: 'text'},
        {key: 'instance', label: 'Tên', kind: 'text', editable: 'name'},
        {key: 'code', label: 'Mã đối tượng', kind: 'text', editable: 'code'},
        {key: 'vgd_id', label: 'VGD ID', kind: 'text'},
        {key: 'level', label: 'Tầng', kind: 'text', editable: 'level'},
        {key: 'room', label: 'Phòng', kind: 'text', editable: 'room'},
        {key: 'description', label: 'Mô tả', kind: 'text', editable: 'description'},
        {key: 'lenX', label: 'Rộng (X) mm', kind: 'number'},
        {key: 'lenY', label: 'Dài (Y) mm', kind: 'number'},
        {key: 'lenZ', label: 'Cao (Z) mm', kind: 'number'},
        {key: 'lenXZ', label: '(X) x (Z) mm', kind: 'text'},
        {key: 'lenXY', label: '(X) x (Y) mm', kind: 'text'},
        {key: 'lenXYZ', label: '(X) x (Y) x (Z) mm', kind: 'text'},
        {key: 'elev_origin', label: 'Cao độ gốc trục (cốt 0) mm', kind: 'number', editable: 'elev_origin'},
        {key: 'elev_level', label: 'Cao độ gốc trục (sàn tầng) mm', kind: 'number', editable: 'elev_level'},
        {key: 'areaXZ', label: 'Diện tích (X*Z) m²', kind: 'sum'},
        {key: 'areaXY', label: 'Diện tích (X*Y) m²', kind: 'sum'},
        {key: 'areaFace', label: 'Diện tích mặt m²', kind: 'sum'},
        {key: 'areaProjected', label: 'Diện tích chiếu bằng m²', kind: 'sum'},
        {key: 'volume', label: 'Thể tích m³', kind: 'sum'},
        {key: 'ifc', label: 'Loại IFC', kind: 'text'},
        {key: 'tag', label: 'Phân loại thẻ', kind: 'text', editable: 'tag'},
        {key: 'tag_group', label: 'Nhóm hạng mục', kind: 'text'},
        {key: 'material', label: 'Vật liệu', kind: 'text', editable: 'material'},
        {key: 'status', label: 'Tình trạng', kind: 'status', editable: 'status'},
        {key: 'owner', label: 'Xuất xứ', kind: 'text', editable: 'owner'},
        {key: 'url', label: 'Liên kết', kind: 'text', editable: 'url'},
        {key: 'size', label: 'Quy cách', kind: 'text', editable: 'size'},
        {key: 'price', label: 'Đơn giá', kind: 'number', editable: 'price'},
        {key: 'quantity', label: 'Số lượng', kind: 'sum'},
        {key: 'total', label: 'Thành tiền', kind: 'sum'},
        {key: 'calc_category', label: 'Hạng mục (suy ra từ tag)', kind: 'text'},
        {key: 'calc_method', label: 'Cách tính', kind: 'text', editable: 'calc_method'},
        {key: 'calc_qty', label: 'Khối lượng tính', kind: 'calc'},
        {key: 'calc_unit', label: 'Đơn vị tính', kind: 'text'},
        {key: 'calc_total', label: 'Thành tiền (theo khối lượng tính)', kind: 'sum'},
        {key: 'mat_code', label: 'Mã vật liệu', kind: 'text'},
        {key: 'mat_price', label: 'Đơn giá vật liệu', kind: 'number'},
        {key: 'mat_waste', label: 'Hao hụt vật liệu %', kind: 'number'},
        {key: 'mat_qty', label: 'Khối lượng có hao hụt', kind: 'number'},
        {key: 'mat_cost', label: 'Thành tiền (theo vật liệu)', kind: 'sum'},
        {key: 'front', label: 'Mặt trước', kind: 'text'},
        {key: 'front_state', label: 'Độ tin cậy mặt trước', kind: 'text'},
        {key: 'measure_note', label: 'Ghi chú số đo', kind: 'text'}
      ].freeze
      COLUMN_KEYS = COLUMNS.map { |column| column[:key] }.freeze

      # Cột chuẩn + cột người dùng thêm tay (CustomColumns, lưu trên máy). Dùng khi kiểm tra tên cột của preset / trạng thái bảng.
      def self.columns
        COLUMNS + CustomColumns.columns
      end

      def self.column_keys
        COLUMN_KEYS + CustomColumns.keys
      end

      STATUS_LABELS = {'new' => 'Mới', 'existing' => 'Hiện hữu', 'reuse' => 'Dùng lại', 'temporary' => 'Tạm thời', 'removed' => 'Loại bỏ'}.freeze

      # Preset có sẵn (xem Preset::BUILT_IN). Preset do người dùng lưu nằm trong custom_presets.
      BUILT_IN_PRESETS = Preset::BUILT_IN
      BUILT_IN_NAMES = BUILT_IN_PRESETS.map { |preset| preset['name'] }.freeze

      def self.presets
        BUILT_IN_PRESETS.map { |preset| preset.merge('builtin' => true) } + custom_presets.map { |preset| preset.merge('builtin' => false) }
      end

      # Preset đã lưu. Preset cũ chỉ có cột thì được bổ sung tiêu đề rỗng và thiết lập mặc định.
      # Preset trùng tên preset có sẵn bị ẩn để không hiện hai preset cùng tên.
      def self.custom_presets
        raw = Storage.read('table_presets', SECTION, PRESET_KEY)
        return [] unless raw.is_a?(Array)
        raw.map { |item| sanitize_preset(item) rescue nil }.compact.reject { |preset| BUILT_IN_NAMES.include?(preset['name']) }
      rescue ArgumentError => error
        BIM.log("Table presets invalid: #{error.message}")
        []
      end

      # Preset đã lưu / nhập từ bản cũ có thể dùng 5 nhóm cũ: đổi sang nhóm mới tương ứng trước khi kiểm tra.
      def self.sanitize_preset(item)
        item = item.merge('group' => Tags.migrate_group(item['group'])) if item.is_a?(Hash) && item.key?('group')
        Preset.sanitize(item, column_keys, Tags::GROUPS)
      end

      def self.save_preset(name, group, columns, headers = nil, settings = nil)
        preset = sanitize_preset('name' => name, 'group' => group, 'columns' => columns, 'headers' => headers, 'settings' => settings || {})
        raise ArgumentError, 'Tên này trùng với preset có sẵn. Hãy đặt tên khác.' if BUILT_IN_NAMES.include?(preset['name'])
        list = custom_presets.reject { |p| p['name'] == preset['name'] } + [preset]
        raise ArgumentError, "Quá nhiều preset (tối đa #{Preset::MAX_PRESETS})." if list.size > Preset::MAX_PRESETS
        Storage.write('table_presets', list)
        preset
      end

      def self.delete_preset(name)
        list = custom_presets.reject { |p| p['name'] == name.to_s.strip }
        Storage.write('table_presets', list)
      end

      # Nhập preset từ file JSON (định dạng riêng hoặc của plugin tham khảo). Trùng tên preset đã lưu thì ghi đè.
      def self.import_presets(obj)
        obj = obj.merge('presets' => obj['presets'].map { |item| item.is_a?(Hash) && item.key?('group') ? item.merge('group' => Tags.migrate_group(item['group'])) : item }) if obj.is_a?(Hash) && obj['presets'].is_a?(Array)
        obj, custom_list, custom_next = CustomColumns.adopt_from_preset(obj)
        incoming = Preset.import(obj, COLUMN_KEYS + custom_list.map { |column| column['key'] }, Tags::GROUPS, BUILT_IN_NAMES)
        kept = custom_presets.reject { |p| incoming.any? { |i| i['name'] == p['name'] } }
        raise ArgumentError, "Quá nhiều preset (tối đa #{Preset::MAX_PRESETS})." if kept.size + incoming.size > Preset::MAX_PRESETS
        CustomColumns.save(custom_list, custom_next) unless custom_list.empty? && custom_next == 1
        Storage.write('table_presets', kept + incoming)
        incoming
      end

      def self.export_presets
        list = custom_presets
        raise ArgumentError, 'Chưa có preset tự tạo để xuất. Bấm + trong bảng preset để lưu một preset.' if list.empty?
        Preset.export(list, CustomColumns.read)
      end

      # Trạng thái bảng (preset đang dùng, cột, thứ tự, độ rộng, ...) để mở lại vẫn giữ như lần trước.
      VIEW_KEYS = %w[preset group order visible widths density showTotals onlyTop headers settings rowHeight sheets sheet].freeze
      # Sheet của bảng (như sheet của Excel): mỗi sheet nhớ cột hiện / thứ tự / độ rộng, sắp xếp, nhóm theo, bộ lọc và tag loại trừ riêng.
      SHEET_LIMIT = 20
      SHEET_NAME_MAX = 40
      # value: mảng sheet gửi từ giao diện hoặc đọc từ file; mục sai bị bỏ (cột lạ, kiểu lạ), tối đa SHEET_LIMIT sheet. Không còn sheet hợp lệ thì [].
      def self.clean_sheets(value)
        return [] unless value.is_a?(Array)
        keys = column_keys
        value.first(SHEET_LIMIT).each_with_index.filter_map do |raw, index|
          next unless raw.is_a?(Hash)
          name = raw['name'].to_s.strip[0, SHEET_NAME_MAX]
          name = "Sheet#{index + 1}" if name.empty?
          sheet = {'name' => name}
          %w[order visible].each { |k| sheet[k] = Array(raw[k]).map(&:to_s).select { |key| keys.include?(key) }.uniq if raw[k].is_a?(Array) }
          sheet['widths'] = raw['widths'].select { |k, v| keys.include?(k) && v.is_a?(Numeric) && v.finite? } if raw['widths'].is_a?(Hash)
          sort = raw['sort']
          sheet['sort'] = {'key' => sort['key'], 'dir' => sort['dir'] == -1 ? -1 : 1} if sort.is_a?(Hash) && keys.include?(sort['key'])
          sheet['groupBy'] = raw['groupBy'].to_s[0, 40] if raw['groupBy'].is_a?(String)
          sheet['group'] = raw['group'].to_s[0, 100] if raw['group'].is_a?(String)
          sheet['search'] = raw['search'].to_s[0, 200] if raw['search'].is_a?(String)
          sheet['merge'] = raw['merge'] == true if raw.key?('merge')
          lock = SheetLock.clean(raw['lock'])
          sheet['lock'] = lock if lock # sheet khóa: chuỗi mã bền của các món đã khóa (xem SheetLock)
          if raw['exclude_tags'].is_a?(Array)
            begin
              sheet['exclude_tags'] = Measure.parse_tags(raw['exclude_tags'])
            rescue ArgumentError
              nil # danh sách tag loại trừ sai: bỏ mục này, sheet dùng loại trừ chung
            end
          end
          sheet
        end
      end
      ROW_HEIGHT_MIN = 28 # độ cao hàng (điểm ảnh) khi người dùng Ctrl + lăn chuột; 0 = theo mật độ hàng
      ROW_HEIGHT_MAX = 640
      # model: trạng thái bảng riêng của file SketchUp (settings.json cạnh file). Không có thì {} (mặc định).
      def self.view_state(model = nil)
        raw = ModelSettings.read(model)[ModelSettings::VIEW_KEY] if model # trạng thái bảng chỉ lấy từ settings.json của file; file mới thì để mặc định
        return {} unless raw.is_a?(Hash)
        state = raw.select { |k, _| VIEW_KEYS.include?(k) }
        state['group'] = Tags.migrate_group(state['group']) if state['group'].is_a?(String) # trạng thái cũ dùng nhóm cũ
        state['rowHeight'] = row_height(state['rowHeight']) if state.key?('rowHeight') # file sửa tay: giá trị lạ bị bỏ
        state.delete('rowHeight') if state['rowHeight'].nil?
        state['headers'] = Preset.headers(state['headers'], column_keys) if state.key?('headers')
        state['settings'] = Preset.settings(state['settings']) if state.key?('settings')
        clean_sheet_state(state)
        state
      end

      # Ghi vào settings.json của file SketchUp (hoặc giữ trong phiên nếu file chưa lưu). Không còn trạng thái chung trên máy.
      def self.save_view_state(state, model = nil)
        raise ArgumentError, 'Trạng thái bảng không hợp lệ.' unless state.is_a?(Hash)
        clean = state.select { |k, _| VIEW_KEYS.include?(k) }
        %w[order visible].each { |k| clean[k] = Array(clean[k]).map(&:to_s).select { |key| column_keys.include?(key) } if clean.key?(k) }
        clean['widths'] = (clean['widths'].is_a?(Hash) ? clean['widths'] : {}).select { |k, v| column_keys.include?(k) && v.is_a?(Numeric) } if clean.key?('widths')
        clean['rowHeight'] = row_height(clean['rowHeight']) if clean.key?('rowHeight')
        clean.delete('rowHeight') if clean['rowHeight'].nil?
        clean['headers'] = Preset.headers(clean['headers'], column_keys) if clean.key?('headers')
        clean['settings'] = Preset.settings(clean['settings']) if clean.key?('settings')
        clean_sheet_state(clean)
        ModelSettings.write(model, ModelSettings::VIEW_KEY => clean) if model
      end

      # Làm sạch 'sheets' và 'sheet' (chỉ số sheet đang mở) trong trạng thái bảng: không có sheet hợp lệ thì bỏ cả hai.
      def self.clean_sheet_state(state)
        sheets = state.key?('sheets') ? clean_sheets(state['sheets']) : []
        if sheets.empty?
          state.delete('sheets')
          state.delete('sheet')
        else
          state['sheets'] = sheets
          index = state['sheet']
          state['sheet'] = index.is_a?(Integer) && index >= 0 && index < sheets.size ? index : 0
        end
        state
      end

      # 0 (theo mật độ hàng) hoặc số điểm ảnh làm tròn, kẹp trong giới hạn; không phải số thì nil (bỏ).
      def self.row_height(value)
        return nil unless value.is_a?(Numeric) && value.finite?
        return 0 if value <= 0
        value.round.clamp(ROW_HEIGHT_MIN, ROW_HEIGHT_MAX)
      end

      def self.tag_groups
        Tags.load.each_with_object({}) { |tag, map| map[Tags.key(tag['name'])] = tag['group'] }
      end

      def self.path_key(path)
        path.map(&:entityID).join('/')
      end

      # Dựng dòng của bảng cho các đối tượng đã chọn.
      # deep = false (mặc định): chỉ đọc đúng các đối tượng đang chọn.
      # deep = true: đọc thêm mọi group / component lồng bên trong.
      # Chỉ group / component, không đọc mặt riêng lẻ, không đọc cả model.
      # context: {path:, transform:} là ngữ cảnh (group đang mở) lúc quét đối tượng. Bấm một dòng con làm SketchUp mở sâu vào group cha,
      # nhưng phạm vi quét vẫn là đối tượng ở cấp lúc quét, nên dựng lại bảng phải dùng ngữ cảnh lúc quét; không truyền thì dùng ngữ cảnh đang mở.
      def self.build(model, entities, deep = false, projected: false, measure: nil, context: nil)
        records = []
        path = context ? context[:path] : (model.active_path || [])
        transform = context ? context[:transform] : Geometry.path_transform(path)
        if deep
          Scanner.walk(entities, transform, path, [], nil, false, faces: false) do |record|
            records << record if Data.supported?(record[:entity]) && record[:entity].valid?
          end
        else
          context_locked = path.any? { |e| e.respond_to?(:locked?) && e.locked? }
          entities.each do |entity|
            next unless Data.supported?(entity) && entity.valid?
            next if StructureSource.grid?(entity) # lưới trục của VGD Structure chỉ là bản vẽ, không phải món
            if StructureSource.container?(entity) # chọn nhóm chứa cột / dầm / tường / sàn / trần của VGD Structure thì lấy các phần tử bên trong làm dòng
              inner = transform * entity.transformation
              entity.entities.each do |child|
                next unless Data.supported?(child) && child.valid?
                records << {entity: child, path: path + [entity, child], transform: inner * child.transformation, locked: context_locked || entity.locked? || child.locked?}
              end
              next
            end
            records << {entity: entity, path: path + [entity], transform: transform * entity.transformation,
                        locked: context_locked || entity.locked?}
          end
        end
        records, hidden = drop_excluded_tags(records, path.size, measure ? measure.tags : [])
        records = records.reject { |record| Rooms.volume_entity?(record[:entity]) || StructureSource.container?(record[:entity]) || record[:path].any? { |e| StructureSource.grid?(e) } } # khối phòng của VGD_Room, nhóm chứa và lưới trục (kể cả ký hiệu bên trong) của VGD Structure: không phải món, không tính khối lượng
        groups = tag_groups
        index_of = {}
        records.each_with_index { |record, i| index_of[path_key(record[:path])] = i }
        image_folder = model.respond_to?(:guid) ? Images.dir(model) : nil # một lần cho cả bảng
        overrides = Quantity.overrides # cách tính ghi đè theo tag, đọc một lần cho cả bảng
        custom = CustomColumns.read # cột thêm tay, đọc một lần cho cả bảng
        rows = records.each_with_index.map { |record, i| row_for(record, i, groups, projected: projected, measure: measure, overrides: overrides, custom: custom).merge(image_state(model, record[:entity], image_folder)) }
        library = MaterialLibrary.read # thư viện vật liệu (trên máy), đọc một lần cho cả bảng
        levels = Levels.read(model) # tầng của công trình (lưu trong model); đọc một lần cho cả bảng
        level_names = levels.to_h { |level| [level['id'], level['name']] }
        level_floors = levels.to_h { |level| [level['id'], level['elevation']] } # cao độ sàn tầng (mm so với cốt 0)
        room_names = Rooms.read(model).to_h { |room| [room['id'], room['number'].empty? ? room['name'] : "#{room['number']} · #{room['name']}"] }
        records.each_with_index do |record, i|
          lid = Levels.entity_level(record[:entity])
          entry = MaterialLibrary.find(library, rows[i][:material])
          priced = MaterialLibrary.cost(entry, rows[i][:calc_method], rows[i][:calc_qty], unit: rows[i][:calc_unit])
          rows[i].merge!(mat_code: entry ? entry['code'] : '', mat_price: entry ? entry['price'] : nil, mat_waste: entry ? entry['waste'] : nil, mat_qty: priced[:qty], mat_cost: priced[:cost], mat_unit_ok: !entry.nil? && entry['unit'] == rows[i][:calc_unit], mat_note: priced[:note].to_s)
          rows[i][:level_id] = lid
          rows[i][:level] = lid.empty? ? rows[i][:struct_level].to_s : level_names.fetch(lid, '(tầng đã xóa)') # món chưa gán tầng BIM thì hiện tầng của VGD Structure
          rows[i][:base_x], rows[i][:base_y], rows[i][:base_z] = base_point(record) # tâm đáy và cao độ đáy món (mm, thế giới) để gợi ý phòng và tầng
          rows[i][:elev_origin] = origin_z(record)
          rows[i][:elev_level] = origin_above_floor(rows[i][:elev_origin], level_floors[lid]) # chưa gán tầng (hoặc tầng đã xóa) thì để trống
          rid = Rooms.entity_room(record[:entity])
          rows[i][:room_id] = rid
          rows[i][:room] = rid.empty? ? '' : room_names.fetch(rid, '(phòng đã xóa)')
        end
        VgdId.duplicates(rows.map { |row| {index: row[:index], pid: row[:pid], guid: row[:vgd_id]} }).flatten.each { |i| rows[i][:vgd_dup] = true } # ID dùng chung giữa các dòng (do copy)
        # Đối tượng cha đang có trong bảng: dùng để tránh cộng trùng khi tính tổng.
        records.each_with_index do |record, i|
          rows[i][:parents] = (1...record[:path].size).map { |n| index_of[path_key(record[:path][0...n])] }.compact
          rows[i][:parent] = parent_label(record)
        end
        {rows: rows, records: records, hidden: hidden}
      end

      # Tâm đáy X, Y và cao độ đáy Z (mm, thế giới) của món, từ MỘT lần tính hộp bao. Không đo được thì [nil, nil, nil].
      def self.base_point(record)
        box = bounding_box(record)
        return [nil, nil, nil] if box.empty?
        scale = Geometry::INCH_MM
        [((box.min.x.to_f + box.max.x.to_f) / 2 * scale).round(1), ((box.min.y.to_f + box.max.y.to_f) / 2 * scale).round(1), (box.min.z.to_f * scale).round(1)]
      rescue StandardError
        [nil, nil, nil]
      end

      # Cao độ Z (mm, so với cốt 0 của model) của gốc hệ trục của món, đã tính cả các group cha bên ngoài (record[:transform] là biến đổi thế giới). Không đo được thì nil.
      def self.origin_z(record)
        z = record[:transform].origin.z.to_f * Geometry::INCH_MM
        z.finite? ? (z.round(1) + 0.0) : nil
      rescue StandardError
        nil
      end

      # Cao độ gốc trục tính từ sàn tầng (mm). Thiếu cao độ món hoặc cao độ sàn tầng thì nil.
      def self.origin_above_floor(origin, floor)
        return nil unless origin.is_a?(Numeric) && floor.is_a?(Numeric)
        (origin - floor).round(1) + 0.0
      end

      # Bỏ dòng gắn tag loại trừ (tên tag đã chuẩn hóa) và mọi món nằm trong nó. Chỉ xét các đối tượng được đọc (từ path[skip..]),
      # không xét group đang mở sửa. Trả về [các dòng còn lại, số dòng bị ẩn].
      def self.drop_excluded_tags(records, skip, tags)
        return [records, 0] if tags.empty?
        kept = records.reject do |record|
          record[:path][skip..].any? { |entity| Measure.tag_excluded?(tags, entity.layer ? entity.layer.name.to_s : '') }
        end
        [kept, records.size - kept.size]
      end

      # Mã bền (persistent_id) và tình trạng ảnh của đối tượng. Ảnh nằm ngoài file SketchUp (xem Images).
      def self.image_state(model, entity, folder = nil)
        pid = entity.respond_to?(:persistent_id) ? entity.persistent_id : nil
        none = {pid: nil, has_image: false, image_stamp: 0, image_url: nil, has_location: false, location_stamp: 0, location_url: nil,
                has_extra1: false, extra1_stamp: 0, extra1_url: nil, has_extra2: false, extra2_stamp: 0, extra2_url: nil}
        return none unless pid.is_a?(Integer) && pid > 0 && model.respond_to?(:guid)
        folder ||= Images.dir(model)
        info = Images.info(model, pid, folder)
        place = Images.info(model, pid, folder, :location)
        extras = Images::EXTRA_KINDS.each_with_object({}) do |kind, out|
          extra = Images.info(model, pid, folder, kind)
          out[:"has_#{kind}"] = extra[:has]
          out[:"#{kind}_stamp"] = extra[:stamp]
          out[:"#{kind}_url"] = extra[:has] ? Images.file_url(model, pid, extra[:stamp], folder, kind) : nil
        end
        # image_url / location_url: giao diện hiện ảnh gốc trực tiếp từ file (không chuyển qua Ruby); chưa có ảnh thì nil.
        {pid: pid, has_image: info[:has], image_stamp: info[:stamp], image_url: info[:has] ? Images.file_url(model, pid, info[:stamp], folder) : nil,
         has_location: place[:has], location_stamp: place[:stamp], location_url: place[:has] ? Images.file_url(model, pid, place[:stamp], folder, :location) : nil}.merge(extras)
      end

      # Tên của đối tượng cha trực tiếp (để nhóm theo cha); cấp gốc của model thì để trống.
      def self.parent_label(record)
        parent = record[:path][-2]
        return '' unless parent
        name = parent.name.to_s
        name.empty? ? Geometry.definition(parent).name.to_s : name
      end

      def self.row_for(record, index, groups, projected: false, measure: nil, overrides: {}, custom: [])
        entity = record[:entity]
        transform = record[:transform]
        dims = Geometry.dimensions(entity, transform, measure: measure)
        body = measure && measure.extent(Geometry.definition(entity))
        width = dims[:width].round(1)
        depth = dims[:depth].round(1)
        height = dims[:height].round(1)
        data = Data.read(entity)
        layer_name = entity.layer ? entity.layer.name.to_s : ''
        tag = %w[Untagged Layer0].include?(layer_name) ? '' : layer_name
        status = data[:status].to_s
        status = 'new' if status.empty?
        faces = Geometry.definition(entity).entities.grep(Sketchup::Face)
        row = {
          index: index,
          entity_type: entity.is_a?(Sketchup::Group) ? 'Nhóm' : 'Thành phần',
          definition: Geometry.definition(entity).name.to_s,
          name: entity.name.to_s,
          description: data[:description].to_s,
          code: data[:code].to_s,
          lenX: width, lenY: depth, lenZ: height,
          areaXZ: (width * height / 1_000_000.0).round(3),
          areaXY: (width * depth / 1_000_000.0).round(3),
          areaFace: faces.sum { |face| Geometry.face_area(face, transform) }.round(3),
          areaProjected: projected ? projected_area(entity, faces, transform) : nil,
          volume: solid_volume(entity, transform),
          tag: tag,
          tag_group: groups.fetch(Tags.key(tag), UNTAGGED_GROUP),
          material: entity.material ? entity.material.display_name.to_s : '',
          status: status,
          locked: record[:locked] ? true : false,
          quantity: 1,
          vgd_id: VgdId.read(entity),
          parents: []
        }.merge(extra_columns(entity, data)).merge(measure_note: body ? body[:note].to_s : '').merge(CustomColumns.values(entity, custom)).merge(StructureSource.row_fields(entity)).merge(source_plugin: source_plugin(entity))
        row.merge(Quantity.row_fields(row, tag, row[:tag_group], data, overrides)) # hạng mục / cách tính / khối lượng suy ra từ tag (tính ảo, không ghi vào món)
      end

      # Mã plugin dựng hình đã tạo món (VGD_BIM_SOURCE.plugin), để nút "Sửa bằng plugin dựng hình" biết gọi ai; rỗng nếu không có.
      def self.source_plugin(entity)
        entity.respond_to?(:get_attribute) ? entity.get_attribute('VGD_BIM_SOURCE', 'plugin').to_s : ''
      end

      # Xuất xứ (trường manufacturer của dữ liệu VGD), Liên kết / Quy cách / Đơn giá (dictionary riêng của bảng), Loại IFC, Thành tiền.
      def self.extra_columns(entity, data)
        extras = Extras.read(entity)
        {owner: data[:manufacturer].to_s, url: extras[:url], size: extras[:size], price: extras[:price],
         total: extras[:price], ifc: ifc_class(entity), photo_full: PhotoSettings.read(entity, :full), photo_location: PhotoSettings.read(entity, :location),
         photo_extra1: PhotoSettings.read(entity, :extra1), photo_extra2: PhotoSettings.read(entity, :extra2)}.merge(front_columns(entity))
      end

      # Mặt trước (lưu ở định nghĩa): hướng cục bộ, nhãn trạng thái, ghi chú lý do.
      def self.front_columns(entity)
        info = Front.read(Geometry.definition(entity))
        {front: Front.label(info[:dir]), front_state: Front.state_label(info), front_note: info[:note].to_s, front_conf: info[:confidence].to_s}
      end

      # Phân loại IFC có sẵn trong định nghĩa (dictionary AppliedSchemaTypes: tên bảng phân loại => lớp); lấy mục đầu tiên có giá trị.
      def self.ifc_class(entity)
        definition = Geometry.definition(entity)
        return '' unless definition.respond_to?(:attribute_dictionary)
        dictionary = definition.attribute_dictionary('AppliedSchemaTypes')
        return '' unless dictionary
        found = ''
        dictionary.each_pair { |_schema, value| found = value.to_s if found.empty? && !value.to_s.strip.empty? }
        found
      rescue StandardError
        ''
      end

      # Diện tích chiếu xuống mặt phẳng ngang (m²). Khối kín có mặt trên và mặt dưới cùng chiếu xuống nên chia đôi.
      def self.projected_area(entity, faces, transform)
        total = faces.sum { |face| Geometry.projected_area(face, transform) }
        total /= 2.0 if entity.respond_to?(:manifold?) && entity.manifold?
        total.round(3)
      end

      # Dữ liệu riêng của bảng (không thuộc schema VGD dùng chung): Link, Cỡ, Đơn giá.
      module Extras
        DICTIONARY = 'VGD_BIM_TABLE'.freeze
        FIELDS = %w[url size price].freeze
        URL_PATTERN = %r{\Ahttps?://[^\s\u0000-\u001f]+\z}i
        MAX_URL = 500
        MAX_SIZE = 100
        PRICE_PATTERN = /\A\d{1,12}(?:[.,]\d{1,4})?\z/

        def self.read(entity)
          return {url: '', size: '', price: nil} unless entity.respond_to?(:get_attribute)
          price = entity.get_attribute(DICTIONARY, 'price')
          {url: entity.get_attribute(DICTIONARY, 'url', '').to_s, size: entity.get_attribute(DICTIONARY, 'size', '').to_s,
           price: price.is_a?(Numeric) ? price.to_f : nil}
        end

        # Giá trị rỗng nghĩa là xóa. Link chỉ nhận http / https (giao diện mở link bằng trình duyệt).
        def self.write(entity, field, value)
          raise ArgumentError, 'Ô này không sửa được trong bảng.' unless FIELDS.include?(field)
          raise ArgumentError, 'Đối tượng đang bị khóa.' if entity.locked?
          clean = send("clean_#{field}", value.to_s)
          clean.nil? ? entity.delete_attribute(DICTIONARY, field) : entity.set_attribute(DICTIONARY, field, clean)
        end

        def self.clean_url(text)
          text = text.strip
          return nil if text.empty?
          raise ArgumentError, "Link phải bắt đầu bằng http:// hoặc https://, không có khoảng trắng, tối đa #{MAX_URL} ký tự." unless text.length <= MAX_URL && text.match?(URL_PATTERN)
          text
        end

        def self.clean_size(text)
          text = text.gsub(/[\u0000-\u001f\u007f]/, '').strip
          return nil if text.empty?
          raise ArgumentError, "Cỡ tối đa #{MAX_SIZE} ký tự." if text.length > MAX_SIZE
          text
        end

        def self.clean_price(text)
          text = text.strip
          return nil if text.empty?
          raise ArgumentError, 'Đơn giá phải là số không âm, ví dụ 1250000 hoặc 12,5 (không dùng dấu chấm ngăn cách hàng nghìn).' unless text.match?(PRICE_PATTERN)
          text.tr(',', '.').to_f
        end
      end

      # Chỉ tính cho group. Giả định Group#volume là thể tích hình học gốc, nhân thêm hệ số phóng to của vị trí.
      # Âm nghĩa là khối không kín, khi đó để trống.
      def self.solid_volume(entity, transform)
        return nil unless entity.is_a?(Sketchup::Group)
        raw = entity.volume
        return nil if raw.nil? || raw <= 0
        scale = Geometry.scales(transform).inject(:*)
        (raw * scale * MM3_PER_IN3 / 1.0e9).round(4)
      rescue StandardError
        nil
      end

      # 8 góc của khung bao quanh đối tượng, theo tọa độ thế giới (rỗng nếu đối tượng không có hình).
      def self.box_corners(record)
        box = Geometry.definition(record[:entity]).bounds
        return [] if box.empty?
        (0..7).map { |i| box.corner(i).transform(record[:transform]) }
      end

      # 12 cạnh của khung bao quanh đối tượng, theo tọa độ thế giới.
      def self.world_corners(record)
        corners = box_corners(record)
        points = []
        corners.each_index do |i|
          [1, 2, 4].each do |bit|
            next if i & bit != 0
            points << corners[i] << corners[i | bit]
          end
        end
        points
      end

      # 6 mặt của khung bao (mỗi mặt là 4 góc theo vòng), dùng để tô nhẹ.
      BOX_FACES = [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]].freeze

      # 12 tam giác tô nhẹ khung bao. Chỉ dùng 8 góc của hộp, không duyệt mặt của đối tượng nên nhẹ dù chọn rất nhiều đối tượng.
      def self.box_triangles(record)
        corners = box_corners(record)
        return [] if corners.empty?
        BOX_FACES.flat_map { |a, b, c, d| [corners[a], corners[b], corners[c], corners[a], corners[c], corners[d]] }
      end

      def self.bounding_box(record)
        bounds = Geom::BoundingBox.new
        box = Geometry.definition(record[:entity]).bounds
        return bounds if box.empty?
        (0..7).each { |i| bounds.add(box.corner(i).transform(record[:transform])) }
        bounds
      end

      # Cô lập: ẩn mọi thứ cùng cấp với đối tượng và các cấp cha. Trả về danh sách đã ẩn để khôi phục.
      # Thành phần dùng chung nhiều nơi bị từ chối, vì ẩn sẽ ảnh hưởng mọi bản sao.
      def self.isolate(model, path)
        levels = path.each_with_index.map do |node, level|
          container = level.zero? ? model.entities : Geometry.definition(path[level - 1]).entities
          [node, container]
        end
        path[0...-1].each do |parent|
          raise ArgumentError, 'Đối tượng nằm trong thành phần dùng chung nhiều nơi nên không cô lập được.' if Geometry.definition(parent).count_instances > 1
        end
        hidden = []
        levels.each do |node, container|
          container.each do |entity|
            next if entity == node || entity.hidden?
            entity.hidden = true
            hidden << entity
          end
        end
        hidden
      end

      def self.restore(entities)
        entities.each { |entity| entity.hidden = false if entity.valid? }
      end
    end
  end
end
