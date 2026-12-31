# encoding: UTF-8
require 'json'
require 'fileutils'
require 'securerandom'

module VGD
  module AiChat
    # Đoạn chat của bong bóng chung cho cả ba phần mềm (mcp/VGD_AI_Chat_Panel), và chuyện mỗi lúc chỉ một chương trình trả lời.
    # Hai khung không nói chuyện trực tiếp với nhau, chỉ qua mấy tệp trong thư mục dữ liệu:
    #   doan_chung.json      đoạn chat vừa nhắn gần nhất, ở phần mềm nào
    #   dang_chay/<pid>.json khung đang trả lời. Mỗi lúc một bên chạy, để hai bot không sửa đè lên nhau
    #   dang_chay/<pid>.dung bên khác nhờ dừng
    # Hai cửa sổ SketchUp với nhau thì vẫn như trước, không bên nào chờ bên nào.
    module Shared
      # max, cad: khung riêng của 3ds Max, AutoCAD ở các bản trước, còn trong đoạn chat cũ
      APPS = { 'su' => 'SketchUp', 'max' => '3ds Max', 'cad' => 'AutoCAD', 'chung' => 'bong bóng chung' }.freeze
      # Khung đang trả lời báo là còn sống sau mỗi BEAT giây. Im quá STALE giây thì coi như đã hỏng, phòng khi số tiến trình bị dùng lại
      BEAT = 5
      STALE = 900

      class << self
        # Khung này là khung nào: su hoặc chung
        attr_writer :app

        def app
          @app || 'su'
        end

        def name(id = app)
          APPS.fetch(id.to_s, id.to_s)
        end

        # ---- đoạn chat đang dùng chung

        # file: tệp giữ đoạn chat, title: tên để hiện ở bên kia
        def point(file, title)
          mark = { 'tep' => File.basename(file), 'app' => app, 'ten' => title.to_s[0, 80] }
          return if pointer.slice('tep', 'app', 'ten') == mark

          Store.write_json(pointer_file, mark.merge('at' => Time.now.to_i))
        end

        # Đoạn chat đi theo file vừa lưu tên mới
        def moved(from, to)
          Store.write_json(pointer_file, pointer.merge('tep' => File.basename(to))) if pointer['tep'] == File.basename(from)
        end

        # { file, app, title }, hoặc nil khi chưa có, hay tệp không còn
        def pointed
          mark = pointer
          return unless mark['tep'].to_s =~ /\A\w+\.json\z/

          file = Store.follow(File.join(Store.chats, mark['tep']))
          { file: file, app: mark['app'], title: mark['ten'].to_s } if File.file?(file)
        end

        # ---- khung nào đang trả lời

        # Giữ chỗ trước khi trả lời. Trả về khung đang chạy nếu phải chờ, nil là được chạy.
        # Ghi phần mình trước rồi mới xem bên khác, nên hai bên bấm gửi cùng lúc thì cùng lắm là cả hai nhường
        def take(file, title)
          held = @mine
          @mine = { 'pid' => Process.pid, 'app' => app, 'id' => SecureRandom.hex(4), 'tep' => File.basename(file.to_s), 'ten' => title, 'state' => 'work' }
          write
          return unless (other = rival)

          # Đoạn khác ở khung này còn đang chạy (rooms.rb) thì vẫn giữ chỗ cho nó
          held ? (@mine = held) && write : release
          other
        end

        def beat(state)
          return unless @mine && (@mine['state'] != state || Time.now - @beat_at > BEAT)

          @mine['state'] = state
          write
        rescue SystemCallError
          # Tệp đang bị giữ, lần sau báo lại
          nil
        end

        def release
          return unless @mine

          @mine = nil
          [mine_file, stop_file(Process.pid)].each { |file| FileUtils.rm_f(file) }
        end

        # Khung khác đang trả lời mà khung này phải chờ
        def rival
          running.find { |entry| entry['pid'] != Process.pid && (entry['app'] != 'su' || app != 'su') }
        end

        # Tên tệp các đoạn chat đang chạy ở chương trình khác
        def files_in_use
          running.reject { |entry| entry['pid'] == Process.pid }.map { |entry| entry['tep'].to_s }
        end

        def ask_stop(entry)
          Store.write_json(stop_file(entry['pid']), 'id' => entry['id'], 'app' => app)
        end

        # Tên phần mềm vừa nhờ dừng lượt đang chạy ở đây
        def stop_asked
          file = stop_file(Process.pid)
          return unless @mine && File.file?(file)

          asked = Store.peek(file).to_h
          FileUtils.rm_f(file)
          name(asked['app']) if asked['id'] == @mine['id']
        end

        private

        def pointer_file
          File.join(Store.root, 'doan_chung.json')
        end

        def pointer
          found = Store.peek(pointer_file)
          found.is_a?(Hash) ? found : {}
        end

        def folder
          @folder ||= File.join(Store.root, 'dang_chay').tap { |dir| FileUtils.mkdir_p(dir) }
        end

        def mine_file
          File.join(folder, "#{Process.pid}.json")
        end

        def stop_file(pid)
          File.join(folder, "#{pid.to_i}.dung")
        end

        def write
          @beat_at = Time.now
          Store.write_json(mine_file, @mine.merge('at' => @beat_at.to_i))
        end

        def running
          Dir.children(folder).grep(/\A\d+\.json\z/).map do |name|
            file = File.join(folder, name)
            entry = Store.peek(file)
            next unless entry.is_a?(Hash)
            next entry if Time.now.to_i - entry['at'].to_i < STALE && Store.running?(entry['pid'].to_i)

            FileUtils.rm_f(file)
            nil
          end.compact
        end
      end
    end
  end
end
