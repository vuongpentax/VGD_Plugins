# encoding: UTF-8

module VGD
  module AiChat
    module PhoneLink
      # Chữ gửi qua điện thoại. Câu trả lời của bot viết bằng Markdown, Telegram chỉ nhận một ít thẻ HTML
      module Words
        # Telegram cho 4096 ký tự một tin, chừa chỗ cho phần thêm
        PART = 3500
        FENCE = /^\s*```/.freeze

        class << self
          def safe(text)
            text.to_s.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
          end

          # Bỏ thẻ, để gửi lại chữ trơn khi Telegram không chịu thẻ
          def bare(html)
            html.gsub(/<[^>]+>/, '').gsub('&lt;', '<').gsub('&gt;', '>').gsub('&amp;', '&')
          end

          # Mỗi phần tử là một tin, thẻ mở ở tin nào thì đóng ở tin đó
          def pages(text)
            blocks(text.to_s).flat_map { |kind, words| cut(words).map { |part| [kind, part] } }.each_with_object([]) do |(kind, words), pages|
              html = kind == :code ? "<pre>#{safe(words)}</pre>" : line_by_line(words)
              pages.last && pages.last[:size] + words.size < PART ? pages.last.merge!(size: pages.last[:size] + words.size, html: "#{pages.last[:html]}\n#{html}", plain: "#{pages.last[:plain]}\n#{words}") : pages << { size: words.size, html: html, plain: words }
            end
          end

          def short(text, most)
            text = text.to_s.strip.gsub(/\s+/, ' ')
            text.size > most ? "#{text[0, most - 1]}…" : text
          end

          private

          # Khối lệnh và bảng để nguyên chữ đều nhau, còn lại là chữ thường
          def blocks(text)
            found, code = [], false
            text.each_line(chomp: true) do |line|
              if line =~ FENCE
                code = !code
                found << [:code, []] if code
                next found << [:text, []]  unless code

                next
              end
              kind = code || line.start_with?('|') ? :code : :text
              found << [kind, []] unless found.last && found.last[0] == kind
              found.last[1] << line
            end
            found.map { |kind, lines| [kind, lines.join("\n").gsub(/\A\n+|\s+\z/, '')] }.reject { |_, words| words.empty? }
          end

          def cut(words)
            parts = []
            while words.size > PART
              at = words.rindex("\n", PART) || words.rindex(' ', PART) || PART
              at = PART if at < PART / 2
              parts << words[0, at]
              words = words[at..-1].sub(/\A\s/, '')
            end
            parts << words
          end

          def line_by_line(words)
            words.lines(chomp: true).map do |line|
              head = line[/\A\s*\#{1,6}\s+(.+)\z/, 1]
              head ? "<b>#{safe(head.delete('*'))}</b>" : inline(line.sub(/\A(\s*)[-*]\s+/, '\1• '))
            end.join("\n")
          end

          def inline(line)
            line.split(/(`[^`]+`)/).map do |part|
              next "<code>#{safe(part[1..-2])}</code>" if part =~ /\A`[^`]+`\z/

              safe(part).gsub(/\*\*([^*]+)\*\*/, '<b>\1</b>').gsub(%r{\[([^\]]+)\]\((https?://[^\s()"]+)\)}, '<a href="\2">\1</a>')
            end.join
          end
        end
      end
    end
  end
end
