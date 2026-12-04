module VGD
  module BIM
    # Nhập cao độ trong Bảng khối lượng để dời món theo trục Z (logic thuần, đơn vị mm; phần gọi SketchUp ở UI::ElevationActions).
    # Hai cột nhập được: elev_origin (cao độ gốc trục so với cốt 0) và elev_level (so với sàn của tầng đã gán).
    # Chỉ ĐỔI Z: món đi thẳng lên / xuống, không xoay, không đổi X, Y, không đổi tỉ lệ.
    module Elevation
      FIELDS = %w[elev_origin elev_level].freeze
      TOLERANCE_MM = 0.05  # lệch dưới mức này coi là đã đúng cao độ
      CHECK_MM = 0.01      # sau khi dời, Z phải khớp cao độ đích trong sai số này (X, Y không đổi)
      LIMIT_MM = 1_000_000 # chặn nhập nhầm đơn vị: cao độ đích trong khoảng ±1 km
      MAX_BATCH = 500      # số món tối đa cho một lần nhập
      CONFIRM_FROM = 20    # từ số món này trở lên thì hỏi xác nhận trước khi dời

      module_function

      # Giá trị giao diện gửi lên (đã đổi sang mm): phải là số hữu hạn, trong giới hạn.
      def value!(raw)
        raise ArgumentError, 'Cao độ phải là một số.' unless raw.is_a?(Numeric) && raw.to_f.finite?
        value = raw.to_f
        raise ArgumentError, "Cao độ ngoài giới hạn ±#{LIMIT_MM / 1000} m. Hãy kiểm tra lại đơn vị đã nhập." if value.abs > LIMIT_MM
        value
      end

      # items: [{index:, z:, floor:, locked:, shared:}]
      #   z = cao độ Z hiện tại của gốc trục (mm, thế giới, chưa làm tròn); floor = cao độ sàn của tầng đã gán (mm) hoặc nil;
      #   locked = món (hoặc group cha) bị khóa; shared = nằm trong group / component có nhiều bản sao (dời sẽ kéo cả các bản sao).
      # Trả về {moves: [{index:, target:}], same: [{index:, target:}] (đã đúng cao độ), locked:, shared:, no_level:, unmeasured:, out_of_range:}
      # (các mục sau là danh sách chỉ số dòng). Món "same" vẫn được kiểm tra lại sau khi dời, vì món cha trong đợt có thể kéo nó đi.
      def plan(items, field, value)
        raise ArgumentError, 'Cột này không nhập cao độ được.' unless FIELDS.include?(field)
        value = value!(value)
        result = {moves: [], same: [], locked: [], shared: [], no_level: [], unmeasured: [], out_of_range: []}
        items.each do |item|
          index = item[:index]
          next result[:locked] << index if item[:locked]
          next result[:shared] << index if item[:shared]
          next result[:unmeasured] << index unless item[:z].is_a?(Numeric) && item[:z].to_f.finite?
          next result[:no_level] << index if field == 'elev_level' && !item[:floor].is_a?(Numeric)
          target = field == 'elev_origin' ? value : item[:floor].to_f + value
          next result[:out_of_range] << index if target.abs > LIMIT_MM
          (target - item[:z]).abs < TOLERANCE_MM ? result[:same] << {index: index, target: target} : result[:moves] << {index: index, target: target}
        end
        result
      end

      # Dòng ghi chú về các món bị bỏ qua (rỗng nếu không bỏ món nào).
      def notes(plan)
        parts = []
        parts << "#{plan[:locked].size} món bị khóa" unless plan[:locked].empty?
        parts << "#{plan[:shared].size} món nằm trong group / component có nhiều bản sao (dời sẽ kéo cả các bản sao; hãy Make Unique trước)" unless plan[:shared].empty?
        parts << "#{plan[:no_level].size} món chưa gán tầng (hoặc tầng đã xóa)" unless plan[:no_level].empty?
        parts << "#{plan[:unmeasured].size} món không đo được vị trí" unless plan[:unmeasured].empty?
        parts << "#{plan[:out_of_range].size} món có cao độ đích ngoài giới hạn" unless plan[:out_of_range].empty?
        parts.empty? ? '' : " Bỏ qua: #{parts.join('; ')}."
      end

      # Số mm hiển thị trong thông báo: bỏ số 0 thừa ("3350", "-120.5").
      def mm_text(value)
        rounded = value.round(1)
        rounded == rounded.to_i ? rounded.to_i.to_s : rounded.to_s
      end
    end
  end
end
