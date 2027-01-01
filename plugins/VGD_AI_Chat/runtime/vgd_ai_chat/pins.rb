# encoding: UTF-8
require 'json'
require 'digest'
require 'securerandom'

module VGD
  module AiChat
    # Ghim comment lưu ngay trong file .skp (bảng thuộc tính của model), nên gửi file đi vẫn còn.
    # Mỗi ghim nhớ món (đường dẫn persistent_id từ ngoài vào trong), vị trí so với món đó, và góc nhìn lúc đặt.
    # Ghim nằm ở model chứ không nằm trên món, nên chép món thì ghim không nhân đôi, xoá món thì ghim vẫn còn để hỏi lại.
    class Pins
      # Tên có từ hồi plugin còn tên VGD Claude Chat, giữ nguyên để đọc được comment trong file cũ
      TABLE = 'VGD_ClaudeChat_Ghim'
      COUNTER = 'so_ke_tiep'
      MAX_TEXT = 2000
      MAX_REPLY = 1000
      MAX_REPLIES = 20
      # Chữ ngắn hơn chừng này thì không che, kẻo che nhầm kết quả khác
      SHORTEST_HIDDEN = 8
      HIDDEN = '[comment của người khác, chưa được cho phép]'
      INSTANCES = %w[Group ComponentInstance].freeze

      # path: đường dẫn hiện tại (mảng đối tượng), rỗng là ghim không bám món nào, nil là món đã mất. world: vị trí trong model
      Spot = Struct.new(:path, :world, keyword_init: true)

      class << self
        # Ghim của model đang mở; đổi file, Undo, Redo thì gọi forget để đọc lại
        def current
          of(Sketchup.active_model)
        end

        # Mỗi file đang mở có danh sách ghim riêng
        def of(model)
          return unless model

          (@open ||= {}.compare_by_identity)[model] ||= new(model)
        end

        # Vừa mở hoặc đóng một file; không nói file nào thì quên hết
        def forget(model = nil)
          model ? @open&.delete(model) : @open = nil
        end

        # Model vừa đổi (có thao tác xong, Undo, Redo): đọc lại ghim và dò lại chỗ
        def refresh
          @open&.each_value(&:refresh)
        end

        # Khoá riêng của máy này, không ghi vào file .skp. Nhờ nó mà biết ghim nào do chính người dùng máy này viết
        def key
          @key ||= Store.settings['comment_key'] || SecureRandom.hex(32).tap { |k| Store.save_setting('comment_key', k) }
        end

        def sign(*parts)
          text = parts.map(&:to_s).join("\u0000").b
          block = key.b.ljust(64, "\0".b)
          inner = Digest::SHA256.digest(block.bytes.map { |b| b ^ 0x36 }.pack('C*') + text)
          Digest::SHA256.hexdigest(block.bytes.map { |b| b ^ 0x5c }.pack('C*') + inner)
        end

        def camera_values(camera)
          { 'eye' => camera.eye.to_a.map(&:to_f), 'target' => camera.target.to_a.map(&:to_f), 'up' => camera.up.to_a.map(&:to_f),
            'perspective' => camera.perspective?, 'size' => (camera.perspective? ? camera.fov : camera.height).to_f }
        end

        def camera_from(values)
          camera = Sketchup::Camera.new(Geom::Point3d.new(*values['eye']), Geom::Point3d.new(*values['target']), Geom::Vector3d.new(*values['up']), values['perspective'] == true)
          values['perspective'] == true ? camera.fov = values['size'] : camera.height = values['size']
          camera
        end
      end

      attr_reader :model

      def initialize(model)
        @model = model
        # Chỗ biết gần nhất của từng ghim, giữ qua các lần refresh
        @worlds = {}
        refresh
      end

      def refresh
        @all = nil
        @mine = {}
        @paths = {}
      end

      # Mọi ghim, theo số. Mỗi ghim là một Hash đọc từ JSON
      def all
        @all ||= read
      end

      def open
        all.reject { |pin| pin['done'] }
      end

      def find(uid)
        all.find { |pin| pin['uid'] == uid }
      end

      def number(value)
        all.find { |pin| pin['n'] == value }
      end

      # ---- ai viết

      # Chỉ ghim ký bằng khoá của máy này, và chữ, món, vị trí chưa bị sửa, mới tính là của người dùng
      def mine?(pin)
        @mine.fetch(pin['uid']) { @mine[pin['uid']] = !pin['sig'].nil? && pin['sig'] == signature(pin) }
      end

      # Câu trả lời do bot trên máy này ghi. Câu trả lời lạ chỉ hiện cho người dùng xem, không đưa cho bot
      def own_replies(pin)
        pin['replies'].select { |r| r['sig'] == reply_signature(pin, r) }
      end

      # Ghim người khác viết mà người dùng đã cho phép làm theo
      def allowed?(pin)
        mine?(pin) || (!pin['ok'].nil? && pin['ok'] == permission(pin))
      end

      # Lệnh Ruby của bot có thể đọc thẳng bảng thuộc tính của model: che phần chữ người dùng chưa cho bot xem
      def hide_strange(text)
        all.reject { |pin| allowed?(pin) }.map { |pin| pin['text'] }.select { |t| t.size >= SHORTEST_HIDDEN }.reduce(text) do |shown, secret|
          [secret, JSON.generate(secret)[1..-2], secret.inspect[1..-2]].uniq.reduce(shown) { |s, form| s.gsub(form, HIDDEN) }
        end
      end

      # ---- sửa ghim, mỗi việc một lần Ctrl+Z

      # anchor: Hash do PinTool đưa (path, world, camera, names)
      def add(anchor, text)
        number = [@model.get_attribute(TABLE, COUNTER).to_i, (all.map { |p| p['n'] }.max || 0) + 1].max
        pin = { 'uid' => SecureRandom.hex(6), 'n' => number, 'text' => clean(text, MAX_TEXT), 'by' => user_name,
                'at' => now, 'done' => nil, 'replies' => [] }.merge(anchor)
        pin['sig'] = signature(pin)
        change('Ghim comment') do
          @model.set_attribute(TABLE, COUNTER, number + 1)
          write(pin)
        end
        pin
      end

      def edit(uid, text)
        pin = find(uid)
        return unless pin && mine?(pin)

        updated = pin.merge('text' => clean(text, MAX_TEXT))
        change('Sửa comment') { write(updated.merge('sig' => signature(updated))) }
      end

      def done(uid, value)
        pin = find(uid)
        change(value ? 'Comment đã xong' : 'Mở lại comment') { write(pin.merge('done' => value ? now : nil)) } if pin
      end

      def delete(uid)
        change('Xoá comment') { @model.delete_attribute(TABLE, key_of(uid)) } if find(uid)
      end

      def allow(uids)
        pins = all.select { |pin| uids.include?(pin['uid']) && !allowed?(pin) }
        change('Cho làm theo comment') { pins.each { |pin| write(pin.merge('ok' => permission(pin))) } } unless pins.empty?
      end

      # Bước Ctrl+Z riêng: không nối vào thao tác trước, vì thao tác đó có thể là của người dùng
      # Khối nhận được gọi ngay trong thao tác, trước khi đóng
      def reply(pin, text)
        answer = { 'at' => now, 'text' => clean(text, MAX_REPLY) }
        answer['sig'] = reply_signature(pin, answer)
        change('Trả lời comment') do
          write(pin.merge('replies' => pin['replies'].last(MAX_REPLIES - 1) + [answer]))
          yield if block_given?
        end
      end

      # ---- ghim đang ở đâu

      # Món còn đúng chỗ thì trả về đường dẫn và vị trí hiện tại. Món đã mất thì path là nil, world là chỗ cũ
      def spot(pin)
        old = point(pin['world'])
        return Spot.new(path: [], world: old) if pin['path'].to_s.empty?

        path = path_of(pin)
        return Spot.new(path: nil, world: @worlds[pin['uid']] || old) unless path

        move = world_transform(path)
        # Đang mở sửa một nhóm cha thì SketchUp không cho biết vị trí thật, dùng chỗ biết gần nhất
        world = move ? point(pin['local']).transform(move) : (@worlds[pin['uid']] || old)
        @worlds[pin['uid']] = world
        Spot.new(path: path, world: world)
      end

      # Tên các tầng, từ nhóm ngoài vào món
      def self.names(path)
        path.map { |entity| name_of(entity) }
      end

      def self.name_of(entity)
        kind = entity.typename
        return { 'Face' => 'mặt', 'Edge' => 'cạnh' }.fetch(kind, kind) unless INSTANCES.include?(kind)

        name = entity.name.to_s.empty? ? entity.definition.name.to_s : entity.name.to_s
        name.gsub(/\s+/, ' ').strip[0, 60]
      end

      # Tầng nào trong đường dẫn là component có nhiều bản: sửa bên trong là đổi mọi bản
      def shared(path)
        path.select { |e| INSTANCES.include?(e.typename) && e.definition.instances.size > 1 }
            .map { |e| [self.class.name_of(e), e.definition.instances.size] }
      end

      # Phép dời từ toạ độ trong món ra toạ độ chung của model; nil khi không biết chắc.
      # Khi một nhóm đang mở để sửa, SketchUp trả vị trí các món trong nhóm đó theo toạ độ chung, còn chính nhóm đang mở
      # thì trả về phép dời rỗng, nên không nhân dồn từ ngoài vào như lúc bình thường được.
      def world_transform(path)
        opened = @model.active_path.to_a
        steps = path.select { |e| INSTANCES.include?(e.typename) }
        return product(steps) if opened.empty?
        return @model.edit_transform if steps == opened
        return product(steps.drop(opened.size)) if steps.size > opened.size && steps.first(opened.size) == opened
        inside = opened.map(&:definition)
        return if steps.first == opened.first || steps.drop(1).any? { |e| inside.include?(e.parent) }

        product(steps)
      end

      private

      def read
        table = @model.attribute_dictionary(TABLE)
        return [] unless table

        table.keys.grep(/\Aghim_/).map { |name| parse(table[name]) }.compact.sort_by { |pin| pin['n'] }
      end

      # File của người khác có thể hỏng hoặc bị sửa tay: ghim nào không đủ phần thì bỏ qua, không làm hỏng các ghim còn lại
      def parse(text)
        pin = JSON.parse(text.to_s)
        return unless pin.is_a?(Hash) && pin['uid'].to_s =~ /\A\h{6,40}\z/ && pin['n'].is_a?(Integer) && pin['text'].is_a?(String) && three?(pin['world'])

        pin['path'] = '' unless pin['path'].to_s =~ /\A\d+(?:\.\d+)*\z/ && three?(pin['local'])
        pin['camera'] = nil unless pin['camera'].is_a?(Hash) && %w[eye target up].all? { |k| three?(pin['camera'][k]) } && pin['camera']['size'].is_a?(Numeric)
        pin['replies'] = pin['replies'].is_a?(Array) ? pin['replies'].select { |r| r.is_a?(Hash) && r['text'].is_a?(String) }.last(MAX_REPLIES) : []
        pin['names'] = Array(pin['names']).map { |n| n.to_s[0, 60] }
        pin['by'] = pin['by'].to_s[0, 60]
        pin['at'] = pin['at'].to_s[0, 20]
        pin
      rescue JSON::ParserError
        nil
      end

      def three?(value)
        value.is_a?(Array) && value.size == 3 && value.all? { |v| v.is_a?(Numeric) }
      end

      def key_of(uid)
        "ghim_#{uid}"
      end

      def write(pin)
        @model.set_attribute(TABLE, key_of(pin['uid']), JSON.generate(pin))
      end

      def change(title)
        @model.start_operation(title, true)
        yield
        @model.commit_operation
        refresh
      end

      def now
        Time.now.strftime('%d/%m/%Y %H:%M')
      end

      def signature(pin)
        self.class.sign('ghim', *pin.values_at('uid', 'n', 'text', 'by', 'at', 'path'), pin['world'].to_json, pin['local'].to_json, pin['names'].to_json)
      end

      def reply_signature(pin, reply)
        self.class.sign('tra loi', pin['uid'], reply['at'], reply['text'])
      end

      def permission(pin)
        self.class.sign('cho phep', *pin.values_at('uid', 'n', 'text', 'path'), pin['world'].to_json)
      end

      def clean(text, limit)
        text.to_s.dup.force_encoding('UTF-8').scrub.strip[0, limit]
      end

      def user_name
        name = ENV['USERNAME'].to_s.dup.force_encoding('UTF-8').scrub('').strip
        name.empty? ? 'Người dùng' : name[0, 60]
      end

      def point(values)
        Geom::Point3d.new(*values)
      end

      def product(steps)
        steps.reduce(Geom::Transformation.new) { |total, e| total * e.transformation }
      end

      def path_of(pin)
        known = @paths[pin['uid']]
        return known if @paths.key?(pin['uid']) && (known.nil? || known.all?(&:valid?))

        @paths[pin['uid']] = locate(pin['path'])
      end

      def locate(ids)
        @model.instance_path_from_pid_path(ids).to_a
      rescue ArgumentError, TypeError
        search(ids.split('.').map(&:to_i))
      end

      # Món còn nhưng đổi chỗ trong cây nhóm (vừa gom nhóm, vừa bung nhóm). Chỉ nhận khi chỉ có đúng một chỗ, không đoán
      def search(ids)
        entity = entity_of(ids.last)
        return unless entity

        path = [entity]
        until path.first.parent == @model
          home = path.first.parent
          return unless home.respond_to?(:instances) && home.instances.size == 1

          path.unshift(home.instances.first)
        end
        # Nhóm ngoài cũ còn đó mà không chứa món này nữa: đây là món của bản khác (vừa Make Unique), không phải món được ghim
        others = ids[0...-1] - path.map(&:persistent_id)
        path if others.none? { |id| entity_of(id) }
      end

      def entity_of(id)
        entity = @model.find_entity_by_persistent_id(id)
        entity = entity.first if entity.is_a?(Array)
        entity if entity&.valid?
      end
    end
  end
end
