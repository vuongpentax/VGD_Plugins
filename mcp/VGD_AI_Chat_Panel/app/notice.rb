# encoding: UTF-8

module VGD
  module AiChat
    # Thông báo của Windows ở góc màn hình: bot cần cho phép, làm xong hết các tin, hoặc gặp lỗi. Đặt chồng lên Panel, sau QueueRoom.
    # Ở đây chỉ quyết có gì để báo; cửa sổ (window/ThongBao.cs) lo việc hiện, và bỏ qua khi người dùng đang nhìn khung chat.
    # Thông báo không có nút cho phép: bấm vào chỉ mở đúng đoạn chat, đọc câu hỏi rồi bấm ở đó.
    module Notice
      LENGTH = 160
      TITLES = { 'hoi' => 'Bot đang chờ anh/chị cho phép', 'xong' => 'Bot đã làm xong', 'loi' => 'Bot gặp lỗi, việc chưa xong' }.freeze

      # Claude bên ngoài đang chờ cho phép (su_side.rb)
      def notice_outside(what)
        send_notice('hoi', "Claude bên ngoài: #{what}")
      end

      private

      def ask(kinds, files, detail, place = nil, &done)
        before = @question_id
        super
        return if @question_id == before || !@questions.key?(@question_id)

        where = place.to_h.values_at('app', 'file').compact.reject(&:empty?).join(', ')
        names = files.to_a.map { |file| File.basename(file.to_s) }.first(3).join(', ')
        send_notice('hoi', [title, [kinds.join(', '), where, names].reject(&:empty?).join('. ')].join("\n"))
      end

      def over
        by_phone = @by_phone
        super
        # Lỗi lúc vừa bắt đầu được ghi ngay sau chỗ này, và tin chờ có thể vừa bị giữ, nên xét ở nhịp sau
        UI.start_timer(0, false) { turn_notice } unless @stopped || by_phone
      end

      def turn_notice
        return if busy? || moving?

        last = @work.data['log'].reverse.find { |line| line['role'] == (@failed ? 'error' : 'assistant') }
        send_notice(@failed ? 'loi' : 'xong', [title, plain(last.to_h['text'])].reject(&:empty?).join("\n"))
      end

      # Câu trả lời viết bằng Markdown, thông báo chỉ hiện chữ trơn
      def plain(text)
        text.to_s.gsub(/\[([^\]]*)\]\([^)]*\)/, '\1').gsub(/\*\*|`|^\s*#+\s*/, '')
      end

      # room: bấm vào thì mở đoạn chat nào
      def send_notice(kind, text, room = @id)
        lines = text.lines.map { |line| line.strip.gsub(/\s+/, ' ') }.reject(&:empty?)
        said = lines.join("\n")
        said = "#{said[0, LENGTH - 1]}…" if said.size > LENGTH
        @on_notice&.call('loai' => kind, 'tua' => TITLES[kind], 'chu' => said, 'doan' => room || @id, 'nhin' => shown? && !@dock.folded?)
      end
    end

    Panel.prepend(Notice)
  end
end
