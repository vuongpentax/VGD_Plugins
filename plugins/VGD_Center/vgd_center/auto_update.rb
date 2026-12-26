# encoding: UTF-8
require 'sketchup.rb'
require File.join(File.dirname(__FILE__), 'install_state')

module VGD
  module Center
    # Tự cập nhật lúc mở SketchUp: VGD Center và các plugin VGD đã cài. Chạy ngầm, lỗi của một plugin không dừng plugin khác,
    # xong mới báo một lần. Phần tải, kiểm tra gói, sao lưu và cài dùng chung với nút Cập nhật (main.rb, install_state.rb).
    module AutoUpdate
      START_DELAY = 6.0
      BUSY_RETRY_SECONDS = 60.0 # Center đang bận việc người dùng bấm: chờ rồi thử lại
      BUSY_RETRIES = 5
      STALL_SECONDS = 60.0 # tải không nhúc nhích quá lâu thì bỏ, lần mở sau thử lại

      TEXT = {
        title_done: { vi: 'VGD Center đã tự cập nhật', en: 'VGD Center updated automatically' },
        title_failed: { vi: 'Có bản chưa tự cập nhật được', en: 'Some updates could not be installed' },
        title_restored: { vi: 'Đã khôi phục bản cũ', en: 'Previous version restored' },
        updated: { vi: 'Đã cập nhật: %{names}.', en: 'Updated: %{names}.' },
        restart: {
          vi: 'Hãy lưu model rồi đóng và mở lại SketchUp để dùng bản mới.',
          en: 'Save your model, then close and reopen SketchUp to use the new version.'
        },
        failed: { vi: 'Chưa cập nhật được %{name}: %{reason}', en: 'Could not update %{name}: %{reason}' },
        kept: { vi: 'Bản đang dùng vẫn giữ nguyên.', en: 'The current version was kept.' },
        unfinished: {
          vi: 'Có file đang bị giữ. Hãy đóng và mở lại SketchUp để Center khôi phục nốt bản cũ.',
          en: 'Some files are in use. Close and reopen SketchUp so Center can finish restoring the previous version.'
        },
        gave_up: {
          vi: 'Đã lỗi %{n} lần nên Center không tự thử bản này nữa. Muốn cài thì vào Kho plugin bấm Cập nhật.',
          en: 'This version failed %{n} times, so Center will stop trying it automatically. To install it, use Update in the catalog.'
        },
        cut_short: { vi: 'lần cài trước bị dở dang.', en: 'the previous installation was cut short.' },
        restored: {
          vi: 'Lần trước SketchUp tắt giữa lúc đang cài %{names}, nên Center đã trả về bản cũ. Hãy đóng và mở lại SketchUp.',
          en: 'SketchUp closed while %{names} was being installed, so Center restored the previous version. Close and reopen SketchUp.'
        },
        turn_off: {
          vi: 'Muốn tắt tự cập nhật: VGD Center, mục Cài đặt.',
          en: 'To turn off automatic updates: VGD Center, Settings.'
        },
        progress: { vi: 'Đang tự cập nhật %{name}…', en: 'Updating %{name} automatically…' }
      }.freeze

      def self.text(key, vars = {})
        lang = Sketchup.read_default(SETTINGS_KEY, 'language', 'vi').to_s == 'en' ? :en : :vi
        format(TEXT.fetch(key)[lang], vars)
      end

      # Bản beta/alpha chỉ tự cài cho người đang dùng beta/alpha của chính plugin đó. Người dùng bản stable tự bấm nếu muốn.
      def self.channel_allowed?(product, installed_version)
        product['release_channel'] == 'stable' || installed_version.to_s.include?('-')
      end

      # Bản này đã cài rồi (SketchUp chưa mở lại, cửa sổ khác vừa cài, hoặc người dùng đã tự lùi về bản cũ), hoặc đã lỗi
      # quá số lần cho phép thì không tự cài nữa.
      def self.due?(product)
        !InstallState.installed?(product['id'], product['version']) &&
          InstallState.failures(product['id'], product['version']) < InstallState::MAX_FAILURES
      end

      # Trả về [kiểu, tiêu đề, nội dung] hoặc nil nếu không có gì cần báo.
      # Lỗi của cùng một bản chỉ báo ở lần đầu và lần thôi không thử nữa, để không hiện hộp thoại mỗi lần mở SketchUp.
      def self.report(run)
        shown = run[:failed].select { |item| [1, InstallState::MAX_FAILURES].include?(item[:count]) }
        return nil if run[:updated].empty? && shown.empty? && run[:restored].empty?

        lines = []
        lines << text(:restored, names: run[:restored].join(', ')) unless run[:restored].empty?
        lines << "#{text(:updated, names: run[:updated].join(', '))} #{text(:restart)}" unless run[:updated].empty?
        shown.each do |item|
          line = "#{text(:failed, name: item[:name], reason: item[:reason])} #{text(item[:unfinished] ? :unfinished : :kept)}"
          line += " #{text(:gave_up, n: item[:count])}" if item[:count] >= InstallState::MAX_FAILURES
          lines << line
        end
        lines << text(:turn_off)
        kind, title = if !run[:updated].empty? then ['success', :title_done]
                      elsif !shown.empty? then ['error', :title_failed]
                      else ['info', :title_restored]
                      end
        [kind, text(title), lines.join("\n\n")]
      end
    end

    class << self
      # Hẹn giờ gọi đúng một lần: SketchUp gọi lại khối hẹn giờ khi trong khối có hộp thoại đang mở.
      def run_once_after(seconds)
        fired = false
        UI.start_timer(seconds, false) do
          next if fired
          fired = true
          yield
        end
      end

      def auto_update_on_start
        run = { updated: [], failed: [], restored: [], skip: [], tries: 0 }
        InstallState.recover { |journal| newer_than_journal?(journal) }.each do |journal|
          run[:skip] << journal['id']
          if journal['complete']
            run[:restored] << journal['name'].to_s
          else
            run[:failed] << { name: journal['name'].to_s, reason: AutoUpdate.text(:cut_short), unfinished: true, count: 1 }
          end
        end
        return auto_finish(run) unless auto_update_enabled? || auto_update_plugins_enabled?

        waiting = auto_update_plugins_enabled? ? 2 : 1
        arrived = lambda do |_ok|
          waiting -= 1
          auto_install(run) if waiting.zero?
        end
        return refresh_center_update(&arrived) if waiting == 1

        (@center_waiters ||= []) << arrived # refresh_catalog hỏi luôn bản mới của Center
        refresh_catalog(&arrived)
      rescue StandardError => error
        Manager::Log.write('Lỗi khi tự kiểm tra cập nhật', error)
      end

      def auto_update_plugins_enabled?
        # Người dùng đã tắt tự cập nhật Center từ trước thì plugin cũng không tự cập nhật, cho tới khi họ bật.
        Sketchup.read_default(SETTINGS_KEY, 'auto_update_plugins', auto_update_enabled?) != false
      end

      private

      def auto_install(run)
        if @busy
          run[:tries] += 1
          return auto_finish(run) if run[:tries] > AutoUpdate::BUSY_RETRIES
          return run_once_after(AutoUpdate::BUSY_RETRY_SECONDS) { auto_install(run) }
        end
        queue = auto_center_updates + auto_plugin_updates
        queue = queue.reject { |product| run[:skip].include?(product['id']) || !AutoUpdate.due?(product) }
        return auto_finish(run) if queue.empty?

        @busy = run[:busy] = true
        auto_next(run, queue)
      end

      def auto_center_updates
        return [] unless auto_update_enabled? && @center_update_checked && @center_release
        compare_versions(active_center_version, @center_release['version']).negative? ? [@center_release] : []
      end

      # Chỉ plugin đã cài và đang bật; chỉ theo danh mục vừa tải được, không theo danh mục đi kèm gói.
      def auto_plugin_updates
        return [] unless auto_update_plugins_enabled? && @catalog && @last_sync && @catalog_error.nil?
        installed = current_products.select { |item| item[:action] == 'update' }
                                    .each_with_object({}) { |item, all| all[item[:id]] = item[:installed_version] }
        @catalog['products'].select do |product|
          installed.key?(product['id']) && AutoUpdate.channel_allowed?(product, installed[product['id']]) &&
            !switched_off?(product)
        end
      end

      # Đã tắt ở tab Quản lý (file nằm trong data/disabled) hoặc bỏ tick trong Extension Manager.
      def switched_off?(product)
        extension = find_installed_extension(product)
        return true if extension.respond_to?(:load_on_start?) && !extension.load_on_start?
        loader = product['allowed_paths'].first
        here = ->(dir) { File.directory?(dir) && Dir.children(dir).any? { |name| name.casecmp?(loader) } }
        !here.call(InstallState.plugin_root) || here.call(File.join(InstallState.dir, 'disabled'))
      end

      def auto_next(run, queue)
        product = queue.shift
        return auto_finish(run) unless product
        # Cửa sổ SketchUp khác có thể vừa cài xong đúng bản này.
        return auto_next(run, queue) unless AutoUpdate.due?(product)

        set_status(AutoUpdate.text(:progress, name: product['name']))
        fetch_and_install(product, automatic: true) do |_title, error|
          label = "#{product['name']} #{product['version']}"
          if error.nil?
            run[:updated] << label
          elsif !error.is_a?(NetworkError) && !error.is_a?(InstallState::OtherWindowBusy)
            Manager::Log.write("Lỗi khi tự cập nhật #{label}", error)
            run[:failed] << { name: label, reason: error.message, unfinished: InstallState.unfinished?(product['id']),
                              count: InstallState.record_failure(product['id'], product['version']) }
          end
          auto_next(run, queue)
        end
      end

      def auto_finish(run)
        @busy = false if run[:busy] # không nhả khóa của việc người dùng đang bấm
        send_state
        report = AutoUpdate.report(run)
        notify(*report) if report
      end

      def newer_than_journal?(journal)
        return compare_versions(VERSION, journal['version'].to_s).positive? if journal['id'] == 'center'
        product = (@catalog || read_bundled_catalog)['products'].find { |item| item['id'] == journal['id'] }
        extension = product && find_installed_extension(product)
        extension ? compare_versions(extension.version.to_s, journal['version'].to_s).positive? : false
      end
    end
  end
end
