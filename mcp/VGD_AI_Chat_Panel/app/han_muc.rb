# encoding: UTF-8

module VGD
  module AiChat
    # Chữ kể hạn mức cho điện thoại: còn bao nhiêu, mở lại lúc nào, số lấy lúc nào. Số ở đâu ra thì xem limits.rb của plugin; ở đây chỉ viết, không hỏi ai.
    # Trang ở máy ghi phần đã dùng, ở đây ghi phần còn lại, nên câu nào cũng phải có chữ "còn".
    module Quota
      class << self
        # value: Limits#value. Các dòng về một hãng, chưa có gì thì mảng rỗng
        def lines(value)
          windows = value['windows'].to_a
          shown = windows.any? ? windows.map { |window| "#{name(window['minutes'])}: #{left(window)}" } : value['text'].to_s.strip.lines(chomp: true)
          return [] if shown.empty?

          shown + ["Số lúc #{clock(value['at'])}"]
        end

        # Một dòng ngắn cho /trangthai, nil là chưa có số còn đúng
        def brief(value)
          windows = value['windows'].to_a.reject { |window| opened?(window) }
          "Hạn mức #{value['name']}: #{windows.map { |window| "#{name(window['minutes']).downcase} còn #{rest(window)}%" }.join(', ')}" if windows.any?
        end

        def name(minutes)
          minutes = minutes.to_i
          return 'Tuần' if minutes == 10_080

          (minutes % 1440).zero? ? "#{minutes / 1440} ngày" : "#{(minutes / 60.0).round} giờ"
        end

        # Giờ của máy này
        def clock(seconds)
          at = Time.at(seconds.to_i)
          at.strftime('%Y%m%d') == Time.now.strftime('%Y%m%d') ? at.strftime('%H:%M') : "#{at.strftime('%H:%M')} ngày #{at.day}/#{at.month}"
        end

        private

        # Qua giờ mở lại rồi thì số cũ hết đúng
        def opened?(window)
          window['resets'].to_i.positive? && window['resets'].to_i <= Time.now.to_i
        end

        def rest(window)
          [100 - window['used'].to_f.round, 0].max
        end

        def left(window)
          return "đã mở lại lúc #{clock(window['resets'])}, chưa có số mới" if opened?(window)

          "còn #{rest(window)}%#{", mở lại lúc #{clock(window['resets'])}" if window['resets'].to_i.positive?}"
        end
      end
    end
  end
end
