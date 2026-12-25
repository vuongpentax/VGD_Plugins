# encoding: UTF-8

module VGD
  module ClaudeChat
    # Đọc tin nhắn chính người dùng vừa gõ, xem có nói rõ việc xoá, đổi tên, ghi đè đúng một file nào không.
    # Chỉ nhận câu ra lệnh trực tiếp có đủ tên file. Câu hỏi, câu có điều kiện, câu phủ định, tên file nói chung chung
    # đều coi như chưa cho phép, để khung chat hỏi lại. Chữ trong file, model, kết quả công cụ không bao giờ đi qua đây.
    class Consent
      WORD = '[\p{L}\p{N}_]'
      VERBS = {
        delete: %w[xoá xóa xoa delete remove del],
        rename: ['đổi tên', 'doi ten', 'rename', 'dời', 'chuyển', 'move'],
        overwrite: ['ghi đè', 'lưu đè', 'xuất đè', 'chép đè', 'ghi de', 'luu de', 'xuat de', 'overwrite'],
        save: %w[lưu luu save]
      }.freeze
      # Có một trong các chữ này thì cả câu không được tính là lời cho phép
      STOP = ['đừng', 'dung', 'không', 'khong', 'ko', 'k', 'kg', 'hông', 'hong', 'hổng', 'chớ', 'khỏi', 'khoan', 'cấm', 'chưa', 'trừ', 'ngoại trừ', 'giữ',
              'giữ lại', 'nếu', 'neu', 'có nên', 'hay là', "don't", 'dont', 'do not', 'not', 'never', 'except', 'unless', 'if'].freeze
      # Chữ được đứng trước động từ
      LEAD = %w[em bot claude gemini chatgpt hãy giúp nhờ giờ bây ok oke rồi thì cho anh chị mình tôi muốn cần please nhớ luôn đi xong tiếp vậy rứa dùm giùm].freeze
      # Chữ được đứng giữa động từ và tên file, hoặc sau động từ
      FILLER = %w[file tệp tập tin thư mục folder cái cả luôn giúp cho em anh chị mình dùm giùm với nhé nghe nha đi lên vào vô ra model bản vẽ cũ này ni đó nớ
                  lại tên là nữa the đè project skp dự án].freeze
      OTHER_FILE = %r{\S+\.[a-z0-9]{2,6}(?=[\s,]|\z)}.freeze

      def self.words(list)
        "(?<!#{WORD})(?:#{list.sort_by { |w| -w.size }.map { |w| Regexp.escape(w) }.join('|')})(?!#{WORD})"
      end

      STOP_PATTERN = /#{words(STOP)}/.freeze
      ANY_VERB = /#{words(VERBS.values.flatten)}/.freeze
      LEAD_ONLY = /\A(?:\s|#{words(LEAD)})*\z/.freeze
      FILLER_ONLY = /\A(?:\s|#{words(FILLER)})*\z/.freeze
      VERB_PATTERNS = VERBS.transform_values { |list| /#{words(list)}/ }.freeze

      def initialize(text)
        @sentences = sentences(text.to_s.unicode_normalize(:nfc).downcase.tr('\\', '/'))
      end

      # action: :delete, :rename, :overwrite. path: đường dẫn đầy đủ. homes: thư mục được hiểu khi tin nhắn chỉ ghi tên file
      def covers?(action, path, homes)
        path = plain(path)
        name = File.basename(path)
        return false unless name =~ /.\.[a-z0-9]{2,6}\z/ || File.directory?(path)

        homes = homes.map { |home| plain(home) }
        @sentences.any? { |parts| named_in?(parts, action, name, path, homes) }
      end

      # "lưu", "lưu file", "lưu lại đi": lưu model đang mở. Có tên file khác thì không tính ở đây
      def save_model?(name)
        name = plain(name)
        @sentences.any? do |parts|
          parts.any? { |part| after_verb(part, :save) { |rest| rest.sub(name, ' ') =~ FILLER_ONLY } }
        end
      end

      private

      def sentences(text)
        lines = text.lines.reject { |line| line =~ /\A\s*>/ }.join
        # Lời được trích trong ngoặc kép mà có động từ thì bỏ; ngoặc chỉ bọc tên file thì giữ tên
        lines = lines.gsub(/["“‘«`]([^"”’»`\n]*)["”’»`]/) do
          quoted = Regexp.last_match(1)
          quoted =~ ANY_VERB ? ' … ' : " #{quoted} "
        end
        lines.scan(/[^\n;!?]+?(?:[\n;!?]|\.(?=\s|\z)|\z)/)
             .reject { |s| s.end_with?('?') || s =~ STOP_PATTERN }
             .map { |s| s.sub(/[\n;!.]\z/, '').split(/,|(?<=\s)(?:rồi|sau đó|xong|và|với|and|then)(?=\s)/) }
      end

      def plain(text)
        text.dup.force_encoding('UTF-8').scrub.unicode_normalize(:nfc).downcase
      end

      def named_in?(parts, action, name, path, homes)
        carried = false
        parts.any? do |part|
          before, folder = before_name(part, name, path)
          found = before && same_file?(folder, name, path, homes) && (after_verb(before, action) { |rest| clear?(rest) } || (carried && clear?(before)))
          carried = after_verb(part, action) { |rest| clear?(rest) } || (carried && clear?(part))
          found
        end
      end

      # Phần đứng trước tên file, và phần thư mục viết liền trước tên
      def before_name(part, name, path)
        at = part.index(/(?<![\p{L}\p{N}_.\-])#{Regexp.escape(name)}(?![\p{L}\p{N}_\-]|\.\p{L})/)
        return unless at

        whole = path[0...-name.size]
        folder = part[0...at].end_with?(whole) ? whole : part[0...at][%r{\S*/\z}].to_s
        [part[0...(at - folder.size)], folder]
      end

      def same_file?(folder, name, path, homes)
        return folder + name == path if folder =~ %r{\A(?:[a-z]:)?/}

        homes.any? { |home| "#{home}/#{folder}#{name}" == path }
      end

      def after_verb(part, action)
        match = part.match(VERB_PATTERNS[action])
        !match.nil? && !(match.pre_match =~ LEAD_ONLY).nil? && !!yield(match.post_match)
      end

      def clear?(text)
        text.gsub(OTHER_FILE, ' ') =~ FILLER_ONLY ? true : false
      end
    end
  end
end
