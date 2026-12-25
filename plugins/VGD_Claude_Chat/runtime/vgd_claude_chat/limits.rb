# encoding: UTF-8

module VGD
  module ClaudeChat
    # Hạn mức 5 giờ và hạn mức tuần của tài khoản, chỉ lấy số do chính công cụ của hãng báo.
    # Plugin không đọc khoá đăng nhập, không tự gọi máy chủ của hãng. Hãng không báo thì nói là chưa có số.
    class Limits
      # Tự hỏi lại sau mỗi lượt chat thì cách nhau ít nhất chừng này giây
      EVERY = 60
      TEXT = 1500

      def initialize(&on_change)
        @on_change = on_change
      end

      # Số lấy được trong lúc chat. Mỗi khung: minutes (dài bao nhiêu phút), used (% đã dùng), resets (giờ mở lại, giây Unix)
      def keep(engine, windows)
        return if windows.to_a.empty?

        save(engine, 'windows' => windows.sort_by { |w| w['minutes'].to_i })
      end

      # Đăng nhập lại có thể là tài khoản khác, nên bỏ số cũ
      def forget(engine)
        Store.save_setting('limits', saved.reject { |id, _| id == engine.id })
        @on_change.call
      end

      def value(engine)
        (saved[engine.id] || {}).merge('name' => engine.label, 'can_read' => !engine.limits_args.nil?, 'busy' => busy?, 'failed' => @failed == engine.id)
      end

      def read_after_turn(engine)
        last = saved.dig(engine.id, 'at').to_i
        read(engine) if engine.limits_after_turn? && Time.now.to_i - last >= EVERY
      end

      # Hỏi công cụ của hãng, không tốn token
      def read(engine)
        return if busy? || engine.limits_args.nil? || engine.program.nil?

        @failed = nil
        @query = Query.new(engine, engine.limits_args, engine.limits_input, ->(found) { done(engine, found) }) { |output, finished| engine.limits_from(output, finished) }
        @on_change.call
      rescue StandardError
        done(engine, nil)
      end

      def shutdown
        @query&.stop
        @query = nil
      end

      private

      def saved
        Store.settings['limits'].to_h
      end

      def save(engine, number)
        @failed = nil
        Store.save_setting('limits', saved.merge(engine.id => number.merge('at' => Time.now.to_i)))
        @on_change.call
      end

      def busy?
        !@query.nil?
      end

      def done(engine, found)
        @query = nil
        return save(engine, found) if found

        @failed = engine.id
        @on_change.call
      end
    end
  end
end
