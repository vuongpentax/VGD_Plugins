# encoding: UTF-8
require 'json'

module VGD
  module AiChat
    # Đường nối tới phần mềm mà khung chat đang nằm trong, và tới SketchUp ở cửa sổ khác
    module Home
      # Phần nối trong 3ds Max đưa cổng, khoá qua biến môi trường lúc mở khung chat (vgd_max_mcp/ve.py)
      class Max < Links::Max
        def initialize(keys)
          @keys = keys
        end

        def home?
          true
        end

        def problem; end

        private

        def own
          @keys
        end
      end

      # Phần nối AutoCAD chạy thành tiến trình con, chỉ nhắm đúng cửa sổ AutoCAD đã mở khung chat này
      class Cad < Links::Cad
        def initialize(pid)
          @pid = pid
        end

        def home?
          true
        end

        def problem
          'chưa cài VGD AutoCAD MCP, chạy lại CAI_DAT.BAT' unless File.file?(program)
        end

        # Hỏi tên file thì không mở phiên mới, để bot khỏi phải xem lại bản vẽ từ đầu
        def start(job, method, params, session)
          super(job, method, params, method == 'tools/call' || @session.nil? ? session : @session)
        end

        def launch(file)
          WinProcess.new(%(cmd.exe /d /s /c ""#{program.tr('/', '\\')}" khung --cua-so=#{@pid} > "#{file.tr('/', '\\')}" 2> nul"), Store.run_dir, true)
        end
      end

      # SketchUp nhận việc qua đường nối cho Claude bên ngoài (outside.rb), nên người dùng phải bật mục Kết nối trong khung chat của SketchUp,
      # và SketchUp tự hỏi phép. Tên công cụ giữ như trong khung chat SketchUp, để cuộc trò chuyện qua lại hai bên khỏi lẫn
      class SketchUp < Links::Link
        FOLDER = ''
        WORDS = { gone: 'Không nối được với SketchUp, có thể vừa đóng. Nhờ người dùng mở lại SketchUp rồi gọi lại.',
                  cut: 'SketchUp ngắt giữa chừng nên chưa biết đã làm tới đâu. Gọi model_info xem lại model trước khi làm tiếp.',
                  locked: 'Vừa đổi khoá kết nối của SketchUp. Chờ vài giây rồi gọi lại.' }.freeze
        # Trùng tên với công cụ của khung chat
        RENAMED = { 'windows' => 'su_windows', 'read_more' => 'su_read_more' }.freeze
        SAME = %w[guide].freeze

        def id; 'su'; end
        def label; 'SketchUp'; end

        def tools
          super.reject { |tool| SAME.include?(tool['name']) }
        end

        def named(tool)
          RENAMED.fetch(tool['name'], tool['name'])
        end

        def sample
          'model_info, build, modify, run_ruby...'
        end

        def problem
          now = own
          return 'trong khung VGD AI Chat của SketchUp, mở mục Kết nối rồi bật "Cho Claude bên ngoài kết nối"' unless now['on'] == true

          'SketchUp chưa mở' unless now['pid'] && Store.running?(now['pid'].to_i)
        end

        def free?
          own['level'] == 'acceptEdits'
        end

        def start(job, method, params, session)
          now = own
          job.relay = Relay.new(now['port'].to_i, now['key'].to_s, "khung-#{session}", method, params, WORDS)
        end

        def tick(job)
          job.relay.tick
          job.relay.answer
        end

        def drop(job)
          job.relay&.close
        end

        def close; end

        private

        def own
          Store.settings['outside'].to_h
        end
      end
    end
  end
end
