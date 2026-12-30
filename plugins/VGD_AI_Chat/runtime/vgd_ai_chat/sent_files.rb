# encoding: UTF-8
require 'json'
require 'digest'
require 'fileutils'

module VGD
  module AiChat
    # Ảnh, tệp đã gửi trong đoạn chat, chép lại trên máy để bấm vào là xem lại được, kể cả sau khi đóng khung chat.
    # Mỗi cái một thư mục da_gui/<mã>/ giữ đúng tên người dùng gửi, và da_gui/<mã>.json ghi loại cùng phần chữ đã lấy ra. Tệp gốc của người dùng không bị đụng tới.
    module SentFiles
      FOLDER = 'da_gui'.freeze
      # Giữ tối đa chừng này byte, đầy thì bỏ cái cũ nhất
      ROOM = 500_000_000
      # Không còn đoạn chat nào nhắc tới, và đã quá một ngày, thì dọn
      KEEP = 86_400
      ENDINGS = { 'image/png' => 'png', 'image/jpeg' => 'jpg', 'image/gif' => 'gif', 'image/webp' => 'webp' }.freeze
      # Chỉ các loại này mới được mở bằng chương trình của máy. Tệp chạy được, tệp có macro, trang web thì không
      OPENS = %w[png jpg jpeg gif webp pdf docx xlsx pptx txt csv md log dxf dwg skp layout dae 3ds stl ifc ifczip kmz].freeze
      # Hình nhỏ trong đoạn chat, trang vẽ sẵn lúc gửi
      SMALL = %r{\Adata:image/jpeg;base64,[A-Za-z0-9+/=]{1,60000}\z}.freeze
      # Chữ hiện trong khung xem tối đa chừng này ký tự
      TEXT = 200_000

      class << self
        # Trả phần ghi vào đoạn chat
        def keep_image(data, small, index)
          bytes = data.to_s.split(',', 2).last.to_s.unpack1('m')
          ending = ENDINGS.fetch(data.to_s[%r{\Adata:([\w/+.-]+)}, 1], 'png')
          note = put("Ảnh #{index + 1}.#{ending}", 'anh', bytes)
          small.to_s =~ SMALL ? note.merge('nho' => small) : note
        end

        # entry: tệp đã nhận xong (attachments.rb)
        def keep_file(entry)
          source = Attachments.path(entry['tep'])
          pages = entry['phan'].to_a.map { |part| part.slice('ten', 'chu') }
          # Tệp chữ thì trang chỉ gửi phần chữ
          bytes = File.file?(source) ? File.binread(source) : pages.map { |part| part['chu'] }.join.encode('UTF-8')
          put(entry['ten'], entry['loai'], bytes, pages)
        end

        # id: mã đã gửi, hoặc tên tệp còn nằm trong ô nhắn. nil là không còn
        def find(id)
          return waiting(id) if id.to_s.start_with?('tep_')
          return unless id.to_s =~ /\A\h{16}\z/

          about = Store.read_json(File.join(folder, "#{id}.json"))
          file = about && File.join(folder, id, about['ten'].to_s)
          about.merge('id' => id, 'file' => file, 'mo' => opens?(file)) if file && File.file?(file)
        end

        def opens?(file)
          OPENS.include?(File.extname(file).delete('.').downcase)
        end

        # used: khối trả về chữ của mọi đoạn chat trên máy
        def clean(texts)
          return unless Dir.exist?(folder)

          used = texts.flat_map { |text| text.scan(/"id":\s*"(\h{16})"/) }.flatten.uniq
          ids.each { |id| remove(id) if !used.include?(id) && Time.now - File.mtime(File.join(folder, "#{id}.json")) > KEEP }
        rescue SystemCallError
          nil
        end

        private

        def folder
          File.join(Store.root, FOLDER)
        end

        def ids
          Dir.children(folder).map { |name| name[/\A(\h{16})\.json\z/, 1] }.compact
        end

        def waiting(id)
          entry = Attachments.find(id)
          return unless entry

          file = Attachments.path(File.basename(id.to_s))
          { 'id' => id, 'ten' => entry['ten'], 'loai' => entry['loai'], 'phan' => entry['phan'].to_a.map { |part| part.slice('ten', 'chu') }, 'file' => file, 'mo' => File.file?(file) && opens?(file) }
        end

        def put(name, kind, bytes, pages = [])
          name = clean_name(name)
          id = Digest::SHA256.hexdigest("#{name}\0".b + bytes.b)[0, 16]
          place = File.join(folder, id)
          unless File.file?(File.join(place, name))
            make_room(bytes.bytesize)
            FileUtils.mkdir_p(place)
            File.binwrite(File.join(place, name), bytes)
          end
          Store.write_json("#{place}.json", { 'ten' => name, 'loai' => kind, 'phan' => pages })
          { 'id' => id, 'ten' => name, 'loai' => kind }
        end

        # Tên dùng được trên Windows và trong địa chỉ file:///, giữ đuôi
        def clean_name(name)
          name = name.to_s.scrub('').gsub(%r{[<>:"/\\|?*#%\x00-\x1f]}, '_').strip.sub(/[. ]+\z/, '')
          ending = File.extname(name)[0, 10].to_s
          base = File.basename(name, ending)[0, 80].to_s
          base = "_#{base}" if base.empty? || base =~ /\A(con|prn|aux|nul|com\d|lpt\d)\z/i
          "#{base}#{ending}"
        end

        def make_room(needed)
          return unless Dir.exist?(folder)

          list = ids.map { |id| [id, File.mtime(File.join(folder, "#{id}.json")), size(id)] }.sort_by { |entry| entry[1] }
          total = list.sum(&:last)
          while total + needed > ROOM && (oldest = list.shift)
            remove(oldest[0])
            total -= oldest[2]
          end
        end

        def size(id)
          Dir.glob(File.join(folder, id, '*')).sum { |file| File.size?(file).to_i }
        end

        def remove(id)
          FileUtils.rm_rf(File.join(folder, id))
          FileUtils.rm_f(File.join(folder, "#{id}.json"))
        end
      end
    end
  end
end
