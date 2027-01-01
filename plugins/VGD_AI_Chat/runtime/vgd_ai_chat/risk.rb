# encoding: UTF-8
begin
  require 'ripper'
rescue LoadError
  nil
end

module VGD
  module AiChat
    # Nhận ra lệnh Ruby đụng tới file, chương trình khác, mạng, cài đặt hoặc mở/đóng model; và lệnh nào chỉ đọc.
    # Cấp độ quyền (gate.rb) quyết định loại nào phải hỏi. Xoá và ghi đè file còn được guard.rb chặn lúc chạy.
    # Chỉ xét phần code: chữ trong ngoặc kép và chú thích được bỏ qua, nên tên tag hay ghi chú không bị hỏi nhầm.
    # Bộ lọc này đỡ được lỗi vô ý, không phải hàng rào chống được mọi cách viết.
    module Risk
      DELETE = 'xoá, đổi tên hoặc chép file'
      OVERWRITE = 'lưu đè lên file đang có'
      OUTSIDE = 'ghi file ngoài thư mục dự án'
      WRITE = 'ghi file'
      SAVE = 'lưu hoặc xuất file'
      DRAW = 'vẽ hoặc sửa model'
      RUN = 'chạy chương trình trên máy'
      LOWLEVEL = 'gọi thẳng vào Windows'
      NETWORK = 'dùng mạng'
      MODEL = 'mở, đóng model hoặc hoàn tác'
      CLOSE = 'mở hoặc đóng model khi chưa lưu'
      SETTINGS = 'đổi cài đặt SketchUp'
      LOAD = 'nạp code từ file khác'
      INDIRECT = 'chạy code ghép từ chữ'
      MACHINE = 'xem thông tin máy'
      PLUGIN = 'chạy lệnh của plugin khác, có thể đụng tới file hoặc cài đặt'
      COMMENT = 'làm theo comment của người khác'
      RULE = 'lưu quy tắc dùng cho mọi model'
      # Chỉ hỏi ở cấp Manual khi bên đó đang cho tự sửa; xoá, lưu, ghi file thì bên đó tự hỏi
      LINKED = { 'max' => 'sửa trong 3ds Max', 'cad' => 'sửa trong AutoCAD', 'su' => 'sửa trong SketchUp', 'grid' => 'sửa bảng tính trong GridCraft', 'pdf' => 'sửa PDF trong PdfCraft', 'cadcraft' => 'sửa bản vẽ trong CADCraft', 'deckcraft' => 'sửa trình chiếu trong DeckCraft',
                 'filmcraft' => 'dựng phim trong FilmCraft', 'lightcraft' => 'chỉnh ảnh trong LightCraft', 'photocraft' => 'sửa ảnh trong PhotoCraft', 'soundcraft' => 'sửa âm thanh trong SoundCraft',
                 'vectorcraft' => 'vẽ trong VectorCraft', 'wordcraft' => 'sửa văn bản trong WordCraft',
                 'excel' => 'sửa file Excel đang mở', 'word' => 'sửa file Word đang mở', 'ppt' => 'sửa file PowerPoint đang mở',
                 'corel' => 'sửa file CorelDRAW đang mở', 'illus' => 'sửa file Illustrator đang mở', 'ps' => 'sửa file Photoshop đang mở', 'arch' => 'sửa dự án Archicad đang mở' }.freeze
      APP_SETTINGS = 'đổi cài đặt phần mềm'
      COMMAND = 'chạy lệnh chưa rõ có đụng tới file không'
      HEAVY = 'chạy việc nặng, phần mềm có thể đứng nhiều phút'
      # Mã loại việc mà phần nối 3ds Max, AutoCAD ghi trong vé xin phép (gate.rb, linked)
      TICKET = { 'xoa' => DELETE, 'ghi' => WRITE, 'luu' => SAVE, 'chay' => RUN, 'thap' => LOWLEVEL, 'canh' => MODEL, 'nap' => LOAD, 'ngam' => INDIRECT,
                 'cai' => APP_SETTINGS, 'may' => MACHINE, 'lenh' => COMMAND, 'nang' => HEAVY }.freeze

      # Loại nào được nút "Cho phép hết lượt này". Xoá, lưu đè và chạy chương trình thì lần nào cũng hỏi
      REPEATABLE = [DRAW, SAVE, WRITE, *LINKED.values].freeze
      # Những việc Ctrl+Z trong SketchUp không lấy lại được
      PERMANENT = [DELETE, OVERWRITE, OUTSIDE, WRITE, SAVE, CLOSE, PLUGIN, APP_SETTINGS, COMMAND].freeze

      DOT = /\s*(?:&?\.|::)\s*/.freeze
      # File.open chỉ để đọc: không có chế độ, hoặc chế độ là r
      SAFE_OPEN = /\bFile#{DOT}(?:open|new)\s*\(\s*[^,()]*(?:\([^()]*\)[^,()]*)*(?:,\s*["']r[bt]?(?::[\w:-]*)?["'])?(?:,\s*encoding:\s*["'][^"']*["'])?\s*\)/.freeze
      MODE = /\A[rwa][bt]?\+?[bt]?(?::[\w:-]+)*\z/.freeze

      RULES = [
        [DELETE, /\bFile#{DOT}(?:delete|unlink|rename|truncate|symlink|link)\b|\bFileUtils\b|\bDir#{DOT}(?:rmdir|delete|unlink)\b|\bPathname\b/],
        [WRITE, /\bFile#{DOT}(?:write|binwrite|open|new)\b|\bIO#{DOT}\w+|\bCSV#{DOT}open\b|\bPStore\b|\bYAML::Store\b|
                 (?<![\w.:])open\s*[("'\w]|#{DOT}(?:write|syswrite|write_nonblock)\b/x],
        [SAVE, /#{DOT}(?:save|save_as|save_copy|save_thumbnail|export\w*|write_image|write_thumbnail|write_all)\b/],
        [RUN, /`|%x\W|\b(?:system|exec|spawn|fork|popen\w*)\b|\bOpen3\b|\bUI#{DOT}openURL\b/],
        [LOWLEVEL, /\b(?:WIN32OLE|Fiddle|Win32API|DL)\b/],
        [NETWORK, /\bNet::HTTP\b|\bopen-uri\b|\bURI#{DOT}open\b|\b\w*Socket\b|\bTCPServer\b|\bHttp::Request\b/],
        [MODEL, /\bSketchup#{DOT}(?:open_file|file_new|quit|undo|send_action)\b|\bactive_model#{DOT}close\b/],
        [SETTINGS, /\b(?:write_default|register_ext\w+|install_from_archive|uncheck)\b/],
        [LOAD, /(?<![\w.:])(?:load|require_relative)\b|\b(?:Kernel|Sketchup)#{DOT}(?:load|require)\b|
                \brequire\b(?!\s*\(?\s*["'][\w-]+(?:\/[\w-]+)*["'])/x],
        [INDIRECT, /\b(?:eval|instance_eval|class_eval|module_eval|send|__send__|public_send|const_get)\b|#{DOT}(?:method|public_method|instance_method)\b|\b(?:Thread|ObjectSpace|at_exit)\b/],
        [MACHINE, /\bENV\b/]
      ].freeze

      CLOSES = /\bSketchup#{DOT}(?:open_file|file_new|quit)\b|\bactive_model#{DOT}close\b/.freeze
      # Gán thuộc tính (g.name = 'x') hoặc gán vào bảng cài đặt của model
      SETS_VALUE = /\.\s*[a-z_]\w*\s*(?:[-+*\/|&]|\|\||&&|<<)?=(?![=~>])|\b(?:rendering_options|shadow_info|options|attribute_dictionar\w+)\b.*\]\s*=(?![=~>])/m.freeze
      CHANGES = /\b(?:def|undef|alias|start_operation|define_method)\b|\battribute_dictionar\w+#{DOT}delete\b|\.\s*[a-z_]\w*\s*,[^\n;()]*[^=!<>]=(?![=~>])/.freeze
      # Chạy một khối lệnh cất sẵn: khoi.(), khoi[], each(&khoi). Không biết bên trong làm gì
      CALLS_BLOCK = /\.\s*\(|[\w\])]\[\s*\]|[(,]\s*&\s*[^:\s&]/.freeze
      READ_SHAPE = /\A(?:\w+\?|to_\w+|get_\w+|count_\w+|number_of_\w+|intersect_(?:line|plane)_\w+|project_to_\w+|closest_points|each_\w+)\z/.freeze
      READS = %w[active_model active_view active_entities active_layer active_path edit_transform entities definitions selection layers layer pages selected_page
                 materials current_material material back_material styles selected_style path title name full_name description guid persistent_id entityID typename version
                 version_number class bounds local_bounds width height depth corner diagonal center definition instances instance group transformation transform origin
                 xaxis yaxis zaxis inverse normal area volume perimeter vertices edges faces loops outer_loop edge_uses edge face position start end other_vertex
                 line plane classify_point length color alpha red green blue texture filename image_width image_height attribute_dictionaries attribute_dictionary
                 options rendering_options shadow_info camera eye target up direction fov perspective find_entity_by_id find_entity_by_persistent_id grep grep_v
                 parent distance distance_to_plane distance_to_line vector_to angle_between dot cross offset x y z axes identity translation rotation scaling
                 new vpwidth vpheight visible_layers folder folders use_hidden_layers manifold text point points leader_type vector radius start_angle end_angle curve
                 linear_combination fit_plane_to_points mm cm m inch feet radians degrees sqrt sin cos tan atan atan2 hypot os_language platform
                 now strftime active_section_plane glued_to behavior model image raytest units_options snap_transform pt line_weight].freeze
      # Hàm có sẵn của Ruby trên mảng, bảng, chữ, số. Bỏ những tên trùng với hàm sửa model của SketchUp
      PLAIN_RUBY = ([Array, Hash, String, Integer, Float, Range, Symbol, NilClass, Time, Struct, Enumerator].flat_map(&:public_instance_methods).map(&:to_s) -
                    %w[reverse! transform! erase! send __send__ public_send instance_eval instance_exec method public_method instance_variable_set
                       define_singleton_method singleton_method extend display add insert move! load write]).uniq.freeze

      # Các loại việc cần hỏi có trong đoạn code; rỗng là không có gì ngoài vẽ và đọc
      def self.kinds(code)
        view = code_only(code).gsub(SAFE_OPEN, '_')
        kinds = RULES.select { |_, pattern| view =~ pattern }.map(&:first)
        PluginCommands.asks?(without_comments(code)) ? kinds << PLUGIN : kinds
      end

      def self.closes_model?(code)
        !(code_only(code) =~ CLOSES).nil?
      end

      def self.saves_open_model?(code)
        !(code_only(code) =~ /\bactive_model#{DOT}save\b(?!\s*\(\s*[^)\s]|[ \t]+[^;\s#])/).nil?
      end

      def self.draws?(code)
        !(code_only(code) =~ /\b(?:entities|active_entities|start_operation|layers|materials|pages|selection|definitions)\b/).nil?
      end

      # Việc với file và cách ghép đường dẫn: bỏ đi rồi mà phần còn lại chỉ đọc thì lệnh chỉ đụng file. Tạo thư mục, đổi quyền file thì không tính
      FILE_CALLS = /\b(?:File#{DOT}(?:delete|unlink|rename|truncate|write|binwrite|open|new|join|basename|dirname|extname|expand_path)|Dir#{DOT}(?:delete|rmdir|unlink)|IO#{DOT}(?:write|binwrite)|
                         FileUtils#{DOT}(?:rm\w*|remove\w*|mv|move|cp|copy|copy_file|cp_r))\b|#{DOT}(?:save|save_as|save_copy|save_thumbnail|export|write_image|write_thumbnail|write|puts|print)\b/x.freeze

      # Việc duy nhất với file là gọi save không kèm đường dẫn, trên biến nào cũng được. Lúc chạy Guard soi lại đúng là model đang mở
      def self.only_saves?(code)
        view = code_only(code)
        calls = view.scan(FILE_CALLS)
        calls.any? && calls.all? { |call| call.end_with?('save') } && view !~ /\bsave\b(?:\s*\(\s*[^)\s]|[ \t]+[^;\s#])/
      end

      def self.only_files?(code)
        !draws?(code) && reads_only?(code_only(code).gsub(FILE_CALLS, ' '))
      end

      # Có sửa model mà không tự mở thao tác nào. Đổi nhóm đang mở thì không được bọc: SketchUp cấm sửa trong cùng thao tác đó
      def self.needs_wrapping?(code)
        draws?(code) && !reads_only?(code) && code_only(code) !~ /\b(?:start_operation|active_path|close_active)\b/
      end

      # Chỉ đọc số liệu: mọi hàm gọi trên một đối tượng đều nằm trong danh sách biết chắc là không sửa model.
      # Hàm lạ thì coi như có sửa, thà hỏi thừa.
      def self.reads_only?(code)
        view = code_only(code)
        return false if view =~ SETS_VALUE || view =~ CHANGES || view =~ CALLS_BLOCK

        view.scan(/(?:#{DOT}|&\s*:)([a-z_]\w*[!?]?)/).flatten.all? { |name| name =~ READ_SHAPE || READS.include?(name) || PLAIN_RUBY.include?(name) }
      end

      # Tên file viết thẳng trong code, để câu hỏi nói rõ đụng tới file nào
      def self.files(code)
        strings = tokens(code).to_a.select { |t| t[1] == :on_tstring_content }.map { |t| t[2] }
        strings.select { |s| s =~ /[^\s.]\.[a-z0-9]{2,6}\z/i && s.size < 260 }.uniq.first(8)
      end

      # nil khi không tách được code: lúc đó xét cả bài, thà hỏi thừa
      def self.tokens(code)
        list = Ripper.lex(code) if defined?(Ripper)
        list if list && list.map { |t| t[2] }.join == code
      end

      def self.without_comments(code)
        list = tokens(code)
        list ? list.map { |_, type, text| %i[on_comment on_embdoc_beg on_embdoc on_embdoc_end].include?(type) ? "\n" : text }.join : code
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

      private_class_method :tokens, :without_comments, :code_only, :visible
    end
  end
end
