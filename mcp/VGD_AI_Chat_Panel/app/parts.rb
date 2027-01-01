# encoding: UTF-8

module VGD
  module AiChat
    # Hướng dẫn của bong bóng chia theo phần mềm (huong_dan/*.md): chỉ gửi phần chung và phần của thứ đang mở, đang bật.
    # Cái gì đã gửi trong một cuộc trò chuyện thì giữ tới hết cuộc đó, vì bỏ ra thêm vào làm hãng phải đọc lại cả đoạn chat từ đầu.
    module Parts
      FOLDER = File.join(__dir__, 'huong_dan')
      COMMON = 'phan_chung'.freeze
      ORDER = %w[phan_su phan_max phan_cad phan_craft phan_grid phan_pdf phan_kits phan_office phan_ve phan_ps phan_arch phan_dieu_phoi].freeze
      # Những phần có sau beta.39
      LATER = %w[phan_office phan_ve phan_ps phan_arch phan_dieu_phoi].freeze
      # Tới beta.39 hướng dẫn gửi một lần đủ hết, ghi tên là "chung"
      OLD = 'chung'.freeze

      class << self
        # told: những gì đã ghi cho hãng này. session nil là cuộc trò chuyện mới
        def known(told, session, every_turn)
          return [] unless session

          # Hãng nhận hướng dẫn mỗi lượt thì bản cũ không ghi lại chi
          told ||= every_turn ? [OLD] : []
          told.include?(OLD) ? told | [COMMON] | (ORDER - LATER) : told
        end

        def needed(links)
          apps = links.crafts
          names = %w[su max cad] & links.windows.map(&:app)
          names << 'craft' if apps.any?
          names += %w[grid pdf] & apps.map(&:id)
          names << 'kits' if apps.any? { |app| app.is_a?(Craft::Kit) }
          open = links.offices
          names << 'office' if open.any? { |app| app.family == OfficeApps }
          names += open.grep(DesignApps::App).map { |app| app.class::PART }.uniq
          [COMMON] + names.map { |name| "phan_#{name}" }
        end

        def text(ids)
          ([COMMON] + ORDER & ids).map { |id| File.read(File.join(FOLDER, "#{id.sub('phan_', '')}.md"), encoding: 'UTF-8') }.join("\n")
        end
      end
    end
  end
end
