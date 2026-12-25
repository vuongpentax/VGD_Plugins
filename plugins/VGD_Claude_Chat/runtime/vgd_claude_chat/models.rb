# encoding: UTF-8

module VGD
  module ClaudeChat
    # Danh sách model lấy từ chính công cụ của hãng, để hiện đúng tên và số phiên bản thay cho tên gọi tắt.
    # Mỗi model là [giá trị gửi cho công cụ, tên hiện ra, mã model thật]; mã nil là chưa hỏi được.
    class Models
      # Tên gọi tắt có thể trỏ sang bản mới, nên hỏi lại sau chừng này giây
      EVERY = 12 * 3600
      # Giá trị đi vào dòng lệnh nên chỉ nhận các ký tự này
      SAFE = /\A[\w.\-\[\]]{0,80}\z/.freeze

      def self.saved(engine)
        found = Store.settings['models'].to_h[engine.id]
        found.is_a?(Hash) ? found : {}
      end

      # Rỗng khi chưa hỏi được
      def self.list(engine)
        saved(engine)['list'].to_a.select { |m| valid?(m) }
      end

      def self.valid?(model)
        model.is_a?(Array) && model.size == 3 && model[0].to_s =~ SAFE && model[2].to_s =~ SAFE && !model[1].to_s.strip.empty?
      end

      # claude-opus-5-6 thành Opus 5.6. Mã lạ thì để nguyên, không đoán
      def self.pretty(id)
        name, major, minor, long = id.to_s.match(/\A(?:claude-)([a-z]+)-(\d{1,2})(?:-(\d{1,2}))?(?:-\d{8})?(\[1m\])?\z/).to_a.drop(1)
        return id.to_s unless name

        "#{name.capitalize} #{[major, minor].compact.join('.')}#{' (1M)' if long}"
      end

      def initialize(&on_change)
        @on_change = on_change
      end

      def busy?(engine)
        !@query.nil? && @engine.id == engine.id
      end

      # Chưa có, đã cũ, hoặc công cụ vừa được cập nhật thì hỏi lại
      def refresh(engine)
        last = Models.saved(engine)
        read(engine) if Time.now.to_i - last['at'].to_i >= EVERY || last['program'] != stamp(engine)
      end

      def read(engine)
        return if engine.program.nil? || busy?(engine)

        @query&.stop
        @engine = engine
        stamp = stamp(engine)
        done = ->(list) { finish(engine, list, stamp) }
        @query = Query.new(engine, engine.models_args, engine.models_input, done) { |output, finished| engine.models_from(output, finished) }
        @on_change.call
      rescue StandardError
        finish(engine, nil, nil)
      end

      # Đăng nhập tài khoản khác có thể có danh sách khác
      def forget(engine)
        Store.save_setting('models', Store.settings['models'].to_h.reject { |id, _| id == engine.id })
      end

      def shutdown
        @query&.stop
        @query = nil
      end

      private

      def stamp(engine)
        File.mtime(engine.program).to_i
      rescue SystemCallError, TypeError
        nil
      end

      # Không hỏi được thì giữ danh sách cũ
      def finish(engine, list, stamp)
        @query = nil
        list = list.to_a.select { |m| Models.valid?(m) }
        unless list.empty?
          Store.save_setting('models', Store.settings['models'].to_h.merge(engine.id => { 'list' => list, 'at' => Time.now.to_i, 'program' => stamp }))
        end
        @on_change.call
      end
    end
  end
end
