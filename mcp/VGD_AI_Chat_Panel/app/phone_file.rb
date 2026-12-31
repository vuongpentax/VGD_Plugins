# encoding: UTF-8

module VGD
  module AiChat
    # Lấy file từ điện thoại: /gui, và nút hiện ra khi việc vừa xong có file. File đi đúng một chỗ: khung chat với tài khoản đã ghép. Nặng quá mức của Telegram thì chép vào Google Drive trên máy.
    # Không bao giờ tự gửi, kể cả ở Toàn quyền: lần nào cũng phải có người bấm đúng tên file. Bot không có công cụ nào gọi được phần này. Gửi cho khách là việc người dùng tự làm.
    class Phone
      # File gốc thì nhờ bot xuất ra dạng nào để đưa khách
      PICTURES_OF = %w[skp max fbx obj 3ds stl dae kmz psd].freeze
      EXPORT = 'Xuất %s ra %s để gửi khách: ghi thành file mới nằm cạnh file gốc, tên chưa có, không đè file nào, không sửa và không lưu file gốc. Xong thì ghi đường dẫn đầy đủ của file mới.'.freeze
      # Nặng hơn chừng này thì báo đang gửi, vì phải chờ
      SLOW = 3_000_000

      # Việc vừa xong có file: đưa nút, không gửi gì. Không có thì thôi
      def offer_made(room, files = nil)
        return unless on?

        files = (files ? Courier.sorted(files.select { |file| Courier.refuse(file).nil? }) : room.phone_made)
        file_menu(room, files, files.size > 1 ? 'Việc vừa xong có mấy file này' : 'Việc vừa xong có file này') if files.any?
      end

      # Đang gửi dở thì khung chat đừng tắt để cập nhật
      def sending?
        @sending.to_i.positive?
      end

      private

      # words: tên file cần tìm, hoặc một thư mục để chép file nặng vào
      def send_menu(words)
        folder = Places.find(words) unless words.empty?
        return choose_drive(folder['path']) if folder && folder['folder']

        here = room
        unless words.empty?
          files = find_files(words, Courier::KINDS)
          return say("Không thấy file nào tên có \"#{words}\" trong thư mục dự án và quanh các file đã làm.") if files.empty?

          return file_menu(here, files, "File có \"#{words}\"")
        end
        made = here.phone_made
        return file_menu(here, made, 'Việc vừa xong làm ra') if made.any?

        files = Courier.sorted(Courier.near(here.phone_folders).select { |file| Courier.refuse(file).nil? }.max_by(Courier::MANY) { |file| File.mtime(file) })
        return say('Chưa thấy file nào trong thư mục dự án. Nhắn /gui rồi tên file để tìm.') if files.empty?

        file_menu(here, files, 'File mới nhất trong thư mục dự án')
      rescue SystemCallError
        say('Chưa đọc được thư mục dự án, thử lại sau.')
      end

      def file_menu(here, files, title)
        keys = files.each_with_index.map { |file, i| ["f#{i}", file] }.to_h
        done = files.reject { |file| Courier.source?(file) }
        choices = keys.transform_values { |file| "#{File.basename(file)}, #{weight(file)}#{' (file gốc)' if Courier.source?(file)}" }
        choices['het'] = "Gửi hết #{done.size} file#{', trừ file gốc' if done.size < files.size}" if done.size > 1
        lines = files.map { |file| "#{File.basename(file)}: #{File.dirname(file)}" }.first(Courier::MANY)
        html = [bold("#{title}. Bấm để gửi về đây"), *lines.map { |line| "• #{safe(PhoneLink::Words.short(line, 200))}" }].join("\n")
        page = { html: html, choices: choices, wide: 1 }
        menu('gui', page) do |key|
          step, name = key.split('!', 2)
          file = keys[name || step]
          case step
          when 'het' then done.each { |one| send_out(here, one) }
          when 'goc' then send_out(here, file)
          when 'xuat' then say(ask_export(here, file))
          when 've' then nil
          else
            next source_page(file, step) if Courier.source?(file)

            send_out(here, file)
          end
          name || step == 've' ? page : nil
        end
      end

      def source_page(file, key)
        { html: "#{bold("#{File.basename(file)} là file gốc")}\nAi có nó cũng mở ra sửa được. Đưa khách thì nên xuất #{export_kind(file)}.", choices: { "xuat!#{key}" => "Nhờ bot xuất #{export_kind(file)}", "goc!#{key}" => 'Gửi file gốc', 've' => 'Quay lại' }, wide: 1 }
      end

      def export_kind(file)
        PICTURES_OF.include?(Courier.kind(file)) ? 'ảnh PNG' : 'PDF'
      end

      def ask_export(here, file)
        here.queue_from_phone(format(EXPORT, "\"#{file}\"", export_kind(file)), []) ? "Đã nhờ bot xuất #{export_kind(file)} từ #{File.basename(file)}. Xong sẽ có nút gửi." : 'Còn nhiều tin đang chờ quá, chờ làm bớt rồi bấm lại.'
      end

      def weight(file)
        "#{Stash.human(File.size(file))}#{', qua Drive' if Courier.heavy?(file)}"
      rescue SystemCallError
        'không còn'
      end

      # ---- gửi

      def send_out(here, file)
        why = Courier.refuse(file)
        return say("#{File.basename(file)}: #{why}.") if why
        return to_drive(file) if Courier.heavy?(file)

        name, size = File.basename(file), File.size(file)
        say("Đang gửi #{name}, #{Stash.human(size)}.", silent: true) if size > SLOW
        at = File.mtime(file)
        words = "#{name}, lưu lúc #{Quota.clock(at.to_i)}#{'. File đang mở còn chỗ sửa chưa lưu, bản này chưa có chỗ đó' if here.phone_unsaved?(file)}"
        @sending = @sending.to_i + 1
        # Đọc file ở luồng gửi, để file nặng hay file Drive chưa tải về không làm khung chat đứng lại
        send_file(name, 'application/octet-stream', -> { File.binread(file) }, 'sendDocument', 'document', 'caption' => PhoneLink::Words.short(words, 900), 'disable_content_type_detection' => 'true') do |error|
          @sending -= 1
          next if error.nil?
          next to_drive(file) if error.is_a?(PhoneLink::Telegram::Refused) && error.code == 413

          say(error.is_a?(SystemCallError) ? "Chưa gửi được #{name}: phần mềm khác đang giữ file, hoặc file vừa bị dời. Đóng file đó rồi bấm lại." : "Chưa gửi được #{name}, mạng ở máy tính có thể đang yếu. Bấm lại để gửi lần nữa.")
        end
      end

      def to_drive(file)
        name = File.basename(file)
        base = Courier.drive
        return ask_drive(file) unless base

        say("#{name} nặng #{Stash.human(File.size(file))}, quá mức 50 MB của Telegram. Đang chép vào #{Courier.inside(base)}.", silent: true)
        Courier.copy(file, base) do |said|
          next unless on?
          next say("Chưa chép được #{name}: #{said['loi']}.") if said['loi']

          made = File.basename(said['tep'])
          drive = Courier.sure.any? { |root| said['tep'].downcase.start_with?("#{root.downcase}/") }
          say("#{said['san'] ? "#{made} đã có sẵn đúng bản này trong #{Courier::FOLDER}." : "Đã chép #{made} vào #{Courier.inside(base)}."} " \
              "#{drive ? "Google Drive trên máy sẽ tự đẩy lên, file nặng thì mất một lúc. Thấy file trong app Drive, thư mục #{Courier::FOLDER}, thì lấy link gửi khách được." : "Thư mục này có tự lên Google Drive hay không thì khung chat không biết chắc."} Chưa chia sẻ cho ai.")
        end
      end

      # Không thấy Drive, hoặc máy có hơn một: người dùng chọn, từ đó về sau nhớ
      def ask_drive(file = nil)
        @for_drive = file
        folders = Courier.choices
        keys = folders.first(6).each_with_index.map { |folder, i| ["d#{i}", folder] }.to_h
        why = Courier.sure.size > 1 ? 'Máy này có hơn một Google Drive' : 'Chưa chắc Google Drive nằm ở đâu trên máy này'
        help = 'Chọn chỗ khác: nhắn /gui rồi đường dẫn thư mục, ví dụ /gui D:\\My Drive'
        return say("#{"#{File.basename(file)} nặng quá mức của Telegram. " if file}#{why}. #{help}") if keys.empty?

        menu('drive', html: "#{bold("#{why}. Chép file nặng vào đâu?")}\n#{safe(help)}", choices: keys.merge('0' => 'Thôi')) do |key|
          next (@for_drive = nil) || 'Đã thôi' if key == '0'

          choose_drive(keys[key])
          "Đã chọn #{keys[key]}"
        end
      end

      def choose_drive(folder)
        Courier.choose(folder)
        file, @for_drive = @for_drive, nil
        say("Từ giờ file quá 50 MB sẽ được chép vào #{Courier.inside(Courier.drive || folder)}.")
        show
        to_drive(file) if file
      end
    end
  end
end
