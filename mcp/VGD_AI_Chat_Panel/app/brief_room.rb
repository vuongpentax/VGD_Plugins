# encoding: UTF-8

module VGD
  module AiChat
    # Đoạn chat dài thì tự rút gọn (brief.rb), đặt chồng lên Panel sau cùng. Xong một lượt mà đoạn đã dài thì nhờ chính bot đó lập phiếu, ngay lúc hãng còn nhớ sẵn cả đoạn
    # nên đọc lại rẻ; tin sau mở cuộc trò chuyện mới từ phiếu. Chỉ phần gửi cho hãng ngắn lại: đoạn chat trên màn hình còn đủ, bot tìm lại được bằng old_chat.
    # Lập phiếu không phải là một lượt: không đụng phần mềm nào, không hỏi phép, người dùng làm việc khác được. Tin gửi đúng lúc đó thì chờ ở hàng chờ một chút.
    # Phiếu nằm trong đoạn chat, xem và sửa được. Chưa nhắn gì thêm thì nối lại được cuộc trò chuyện đầy đủ. Mỗi hãng một phiếu, vì mỗi hãng một cuộc trò chuyện.
    # Đoạn làm một việc của bảng, đoạn điều phối đang có bảng, kế hoạch đang chờ bấm làm thì không rút gọn.
    module BriefRoom
      SETTING = 'tu_rut_gon'.freeze
      # Những gì đi theo cuộc trò chuyện với một hãng, cất lại để nối lại được
      KEPT = %w[sessions rules huong_dan noi].freeze
      OLD_CHAT = { 'name' => 'old_chat', 'description' => 'Tìm trong các tin trước đây của đoạn chat này, kể cả phần đã rút gọn. tim: vài chữ cần tìm; bỏ trống thì xem các tin đầu.',
                   'inputSchema' => { 'type' => 'object', 'properties' => { 'tim' => { 'type' => 'string' } }, 'required' => [] } }.freeze

      def writing?
        !@writer.nil?
      end

      # Bấm từ điện thoại. Trả lý do chưa làm được; nil là đang lập phiếu, xong thì khối nhận lời báo
      def phone_brief(&told)
        return 'Đang rút gọn rồi, xong sẽ báo.' if writing?
        return 'Bot đang làm dở, xong việc rồi nhắn /rutgon.' if busy? || moving?
        return 'Đoạn này đang có bảng chia việc nên không rút gọn.' if board
        return 'Đoạn chat này chưa có gì để rút gọn.' unless able? && @tab.data['luot'].to_i.positive?

        write_brief(true)
        return "Chưa rút gọn được, đoạn chat giữ nguyên.#{" (#{@brief_error})" unless @brief_error.to_s.empty?}" unless writing?

        @brief_told = told
        nil
      end

      def halt(*)
        drop_brief
        super
      end

      def leave
        drop_brief
        super
      end

      def shutdown
        drop_brief
        super
      end

      def open_kept(*)
        drop_brief
        super
      end

      def activity(tool)
        tool.end_with?('old_chat') ? 'Đang xem lại phần chat trước' : super
      end

      private

      def add_callbacks
        super
        @dialog.add_action_callback('brief_write') { |_| write_by_hand }
        @dialog.add_action_callback('brief_auto') { |_, on| Store.save_setting(SETTING, on == true) && push_brief }
        @dialog.add_action_callback('brief_save') { |_, mark, text| save_brief(mark.to_s, text.to_s) }
        @dialog.add_action_callback('brief_back') { |_, mark| go_back(mark.to_s) }
      end

      # Phiếu đang dùng với hãng này
      def brief(tab = @tab)
        tab.data['phieu'].to_h[@engine.id]
      end

      # ---- khi nào

      def finish_turn
        turn = @turn
        super
        return if !@turn.nil? || turn.nil?

        @work.data['luot'] = @work.data['luot'].to_i + 1
        push_brief
        write_brief if Store.settings[SETTING] != false && !@failed && !@work.planned && able? && long?
      end

      def able?
        !job? && board.nil? && @work.equal?(@tab) && !@tab.data['sessions'][@engine.id].nil?
      end

      def long?
        data = @work.data
        Brief.long?(data['usage'].to_h['context'], data['nang'].to_h[@engine.id].to_i, data['luot'].to_i)
      end

      # Đếm chữ gửi, nhận trong cuộc trò chuyện, cho hãng không báo
      def weigh(text, pictures = 0)
        heavy = @work.data['nang'] ||= {}
        heavy[@engine.id] = heavy[@engine.id].to_i + Brief.weigh(text, pictures)
      end

      def new_tools
        super.tap do |tools|
          tools.on_result = lambda do |args, result|
            parts = result['content'].to_a
            weigh(parts.map { |part| part['text'] }.join + args.to_s, parts.count { |part| part['type'] == 'image' })
          end
        end
      end

      def add_answer(text)
        weigh(text)
        super
      end

      def job_tools
        job? ? super : super.merge('old_chat' => [OLD_CHAT, ->(args) { [Brief.search(@work.data['log'], args['tim'].to_s), false] }])
      end

      # ---- lập phiếu

      def write_by_hand
        return if @writer || busy? || moving? || !able?

        write_brief(true)
        tell_failed unless @writer
      end

      def tell_failed
        add_log('note', "Chưa rút gọn được, đoạn chat giữ nguyên.#{" (#{@brief_error})" unless @brief_error.to_s.empty?}", @tab)
      end

      # Cùng lời dẫn, công cụ, model với lượt vừa xong, để hãng đọc lại phần cũ từ bộ nhớ đệm chứ không tính lại từ đầu
      # asked: người dùng bấm Rút gọn, nên hỏng thì phải báo
      def write_brief(asked = false)
        @brief_error = nil
        @tools ||= new_tools
        @tools.extra = job_tools
        session = @tab.data['sessions'][@engine.id]
        @work = @tab
        begin_links(session)
        @links.kept = @parts = Parts.known(@tab.data['huong_dan'].to_h[@engine.id], session, @engine.guide_every_turn?) if @parts.nil?
        @tools.paused = Brief::PAUSED
        @server ? @server.renew : @server = McpServer.new(@tools)
        @writer = { said: ''.dup, asked: asked, until: Time.now + Brief::SECONDS, length: @tab.data['usage'].to_h['context'] }
        request = Engines::Request.new(dir: turn_dir, folder: work_folder, prompt: Brief::ASK, model: @model, session: session, server: @server, mode: Gate::DEFAULT,
                                       linked: @links.offered.map { |tool| tool['name'] }, own: own_tools, guide: guide, fork: true)
        # Hãng không tách được nhánh thì lời nhờ này nằm lại trong cuộc trò chuyện
        @tab.data['bo_phieu'] = true unless @engine.forks?
        @writer[:turn] = Turn.new(@engine, request) { |event| brief_event(event) }
        @writer[:timer] = UI.start_timer(Chat::TICK, true) { tick_brief }
        push_brief
      rescue StandardError => e
        # Rút gọn hỏng thì chat vẫn chạy như thường, chỉ ghi lại lỗi
        UI.failed(e)
        @brief_error = e.message
        drop_brief
      end

      def brief_event(event)
        @writer[:said] << event[:text] if event[:text]
        @writer[:cost] = event[:usage] if event[:usage]
        if event[:totals]
          @writer[:cost] = Meter.of_turn(@tab.data['totals'], event[:totals])
          @writer[:totals] = event[:totals]
        end
        @limits.keep(@engine, event[:limits]) if event[:limits]
        @writer[:done] = event if event[:done] || event[:error]
      end

      def tick_brief
        return unless @writer

        @server.tick
        return end_brief if @writer[:turn].finished?

        return if Time.now < @writer[:until]

        @brief_error = 'lập phiếu quá lâu'
        fail_brief
      rescue StandardError => e
        UI.failed(e)
        @brief_error = e.message
        drop_brief
      end

      def fail_brief
        asked = @writer.to_h[:asked]
        drop_brief
        tell_failed if asked
      end

      # Thôi, giữ cuộc trò chuyện đầy đủ. Sau TURNS lượt nữa mới thử lại
      def drop_brief
        return unless @writer

        @writer[:turn]&.stop
        @tab.data['totals'] = @writer[:totals] if @writer[:totals]
        @tab.data['luot'] = 0
        close_writer
        tell_brief("Chưa rút gọn được, đoạn chat giữ nguyên.#{" (#{@brief_error})" unless @brief_error.to_s.empty?}")
      end

      def tell_brief(words)
        told, @brief_told = @brief_told, nil
        told&.call(words)
      end

      def close_writer
        UI.stop_timer(@writer[:timer]) if @writer[:timer]
        @writer[:turn]&.remove_files
        @writer = nil
        @tools.paused = nil if @tools
        push_brief
      end

      def end_brief
        words = Brief.clean(@writer[:said]) if @writer[:done].to_h[:done]
        unless words
          @brief_error = @writer[:done].to_h[:error].to_s[0, 200]
          return fail_brief
        end

        done = @writer
        data = @tab.data
        old = KEPT.map { |key| [key, data[key].to_h[@engine.id]] }.to_h.merge('totals' => done[:totals] || data['totals'], 'usage' => data['usage'], 'nang' => data['nang'].to_h[@engine.id], 'phieu' => brief&.reject { |key, _| key == 'cu' })
        now = { 'ma' => SecureRandom.hex(6), 'chu' => words, 'kem' => Brief.kept(data['log'], data['kem'].to_a), 'cu' => old }
        data['phieu'] = data['phieu'].to_h.merge(@engine.id => now)
        data['sessions'].delete(@engine.id)
        data['nang'] = data['nang'].to_h.merge(@engine.id => 0)
        data['usage'] = data['usage'].to_h.reject { |key, _| key == 'context' }
        data['luot'] = 0
        data.delete('totals')
        data.delete('bo_phieu')
        close_writer
        add_log('phieu', words, @tab, [], { 'ma' => now['ma'], 'dai' => done[:length], 'ton' => done[:cost] }.compact)
        push_brief
        push_usage
        tell_brief("Đã rút gọn đoạn chat#{" (đang dài #{(done[:length] / 1000.0).round} nghìn token)" if done[:length].to_i > 1000}. Tin sau bot làm tiếp từ phiếu tóm tắt, phần cũ trên máy vẫn còn đủ.")
      end

      # ---- gửi phiếu

      def run_turn(prompt)
        fresh = @work.data['sessions'][@engine.id].nil?
        @work.data['nang'] = @work.data['nang'].to_h.merge(@engine.id => 0) if fresh
        weigh(prompt)
        super
      end

      # Đi trước quy tắc và tin nhắn
      def guide_part(session)
        "#{super}#{brief_part(session)}"
      end

      def brief_part(session)
        skip = session && @work.data.delete('bo_phieu') ? Brief::SKIP : ''
        one = brief(@work)
        return skip if one.nil? || (session && one['gui'] == Brief.mark(one))

        edited = !session.nil? && !one['gui'].nil?
        one['gui'] = Brief.mark(one)
        @brief_sent = one
        "#{skip}#{Brief.message(one, edited)}"
      end

      # Lượt hỏng thì không chắc hãng đã nhận, lượt sau gửi lại
      def doubt_guide
        super
        @brief_sent&.delete('gui')
        @brief_sent = nil
      end

      # Mất cuộc trò chuyện cũ: phiếu lo phần trước nó, chỉ kể lại các tin sau đó
      def recap_log
        log = super
        one = brief(@work)
        at = one && log.rindex { |line| line['ma'] == one['ma'] }
        at ? log[(at + 1)..-1] : log
      end

      def build_prompt(*)
        super.tap do |prompt|
          sent = prompt.lines.map(&:strip).grep(/\A\[(?:Tệp người dùng gửi, đọc bằng user_file: |[^\]]*xem bằng công cụ user_image: )/)
          @work.data['kem'] = (@work.data['kem'].to_a | sent).last(Brief::THINGS) if sent.any?
        end
      end

      # ---- người dùng xem, sửa, nối lại

      def save_brief(mark, text)
        one = brief
        words = Brief.clean(text)
        return push_brief if one.nil? || one['ma'] != mark
        return push('type' => 'message', 'role' => 'note', 'text' => "Phiếu phải từ #{Brief::SIZE.min} tới #{Brief::SIZE.max} ký tự, chưa lưu.") unless words

        one['chu'] = words
        line = @tab.data['log'].reverse.find { |entry| entry['ma'] == mark }
        line['text'] = words if line
        @tab.save
        push_brief
      end

      # Chưa nhắn gì từ lúc rút gọn thì cuộc trò chuyện đầy đủ vẫn còn bên hãng
      def back?
        one = brief
        !one.nil? && one['cu'].is_a?(Hash) && @tab.data['sessions'][@engine.id].nil?
      end

      def go_back(mark)
        return push_brief if busy? || !back? || brief['ma'] != mark

        old = brief['cu']
        data = @tab.data
        KEPT.each { |key| old[key].nil? ? data[key].to_h.delete(@engine.id) : data[key] = data[key].to_h.merge(@engine.id => old[key]) }
        data['nang'] = data['nang'].to_h.merge(@engine.id => old['nang'].to_i)
        %w[totals usage].each { |key| old[key] ? data[key] = old[key] : data.delete(key) }
        old['phieu'] ? data['phieu'][@engine.id] = old['phieu'] : data['phieu'].delete(@engine.id)
        data['log'].reject! { |line| line['ma'] == mark }
        data['bo_phieu'] = true unless @engine.forks?
        # Người dùng muốn giữ đủ, nên lâu sau mới tự rút gọn lại
        data['luot'] = -4 * Brief::TURNS
        @tab.save
        push_state
      end

      # ---- không giẫm lên việc khác

      # Đường nào bắt đầu lượt mới cũng qua đây; tin gõ ở máy thì đã nằm chờ ở hàng chờ
      def start_turn(*)
        drop_brief
        super
      end

      def stop(*)
        drop_brief
        super
        push_brief
      end

      def reset_chat
        drop_brief
        super
      end

      def other_chat
        drop_brief
        super
      end

      def turn_boss(*)
        drop_brief
        super
      end

      def pick_model(*)
        drop_brief
        super
        push_brief
      end

      # ---- hiện

      def push_state
        super
        push_brief
      end

      # ma: phiếu còn sửa được. back: còn nối lại được cuộc đầy đủ. can: có gì để rút gọn không
      def push_brief
        push('type' => 'brief', 'writing' => writing?, 'auto' => Store.settings[SETTING] != false, 'can' => able? && @tab.data['luot'].to_i.positive?, 'ma' => brief.to_h['ma'], 'text' => brief.to_h['chu'], 'back' => back?)
      end
    end

    Panel.prepend(BriefRoom)
  end
end
