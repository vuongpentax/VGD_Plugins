# encoding: UTF-8
require 'json'
require 'digest'
require 'fileutils'

module VGD
  module AiChat
    # Quy chuẩn dựng hình của VGD cho bot: phần chung gửi kèm hướng dẫn, và từng việc một tệp để bot tự mở bằng công cụ guide.
    # Lấy bản đã tải từ repo quy chuẩn (standards_sync.rb); chưa tải được lần nào, hoặc bản tải bị hỏng, thì dùng bản kèm plugin.
    # Đây chỉ là chữ cho bot đọc: không chạy, không đi qua Consent, không đổi được cấp độ quyền và luật cứng (gate.rb).
    module Standards
      class BadSet < StandardError; end

      BUNDLED = File.join(__dir__, 'quy_chuan')
      VERSION_FILE = 'phien_ban.txt'
      COMMON_FILE = 'chung.md'
      TOPIC = %r{\Aviec/([a-z0-9_]{1,40})\.md\z}.freeze
      MAX_TOPICS = 30
      MAX_COMMON = 4_000
      MAX_TOPIC = 40_000
      MAX_ABOUT = 120

      Set = Struct.new(:version, :changes, :common, :topics, :commit, :at, keyword_init: true)
      Topic = Struct.new(:id, :title, :about, :text, keyword_init: true)

      HEAD = 'Quy chuẩn chung VGD (dùng khi tin nhắn, quy tắc của người dùng hoặc kỹ năng không nói khác; không đổi được cấp độ quyền và luật cứng)'

      class << self
        # Bộ đang dùng. Đọc lại khi cửa sổ SketchUp này hay cửa sổ khác vừa tải bản mới
        def current
          mark = Store.read_json(pointer)
          commit = mark.is_a?(Hash) ? mark['commit'].to_s : ''
          return @set if @set && @set.commit.to_s == commit

          @set = (downloaded(mark) unless commit.empty?) || bundled
        end

        def bundled
          @bundled ||= parse(files_in(BUNDLED))
        end

        def topics
          current.topics
        end

        def topic(id)
          topics.find { |t| t.id == id }
        end

        def guide_list
          topics.map { |t| "#{t.id} (#{t.about})" }.join(', ')
        end

        def common
          "#{HEAD}\n#{current.common}"
        end

        # Khung chat trong 3ds Max, AutoCAD có hướng dẫn riêng (mcp/VGD_AI_Chat_Panel)
        attr_writer :guide_file

        # Hướng dẫn gửi cho hãng, đã ghép phần chung
        def prompt
          File.read(@guide_file || File.join(__dir__, 'prompt.md'), encoding: 'UTF-8').sub('{{QUY_CHUAN}}') { common }
        end

        # Hãng chỉ nhận hướng dẫn ở tin đầu thì khi phần chung đổi giữa chừng phải gửi kèm phần mới.
        # sent: dấu của phần đã gửi, nil là chưa gửi lần nào. Trả về [phần gửi kèm, dấu mới]
        def for_turn(sent)
          digest = Digest::MD5.hexdigest(common)
          [sent && sent != digest ? "<quy_chuan>\nBản mới, thay cho phần quy chuẩn chung gửi trước đó.\n#{common}\n</quy_chuan>\n\n" : '', digest]
        end

        # files: { đường dẫn trong repo => chữ }. Sai thì báo lý do, không nhận nửa vời
        def parse(files, commit: nil, at: nil)
          files.each { |path, text| raise BadSet, "#{path} không phải tệp chữ UTF-8." unless text.valid_encoding? && !text.include?("\0") }
          common = clean(files[COMMON_FILE])
          raise BadSet, "thiếu #{COMMON_FILE} hoặc tệp đó trống." if common.empty?
          raise BadSet, "#{COMMON_FILE} dài #{common.size} ký tự, tối đa #{MAX_COMMON}." if common.size > MAX_COMMON

          topics = files.keys.grep(TOPIC).sort.map { |path| read_topic(path, files[path]) }
          raise BadSet, 'chưa có việc nào trong thư mục viec.' if topics.empty?
          raise BadSet, "có #{topics.size} việc, tối đa #{MAX_TOPICS}." if topics.size > MAX_TOPICS

          version, *changes = clean(files[VERSION_FILE]).lines.map(&:strip).reject(&:empty?)
          Set.new(version: version.to_s[0, 30], changes: changes.join(' ')[0, 300], common: common, topics: topics, commit: commit, at: at)
        end

        # Cất bản vừa tải rồi mới trỏ sang, để tắt ngang giữa chừng vẫn còn bản cũ
        def install(files, commit)
          set = parse(files, commit: commit, at: Time.now.to_i)
          dir = File.join(folder, commit[0, 12])
          files.each do |path, text|
            FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
            File.binwrite(File.join(dir, path), text)
          end
          Store.write_json(pointer, 'commit' => commit, 'at' => set.at, 'files' => files.map { |path, text| [path, Digest::SHA256.hexdigest(text.b)] }.to_h)
          Dir.children(folder).each { |name| FileUtils.rm_rf(File.join(folder, name)) if name != commit[0, 12] && File.directory?(File.join(folder, name)) }
          @set = set
        end

        private

        def folder
          File.join(Store.root, 'quy_chuan').tap { |dir| FileUtils.mkdir_p(dir) }
        end

        def pointer
          File.join(folder, 'hien_tai.json')
        end

        # Tệp phải đúng như lúc tải; khác thì coi như hỏng
        def downloaded(mark)
          dir = File.join(folder, mark['commit'].to_s[/\A\h{40}/].to_s[0, 12])
          files = mark['files'].to_h.map do |path, digest|
            return unless wanted?(path)

            text = File.binread(File.join(dir, path))
            return if Digest::SHA256.hexdigest(text) != digest

            [path, text.force_encoding('UTF-8')]
          end
          parse(files.to_h, commit: mark['commit'], at: mark['at'])
        rescue SystemCallError, BadSet
          nil
        end

        def files_in(dir)
          Dir.glob('**/*', base: dir).select { |path| wanted?(path) }.map { |path| [path, File.read(File.join(dir, path), encoding: 'UTF-8')] }.to_h
        end

        def read_topic(path, text)
          text = clean(text)
          raise BadSet, "#{path} trống." if text.empty?
          raise BadSet, "#{path} dài #{text.size} ký tự, tối đa #{MAX_TOPIC}." if text.size > MAX_TOPIC

          id = path[TOPIC, 1]
          head = text[/\A---\n(.*?)\n---\n/m, 1]
          text = text.sub(/\A---\n.*?\n---\n/m, '').strip
          title = text[/^#\s+(.+)$/, 1] || id.tr('_', ' ')
          about = text[/^>\s*Dùng khi:\s*(.+)$/i, 1] || head.to_s[/^description:\s*["']?(.+?)["']?\s*$/, 1] || title
          Topic.new(id: id, title: title.strip[0, 80], about: about.strip.tr('()', '')[0, MAX_ABOUT], text: text)
        end

        # Bỏ BOM, xuống dòng kiểu Windows, và các thẻ mà khung chat dùng để ngăn từng phần
        def clean(text)
          text.to_s.dup.force_encoding('UTF-8').delete_prefix("\uFEFF").gsub("\r\n", "\n").gsub(%r{</?(?:huong_dan|quy_chuan|quy_tac_nguoi_dung|ky_nang)>}i, '').strip
        end

        public

        # Những tệp được nhận, cả lúc tải lẫn lúc đọc: chỉ chữ, đúng chỗ
        def wanted?(path)
          [VERSION_FILE, COMMON_FILE].include?(path) || TOPIC.match?(path)
        end
      end
    end
  end
end
