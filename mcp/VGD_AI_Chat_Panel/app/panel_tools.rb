# encoding: UTF-8

module VGD
  module AiChat
    # Công cụ của bong bóng chung: phần không dính tới model SketchUp thì giữ nguyên, còn lại là của ba phần mềm qua apps.rb
    class PanelTools < Tools
      include MaxWindow

      OWN = %w[note_done user_image user_file read_more guide suggest_rule suggest_experience read_experience read_skill windows open_app].freeze

      # turn_info: thông tin lượt gửi cho SketchUp (desk.rb). front: cửa sổ người dùng vừa dùng
      # on_craft: app Craft bắt đầu hoặc thôi làm. on_change: vừa sửa xong một lần, nhận cửa sổ, tên công cụ, có lùi được không. on_note: lời cần ghi vào đoạn chat. on_work: sắp làm ở cửa sổ này
      # on_open: mở phần mềm có mã này trên máy
      # claim: xin giữ một cửa sổ tới hết lượt, vì có thể có đoạn chat khác đang làm ở đó (rooms.rb)
      # on_picture: công cụ vừa trả về một ảnh khung nhìn
      attr_writer :on_picture, :claim, :on_open, :turn_info, :front, :on_change, :on_note, :on_work, :on_craft
      # extra: công cụ chia việc của đoạn này, tên => [khai báo, khối nhận tham số, trả chữ và có lỗi không] (jobs_room.rb)
      attr_writer :extra
      # paused: công cụ tạm nghỉ, chữ này là lý do. on_result: vừa trả một kết quả cho bot, nhận tham số và kết quả (brief_room.rb)
      attr_writer :paused, :on_result
      # on_closed: bot cần phần mềm này mà nó chưa mở (phone_watch.rb)
      attr_writer :on_closed
      # on_step: vừa làm xong một việc trong phần mềm: mã phần mềm, số tiến trình của cửa sổ (nil là không biết), file, việc (nhat_ky.rb)
      attr_writer :on_step

      def call(name, args, &done)
        return done.call(name == 'approve' ? text(JSON.generate('behavior' => 'deny', 'message' => @paused)) : text(@paused, true)) if @paused

        super(name, args) do |result|
          @on_result&.call(args, result)
          done.call(result)
        end
      end

      def tools
        @own ||= super.select { |tool| OWN.include?(tool['name']) || tool['name'] == 'approve' } +
                 [tool('windows', 'Xem các cửa sổ SketchUp, 3ds Max, AutoCAD đang mở trên máy này: file nào, có sửa đổi chưa lưu không, cửa sổ nào người dùng vừa dùng. ' \
                                  'Một phần mềm mở nhiều cửa sổ thì phải chọn đúng cửa sổ có file người dùng nói tới rồi mới làm.',
                       { 'chon' => { 'type' => 'string', 'description' => 'Tên file, đường dẫn hoặc số cửa sổ. Bỏ trống thì chỉ xem.' } }, []),
                  tool('open_app', 'Mở SketchUp, 3ds Max hoặc AutoCAD trên máy này (bản người dùng dùng gần nhất), khi người dùng nhờ mở hoặc nhờ làm việc trong phần mềm đó mà nó chưa mở. ' \
                                   'Phần mềm mở lâu, nên gọi một lần rồi trả lời người dùng, đừng chờ.',
                       { 'phan_mem' => { 'type' => 'string', 'enum' => Links::NAMES.keys & %w[su max cad], 'description' => 'su là SketchUp, max là 3ds Max, cad là AutoCAD' } }, ['phan_mem'])]
        @own + @extra.to_h.values.map(&:first)
      end

      private

      # Công cụ SketchUp trùng tên với công cụ có sẵn của lớp cha, nên chỉ những tên trên mới được chạy ở đây
      def use_tool(name, args, &done)
        return done.call(windows(args['chon'].to_s)) if name == 'windows'
        return done.call(open_app(args['phan_mem'].to_s)) if name == 'open_app'
        return super if OWN.include?(name) || name == 'approve'

        return done.call(text('Tham số app chưa đúng, hoặc phần mềm đó đang tắt với khung chat. Cần bật thì nhờ người dùng bấm nút App.', true)) if name.start_with?('office_', 'app_')
        return done.call(text('Tham số app chưa đúng, hoặc app Craft đó đang tắt. Xem dòng [...] trong tin nhắn; cần bật thì nhờ người dùng bấm nút App.', true)) if name.start_with?('craft_')

        done.call(text("Không có công cụ #{name}. Phần mềm có công cụ đó chưa mở.", true))
      end

      def run_tool(name, args, &done)
        return done.call(text(*@extra[name][1].call(args))) if @extra.to_h.key?(name)

        link, tool = @links.find(name, args) unless OWN.include?(name)
        return use_tool(name, args, &done) unless link

        reply_to = done
        done = lambda do |result|
          result['content'].to_a.each { |part| @on_picture&.call(part['mimeType'], part['data']) if part['type'] == 'image' }
          step(link, tool || { 'name' => name }, args, result)
          reply_to.call(result)
        end
        return claimed(link.id, link.label, done) { |reply| in_craft(link, name, args, &reply) } if link.is_a?(Craft::App)
        return claimed(link.id, link.label, done) { |reply| in_office(link, name, args, &reply) } if link.is_a?(OfficeApps::App)

        window = link.target
        @on_closed&.call(link.id) if window.nil? && link.windows.empty?
        return done.call(text(@links.unclear(link), true)) unless window

        claimed("#{window.app}#{window.pid}", "#{Links::NAMES[window.app]} (#{window.name})", done) do |reply|
          @on_work&.call(window)
          next in_max_window(window, args, &reply) if tool['name'] == MaxWindow::TOOL['name'] && window.app == 'max'

          window.app == 'su' ? in_sketchup(link, window, tool, args, &reply) : with_ticket(link, window, tool, args, &reply)
        end
      end

      def step(link, tool, args, result)
        return unless @on_step && (Diary.step?(tool) || (tool['name'] == MaxWindow::TOOL['name'] && !args['bam'].to_s.empty?))

        window = link.target if link.respond_to?(:target)
        file = window ? window.name : File.basename(args['tep'].to_s.tr('\\', '/'))
        @on_step.call(link.id, window&.pid, file, "#{Diary.work(tool['name'], args)}#{' (không làm được)' if result['isError']}")
      end

      def claimed(key, name, done, &work)
        return work.call(done) unless @claim

        now = true
        @claim.call(key, name) do |problem|
          next done.call(text(problem, true)) if problem

          # Tới lượt sau khi đã chờ đoạn khác thì lỗi phải trả về đúng lần gọi này
          now ? work.call(done) : guarded(done, &work)
        end
        now = false
      end

      def windows(wanted)
        open = @links.windows
        return text(@links.list(open, @front&.call)) if wanted.strip.empty?

        found = Windows.new.find(open, wanted)
        unless found.size == 1
          why = found.empty? ? "Không có cửa sổ nào mở đúng \"#{wanted}\"" : 'Có nhiều cửa sổ trùng tên, chọn bằng số cửa sổ'
          return text("Chưa chọn được. #{why}.\n#{@links.list(open, @front&.call)}", true)
        end

        window = found.first
        link = @links.of(window.app)
        link.choose(window.pid)
        text("Đã chọn cửa sổ #{link.label} đang mở #{window.name}. Xem file đó trước (#{{ 'su' => 'model_info', 'max' => 'max_scene_info', 'cad' => 'cad_info' }[window.app]}) rồi mới làm.")
      end

      def open_app(id)
        return text('phan_mem phải là su, max hoặc cad.', true) unless %w[su max cad].include?(id)

        name = Links::NAMES[id]
        open = @links.of(id).windows
        return text("#{name} đang mở sẵn: #{open.map(&:name).join(', ')}.") if open.any?
        return text("Đang ở cấp Plan nên chưa mở #{name}. Người dùng tự bấm ô #{name} trên đầu khung chat, hoặc đổi cấp độ quyền.", true) if @gate&.plan?

        @on_open&.call(id)
        text("Đã bảo máy mở #{name}, một lúc nữa mới dùng được. Nói với người dùng là đang mở, mở xong thì nhắn tiếp để làm. Máy chưa cài hoặc mở không được thì khung chat tự báo cho người dùng.")
      end

      # Ghi trên câu hỏi: làm ở đâu
      def place(window)
        { 'app' => Links::NAMES[window.app], 'file' => window.name, 'window' => window.pid }
      end

      # ---- 3ds Max, AutoCAD: phần nối không tự hỏi mà trả vé, khung chat xét theo cấp độ quyền và luật cứng rồi gọi lại kèm vé

      def with_ticket(link, window, tool, args, &done)
        @links.call(link, tool, args, 'cua_so' => window.pid) do |result|
          ticket = result.dig('_meta', Links::TICKET)
          next done.call(result) unless ticket.is_a?(Hash)

          guarded(done) do |reply|
            gate = (@gate ||= Gate.new(mode: Gate::DEFAULT, folder: ''))
            why = gate.full? && waits_for_someone(link.id, args['code'].to_s, ticket)
            next reply.call(text(why, true)) if why

            verdict = gate.linked(link.id, ticket)
            use = -> { use_ticket(link, window, tool, args, ticket, verdict, &reply) }
            case verdict.answer
            when :refuse then reply.call(text(verdict.message, true))
            when :run then use.call
            else @ask.call(verdict.kinds, verdict.files.map { |f| described(f) }, ticket['chi_tiet'].to_s, place(window)) { |allowed| allowed ? use.call : reply.call(text(REFUSED, true)) }
            end
          end
        end
      end

      # MAXScript mở hộp thoại, chờ bấm chuột: không có ai ở máy thì 3ds Max đứng tới sáng. AutoLISP loại này thì phần nối AutoCAD đã chặn sẵn
      BOXES = /\b(?:messageBox|queryBox|yesNoCancelBox|getOpenFileName|getSaveFileName|getSavePath|getMAXOpenFileName|getMAXSaveFileName|pickPoint|pickObject|createDialog|MouseTrack|trackMouse)\b/i.freeze

      # Cấp Toàn quyền: lệnh sẽ đứng chờ người dùng ở phần mềm kia. Trả lý do cho bot, false là không có
      def waits_for_someone(app, code, ticket)
        # cho: phần nối đã soi cả tệp script
        return FullAccess::NO_BOX if app == 'max' && ticket['cho'] == true
        return FullAccess::NO_BOX if app == 'max' && code.gsub(/"(?:[^"\\]|\\.)*"/, '""') =~ BOXES
        # Bản vẽ chưa có tên thì QSAVE mở hộp đặt tên
        return 'Chưa làm: bản vẽ này chưa lưu lần nào nên QSAVE sẽ mở hộp thoại đặt tên, mà không có ai ở máy. Đặt FILEDIA là 0 rồi dùng SAVEAS với đường dẫn đầy đủ, xong trả FILEDIA lại như cũ.' if app == 'cad' && code =~ /QSAVE/i && !File.file?(ticket['tep'].to_s)

        false
      end

      def use_ticket(link, window, tool, args, ticket, verdict, &done)
        fresh = verdict.writes.to_a.reject { |f| File.exist?(f) }
        @links.call(link, tool, args, 'cua_so' => window.pid, Links::TICKET => ticket['ve'].to_s) do |result|
          # File vừa tạo thì sửa tiếp khỏi hỏi, như với SketchUp
          fresh.each { |f| @gate.made(f) if File.exist?(f) }
          @on_change&.call(window, tool['name'], result.dig('_meta', 'hoan_tac') == true) unless result['isError']
          done.call(result)
        end
      end

      # ---- app Craft: tự nó không hỏi chi hết, nên ở đây xét đường dẫn (craft.rb) rồi xét quyền như với AutoCAD

      def in_craft(link, name, args, &done)
        job = link.job(name, args)
        return craft_allowed(link, job, &done) unless job.own

        # Lưu vào chính file đang mở: hỏi app đó là file nào, để hỏi người dùng đúng tên
        tool, about, path = job.own
        @links.call(link, { 'name' => tool }, about, {}) do |result|
          guarded(done) do |reply|
            next reply.call(result) if result['isError']

            file = path.call(JSON.parse(result['content'].to_a.map { |part| part['text'] }.compact.first.to_s)).to_s
            raise Craft::No, 'Chưa làm gì. File này chưa lưu lần nào, cần đặt tên (duong_dan).' if file.empty?

            job.writes = [Craft.writing(file, link.saves)]
            craft_allowed(link, job, &reply)
          end
        end
      rescue Craft::No => e
        done.call(text(e.message, true))
      end

      def craft_allowed(link, job, &done)
        return craft_run(link, job, &done) unless job.edit

        files = job.writes.to_a + (job.folder ? [File.join(job.folder, '(các file mới)')] : [])
        gate = (@gate ||= Gate.new(mode: Gate::DEFAULT, folder: ''))
        verdict = gate.linked(link.id, { 'viec' => [files.any? ? 'ghi' : 've'], 'ghi_de' => files, 'ro' => true, 'chi_tep' => files.any? }, Craft.folder)
        run = -> { craft_run(link, job, &done) }
        case verdict.answer
        when :refuse then done.call(text(verdict.message, true))
        when :run then run.call
        else @ask.call(verdict.kinds, verdict.files.map { |f| described(f) }, craft_detail(job), { 'app' => link.label, 'file' => job.writes.to_a.map { |f| File.basename(f) }.join(', ') }) { |allowed| allowed ? run.call : done.call(text(REFUSED, true)) }
        end
      end

      def craft_detail(job)
        job.args.empty? ? job.name : "#{job.name} #{JSON.generate(job.args)}"[0, 2000]
      end

      def craft_run(link, job, &done)
        fresh = job.writes.to_a.reject { |file| File.exist?(file) }
        # Cấp Toàn quyền thì gate đã cất bản cũ rồi
        kept = @gate&.full? ? [] : (job.writes.to_a - fresh).reject { |file| @gate&.made?(file) }.map { |file| [file, Craft.keep_old(file)] }
        fresh.each { |file| FileUtils.mkdir_p(File.dirname(file)) }
        @on_craft&.call(link.id)
        @links.call(link, { 'name' => job.name }, job.args, {}) do |result|
          @on_craft&.call(nil)
          unless result['isError']
            fresh.each { |file| @gate&.made(file) if File.exist?(file) }
            kept.each { |file, copy| @on_note&.call("Đã lưu đè #{file}. Bản cũ cất ở #{copy}") }
          end
          guarded(done) { |reply| reply.call(craft_result(result, job.shape)) }
        end
      rescue SystemCallError => e
        done.call(text("Chưa làm gì. Không cất được bản cũ hoặc không tạo được thư mục: #{e.message}", true))
      end

      # ---- Word, Excel, PowerPoint (office.rb), phần mềm thiết kế (design.rb) đang mở: xét quyền ở đây, chương trình con chỉ làm

      def in_office(link, name, args, &done)
        job = link.job(name, args, @gate ? @gate.folder : '')
        return office_allowed(link, job, {}, &done) unless job.own

        # Lưu vào chính file đang mở: hỏi trước là file nào
        @links.call(link, { 'name' => "#{link.family::PREFIX}_path" }, job.args, {}) do |result|
          guarded(done) do |reply|
            next reply.call(result) if result['isError']

            open = JSON.parse(result['content'].first['text'])
            next reply.call(text('Chưa làm gì. File này chưa lưu lần nào, cần đặt tên (duong_dan).', true)) if open['tep'].empty?

            job.writes = [open['tep']]
            office_allowed(link, job, open, &reply)
          end
        end
      rescue OfficeApps::No => e
        done.call(text("Chưa làm gì. #{e.message}", true))
      end

      READING = 'đọc file ngoài thư mục dự án'.freeze

      def office_allowed(link, job, open, &done)
        run = -> { office_run(link, job, &done) }
        return run.call unless job.edit || job.reads.to_a.any?

        gate = (@gate ||= Gate.new(mode: Gate::DEFAULT, folder: ''))
        # File trên OneDrive, SharePoint thì Office đưa địa chỉ web, không có trên đĩa để so
        web, files = job.writes.to_a.partition { |file| file =~ %r{\Ahttps?://}i }
        ticket = { 'viec' => [job.own ? 'luu' : files.any? ? 'ghi' : 've'], 'ghi_de' => files, 'ro' => true, 'chi_tep' => files.any?, 'tep' => open['tep'], 'chua_luu' => open['chua_luu'] }
        verdict = gate.linked(link.id, ticket)
        return done.call(text(verdict.message, true)) if verdict.answer == :refuse

        if gate.full?
          web.each { |file| Stash.note(gate.full.turn, 'web', file) }
          return run.call
        end
        kinds = verdict.kinds.to_a
        kinds = [] if !job.edit && !job.writes
        kinds |= [Risk::SAVE] if web.any?
        far = job.reads.to_a.reject { |file| gate.inside?(file) || gate.made?(file) || said?(file) }
        kinds |= [READING] if far.any?
        return run.call if kinds.empty?

        shown = verdict.files.to_a + web + far
        @ask.call(kinds, shown.map { |f| described(f) }, office_detail(job), { 'app' => link.label, 'file' => job.args['tep'].to_s }) { |allowed| allowed ? run.call : done.call(text(REFUSED, true)) }
      end

      # Tin nhắn người dùng vừa gõ có nhắc đúng tên file này
      def said?(file)
        words = @turn_info ? @turn_info.call['loi'].to_s : ''
        words.unicode_normalize(:nfc).downcase.include?(File.basename(file).unicode_normalize(:nfc).downcase)
      end

      def office_detail(job)
        return '' if job.name.start_with?('office_', 'app_')

        JSON.generate(job.args.reject { |key, _| key == 'tep' })[0, 2000]
      end

      def office_run(link, job, &done)
        files = job.writes.to_a.reject { |file| file =~ %r{\Ahttps?://}i }
        fresh = files.reject { |file| File.exist?(file) }
        kept = @gate&.full? ? [] : (files - fresh).reject { |file| @gate&.made?(file) }.map { |file| [file, Craft.keep_old(file, link.family::GROUP)] }
        fresh.each { |file| FileUtils.mkdir_p(File.dirname(file)) }
        meta = job.edit ? { 'luot' => (@turn_info ? @turn_info.call['so'] : nil).to_s, 'kho' => link.family.room } : {}
        @on_craft&.call(link.id)
        @links.call(link, { 'name' => job.name }, job.args, meta) do |result|
          @on_craft&.call(nil)
          saved = result.dig('_meta', 'sao')
          @on_note&.call("Bản #{link.label} trước khi sửa cất ở #{saved}") if saved
          unless result['isError']
            fresh.each { |file| @gate&.made(file) if File.exist?(file) }
            kept.each { |file, copy| @on_note&.call("Đã lưu đè #{file}. Bản cũ cất ở #{copy}") }
          end
          guarded(done) { |reply| reply.call(craft_result(result, nil)) }
        end
      rescue SystemCallError => e
        done.call(text("Chưa làm gì. Không cất được bản cũ hoặc không tạo được thư mục: #{e.message}", true))
      end

      # App trả JSON thụt dòng, viết gọn lại cho đỡ token. Dài thì cắt trang như kết quả của SketchUp
      def craft_result(result, shape)
        parts = result['content'].to_a
        words = parts.map { |part| part['text'] if part['type'] == 'text' }.compact.join("\n")
        return result.merge('content' => parts) if parts.any? { |part| part['type'] == 'image' }

        begin
          found = JSON.parse(words)
          words = JSON.generate(shape ? shape.call(found) : found)
        rescue JSON::ParserError
          nil
        end
        paged(words, result['isError'] == true)
      end

      # ---- SketchUp: bên đó xét quyền bằng đúng luật của khung chat, cần phép thì gửi câu hỏi về đây

      def in_sketchup(link, window, tool, args, &done)
        @links.call(link, tool, args, 'cua_so' => window.pid, 'luot' => @turn_info.call) { |result| from_sketchup(window, tool, result, &done) }
      end

      def from_sketchup(window, tool, result, &done)
        question = result.dig('_meta', Desk::ASKING)
        unless question.is_a?(Hash)
          result.dig('_meta', 'ghi').to_a.each { |line| @on_note&.call(line.to_s) }
          @on_change&.call(window, tool['name'], true) if result.dig('_meta', 'hoan_tac') == true
          return done.call(renamed(result))
        end

        @ask.call(question['viec'].to_a.map(&:to_s), question['tep'].to_a.map(&:to_s), question['chi_tiet'].to_s, place(window)) do |allowed, again|
          @links.order(window, 'vgd/tra_loi', 'so' => question['so'], 'duoc' => allowed == true, 'lai' => again == true) { |answer| from_sketchup(window, tool, answer, &done) }
        end
      end

      # SketchUp nhắc gọi read_more; ở đây công cụ đó mang tên khác
      def renamed(result)
        parts = result['content'].to_a.map do |part|
          part['type'] == 'text' ? part.merge('text' => part['text'].to_s.gsub(/\bgọi read_more\b/i, "gọi #{Apps::SketchUp::RENAMED['read_more']}")) : part
        end
        result.merge('content' => parts)
      end

      def how_to_open(entry)
        "[#{entry['ten']}] Tệp này không đọc thành chữ được. Nó nằm ở #{Attachments.path(entry['tep'])} (bản chép, sửa không đụng tệp gốc). " \
          'Muốn dùng thì nhập vào phần mềm đọc được nó, và chỉ khi người dùng nhờ; họ mới gửi mà chưa nói thì hỏi trước. Lỗi khi nhập thì báo đúng lỗi, đừng đoán nội dung.'
      end

      def note_for(entry, whole)
        return "\n[DXF này nằm ở #{Attachments.path(entry['tep'])}.]" if entry['loai'] == 'dxf'

        super
      end
    end
  end
end
