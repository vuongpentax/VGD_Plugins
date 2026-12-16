# encoding: UTF-8
require 'json'
require 'zlib'
require 'fileutils'
require 'tmpdir'
# Thư viện vật liệu miễn phí (CC0) cho tab Vật liệu của Render (giai đoạn 2, từ 0.20.0-beta.10): tìm trên Poly Haven
# và ambientCG, tải bộ ảnh 1K khi người dùng chọn, giữ ở thư mục cache trên máy (lần sau không tải lại).
# Phần này thuần Ruby (tạo địa chỉ, đọc JSON trả về, đọc file zip, cache); việc gửi yêu cầu mạng ở ui/dialog.rb
# (Sketchup::Http::Request, không chặn SketchUp). Dữ liệu trả về từ mạng chỉ được đọc theo khuôn dưới đây, sai khuôn
# thì bỏ qua mục đó; chỉ tải từ các máy chủ trong HOSTS.
# CHƯA KIỂM VỚI MÁY CHỦ THẬT (máy dựng bản này không vào được hai trang): khuôn JSON theo tài liệu API công khai.
module VGD
  module Render
    module RenderLibrary
      extend self

      # polyhaven_hdri: ảnh bầu trời HDRI của Poly Haven cho tab Môi trường (từ 0.20.0-beta.13), tải bản 1k .hdr.
      # polyhaven_model: mô hình glTF của Poly Haven cho tab Mô hình (từ 0.20.0-beta.24), tải bản 1k (file .gltf, .bin
      # và ảnh trong textures/), giữ đúng đường dẫn tương đối.
      SOURCES = %w[polyhaven ambientcg polyhaven_hdri polyhaven_model].freeze
      HOSTS = %w[api.polyhaven.com dl.polyhaven.org cdn.polyhaven.com ambientcg.com].freeze
      ID_PATTERN = /\A[A-Za-z0-9_-]{1,80}\z/.freeze
      PAGE_SIZE = 24
      LIST_MAX_BYTES = 20_000_000 # danh sách Poly Haven (mọi texture) cỡ 1 đến 3 MB
      FILE_MAX_BYTES = 60_000_000 # một ảnh 1K hoặc một zip 1K-JPG của ambientCG
      IMAGE_EXT = /\.(jpe?g|png|hdr)\z/i.freeze
      MODEL_EXT = /\.(gltf|bin|jpe?g|png)\z/i.freeze
      # Đường dẫn tương đối của một file trong mô hình: các đoạn chữ, số, . _ - ngăn bằng /, không có đoạn . hay ..
      MODEL_PATH = %r{\A(?!.*(?:\A|/)\.{1,2}(?:/|\z))[A-Za-z0-9_.-]{1,120}(?:/[A-Za-z0-9_.-]{1,120}){0,4}\z}.freeze
      MODEL_FILES_MAX = 64
      MODEL_MAX_BYTES = 120_000_000 # tổng các file của một mô hình 1k
      # Ảnh Poly Haven cần cho vật liệu (khóa trong /files/<id>), theo thứ tự; arm thay cho rough + metal khi không có.
      POLYHAVEN_MAPS = %w[Diffuse nor_gl Rough AO Metal arm].freeze

      # Địa chỉ danh sách: Poly Haven trả mọi texture một lần (lọc trên máy), ambientCG tìm trên máy chủ theo trang.
      def list_url(source, query, page)
        case source
        when 'polyhaven' then 'https://api.polyhaven.com/assets?t=textures'
        when 'polyhaven_hdri' then 'https://api.polyhaven.com/assets?t=hdris'
        when 'polyhaven_model' then 'https://api.polyhaven.com/assets?t=models'
        when 'ambientcg'
          q = query.to_s.strip[0, 60].gsub(/[^\p{L}\p{N} _-]/, '')
          'https://ambientcg.com/api/v2/full_json?type=Material&include=downloadData,imageData' \
            "&limit=#{PAGE_SIZE}&offset=#{PAGE_SIZE * [page.to_i, 0].max}&q=#{q.gsub(' ', '+')}"
        else raise ArgumentError, 'Nguồn thư viện không hợp lệ.'
        end
      end

      def files_url(id)
        raise ArgumentError, 'Mã vật liệu không hợp lệ.' unless id.to_s.match?(ID_PATTERN)
        "https://api.polyhaven.com/files/#{id}"
      end

      # Chỉ tải https từ các máy chủ được phép (địa chỉ đọc từ JSON của chính nguồn đó).
      def allowed_url?(url)
        m = %r{\Ahttps://([a-z0-9.-]+)(?:/|\z)}i.match(url.to_s)
        m && HOSTS.any? { |h| m[1].casecmp(h).zero? || m[1].downcase.end_with?(".#{h}") } ? true : false
      end

      # Danh sách Poly Haven {id => {name, categories, tags}} lọc theo chữ tìm (tên, mã, nhóm, thẻ), theo trang.
      # Trả về {items: [{id, name, thumb}], more}.
      def parse_polyhaven_list(raw, query, page)
        data = JSON.parse(raw)
        raise ArgumentError, 'Poly Haven trả về dữ liệu không như dự kiến.' unless data.is_a?(Hash)
        words = query.to_s.downcase.split
        items = data.select { |id, a| id.is_a?(String) && id.match?(ID_PATTERN) && a.is_a?(Hash) }.map do |id, a|
          text = ([id, a['name']] + Array(a['categories']) + Array(a['tags'])).join(' ').downcase
          next unless words.all? { |w| text.include?(w) }
          { 'id' => id, 'name' => (a['name'].is_a?(String) ? a['name'] : id)[0, 80],
            'thumb' => "https://cdn.polyhaven.com/asset_img/thumbs/#{id}.png?width=160&height=160" }
        end.compact.sort_by { |i| i['name'].downcase }
        start = PAGE_SIZE * [page.to_i, 0].max
        { 'items' => items[start, PAGE_SIZE] || [], 'more' => items.size > start + PAGE_SIZE }
      end

      # /files/<id> của Poly Haven: ảnh 1k (jpg, không có thì png) của các ô cần dùng. Trả về [{name, url}].
      def parse_polyhaven_files(raw)
        data = JSON.parse(raw)
        raise ArgumentError, 'Poly Haven trả về dữ liệu không như dự kiến.' unless data.is_a?(Hash)
        keys = POLYHAVEN_MAPS.select { |k| data[k].is_a?(Hash) }
        keys -= ['arm'] if keys.include?('Rough') # đã có ảnh nhám riêng: không cần ảnh gộp
        files = keys.map do |k|
          res = data[k]['1k'] || data[k]['2k']
          next unless res.is_a?(Hash)
          entry = res['jpg'] || res['png']
          url = entry.is_a?(Hash) ? entry['url'] : nil
          next unless url.is_a?(String) && allowed_url?(url)
          { 'name' => File.basename(url.split('?').first), 'url' => url }
        end.compact
        raise ArgumentError, 'Vật liệu này không có ảnh 1K để tải.' if files.empty?
        files
      end

      # /files/<id> của một HDRI Poly Haven: file .hdr 1k (không có thì 2k). Trả về [{name, url}].
      def parse_polyhaven_hdri(raw)
        data = JSON.parse(raw)
        hdri = data.is_a?(Hash) && data['hdri'].is_a?(Hash) ? data['hdri'] : nil
        raise ArgumentError, 'Poly Haven trả về dữ liệu không như dự kiến.' unless hdri
        res = [hdri['1k'], hdri['2k']].find { |r| r.is_a?(Hash) && r['hdr'].is_a?(Hash) }
        url = res && res['hdr']['url']
        raise ArgumentError, 'Ảnh này không có bản HDR 1K để tải.' unless url.is_a?(String) && allowed_url?(url)
        [{ 'name' => File.basename(url.split('?').first), 'url' => url }]
      end

      # /files/<id> của một mô hình Poly Haven: {gltf: {1k: {gltf: {url, include: {đường dẫn tương đối: {url}}}}}}.
      # Trả về [{name, url}]: file .gltf trước (name = tên file), rồi các file đi kèm (name = đường dẫn tương đối).
      def parse_polyhaven_model(raw)
        data = JSON.parse(raw)
        gltf = data.is_a?(Hash) && data['gltf'].is_a?(Hash) ? data['gltf'] : nil
        raise ArgumentError, 'Poly Haven trả về dữ liệu không như dự kiến.' unless gltf
        res = [gltf['1k'], gltf['2k']].find { |r| r.is_a?(Hash) && r['gltf'].is_a?(Hash) }
        main = res && res['gltf']
        url = main && main['url']
        raise ArgumentError, 'Mô hình này không có bản glTF 1K để tải.' unless url.is_a?(String) && allowed_url?(url)
        name = File.basename(url.split('?').first)
        raise ArgumentError, 'Tên file mô hình không hợp lệ.' unless model_path?(name) && name.downcase.end_with?('.gltf')
        include = main['include'].is_a?(Hash) ? main['include'] : {}
        raise ArgumentError, 'Mô hình có quá nhiều file đi kèm.' if include.size > MODEL_FILES_MAX
        files = include.map do |path, entry|
          link = entry.is_a?(Hash) ? entry['url'] : nil
          raise ArgumentError, "file đi kèm không hợp lệ (#{path.to_s[0, 60]})." unless model_path?(path) && link.is_a?(String) && allowed_url?(link)
          { 'name' => path, 'url' => link }
        end
        [{ 'name' => name, 'url' => url }] + files
      end

      def model_path?(path)
        path.is_a?(String) && path.match?(MODEL_PATH) && path.match?(MODEL_EXT)
      end

      # Danh sách ambientCG: {foundAssets: [{assetId, displayName, previewImage, downloadFolders}], nextPageHttp}.
      # Mỗi mục kèm địa chỉ zip 1K-JPG (zip) để tải khi chọn.
      def parse_ambientcg_list(raw)
        data = JSON.parse(raw)
        assets = data.is_a?(Hash) ? data['foundAssets'] : nil
        raise ArgumentError, 'ambientCG trả về dữ liệu không như dự kiến.' unless assets.is_a?(Array)
        items = assets.map do |a|
          next unless a.is_a?(Hash) && a['assetId'].to_s.match?(ID_PATTERN)
          zip = ambientcg_zip(a)
          next unless zip
          { 'id' => a['assetId'], 'name' => (a['displayName'].is_a?(String) ? a['displayName'] : a['assetId'])[0, 80],
            'thumb' => ambientcg_thumb(a), 'zip' => zip }
        end.compact
        { 'items' => items, 'more' => data['nextPageHttp'].is_a?(String) && !data['nextPageHttp'].empty? }
      end

      # Ảnh trong file zip (chỉ đọc mục lục và các ảnh jpg / png ở mức gốc hoặc thư mục con, bỏ ảnh xem trước).
      # Hỗ trợ zip lưu thẳng (0) và nén deflate (8). Trả về [{name, data}].
      def zip_images(bytes)
        bytes = bytes.b
        eocd = bytes.rindex("PK\x05\x06".b)
        raise ArgumentError, 'File tải về không phải zip.' unless eocd && eocd + 22 <= bytes.bytesize
        count, _size, offset = bytes[eocd + 10, 10].unpack('vVV')
        out = []
        count.times do
          raise ArgumentError, 'File zip hỏng.' unless bytes[offset, 4] == "PK\x01\x02".b
          method, = bytes[offset + 10, 2].unpack('v')
          csize, usize, nlen, xlen, clen = bytes[offset + 20, 14].unpack('VVvvv')
          local, = bytes[offset + 42, 4].unpack('V')
          name = bytes[offset + 46, nlen].force_encoding(Encoding::UTF_8)
          offset += 46 + nlen + xlen + clen
          base = File.basename(name)
          next unless base.match?(IMAGE_EXT) && !base.downcase.include?('preview') && usize <= FILE_MAX_BYTES
          raise ArgumentError, 'File zip hỏng.' unless bytes[local, 4] == "PK\x03\x04".b
          lnlen, lxlen = bytes[local + 26, 4].unpack('vv')
          packed = bytes[local + 30 + lnlen + lxlen, csize]
          data = case method
                 when 0 then packed
                 when 8 then Zlib::Inflate.new(-Zlib::MAX_WBITS).inflate(packed)
                 else next
                 end
          out << { 'name' => base, 'data' => data } if data && data.bytesize == usize
        end
        out
      end

      # Thư mục cache: %APPDATA%/VGD/RenderLibrary (Windows) hoặc ~/.vgd/RenderLibrary, mỗi vật liệu một thư mục.
      def root
        ENV['VGD_RENDER_LIBRARY_DIR'] ||
          (ENV['APPDATA'] ? File.join(ENV['APPDATA'], 'VGD', 'RenderLibrary') : File.join(Dir.home, '.vgd', 'RenderLibrary'))
      end

      def cache_dir(source, id)
        raise ArgumentError, 'Mã vật liệu không hợp lệ.' unless SOURCES.include?(source) && id.to_s.match?(ID_PATTERN)
        File.join(root, source, id)
      end

      # Ảnh đã có trong cache: [{name, data}] (rỗng nếu chưa tải).
      def cached(source, id)
        dir = cache_dir(source, id)
        return [] unless File.directory?(dir)
        Dir.children(dir).sort.select { |n| n.match?(IMAGE_EXT) }.map { |n| { 'name' => n, 'data' => File.binread(File.join(dir, n)) } }
      end

      # Ghi bộ ảnh vào cache (file tạm rồi đổi tên: không để lại file dở).
      def store(source, id, files)
        dir = cache_dir(source, id)
        FileUtils.mkdir_p(dir)
        files.each do |f|
          name = File.basename(f['name'].to_s)
          next unless name.match?(IMAGE_EXT)
          path = File.join(dir, name)
          File.binwrite("#{path}.part", f['data'])
          File.rename("#{path}.part", path)
        end
        cached(source, id)
      end

      # Mô hình đã có trong cache: [{name (đường dẫn tương đối), data}] (rỗng nếu chưa tải đủ: không có file .gltf).
      def cached_model(id)
        dir = cache_dir('polyhaven_model', id)
        return [] unless File.directory?(dir)
        files = Dir.glob('**/*', base: dir).sort.select { |n| model_path?(n) && File.file?(File.join(dir, n)) }
        return [] unless files.any? { |n| n.downcase.end_with?('.gltf') && !n.include?('/') }
        files.map { |n| { 'name' => n, 'data' => File.binread(File.join(dir, n)) } }
      end

      # Ghi các file của mô hình vào cache, giữ đường dẫn tương đối; file .gltf ghi sau cùng (có nó là đã tải đủ).
      def store_model(id, files)
        dir = cache_dir('polyhaven_model', id)
        files.sort_by { |f| f['name'].to_s.downcase.end_with?('.gltf') ? 1 : 0 }.each do |f|
          raise ArgumentError, 'Tên file mô hình không hợp lệ.' unless model_path?(f['name'])
          path = File.join(dir, f['name'])
          FileUtils.mkdir_p(File.dirname(path))
          File.binwrite("#{path}.part", f['data'])
          File.rename("#{path}.part", path)
        end
        cached_model(id)
      end

      # Một file .gltf tự chứa (buffer và ảnh thành data URI) từ các file của mô hình, để giao diện đọc không cần mạng
      # hay đường dẫn trên máy. Thiếu file đi kèm thì báo lỗi.
      def embed_gltf(files)
        main = files.find { |f| f['name'].to_s.downcase.end_with?('.gltf') && !f['name'].include?('/') }
        raise ArgumentError, 'thiếu file .gltf.' unless main
        raise ArgumentError, 'mô hình quá lớn.' if files.sum { |f| f['data'].bytesize } > MODEL_MAX_BYTES
        gltf = JSON.parse(main['data'].dup.force_encoding(Encoding::UTF_8))
        raise ArgumentError, 'file .gltf không đúng khuôn.' unless gltf.is_a?(Hash)
        by_name = files.to_h { |f| [f['name'], f['data']] }
        %w[buffers images].each do |key|
          next unless gltf[key].is_a?(Array)
          gltf[key].each do |item|
            next unless item.is_a?(Hash) && item['uri'].is_a?(String) && !item['uri'].start_with?('data:')
            path = item['uri'].gsub(/%([0-9A-Fa-f]{2})/) { Regexp.last_match(1).hex.chr }.sub(%r{\A\./}, '')
            data = by_name[path]
            raise ArgumentError, "thiếu file #{path[0, 60]}." unless data
            type = if key == 'buffers' then 'application/octet-stream'
                   elsif path.downcase.end_with?('.png') then 'image/png'
                   else 'image/jpeg'
                   end
            item['uri'] = "data:#{type};base64,#{[data].pack('m0')}"
          end
        end
        JSON.generate(gltf)
      end

      # Data URL của một ảnh (giao diện đọc như ảnh người dùng chọn).
      def data_url(file)
        name = file['name'].to_s.downcase
        type = if name.end_with?('.png') then 'png'
               elsif name.end_with?('.hdr') then 'vnd.radiance'
               else 'jpeg'
               end
        "data:image/#{type};base64,#{[file['data']].pack('m0')}"
      end

      private

      def ambientcg_zip(asset)
        folders = asset['downloadFolders']
        downloads = folders.is_a?(Hash) && folders['default'].is_a?(Hash) ? folders['default'].dig('downloadFiletypeCategories', 'zip', 'downloads') : nil
        return nil unless downloads.is_a?(Array)
        pick = downloads.find { |d| d.is_a?(Hash) && d['attribute'].to_s.casecmp('1K-JPG').zero? } ||
               downloads.find { |d| d.is_a?(Hash) && d['attribute'].to_s.match?(/\A(1K|2K)-(JPG|PNG)\z/i) }
        url = pick && (pick['fullDownloadPath'] || pick['downloadLink'])
        url.is_a?(String) && allowed_url?(url) ? url : nil
      end

      def ambientcg_thumb(asset)
        preview = asset['previewImage']
        return nil unless preview.is_a?(Hash)
        url = preview.keys.sort.find { |k| k.to_s.start_with?('256') }.then { |k| k && preview[k] } || preview.values.first
        url.is_a?(String) && url.start_with?('https://') ? url : nil
      end
    end
  end
end
