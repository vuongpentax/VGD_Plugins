# encoding: UTF-8
require 'sketchup.rb'
require 'json'
require 'fileutils'
require 'securerandom'
require 'zlib'

module VGD
  module Center
    # Sổ ghi việc cài gói, nằm trong Plugins/vgd_center/data (file, không phải Sketchup.write_default, để mọi cửa sổ
    # SketchUp đang mở cùng đọc được):
    # - install.lock: mỗi lúc chỉ một cửa sổ SketchUp được cài. Khóa của hệ điều hành, SketchUp tắt ngang thì tự nhả.
    # - installing_<id>.json và backup_<mã>/: có trong lúc cài. Lần mở sau còn thấy nghĩa là cài dở, phải khôi phục bản cũ.
    # - installs.json: bản đã cài qua Center và số lần cài lỗi, để tự cập nhật không lặp lại mãi.
    module InstallState
      class OtherWindowBusy < StandardError; end

      MAX_FAILURES = 3
      # Chỉ đối chiếu file mã sau khi cài: file dữ liệu (json...) có thể bị chính plugin ghi lại ngay khi được nạp.
      CHECKED_FILES = /\.(?:rb|html|js|css)\z/i

      class << self
        def plugin_root
          File.expand_path(Sketchup.find_support_file('Plugins'))
        end

        def dir
          File.join(plugin_root, 'vgd_center', 'data')
        end

        def with_lock
          FileUtils.mkdir_p(dir)
          File.open(File.join(dir, 'install.lock'), File::RDWR | File::CREAT) do |file|
            unless file.flock(File::LOCK_EX | File::LOCK_NB)
              raise OtherWindowBusy, 'Một cửa sổ SketchUp khác đang cài plugin. Hãy chờ xong rồi thử lại.'
            end
            yield
          end
        end

        # ---- Nhật ký của một lần cài ----

        def new_backup_dir
          File.join(dir, "backup_#{SecureRandom.hex(6)}").tap { |path| FileUtils.mkdir_p(path) }
        end

        # files: các mục của gói (path, crc); previous: { đường dẫn => có sẵn trước khi cài hay không }
        def open_journal(product, files, previous, backup_dir)
          close_journal(product['id']) # nhật ký cũ của chính plugin này: bản mới thay hẳn
          write_json(journal_path(product['id']),
                     'id' => product['id'], 'name' => product['name'], 'version' => product['version'],
                     'backup' => File.basename(backup_dir), 'previous' => previous,
                     'crc' => files.each_with_object({}) { |file, all| all[file[:path]] = file[:crc] })
        end

        def close_journal(id)
          journal = read_json(journal_path(id))
          File.delete(journal_path(id)) if File.file?(journal_path(id))
          backup = backup_path(journal)
          FileUtils.remove_entry(backup) if backup && File.directory?(backup)
        rescue StandardError
          nil
        end

        # Còn nhật ký sau khi cài lỗi: có file chưa trả lại được (đang bị giữ), sẽ khôi phục nốt khi mở lại SketchUp.
        def unfinished?(id)
          File.file?(journal_path(id))
        end

        # Gọi lúc khởi động. Trả về các plugin đã được trả về bản cũ: [{ 'id' =>, 'name' =>, 'version' =>, 'complete' => }].
        # Khối nhận nhật ký, trả về true nếu máy đang có bản mới hơn (người dùng đã tự cài lại) thì không đụng vào.
        def recover
          return [] unless File.directory?(dir) && !leftovers.empty?

          with_lock do
            restored = Dir.glob('installing_*.json', base: dir).sort.map do |name|
              journal = read_json(File.join(dir, name))
              usable = journal['crc'].is_a?(Hash) && journal['previous'].is_a?(Hash) && backup_path(journal)
              if !usable || changed_files(journal['crc']).empty? || yield(journal)
                File.delete(File.join(dir, name))
                next
              end
              complete = Center.restore_archive_files(plugin_root, backup_path(journal), journal['previous'])
              File.delete(File.join(dir, name)) if complete
              # Tính là một lần lỗi: bản làm SketchUp văng lúc cài sẽ không được thử lại mãi.
              record_failure(journal['id'], journal['version'])
              journal.merge('complete' => complete)
            end.compact
            keep = Dir.glob('installing_*.json', base: dir).map { |name| read_json(File.join(dir, name))['backup'] }
            (Dir.glob('backup_*', base: dir) - keep).each { |name| FileUtils.remove_entry(File.join(dir, name)) }
            restored
          end
        rescue OtherWindowBusy
          [] # cửa sổ khác đang cài thật, không phải cài dở
        end

        # File mã trên đĩa khác với gói (thiếu, dở dang, hoặc chưa được ghi đè).
        def changed_files(crc_by_path)
          crc_by_path.select { |path, _crc| path.match?(CHECKED_FILES) }.reject do |path, crc|
            target = File.join(plugin_root, *path.split('/'))
            File.file?(target) && Zlib.crc32(File.binread(target)) == crc
          end.keys
        end

        # ---- Bản đã cài và số lần lỗi ----

        def installed?(id, version)
          state['installed'][id] == version
        end

        def record_success(id, version)
          update_state do |data|
            data['installed'][id] = version
            data['failures'].delete(id)
          end
        end

        # Trả về số lần lỗi liên tiếp của đúng phiên bản này.
        def record_failure(id, version)
          count = failures(id, version) + 1
          update_state do |data|
            data['installed'].delete(id)
            data['failures'][id] = { 'version' => version, 'count' => count }
          end
          count
        end

        def failures(id, version)
          entry = state['failures'][id]
          entry.is_a?(Hash) && entry['version'] == version ? entry['count'].to_i : 0
        end

        private

        def state
          data = read_json(File.join(dir, 'installs.json'))
          %w[installed failures].each { |key| data[key] = {} unless data[key].is_a?(Hash) }
          data
        end

        # Sổ này chỉ để khỏi cài lặp; không ghi được thì việc cài vẫn tính là xong.
        def update_state
          data = state
          yield data
          write_json(File.join(dir, 'installs.json'), data)
        rescue StandardError
          nil
        end

        def leftovers
          Dir.glob('{installing_*.json,backup_*}', base: dir)
        end

        def journal_path(id)
          File.join(dir, "installing_#{id}.json")
        end

        def backup_path(journal)
          name = journal['backup'].to_s
          name.match?(/\Abackup_[0-9a-f]+\z/) ? File.join(dir, name) : nil
        end

        def read_json(path)
          data = JSON.parse(File.read(path, encoding: 'UTF-8'))
          data.is_a?(Hash) ? data : {}
        rescue StandardError
          {}
        end

        def write_json(path, data)
          FileUtils.mkdir_p(File.dirname(path))
          temp = "#{path}.#{Process.pid}.tmp"
          File.write(temp, JSON.generate(data), encoding: 'UTF-8')
          File.rename(temp, path)
        end
      end
    end
  end
end
