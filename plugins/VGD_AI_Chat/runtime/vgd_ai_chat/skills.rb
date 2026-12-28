# encoding: UTF-8
require 'json'
require 'yaml'
require 'securerandom'
require 'fileutils'

module VGD
  module AiChat
    # Skill người dùng tự thêm vào khung chat. Các skill đang bật nằm trong một thư mục
    # dạng plugin của Claude Code, skill tắt được chuyển sang thư mục bên cạnh.
    module Skills
      UNPACK_SECONDS = 30
      PLAIN_FILES = %w[.md .txt .png .jpg .jpeg .svg .pdf .json .csv].freeze

      def self.plugin_dir
        dir = File.join(Store.root, 'skills')
        manifest = File.join(dir, '.claude-plugin', 'plugin.json')
        unless File.file?(manifest)
          FileUtils.mkdir_p(File.dirname(manifest))
          Store.write_json(manifest, 'name' => 'vgd-chat', 'version' => '1.0.0', 'description' => 'Skill thêm từ khung chat SketchUp')
        end
        dir
      end

      def self.folder(on)
        dir = on ? File.join(plugin_dir, 'skills') : File.join(Store.root, 'skills_tat')
        FileUtils.mkdir_p(dir)
        dir
      end

      def self.list
        [true, false].flat_map do |on|
          Dir.children(folder(on)).map do |name|
            info = read_info(File.join(folder(on), name))
            info && { 'name' => name, 'title' => info['title'].to_s, 'description' => info['description'].to_s, 'on' => on }
          end
        end.compact.sort_by { |s| s['name'] }
      end

      def self.on
        list.select { |s| s['on'] }
      end

      def self.any_on?
        on.any?
      end

      READ_LIMIT = 200_000

      # Nội dung một file trong kỹ năng đang bật, cho hãng không tự nạp kỹ năng. nil là không có, hoặc không phải file chữ
      def self.read(name, file = '')
        return unless on.any? { |s| s['name'] == name }

        dir = File.realpath(File.join(folder(true), name))
        target = File.realpath(File.expand_path(file.to_s.empty? ? 'SKILL.md' : file.to_s, dir))
        return unless target.start_with?("#{dir}/") && File.file?(target) && File.size(target) <= READ_LIMIT

        text = File.read(target, encoding: 'BOM|UTF-8')
        text if text.valid_encoding? && !text.include?("\0")
      rescue SystemCallError
        nil
      end

      # Các file khác đi kèm trong kỹ năng
      def self.files(name)
        dir = File.join(folder(true), name)
        Dir.glob('**/*', base: dir).select { |f| File.file?(File.join(dir, f)) && f != 'SKILL.md' }.sort
      end

      def self.toggle(name, on)
        skill = list.find { |s| s['name'] == name }
        return if skill.nil? || skill['on'] == on

        FileUtils.mv(File.join(folder(!on), name), File.join(folder(on), name))
      end

      # Chữ trong SKILL.md để người dùng xem lại, cả khi đang tắt. nil là không còn
      def self.words(name)
        dir = place(name) or return

        File.read(File.join(dir, 'SKILL.md'), encoding: 'BOM|UTF-8').scrub.sub(/\A---\r?\n.*?\r?\n---\r?\n?/m, '').strip
      rescue SystemCallError
        nil
      end

      def self.delete(name)
        dir = place(name)
        FileUtils.rm_rf(dir) if dir
      end

      # Kỹ năng viết thành một file .md (teach.rb). Phần khai báo chỉ giữ tên và mô tả, nên file không tự xin thêm quyền được
      def self.write(name, title, about, body)
        about = Teach.line(about)[0, Teach::ABOUT]
        raise 'Ghi thêm dùng khi nào, để bot biết lúc nào cần tới kỹ năng này.' if about.empty?

        temp = File.join(Store.run_dir, "skill_#{SecureRandom.hex(6)}")
        FileUtils.mkdir_p(temp)
        head = YAML.dump('name' => name, 'title' => Teach.line(title), 'description' => about)
        File.binwrite(File.join(temp, 'SKILL.md'), "#{head}---\n#{body}\n")
        install(name: name, folder: temp)
      ensure
        FileUtils.rm_rf(temp) if temp
      end

      # Mở gói .skill ra thư mục tạm, trả về thông tin để hỏi người dùng trước khi thêm
      def self.open_package(file)
        temp = File.join(Store.run_dir, "skill_#{SecureRandom.hex(6)}")
        unpack(file, temp)
        found = Dir.glob(File.join(temp, '**', 'SKILL.md')).min_by(&:length)
        raise 'Trong file không có SKILL.md, đây không phải gói skill.' unless found

        folder = File.dirname(found)
        info = read_info(folder)
        raise 'File SKILL.md thiếu tên hoặc mô tả.' unless info

        { name: info['name'].to_s, description: info['description'].to_s, folder: folder, runs_code: runs_code?(folder, info) }
      end

      def self.install(package)
        name = package[:name]
        raise "Tên skill không hợp lệ: #{name}" unless name =~ /\A[a-z0-9][a-z0-9-]*\z/

        [true, false].each { |on| FileUtils.rm_rf(File.join(folder(on), name)) }
        FileUtils.cp_r(package[:folder], File.join(folder(true), name))
      end

      # Thư mục của kỹ năng đang có, chỉ nhận đúng tên trong danh sách
      def self.place(name)
        skill = list.find { |s| s['name'] == name }
        skill && File.join(folder(skill['on']), name)
      end

      def self.unpack(file, target)
        zip = "#{target}.zip"
        FileUtils.cp(file, zip)
        paths = [zip, target].map { |f| "'#{f.tr('/', '\\').gsub("'", "''")}'" }
        process = WinProcess.new('powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; ' \
                                 "[IO.Compression.ZipFile]::ExtractToDirectory(#{paths.join(', ')})\"", Store.root)
        limit = Time.now + UNPACK_SECONDS
        sleep 0.05 while process.running? && Time.now < limit
        process.stop
        raise 'Không mở được gói skill, file có thể bị hỏng.' unless File.directory?(target)
      end

      def self.read_info(folder)
        text = File.read(File.join(folder, 'SKILL.md'), encoding: 'BOM|UTF-8')
        info = YAML.safe_load(text[/\A---\r?\n(.*?)\r?\n---/m, 1].to_s)
        info if info.is_a?(Hash) && info['name'] && info['description']
      rescue SystemCallError, Psych::Exception
        nil
      end

      # Skill có script, tự cấp quyền, hoặc tự chạy lệnh thì phải nói rõ trước khi thêm
      def self.runs_code?(folder, info)
        files = Dir.glob(File.join(folder, '**', '*')).select { |f| File.file?(f) }
        files.any? { |f| !PLAIN_FILES.include?(File.extname(f).downcase) } ||
          info.key?('allowed-tools') || info.key?('hooks') ||
          files.any? { |f| File.extname(f).casecmp?('.md') && File.read(f, encoding: 'UTF-8').scrub =~ /!`|(?:`{3,}|~{3,})[ \t]*!/ }
      end

      private_class_method :place, :unpack, :read_info, :runs_code?
    end
  end
end
