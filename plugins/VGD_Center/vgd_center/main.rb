# encoding: UTF-8
require 'sketchup.rb'
require 'json'
require 'digest'
require 'fileutils'
require 'tmpdir'
require 'securerandom'
# Tab "Quản lý" (bật/tắt plugin, chuyển plugin giữa các bản SketchUp, xuất gói .rbz tổng)
require File.join(File.dirname(__FILE__), 'manager', 'core')
require File.join(File.dirname(__FILE__), 'feedback')
require File.join(File.dirname(__FILE__), 'install_state')
require File.join(File.dirname(__FILE__), 'auto_update')

# Menu Extensions > VGD dùng chung: mọi plugin VGD lấy cùng một menu (SketchUp không gộp các menu trùng tên).
module VGD
  def self.menu
    @extensions_menu ||= ::UI.menu('Extensions').add_submenu('VGD')
  end unless respond_to?(:menu)
end

module VGD
  module Center
    VERSION = '1.2.8-beta.1'.freeze
    SETTINGS_KEY = 'VGD Center'.freeze
    CATALOG_URL = 'https://raw.githubusercontent.com/vuongpentax/VGD_Plugins/main/shared/vgd-center/catalog.json'.freeze
    CENTER_UPDATE_URL = 'https://raw.githubusercontent.com/vuongpentax/VGD_Plugins/main/shared/vgd-center/center-update.json'.freeze
    # Trang hướng dẫn mới nhất nằm trong kho; Center tải khi người dùng bấm Hướng dẫn (xem fetch_guide).
    GUIDE_BASE_URL = 'https://raw.githubusercontent.com/vuongpentax/VGD_Plugins/main/shared/vgd-center/guides/'.freeze
    # Hướng dẫn tương tác (hoạt ảnh) đặt trên GitHub Pages của kho. Plugin khai báo "guide_url" trong catalog; chỉ nhận
    # đúng địa chỉ này (https, đúng tên miền, đường dẫn guides/<id>/), nên thêm hướng dẫn mới không cần phát hành Center mới.
    GUIDE_WEB_PREFIX = 'https://vuongpentax.github.io/VGD_Plugins/guides/'.freeze
    GUIDE_WEB_PATTERN = %r{\Ahttps://vuongpentax\.github\.io/VGD_Plugins/guides/[a-z][a-z0-9_]*/(?:\?bai=\d{1,2})?\z}
    # Trang web của VGD: mở khi bấm logo. Địa chỉ cố định trong mã, giao diện không được gửi địa chỉ khác.
    WEBSITE_URL = 'https://vgdtools.vercel.app/'.freeze
    MAX_GUIDE_BYTES = 300 * 1024
    MIN_GUIDE_BYTES = 200
    GUIDE_TIMEOUT = 5.0
    ALLOWED_IDS = %w[dim cabinet library image_importer scenes bim reference].freeze
    PLUGIN_LAYOUTS = {
      'dim' => ['VGD Dim', ['vgd_dim.rb', 'vgd_dim/']],
      'cabinet' => ['VGD Cabinet', ['vgd_cabinet.rb', 'vgd_cabinet/']],
      'library' => ['VGD Library', ['vgd_library.rb', 'vgd_library/']],
      'image_importer' => ['VGD Image Importer', ['vgd_image_importer.rb', 'vgd_image_importer/']],
      'scenes' => ['VGD Scenes', ['vgd_scenes.rb', 'vgd_scenes/']],
      'bim' => ['VGD BIM', ['vgd_bim.rb', 'vgd_bim/']],
      'reference' => ['VGD Reference', ['vgd_reference.rb', 'vgd_reference/']],
      'center' => ['VGD Center', ['vgd_center.rb', 'vgd_center/']]
    }.freeze
    # Cấu trúc cũ (trước khi thư mục và loader đổi sang chữ thường, tên extension BIM đổi thành "VGD BIM").
    # Catalog trên nhánh main có thể còn ghi cấu trúc cũ cho tới khi các bản mới được phát hành, nên vẫn chấp nhận.
    LEGACY_LAYOUTS = {
      'dim' => ['VGD Dim', ['vgd_dim.rb', 'VGD_Dim/']],
      'cabinet' => ['VGD Cabinet', ['vgd_cabinet.rb', 'VGD_Cabinet/']],
      'bim' => ['VGD_BIM', ['vgd_bim.rb', 'vgd_bim/']]
    }.freeze
    # Plugin chưa có trong PLUGIN_LAYOUTS vẫn được nhận nếu catalog khai báo cấu trúc hợp lệ (xem validate_plugin_layout).
    PLUGIN_ID_PATTERN = /\A[a-z][a-z0-9_]{1,39}\z/
    EXTENSION_NAME_PATTERN = /\AVGD [A-Za-z0-9][A-Za-z0-9 ._-]{0,59}\z/
    LOADER_PATTERN = /\A(?:VGD_|vgd_)[A-Za-z0-9_]{1,60}\.rb\z/
    MAX_UNINSTALL_NOTE = 400
    MAX_PACKAGE_BYTES = 100 * 1024 * 1024
    MAX_ARCHIVE_FILES = 5000
    # Danh sách file nạp lại khi "Tải lại code" (tab Quản lý nạp theo manager/core.rb, main nạp cuối).
    CODE_FILES = %w[manager/text manager/zip_writer manager/logger manager/linker manager/core manager/toggle
                    manager/callbacks feedback install_state auto_update main].freeze unless const_defined?(:CODE_FILES, false)

    # Không tải được gói do mạng (khác với gói sai hoặc cài lỗi): tự cập nhật bỏ qua và thử lại lần mở sau.
    class NetworkError < StandardError; end

    class << self
      # Nạp lại mã mà không cần mở lại SketchUp. Kiểm tra cú pháp cả bộ file trước: có lỗi thì giữ nguyên bản đang chạy.
      # Không đụng tới plugin khác (khác với "Nạp ngay" trong tab Quản lý).
      def reload
        if @busy
          UI.messagebox('VGD Center đang tải hoặc cài plugin. Hãy chờ xong rồi tải lại code.')
          return false
        end
        files = CODE_FILES.map { |name| File.join(__dir__, "#{name}.rb") }
        files.each { |file| RubyVM::InstructionSequence.compile_file(file) }
        loading = true # từ đây lỗi nghĩa là đã nạp dở, không còn "giữ nguyên bản đang chạy"
        reopen = @dialog && @dialog.visible?
        @dialog.close if reopen # set_on_closed đặt @dialog = nil
        old_files = CODE_FILES
        verbose = $VERBOSE
        $VERBOSE = nil # tránh cảnh báo "hằng số đã khai báo" khi nạp lại
        begin
          Center.send(:remove_const, :CODE_FILES)
          files.each { |file| load file }
        rescue ScriptError, StandardError
          Center.const_set(:CODE_FILES, old_files) unless Center.const_defined?(:CODE_FILES, false)
          raise
        ensure
          $VERBOSE = verbose
        end
        show_dialog if reopen
        UI.messagebox("Đã tải lại VGD Center #{VERSION}.")
        true
      rescue ScriptError, StandardError => error
        UI.messagebox("Tải lại thất bại:\n#{error.class}: #{error.message}\n\n#{loading ? 'Hãy mở lại SketchUp nếu giao diện báo lỗi.' : 'Bản đang chạy được giữ nguyên.'}")
        false
      end

      def show_dialog
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return
        end

        @catalog ||= read_bundled_catalog
        @center_release ||= read_bundled_center_release
        @dialog = UI::HtmlDialog.new(
          dialog_title: 'VGD Center',
          preferences_key: 'com.vgd.center.dialog.v3',
          scrollable: true,
          resizable: true,
          width: 560,
          height: 700,
          min_width: 380,
          min_height: 520,
          # STYLE_DIALOG như các plugin VGD khác: cửa sổ luôn nằm trên cửa sổ SketchUp. Kiểu STYLE_WINDOW (cửa sổ độc lập)
          # bị chìm xuống sau SketchUp khi bấm ra ngoài hoặc sau mỗi thao tác, trông như tự đóng.
          style: UI::HtmlDialog::STYLE_DIALOG
        )
        register_callbacks(@dialog)
        @dialog.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'dialog.html'))
        @dialog.set_can_close do
          if @busy
            UI.messagebox('VGD Center đang cài plugin. Hãy đợi thao tác hiện tại hoàn tất rồi đóng cửa sổ.')
            false
          else
            true
          end
        end
        @dialog.set_on_closed do
          @dialog = nil
        end
        @dialog.center
        @dialog.show
        UI.start_timer(0.2, false) do
          refresh_catalog
          refresh_center_update
        end
      rescue StandardError => error
        @dialog = nil
        UI.messagebox("Không thể mở VGD Center.\n#{error.message}")
      end

      # Đang cài/gỡ plugin hoặc cập nhật Center. Tab Quản lý dùng để không đổi file trong Plugins cùng lúc.
      def busy?
        @busy ? true : false
      end

      def register_callbacks(dialog)
        Manager.register_callbacks(dialog)
        dialog.add_action_callback('center_ready') { |_context| send_state }
        dialog.add_action_callback('refresh_catalog') { |_context| refresh_catalog }
        dialog.add_action_callback('install_plugin') do |_context, plugin_id|
          queue_plugins([plugin_id])
        end
        dialog.add_action_callback('install_all_plugins') { |_context| install_all_plugins }
        dialog.add_action_callback('update_center') { |_context| queue_center_update }
        dialog.add_action_callback('refresh_center_update') { |_context| refresh_center_update }
        dialog.add_action_callback('open_guide') { |_context, plugin_id| open_guide(plugin_id) }
        dialog.add_action_callback('open_website') { |_context| UI.openURL(WEBSITE_URL) }
        dialog.add_action_callback('pick_feedback_image') { |_context| pick_feedback_image }
        dialog.add_action_callback('paste_feedback_image') { |_context, base64| paste_feedback_image(base64) }
        dialog.add_action_callback('remove_feedback_image') { |_context, index| remove_feedback_image(index) }
        dialog.add_action_callback('load_feedback_list') { |_context, code| load_feedback_list(code) }
        dialog.add_action_callback('submit_feedback') { |_context, json| submit_feedback(json) }
        dialog.add_action_callback('uninstall_plugin') do |_context, plugin_id|
          uninstall_plugin(plugin_id)
        end
        dialog.add_action_callback('set_auto_update') do |_context, enabled|
          Sketchup.write_default(SETTINGS_KEY, 'auto_update', enabled.to_s == 'true')
          send_state
        end
        dialog.add_action_callback('set_auto_update_plugins') do |_context, enabled|
          Sketchup.write_default(SETTINGS_KEY, 'auto_update_plugins', enabled.to_s == 'true')
          send_state
        end
        dialog.add_action_callback('set_language') do |_context, language|
          language = language.to_s
          Sketchup.write_default(SETTINGS_KEY, 'language', language) if %w[auto vi en].include?(language)
          send_state
        end
        dialog.add_action_callback('install_updates') do |_context|
          update_ids = current_products.select { |product| product[:action] == 'update' }.map { |product| product[:id] }
          if update_ids.empty?
            notify('info', 'Đã cập nhật', 'Các plugin đã cài đều đang ở phiên bản mới nhất.')
          else
            queue_plugins(update_ids)
          end
        end
      end

      # Bấm Hướng dẫn: tải trang mới nhất từ kho rồi mở. Mạng chậm (GUIDE_TIMEOUT giây), lỗi hoặc trang không hợp lệ thì
      # mở bản đang có trong thư mục guides (bản đi kèm gói hoặc bản tải lần trước); chưa có bản nào thì báo.
      def open_guide(plugin_id)
        id = plugin_id.to_s
        return UI.messagebox('Không tìm thấy hướng dẫn cho plugin này.') unless id.match?(PLUGIN_ID_PATTERN)

        @guide_dialogs ||= {}
        if @guide_dialogs[id] && @guide_dialogs[id].visible?
          @guide_dialogs[id].bring_to_front
          return
        end
        @guide_requests ||= {}
        return if @guide_requests[id]

        web_url = web_guide_url(id)
        if web_url
          fetch_web_guide(id, web_url) { fetch_guide(id) { show_guide(id) } }
        else
          fetch_guide(id) { show_guide(id) }
        end
      rescue StandardError => error
        UI.messagebox("Không thể mở hướng dẫn.\n#{error.message}")
      end

      # Địa chỉ trang hướng dẫn tương tác của plugin (catalog "guide_url"; Center có địa chỉ riêng), hoặc nil nếu không có
      # hay không đúng địa chỉ được phép. Địa chỉ phải nằm đúng thư mục guides/<id>/ của chính plugin đó.
      def web_guide_url(id)
        url = if id == 'center'
                "#{GUIDE_WEB_PREFIX}center/"
              else
                product = (@catalog || read_bundled_catalog)['products'].find { |item| item['id'] == id }
                product && product['guide_url']
              end
        url if url.is_a?(String) && url.match?(GUIDE_WEB_PATTERN) && url.start_with?("#{GUIDE_WEB_PREFIX}#{id}/")
      end

      # Kiểm tra trang tương tác còn tải được rồi mở; mạng chậm, lỗi hoặc không có mạng thì chạy khối dự phòng (trang hướng
      # dẫn chữ như cũ). Gọi một trong hai đúng một lần.
      def fetch_web_guide(id, url, &fallback)
        finished = false
        finish = lambda do |available|
          next if finished
          finished = true
          @guide_requests.delete(id)
          available ? show_web_guide(id, url) : fallback.call
        end
        request = Sketchup::Http::Request.new(url)
        @guide_requests[id] = request
        started = request.start { |_request, response| finish.call(response && response.status_code == 200) }
        return finish.call(false) unless started

        UI.start_timer(GUIDE_TIMEOUT, false) { finish.call(false) }
      rescue StandardError
        @guide_requests.delete(id)
        fallback.call
      end

      # Gọi khối đúng một lần: khi tải xong, khi lỗi, hoặc khi hết giờ chờ.
      def fetch_guide(id, &done)
        finished = false
        finish = lambda do
          next if finished
          finished = true
          @guide_requests.delete(id)
          done.call
        end
        request = Sketchup::Http::Request.new("#{GUIDE_BASE_URL}#{id}.html")
        @guide_requests[id] = request
        started = request.start do |_request, response|
          begin
            save_guide(id, response.body) if response && response.status_code == 200
          rescue StandardError => error
            @catalog_warning = "Không lưu được hướng dẫn #{id}: #{error.message}"
          end
          finish.call
        end
        return finish.call unless started

        UI.start_timer(GUIDE_TIMEOUT, false) { finish.call }
      rescue StandardError
        @guide_requests.delete(id)
        done.call
      end

      # Lưu trang đã kiểm tra vào thư mục guides (ghi file tạm rồi đổi tên). Trả về true nếu trang hợp lệ.
      def save_guide(id, body)
        return false unless valid_guide_html?(body)

        path = guide_path(id)
        return false unless path

        FileUtils.mkdir_p(File.dirname(path))
        data = body.dup.force_encoding(Encoding::BINARY)
        return true if File.file?(path) && File.binread(path) == data

        temp = "#{path}.tmp"
        begin
          File.binwrite(temp, data)
          File.rename(temp, path)
        ensure
          File.delete(temp) if File.file?(temp)
        end
        true
      end

      # Trang hướng dẫn tải từ mạng chỉ được là tài liệu tĩnh: không script, khung nhúng, form, thẻ base, meta refresh,
      # tài nguyên từ ngoài (src, url(), @import) và liên kết ra ngoài hoặc javascript:. Liên kết chỉ tới trang khác trong
      # guides hoặc #mục. Nhận chuỗi nhị phân (phản hồi mạng) nếu là UTF-8 hợp lệ.
      def valid_guide_html?(body)
        return false unless body.is_a?(String)
        return false unless body.bytesize.between?(MIN_GUIDE_BYTES, MAX_GUIDE_BYTES)

        text = body.dup.force_encoding(Encoding::UTF_8)
        return false unless text.valid_encoding?
        return false unless text.match?(/\A\s*<!doctype html>/i) && text.match?(%r{</html>\s*\z}i)
        return false if text.match?(/<\s*(?:script|iframe|frame|object|embed|applet|form|base)\b/i)
        return false if text.match?(/<\s*meta\b[^>]*http-equiv/i)
        return false if text.match?(/\b(?:src|srcset|action|formaction|poster|data|ping)\s*=\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|\/\/)/i)
        return false if text.match?(/<\s*link\b[^>]*\bhref\s*=\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|\/\/)/i)
        return false if text.match?(/\bhref\s*=\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|\/\/)/i)
        return false if text.match?(/url\(\s*["']?\s*(?:[a-z][a-z0-9+.-]*:|\/\/)/i)
        return false if text.match?(/@import/i)

        true
      end

      # Cửa sổ hướng dẫn dùng chung cho trang chữ (set_file) và trang tương tác trên mạng (set_url).
      def guide_dialog(id, key_suffix = '')
        product = (@catalog || read_bundled_catalog)['products'].find { |item| item['id'] == id }
        title = if product
                  product['name']
                else
                  "VGD #{id.split('_').map(&:capitalize).join(' ')}"
                end
        UI::HtmlDialog.new(
          dialog_title: "Hướng dẫn · #{title}",
          preferences_key: "com.vgd.center.guide#{key_suffix}.#{id}",
          scrollable: true,
          resizable: true,
          width: 980,
          height: 760,
          min_width: 620,
          min_height: 500,
          # STYLE_DIALOG như các plugin VGD khác: cửa sổ luôn nằm trên cửa sổ SketchUp. Kiểu STYLE_WINDOW (cửa sổ độc lập)
          # bị chìm xuống sau SketchUp khi bấm ra ngoài hoặc sau mỗi thao tác, trông như tự đóng.
          style: UI::HtmlDialog::STYLE_DIALOG
        )
      end

      def show_guide(id)
        path = guide_path(id)
        return UI.messagebox('Tài liệu hướng dẫn chưa có trong bản VGD Center này.') unless path && File.file?(path)

        guide = guide_dialog(id)
        @guide_dialogs[id] = guide
        guide.set_file(path)
        guide.set_on_closed { @guide_dialogs.delete(id) }
        guide.center
        guide.show
      rescue StandardError => error
        UI.messagebox("Không thể mở hướng dẫn.\n#{error.message}")
      end

      # Trang tương tác trên mạng. Cửa sổ này KHÔNG đăng ký callback Ruby nào (add_action_callback), nên mã trên trang không
      # điều khiển được SketchUp, model hay file của người dùng; chỉ giữ địa chỉ đã qua web_guide_url.
      def show_web_guide(id, url)
        guide = guide_dialog(id, '.web')
        @guide_dialogs[id] = guide
        guide.set_url(url)
        guide.set_on_closed { @guide_dialogs.delete(id) }
        guide.center
        guide.show
      rescue StandardError => error
        UI.messagebox("Không thể mở hướng dẫn.\n#{error.message}")
      end

      # File trang hướng dẫn trong thư mục guides: bản đi kèm gói hoặc bản tải lần trước từ kho.
      def guide_path(id)
        return nil unless id.to_s.match?(PLUGIN_ID_PATTERN)
        File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'guides', "#{id}.html")
      end

      # Khối (nếu có) được gọi đúng một lần khi kiểm tra xong, với true nếu tải được danh mục mới.
      def refresh_catalog(&done)
        (@catalog_waiters ||= []) << done if done
        refresh_center_update
        return if @catalog_request

        set_status('Đang kiểm tra phiên bản plugin…')
        @catalog_request = Sketchup::Http::Request.new(CATALOG_URL)
        started = @catalog_request.start do |_request, response|
          @catalog_request = nil
          if response && response.status_code == 200
            begin
              @catalog = validate_catalog(JSON.parse(response.body))
              @catalog_error = nil
              @last_sync = Time.now
              set_status('Đã làm mới danh sách phiên bản')
            rescue StandardError => error
              @catalog_error = "Danh sách phiên bản không hợp lệ: #{error.message}"
              load_fallback_catalog
            end
          else
            @catalog_error = 'Không thể kết nối máy chủ cập nhật; đang dùng danh sách phiên bản đi kèm.'
            load_fallback_catalog
          end
          send_state
          release_waiters(@catalog_waiters, @catalog_error.nil?)
        end
        unless started
          @catalog_request = nil
          @catalog_error = 'Không thể bắt đầu kiểm tra phiên bản; đang dùng danh sách đi kèm.'
          load_fallback_catalog
          send_state
          release_waiters(@catalog_waiters, false)
        end
      rescue StandardError => error
        @catalog_request = nil
        @catalog_error = "Không thể kiểm tra phiên bản: #{error.message}"
        load_fallback_catalog
        send_state
        release_waiters(@catalog_waiters, false)
      end

      def release_waiters(waiters, ok)
        waiting = Array(waiters).dup
        waiters.clear if waiters
        waiting.each { |done| done.call(ok) }
      end

      def read_bundled_center_release
        path = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'center-update.json')
        validate_center_release(JSON.parse(File.read(path, encoding: 'UTF-8')))
      rescue StandardError
        nil
      end

      def refresh_center_update(&done)
        (@center_waiters ||= []) << done if done
        return if @center_request

        @center_release ||= read_bundled_center_release
        @center_error = nil
        @center_request = Sketchup::Http::Request.new(CENTER_UPDATE_URL)
        send_state
        started = @center_request.start do |_request, response|
          @center_request = nil
          record_center_update_check
          if response && response.status_code == 200
            begin
              @center_release = validate_center_release(JSON.parse(response.body))
              @center_update_checked = true
              @center_error = nil
            rescue StandardError => error
              @center_update_checked = false
              @center_error = "Thông tin cập nhật VGD Center không hợp lệ: #{error.message}"
            end
          else
            @center_update_checked = false
            @center_error = 'Không thể kiểm tra phiên bản VGD Center.'
          end
          send_state
          release_waiters(@center_waiters, @center_update_checked)
        end
        unless started
          @center_request = nil
          record_center_update_check
          @center_update_checked = false
          @center_error = 'Không thể bắt đầu kiểm tra VGD Center.'
          send_state
          release_waiters(@center_waiters, false)
        end
      rescue StandardError => error
        @center_request = nil
        record_center_update_check
        @center_update_checked = false
        @center_error = "Không thể kiểm tra VGD Center: #{error.message}"
        send_state
        release_waiters(@center_waiters, false)
      end

      def auto_update_enabled?
        Sketchup.read_default(SETTINGS_KEY, 'auto_update', true) != false
      end

      def record_center_update_check
        @last_center_check = Time.now.strftime('%Y-%m-%d %H:%M:%S')
        Sketchup.write_default(SETTINGS_KEY, 'last_center_check', @last_center_check)
      end

      def uninstall_plugin(plugin_id)
        return notify('error', 'Đang có thao tác', 'Hãy đợi thao tác hiện tại hoàn tất.') if @busy
        id = plugin_id.to_s
        product = (@catalog || read_bundled_catalog)['products'].find { |item| item['id'] == id }
        return notify('error', 'Plugin không hợp lệ', 'Không tìm thấy plugin trong danh mục VGD.') unless product
        return notify('info', 'Plugin chưa được cài', "#{product['name']} hiện không có trên máy này.") unless find_installed_extension(product) || installed_version_for(id)

        plugin_root = File.expand_path(Sketchup.find_support_file('Plugins'))
        answer = UI.messagebox("Gỡ #{product['name']} khỏi SketchUp?\n\nCác tệp của plugin sẽ bị xóa. Hãy khởi động lại SketchUp sau khi gỡ.#{uninstall_warning(product)}", MB_YESNO)
        return unless answer == IDYES

        backup_dir = Dir.mktmpdir('vgd-center-uninstall-')
        moved = []
        begin
          # allowed_paths đã được validate_catalog kiểm tra (khớp danh sách có sẵn, hoặc theo quy tắc plugin mới).
          product['allowed_paths'].each do |listed_path|
            relative = listed_path.sub(%r{/\z}, '')
            target = safe_target(plugin_root, relative)
            next unless File.exist?(target) || File.symlink?(target)
            raise "Không thể gỡ đường dẫn liên kết: #{relative}" if File.symlink?(target)
            is_directory = listed_path.end_with?('/')
            raise "Cấu trúc cài đặt không đúng: #{relative}" if is_directory != File.directory?(target)

            backup = File.join(backup_dir, *relative.split('/'))
            FileUtils.mkdir_p(File.dirname(backup))
            FileUtils.mv(target, backup)
            moved << [backup, target]
          end
          raise 'Không tìm thấy tệp cài đặt để gỡ.' if moved.empty?
          InstallState.close_journal(id) # đã gỡ thì lần mở sau không khôi phục lại

          @uninstalled_ids ||= []
          @uninstalled_ids << id unless @uninstalled_ids.include?(id)
          (@installed_versions ||= {}).delete(id)
          FileUtils.remove_entry(backup_dir)
          backup_dir = nil
          send_state
          notify('success', 'Đã gỡ plugin', "Đã gỡ #{product['name']}. Hãy khởi động lại SketchUp để áp dụng.")
        rescue StandardError => error
          moved.reverse_each do |backup, target|
            FileUtils.mkdir_p(File.dirname(target))
            FileUtils.mv(backup, target) if File.exist?(backup)
          rescue StandardError
            nil
          end
          notify('error', 'Không thể gỡ plugin', error.message)
        ensure
          FileUtils.remove_entry(backup_dir) if backup_dir && File.directory?(backup_dir)
        end
      end

      # Ghi chú uninstall_note (nếu catalog có) thêm vào hộp thoại gỡ cài đặt.
      def uninstall_warning(product)
        note = product && product['uninstall_note']
        note ? "\n\n#{note}" : ''
      end

      def validate_center_release(release)
        raise 'sai phiên bản manifest' unless release.is_a?(Hash) && release['schema_version'] == 1
        version = release['version'].to_s
        raise 'VGD Center chỉ nhận bản stable dạng x.y.z' unless version.match?(/\A\d+\.\d+\.\d+\z/)
        download = release['download']
        raise 'thiếu gói cài VGD Center' unless download.is_a?(Hash)
        filename = "VGD_Center_v#{version}.rbz"
        raise 'tên gói VGD Center không khớp phiên bản' unless download['filename'] == filename
        url = download['url'].to_s
        allowed_prefixes = ["https://github.com/vuongpentax/VGD_Plugins/releases/download/", "https://raw.githubusercontent.com/vuongpentax/VGD_Plugins/main/shared/vgd-center/packages/"]
        raise 'nguồn tải VGD Center không được phép' unless allowed_prefixes.any? { |prefix| url.start_with?(prefix) } && url.end_with?("/#{filename}")
        size = Integer(download['size'])
        raise 'dung lượng gói VGD Center không hợp lệ' unless size.positive? && size <= MAX_PACKAGE_BYTES
        sha = download['sha256'].to_s.downcase
        raise 'SHA-256 VGD Center không hợp lệ' unless sha.match?(/\A[0-9a-f]{64}\z/)

        {
          'id' => 'center', 'name' => 'VGD Center', 'extension_name' => 'VGD Center',
          'version' => version, 'release_channel' => 'stable',
          'download' => { 'filename' => filename, 'url' => url, 'size' => size, 'sha256' => sha },
          'allowed_paths' => PLUGIN_LAYOUTS.fetch('center')[1]
        }
      end

      def install_all_plugins
        ids = current_products.select { |product| product[:compatible] && product[:action] == 'install' }.map { |product| product[:id] }
        if ids.empty?
          notify('info', 'Đã cài đủ plugin', 'Không còn plugin nào cần cài đặt. Có thể kiểm tra mục Cập nhật để xem phiên bản mới.')
        else
          queue_plugins(ids)
        end
      end

      def queue_center_update
        return notify('error', 'Đang có thao tác', 'Hãy đợi thao tác hiện tại hoàn tất.') if @busy
        return refresh_center_update unless @center_update_checked
        unless @center_release && compare_versions(active_center_version, @center_release['version']) < 0
          return notify('info', 'VGD Center đã mới nhất', "Bạn đang dùng VGD Center #{active_center_version}.")
        end

        @queue = [@center_release]
        @queue_total = 1
        @completed_count = 0
        @job_kind = :center
        @busy = true
        process_next
      end

      # Có nút Hướng dẫn nếu trang đã có trong thư mục guides, hoặc catalog khai báo "guide": true (trang nằm trong kho,
      # tải khi bấm nút).
      def guide_listed?(product)
        File.file?(guide_path(product['id']).to_s) || product['guide'] == true
      end

      def read_bundled_catalog
        path = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'catalog.json')
        validate_catalog(JSON.parse(File.read(path, encoding: 'UTF-8')))
      rescue StandardError => error
        @catalog_warning = "Không đọc được danh mục đi kèm: #{error.message}"
        { 'schema_version' => 1, 'channel' => 'latest', 'products' => [] }
      end

      def load_fallback_catalog
        @catalog = read_bundled_catalog
        set_status(@catalog_error || 'Đang dùng danh sách phiên bản đi kèm VGD Center')
      end

      def validate_catalog(catalog)
        raise 'sai phiên bản catalog' unless catalog.is_a?(Hash) && catalog['schema_version'] == 1
        raise 'catalog không ở kênh latest' unless catalog['channel'] == 'latest'
        products = catalog['products']
        raise 'thiếu danh sách plugin' unless products.is_a?(Array)

        ids = []
        warnings = []
        # Đường dẫn và tên extension đã bị plugin có sẵn chiếm; plugin mới không được trùng.
        # Gồm cả các mục tab Quản lý bảo vệ (Manager::SELF_NAMES), đặc biệt thư mục dữ liệu VGD_PluginManager:
        # không mục catalog nào được khai báo đường dẫn này.
        claimed = {
          paths: PLUGIN_LAYOUTS.values.flat_map { |layout| layout[1].map(&:downcase) } +
                 Manager::SELF_NAMES.flat_map { |name| [name.downcase, "#{name.downcase}/"] },
          names: PLUGIN_LAYOUTS.values.map { |layout| layout[0].downcase }
        }
        normalized = products.each_with_object([]) do |product, valid_products|
          # Products without a release are listed on the website only; skip them silently.
          next if product.is_a?(Hash) && product['lifecycle'] == 'in_development'
          id = product.is_a?(Hash) ? product['id'].to_s : ''
          begin
            raise 'mục plugin không hợp lệ' unless product.is_a?(Hash)
            known = ALLOWED_IDS.include?(id)
            unless known || (id.match?(PLUGIN_ID_PATTERN) && id != 'center')
              warnings << "Bỏ qua plugin có ID không hợp lệ: #{id.empty? ? '(không có ID)' : id}"
              next
            end
            raise "trùng plugin: #{id}" if ids.include?(id)
            ids << id
            if known
              expected_name, expected_paths = PLUGIN_LAYOUTS.fetch(id)
              legacy_name, legacy_paths = LEGACY_LAYOUTS[id]
              raise "tên extension không hợp lệ: #{id}" unless [expected_name, legacy_name].include?(product['extension_name'])
            end

            version = product['version'].to_s
            version_match = version.match(/\A(\d+)\.(\d+)\.(\d+)(?:-(alpha|beta)(?:\.(\d+))?)?\z/)
            raise "phiên bản không hợp lệ: #{id}" unless version_match
            release_channel = product['release_channel'].to_s
            expected_channel = version_match[4] || 'stable'
            raise "kênh phát hành không khớp phiên bản: #{id}" unless release_channel == expected_channel
            download = product['download']
            raise "thiếu gói tải: #{id}" unless download.is_a?(Hash)
            filename = download['filename'].to_s
            raise "tên gói không hợp lệ: #{id}" unless filename.match?(/\A[A-Za-z0-9_.-]+\.rbz\z/i)
            raise "tên gói không khớp phiên bản: #{id}" unless filename.include?(version)
            url = download['url'].to_s
            allowed_url = url.start_with?('https://raw.githubusercontent.com/vuongpentax/VGD_Plugins/') ||
                          url.start_with?('https://github.com/vuongpentax/VGD_Plugins/releases/download/')
            unless allowed_url && url.end_with?("/#{filename}")
              raise "nguồn tải không được phép: #{id}"
            end
            size = Integer(download['size'])
            raise "dung lượng gói không hợp lệ: #{id}" unless size.positive? && size <= MAX_PACKAGE_BYTES
            sha = download['sha256'].to_s.downcase
            raise "SHA-256 không hợp lệ: #{id}" unless sha.match?(/\A[0-9a-f]{64}\z/)
            paths = product['allowed_paths']
            raise "thiếu đường dẫn gói được phép: #{id}" unless paths.is_a?(Array) && !paths.empty?
            if known
              raise "cấu trúc gói không hợp lệ: #{id}" unless paths == expected_paths || paths == legacy_paths
            else
              validate_plugin_layout(product, claimed)
            end
            note = clean_uninstall_note(product['uninstall_note'])
            note ? product['uninstall_note'] = note : product.delete('uninstall_note')

            valid_products << product
          rescue StandardError => error
            warnings << "Bỏ qua mục #{id.empty? ? 'plugin' : id}: #{error.message}"
          end
        end
        @catalog_warning = warnings.empty? ? nil : warnings.first(3).join(' · ')
        catalog.merge('products' => normalized)
      end

      # Plugin mới chỉ được ghi đúng hai đường dẫn: loader VGD_*.rb / vgd_*.rb và thư mục cùng tên (không phân biệt hoa thường).
      # Không được trùng đường dẫn hay tên extension của plugin khác, nên một mục catalog không thể ghi đè plugin có sẵn.
      def validate_plugin_layout(product, claimed)
        id = product['id'].to_s
        name = product['extension_name'].to_s
        raise "tên extension không hợp lệ: #{id}" unless name.match?(EXTENSION_NAME_PATTERN)

        paths = product['allowed_paths']
        unless paths.length == 2 && paths.all? { |path| path.is_a?(String) && safe_relative_path?(path.chomp('/')) }
          raise "cấu trúc gói không hợp lệ: #{id}"
        end
        loader, folder = paths
        raise "loader không hợp lệ: #{id}" unless loader.match?(LOADER_PATTERN)
        unless folder.end_with?('/') && folder.chomp('/').downcase == File.basename(loader, '.rb').downcase
          raise "thư mục plugin không khớp loader: #{id}"
        end

        keys = [loader.downcase, folder.downcase]
        raise "đường dẫn trùng plugin khác: #{id}" if keys.any? { |key| claimed[:paths].include?(key) }
        raise "tên extension trùng plugin khác: #{id}" if claimed[:names].include?(name.downcase)

        claimed[:paths].concat(keys)
        claimed[:names] << name.downcase
      end

      # Ghi chú hiện trong hộp thoại gỡ cài đặt. Bỏ ký tự điều khiển; ghi chú quá dài hoặc rỗng thì bỏ qua.
      def clean_uninstall_note(note)
        return nil unless note.is_a?(String)
        text = note.gsub(/[\x00-\x09\x0B-\x1F\x7F]/, '').strip
        text.empty? || text.length > MAX_UNINSTALL_NOTE ? nil : text
      end

      def current_products
        catalog = @catalog || read_bundled_catalog
        sketchup_version = Sketchup.version.to_s
        errors = []
        current = catalog['products'].each_with_object([]) do |product, result|
          begin
            extension = find_installed_extension(product)
            installed_version = installed_version_for(product['id']) || (extension && extension.version.to_s)
            installed = !installed_version.to_s.empty?
            min_ok = compare_versions(sketchup_version, product['minimum_sketchup'].to_s) >= 0
            action = if !min_ok
                       nil
                     elsif !installed
                       'install'
                     elsif compare_versions(installed_version, product['version']) < 0
                       'update'
                     end
            result << {
              id: product['id'], name: product['name'], description: product['description'],
              version: product['version'], release_channel: product['release_channel'], icon: product['icon'], minimum_sketchup: product['minimum_sketchup'],
              installed: installed, installed_version: installed_version, action: action,
              compatible: min_ok, filename: product.dig('download', 'filename'),
              guide: guide_listed?(product)
            }
          rescue StandardError => error
            errors << "#{product['id']}: #{error.message}"
          end
        end
        @product_errors = errors
        set_status("Một số plugin không đọc được: #{errors.first(2).join(' · ')}") unless errors.empty?
        current
      rescue StandardError => error
        @product_errors = [error.message]
        set_status("Không đọc được danh sách extension: #{error.message}")
        []
      end

      def compare_versions(left, right)
        a_match = left.to_s.match(/\A(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?\z/)
        b_match = right.to_s.match(/\A(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?\z/)
        return 0 unless a_match && b_match
        a = a_match.captures.first(3).map(&:to_i)
        b = b_match.captures.first(3).map(&:to_i)
        3.times do |index|
          result = (a[index] || 0) <=> (b[index] || 0)
          return result unless result.zero?
        end
        a_pre = a_match[4]
        b_pre = b_match[4]
        return 0 if a_pre == b_pre
        return 1 if a_pre.nil?
        return -1 if b_pre.nil?
        a_ids = a_pre.split('.')
        b_ids = b_pre.split('.')
        [a_ids.length, b_ids.length].min.times do |index|
          a_id = a_ids[index]
          b_id = b_ids[index]
          next if a_id == b_id
          a_numeric = a_id.match?(/\A\d+\z/)
          b_numeric = b_id.match?(/\A\d+\z/)
          return a_id.to_i <=> b_id.to_i if a_numeric && b_numeric
          return -1 if a_numeric
          return 1 if b_numeric
          return a_id <=> b_id
        end
        a_ids.length <=> b_ids.length
      end

      def send_state
        return unless @dialog
        products = current_products
        product_warning = @product_errors && !@product_errors.empty? ? "Không đọc được plugin: #{@product_errors.first(2).join(' · ')}" : nil
        payload = {
          version: active_center_version,
          sketchup: Sketchup.version.to_s,
          products: products,
          center_update: center_update_state,
          settings: settings_state,
          message: [@catalog_error, @catalog_warning, product_warning].compact.uniq.join(' · ')
        }
        script = "window.VGD && window.VGD.receiveState(#{JSON.generate(payload).gsub('</', '<\\/')});"
        @dialog.execute_script(script)
      end

      def center_update_state
        latest = @center_release && @center_release['version']
        current = active_center_version
        state = if @center_request || !@center_update_checked
                  @center_error ? 'error' : 'checking'
                elsif latest && compare_versions(current, latest) < 0
                  'update'
                elsif latest && compare_versions(current, latest) > 0
                  'ahead'
                else
                  'latest'
                end
        { current_version: current, latest_version: latest, state: state, error: @center_error,
          last_checked: @last_center_check || Sketchup.read_default(SETTINGS_KEY, 'last_center_check', '') }
      end

      def active_center_version
        @center_update_applied || VERSION
      end

      def settings_state
        language = Sketchup.read_default(SETTINGS_KEY, 'language', 'vi').to_s
        language = 'vi' unless %w[auto vi en].include?(language)
        { language: language, auto_update: auto_update_enabled?,
          auto_update_plugins: auto_update_plugins_enabled? }
      end

      def set_status(message)
        return unless @dialog
        @dialog.execute_script("window.VGD && window.VGD.setStatus(#{JSON.generate(message)});")
      end

      def find_installed_extension(product)
        return nil if Array(@uninstalled_ids).include?(product['id'].to_s)
        extensions = Sketchup.extensions
        exact_match = extensions[product['extension_name']]
        return exact_match if exact_match

        matches = extensions.to_a.select do |extension|
          name = extension.name.to_s
          case product['id']
          when 'cabinet'
            name.match?(/\AVGD_Cabinet(?:\s|\z)/i)
          when 'library'
            name.casecmp('VGD_Library').zero?
          when 'bim'
            name.casecmp(PLUGIN_LAYOUTS['bim'][0]).zero? || name.casecmp(LEGACY_LAYOUTS['bim'][0]).zero?
          else
            false
          end
        end
        matches.max { |left, right| compare_versions(left.version.to_s, right.version.to_s) }
      end

      def installed_version_for(plugin_id)
        return nil if Array(@uninstalled_ids).include?(plugin_id.to_s)
        (@installed_versions || {})[plugin_id.to_s]
      end

      # Hòm thư góp ý: kiểm tra rồi gửi lên VGD Web; kết quả trả về giao diện qua window.VGD.feedbackResult.
      def submit_feedback(json)
        return if @feedback_sending

        input = begin
          JSON.parse(json.to_s)
        rescue JSON::ParserError
          nil
        end
        app = {
          'center_version' => VERSION, 'sketchup_version' => Sketchup.version.to_s,
          'os' => RUBY_PLATFORM, 'language' => Sketchup.read_default(SETTINGS_KEY, 'language', 'auto').to_s
        }
        payload, error = Feedback.build_payload(input, app, @feedback_images || [])
        return feedback_result(false, error) unless payload

        @feedback_sending = true
        Feedback.submit(payload) do |ok, reason|
          @feedback_sending = false
          @feedback_images = [] if ok
          send_feedback_images if ok
          feedback_result(ok, reason)
        end
      end

      def pick_feedback_image
        path = UI.openpanel('Chọn ảnh chụp màn hình', '', 'Ảnh|*.png;*.jpg;*.jpeg||')
        return unless path

        @feedback_images ||= []
        image, error = Feedback.read_image(path, @feedback_images)
        return feedback_result(false, error) unless image

        @feedback_images << image
        send_feedback_images
      end

      # Ảnh dán bằng Ctrl+V: giao diện gửi base64, Ruby giải mã rồi kiểm tra như ảnh chọn từ file.
      def paste_feedback_image(base64)
        @feedback_images ||= []
        bytes = begin
          base64.to_s.unpack1('m0')
        rescue ArgumentError
          nil
        end
        return feedback_result(false, 'Không đọc được ảnh đã dán.') unless bytes

        image, error = Feedback.image_from_bytes(bytes, "anh-dan-#{@feedback_images.size + 1}", @feedback_images)
        return feedback_result(false, error) unless image

        @feedback_images << image
        send_feedback_images
      end

      def remove_feedback_image(index)
        (@feedback_images || []).delete_at(index.to_i)
        send_feedback_images
      end

      # Giao diện chỉ nhận tên và dung lượng; dữ liệu ảnh ở lại phía Ruby.
      def send_feedback_images
        return unless @dialog

        list = (@feedback_images || []).map { |image| { 'name' => image['name'], 'size' => image['size'] } }
        @dialog.execute_script("window.VGD && window.VGD.feedbackImages(#{JSON.generate(list)});")
      end

      # Chủ dự án xem danh sách góp ý đã nhận. Mã quản trị chỉ dùng cho lần gọi này, không lưu lại.
      def load_feedback_list(code)
        return if @feedback_listing

        @feedback_listing = true
        Feedback.fetch_list(code) do |items, reason|
          @feedback_listing = false
          next unless @dialog

          @dialog.execute_script("window.VGD && window.VGD.feedbackList(#{JSON.generate(items)}, #{JSON.generate(reason.to_s)});")
        end
      end

      def feedback_result(ok, reason)
        return unless @dialog

        @dialog.execute_script("window.VGD && window.VGD.feedbackResult(#{ok ? 'true' : 'false'}, #{JSON.generate(reason.to_s)});")
      end

      def notify(kind, title, message)
        unless @dialog
          UI.messagebox("#{title}\n\n#{message}")
          return
        end
        script = "window.VGD && window.VGD.notify(#{JSON.generate(kind)}, #{JSON.generate(title)}, #{JSON.generate(message)});"
        @dialog.execute_script(script)
      end

      def queue_plugins(ids)
        return notify('error', 'Đang có thao tác', 'Hãy đợi thao tác hiện tại hoàn tất.') if @busy
        products = Array(ids).map do |id|
          @catalog['products'].find { |product| product['id'] == id.to_s }
        end.compact
        return notify('error', 'Plugin không có trong danh mục', 'Chỉ có thể cài plugin VGD đã được duyệt trong danh mục.') if products.empty?
        incompatible = products.find do |product|
          compare_versions(Sketchup.version.to_s, product['minimum_sketchup'].to_s) < 0
        end
        if incompatible
          return notify('error', 'SketchUp chưa tương thích', "#{incompatible['name']} cần SketchUp #{incompatible['minimum_sketchup']} trở lên.")
        end

        @queue = products
        @queue_total = products.length
        @completed_count = 0
        @job_kind = :plugins
        @busy = true
        process_next
      end

      def process_next
        product = @queue.shift
        unless product
          @busy = false
          send_state
          if @job_kind == :center
            @job_kind = nil
            notify('success', 'Đã cập nhật VGD Center', 'Hãy lưu model và khởi động lại SketchUp để nạp phiên bản mới.')
          else
            @job_kind = nil
            notify('success', 'Đã hoàn tất', "Đã cài hoặc cập nhật #{@completed_count} plugin. Hãy lưu model và khởi động lại SketchUp để nạp phiên bản mới.")
          end
          return
        end

        installed = find_installed_extension(product)
        installed_version = installed_version_for(product['id']) || (installed && installed.version.to_s)
        if installed_version && compare_versions(installed_version, product['version']) >= 0
          process_next
          return
        end

        download_and_install(product)
      end

      def download_and_install(product)
        fetch_and_install(product) do |title, error|
          if error
            stop_queue(title, error.message)
          else
            @completed_count += 1
            process_next
          end
        end
      end

      # Tải, kiểm tra và cài một gói, rồi gọi khối đúng một lần: không tham số khi xong, hoặc (tiêu đề, lỗi).
      # automatic: tự cập nhật lúc mở SketchUp, không hiện khung tiến độ và tự bỏ khi tải đứng quá lâu.
      def fetch_and_install(product, automatic: false, &done)
        package = product['download']
        finished = false
        stall_timer = nil
        finish = lambda do |title = nil, error = nil|
          next if finished
          finished = true
          UI.stop_timer(stall_timer) if stall_timer
          @download_request = nil
          done.call(title, error)
        end
        last_progress = Time.now
        report_progress(product['id'], 'Đang tải gói', 0, package['size']) unless automatic
        request = @download_request = Sketchup::Http::Request.new(package['url'])
        request.set_download_progress_callback do |current, total|
          last_progress = Time.now
          report_progress(product['id'], 'Đang tải gói', current, total) unless automatic
        end
        started = request.start do |_request, response|
          next if finished
          temp_path = nil
          begin
            raise NetworkError, 'Máy chủ không trả về gói cài đặt hợp lệ.' unless response && response.status_code == 200
            content = response.body
            raise 'Dung lượng tải về không khớp catalog.' unless content.bytesize == package['size']
            temp_path = File.join(Dir.tmpdir, "vgd_center_#{SecureRandom.hex(10)}.rbz")
            File.binwrite(temp_path, content)
            raise 'SHA-256 của gói không khớp catalog.' unless Digest::SHA256.file(temp_path).hexdigest == package['sha256']

            report_progress(product['id'], 'Đang xác minh và cài đặt', package['size'], package['size']) unless automatic
            install_verified_package(temp_path, product)
            safe_delete(temp_path)
          rescue Interrupt
            safe_delete(temp_path)
            finish.call('Đã hủy', RuntimeError.new('Bạn đã hủy thao tác cài đặt.'))
          rescue StandardError => error
            safe_delete(temp_path)
            finish.call('Không thể cài plugin', error)
          end
          finish.call
        end
        unless started
          return finish.call('Không thể tải plugin', NetworkError.new('SketchUp không thể bắt đầu yêu cầu tải xuống.'))
        end
        if automatic && !finished
          stall_timer = UI.start_timer(AutoUpdate::STALL_SECONDS / 4, true) do
            next if finished || Time.now - last_progress < AutoUpdate::STALL_SECONDS
            finish.call('Không thể tải plugin', NetworkError.new('Tải quá lâu không xong.'))
            request.cancel
          end
        end
      rescue StandardError => error
        finish.call('Không thể tải plugin', error)
      end

      def report_progress(plugin_id, phase, current, total)
        return unless @dialog
        payload = { id: plugin_id, phase: phase, current: current.to_i, total: total.to_i }
        @dialog.execute_script("window.VGD && window.VGD.progress(#{JSON.generate(payload)});")
      end

      def stop_queue(title, message)
        if @job_kind == :center
          title = 'Chưa cập nhật được VGD Center'
          if @completed_count.to_i.positive?
            message = "VGD Center chưa được thay đổi hoàn toàn. Hãy khởi động lại SketchUp rồi thử lại. #{message}"
          else
            message = "Không thể cài bản cập nhật VGD Center. #{message}"
          end
        elsif @completed_count.to_i.positive?
          title = 'Đã cài một phần'
          message = "Đã hoàn tất #{@completed_count} trong #{@queue_total} plugin trước khi gặp lỗi. Hãy lưu model, khởi động lại SketchUp rồi thử lại plugin còn lại. #{message}"
        end
        @queue = []
        @busy = false
        @job_kind = nil
        send_state
        notify('error', title, message)
      end

      def safe_delete(path)
        File.delete(path) if path && File.file?(path)
      rescue StandardError
        nil
      end

      def install_verified_package(archive_path, product)
        entries = read_archive_entries(archive_path)
        allowed_paths = product['allowed_paths']
        files = entries.reject { |entry| entry[:directory] }
        raise 'Gói không có file cài đặt.' if files.empty?
        unless files.any? { |entry| entry[:path] == allowed_paths.first }
          raise 'Gói không chứa loader của plugin đã khai báo.'
        end
        files.each do |entry|
          allowed = allowed_paths.any? do |path|
            path.end_with?('/') ? entry[:path].start_with?(path) : entry[:path] == path
          end
          raise "Gói chứa đường dẫn không được phép: #{entry[:path]}" unless allowed
        end

        InstallState.with_lock { install_with_backup(archive_path, product, files) }
      end

      # Sao lưu file sẽ bị thay, cài, đối chiếu file mã trên đĩa với gói. Lỗi thì trả lại bản cũ ngay; SketchUp tắt ngang
      # hoặc có file đang bị giữ thì nhật ký và bản sao lưu còn đó, lần mở sau khôi phục nốt (InstallState.recover).
      def install_with_backup(archive_path, product, files)
        plugin_root = InstallState.plugin_root
        backup_dir = InstallState.new_backup_dir
        begin
          previous = back_up_files(plugin_root, backup_dir, files)
          InstallState.open_journal(product, files, previous, backup_dir)
        rescue StandardError
          FileUtils.remove_entry(backup_dir) # chưa đụng gì tới plugin
          raise
        end
        begin
          installed = Sketchup.install_from_archive(archive_path, false)
          raise 'SketchUp không xác nhận cài đặt thành công.' unless installed
          missing = InstallState.changed_files(files.map { |file| [file[:path], file[:crc]] }.to_h)
          raise "Có #{missing.length} file chưa được ghi đúng (ví dụ: #{missing.first})." unless missing.empty?
        rescue StandardError, ScriptError, Interrupt => error
          restored = restore_archive_files(plugin_root, backup_dir, previous)
          InstallState.close_journal(product['id']) if restored
          raise error.is_a?(ScriptError) ? "Mã của gói bị lỗi: #{error.message}" : error
        end
        InstallState.close_journal(product['id'])
        InstallState.record_success(product['id'].to_s, product['version'].to_s)
        @center_update_applied = product['version'].to_s if product['id'] == 'center'
        @uninstalled_ids ||= []
        @uninstalled_ids.delete(product['id'].to_s)
        (@installed_versions ||= {})[product['id'].to_s] = product['version'].to_s
      end

      # Chép file đang có sang backup_dir. Trả về { đường dẫn => có sẵn trước khi cài hay không }.
      def back_up_files(plugin_root, backup_dir, files)
        files.each_with_object({}) do |entry, previous|
          target = safe_target(plugin_root, entry[:path])
          if File.file?(target) && !File.symlink?(target)
            backup = File.join(backup_dir, *entry[:path].split('/'))
            FileUtils.mkdir_p(File.dirname(backup))
            FileUtils.cp(target, backup)
            previous[entry[:path]] = true
          elsif File.exist?(target) || File.symlink?(target)
            raise "Không thể sao lưu đường dẫn cài hiện có: #{entry[:path]}"
          else
            previous[entry[:path]] = false
          end
        end
      end

      def safe_target(root, relative)
        raise 'Đường dẫn tuyệt đối không được phép.' unless safe_relative_path?(relative)
        raise 'Thư mục plugin là liên kết tượng trưng.' if File.symlink?(root)
        target = File.expand_path(File.join(root, *relative.split('/')))
        root_prefix = root.end_with?(File::SEPARATOR) ? root : root + File::SEPARATOR
        unless target.downcase.start_with?(root_prefix.downcase)
          raise 'Đường dẫn gói thoát khỏi thư mục plugin.'
        end
        cursor = root
        relative.split('/')[0...-1].each do |segment|
          cursor = File.join(cursor, segment)
          raise 'Thư mục đích là liên kết tượng trưng.' if File.symlink?(cursor)
          raise 'Đường dẫn đích không phải thư mục.' if File.exist?(cursor) && !File.directory?(cursor)
        end
        target
      end

      def safe_relative_path?(path)
        return false unless path.is_a?(String) && !path.empty?
        return false if path.include?("\0") || path.include?('\\') || path.start_with?('/')
        return false if path.match?(/\A[A-Za-z]:/)
        parts = path.split('/')
        !parts.any? { |part| part.empty? || part == '.' || part == '..' }
      end

      # Trả về true nếu mọi file đã về như trước khi cài.
      def restore_archive_files(plugin_root, backup_dir, previous)
        previous.map do |relative, existed|
          target = safe_target(plugin_root, relative)
          if existed
            backup = File.join(backup_dir, *relative.split('/'))
            next false unless File.file?(backup)
            unless File.file?(target) && FileUtils.identical?(backup, target)
              FileUtils.mkdir_p(File.dirname(target))
              FileUtils.cp(backup, target)
            end
            next FileUtils.identical?(backup, target)
          elsif File.file?(target) && !File.symlink?(target)
            File.delete(target)
          end
          true
        rescue StandardError
          false # vẫn thử các file còn lại
        end.all?
      end

      def read_archive_entries(path)
        bytes = File.binread(path)
        eocd = bytes.rindex("PK\x05\x06".b)
        raise 'Gói RBZ không phải ZIP hợp lệ.' unless eocd
        record = bytes.byteslice(eocd, 22)
        raise 'Thiếu thông tin kết thúc ZIP.' unless record && record.bytesize == 22
        signature, disk, central_disk, disk_entries, total_entries, central_size, central_offset, = record.unpack('VvvvvVVv')
        raise 'Định dạng ZIP không được hỗ trợ.' unless signature == 0x06054b50 && disk.zero? && central_disk.zero? && disk_entries == total_entries
        raise 'Gói ZIP quá lớn hoặc không hợp lệ.' if total_entries > MAX_ARCHIVE_FILES || central_offset + central_size > bytes.bytesize

        entries = []
        position = central_offset
        names = {}
        uncompressed_total = 0
        total_entries.times do
          header = bytes.byteslice(position, 46)
          raise 'Mục ZIP bị hỏng.' unless header && header.bytesize == 46
          fields = header.unpack('VvvvvvvVVVvvvvvVV')
          sig, _made_by, _needed, flags, _method, _time, _date, crc, compressed, uncompressed, name_length, extra_length, comment_length, _disk_start, _internal_attr, external_attr, = fields
          raise 'Mục ZIP không hợp lệ.' unless sig == 0x02014b50
          raise 'Không hỗ trợ gói ZIP mã hóa hoặc ZIP64.' if (flags & 1) != 0 || compressed == 0xffffffff || uncompressed == 0xffffffff
          name_bytes = bytes.byteslice(position + 46, name_length)
          raise 'Tên file trong ZIP không hợp lệ.' unless name_bytes && name_bytes.bytesize == name_length
          name = name_bytes.dup.force_encoding(Encoding::UTF_8)
          raise 'Tên file trong ZIP không phải UTF-8.' unless name.valid_encoding?
          directory = name.end_with?('/')
          relative = directory ? name[0...-1] : name
          raise 'Đường dẫn ZIP không an toàn.' unless safe_relative_path?(relative)
          key = relative.downcase
          raise 'Tên file ZIP bị trùng.' if names[key]
          names[key] = true
          unix_mode = (external_attr >> 16) & 0xffff
          raise 'Không hỗ trợ liên kết tượng trưng trong gói.' if (unix_mode & 0o170000) == 0o120000
          uncompressed_total += uncompressed
          raise 'Dung lượng giải nén vượt giới hạn.' if uncompressed_total > MAX_PACKAGE_BYTES
          entries << { path: relative, directory: directory, size: uncompressed, crc: crc }
          position += 46 + name_length + extra_length + comment_length
        end
        entries
      end

      unless file_loaded?(__FILE__)
        # Invoke through the module explicitly so SketchUp's toolbar command
        # does not depend on the callback's implicit `self` when it fires.
        command = UI::Command.new('VGD Center') { VGD::Center.show_dialog }
        command.tooltip = 'VGD Center'
        command.status_bar_text = 'Mở trung tâm cài đặt và cập nhật plugin VGD'
        icon = File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'icon.svg')
        command.small_icon = icon
        command.large_icon = icon
        menu = ::VGD.menu.add_submenu('VGD Center')
        menu.add_item(command)
        menu.add_item('Tải lại code') { VGD::Center.reload }
        toolbar = UI::Toolbar.new('VGD CEN')
        toolbar.add_item(command)
        toolbar.restore
        file_loaded(__FILE__)
        VGD::Center::Manager::Toggle.remember_startup
        VGD::Center.run_once_after(AutoUpdate::START_DELAY) { VGD::Center.auto_update_on_start }
        UI.start_timer(8.0, false) { VGD::Center::Manager.migrate_on_start }
      end
    end
  end
end
