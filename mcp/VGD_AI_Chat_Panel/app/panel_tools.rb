# encoding: UTF-8

module VGD
  module AiChat
    # Công cụ của khung chat trong 3ds Max, AutoCAD: phần không dính tới model SketchUp thì giữ nguyên, còn lại là của các phần mềm qua links.rb
    class PanelTools < Tools
      OWN = %w[user_image user_file read_more guide suggest_rule read_skill].freeze

      def tools
        @own ||= super.select { |tool| OWN.include?(tool['name']) || tool['name'] == 'approve' }
      end

      private

      # Công cụ SketchUp trùng tên với công cụ có sẵn của lớp cha, nên chỉ những tên trên mới được chạy ở đây
      def use_tool(name, args, &done)
        return super if OWN.include?(name) || name == 'approve'

        done.call(text("Không có công cụ #{name}.", true))
      end

      def run_tool(name, args, &done)
        link, tool = @links&.find(name)
        link ? linked(link, tool, args) { |result| done.call(link.id == 'su' ? renamed(result) : result) } : use_tool(name, args, &done)
      end

      # SketchUp nhắc gọi read_more, windows; ở đây hai công cụ đó mang tên khác
      def renamed(result)
        parts = result['content'].to_a.map do |part|
          next part unless part['type'] == 'text'

          part.merge('text' => part['text'].to_s.gsub(/\bgọi (read_more|windows)\b/i) { "gọi #{Home::SketchUp::RENAMED[Regexp.last_match(1).downcase]}" })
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
