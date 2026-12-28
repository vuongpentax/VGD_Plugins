# encoding: UTF-8

module VGD
  module AiChat
    # Công cụ của bong bóng chung: phần không dính tới model SketchUp thì giữ nguyên, còn lại là của ba phần mềm qua apps.rb
    class PanelTools < Tools
      OWN = %w[note_done user_image user_file read_more guide suggest_rule suggest_experience read_experience read_skill windows].freeze

      # turn_info: thông tin lượt gửi cho SketchUp (desk.rb). front: cửa sổ người dùng vừa dùng
      # on_change: vừa sửa xong một lần, nhận cửa sổ, tên công cụ, có lùi được không. on_note: lời cần ghi vào đoạn chat. on_work: sắp làm ở cửa sổ này
      attr_writer :turn_info, :front, :on_change, :on_note, :on_work

      def tools
        @own ||= super.select { |tool| OWN.include?(tool['name']) || tool['name'] == 'approve' } +
                 [tool('windows', 'Xem các cửa sổ SketchUp, 3ds Max, AutoCAD đang mở trên máy này: file nào, có sửa đổi chưa lưu không, cửa sổ nào người dùng vừa dùng. ' \
                                  'Một phần mềm mở nhiều cửa sổ thì phải chọn đúng cửa sổ có file người dùng nói tới rồi mới làm.',
                       { 'chon' => { 'type' => 'string', 'description' => 'Tên file, đường dẫn hoặc số cửa sổ. Bỏ trống thì chỉ xem.' } }, [])]
      end

      private

      # Công cụ SketchUp trùng tên với công cụ có sẵn của lớp cha, nên chỉ những tên trên mới được chạy ở đây
      def use_tool(name, args, &done)
        return done.call(windows(args['chon'].to_s)) if name == 'windows'
        return super if OWN.include?(name) || name == 'approve'

        done.call(text("Không có công cụ #{name}. Phần mềm có công cụ đó chưa mở.", true))
      end

      def run_tool(name, args, &done)
        link, tool = @links.find(name) unless OWN.include?(name)
        return use_tool(name, args, &done) unless link

        window = link.target
        return done.call(text(@links.unclear(link), true)) unless window

        @on_work&.call(window)
        window.app == 'su' ? in_sketchup(link, window, tool, args, &done) : with_ticket(link, window, tool, args, &done)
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

      def use_ticket(link, window, tool, args, ticket, verdict, &done)
        fresh = verdict.writes.to_a.reject { |f| File.exist?(f) }
        @links.call(link, tool, args, 'cua_so' => window.pid, Links::TICKET => ticket['ve'].to_s) do |result|
          # File vừa tạo thì sửa tiếp khỏi hỏi, như với SketchUp
          fresh.each { |f| @gate.made(f) if File.exist?(f) }
          @on_change&.call(window, tool['name'], result.dig('_meta', 'hoan_tac') == true) unless result['isError']
          done.call(result)
        end
      end

      # ---- SketchUp: bên đó xét quyền bằng đúng luật của khung chat riêng, cần phép thì gửi câu hỏi về đây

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
