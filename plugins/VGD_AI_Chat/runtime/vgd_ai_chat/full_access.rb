# encoding: UTF-8

module VGD
  module AiChat
    # Cấp Toàn quyền: không có câu hỏi nào. Gate trả lời "chạy" hoặc "từ chối", không bao giờ "hỏi", để bot làm được tới xong khi không có ai ở máy.
    # Thay cho câu hỏi: file có sẵn thì cất bản cũ (stash.rb) rồi mới cho đè, xoá, đổi tên. Cất không được thì bỏ qua đúng việc đó.
    # Không biết chắc lệnh đụng file nào thì từ chối kèm cách viết lại. Chỗ của Windows, của chính khung chat thì từ chối luôn.
    class FullAccess
      MODE = 'toanQuyen'.freeze

      GO_ON = 'Bỏ qua đúng việc này, làm tiếp phần còn lại, và ghi vào câu trả lời cuối.'.freeze
      VAGUE = 'Chưa làm: đang ở Toàn quyền, không có ai bấm cho phép, mà khung chat không biết chắc lệnh này đụng file nào để cất bản cũ. '.freeze
      SHELL_WAY = 'Viết lại: mỗi lệnh chỉ xoá, chép hoặc dời, ghi đường dẫn đầy đủ từ ổ đĩa, không dùng biến hay ngoặc. Sửa nội dung file thì dùng Write, Edit. Trong SketchUp thì dùng File, FileUtils trong run_ruby. Đừng dừng lại hỏi.'.freeze
      LINKED_WAY = 'Viết lại: ghi thẳng đường dẫn đầy đủ của từng file trong lệnh (không ghép từ biến, vòng lặp thì viết ra từng dòng), và khai đúng các đường dẫn đó trong ghi_de hoặc xoa. Đừng dừng lại hỏi.'.freeze
      SAVE_FIRST = 'Chưa làm: file đang mở có thay đổi chưa lưu, đóng hay mở file khác là mất. Lưu trước (chưa có tên thì lưu ra file mới trong thư mục dự án) rồi gọi lại. Đang ở Toàn quyền nên đừng dừng lại hỏi.'.freeze
      NO_BOX = 'Đang ở Toàn quyền, không có ai bấm, nên lệnh không được mở hộp thoại chờ người dùng. Tự chọn cách hợp lý nhất rồi làm tiếp.'.freeze
      DANGER = /\bformat(?:\.com)?\s+[a-z]:|\b(?:diskpart|bcdedit|vssadmin|wbadmin|takeown|icacls|cacls|schtasks|shutdown|logoff|taskkill)\b|\bcipher(?:\.exe)?\s+\/w|\breg(?:\.exe)?\s+(?:delete|add|import|restore)\b|
                \bnet(?:\.exe)?\s+(?:user|localgroup)\b|\bsc(?:\.exe)?\s+(?:delete|config|stop|create)\b|\b(?:Stop|Restart)-Computer\b|\bStop-(?:Process|Service)\b|\bSet-ExecutionPolicy\b|
                \b(?:Clear-Disk|Format-Volume|Remove-Partition|Initialize-Disk)\b/xi.freeze
      DANGER_WORDS = 'Toàn quyền không gồm lệnh tắt máy, tắt chương trình khác, sửa ổ đĩa, registry, tài khoản hay quyền của Windows. '.freeze
      # Tên thư mục cài và dữ liệu của khung chat, của các phần nối
      OWN = /\A(?:vgd_ai_chat|vgd_claude_chat|vgd_3dsmax_mcp|vgd_autocad_mcp)/.freeze
      OWN_TEXT = /VGD_(?:AI_Chat|Claude_Chat|3dsMax_MCP|AutoCAD_MCP)|noi_khung/i.freeze
      # Khoá đăng nhập, cài đặt của chính các bot, và chỗ tự chạy cùng Windows
      PRIVATE = %w[.ssh .claude .claude.json .codex .gemini .aws .gnupg].freeze

      DELETES = %w[rm del erase unlink ri remove-item rmdir rd].freeze
      COPIES = %w[cp copy cpi copy-item].freeze
      MOVES = %w[mv move mi move-item ren rename rni rename-item].freeze
      FLAGS = %r{\A(?:-[rRfFvapu]+|--(?:recursive|force|verbose)|-(?:force|recurse|verbose|path|literalpath|destination|newname)|/[qsyf])\z}i.freeze
      QUIET_PIECE = /\A\s*(?:echo|printf|Write-Output|Write-Host|git\s+(?:add|commit|status|log|diff|show|fetch|push|branch))\b/i.freeze

      attr_reader :turn

      def initialize(gate, turn)
        @gate = gate
        @turn = turn || SecureRandom.hex(6)
        @kept = {}
      end

      # ---- một file. Trả nil khi được làm (bản cũ đã cất), hoặc lý do bỏ qua, viết cho bot
      # tree: việc này xoá hay dời cả thư mục một lần. fresh: file chưa có thì ghi nhận là bot sắp tạo ra nó
      def way(action, file, tree: false, fresh: true)
        real = @gate.real_path(file)
        why = off_limits(real, file)
        return skip(file, why) if why
        return fresh && @gate.made(file) && nil unless File.exist?(file)
        return if @kept[real] || @gate.made?(file)

        if File.directory?(file)
          return skip(file, 'đích là một thư mục đang có, không biết sẽ đè file nào trong đó') if action == :write
          # Dir.rmdir chỉ xoá được thư mục trống; xoá cả cây bằng Ruby thì từng file bên trong đi qua đây
          return action == :rename && Stash.note(@turn, 'doi', file) && nil unless tree && action == :delete
        end
        Stash.keep(file, @turn, action)
        @kept[real] = true
        nil
      rescue Stash::NoRoom, SystemCallError, IOError => e
        skip(file, "không cất được bản cũ: #{e.message.lines.first.to_s.strip}")
      end

      # ---- lệnh Ruby trong SketchUp. Từng file thì Guard hỏi way lúc chạy

      def ruby(code, deletes, writes)
        low = Risk.kinds(code).include?(Risk::LOWLEVEL)
        return refuse(Gate::OWN_FILES) if low && code =~ OWN_TEXT

        Stash.note(@turn, 'mu', 'run_ruby') if low
        Gate::Verdict.new(answer: :run, deletes: deletes, writes: writes)
      end

      # ---- công cụ có sẵn của Claude Code. nil là được làm

      def native(tool, input)
        return Gate::OWN_FILES if @gate.settings_file?(tool, input) || @gate.own_data?(tool, input)
        return shell(input['command'].to_s) if Gate::SHELLS.include?(tool)
        return unless Gate::EDITORS.include?(tool)

        file = @gate.full_path(@gate.native_file(input))
        file.empty? ? nil : way(:write, file)
      end

      # ---- vé của 3ds Max, AutoCAD, app Craft, Office, phần mềm thiết kế
      # mo: có đường dẫn ghép hoặc nằm trong biến. nhac: mọi đường dẫn viết trong lệnh

      def linked(ticket, kinds)
        return refuse(SAVE_FIRST) if kinds.include?(Risk::MODEL) && ticket['chua_luu'] == true

        deletes, writes, others = ticket.values_at('xoa', 'ghi_de', 'nhac').map { |list| list.to_a.map(&:to_s) }
        clear = ticket['ro'] == true
        others = clear ? [] : others - deletes - writes
        touches = (kinds & Gate::FILE_KINDS).any? || (deletes + writes).any?
        vague = touches && !clear && (ticket.fetch('mo', true) == true || others.any? { |file| !whole?(file) })
        return refuse(VAGUE + LINKED_WAY) if vague || (deletes + writes).any? { |file| !whole?(file) }

        blocked = (deletes.map { |file| way(:delete, file, tree: true, fresh: false) } + (writes + others).map { |file| File.directory?(file) && others.include?(file) ? nil : way(:write, file, fresh: false) }).compact
        return refuse(blocked.uniq.join("\n")) if blocked.any?

        Stash.note(@turn, 'mu', ticket['tep'].to_s) if (kinds & [Risk::LOWLEVEL, Risk::RUN, Risk::COMMAND]).any?
        Gate::Verdict.new(answer: :run, deletes: deletes, writes: writes)
      end

      # ---- lệnh của máy

      def shell(command)
        return "#{DANGER_WORDS}#{GO_ON}" if command =~ DANGER
        return Gate::OWN_FILES if command =~ OWN_TEXT && command =~ Gate::SHELL_TOUCH
        return unless @gate.touches_files?(command)

        found = targets(command)
        return VAGUE + SHELL_WAY unless found

        found.map { |action, file| way(action, file, tree: true) }.compact.uniq.join("\n").then { |why| why.empty? ? nil : why }
      end

      private

      def refuse(words)
        Gate::Verdict.new(answer: :refuse, message: words)
      end

      def skip(file, why)
        Stash.note(@turn, 'bo_qua', file.to_s, why)
        "Không đụng tới \"#{file}\": #{why}. #{GO_ON}"
      end

      def whole?(file)
        file =~ %r{\A(?:[a-z]:[\\/]|[\\/])}i ? true : false
      end

      def off_limits(real, file)
        run_dir = (@run_dir ||= @gate.real_path(Store.run_dir))
        return if real.start_with?("#{run_dir}/")
        return 'chỗ của chính khung chat' if (@roots ||= @gate.own_roots).any? { |dir| real == dir || dir.start_with?("#{real}/") || real.start_with?("#{dir}/") } || own_program?(real)
        return 'chỗ của Windows, của chương trình đã cài, hoặc thư mục gốc' if @gate.critical?(file) || %w[APPDATA LOCALAPPDATA].any? { |name| !ENV[name].to_s.empty? && @gate.real_path(ENV[name]) == real }

        'chỗ giữ khoá đăng nhập, cài đặt bot, hoặc chương trình tự chạy cùng máy' if secret?(real)
      end

      # Mã của khung chat và các phần nối nằm trong Plugins của SketchUp, ApplicationPlugins của Autodesk
      def own_program?(real)
        %w[APPDATA LOCALAPPDATA ProgramData].any? do |name|
          dir = ENV[name].to_s
          next if dir.empty?

          dir = @gate.real_path(dir)
          real.start_with?("#{dir}/") && real[dir.size..-1].split('/').any? { |part| part =~ OWN }
        end
      end

      def secret?(real)
        home = ENV['USERPROFILE'].to_s
        return true if !home.empty? && PRIVATE.any? { |name| place = "#{@gate.real_path(home)}/#{name}"; real == place || real.start_with?("#{place}/") }

        real.include?('/start menu/') || real.end_with?('/start menu')
      end

      # [[việc, đường dẫn]] của mọi file lệnh sẽ xoá, dời, đè; nil khi có chỗ không chắc
      def targets(command)
        found = []
        base = nil
        pieces(command).each do |piece|
          piece, written = redirects(piece)
          return nil unless piece

          written.each { |word| (file = place(word, base)) ? found << [:write, file] : (return nil) }
          words = words_of(piece)
          return nil unless words
          next if words.empty? || piece =~ QUIET_PIECE

          if %w[cd pushd chdir set-location].include?(words[0].downcase)
            base = place(words.reject { |word| word =~ %r{\A/d\z}i }[1].to_s, base)
            return nil unless base
          elsif piece =~ Gate::SHELL_TOUCH
            one = simple(words, base)
            return nil unless one

            found.concat(one)
          end
        end
        found
      end

      # Cắt theo ; && || | & và xuống dòng, trừ trong ngoặc kép
      def pieces(command)
        command.gsub(/\s-Confirm:\$false\b/i, '').scan(/(?:"[^"]*"|'[^']*'|\d?>&\d|&>|[^;|&\n"'])+/)
      end

      def redirects(piece)
        written = []
        rest = piece.gsub(/(?:\d|&)?>{1,2}\s*(&\d|"[^"]+"|'[^']+'|[^\s;|&<>]+)/) do
          target = Regexp.last_match(1)
          written << target unless target.delete(%q("')) =~ Gate::NOWHERE
          ' '
        end
        [rest, written]
      end

      def words_of(piece)
        words = piece.scan(/(?:"[^"]*"|'[^']*'|[^\s"'])+/)
        # Có biến, có lệnh lồng thì không biết trước nó thành gì; chữ trong ngoặc đơn thì để nguyên
        return if piece =~ Gate::SHELL_TOUCH && words.any? { |word| word.gsub(/'[^']*'/, '') =~ /[$`%{}]|\A[(@]|\)\z/ && piece !~ QUIET_PIECE }

        words.map { |word| word.delete(%q("')) }
      end

      def simple(words, base)
        verb = words[0].downcase
        flags, names = words.drop(1).partition { |word| word.start_with?('-') || word =~ %r{\A/[a-z]\z}i }
        return if flags.any? { |flag| flag !~ FLAGS }
        return names.any? ? every(names, base)&.map { |file| [:delete, file] } : nil if DELETES.include?(verb)
        return unless (COPIES + MOVES).include?(verb) && names.size >= 2

        last = names.pop
        from = every(names, base)
        return unless from

        # ren, Rename-Item: tên mới nằm cạnh file cũ
        to = last !~ %r{[/\\]} && verb =~ /\Are?n|\Arni/ && from.size == 1 ? File.join(File.dirname(from[0]), last) : place(last, base)
        return unless to

        from.flat_map { |file| landing(file, to) }.map { |file| [:write, file] } + (MOVES.include?(verb) ? from.map { |file| [:rename, file] } : [])
      end

      # Chép file này tới đó thì đè lên những file nào
      def landing(from, to)
        to = File.join(to, File.basename(from)) if File.directory?(to)
        return [to] unless File.directory?(from)

        Dir.glob('**/*', File::FNM_DOTMATCH, base: from).map { |name| File.join(to, name) }.select { |file| File.file?(file) }
      end

      def every(names, base)
        found = names.map do |name|
          file = place(name, base, true)
          return nil unless file

          file =~ /[*?]/ ? Dir.glob(file, File::FNM_DOTMATCH | File::FNM_CASEFOLD).reject { |one| %w[. ..].include?(File.basename(one)) } : [file]
        end
        found.flatten
      end

      # Đường dẫn đầy đủ, nil khi không chắc. Lệnh trước có thể đã đổi thư mục, nên đường dẫn tương đối chỉ nhận sau cd trong chính lệnh này
      def place(word, base, pattern = false)
        name = word.delete(%q("')).tr('\\', '/')
        name = name.sub(%r{\A/([a-z])/}i) { "#{Regexp.last_match(1)}:/" } if File::ALT_SEPARATOR
        return if name.empty? || name =~ /[$`%{}~]/ || (!pattern && name =~ /[*?]/)

        name = File.join(base, name) unless whole?(name) || base.nil?
        return unless whole?(name)

        name = File.expand_path(name)
        name =~ /[,\[\]]/ && !File.exist?(name) ? nil : name
      end
    end
  end
end
