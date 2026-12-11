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
      SHOT_EASES = %w[ease_in_out linear ease_in ease_out].freeze # đường cong camera của shot (khớp shots.js)
      SHOT_MOTIONS = %w[none orbit_left orbit_right push_in pull_out rise lower].freeze # chuyển động camera trong shot (khớp shots.js MOTIONS)
      SCENES_KEY = 'scenes'.freeze # Scene (góc nhìn + nhóm đang ẩn): khóa riêng, không đụng segment
      ENV_KEY = 'environment'.freeze # Môi trường của khung 3D (ánh sáng, chỉnh vật liệu): khóa riêng, không đổi vật liệu gốc SketchUp
      ENV_DEFAULT = { 'azimuth' => 297, 'elevation' => 53, 'sun' => 0.7, 'ambient' => 0.75, 'shadows' => false }.freeze
      ENV_LIMITS = { 'azimuth' => [0, 360], 'elevation' => [5, 90], 'sun' => [0, 2], 'ambient' => [0, 2] }.freeze
      ENV_MATERIAL_LIMITS = { 'roughness' => [0, 1], 'metalness' => [0, 1], 'opacity' => [0.05, 1] }.freeze
      ENV_MAX_MATERIALS = 500
      FORMAT = 1

      # Một thành viên segment là một nhóm cấu kiện (cùng tên, nhiều bản) hoặc một mục "g<pid>-<pid>" giữ nguyên
      # các bản nằm ngoài phạm vi đang chọn (để lưu lại không mất dữ liệu). Trong model, mỗi thành viên lưu là
      # {"pids": [...]} (persistent_id của từng bản).
      #
      # encode: pids_for.call(key) trả về danh sách persistent_id của nhóm có khóa key (trong phạm vi hiện tại).
      # Trả về {'format', 'segments', 'missing'}: missing là số bản không ghi được (không còn trong model).
      def encode(segments, pids_for)
        missing = 0
        rows = segments.map do |segment|
          members = []
          Array(segment['members']).each do |member|
            pids = member_pids(member, pids_for)
            if pids.empty?
              missing += 1
            else
              members << { 'pids' => pids }
            end
          end
          segment.merge('members' => members)
        end
        { 'format' => FORMAT, 'segments' => rows, 'missing' => missing }
      end

      # decode: resolve.call(pid) trả về nil (không còn trong model) hoặc [entityID, khóa nhóm hoặc nil].
      # Thành viên có bản trong phạm vi đang chọn thành khóa nhóm (số). Thành viên ngoài phạm vi thành chuỗi "g...".
      # Bản không còn trong model bị bỏ và đếm trong 'missing'; không đoán thay.
      # Ném ArgumentError nếu định dạng không đọc được (để giao diện báo rõ, model không bị đổi).
      def decode(data, resolve)
        return { 'segments' => [], 'missing' => 0 } if data.nil?
        unless data.is_a?(Hash) && data['format'] == FORMAT && data['segments'].is_a?(Array)
          raise ArgumentError, 'Dữ liệu chuyển động trong model không đọc được (định dạng khác phiên bản này).'
        end
        missing = 0
        rows = data['segments'].map do |segment|
          members = []
          Array(segment['members']).each do |member|
            pids = member_list(member)
            found = pids.map { |pid| [pid, resolve.call(pid)] }
            alive = found.reject { |_pid, hit| hit.nil? }
            missing += pids.size - alive.size
            next if alive.empty?
            key = alive.map { |_pid, hit| hit[1] }.compact.first
            members << (key || ('g' + alive.map(&:first).join('-')))
          end
          segment.merge('members' => members)
        end
        { 'segments' => rows, 'missing' => missing }
      end

      # Scene: mỗi scene có 'hidden' (nhóm đang ẩn, cùng kiểu thành viên như segment). Dùng lại encode / decode qua trường 'members'.
      # Shot (scene đặt lên timeline) lưu cùng khóa: chỉ giữ trường đã biết, dòng sai bị bỏ.
      # Clip (nhiều đoạn phim trong một model, như D5): danh sách { id, name }; segment và shot ghi 'clip' = id. Dữ liệu cũ không có clip = Clip 1 (c1).
      def encode_scenes(scenes, pids_for, shots = [], clips = [])
        rows = scenes.map { |scene| scene.reject { |k, _| k == 'hidden' }.merge('members' => Array(scene['hidden'])) }
        data = encode(rows, pids_for)
        { 'format' => FORMAT, 'scenes' => data['segments'].map { |row| rename_members(row, 'members', 'hidden') }, 'shots' => clean_shots(shots), 'clips' => clean_clips(clips), 'missing' => data['missing'] }
      end

      def clean_clips(clips)
        seen = {}
        Array(clips).map do |clip|
          next unless clip.is_a?(Hash) && clip['id'].is_a?(String) && !clip['id'].empty? && !seen[clip['id']]
          seen[clip['id']] = true
          name = clip['name'].to_s.strip
          { 'id' => clip['id'], 'name' => name.empty? ? clip['id'] : name[0, 60] }
        end.compact
      end

      def clean_shots(shots)
        Array(shots).map do |shot|
          next unless shot.is_a?(Hash) && shot['scene'].is_a?(String) && !shot['scene'].empty?
          numbers = %w[start duration move].map { |name| shot[name] }
          next unless numbers.all? { |value| value.is_a?(Numeric) && value.to_f.finite? }
          ease = SHOT_EASES.include?(shot['ease']) ? shot['ease'] : 'ease_in_out'
          motion = SHOT_MOTIONS.include?(shot['motion']) ? shot['motion'] : 'none'
          clip = shot['clip'].is_a?(String) && !shot['clip'].empty? ? shot['clip'] : 'c1'
          { 'id' => shot['id'].to_s, 'scene' => shot['scene'], 'start' => shot['start'], 'duration' => shot['duration'], 'move' => shot['move'], 'ease' => ease, 'motion' => motion, 'clip' => clip }
        end.compact
      end

      def decode_scenes(data, resolve)
        return { 'scenes' => [], 'shots' => [], 'clips' => [], 'missing' => 0 } if data.nil?
        unless data.is_a?(Hash) && data['format'] == FORMAT && data['scenes'].is_a?(Array) && (!data.key?('shots') || data['shots'].is_a?(Array))
          raise ArgumentError, 'Dữ liệu Scene trong model không đọc được (định dạng khác phiên bản này).'
        end
        rows = data['scenes'].map { |scene| rename_members(scene, 'hidden', 'members') }
        out = decode({ 'format' => FORMAT, 'segments' => rows }, resolve)
        { 'scenes' => out['segments'].map { |row| rename_members(row, 'members', 'hidden') }, 'shots' => clean_shots(data['shots']), 'clips' => clean_clips(data['clips']), 'missing' => out['missing'] }
      end

      # Môi trường: giữ số trong giới hạn (sai thì về mặc định), vật liệu chỉnh theo TÊN vật liệu SketchUp
      # ({ 'tên' => { 'color' => '#rrggbb' hoặc nil, 'roughness', 'metalness', 'opacity' } }); dòng sai bị bỏ.
      def clean_env(raw)
        raw = {} unless raw.is_a?(Hash)
        out = {}
        ENV_LIMITS.each do |name, (low, high)|
          value = raw[name]
          out[name] = value.is_a?(Numeric) && value.to_f.finite? ? value.to_f.clamp(low, high) : ENV_DEFAULT[name]
        end
        out['shadows'] = raw['shadows'] == true
        out['materials'] = clean_env_materials(raw['materials'])
        out
      end

      def clean_env_materials(raw)
        return {} unless raw.is_a?(Hash)
        out = {}
        raw.each do |name, value|
          break if out.size >= ENV_MAX_MATERIALS
          next unless name.is_a?(String) && !name.empty? && value.is_a?(Hash)
          row = {}
          row['color'] = value['color'].downcase if value['color'].is_a?(String) && value['color'].match?(/\A#[0-9a-fA-F]{6}\z/)
          ENV_MATERIAL_LIMITS.each do |key, (low, high)|
            number = value[key]
            row[key] = number.to_f.clamp(low, high) if number.is_a?(Numeric) && number.to_f.finite?
          end
          out[name[0, 200]] = row unless row.empty?
        end
        out
      end

      def read_env(model)
        raw = model.get_attribute(DICT, ENV_KEY)
        return clean_env(nil) if raw.nil? || raw.to_s.empty?
        clean_env(JSON.parse(raw))
      rescue JSON::ParserError
        clean_env(nil) # hỏng thì dùng mặc định, không chặn sơ đồ
      end

      def write_env(model, env)
        model.start_operation('VGD Diagram: môi trường', true)
        model.set_attribute(DICT, ENV_KEY, JSON.generate(clean_env(env)))
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end

      def rename_members(row, from, to)
        row.reject { |k, _| k == from }.merge(to => Array(row[from]))
      end

      def read_scenes(model)
        raw = model.get_attribute(DICT, SCENES_KEY)
        return nil if raw.nil? || raw.to_s.empty?
        JSON.parse(raw)
      rescue JSON::ParserError
        raise ArgumentError, 'Dữ liệu Scene trong model bị hỏng (không đọc được JSON).'
      end

      def write_scenes(model, data)
        model.start_operation('VGD Diagram: scene', true)
        model.set_attribute(DICT, SCENES_KEY, JSON.generate(data))
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end

      # Chia segment đã giải mã thành (hiện, ẩn). Segment chỉ có thành viên ngoài phạm vi đang chọn (khóa "g...") thuộc về
      # món khác: không hiện trong timeline của món này, nhưng phải giữ để ghi lại khi lưu. Segment rỗng (chưa có thành viên) thì hiện.
      def partition(rows)
        rows.partition do |segment|
          members = Array(segment['members'])
          members.empty? || members.any? { |member| !member.is_a?(String) }
        end
      end

      # Ghép lại segment ẩn khi lưu (segment đang sửa trước, segment ẩn sau). Id trùng với segment ẩn thì đổi id segment đang sửa,
      # vì hai món có thể từng tạo cùng id (ví dụ "step-1") và sau này cùng hiện ra trong một phạm vi.
      def merge_hidden(rows, hidden)
        taken = hidden.map { |segment| segment['id'].to_s }
        renamed = rows.map do |segment|
          id = segment['id'].to_s
          if taken.include?(id)
            n = 2
            n += 1 while taken.include?("#{id}-#{n}") || rows.any? { |other| other['id'].to_s == "#{id}-#{n}" }
            id = "#{id}-#{n}"
          end
          taken << id
          id == segment['id'].to_s ? segment : segment.merge('id' => id)
        end
        renamed + hidden
      end

      def member_list(member)
        return Array(member['pids']).map(&:to_i) if member.is_a?(Hash)
        return [] unless member.is_a?(String) && member.start_with?('g')
        member[1..].split('-').map(&:to_i)
      end

      def member_pids(member, pids_for)
        return member.start_with?('g') ? member_list(member) : pids_for.call(member) if member.is_a?(String)
        Array(pids_for.call(member))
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
