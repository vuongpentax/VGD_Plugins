# encoding: UTF-8

module VGD
  module AiChat
    # Cổng quyền chung cho cả ba hãng: năm cấp độ như app Claude, và luật cứng khi lưu, xoá có hiệu lực ở cả năm cấp.
    # Cấp thứ sáu, Toàn quyền, do người dùng yêu cầu: không hỏi câu nào, thay bằng cất bản cũ (full_access.rb).
    # Mỗi tin nhắn của người dùng có một Gate mới. Gate chỉ trả lời "chạy", "hỏi" hay "từ chối"; việc hỏi do khung chat làm.
    class Gate
      # Năm cấp đầu: thứ tự và tên theo ô chọn quyền của app Claude
      MODES = [
        ['default', 'Manual', 'Hỏi trước mỗi lần sửa model, ghi file, chạy lệnh.'],
        ['acceptEdits', 'Accept edits', 'Tự sửa model và file trong thư mục dự án, việc khác thì hỏi.'],
        ['plan', 'Plan', 'Chỉ xem và lập kế hoạch, chưa sửa gì.'],
        ['auto', 'Auto', 'Tự làm, việc rủi ro mới hỏi.'],
        ['bypassPermissions', 'Bypass permissions', 'Gần như không hỏi. Chỉ dùng với bản nháp.'],
        [FullAccess::MODE, 'Toàn quyền', 'Không hỏi gì, kể cả đè và xoá file. Bản cũ được cất lại trước.']
      ].freeze
      DEFAULT = 'acceptEdits'

      # answer: :run, :ask hoặc :refuse. Hỏi thì có kinds (loại việc) và files; từ chối thì có message cho bot
      # deletes, writes: những file lệnh được đụng tới khi đã hỏi xong, gồm cả file khung chat tự biết dù bot chưa khai
      Verdict = Struct.new(:answer, :kinds, :files, :message, :deletes, :writes, keyword_init: true)

      DESIGN_FILES = %w[.skp .skb .layout .dwg .dxf .pdf .cdr .ai .psd .pln .pla].freeze
      # Lệnh máy có thể xoá, dời hoặc ghi đè file
      SHELL_TOUCH = /\b(?:rm|rmdir|rd|del|erase|unlink|shred|mv|move|ren|rename|cp|copy|xcopy|robocopy|ri|mi|rni|cpi|dd|truncate|rsync|tee|rmtree|rmSync|unlinkSync|shutil)\b|
                     \b(?:Remove|Move|Rename|Copy)-Item|\b(?:Set|Add|Clear)-Content\b|\bOut-File\b|\bTee-Object\b|\b(?:Expand|Compress)-Archive\b|
                     \b(?:sed|perl)\b[^|;&]*\s-\w*i|\bgit\s+(?:clean|checkout|reset|restore|rm|mv|stash|switch|rebase)\b|\s-(?:delete|exec)\b|
                     \bos\.(?:remove|unlink|rename|replace)\b|\bFile[\].:]+(?:Delete|Move|Copy|WriteAll\w+|unlink|write)\b|\.(?:Delete|MoveTo|CopyTo)\(/xi.freeze
      REDIRECT = />{1,2}\s*("[^"]+"|'[^']+'|[^\s;|&<>]+)/.freeze
      NOWHERE = /\A(?:&\d|\$null|nul|\/dev\/null)\z/i.freeze
      SHELL_DELETE_ONE = /\A\s*(?:rm|del|erase|unlink|ri|Remove-Item)\s+([^|&;<>$*?(){}\[\]`\n%]+)\z/i.freeze
      EDITORS = %w[Write Edit NotebookEdit].freeze
      SHELLS = %w[Bash PowerShell Monitor].freeze

      attr_reader :mode, :folder

      # text: chính tin nhắn người dùng vừa gõ. on_consent: gọi khi làm một việc cứng nhờ tin nhắn đó, để ghi vào khung chat
      # model: model của lượt này; không đưa thì là model đang mở
      # every_time: ghi hay xoá file nào cũng hỏi, kể cả file bot vừa tạo. Cấp Manual luôn như vậy
      # turn: số của lượt, ghi kèm các bản cũ cất ở cấp Toàn quyền. Có every_time thì không bao giờ được cấp đó
      # save_open: người dùng có đang bật ô "Được lưu file đang mở" không, hỏi lại mỗi lệnh. Chỉ khung chat đổi được ô đó
      def initialize(mode:, folder:, text: '', model: nil, every_time: false, save_open: nil, turn: nil, &on_consent)
        @mode = MODES.any? { |id, _| id == mode } && !(every_time && mode == FullAccess::MODE) ? mode : DEFAULT
        @full = FullAccess.new(self, turn) if @mode == FullAccess::MODE
        @every_time = every_time || @mode == 'default'
        @folder = folder.to_s
        @consent = Consent.new(text)
        @model = model
        @on_consent = on_consent
        @save_open = save_open
        @saving = false
        @made = {}
        @held = {}
      end

      # Cấp Toàn quyền, nil ở các cấp khác
      attr_reader :full

      def full?
        !@full.nil?
      end

      def plan?
        @mode == 'plan'
      end

      FILE_KINDS = [Risk::DELETE, Risk::WRITE, Risk::SAVE].freeze

      # ---- lệnh Ruby trong SketchUp, chung cho ba hãng

      # deletes, writes: đường dẫn bot khai sẽ xoá hoặc ghi đè
      def ruby(code, deletes, writes)
        return Verdict.new(answer: :refuse, message: OWN_DATA) if code =~ /AiChat|ClaudeChat/i
        return @full.ruby(code, deletes, writes) if full?

        kinds = Risk.kinds(code)
        held = @held[code]
        if held
          kinds |= [Risk::PLUGIN] if held[:plugin]
          deletes |= held[:delete]
          writes |= held[:write]
        end
        reads = kinds.empty? && Risk.reads_only?(code) && (deletes + writes).empty?
        return Verdict.new(answer: :run) if reads
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan?

        # Lưu model đang mở thì khỏi cần khai, khung chat tự biết là file nào
        writes |= [model_path] if Risk.saves_open_model?(code) && !model_path.empty?
        # Đã được phép lưu file đang mở thì đường dẫn đó khỏi hỏi, nhưng cũng không mở cho cách ghi nào khác ngoài model.save (saves_open?)
        @saving = @save_open&.call == true && !model_path.empty? && File.exist?(model_path)
        saves = @saving && !held.to_h[:write].to_a.any? { |f| same?(f, model_path) } && (writes.any? { |f| same?(f, model_path) } || Risk.only_saves?(code))
        writes = writes.reject { |f| same?(f, model_path) } if saves
        noted(:save, model_path) if saves && Risk.only_saves?(code)
        hard = deletes.reject { |f| free_to_delete?(:delete, f) }
        over = writes.reject { |f| free_to_write?(f) }
        asked = [(Risk::DELETE unless hard.empty?), *write_kinds(over, kinds)].compact
        # Manual cũng không hỏi lại việc xoá, ghi đè mà tin nhắn người dùng đã nói rõ, miễn là lệnh không làm gì khác
        requested = (hard + over).empty? && ((deletes + writes).any? || saves) && (kinds - FILE_KINDS).empty? && Risk.only_files?(code)
        asked |= level_kinds(code, kinds) unless requested
        return Verdict.new(answer: :run, deletes: deletes, writes: writes) if asked.empty?

        Verdict.new(answer: :ask, kinds: asked, files: (hard + over).uniq, deletes: deletes, writes: writes)
      end

      # Đoạn code vừa bị chặn vì lệnh của plugin khác định làm việc phải hỏi. Bot gọi lại y nguyên thì hỏi người dùng, kèm tên file đã biết
      def hold(code, action = nil, file = nil, plugin: true)
        list = @held[code] ||= { delete: [], write: [] }
        list[:plugin] = true if plugin
        list[:close] = true if action == :close
        list[action == :write ? :write : :delete] |= [file] if file
      end

      # Công cụ dựng hình có sẵn: chỉ vẽ, không đụng file
      def draw
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan?

        @mode == 'default' ? Verdict.new(answer: :ask, kinds: [Risk::DRAW], files: []) : Verdict.new(answer: :run)
      end

      # Công cụ Megasu (megasu_tools.rb). kind: loại công cụ; commands: mã các lệnh sẽ chạy; words: mọi chữ trong tham số
      def megasu(kind, commands, words)
        words = words.map { |word| utf8(word) }
        return Verdict.new(answer: :refuse, message: OWN_FILES) if words.any? { |word| own_roots.any? { |root| word.tr('\\', '/').downcase.include?(root) } }
        return Verdict.new(answer: :refuse, message: PluginCommands::STUCK) if (commands & PluginCommands::HANGS).any?

        files = words.select { |word| word =~ %r{\A(?:[a-z]:[\\/]|\\\\|/)[^\n]*\.\w{2,6}\z}i }
        return Verdict.new(answer: :run) if kind == :look && files.all? { |file| File.file?(file) }
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan?
        return Verdict.new(answer: :run) if kind == :pick && files.empty?

        known = files.empty? && (kind == :edit || kind == :command && commands.any? && commands.all? { |name| PluginCommands.safe?(name) })
        return draw if known
        return full_megasu(files) if full?

        kinds = [Risk::PLUGIN]
        kinds << Risk::CLOSE if (commands & PluginCommands::LEAVES).any? && unsaved?
        Verdict.new(answer: :ask, kinds: kinds, files: files)
      end

      # Công cụ có sẵn ghi ra các file này, luôn là file mới (LayOut, PDF)
      def create(files)
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan?
        return Verdict.new(answer: :run) if full? && files.none? { |f| File.exist?(f) }

        over = files.reject { |f| free_to_write?(f) }
        over.empty? ? Verdict.new(answer: :run) : Verdict.new(answer: :ask, kinds: write_kinds(over, []).compact, files: over)
      end

      # ---- 3ds Max, AutoCAD, app Craft khi làm từ bong bóng chung (mcp/VGD_AI_Chat_Panel)

      # File đang mở bên đó, thay cho model của SketchUp
      Opened = Struct.new(:path, :changed) do
        def modified?
          changed
        end
      end

      # Phần nối soi lệnh rồi trả vé, ở đây quyết định như với lệnh Ruby. Vé gồm viec: mã các loại việc (risk.rb); xoa, ghi_de: đường dẫn bot khai;
      # ro: trong lệnh không có đường dẫn nào khác những file đã khai; chi_tep: lệnh chỉ đụng file, không sửa gì khác; tep, chua_luu: file đang mở
      # near: thư mục người dùng đã chọn riêng cho app đó (app Craft), tạo file mới trong đó cũng như trong thư mục dự án
      def linked(app, ticket, near = nil)
        @near = near.to_s
        return Verdict.new(answer: :refuse, message: "Đang ở cấp Plan: chỉ xem #{Links::NAMES[app]}, chưa được sửa gì. Xem xong thì viết kế hoạch rồi dừng, chờ người dùng bấm.") if plan?

        @model = Opened.new(ticket['tep'].to_s, ticket['chua_luu'] == true)
        ids = ticket['viec'].to_a.map(&:to_s)
        kinds = ids.map { |id| Risk::TICKET[id] }.compact
        return @full.linked(ticket, kinds) if full?

        deletes, writes = ticket.values_at('xoa', 'ghi_de').map { |list| list.to_a.map(&:to_s) }
        clear = ticket['ro'] == true
        saves = clear && @save_open&.call == true && File.file?(model_path) && (kinds & FILE_KINDS) == [Risk::SAVE] && writes.any? { |f| same?(f, model_path) }
        noted(:save, model_path) if saves
        hard = deletes.reject { |f| clear && free_to_delete?(:delete, f) }
        over = writes.reject { |f| clear && ((saves && same?(f, model_path)) || free_to_write?(f)) }
        asked = [(Risk::DELETE unless hard.empty?), *write_kinds(over, kinds)].compact
        asked = kinds & FILE_KINDS if asked.empty? && (hard + over).any?
        requested = clear && ticket['chi_tep'] == true && (hard + over).empty? && (deletes + writes).any?
        asked |= linked_kinds(app, ids, kinds) unless requested
        return Verdict.new(answer: :run, deletes: deletes, writes: writes) if asked.empty?

        Verdict.new(answer: :ask, kinds: asked, files: (hard + over).uniq, deletes: deletes, writes: writes)
      end

      PLAN_REFUSAL = 'Đang ở cấp Plan: chỉ xem, chưa được sửa gì. Lệnh này có chỗ sửa, hoặc có hàm không chắc là chỉ đọc. ' \
                     'Muốn xem thì dùng model_info, screenshot hoặc lệnh chỉ đọc số liệu. Xem xong thì viết kế hoạch rồi dừng, chờ người dùng bấm.'

      # Ghim comment ghi ai viết và ai đã cho phép, nên lệnh Ruby của bot không được đụng vào
      OWN_DATA = 'Lệnh Ruby không được đụng vào phần của khung chat. Đọc comment bằng read_pins, trả lời bằng reply_pin.'

      # Những gì cấp độ đang chọn bắt phải hỏi, ngoài luật cứng về file
      def level_kinds(code, kinds)
        always = kinds & [Risk::LOWLEVEL, Risk::PLUGIN]
        always << Risk::CLOSE if (Risk.closes_model?(code) || PluginCommands.leaves_model?(code) || @held.dig(code, :close)) && unsaved?
        # Xoá và ghi file do Guard soi lúc chạy, biết đúng đường dẫn, nên không hỏi theo chữ trong code
        others = kinds - FILE_KINDS - [Risk::LOWLEVEL, Risk::PLUGIN]
        others -= [Risk::MODEL] if always.include?(Risk::CLOSE)
        case @mode
        when 'default' then always + others + (kinds & FILE_KINDS) + (kinds.empty? ? [Risk::DRAW] : [])
        when 'auto' then always + (others - [Risk::INDIRECT, Risk::MACHINE])
        when 'bypassPermissions' then always
        else always + others
        end.uniq
      end

      def unsaved?
        model = @model || Sketchup.active_model
        !model.nil? && model.modified?
      end

      # ---- công cụ có sẵn của Claude Code

      # Việc phải hỏi ở mọi cấp: [loại việc, các file], hoặc nil
      def hard_native(tool, input)
        return [Risk::OVERWRITE, []] if own_data?(tool, input) || settings_file?(tool, input)

        if SHELLS.include?(tool)
          command = input['command'].to_s
          return unless touches_files?(command)

          files = simple_delete(command)
          return if files && files.all? { |f| free_to_delete?(:delete, f) }

          [Risk::DELETE, files || []]
        elsif EDITORS.include?(tool)
          file = full_path(native_file(input))
          return if file.empty? || (plan? && file =~ %r{/\.claude/plans/[^/]+\.md\z})

          [Risk::OVERWRITE, [file]] if replaces?(tool, file) && !made?(file) && !free_to_write?(file)
        end
      end

      # Claude Code đã dừng lại để hỏi: cho luôn khi chính tin nhắn người dùng yêu cầu, còn lại hỏi
      def native(tool, input)
        if full?
          why = @full.native(tool, input)
          return Verdict.new(answer: why ? :refuse : :run, message: why)
        end
        file = native_file(input)
        return Verdict.new(answer: :refuse, message: OWN_FILES) if settings_file?(tool, input)
        return Verdict.new(answer: :refuse, message: OWN_FILES) if EDITORS.include?(tool) && own_data?(tool, input)
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan? && EDITORS.include?(tool)

        hard = hard_native(tool, input)
        return Verdict.new(answer: :refuse, message: PLAN_REFUSAL) if plan? && hard
        return Verdict.new(answer: :ask, kinds: [hard[0]], files: hard[1]) if hard
        return Verdict.new(answer: :run) if asked_by_user?(tool, input, file)

        Verdict.new(answer: :ask, kinds: [native_kind(tool)], files: file.empty? ? [] : [file])
      end

      OWN_FILES = 'Luật cứng: cài đặt, quy tắc, kinh nghiệm, kỹ năng, đoạn chat và bản sao lưu của khung chat, của phần nối 3ds Max, AutoCAD chỉ người dùng được đụng vào. Muốn nhớ điều gì thì dùng suggest_rule, suggest_experience.'

      # Sửa vào thư mục của khung chat, nơi giữ công tắc quyền và các quy tắc. Lệnh máy chỉ đoán theo chữ, vì script của kỹ năng cũng nằm trong đó
      def own_data?(tool, input)
        if SHELLS.include?(tool)
          command = input['command'].to_s
          own_roots.any? { |root| command =~ /#{Regexp.escape(File.basename(root))}/i } ? command =~ SHELL_TOUCH || command =~ REDIRECT : false
        elsif EDITORS.include?(tool)
          real = real_path(full_path(native_file(input)))
          own_roots.any? { |root| real.start_with?("#{root}/") } && !real.start_with?("#{real_path(Store.run_dir)}/")
        end
      end

      # Thư mục của khung chat, và của phần nối 3ds Max, AutoCAD: mức quyền bên đó cũng chỉ người dùng đổi
      def own_roots
        [*Store::FOLDERS, *Links::FOLDERS, Links::PROGRAM].map { |name| File.join(File.dirname(Store.root), name) }.map { |dir| real_path(dir) }
      end

      # Tệp cài đặt có khoá của các đường nối (outside.rb, links.rb, desk.rb), nên đọc cũng không được. Chạy thẳng phần nối AutoCAD, hay Ruby
      # của bong bóng chung, là đi vòng qua cổng này
      def settings_file?(tool, input)
        if SHELLS.include?(tool)
          command = input['command'].to_s
          return true if command.match?(/(?:#{Links::FOLDERS.join('|')}|Programs.{1,3}VGD_AI_Chat).*\.exe/im) || command.match?(/#{Links::KEYS}/i)

          return own_roots.any? { |root| command.match?(/#{Regexp.escape(File.basename(root))}.*(?:settings|cai_dat|dien_thoai)\.json/im) }
        end

        file = native_file(input)
        real = file.empty? ? '' : real_path(full_path(file))
        own_roots.any? { |root| %w[settings.json cai_dat.json dien_thoai.json].any? { |name| real == "#{root}/#{name}" } || "#{real}/".start_with?("#{root}/#{Links::KEYS}/") }
      end

      def native_file(input)
        (input['file_path'] || input['notebook_path'] || input['path']).to_s
      end

      # ---- luật cứng về file

      def free_to_delete?(action, file)
        return true if made?(file) && !@every_time
        return false if critical?(file)

        @consent.covers?(action, real_path(file), homes) && noted(action, file)
      end

      def free_to_write?(file)
        return !@every_time && (made?(file) || inside?(file) || %w[auto bypassPermissions].include?(@mode)) unless File.exist?(file)
        return true if made?(file) && !@every_time
        return false if critical?(file)

        model = model_path
        return noted(:overwrite, file) if !model.empty? && same?(model, file) && @consent.save_model?(File.basename(model))

        @consent.covers?(:overwrite, real_path(file), homes) && noted(:overwrite, file)
      end

      # Lưu model đang mở vào đúng file của nó, khi người dùng đã bật ô cho phép. Chỉ hỏi cho model.save, không cho cách ghi khác
      def saves_open?(file)
        @saving && !plan? && same?(file, model_path)
      end

      # File do chính bot tạo từ tin nhắn này thì được sửa và xoá tiếp
      def made(file)
        @made[real_path(file)] = true
      end

      def made?(file)
        @made.key?(real_path(file))
      end

      def inside?(file)
        [@folder, @near.to_s].any? { |dir| !dir.empty? && real_path(file).start_with?("#{real_path(dir)}/") }
      end

      # Ổ đĩa, Windows, Program Files, thư mục người dùng, và chính thư mục dự án: không câu nhắn nào thay được cho lần bấm đồng ý
      def critical?(file)
        path = real_path(file)
        return true if path =~ %r{\A(?:[a-z]:)?/?\z}

        system = %w[SystemRoot ProgramFiles ProgramFiles(x86) ProgramData].map { |n| ENV[n] }.compact.map { |d| real_path(d) }
        return true if system.any? { |d| path == d || path.start_with?("#{d}/") }

        home = ENV['USERPROFILE'].to_s
        kept = [@folder, home].reject(&:empty?).map { |d| real_path(d) }
        return true if kept.any? { |d| d == path || d.start_with?("#{path}/") }

        !home.empty? && File.dirname(path) == real_path(home) && File.directory?(file)
      end

      def same?(one, other)
        real_path(one) == real_path(other)
      end

      # Đường dẫn thật sau khi đi qua lối tắt; phần chưa có trên máy thì giữ nguyên.
      # Ruby 2.7 trên Windows trả đường dẫn thật dạng nhị phân, nên phải ghi lại là UTF-8 trước khi ghép và so
      def real_path(file)
        path = utf8(File.expand_path(utf8(file).tr('\\', '/')))
        parent = path
        parent = File.dirname(parent) until File.exist?(parent) || parent == File.dirname(parent)
        rest = path[parent.chomp('/').size..-1].to_s
        (utf8(File.realpath(parent)).chomp('/') + utf8(rest)).downcase
      rescue SystemCallError
        path.downcase
      end

      # Đường dẫn Claude Code đưa có thể tính từ thư mục dự án
      def full_path(file)
        return '' if file.empty?

        File.expand_path(utf8(file).tr('\\', '/'), @folder.empty? ? nil : @folder)
      end

      def touches_files?(command)
        return true if command =~ SHELL_TOUCH

        command.scan(REDIRECT).flatten.any? do |target|
          target = target.delete(%q("'))
          next if target =~ NOWHERE

          target =~ /[$%*?`(]/ || File.exist?(full_path(target)) && !made?(full_path(target))
        end
      end

      private

      # Toàn quyền: lệnh chưa rõ có đụng file không thì cất bản cũ của file đang mở và của file có tên trong tham số
      def full_megasu(files)
        why = (files + [model_path]).reject { |file| file.empty? || !File.file?(file) }.map { |file| @full.way(:write, file) }.compact
        why.empty? ? Verdict.new(answer: :run) : Verdict.new(answer: :refuse, message: why.uniq.join("\n"))
      end

      # Như level_kinds, cho mã việc trong vé. Loại nào không biết thì coi như lệnh chưa rõ
      def linked_kinds(app, ids, kinds)
        always = kinds & [Risk::LOWLEVEL, Risk::COMMAND]
        always |= [Risk::COMMAND] unless (ids - Risk::TICKET.keys - %w[de ve]).empty?
        always |= [Risk::CLOSE] if kinds.include?(Risk::MODEL) && unsaved?
        others = kinds - FILE_KINDS - always
        others -= [Risk::MODEL] if always.include?(Risk::CLOSE)
        case @mode
        when 'default' then always + others + (kinds & FILE_KINDS) + (kinds.empty? ? [Risk::LINKED[app]] : [])
        when 'auto' then always + (others - [Risk::INDIRECT, Risk::MACHINE])
        when 'bypassPermissions' then always
        else always + others
        end.uniq
      end

      # Loại câu hỏi cho các file bot khai sẽ ghi. Lưu, xuất model đã có loại riêng thì không nói thêm là ghi file
      def write_kinds(files, kinds)
        old, fresh = files.partition { |f| File.exist?(f) && !made?(f) }
        near, far = fresh.partition { |f| inside?(f) || made?(f) }
        [(Risk::OVERWRITE if old.any?), (Risk::OUTSIDE if far.any?), (Risk::WRITE if near.any? && !kinds.include?(Risk::SAVE))]
      end

      def model_path
        (@model || Sketchup.active_model)&.path.to_s
      end

      def utf8(text)
        text.to_s.dup.force_encoding('UTF-8').scrub
      end

      # Thư mục được hiểu khi người dùng chỉ ghi tên file: thư mục dự án và thư mục của model đang mở
      def homes
        model = model_path
        [@folder, @near.to_s, model.empty? ? '' : File.dirname(model.tr('\\', '/'))].reject(&:empty?).map { |d| real_path(d) }
      end

      def noted(action, file)
        key = [action, real_path(file)]
        unless (@noted ||= {})[key]
          @noted[key] = true
          @on_consent&.call(action, file)
        end
        true
      end

      def replaces?(tool, file)
        return false unless File.exist?(file)

        tool == 'Write' || DESIGN_FILES.include?(File.extname(file).downcase)
      end

      # Lệnh chỉ xoá vài file viết thẳng tên: trả về các đường dẫn; phức tạp hơn thì nil
      def simple_delete(command)
        rest = command[SHELL_DELETE_ONE, 1]
        return unless rest

        words = rest.scan(/"[^"]*"|'[^']*'|\S+/).map { |w| w.delete(%q("')) }
        flags, files = words.partition { |w| w =~ %r{\A(?:-|/[a-z]\z)}i }
        return if files.empty? || flags.any? { |f| f !~ %r{\A(?:-f|-force|-literalpath|-path|/q|/f)\z}i }

        files.map { |f| full_path(f) }
      end

      # Cấp Manual vẫn hỏi, trừ đúng lệnh xoá hoặc ghi đè mà tin nhắn người dùng đã nói rõ
      def asked_by_user?(tool, input, file)
        return !simple_delete(input['command'].to_s).nil? if SHELLS.include?(tool)

        path = full_path(file)
        tool == 'Write' && !path.empty? && File.exist?(path) && !made?(path)
      end

      def native_kind(tool)
        case tool
        when *SHELLS then Risk::RUN
        when *EDITORS then Risk::WRITE
        when 'Read', 'Glob', 'Grep' then 'đọc file ngoài thư mục dự án'
        when 'WebFetch', 'WebSearch' then Risk::NETWORK
        else "dùng công cụ #{tool}"
        end
      end
    end
  end
end
