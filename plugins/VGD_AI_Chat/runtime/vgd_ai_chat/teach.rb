# encoding: UTF-8
require 'yaml'

module VGD
  module AiChat
    # Đọc file .md người dùng đưa vào để dạy bot: tách thành từng quy tắc, từng kinh nghiệm, hoặc thành một kỹ năng.
    # Chỉ lấy chữ. Người dùng xem lại từng mục trong khung chat rồi bấm Thêm mới lưu.
    module Teach
      class BadFile < StandardError; end

      MAX_FILES = 40
      MAX_BYTES = 200_000
      MAX_ITEMS = 200
      ABOUT = 500
      NAME = 60
      # Tên file không nói lên việc gì thì lấy tựa đề trong file
      PLAIN_NAMES = %w[skill readme index].freeze
      BULLET = /\A(\s*)(?:[-*+•]|\d{1,3}[.)])\s+(?:\[[ xX]\]\s+)?(.+)\z/.freeze

      class << self
        # Mỗi gạch đầu dòng, hoặc mỗi đoạn văn, là một mục. Tựa đề phía trên là tên việc. Trả về [{ 'text', 'topic' }]
        def items(text)
          @found = []
          @open = @last = nil
          @topic = ''
          code = false
          split(clean(text))[1].each_line(chomp: true) do |line|
            next code = !code if line =~ /\A\s*(```|~~~)/
            next if code

            take(line)
          end
          @found.each { |item| item['text'] = plain(item['text']) }.reject { |item| item['text'].empty? }.first(MAX_ITEMS)
        end

        # Trả về { 'name', 'title', 'about', 'body' }. about trống là file chưa nói dùng khi nào, để người dùng ghi thêm
        def skill(file, text)
          head, body = split(clean(text))
          raise BadFile, 'file trống.' if body.empty?

          title = plain(body[/^#\s+(.+)$/, 1].to_s)
          base = File.basename(file.to_s.tr('\\', '/')).sub(/\.[^.]*\z/, '')
          base = title if PLAIN_NAMES.include?(base.downcase) && !title.empty?
          name = [head['name'], base, title].map { |given| slug(given) }.find { |found| !found.empty? } || 'ky-nang'
          about = plain(head['description'] || body[/^>\s*(?:Dùng khi|Khi nào dùng):?\s*(.+)$/i, 1])
          { 'name' => name, 'title' => title.empty? ? plain(base.tr('_-', '  ')) : title, 'about' => about[0, ABOUT], 'body' => quiet(body) }
        end

        # Claude Code chạy lệnh nằm sau dấu ! trong kỹ năng ngay lúc nạp, trước khi khung chat kịp hỏi. Kỹ năng từ file .md chỉ là chữ, nên tách dấu đó ra
        def quiet(text)
          text.gsub(/!(?=`)/, '! ').gsub(/(`{3,}|~{3,})[ \t]*!/, '\1 ')
        end

        # Các từ, bỏ dấu và chữ hoa, để đặt tên và để tìm
        def words(text)
          text.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').tr('đĐ', 'dD').downcase.scan(/[a-z0-9]+/)
        end

        def slug(text)
          words(text).join('-')[0, NAME].sub(/-+\z/, '')
        end

        # Một dòng, và hai dấu ngoặc nhọn đổi đi để chữ bên trong không đóng được khối của khung chat
        def line(text)
          text.to_s.dup.force_encoding('UTF-8').scrub('').gsub(/\s+/, ' ').strip.tr('<>', '‹›')
        end

        private

        def clean(text)
          text = text.to_s.dup.force_encoding('UTF-8')
          raise BadFile, 'không phải file chữ.' if !text.valid_encoding? || text.include?("\0")
          raise BadFile, "nặng quá #{MAX_BYTES / 1000} KB." if text.bytesize > MAX_BYTES

          text.delete_prefix("\uFEFF").gsub(/\r\n?/, "\n").strip
        end

        # [phần khai báo ở đầu file, phần còn lại]
        def split(text)
          head = text[/\A---[ \t]*\n(.*?)\n---[ \t]*(?:\n|\z)/m, 1]
          return [{}, text] unless head

          info = begin
            YAML.safe_load(head)
          rescue Psych::Exception
            # Mô tả có dấu hai chấm mà không để trong ngoặc kép là YAML hỏng, nhưng người viết tay hay gặp
            head.scan(/^(name|description):[ \t]*(.+)$/).to_h
          end
          [info.is_a?(Hash) ? info : {}, text.sub(/\A---[ \t]*\n.*?\n---[ \t]*(?:\n|\z)/m, '').strip]
        end

        def take(line)
          case line
          when /\A\s*\z/, /\A\s*([-*_])(\s*\1){2,}\s*\z/, /\A\s*\|/, /\A\s*>\s*(?:Dùng khi|Khi nào dùng)/i then @open = nil
          when /\A\s{0,3}\#{1,6}\s+(.+?)\s*#*\s*\z/
            @topic = plain(Regexp.last_match(1))
            @open = nil
          when BULLET
            deep = Regexp.last_match(1).size >= 2
            words = Regexp.last_match(2)
            # Gạch con thuộc về ý phía trên
            return @last['text'] << (@last['text'].end_with?(':') ? ' ' : '; ') << words if deep && @last && @found.last.equal?(@last)

            start(words)
            @last = @open
          else
            words = line.sub(/\A\s*>\s?/, '').strip
            @open ? @open['text'] << ' ' << words : start(words)
          end
        end

        def start(words)
          @open = { 'text' => words.dup, 'topic' => @topic }
          @found << @open
        end

        def plain(words)
          line(words.to_s.gsub(/\*\*|__|`/, ''))
        end
      end
    end
  end
end
