# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Tệp người dùng gửi kèm tin nhắn. Trang gửi tệp sang từng khúc, ở đây lấy chữ ra một lần rồi giữ trong thư mục tạm,
    # bot đọc dần bằng công cụ user_file nên cả ba hãng đọc được như nhau. Tệp mất khi đóng SketchUp, tệp gốc của người dùng không bị đụng tới.
    module Attachments
      class BadFile < StandardError; end

      # Khớp với files.js. pdf và chu: trang đã lấy chữ sẵn. su: chỉ SketchUp hoặc LayOut mở được
      KINDS = { 'pdf' => 'PDF', 'docx' => 'Word', 'xlsx' => 'Excel', 'pptx' => 'PowerPoint', 'chu' => 'chữ', 'dxf' => 'bản vẽ DXF', 'su' => 'mô hình, bản vẽ' }.freeze
      LIMIT = 30_000_000
      # Dài hơn chừng này ký tự thì nhắc người dùng trước khi gửi
      LONG = 60_000
      # Ghi chú hiện dưới tên tệp cho người dùng, và cách bot mở tệp
      OPEN = 'model.import(duong_dan, false)'.freeze
      HOW = { 'skp' => 'model.definitions.load(duong_dan), rồi add_instance vào chỗ cần', 'layout' => 'Layout::Document.open(duong_dan), xem guide layout trước' }.freeze

      class << self
        # slot: tep là tệp gốc, chu là các trang chữ mà trang đã lấy ra (JSON)
        def receive(id, slot, data)
          file = coming(id, slot)
          bytes = data.to_s.unpack1('m')
          raise BadFile, 'Tệp quá lớn.' if File.size?(file).to_i + bytes.bytesize > LIMIT * 2

          File.open(file, 'ab') { |f| f.write(bytes) }
        end

        def drop(id)
          %w[tep chu].each { |slot| FileUtils.rm_f(coming(id, slot)) }
        end

        # Nhận xong hết các khúc: lấy chữ ra, trả thông tin để hiện trong ô nhắn và gửi kèm tin
        # total: số trang thật của PDF, khi trang chỉ lấy chữ của phần đầu
        def finish(id, name, kind, total = nil)
          raise BadFile, 'Khung chat không nhận loại tệp này.' unless KINDS.key?(kind)

          name = name.to_s.scrub('').gsub(/[\r\n\t"<>\[\]]/, ' ').strip[0, 120]
          ending = File.extname(name).delete('.').downcase[/\A[a-z0-9]{1,8}\z/] || 'txt'
          tep = next_name(ending)
          raw = coming(id, 'tep')
          FileUtils.mv(raw, mine(tep)) if File.file?(raw)
          entry = { 'tep' => tep, 'ten' => name, 'loai' => kind }.merge(contents(tep, kind, id))
          entry['tong'] = total.to_i if kind == 'pdf' && total.to_i.positive?
          File.write("#{mine(tep)}.json", JSON.generate(entry), encoding: 'UTF-8')
          entry.reject { |k, _| k == 'phan' || k == 'hinh' }.merge('note' => note(entry), 'long' => entry['dai'] > LONG)
        rescue Office::BadFile => e
          raise BadFile, e.message
        ensure
          drop(id)
        end

        def path(tep)
          Store.run_file(tep)
        end

        # nil là không có, hoặc đã mất vì SketchUp đóng
        def find(tep)
          tep = File.basename(tep.to_s)
          Store.read_json(Store.run_file("#{tep}.json")) if tep.start_with?('tep_')
        end

        # Dòng báo cho bot trong tin nhắn
        def line(entry)
          "[Tệp người dùng gửi, đọc bằng user_file: tep=#{entry['tep']}, tên \"#{entry['ten']}\", #{note(entry)}]"
        end

        def note(entry)
          parts = entry['phan'].to_a.size
          count = { 'pdf' => 'trang', 'xlsx' => 'sheet', 'pptx' => 'trang' }[entry['loai']]
          pictures = entry['hinh'].to_a.size
          [KINDS[entry['loai']], ("#{entry['tong'] || parts} #{count}" if count), ("#{pictures} hình" if pictures.positive?),
           (entry['loai'] == 'su' ? 'phải nhập vào SketchUp mới xem được' : "#{thousands(entry['dai'])} ký tự")].compact.join(', ') +
            (entry['loai'] == 'pdf' && entry['dai'] < parts * 20 ? ', gần như không có chữ, phải xem bằng hình' : '')
        end

        def thousands(number)
          number.to_s.reverse.scan(/\d{1,3}/).join('.').reverse
        end

        private

        def mine(tep)
          File.join(Store.run_dir, tep)
        end

        def coming(id, slot)
          raise BadFile, 'Mã tệp không đúng.' unless id.to_s =~ /\A\h{8}\z/ && %w[tep chu].include?(slot)

          File.join(Store.run_dir, "nhan_#{id}.#{slot}")
        end

        def next_name(ending)
          # Tên ghi rõ nơi gửi, để không trùng với tệp gửi ở SketchUp
          head = Shared.app == 'su' ? 'tep_' : "tep_#{Shared.app}_"
          number = Dir.glob("#{head}*", base: Store.run_dir).map { |f| f[/\A#{head}(\d+)/, 1].to_i }.max.to_i + 1
          "#{head}#{number}.#{ending}"
        end

        def contents(tep, kind, id)
          found = case kind
                  when 'docx', 'xlsx', 'pptx' then Office.read(path(tep), kind)
                  when 'pdf', 'chu' then { 'phan' => sent_pages(id) }
                  when 'dxf' then { 'phan' => [{ 'ten' => 'Tóm tắt', 'chu' => Dxf.summary(sent_pages(id).map { |p| p['chu'] }.join) || raise(BadFile, 'Không đọc được DXF này. Lưu lại thành DXF dạng chữ (ASCII).') }] }
                  else { 'phan' => [] }
                  end
          found.merge('dai' => found['phan'].sum { |p| p['chu'].size })
        end

        def sent_pages(id)
          file = coming(id, 'chu')
          pages = JSON.parse(File.read(file, encoding: 'UTF-8').scrub)
          pages.map { |p| { 'ten' => p['ten'].to_s, 'chu' => p['chu'].to_s } }
        rescue SystemCallError, JSON::ParserError
          raise BadFile, 'Chưa nhận đủ tệp, thêm lại giúp em.'
        end
      end
    end
  end
end
