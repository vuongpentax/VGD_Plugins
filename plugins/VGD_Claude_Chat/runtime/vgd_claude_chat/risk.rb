# encoding: UTF-8
begin
  require 'ripper'
rescue LoadError
  nil
end

module VGD
  module ClaudeChat
    # Nhận ra lệnh Ruby đụng tới file, chương trình khác, mạng, cài đặt hoặc mở/đóng model, để hỏi người dùng trước.
    # Chỉ xét phần code: chữ trong ngoặc kép và chú thích được bỏ qua, nên tên tag hay ghi chú không bị hỏi nhầm.
    # Bộ lọc này đỡ được lỗi vô ý, không phải hàng rào chống được mọi cách viết.
    module Risk
      DELETE = 'xoá, đổi tên hoặc chép file'
      WRITE = 'ghi file'
      SAVE = 'lưu hoặc xuất file'
      RUN = 'chạy chương trình trên máy'
      NETWORK = 'dùng mạng'
      MODEL = 'mở, đóng model hoặc hoàn tác'
      SETTINGS = 'đổi cài đặt SketchUp'
      LOAD = 'nạp code từ file khác'
      INDIRECT = 'chạy code ghép từ chữ'
      MACHINE = 'xem thông tin máy'

      # Loại nào được nút "Cho phép hết lượt này". Xoá file và chạy chương trình thì lần nào cũng hỏi
      REPEATABLE = [SAVE, WRITE].freeze
      # Những việc Ctrl+Z trong SketchUp không lấy lại được
      PERMANENT = [DELETE, WRITE, SAVE].freeze

      DOT = /\s*(?:&?\.|::)\s*/.freeze
      # File.open chỉ để đọc: không có chế độ, hoặc chế độ là r
      SAFE_OPEN = /\bFile#{DOT}(?:open|new)\s*\(\s*[^,()]*(?:\([^()]*\)[^,()]*)*(?:,\s*["']r[bt]?(?::[\w:-]*)?["'])?(?:,\s*encoding:\s*["'][^"']*["'])?\s*\)/.freeze
      MODE = /\A[rwa][bt]?\+?[bt]?(?::[\w:-]+)*\z/.freeze

      RULES = [
        [DELETE, /\bFile#{DOT}(?:delete|unlink|rename|truncate|symlink|link)\b|\bFileUtils\b|\bDir#{DOT}(?:rmdir|delete|unlink)\b|\bPathname\b/],
        [WRITE, /\bFile#{DOT}(?:write|binwrite|open|new)\b|\bIO#{DOT}\w+|\bCSV#{DOT}open\b|\bPStore\b|\bYAML::Store\b|
                 (?<![\w.:])open\s*[("'\w]|#{DOT}(?:write|syswrite|write_nonblock)\b/x],
        [SAVE, /#{DOT}(?:save|save_as|save_copy|save_thumbnail|export\w*|write_image|write_thumbnail|write_all)\b/],
        [RUN, /`|%x\W|\b(?:system|exec|spawn|fork|popen\w*)\b|\b(?:Open3|WIN32OLE|Fiddle|Win32API)\b|\bUI#{DOT}openURL\b/],
        [NETWORK, /\bNet::HTTP\b|\bopen-uri\b|\bURI#{DOT}open\b|\b\w*Socket\b|\bTCPServer\b|\bHttp::Request\b/],
        [MODEL, /\bSketchup#{DOT}(?:open_file|file_new|quit|undo|send_action)\b|\bactive_model#{DOT}close\b/],
        [SETTINGS, /\b(?:write_default|register_ext\w+|install_from_archive|uncheck)\b/],
        [LOAD, /(?<![\w.:])(?:load|require_relative)\b|\b(?:Kernel|Sketchup)#{DOT}(?:load|require)\b|
                \brequire\b(?!\s*\(?\s*["'][\w-]+(?:\/[\w-]+)*["'])/x],
        [INDIRECT, /\b(?:eval|instance_eval|class_eval|module_eval|send|__send__|public_send|const_get)\b|#{DOT}(?:method|public_method|instance_method)\b/],
        [MACHINE, /\bENV\b/]
      ].freeze

      # Các loại việc cần hỏi có trong đoạn code; rỗng là chạy luôn
      def self.kinds(code)
        view = code_only(code).gsub(SAFE_OPEN, '_')
        RULES.select { |_, pattern| view =~ pattern }.map(&:first)
      end

      # Tên file viết thẳng trong code, để câu hỏi nói rõ đụng tới file nào
      def self.files(code)
        strings = tokens(code).to_a.select { |t| t[1] == :on_tstring_content }.map { |t| t[2] }
        strings.select { |s| s =~ /[^\s.]\.[a-z0-9]{2,6}\z/i && s.size < 260 }.uniq.first(3)
      end

      # nil khi không tách được code: lúc đó xét cả bài, thà hỏi thừa
      def self.tokens(code)
        list = Ripper.lex(code) if defined?(Ripper)
        list if list && list.map { |t| t[2] }.join == code
      end

      def self.code_only(code)
        list = tokens(code)
        return code unless list

        previous = nil
        list.map do |_, type, text|
          shown = visible(type, text, previous)
          previous = text if %i[on_ident on_const on_kw].include?(type)
          shown
        end.join
      end

      def self.visible(type, text, previous)
        case type
        when :on_comment, :on_embdoc_beg, :on_embdoc, :on_embdoc_end then "\n"
        when :on_tstring_content then text =~ MODE || previous == 'require' ? text : '_'
        when :on_CHAR then '_'
        else text
        end
      end

      private_class_method :tokens, :code_only, :visible
    end
  end
end
