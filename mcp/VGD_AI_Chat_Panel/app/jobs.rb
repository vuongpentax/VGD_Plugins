# encoding: UTF-8

module VGD
  module AiChat
    # Bảng chia việc của bot điều phối: một công trình chia thành nhiều việc, mỗi việc một bot, một phần mềm.
    # Lớp này chỉ giữ bảng và xét luật: ai chờ ai, phiếu số liệu đủ chưa, việc nào tới lượt. Chạy các bot thì ở jobs_room.rb.
    # Bảng là một Hash nằm trong đoạn chat của bot điều phối (bang), nên tắt mở lại vẫn còn.
    class Jobs
      # ---- ba lựa chọn, đổi ở đây
      # Bao nhiêu bot làm cùng lúc
      TOGETHER = 2
      # Phiếu số liệu giao thẳng cho việc sau; true là dừng lại chờ người dùng xem phiếu rồi bấm Chạy tiếp
      SHOW_SHEET = false
      # Model của các bot làm việc, dạng "hãng:model"; nil là cùng model đang chọn
      MODEL = nil

      MOST = 8
      NUMBERS = 60
      FILES = 10
      WORDS = 300
      # Lệnh giao việc dài tối đa
      ORDER = 4000

      # Lời báo cho bot, để nó sửa rồi gọi lại
      class Bad < StandardError; end

      # duyet: người dùng đã bấm Chạy cho việc này. state: cho (chưa tới lượt), lam, xong, hong, hoi (chờ người dùng trả lời), dung, bo
      OVER = %w[xong bo].freeze
      STUCK = %w[hong hoi dung].freeze

      attr_reader :data

      def initialize(data)
        @data = data
      end

      def self.blank
        { 'id' => SecureRandom.hex(4), 'chay' => false, 'viec' => [] }
      end

      def list
        @data['viec']
      end

      def find(number)
        list.find { |job| job['so'] == number.to_i }
      end

      def running?
        @data['chay'] == true
      end

      def running=(on)
        @data['chay'] = on
      end

      def draft?
        list.any? { |job| job['duyet'] != true && !OVER.include?(job['state']) }
      end

      # Không còn gì để làm hay để chờ
      def over?
        list.any? && list.all? { |job| OVER.include?(job['state']) }
      end

      # Dấu của bảng: bấm Chạy là duyệt đúng bảng đã thấy, bảng vừa đổi thì lần bấm đó không tính
      def stamp
        Digest::MD5.hexdigest(JSON.generate(list.map { |job| job.values_at('so', *CONTENT) }))[0, 8]
      end

      def approve
        list.each { |job| job['duyet'] = true }
      end

      # ---- bot điều phối đưa bảng

      # wanted: danh sách việc bot vừa viết. names: phần mềm dùng được, mã => tên. Khối nhận mã, tên file; trả lý do nếu không rõ là cửa sổ nào
      # Việc không đổi thì giữ nguyên, kể cả đang làm hay đã xong. Việc đã xong mà bot không nhắc tới cũng giữ. Bảng cũ đã xong hết thì bảng mới thay hẳn
      def plan(wanted, names, &unclear)
        fresh = wanted.map { |one| tidy(one.is_a?(Hash) ? one : {}, names, &unclear) }
        raise Bad, "Bảng phải có từ 1 tới #{MOST} việc." unless (1..MOST).cover?(fresh.size)
        raise Bad, 'Số thứ tự các việc (so) bị trùng.' if fresh.map { |job| job['so'] }.uniq.size < fresh.size

        # Bảng cũ đã xong hết: công trình mới, trừ khi việc mới còn cần số của việc cũ
        known = fresh.map { |job| job['so'] }
        linked = fresh.any? { |job| (same = find(job['so'])) && same.values_at(*CONTENT) == job.values_at(*CONTENT) || (job['cho'] - known).any? { |number| find(number) } }
        old = over? && !linked ? [] : list
        found = fresh.map { |job| settle(old.find { |one| one['so'] == job['so'] }, job) }
        kept = old.reject { |one| found.any? { |job| job['so'] == one['so'] } }
        busy = kept.find { |job| job['state'] == 'lam' }
        raise Bad, "Việc #{busy['so']} đang làm mà bảng mới không có. Muốn bỏ thì gọi job_stop trước." if busy

        found += kept.select { |job| job['state'] == 'xong' }
        raise Bad, "Nhiều quá, cả bảng tối đa #{MOST} việc." if found.size > MOST

        check_waits(found)
        @data['viec'] = found.sort_by { |job| job['so'] }
        mark_old
      end

      CONTENT = %w[ten app file lam cho giao].freeze

      # ---- phiếu số liệu

      # said: tham số của job_report. Trả phiếu đã xét, hoặc báo thiếu gì
      def self.sheet(job, said, place)
        rows = said['phieu'].to_a.select { |row| row.is_a?(Hash) }
        raise Bad, "Phiếu dài quá #{NUMBERS} dòng. Ghi bảng dài ra file rồi đưa đường dẫn trong tep." if rows.size > NUMBERS

        rows = rows.map { |row| %w[ten gia_tri don_vi tep mon].map { |key| [key, line(row[key], WORDS)] }.to_h }
        rows.each { |row| row['tep'] = place if row['tep'].empty? }
        blank = rows.select { |row| row['ten'].empty? || row['gia_tri'].empty? || row['don_vi'].empty? }
        raise Bad, "Phiếu có dòng thiếu tên, giá trị hoặc đơn vị: #{blank.map { |row| row['ten'].empty? ? '(chưa có tên)' : row['ten'] }.join(', ')}. Số không có đơn vị thì ghi don_vi là \"không\"." if blank.any?

        lost = job['giao'].reject { |need| rows.any? { |row| plain(row['ten']) == plain(need['ten']) } }
        raise Bad, "Phiếu còn thiếu: #{lost.map { |need| "#{need['ten']} (#{need['don_vi']})" }.join(', ')}. Ghi đúng tên đó. Không lấy được thì báo xong false và nói rõ vì sao." if lost.any?

        wrong = job['giao'].select { |need| rows.any? { |row| plain(row['ten']) == plain(need['ten']) && plain(row['don_vi']) != plain(need['don_vi']) } }
        raise Bad, "Sai đơn vị: #{wrong.map { |need| "#{need['ten']} phải là #{need['don_vi']}" }.join(', ')}. Đổi số ra đúng đơn vị đó." if wrong.any?

        files = said['tep'].to_a.map { |file| file.to_s.strip.tr('\\', '/') }.reject(&:empty?).first(FILES)
        gone = files.reject { |file| File.exist?(file) }
        raise Bad, "Không thấy file: #{gone.join(', ')}. Ghi đúng đường dẫn đầy đủ." if gone.any?

        { 'phieu' => rows, 'tep' => files, 'tom_tat' => line(said['tom_tat'], WORDS) }
      end

      def self.plain(text)
        text.to_s.strip.unicode_normalize(:nfc).downcase.gsub(/\s+/, ' ')
      end

      def self.line(text, most)
        text.to_s.gsub(/\s+/, ' ').strip[0, most]
      end

      # ---- tới lượt ai

      def waits(job)
        job['cho'].map { |number| find(number) }.compact
      end

      # Các việc đủ điều kiện chạy ngay, theo thứ tự, không quá số bot còn trống
      def ready
        return [] unless running?

        free = TOGETHER - list.count { |job| job['state'] == 'lam' }
        return [] unless free.positive?

        list.select { |job| job['state'] == 'cho' && job['duyet'] == true && waits(job).all? { |one| one['state'] == 'xong' } }.first(free)
      end

      # Còn việc đang làm, hoặc sẽ tự làm được mà không cần người dùng
      def moving?
        running? && list.any? { |job| job['state'] == 'lam' || job['state'] == 'cho' && job['duyet'] == true && reachable?(job) }
      end

      def reachable?(job)
        waits(job).all? { |one| one['state'] == 'xong' || one['state'] == 'lam' || one['state'] == 'cho' && one['duyet'] == true && reachable?(one) }
      end

      # Việc xong, nộp phiếu: việc đã làm theo số cũ của nó thì đánh dấu
      def done(job, sheet)
        before = job['phieu_truoc']
        job.merge!(sheet).merge!('state' => 'xong', 'loi' => nil)
        job.delete('cu')
        numbers = ->(rows) { rows.to_a.map { |row| [self.class.plain(row['ten']), row['gia_tri'], row['don_vi']] }.sort }
        mark_old(job['so']) if before && numbers.call(before) != numbers.call(sheet['phieu'])
        job['phieu_truoc'] = sheet['phieu']
      end

      # Làm lại từ đầu hoặc làm nốt: về hàng chờ
      def again(job)
        job.merge!('state' => 'cho', 'loi' => nil)
      end

      # ---- chữ gửi cho bot

      # Số liệu của các việc phải chờ, giao nguyên phiếu
      def handed(job)
        waits(job).map do |one|
          lines = ["Từ việc #{one['so']} (#{one['ten']}):"]
          lines += one['phieu'].to_a.map { |row| "- #{row['ten']}: #{row['gia_tri']}#{" #{row['don_vi']}" unless self.class.plain(row['don_vi']) == 'không'} (#{[row['tep'], row['mon']].reject(&:empty?).join(', ')})" }
          lines += one['tep'].to_a.map { |file| "- File: `#{file}`" }
          lines << "- #{one['tom_tat']}" unless one['tom_tat'].to_s.empty?
          lines.join("\n")
        end.join("\n\n")
      end

      # Bảng đang tới đâu, cho bot điều phối đọc
      def line
        return if list.empty?

        "Bảng chia việc (#{running? ? 'đang chạy' : draft? ? 'chờ người dùng bấm Chạy' : 'không chạy'}): " + list.map { |job| "#{job['so']}. #{job['ten']} [#{Links::NAMES[job['app']]}] #{said(job)}" }.join('; ')
      end

      # Tình trạng một việc, một câu cho người dùng
      def said(job)
        blocked = waits(job).find { |one| (STUCK + ['bo']).include?(one['state']) }
        case job['state']
        when 'xong' then "xong#{', nhưng làm theo số cũ' if job['cu']}"
        when 'bo' then 'đã bỏ'
        when 'lam' then 'đang làm'
        when 'hong' then "hỏng: #{job['loi']}"
        when 'hoi' then "chờ anh/chị trả lời: #{job['loi']}"
        when 'dung' then 'đã dừng'
        else
          return 'chờ anh/chị bấm Chạy' unless job['duyet'] == true
          return "đứng lại vì việc #{blocked['so']} chưa xong" if blocked

          left = waits(job).reject { |one| one['state'] == 'xong' }
          return "chờ #{left.any? { |one| one['giao'].any? } ? 'số liệu của ' : ''}việc #{left.map { |one| one['so'] }.join(', ')}" if left.any?

          job['loi'] || 'tới lượt là làm'
        end
      end

      private

      def tidy(one, names)
        job = { 'so' => one['so'].to_i, 'ten' => self.class.line(one['ten'], 80), 'app' => one['phan_mem'].to_s, 'file' => one['file'].to_s.strip.tr('\\', '/')[0, 300], 'lam' => one['lam'].to_s.strip,
                'cho' => one['cho'].to_a.map(&:to_i).uniq.sort,
                'giao' => one['giao'].to_a.select { |need| need.is_a?(Hash) }.map { |need| { 'ten' => self.class.line(need['ten'], 80), 'don_vi' => self.class.line(need['don_vi'], 30) } } }
        raise Bad, 'Mỗi việc phải có so từ 1 trở lên.' unless job['so'].positive?

        where = "Việc #{job['so']}"
        raise Bad, "#{where} thiếu ten hoặc lam." if job['ten'].empty? || job['lam'].empty?
        raise Bad, "#{where}: lam dài quá #{ORDER} ký tự, chia nhỏ ra." if job['lam'].size > ORDER
        raise Bad, "#{where}: phan_mem \"#{job['app']}\" chưa dùng được. Đang dùng được: #{names.map { |id, name| "#{id} (#{name})" }.join(', ')}. Word, Excel, PowerPoint, app Craft phải được người dùng bật ở nút App." unless names.key?(job['app'])
        raise Bad, "#{where}: giao có dòng thiếu tên hoặc đơn vị. Không có đơn vị thì ghi \"không\"." if job['giao'].any? { |need| need.values.any?(&:empty?) }

        why = yield(job['app'], job['file'])
        raise Bad, "#{where}: #{why}" if why

        job
      end

      def settle(old, job)
        return job.merge('duyet' => false, 'state' => 'cho') unless old
        return old if old.values_at(*CONTENT) == job.values_at(*CONTENT) && !%w[hong bo].include?(old['state'])
        raise Bad, "Việc #{old['so']} đang làm. Muốn nói thêm thì gọi job_tell, muốn đổi hẳn thì job_stop trước." if old['state'] == 'lam'

        job.merge('duyet' => false, 'state' => 'cho', 'phieu_truoc' => old['phieu_truoc']).compact
      end

      def check_waits(found)
        numbers = found.map { |job| job['so'] }
        found.each do |job|
          lost = job['cho'] - numbers
          raise Bad, "Việc #{job['so']} chờ việc #{lost.join(', ')} không có trong bảng." if lost.any?
        end
        done = []
        until done.size == found.size
          step = found.reject { |job| done.include?(job['so']) }.select { |job| (job['cho'] - done).empty? }
          raise Bad, 'Các việc chờ vòng tròn lẫn nhau, không việc nào chạy được.' if step.empty?

          done += step.map { |job| job['so'] }
        end
      end

      # Việc đã xong mà việc nó chờ vừa đổi, hoặc sắp làm lại
      def mark_old(changed = nil)
        list.each do |job|
          next unless job['state'] == 'xong'

          job['cu'] = true if changed ? job['cho'].include?(changed) : waits(job).any? { |one| one['state'] != 'xong' }
        end
      end
    end
  end
end
