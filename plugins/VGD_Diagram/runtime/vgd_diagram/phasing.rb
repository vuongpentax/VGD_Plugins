# encoding: UTF-8
# Lưu và đọc segment chuyển động trong model (thuộc tính VGD_DiagramPhasing, một chuỗi JSON).
# Trong model, cấu kiện được định danh bằng persistent_id (giữ qua các lần lưu); trong phiên mở, dùng entityID.
# Phần mã hóa thuần (encode / decode) nhận hàm tra cứu, nên kiểm thử được bằng đối tượng giả lập (dev/test_phasing.rb).
require 'json'

module VGD
  module Diagram
    module Phasing
      extend self

      DICT = 'VGD_DiagramPhasing'.freeze
      KEY = 'segments'.freeze
      FORMAT = 1

      # segments: danh sách segment (members là entityID trong phiên hiện tại).
      # pid_of: hàm entityID -> persistent_id, hoặc nil nếu không có.
      # Trả về {'format', 'segments', 'missing'}: missing là số cấu kiện không ghi được (không tìm thấy persistent_id).
      def encode(segments, pid_of)
        missing = 0
        rows = segments.map do |segment|
          members = []
          Array(segment['members']).each do |id|
            pid = pid_of.call(id)
            if pid then members << pid else missing += 1 end
          end
          segment.merge('members' => members)
        end
        { 'format' => FORMAT, 'segments' => rows, 'missing' => missing }
      end

      # data: kết quả đọc từ model (hoặc nil). entity_id_of: hàm persistent_id -> entityID, hoặc nil nếu cấu kiện không còn.
      # Cấu kiện không tìm thấy (đã xóa, gộp nhóm, mở file khác) bị bỏ khỏi segment và được đếm trong 'missing'; không đoán thay.
      # Ném ArgumentError nếu định dạng không đọc được (để giao diện báo rõ, không làm hỏng model).
      def decode(data, entity_id_of)
        return { 'segments' => [], 'missing' => 0 } if data.nil?
        unless data.is_a?(Hash) && data['format'] == FORMAT && data['segments'].is_a?(Array)
          raise ArgumentError, 'Dữ liệu chuyển động trong model không đọc được (định dạng khác phiên bản này).'
        end
        missing = 0
        rows = data['segments'].map do |segment|
          members = []
          Array(segment['members']).each do |pid|
            id = entity_id_of.call(pid)
            if id then members << id else missing += 1 end
          end
          segment.merge('members' => members)
        end
        { 'segments' => rows, 'missing' => missing }
      end

      # Đọc chuỗi JSON từ thuộc tính của model. Trả về Hash hoặc nil nếu chưa có dữ liệu.
      def read(model)
        raw = model.get_attribute(DICT, KEY)
        return nil if raw.nil? || raw.to_s.empty?
        JSON.parse(raw)
      rescue JSON::ParserError
        raise ArgumentError, 'Dữ liệu chuyển động trong model bị hỏng (không đọc được JSON).'
      end

      # Ghi trong một thao tác để Undo được. Lỗi thì hủy thao tác, model giữ nguyên.
      def write(model, data)
        model.start_operation('VGD Diagram: chuyển động', true)
        model.set_attribute(DICT, KEY, JSON.generate(data))
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end
    end
  end
end
