# encoding: UTF-8

module VGD
  module AiChat
    # Hướng dẫn kỹ thuật đi kèm khung chat: gọi công cụ, API SketchUp và LayOut cho đúng. Mỗi việc một tệp trong huong_dan/, bot tự mở bằng công cụ guide.
    # Không có cỡ ván, tên món hay thói quen của riêng ai: phần đó người dùng tự dạy ở quy tắc, kinh nghiệm, kỹ năng (rules.rb, experience.rb, skills.rb).
    module Guides
      FOLDER = File.join(__dir__, 'huong_dan')
      Topic = Struct.new(:id, :about, :text, keyword_init: true)

      class << self
        def topics
          @topics ||= Dir.glob(File.join(FOLDER, '*.md')).sort.map do |path|
            text = File.read(path, encoding: 'UTF-8').strip
            Topic.new(id: File.basename(path, '.md'), about: text[/^>\s*Dùng khi:\s*(.+)$/, 1].strip, text: text)
          end
        end

        def topic(id)
          topics.find { |t| t.id == id }
        end

        def list
          topics.map { |t| "#{t.id} (#{t.about})" }.join(', ')
        end

        # Hướng dẫn chung gửi cho hãng. Bong bóng chung có hướng dẫn riêng, gửi qua Request#guide (mcp/VGD_AI_Chat_Panel/app/parts.rb)
        def prompt
          File.read(File.join(__dir__, 'prompt.md'), encoding: 'UTF-8')
        end
      end
    end
  end
end
