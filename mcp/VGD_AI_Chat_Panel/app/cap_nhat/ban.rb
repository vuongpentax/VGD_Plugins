# encoding: UTF-8
require 'json'
require 'digest'
require 'fileutils'

module VGD
  module AiChat
    # Bản phát hành của khung chat trên GitHub: đọc danh sách, so số bản, kiểm gói rồi giải nén. Không dính tới trang hay cửa sổ.
    # Chỉ nhận gói của đúng kho, đúng tên, đúng mã SHA-256 ghi trong lời phát hành; thiếu một thứ thì coi như không có bản đó.
    module Updates
      REPO = 'vuongpentax/VGD_Plugins'.freeze
      API = 'https://api.github.com'.freeze
      SITE = 'https://github.com'.freeze
      LIST = "/repos/#{REPO}/releases?per_page=100".freeze
      NUMBER = /\d{1,4}\.\d{1,4}\.\d{1,4}(?:-beta\.\d{1,4})?/.freeze
      TAG = /\Avgd-ai-chat-v(#{NUMBER})\z/.freeze
      # Gói thật chừng 5 MB. Lớn hơn chừng này là không phải nó
      BIGGEST = 24_000_000
      NOTES = 8
      NOTE_SIZE = 300

      Release = Struct.new(:version, :tag, :name, :size, :sha, :notes, :trial, keyword_init: true) do
        def path
          "/#{REPO}/releases/download/#{tag}/#{name}"
        end
      end

      # Gói tải về không dùng được. Lời báo cho người dùng đọc
      class BadPack < StandardError; end

      class << self
        # Bài test đổi được hai địa chỉ này; người dùng thì không
        attr_writer :api, :site
        # Cũng chỉ bài test đổi: thay việc mở trình cài, và số giây chờ trước lần dò đầu
        attr_accessor :launcher, :first

        def api
          @api || API
        end

        def site
          @site || SITE
        end

        # Bản thử đứng trước bản chính cùng số. nil là không phải số bản
        def rank(version)
          return unless version.to_s =~ /\A#{NUMBER}\z/

          main, trial = version.split('-beta.')
          main.split('.').map(&:to_i) + [trial ? 0 : 1, trial.to_i]
        end

        def newer?(one, other)
          first, second = rank(one), rank(other)
          !first.nil? && !second.nil? && (first <=> second).positive?
        end

        def trial?(version)
          version.to_s.include?('-')
        end

        # list: đúng những gì GitHub trả về. Trả các bản dùng được
        def releases(list)
          list.to_a.grep(Hash).map { |one| read(one) }.compact
        end

        # trial: có nhận bản thử không. nil là không có gì mới hơn
        def newest(list, now, trial)
          releases(list).select { |one| newer?(one.version, now) && (trial || !one.trial) }.max_by { |one| rank(one.version) }
        end

        # Gói trong tệp có đúng là gói của bản đó không, rồi giải nén vào thư mục trống
        def unpack(file, release, folder)
          raise BadPack, 'Gói tải về không khớp mã kiểm tra, nên không cài. Bấm kiểm tra lại để tải lại.' unless Digest::SHA256.file(file).hexdigest == release.sha

          FileUtils.rm_rf(folder)
          FileUtils.mkdir_p(folder)
          pack = Office::Zip.new(file)
          raise BadPack, 'Gói này có đường dẫn lạ, nên không cài.' unless pack.names.all? { |name| safe?(name) }

          pack.names.each do |name|
            next if name.end_with?('/')

            target = File.join(folder, name)
            FileUtils.mkdir_p(File.dirname(target))
            File.binwrite(target, pack.bytes(name))
          end
          raise BadPack, 'Gói này không phải gói cài của khung chat, nên không cài.' unless version_in(folder) == release.version && NEEDED.all? { |name| File.file?(File.join(folder, name)) }
        rescue Office::BadFile
          raise BadPack, 'Gói tải về bị hỏng, nên không cài. Bấm kiểm tra lại để tải lại.'
        end

        NEEDED = %w[CAI_DAT.BAT tep_cai/khung/app/khung.rb tep_cai/khung/app/cap_nhat/chay.rb].freeze

        def version_in(folder)
          File.read(File.join(folder, 'tep_cai/khung/chat/version.rb'), encoding: 'UTF-8')[/VERSION = '([^']+)'/, 1]
        rescue SystemCallError
          nil
        end

        private

        def safe?(name)
          name.valid_encoding? && name.ascii_only? && name !~ %r{\A/|\\|:|(?:\A|/)\.\.?(?:/|\z)}
        end

        def read(one)
          version = one['tag_name'].to_s[TAG, 1]
          return if version.nil? || one['draft'] != false

          words = one['body'].to_s
          sha = words[/SHA-?256\W{0,12}(\h{64})\b/i, 1].to_s.downcase
          file = one['assets'].to_a.grep(Hash).find { |asset| asset['name'].to_s =~ /\AVGD_AI_Chat_v#{Regexp.escape(version)}(?:_\d{6})?\.zip\z/ }
          return if sha.empty? || file.nil? || !file['size'].to_i.between?(1, BIGGEST)
          # GitHub tự tính mã của tệp đang để đó: khác lời phát hành là có người thay tệp
          return unless [nil, "sha256:#{sha}"].include?(file['digest']) && file.fetch('state', 'uploaded') == 'uploaded'

          Release.new(version: version, tag: one['tag_name'], name: file['name'], size: file['size'], sha: sha, notes: changes(words), trial: one['prerelease'] == true || trial?(version))
        end

        # Các dòng gạch đầu dòng trong lời phát hành, chữ trơn
        def changes(words)
          words.lines.map { |line| line[/\A\s*[-*]\s+(.+)/, 1] }.compact.reject { |line| line =~ /SHA-?256/i }
               .map { |line| line.gsub(/\[([^\]]*)\]\([^)]*\)/, '\1').gsub(/\*\*|`/, '').strip[0, NOTE_SIZE] }.first(NOTES)
        end
      end
    end
  end
end
