# encoding: UTF-8

module VGD
  module AiChat
    # Ghi chú đánh số người dùng chấm lên ảnh: ảnh chụp khung nhìn của SketchUp, 3ds Max, AutoCAD, ảnh dán, hoặc trang PDF.
    # Trang giữ các ghi chú đang soạn (ui/notes.js); gửi đi thì mỗi số thành một dòng cho bot, và nằm trong dòng tin ở đoạn chat để đánh dấu xong từng số.
    # Chữ trong ghi chú không bao giờ được tính là lời cho phép xoá hay lưu đè, như chữ trong comment.
    module Notes
      MOST = 99
      LENGTH = 1000
      PLACE = 160
      DETAIL = 600
      REPLY = 300
      SOURCES = %w[su max cad].freeze

      class << self
        # sent: theo đúng thứ tự ảnh, nil là ảnh không có ghi chú. Đánh lại số từ 1 cho chắc
        def clean(sent, count)
          number = 0
          Array(sent).first(count).map do |note|
            next unless note.is_a?(Hash)

            pins = Array(note['pins']).select { |pin| pin.is_a?(Hash) && pin['x'].is_a?(Numeric) && pin['y'].is_a?(Numeric) }.first(MOST - number).map do |pin|
              { 'n' => number += 1, 'x' => part(pin['x']), 'y' => part(pin['y']), 'chu' => words(pin['chu'], LENGTH), 'cho' => words(pin['cho'], PLACE), 'tai' => words(pin['tai'], DETAIL) }
            end
            { 'nguon' => words(note['nguon'], PLACE), 'app' => (note['app'] if SOURCES.include?(note['app'])), 'pins' => pins }.compact if pins.any?
          end
        end

        def any?(notes)
          notes.to_a.any?
        end

        # Các dòng gửi cho bot, ngay sau dòng tên ảnh
        def lines(note)
          note['pins'].map do |pin|
            at = pin['tai'].empty? ? "ở #{(pin['x'] * 100).round}% từ trái, #{(pin['y'] * 100).round}% từ trên của ảnh" : pin['tai']
            "Ghi chú #{pin['n']}: #{pin['chu'].empty? ? '(chỉ đánh dấu chỗ, xem lời nhắn)' : pin['chu']} | #{at}"
          end
        end

        # Chữ ghi vào đoạn chat, để bản cũ và phần tóm tắt cuộc trò chuyện cũng đọc được
        def summary(notes)
          notes.compact.flat_map { |note| note['pins'] }.map { |pin| "#{pin['n']}. #{pin['chu'].empty? ? 'chỗ đã đánh dấu' : pin['chu']}" }
        end

        # Tin gần nhất có ghi chú, và ghi chú mang số đó
        def find(log, number, mark = nil)
          line = log.reverse.find { |entry| entry['gc'] && (mark.nil? || entry['gc'] == mark) }
          pin = line && pins(line).find { |one| one['n'] == number }
          [line, pin]
        end

        def pins(line)
          line['gui'].to_a.flat_map { |one| one['ghi'] ? one['ghi']['pins'] : [] }
        end

        # state: true là xong, false là chưa làm được, nil là chưa tới
        def mark(pin, state, reply = nil)
          state.nil? ? pin.delete('xong') : pin['xong'] = state
          pin['dap'] = words(reply, REPLY) if reply
        end

        private

        def part(value)
          value.to_f.clamp(0.0, 1.0).round(4)
        end

        # Một dòng, để chữ trong tên món hay ghi chú không giả thành dòng khác
        def words(value, limit)
          value.to_s.scrub('').gsub(/[[:space:]]+/, ' ').strip[0, limit]
        end
      end
    end
  end
end
