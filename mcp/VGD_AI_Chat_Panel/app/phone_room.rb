# encoding: UTF-8

module VGD
  module AiChat
    # Phần của một đoạn chat dính tới điện thoại (phone.rb), đặt chồng lên Panel. Lượt bắt đầu từ điện thoại đi đúng đường của tin gõ ở máy tính:
    # cùng Gate, cùng câu hỏi, cùng model đang chọn. Câu hỏi hiện ở cả hai nơi, bấm nơi nào trước thì tính nơi đó.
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
        return @rooms.open_new if busy?

        reset_chat if @tab.data['log'].any?
        self
      end

      def phone_answer(id, allowed, again)
        answer(id, allowed, again)
        nil
      end

      def phone_asking?(id)
        @questions.key?(id)
      end

      def phone_planned?
        @tab.planned == true && @turn.nil?
      end

      # Lượt từ điện thoại đang chạy, không phải đang chờ bấm
      def phone_working?
        @by_phone == true && !@turn.nil? && !asking?
      end

      def phone_status
        now = @turn ? (asking? ? 'Đang chờ anh/chị cho phép, bấm nút ở câu hỏi phía trên.' : 'Đang làm.') : 'Đang rảnh.'
        apps = %w[su max cad].map do |id|
          open = @links.of(id).windows
          "#{Links::NAMES[id]}: #{open.empty? ? 'chưa mở' : open.map { |window| "#{window.name}#{' (chưa lưu)' if window.changed}" }.join(', ')}"
        end
        _, level = Gate::MODES.find { |id, _| id == mode }
        [now, "Đoạn chat: #{title}", *apps, "Model: #{@engine.label}, #{@engine.model_entry(@model).to_a[1]}", "Cấp độ quyền: #{level}, đổi ở máy tính"].join("\n")
      end

      # Vừa bật hay tắt nối điện thoại thì cửa sổ phải biết ngay, vì đang nối thì nó không tự tắt
      def look_now
        @rooms.opened(@links.windows.size)
      end

      private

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
        return unless tab.equal?(@work) && (@by_phone || @next_by_phone)

        @phone_error = true if role == 'error'
        phone&.wrote(self, role, text)
      end

      def ask(kinds, files, detail, place = nil, &done)
        before = @question_id
        super
        return unless @by_phone && @question_id != before && @questions.key?(@question_id)

        names = files.to_a.map { |file| File.basename(file.to_s) }
        phone&.ask(self, @question_id, title: "Cho phép #{kinds.join(', ')}?", place: place.to_h.values_at('app', 'file').compact.reject(&:empty?).join(', '), files: files, detail: detail,
                                       permanent: (kinds & Risk::PERMANENT).any?, again: (kinds - Risk::REPEATABLE).empty?, short: [kinds.join(', '), (names.first if names.size == 1)].compact.join(' '))
      end

      def answer(id, allowed, again = false)
        phone&.answered(self, id, allowed) if @by_phone && @questions.key?(id)
        super
      end

      def over
        super
        phone&.over(self) if @by_phone
        @by_phone = false
      end

      # Gọi sau mỗi lần bot sửa xong một cửa sổ
      def about(tab, window)
        phone&.changed(self) if @by_phone && @turn
        super
      end

      def new_tools
        super.tap { |tools| tools.on_picture = ->(kind, data) { phone&.picture(self, kind, data) if @by_phone } }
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
