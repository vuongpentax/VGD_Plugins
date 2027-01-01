# encoding: UTF-8

module VGD
  module AiChat
    # File, thư mục bot nhắc tới trong câu trả lời: bấm vào là mở, hoặc mở thư mục chứa nó.
    # Chữ của bot là dữ liệu, nên chỉ nhận đường dẫn đầy đủ trên ổ đĩa đang có thật, và chỉ mở khi người dùng bấm.
    # File chạy được, file có macro, lối tắt thì không mở, chỉ chỉ ra chỗ nằm trong Explorer.
    module Places
      OPENS = (SentFiles::OPENS + %w[max obj fbx dwt tif tiff bmp psd ai rvt mp4]).freeze
      LONGEST = 1000
      # Ruby kèm bong bóng chung chạy không có RubyGems
      WINDOWS = RUBY_PLATFORM.match?(/mingw|mswin/)
      # Mỗi lần trang hỏi tối đa chừng này chỗ
      MANY = 100

      class << self
        # Thay lệnh mở của Windows khi test
        attr_writer :runner

        # texts: chữ trong đoạn chat trông như file hay thư mục. folders: chỗ tìm khi chỉ có tên file. Trả {chữ => chỗ}
        def among(texts, folders)
          texts.first(MANY).each_with_object({}) do |text, found|
            place = find(text.to_s, folders)
            found[text] = place if place
          end
        end

        # { 'path', 'folder' => là thư mục, 'opens' => mở được bằng phần mềm của máy }, nil là không có
        def find(text, folders = [])
          return if text.length > LONGEST

          path = clean(text)
          path = folders.map { |folder| clean(File.join(folder.to_s, path)) }.compact.find { |file| File.file?(file) } if path && !full?(path) && !path.include?('/')
          return unless path && full?(path) && File.exist?(path)

          folder = File.directory?(path)
          { 'path' => path, 'folder' => folder, 'opens' => !folder && opens?(path) }
        rescue SystemCallError, ArgumentError
          nil
        end

        # beside: mở thư mục chứa nó thay vì mở nó. Trả false khi không còn ở đó
        def open(path, beside)
          place = find(path)
          return false unless place

          file = place['path'].tr('/', '\\')
          if place['folder'] then run('explorer.exe', "\"#{file}\"")
          elsif beside || !place['opens'] then run('explorer.exe', "/select,\"#{file}\"")
          else run(file, nil)
          end
          true
        end

        private

        def opens?(path)
          OPENS.include?(File.extname(path).delete('.').downcase)
        end

        # Đường dẫn kiểu file:/// hay kiểu Windows, đưa về một dạng. nil là không dùng được
        def clean(text)
          path = text.strip
          if path =~ %r{\Afile:///}i
            path = path.sub(%r{\Afile:///}i, WINDOWS || path =~ %r{\Afile:///[A-Za-z]:}i ? '' : '/')
            path = path.gsub(/(?:%\h\h)+/) { |codes| [codes.delete('%')].pack('H*').force_encoding('UTF-8') } if path =~ /%\h\h/
          end
          path = path.tr('\\', '/').sub(%r{(?<=[^:/])/+\z}, '')
          return if path.empty? || !path.valid_encoding? || path =~ /[\x00-\x1f<>"|?*]/ || path.sub(/\A[A-Za-z]:/, '').include?(':') || path.split('/').include?('..') || path.start_with?('//')

          path
        end

        # Ổ đĩa có chữ cái. Đường dẫn mạng \\máy\... không nhận: chỉ hỏi thử là máy đã gửi thông tin đăng nhập qua bên đó
        def full?(path)
          path =~ (WINDOWS ? %r{\A[A-Za-z]:/} : %r{\A/[^/]})
        end

        # Mở thẳng, không qua dòng lệnh
        def run(file, params)
          return @runner.call(file, params) if @runner

          @shell ||= Fiddle::Function.new(Fiddle.dlopen('shell32')['ShellExecuteW'], [Fiddle::TYPE_LONG_LONG] + [Fiddle::TYPE_VOIDP] * 4 + [Fiddle::TYPE_INT], Fiddle::TYPE_LONG_LONG)
          wide = ->(text) { text && "#{text}\0".encode('UTF-16LE').b }
          @shell.call(0, wide['open'], wide[file], wide[params], nil, 1)
        end
      end
    end
  end
end
