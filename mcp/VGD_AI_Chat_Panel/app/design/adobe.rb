# encoding: UTF-8
require File.join(__dir__, 'chung.rb')

module VGD
  module OfficeLink
    # Illustrator, Photoshop đang mở. Hai phần mềm nhận mã ExtendScript qua COM (DoJavaScript), nên mỗi lần gọi gửi đúng một đoạn mã viết sẵn trong thư mục này kèm tham số dạng dữ liệu.
    # Mã đó không nhận mã của bot: chỉ có các việc khai trong JOBS.
    class Adobe < Drawing
      # File đang mở, theo lời phần mềm
      Opened = Struct.new(:name, :path, :clean, :front)

      private

      # Tên hai phần mềm để dưới dạng hằng trong lớp con: SCRIPT là tệp .jsx, TOOL là đầu tên công cụ
      def script
        @script ||= %W[adobe_chung.jsx #{self.class::SCRIPT}].map { |name| File.read(File.join(__dir__, name), encoding: 'UTF-8') }.join("\n").gsub(/[^\x00-\x7f]/) { |char| escaped(char) }
      end

      def escaped(char)
        char.encode('UTF-16BE').unpack('n*').map { |unit| format('\\u%04x', unit) }.join
      end

      # Chạy một việc trong phần mềm. doc: file nhắm tới
      def js(name, want = {}, doc = nil)
        which = doc && { 'ten' => doc.name, 'duong_dan' => doc.path }
        said = @app.DoJavaScript("#{script}\nmain(#{[name, want, which].map { |one| JSON.generate(one, ascii_only: true) }.join(', ')});").to_s
        found = JSON.parse(said)
        raise No, found['loi'] if found.key?('loi')

        found['duoc']
      rescue JSON::ParserError
        raise No, "#{label} trả lời không đúng dạng: #{said.to_s[0, 200]}"
      end

      def run(name, args)
        case name.sub(/\A#{self.class::TOOL}_/, '')
        when 'app_open' then opened(args['duong_dan'])
        when 'app_path' then { 'tep' => (doc = file(args, true)).path.tr('\\', '/'), 'chua_luu' => !doc.clean }
        when 'app_save' then saved(file(args, true), args)
        when 'info' then (doc = file(args, false)) && state(doc).merge(tidied(js('info', args.slice('font'), doc)))
        when 'read' then read(file(args, false), args)
        when 'view' then { 'anh' => (doc = file(args, false)) && picture_of { |path| js('view', args.slice('trang', 'hinh', 'lop', 'vung').merge('tep' => script_path(path)), doc) }, 'kieu' => 'image/png' }
        when 'edit' then change(args)
        end
      end

      def listed(found)
        found.map { |one| Opened.new(one['ten'], one['duong_dan'], one['sach'], one['dang_dung']) }
      end

      def files
        listed(js('files'))
      end

      def active
        files.find(&:front)
      end

      def title(doc)
        doc.name
      end

      def full(doc)
        doc.path
      end

      def state(doc)
        { 'tep' => doc.path.empty? ? "#{doc.name} (chưa lưu lần nào)" : doc.path.tr('\\', '/'), 'chua_luu' => !doc.clean }
      end

      # Trong ExtendScript dấu % ở đường dẫn là mã URL
      def script_path(path)
        path.tr('\\', '/').gsub('%', '%25')
      end

      def opened(path)
        list = if path.to_s.empty? then js('create')
               elsif (doc = files.find { |one| plain(one.path) == plain(path) }) then return state(doc).merge(tidied(js('info', {}, doc)))
               else js('open', 'duong_dan' => script_path(path))
               end
        doc = listed(list).find(&:front)
        raise No, "#{label} không mở được file này." unless doc

        state(doc).merge(tidied(js('info', {}, doc)))
      end

      def tidied(found)
        found['dang_chon'] = Array(found['dang_chon'].is_a?(Hash) ? [found['dang_chon']] : found['dang_chon']).map { |one| line(one) }
        found.reject { |_, value| value.nil? || value == [] }
      end

      # Một dòng cho mỗi hình, mỗi lớp
      def line(one)
        x, y, wide, high = one['khung'].map { |value| round(value) }
        text = "#{'  ' * one['cap'].to_i}#{one['ma']} #{one['loai']}"
        text += " \"#{one['ten']}\"" unless one['ten'].to_s.empty?
        text += " x #{x} y #{y} rộng #{wide} cao #{high}"
        if one['chu']
          text += ", ghi \"#{Fonts.from(one['chu'], one['font'].to_s).tr("\r\x03", "\n\n")[0, 200]}\", font #{one['font'].to_s.empty? ? 'nhiều kiểu' : "#{one['font']} #{one['kieu']}".strip} #{round(one['co'])} #{self.class::SIZE}"
          text += ", chân chữ #{one['chan'].map { |value| round(value) }.join(', ')}" if one['chan']
        end
        text += ", #{one['con']} hình con" if one['con']
        text += ', khoá' if one['khoa']
        text += ', ẩn' if one['an']
        text += ", độ đục #{one['do_mo']}%" if one['do_mo']
        text += ", hoà trộn #{one['hoa_tron']}" if one['hoa_tron']
        text += ', kẹp vào lớp dưới' if one['kep']
        text += ", lớp #{one['lop']}" if one['lop']
        text += ", màu #{one['mau']}" unless one['mau'].to_s.empty?
        text += ", viền #{one['vien']}" if one['vien']
        text
      end

      # Chữ ở cả ba bảng mã, để phần mã trong phần mềm chọn theo font. nil là font kiểu đó không ghi được
      def codes(text)
        text = text.to_s.gsub(/\r\n?/, "\n").tr("\n", "\r")
        { 'thuong' => 'Arial', 'vni' => 'VNI-Times', 'tcvn' => '.VnTime' }.transform_values do |font|
          Fonts.to(text, font)
        rescue Fonts::Missing
          nil
        end
      end

      def paint_value(text)
        kind, *parts = paint(text)
        kind ? { kind.to_s => parts } : { 'none' => true }
      end

      def ready(one)
        one = one.dup
        %w[mau vien].each { |name| one[name] = paint_value(one[name]) if one[name] }
        one['chu'] = codes(one['chu']) if one['chu']
        one['duong'] = Paths.read(one['duong']).map { |path| { 'dau' => path.start, 'doan' => path.steps, 'kin' => path.closed == true } } if one['duong']
        one['duong_dan'] = script_path(one['duong_dan']) if one['duong_dan']
        one
      end

      def change(args)
        doc = file(args, true)
        jobs = args['cac_viec']
        raise No, 'cac_viec phải là danh sách, mỗi mục có viec.' unless jobs.is_a?(Array) && jobs.any? && jobs.all? { |one| one.is_a?(Hash) }

        # Màu, đường sai thì báo trước khi đụng vào file
        jobs = jobs.each_with_index.map do |one, i|
          ready(one)
        rescue No => e
          raise No, "Việc #{i + 1} (#{one['viec']}) viết chưa đúng: #{e.message} Chưa sửa gì."
        end
        keep(doc)
        done = js('edit', { 'cac_viec' => jobs }.merge(args.slice('trang')), doc)
        wrong = done['hong']
        raise No, "Việc #{wrong['so']} (#{wrong['viec']}) chưa làm được: #{wrong['loi']} #{wrong['so'] == 1 ? 'Các việc sau chưa làm.' : "Đã làm xong #{wrong['so'] - 1} việc trước đó, đừng làm lại."}" if wrong

        { 'tep' => doc.name, 'ket_qua' => done['ket_qua'] }
      end

      def read(doc, args)
        want = args.slice('trang', 'lop', 'tim', 'hinh', 'tu')
        want['tim_ma'] = codes(args['tim']) unless args['tim'].to_s.empty?
        found = js('read', want.reject { |_, value| value.to_s.empty? }, doc)
        rest = found.delete('tiep')
        name = found.key?('hinh') ? 'hinh' : 'lop'
        found[name] = found[name].map { |one| line(one) }
        found['con_lai'] = "chưa hết, đọc tiếp với tu: #{rest}" if rest
        found
      end

      # Phần mềm tự đặt lại tên khi xuất, nên cho nó xuất vào thư mục tạm trống rồi lấy tệp ra
      def exported(doc, path, args)
        require 'tmpdir'
        kind = File.extname(path).downcase
        folder = Dir.mktmpdir('vgd_').tr('\\', '/')
        said = js('output', args.slice('trang', 'thanh_net', 'dpi', 'doi_cu', 'rong').merge('duoi' => kind, 'thu_muc' => script_path(folder)), doc)
        made = Dir.children(folder, encoding: 'UTF-8').reject { |name| name.start_with?('ban_chep') }.map { |name| File.join(folder, name) }.select { |file| File.extname(file).downcase == kind && File.size?(file) }
        raise No, "#{label} không xuất ra được file #{kind}." if made.empty?

        swapped(path) { |fresh| FileUtils.cp(made.min, fresh) }
        said
      ensure
        FileUtils.rm_rf(folder) if folder
      end
    end

    class Illustrator < Adobe
      ID = 'Illustrator.Application'.freeze
      EXE = 'Illustrator.exe'.freeze
      NUMBERS = (15..45).freeze
      KIND = '.ai'.freeze
      SCRIPT = 'illustrator.jsx'.freeze
      TOOL = 'illus'.freeze
      SIZE = 'pt'.freeze

      def label
        'Illustrator'
      end

      private

      def saved(doc, args)
        path = args['duong_dan'].to_s
        if path.empty? || plain(path) == plain(doc.path)
          raise No, 'file đang mở không phải .ai. Ghi duong_dan là tên .ai mới, hoặc đuôi muốn xuất.' unless doc.path.downcase.end_with?('.ai')

          js('save', {}, doc)
          return { 'da_luu' => doc.path.tr('\\', '/') }
        end
        if File.extname(path).downcase == '.ai' && args['thanh_net'] != true
          js('save_as', args.slice('doi_cu').merge('duong_dan' => script_path(path)), doc)
          return { 'da_luu' => there(path), 'cua_so' => "cửa sổ giờ đang mở #{File.basename(path)}, file trước đó vẫn còn trên đĩa" }
        end
        said = exported(doc, path, args)
        said.merge!('chu' => args['thanh_net'] == true ? 'chữ trong file xuất ra là nét' : 'chữ vẫn là chữ, máy mở file phải có font đó') unless said.delete('anh')
        { 'da_luu' => there(path) }.merge(said)
      end
    end

    class Photoshop < Adobe
      ID = 'Photoshop.Application'.freeze
      EXE = 'Photoshop.exe'.freeze
      # Photoshop đánh số gấp mười: 260 là bản 2025
      NUMBERS = (120..400).step(10).freeze
      KIND = '.psd'.freeze
      SCRIPT = 'photoshop.jsx'.freeze
      TOOL = 'ps'.freeze
      SIZE = 'px'.freeze

      def label
        'Photoshop'
      end

      private

      def saved(doc, args)
        path = args['duong_dan'].to_s
        if path.empty? || plain(path) == plain(doc.path)
          raise No, 'file đang mở không phải .psd, .psb, .tif. Ghi duong_dan để lưu ra file mới, khỏi mất ảnh gốc.' unless doc.path =~ /\.(?:psd|psb|tiff?)\z/i

          js('save', {}, doc)
          return { 'da_luu' => doc.path.tr('\\', '/') }
        end
        said = exported(doc, path, args)
        { 'da_luu' => there(path) }.merge(said)
      end
    end
  end
end
