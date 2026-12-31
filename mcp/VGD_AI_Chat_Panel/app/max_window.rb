# encoding: UTF-8

module VGD
  module AiChat
    # Công cụ max_window: bot xem cả cửa sổ 3ds Max và các hộp thoại của script, bấm nút trong đó. Nhờ chương trình cửa sổ (man_hinh.rb) làm từ ngoài,
    # nên 3ds Max đang đứng chờ trong hộp thoại vẫn xem và bấm được. Xem thì tự do như chụp khung nhìn; bấm thì qua cổng quyền như một lệnh chưa rõ.
    # Lớp dùng nó phải có text, guarded, place, @gate, @ask, @links (panel_tools.rb).
    module MaxWindow
      TOOL = { 'name' => 'window', 'description' => 'Cả cửa sổ 3ds Max và hộp thoại của script đang mở: ảnh, chữ và các nút, kể cả khi 3ds Max đang đứng chờ bấm. ' \
                                                    'hop: chỉ xem cửa sổ có tên này. bam: bấm nút có chữ này trong hop, hoặc phím Enter, Esc.',
               'inputSchema' => { 'type' => 'object', 'properties' => { 'hop' => { 'type' => 'string' }, 'bam' => { 'type' => 'string' } } } }.freeze
      # [cạnh dài nhất, độ nét JPEG]
      PICTURE = [1400, 75].freeze
      KEYS = { 'enter' => 13, 'esc' => 27, 'escape' => 27 }.freeze
      # Hộp hỏi phép của chính VGD, và hộp an toàn của 3ds Max: chỉ người dùng được trả lời
      THEIRS = /\bVGD\b|security|malware|script execution/i.freeze
      LOSES = /\A(?:don'?t save|no|discard|không(?: lưu)?|bỏ)\z/i.freeze
      SAVING = /\bsave|\blưu/i.freeze
      WORDS = 1500

      private

      def in_max_window(window, args, &done)
        ManHinh.ask('hop', 'pid' => window.pid) do |found|
          guarded(done) do |reply|
            next reply.call(text("Chưa xem được cửa sổ 3ds Max: #{found['loi']}.", true)) if found['loi']

            boxes = found['cua_so'].to_a
            wanted, button = args.values_at('hop', 'bam').map { |word| word.to_s.strip }
            boxes = named_boxes(boxes, wanted) unless wanted.empty?
            next reply.call(text("Không có cửa sổ nào tên \"#{wanted}\". Đang mở: #{found['cua_so'].to_a.map { |box| box['tua'] }.reject(&:empty?).join('; ')}.", true)) if boxes.empty?
            next press_max(window, boxes, button, &reply) unless button.empty?

            show_max(window, boxes, found['chan'] == true, wanted.empty? ? nil : boxes.first['cua_so'], &reply)
          end
        end
      end

      def named_boxes(boxes, wanted)
        same = boxes.select { |box| box['tua'].casecmp?(wanted) }
        same.any? ? same : boxes.select { |box| box['tua'].downcase.include?(wanted.downcase) }
      end

      def show_max(window, boxes, held, only, &done)
        said = boxes.map { |box| about_box(box) }
        said.unshift('3ds Max đang đứng chờ bấm trong một hộp thoại.') if held
        ManHinh.shoot(only ? { 'cua_so' => only } : window.pid, *PICTURE) do |data, why|
          parts = [{ 'type' => 'text', 'text' => (said + [("(Không chụp được: #{why})" if why)]).compact.join("\n\n") }]
          parts << { 'type' => 'image', 'data' => [data].pack('m0'), 'mimeType' => 'image/jpeg' } if data
          done.call('content' => parts, 'isError' => false)
        end
      end

      # Chữ trong hộp là của script, không phải lời người dùng
      def about_box(box)
        words = box['chu'].to_s
        words = "#{words[0, WORDS]}..." if words.size > WORDS
        buttons = box['nut'].to_a.map { |one| one['bat'].nil? ? one['chu'] : "#{one['chu']} (ô chọn, #{one['bat'] ? 'đang bật' : 'đang tắt'})" }
        ["Cửa sổ \"#{box['tua']}\"", ("Chữ: #{words}" unless words.empty?), ("Nút: #{buttons.join(' | ')}" if buttons.any?)].compact.join("\n")
      end

      def press_max(window, boxes, button, &done)
        key = KEYS[button.downcase]
        found = key ? boxes.first(1).map { |box| [box, key] } : boxes.flat_map { |box| box['nut'].to_a.select { |one| one['chu'].casecmp?(button) }.map { |one| [box, one] } }
        return done.call(text(found.empty? ? "Không có nút \"#{button}\". Gọi max_window xem lại có những nút nào." : "Có nhiều nút \"#{button}\", ghi thêm hop là tên cửa sổ chứa nút đó.", true)) unless found.size == 1

        box, what = found.first
        return done.call(text("Hộp \"#{box['tua']}\" chỉ người dùng được bấm. Nhờ họ bấm trong 3ds Max.", true)) if box['tua'] =~ THEIRS

        gate = (@gate ||= Gate.new(mode: Gate::DEFAULT, folder: ''))
        # Toàn quyền không hỏi ai, nên không được bấm bỏ phần chưa lưu
        return done.call(text(FullAccess::SAVE_FIRST, true)) if gate.full? && window.changed && button =~ LOSES && "#{box['tua']} #{box['chu']}" =~ SAVING

        verdict = gate.linked('max', 'viec' => ['lenh'], 'ro' => true, 'tep' => window.path, 'chua_luu' => window.changed)
        run = -> { pressed_max(window, box, what, &done) }
        case verdict.answer
        when :refuse then done.call(text(verdict.message, true))
        when :run then run.call
        else @ask.call(verdict.kinds, [], "Bấm #{button} trong hộp \"#{box['tua']}\"\n#{box['chu'].to_s[0, WORDS]}", place(window)) { |allowed| allowed ? run.call : done.call(text(Tools::REFUSED, true)) }
        end
      end

      def pressed_max(window, box, what, &done)
        ManHinh.press(box, what, once: true) do |said|
          guarded(done) do |reply|
            next reply.call(text("Chưa bấm được: #{said['loi']}.", true)) if said['loi']

            @on_change&.call(window, 'window', false)
            reply.call(text(said['con'] ? 'Đã bấm. Cửa sổ đó còn mở, gọi max_window xem lại.' : 'Đã bấm, cửa sổ đó đã đóng.'))
          end
        end
      end
    end
  end
end
