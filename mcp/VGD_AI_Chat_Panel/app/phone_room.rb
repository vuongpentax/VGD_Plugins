# encoding: UTF-8

module VGD
  module AiChat
    # Phần của một đoạn chat dính tới điện thoại (phone.rb), đặt chồng lên Panel. Lượt bắt đầu từ điện thoại đi đúng đường của tin gõ ở máy tính:
    # cùng Gate, cùng câu hỏi, cùng model đang chọn. Câu hỏi hiện ở cả hai nơi, bấm nơi nào trước thì tính nơi đó.
    # Lượt nhắn ở máy tính thì ở lại máy tính, trừ khi bot cần hỏi mà không có ai ở máy: câu hỏi qua điện thoại, và phần còn lại của lượt cũng báo qua đó, tới khi có người trả lời ở máy.
    module PhoneRoom
      # Gửi kèm tin từ điện thoại, thay cho dòng báo tin có giọng nói
      NOTE = '[Người dùng nhắn từ điện thoại, không ngồi ở máy, có thể đọc bằng giọng nói nên tên và số có thể sai: chỗ nào vô lý thì hỏi lại. Họ chỉ thấy câu trả lời và ảnh khung nhìn chụp sau lần sửa cuối, ' \
             'không thấy màn hình, không mở được file. Trả lời gọn; việc có hình thì chụp lại trước khi trả lời]'.freeze

      # Trả nil khi đã bắt đầu, hoặc lý do chưa làm được
      def from_phone(text, images)
        why = phone_blocked
        return why if why

        catch_up if @tab.behind?
        by_phone { start_turn(text, images, true) }
      end

      def phone_go(mode)
        phone_blocked || by_phone { go(mode) }
      end

      # nil: đã đủ số đoạn
      def phone_new
        return @rooms.open_new if busy? || waiting?

        reset_chat if @tab.data['log'].any?
        self
      end

      def phone_answer(id, allowed, again)
        @pressed = true
        answer(id, allowed, again)
        nil
      ensure
        @pressed = false
      end

      # Câu hỏi của lượt nhắn ở máy tính vừa được gửi qua điện thoại
      def phone_takes
        @away = true
      end

      # Điện thoại có đang theo dõi lượt này không
      def phone_hears?
        @by_phone == true || @away == true
      end

      def phone_asking?(id)
        @questions.key?(id)
      end

      def phone_planned?
        @tab.planned == true && @turn.nil?
      end

      # Lượt điện thoại đang theo dõi còn chạy, không phải đang chờ bấm
      def phone_working?
        phone_hears? && !@turn.nil? && !asking?
      end

      def phone_status
        apps = %w[su max cad].map do |id|
          open = @links.of(id).windows
          "#{Links::NAMES[id]}: #{open.empty? ? 'chưa mở' : open.map { |window| "#{window.name}#{' (chưa lưu)' if window.changed}" }.join(', ')}"
        end
        _, level = Gate::MODES.find { |id, _| id == mode }
        [phone_doing, ("Tin đang chờ: #{queue.size}" if waiting?), "Đoạn chat: #{title}", *apps, "Model: #{@engine.label}, #{@engine.model_entry(@model).to_a[1]}", "Cấp độ quyền: #{level}, đổi ở máy tính"].compact.join("\n")
      end

      # Vừa bật hay tắt nối điện thoại thì cửa sổ phải biết ngay, vì đang nối thì nó không tự tắt
      def look_now
        @rooms.opened(@links.windows.size)
      end

      private

      def phone_doing
        @turn ? (asking? ? 'Đang chờ anh/chị cho phép, bấm nút ở câu hỏi trong khung này.' : 'Đang làm.') : 'Đang rảnh.'
      end

      # Lượt nhắn từ điện thoại, hoặc đang được trả lời ở điện thoại: câu hỏi gửi thẳng qua đó, khỏi chờ xem có ai ở máy
      def phone_first?
        phone_hears?
      end

      def phone
        @rooms.phone
      end

      def phone_blocked
        return 'Máy đang làm dở việc khác trong đoạn chat này.' if busy?
        return "#{@engine.label} trên máy tính chưa cài xong hoặc chưa đăng nhập, phải làm ở máy tính." unless %w[ready checking].include?(@setup.state)

        rival = Shared.rival
        "Bot đang trả lời trong #{Shared.name(rival['app'])} trên máy tính. Chờ bên đó xong rồi nhắn lại." if rival
      end

      def by_phone
        @small = []
        @notes = @drawn = nil
        @next_by_phone = true
        @phone_error = false
        yield
        @turn || @phone_error ? nil : 'Chưa bắt đầu được, nhắn lại giúp.'
      ensure
        @next_by_phone = false
      end

      def start_turn(*)
        @by_phone = @next_by_phone == true
        @away = false
        super
      end

      # Bên kia vừa giành chỗ: tin nằm lại ở điện thoại, không ghi đè chữ đang gõ dở ở máy tính
      def wait_for(rival, sent)
        super unless @by_phone
      end

      def build_prompt(text, images, spoken, attached)
        @by_phone ? "#{super(text, images, false, attached)}\n#{NOTE}" : super
      end

      # Mọi lời của lượt đều qua đây. Lỗi lúc mới bắt đầu thì tới sau khi lượt đã đóng
      def add_log(role, text, tab = @tab, sent = [], more = {})
        more = more.merge('dt' => true) if role == 'user' && @by_phone
        super
        return unless tab.equal?(@work) && (phone_hears? || @next_by_phone)

        @phone_error = true if role == 'error'
        phone&.wrote(self, role, text)
      end

      def ask(kinds, files, detail, place = nil, &done)
        before = @question_id
        super
        return unless phone && @question_id != before && @questions.key?(@question_id)

        names = files.to_a.map { |file| File.basename(file.to_s) }
        question = { title: "Cho phép #{kinds.join(', ')}?", place: place.to_h.values_at('app', 'file').compact.reject(&:empty?).join(', '), files: files, detail: readable(detail),
                     permanent: (kinds & Risk::PERMANENT).any?, again: (kinds - Risk::REPEATABLE).empty?, short: [kinds.join(', '), (names.first if names.size == 1)].compact.join(' ') }
        phone_first? ? phone.ask(self, @question_id, question, !@by_phone) : phone.later(self, @question_id, question)
      end

      # Các việc gửi cho Office, Corel, Photoshop là một khối JSON: trên điện thoại thì viết mỗi việc một dòng
      def readable(detail)
        jobs = JSON.parse(detail)['cac_viec']
        return detail unless jobs.is_a?(Array) && jobs.all?(Hash)

        jobs.each_with_index.map { |job, i| "#{i + 1}. #{job['viec']}#{': ' if job.size > 1}#{job.reject { |key, _| key == 'viec' }.map { |key, value| "#{key} #{value.is_a?(String) ? value : JSON.generate(value)}" }.join(', ')}" }.join("\n")
      rescue JSON::ParserError, TypeError, NoMethodError
        detail
      end

      def answer(id, allowed, again = false)
        if phone_hears? && @questions.key?(id)
          phone&.answered(self, id, allowed)
          back_at_pc unless @by_phone || @pressed
        end
        super
      end

      # Vừa có người trả lời ở máy
      def back_at_pc
        @away = false
        phone&.forget(self)
      end

      def over
        super
        phone&.over(self) if phone_hears?
        @by_phone = @away = false
      end

      # Gọi sau mỗi lần bot sửa xong một cửa sổ
      def about(tab, window)
        phone&.changed(self) if phone_hears? && @turn
        super
      end

      def new_tools
        super.tap { |tools| tools.on_picture = ->(kind, data) { phone&.picture(self, kind, data) if phone_hears? } }
      end

      def push_state
        super
        push(phone.value) if phone
      end

      def add_callbacks
        super
        { 'phone' => -> { push(phone.value) }, 'phone_code' => -> { phone.new_code }, 'phone_cancel' => -> { phone.cancel }, 'phone_unpair' => -> { phone.unpair } }
          .each { |name, run| @dialog.add_action_callback(name) { |_| run.call } }
        @dialog.add_action_callback('phone_link') { |_, text| phone.connect(text.to_s) }
        @dialog.add_action_callback('phone_sure') { |_, yes| phone.sure(yes == true) }
        @dialog.add_action_callback('phone_on') { |_, on| phone.turn(on == true) }
        @dialog.add_action_callback('phone_open') { |_, where| UI.openURL(Phone::LINKS[where]) if Phone::LINKS.key?(where) }
      end
    end

    Panel.prepend(PhoneRoom)
  end
end
