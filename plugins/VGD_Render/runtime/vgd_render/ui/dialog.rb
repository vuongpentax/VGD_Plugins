# encoding: UTF-8
require 'base64'
require 'fileutils'
require_relative '../version'
require_relative '../core/mp4_export'
require_relative '../core/glb_writer'
require_relative '../core/model_export'
require_relative '../core/render_views'
require_relative '../core/render_materials'
require_relative '../core/render_env'
require_relative '../core/render_output'
require_relative '../core/render_objects'
require_relative '../core/render_queue'
require_relative '../core/render_look'
require_relative '../core/render_favorites'
require_relative '../core/live_sync'
module VGD
  module Render
    module Dialog
      extend self

      def visible?
        @dlg && @dlg.visible?
      end

      def busy?
        @busy || @render_busy ? true : false
      end

      def close
        return false if @dlg && @dlg.visible? && !confirm_close # lưu lỗi: giữ hộp thoại mở
        @close_confirmed = true # đã hỏi ở trên: khối set_can_close không hỏi lại
        mp4_discard
        render_out_discard
        flush_render_queue
        drop_render_job
        stop_live
        unwatch_models
        @dlg.close if @dlg
        @dlg = nil
      end

      # Trước khi đóng (nút X, nút toolbar, Tải lại code): còn segment hoặc scene chưa lưu thì hỏi có lưu vào model không.
      # Dữ liệu chưa lưu do giao diện gửi sang mỗi lần sửa (callback 'unsaved'), vì lúc đóng không đọc ngược từ JS được.
      # Luôn cho đóng (trả true), trừ khi lưu bị lỗi: giữ hộp thoại mở để không mất việc.
      def confirm_close
        return true if @close_confirmed
        data = @unsaved
        @unsaved = nil
        return true unless data && (data['segments'] || data['scenes'] || data['env'])
        parts = []
        parts << 'chuyển động (segment)' if data['segments']
        parts << 'scene / shot' if data['scenes']
        parts << 'môi trường (ánh sáng, vật liệu)' if data['env']
        answer = UI.messagebox("Có thay đổi #{parts.join(' và ')} chưa lưu.\n\nLưu vào model trước khi đóng?", MB_YESNO)
        return true unless answer == IDYES
        save_segments(data['segments'], data['orders']) if data['segments']
        save_scenes(data['scenes']['scenes'], data['scenes']['shots'], data['scenes']['clips']) if data['scenes']
        save_env(data['env'], data['env_images']) if data['env']
        true
      rescue StandardError => error
        @unsaved = data
        UI.messagebox("Lưu thất bại: #{error.message}\nHộp thoại được giữ mở để bạn bấm Lưu lại.")
        false
      end

      def show
        if visible?
          @dlg.bring_to_front
          return
        end
        @dlg = UI::HtmlDialog.new(dialog_title: 'VGD Render', preferences_key: 'VGDRender',
                                  width: 1040, height: 780, min_width: 800, min_height: 640,
                                  resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
        @unsaved = nil
        @close_confirmed = false
        @render_on = false
        @dlg.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'dialog.html'))
        callback('ready') do
          push_live_state
          if @open_render
            @open_render = false
            send_js('onOpenRender', {})
          end
          refresh_scope
          push_tree
          send_js('onVersion', 'version' => VERSION)
          send_js('onFfmpeg', 'ok' => mp4_available?)
        end
        callback('refresh') { refresh_scope && push_tree }
        callback('select') { |json| select_group(JSON.parse(json).fetch('key')) }
        callback('save_segments') { |json| parsed = JSON.parse(json); save_segments(parsed.fetch('segments'), parsed['orders']) }
        callback('save_scenes') { |json| parsed = JSON.parse(json); save_scenes(parsed.fetch('scenes'), parsed['shots'], parsed['clips']) }
        callback('save_env') { |json| data = JSON.parse(json); save_env(data.fetch('env'), data['images']) }
        callback('unsaved') { |json| data = JSON.parse(json); @unsaved = data['segments'] || data['scenes'] || data['env'] ? data : nil }
        callback('suggest_orders') { suggest_orders }
        callback('export') { export_svg }
        callback('export_views') { |json| start_export(JSON.parse(json || '{}')) }
        callback('save_image') { |json| save_image(JSON.parse(json)) }
        callback('export_done') { finish_export }
        callback('export_video') { |json| start_video(JSON.parse(json || '{}')) }
        callback('save_video') { |json| save_video(JSON.parse(json)) }
        callback('mp4_begin') { |json| mp4_guard { mp4_begin(JSON.parse(json)) } }
        callback('mp4_frame') { |json| mp4_guard { mp4_frame(JSON.parse(json)) } }
        callback('mp4_encode') { mp4_guard { mp4_encode } }
        callback('mp4_cancel') { mp4_cancel }
        callback('render_model') { |json| send_render_model(JSON.parse(json || '{}')['full'] != false) }
        callback('render_cancel') { cancel_render }
        callback('render_mode') { |json| render_mode(JSON.parse(json).fetch('on')) }
        callback('render_live') { |json| self.live = JSON.parse(json).fetch('on') }
        callback('render_view_sync') { |json| self.view_sync = JSON.parse(json).fetch('on') }
        callback('render_views') { push_views }
        callback('render_views_save') { |json| save_render_views(JSON.parse(json).fetch('views')) }
        callback('render_page_aspect') { |json| save_page_aspect(JSON.parse(json)) }
        callback('render_page_look') { |json| save_page_look(JSON.parse(json)) }
        callback('render_scene_mode') { |json| save_scene_mode(JSON.parse(json)) }
        callback('render_materials') { push_materials }
        callback('render_material_save') { |json| save_render_material(JSON.parse(json)) }
        callback('render_image_part') { |json| receive_image_part(JSON.parse(json)) }
        callback('render_images') { |json| send_images(JSON.parse(json)['ids']) }
        callback('render_material_writeback') { |json| writeback_render_material(JSON.parse(json)) }
        callback('render_library_search') { |json| library_search(JSON.parse(json)) }
        callback('render_library_get') { |json| library_get(JSON.parse(json)) }
        callback('render_env') { push_env }
        callback('render_env_save') { |json| save_render_env(JSON.parse(json)) }
        callback('render_env_hdri') { |json| send_env_hdri(JSON.parse(json)['id']) }
        callback('render_light_add') { |json| add_render_light(JSON.parse(json)) }
        callback('render_light_save') { |json| save_render_light(JSON.parse(json)) }
        callback('render_light_delete') { |json| delete_render_light(JSON.parse(json)) }
        callback('render_light_tool') { |json| light_tool(JSON.parse(json)) }
        callback('render_asset_get') { |json| asset_get(JSON.parse(json)) }
        callback('render_asset_add') { |json| add_render_asset(JSON.parse(json)) }
        callback('render_scatter_add') { |json| add_render_scatter(JSON.parse(json)) }
        callback('render_scatter_save') { |json| save_render_scatter(JSON.parse(json)) }
        callback('render_scatter_delete') { |json| delete_render_scatter(JSON.parse(json)) }
        callback('render_out_begin') { |json| render_out_begin(JSON.parse(json)) }
        callback('render_out_pick') { |json| render_out_pick(JSON.parse(json)) }
        callback('render_out_part') { |json| render_out_guard { render_out_part(JSON.parse(json)) } }
        callback('render_out_end') { render_out_end }
        callback('render_out_cancel') { render_out_discard }
        callback('render_object_info') { |json| render_object_info(JSON.parse(json)) }
        callback('render_object_select') { |json| render_object_select(JSON.parse(json)) }
        callback('render_queue') { push_render_queue }
        callback('render_favorites') { push_favorites }
        callback('render_favorites_save') { |json| save_favorites(JSON.parse(json)) }
        callback('render_queue_save') { |json| save_render_queue(JSON.parse(json)) }
        @dlg.set_can_close { confirm_close }
        @dlg.set_on_closed { mp4_discard; render_out_discard; drop_render_job; stop_live; unwatch_models }
        @dlg.show
        watch_models
      end

      def callback(name, &block)
        @dlg.add_action_callback(name) do |_context, payload|
          begin
            block.call(payload)
          rescue StandardError => error
            send_js('onError', 'message' => error.message)
          end
        end
      end

      SCENE_SINGLE_TRIANGLES = 20_000   # nhỏ hơn mức này gửi một lần như cũ; lớn hơn thì chia nhiều đợt
      SCENE_CHUNK_BYTES = 1_500_000     # mỗi đợt (execute_script) tối đa khoảng bằng này, trừ một mảnh đơn lẻ lớn hơn

      # Gửi hình học sang hộp thoại. Model lớn (hàng trăm nghìn tam giác) không nhét vào một lệnh execute_script
      # (chuỗi quá dài làm đơ hoặc mất dữ liệu): chia vật liệu và mảnh thành nhiều đợt, giao diện ghép lại rồi mới dựng.
      def send_scene(scene)
        return send_js('onScene', scene) if scene['triangles'].to_i <= SCENE_SINGLE_TRIANGLES
        send_js('onSceneBegin', {})
        send_scene_chunks('materials', scene['materials'] || [])
        send_scene_chunks('parts', scene['parts'] || [])
        send_js('onSceneEnd', 'triangles' => scene['triangles'])
      end

      def send_scene_chunks(key, items)
        return unless @dlg
        strings = []
        size = 0
        flush = lambda do
          next if strings.empty?
          @dlg.execute_script("VGD.onSceneChunk({\"#{key}\":[#{strings.join(',')}]})")
          strings = []
          size = 0
        end
        items.each do |item|
          text = JSON.generate(item)
          flush.call if !strings.empty? && size + text.bytesize > SCENE_CHUNK_BYTES
          strings << text
          size += text.bytesize
        end
        flush.call
      end

      RENDER_CHUNK = 2_000_000 # ký tự base64 mỗi lần execute_script (bội số của 4: giao diện giải mã riêng từng đoạn)

      RENDER_SLICE = 0.05 # giây mỗi lượt đọc model, rồi nhường SketchUp (hộp thoại vẽ màn chờ, nhận nút Hủy)
      PROGRESS_AFTER = 0.5 # giây: cập nhật LiveSync đọc lâu hơn chừng này mới hiện màn chờ (đọc đủ thì hiện ngay)

      # Chế độ Render: đọc CẢ model đang mở (mọi thứ đang thấy, không theo phạm vi đã chọn của sơ đồ), ghi GLB và gửi
      # sang giao diện từng đoạn base64 (HtmlDialog không có kênh nhị phân; trang mở bằng file:// nên JS không đọc được
      # file tạm). Trong lúc đọc và gửi busy? đúng (chặn Tải lại code).
      # full = false (LiveSync): chỉ gửi mesh đã đổi kể từ lần trước (LiveSync::Changes), vị trí mọi bản đặt vẫn gửi lại.
      # Lần đầu, đổi model, hay lần trước lỗi / bị hủy thì gửi đủ.
      # Đọc từng lượt (từ 0.20.0-beta.50): mỗi lượt RENDER_SLICE giây (ModelExport::Job), giữa các lượt báo tiến trình
      # (VGD.onRenderProgress) và chờ UI.start_timer, để SketchUp không đứng hình và nút Hủy (render_cancel) bấm được.
      # Model nhỏ đọc xong ngay trong lượt đầu: gửi luôn như trước, không hiện màn chờ tiến trình.
      def send_render_model(full = true)
        return if @render_busy
        @render_busy = true
        @render_paused = false
        model = Sketchup.active_model
        full = true if @render_known.nil? || @tracker.nil? || !@tracker.model.equal?(model)
        started = Time.now
        if full
          start_live(model)
          known = {}
        else
          known = LiveSync.apply(@render_known, @tracker.changes)
          @tracker.changes.clear
        end
        @render_known = nil # lỗi hay hủy giữa chừng thì lần sau gửi đủ
        @render_job = { job: ModelExport::Job.new(model, known), model: model, full: full, started: started, clock: clock }
        render_step(@render_job)
      rescue StandardError => error
        render_failed(error)
      end

      # Một lượt đọc. Lượt cũ còn hẹn giờ sau khi đã hủy / đọc lần mới thì bỏ qua.
      def render_step(state)
        @render_timer = nil
        return unless state.equal?(@render_job)
        job = state[:job]
        return render_finish(state) if job.step(clock + (@render_slice || RENDER_SLICE))
        elapsed = clock - state[:clock]
        if state[:full] || elapsed >= PROGRESS_AFTER
          send_js('onRenderProgress', 'stage' => 'read', 'frac' => job.progress.round(4), 'full' => state[:full],
                                      'faces' => job.faces_done, 'total' => job.faces_total, 'ms' => (elapsed * 1000).round)
        end
        @render_timer = UI.start_timer(0, false) { render_step(state) }
      rescue StandardError => error
        render_failed(error)
      end

      def render_finish(state)
        model = state[:model]
        full = state[:full]
        data, stats, sent = state[:job].result
        glb = GlbWriter.build(**data)
        @render_known = sent
        stats['export_ms'] = ((Time.now - state[:started]) * 1000).round
        stats['bytes'] = glb.bytesize
        encoded = [glb].pack('m0')
        meta = { 'stats' => stats, 'update' => !full }
        meta['camera'] = ModelExport.camera(model.active_view) if full
        send_js('onRenderBegin', meta)
        (0...encoded.size).step(RENDER_CHUNK) { |offset| send_js('onRenderChunk', encoded[offset, RENDER_CHUNK]) }
        send_js('onRenderEnd', {})
        push_views if full
        push_env if full
        push_materials # vật liệu SketchUp thêm / xóa / đổi tên đi kèm thay đổi hình
        drop_render_job
      end

      def render_failed(error)
        drop_render_job
        @render_known = nil
        send_js('onRenderError', 'message' => "Không đọc được model: #{error.class}: #{error.message}")
      end

      # Nút Hủy trên màn chờ. Đang đọc: dừng, bỏ hết phần đã đọc (khung render giữ nguyên, model SketchUp không đổi).
      # Ruby đã gửi xong (giao diện đang nhận / dựng): giao diện tự bỏ model đó, ở đây chỉ quên các mesh đã gửi.
      # Sau Hủy, LiveSync không tự đọc lại (tránh đọc lại cả file nặng ngay sau khi vừa hủy): chờ người dùng bấm
      # Đồng bộ hay Nhập model, lần đó đọc đủ.
      def cancel_render
        state = @render_job
        drop_render_job
        @render_known = nil
        @render_paused = true
        send_js('onRenderCancelled', 'full' => state ? state[:full] : nil) # giao diện chờ lời này rồi mới nhận tiến trình lần sau
      end

      # Bỏ lần đọc đang chạy, không báo gì (đóng cửa sổ, xong, lỗi).
      def drop_render_job
        stop_timer(:@render_timer)
        @render_job = nil
        @render_busy = false
      end

      # ---- LiveSync và đồng bộ góc nhìn (như bộ nút đồng bộ của D5 trên toolbar SketchUp).
      LIVE_DELAY = 0.4  # giây yên lặng sau thay đổi cuối cùng rồi mới gửi (gom các thay đổi liên tiếp, Undo nhiều lần)
      VIEW_INTERVAL = 1.0 / 60  # giây tối thiểu giữa hai lần gửi camera khi đồng bộ góc nhìn (tối đa 60 lần / giây)
      PREFS = 'VGD_Render'.freeze

      def live?
        Sketchup.read_default(PREFS, 'live_sync', true) ? true : false
      end

      def view_sync?
        Sketchup.read_default(PREFS, 'view_sync', false) ? true : false
      end

      def live=(on)
        Sketchup.write_default(PREFS, 'live_sync', on ? true : false)
        push_live_state
        live_changed if on && @tracker && @tracker.changes.any?
      end

      def view_sync=(on)
        Sketchup.write_default(PREFS, 'view_sync', on ? true : false)
        watch_view
        push_live_state
        send_camera(true) if on
      end

      def toggle_live
        self.live = !live?
      end

      def toggle_view_sync
        self.view_sync = !view_sync?
      end

      # Nút Đồng bộ trên toolbar: cửa sổ đang đóng thì mở thẳng vào chế độ Render; đang mở thì bật Render và gửi phần
      # đã đổi ngay (kể cả khi tắt LiveSync), như Single Sync của D5.
      def sync_now
        unless visible?
          @open_render = true
          show
          return
        end
        if @render_on
          send_render_model(false)
        else
          send_js('onOpenRender', {})
        end
      end

      # Giao diện báo bật / tắt chế độ Render. Theo dõi model vẫn chạy khi tắt (để biết phần đổi), chỉ không gửi.
      def render_mode(on)
        @render_on = on ? true : false
        # Đã mở file khác lúc đang ở Sơ đồ: model trong khung render là của file cũ, đọc lại cả model mới.
        return send_render_model(true) if @render_on && @tracker && !@tracker.model.equal?(Sketchup.active_model)
        watch_view
        watch_selection
        live_changed if @render_on && @tracker && @tracker.changes.any?
      end

      def push_live_state
        send_js('onRenderLive', 'live' => live?, 'view' => view_sync?)
      end

      def start_live(model)
        stop_live
        @tracker = LiveSync::Tracker.new(model, on_pages: method(:pages_changed), on_undo: method(:undone)) { live_changed }
        watch_view
        watch_selection
        watch_env(model)
      end

      # ---- Góc nhìn (tab Góc nhìn của khung render): Scene SketchUp (chỉ đọc) và góc nhìn đã lưu trong model.
      PAGES_DELAY = 0.3 # giây: gom nhiều lần báo của SketchUp (thêm Scene báo cả thêm lẫn đổi nội dung)

      def push_views(message = nil, error: nil)
        return unless @dlg
        data = RenderViews.payload(Sketchup.active_model)
        data['message'] = message if message
        data['error'] = error if error
        send_js('onRenderViews', data)
      end

      # Giao diện gửi CẢ danh sách góc nhìn đã lưu sau mỗi lần lưu / đổi tên / xóa / cập nhật. Lỗi thì gửi lại bản đang
      # có trong model kèm lời báo (giao diện không bị kẹt ở trạng thái đang lưu).
      def save_render_views(views)
        saved = nil
        busy { saved = RenderViews.write(Sketchup.active_model, views) }
        push_views("Đã lưu #{saved.size} góc nhìn vào model. Dùng Ctrl+Z trong SketchUp để hoàn tác.")
      rescue StandardError => e
        push_views(nil, error: "Không lưu được góc nhìn: #{e.message}")
      end

      # Tỉ lệ khung hình theo Scene SketchUp (từ 0.20.0-beta.45): data {id, name, aspect | nil}. Gửi lại danh sách sau khi
      # ghi; lỗi (Scene đã đổi, tỉ lệ lạ) thì gửi bản trong model kèm lời báo.
      def save_page_aspect(data)
        busy { RenderViews.set_page_aspect(Sketchup.active_model, data['id'], data['name'], data['aspect']) }
        push_views('Đã lưu tỉ lệ khung hình theo Scene. Dùng Ctrl+Z trong SketchUp để hoàn tác.')
      rescue StandardError => e
        push_views(nil, error: "Không lưu được tỉ lệ khung hình: #{e.message}")
      end

      # Thiết lập theo Scene SketchUp (từ 0.20.0-beta.51, nút Cập nhật / Dán): data {id, name, look | nil}.
      def save_page_look(data)
        busy { RenderLook.set_page_look(Sketchup.active_model, data['id'], data['name'], data['look']) }
        push_views('Đã lưu thiết lập vào Scene. Dùng Ctrl+Z trong SketchUp để hoàn tác.')
      rescue StandardError => e
        push_views(nil, error: "Không lưu được thiết lập Scene: #{e.message}")
      end

      # Cách lưu Scene của model: data {mode: 'separate' | 'all'}.
      def save_scene_mode(data)
        busy { RenderLook.set_mode(Sketchup.active_model, data['mode']) }
        push_views
      rescue StandardError => e
        push_views(nil, error: "Không đổi được cách lưu Scene: #{e.message}")
      end

      def pages_changed
        return if @pages_timer
        @pages_timer = UI.start_timer(PAGES_DELAY, false) do
          @pages_timer = nil
          push_views if @render_on
        end
      end

      # ---- Vật liệu (tab Vật liệu của khung render): danh sách vật liệu SketchUp và thiết lập đã lưu trong model.
      UNDO_DELAY = 0.1 # giây: đọc model sau khi SketchUp hoàn tác xong (không đọc trong lúc observer đang báo)

      def push_materials(extra = {})
        return unless @dlg
        send_js('onRenderMaterials', RenderMaterials.payload(Sketchup.active_model).merge(extra))
      end

      # Giao diện gửi thiết lập của MỘT vật liệu ({key, settings | null, seq}) mỗi lần sửa xong (nhả thanh kéo, chọn mẫu).
      # seq gửi lại để giao diện biết bản này đã gồm lần sửa nào. Lỗi thì gửi lại bản trong model kèm lời báo.
      def save_render_material(data)
        seq = data['seq'].is_a?(Integer) ? data['seq'] : nil
        uploads = @image_uploads || {}
        busy { RenderMaterials.write(Sketchup.active_model, data['key'], data['settings'], uploads.select { |_id, part| part[:done] }.transform_values { |part| part[:data] }) }
        @image_uploads = nil # ảnh đã ghi vào model (hoặc không dùng tới)
        push_materials('seq' => seq)
      rescue StandardError => e
        push_materials('seq' => seq, 'error' => "Không lưu được vật liệu: #{e.message}")
      end

      # Ghi màu / ảnh màu của thiết lập Render vào vật liệu SketchUp ({key, seq}). Vật liệu SketchUp đổi nên gửi lại phần
      # hình dùng nó ngay (kể cả khi tắt LiveSync), rồi gửi bảng kèm seq và lời báo.
      def writeback_render_material(data)
        seq = data['seq'].is_a?(Integer) ? data['seq'] : nil
        model = Sketchup.active_model
        _map, material, notes = busy { RenderMaterials.write_back(model, data['key']) }
        @tracker.changes.material(material.entityID) if @tracker && @tracker.model.equal?(model)
        send_render_model(false)
        text = "Đã ghi vào vật liệu SketchUp \"#{material.display_name}\" (Ctrl+Z trong SketchUp để hoàn tác)"
        push_materials('seq' => seq, 'notice' => text + (notes.empty? ? '.' : "; #{notes.join('; ')}."))
      rescue StandardError => e
        push_materials('seq' => seq, 'error' => "Không ghi được vào vật liệu SketchUp: #{e.message}")
      end

      # ---- Môi trường (tab Môi trường của khung render, core/render_env.rb): mặt trời theo ngày, giờ, vị trí địa lý.
      ENV_DELAY = 0.2 # giây: gom nhiều lần báo khi kéo thanh giờ trong cửa sổ Shadows của SketchUp

      def push_env(extra = {})
        return unless @dlg
        send_js('onRenderEnv', RenderEnv.payload(Sketchup.active_model).merge(extra))
      end

      # Giao diện gửi CẢ thiết lập môi trường ({settings, seq}) mỗi lần chỉnh xong; ảnh HDRI mới đã gửi lên trước bằng
      # render_image_part (cùng đường với ảnh vật liệu). Lỗi thì gửi lại bản trong model.
      def save_render_env(data)
        seq = data['seq'].is_a?(Integer) ? data['seq'] : nil
        settings = data['settings']
        id = settings.is_a?(Hash) && settings['sky'].is_a?(Hash) ? settings['sky']['hdri'] : nil
        part = id && @image_uploads && @image_uploads[id]
        uploads = part && part[:done] ? { id => part[:data] } : {}
        busy do
          model = Sketchup.active_model
          RenderEnv.write(model, settings, uploads, RenderLook.hdri_ids(model))
        end
        @image_uploads.delete(id) if part && @image_uploads
        push_env('seq' => seq)
      rescue StandardError => e
        push_env('seq' => seq, 'error' => "Không lưu được môi trường: #{e.message}")
      end

      # Ảnh HDRI đã lưu trong model cho giao diện, từng đoạn RENDER_CHUNK: VGD.onRenderEnvHdri {id, data, done} | {id, error}.
      def send_env_hdri(id)
        url = RenderEnv.hdri(Sketchup.active_model, id)
        return send_js('onRenderEnvHdri', 'id' => id.to_s, 'error' => 'Không thấy ảnh HDRI trong model.') unless url
        (0...url.size).step(RENDER_CHUNK) do |offset|
          send_js('onRenderEnvHdri', 'id' => id, 'data' => url[offset, RENDER_CHUNK], 'done' => offset + RENDER_CHUNK >= url.size)
        end
      end

      # ---- Đèn (tab Đèn của khung render, core/render_lights.rb). Thêm / xóa là đổi model: gửi lại phần đổi ngay (kể
      # cả khi tắt LiveSync), đèn mới hiện trong khung render. Sửa thiết lập: giao diện đã đổi đèn, Ruby chỉ ghi và xác nhận.
      # Kết quả thêm / xóa cho giao diện: VGD.onRenderLightResult {pid (đèn vừa thêm)} | {error}.
      def add_render_light(data)
        model = Sketchup.active_model
        instance = busy { RenderLights.place(model, data['type'], data['point'], data['normal']) }
        send_js('onRenderLightResult', 'pid' => instance.persistent_id)
        send_render_model(false)
      rescue StandardError => e
        send_js('onRenderLightResult', 'error' => "Không thêm được đèn: #{e.message}")
      end

      def save_render_light(data)
        seq = data['seq'].is_a?(Integer) ? data['seq'] : nil
        settings = busy { RenderLights.write(Sketchup.active_model, data['pid'], data['settings']) }
        send_js('onRenderLightSaved', 'pid' => data['pid'], 'seq' => seq, 'settings' => settings)
      rescue StandardError => e
        send_js('onRenderLightSaved', 'pid' => data['pid'], 'seq' => seq, 'error' => "Không lưu được đèn: #{e.message}")
      end

      def delete_render_light(data)
        busy { RenderLights.delete(Sketchup.active_model, data['pid']) }
        send_js('onRenderLightResult', {})
        send_render_model(false)
      rescue StandardError => e
        send_js('onRenderLightResult', 'error' => "Không xóa được đèn: #{e.message}")
      end

      # Vùng rải (tab Mô hình): tạo từ nhóm đang chọn trong SketchUp, sửa, bỏ. Kết quả VGD.onRenderScatterResult
      # ({pid} | {} | {error}) rồi gửi lại model; lưu thiết lập trả VGD.onRenderScatterSaved {pid, seq, settings | error}.
      def add_render_scatter(data)
        instance = busy { RenderScatter.create(Sketchup.active_model, data['settings']) }
        send_js('onRenderScatterResult', 'pid' => instance.persistent_id)
        send_render_model(false)
      rescue StandardError => e
        send_js('onRenderScatterResult', 'error' => "Không tạo được vùng rải: #{e.message}")
      end

      def save_render_scatter(data)
        seq = data['seq'].is_a?(Integer) ? data['seq'] : nil
        settings = busy { RenderScatter.write(Sketchup.active_model, data['pid'], data['settings']) }
        send_js('onRenderScatterSaved', 'pid' => data['pid'], 'seq' => seq, 'settings' => settings)
      rescue StandardError => e
        send_js('onRenderScatterSaved', 'pid' => data['pid'], 'seq' => seq, 'error' => "Không lưu được vùng rải: #{e.message}")
      end

      def delete_render_scatter(data)
        busy { RenderScatter.delete(Sketchup.active_model, data['pid']) }
        send_js('onRenderScatterResult', {})
        send_render_model(false)
      rescue StandardError => e
        send_js('onRenderScatterResult', 'error' => "Không bỏ được vùng rải: #{e.message}")
      end

      # Nút Đặt trong SketchUp của tab Đèn: bật công cụ Đặt đèn với loại đang chọn (bấm trong khung nhìn SketchUp).
      def light_tool(data)
        Sketchup.active_model.select_tool(LightTool.new(data['type']))
      end

      # Công cụ Đặt đèn vừa thêm đèn: khung Render đang mở thì gửi phần đổi ngay và chọn đèn đó.
      def light_placed(instance)
        return unless visible? && @render_on
        send_js('onRenderLightResult', 'pid' => instance.persistent_id)
        send_render_model(false)
      end

      # Đổi giờ đổ bóng, vị trí địa lý trong SketchUp: gửi lại (mặt trời Theo SketchUp đi theo ngay).
      class EnvWatcher
        def initialize(&block)
          @block = block
        end

        def onShadowInfoChanged(_info, _type)
          @block.call
        end
      end

      def watch_env(model)
        unwatch_env
        return unless model.respond_to?(:shadow_info) && model.shadow_info
        @env_watch = [model.shadow_info, EnvWatcher.new { env_changed }]
        @env_watch[0].add_observer(@env_watch[1])
      end

      def unwatch_env
        @env_watch[0].remove_observer(@env_watch[1]) if @env_watch
        @env_watch = nil
        stop_timer(:@env_timer)
      end

      def env_changed
        return if @env_timer
        @env_timer = UI.start_timer(ENV_DELAY, false) do
          @env_timer = nil
          push_env if @render_on
        end
      end

      # ---- Thư viện vật liệu CC0 (core/render_library.rb): tìm và tải qua Sketchup::Http::Request (không chặn SketchUp).
      # Kết quả gửi VGD.onRenderLibrary {seq, source, items, more | error}; bộ ảnh gửi VGD.onRenderLibraryFile từng đoạn
      # {seq, index, count, name, data, done} (giao diện đọc như ảnh người dùng chọn) hoặc {seq, error}.
      def library_search(data)
        seq = data['seq']
        source = data['source']
        query = data['query'].to_s
        page = data['page'].to_i
        done = lambda do |result, error|
          send_js('onRenderLibrary', { 'seq' => seq, 'source' => source }.merge(error ? { 'error' => error } : result))
        end
        @library_lists ||= {} # danh sách Poly Haven (texture, HDRI) tải một lần, lọc trên máy
        if @library_lists[source]
          return done.call(RenderLibrary.parse_polyhaven_list(@library_lists[source], query, page), nil)
        end
        http_get(RenderLibrary.list_url(source, query, page), RenderLibrary::LIST_MAX_BYTES) do |body, error|
          next done.call(nil, error) if error
          if source != 'ambientcg'
            @library_lists[source] = body
            done.call(RenderLibrary.parse_polyhaven_list(body, query, page), nil)
          else
            done.call(RenderLibrary.parse_ambientcg_list(body), nil)
          end
        end
      rescue StandardError => e
        send_js('onRenderLibrary', 'seq' => seq, 'source' => source, 'error' => e.message)
      end

      def library_get(data)
        seq = data['seq']
        source = data['source']
        id = data['id'].to_s
        fail_with = ->(message) { send_js('onRenderLibraryFile', 'seq' => seq, 'error' => "Không tải được vật liệu: #{message}") }
        files = RenderLibrary.cached(source, id)
        return send_library_files(seq, files) unless files.empty?
        if source == 'polyhaven' || source == 'polyhaven_hdri'
          http_get(RenderLibrary.files_url(id), RenderLibrary::LIST_MAX_BYTES) do |body, error|
            next fail_with.call(error) if error
            begin
              list = source == 'polyhaven' ? RenderLibrary.parse_polyhaven_files(body) : RenderLibrary.parse_polyhaven_hdri(body)
              download_all(list, []) do |got, err|
                next fail_with.call(err) if err
                send_library_files(seq, RenderLibrary.store(source, id, got))
              end
            rescue StandardError => e
              fail_with.call(e.message)
            end
          end
        elsif source == 'ambientcg'
          zip = data['zip'].to_s
          raise ArgumentError, 'địa chỉ tải không thuộc ambientCG.' unless RenderLibrary.allowed_url?(zip)
          http_get(zip, RenderLibrary::FILE_MAX_BYTES) do |body, error|
            next fail_with.call(error) if error
            begin
              images = RenderLibrary.zip_images(body)
              raise ArgumentError, 'gói tải về không có ảnh.' if images.empty?
              send_library_files(seq, RenderLibrary.store(source, id, images))
            rescue StandardError => e
              fail_with.call(e.message)
            end
          end
        else
          raise ArgumentError, 'nguồn thư viện không hợp lệ.'
        end
      rescue StandardError => e
        fail_with.call(e.message)
      end

      # Mục yêu thích của thư viện (render_favorites.rb): đọc khi mở thư viện, ghi mỗi lần đánh / bỏ sao.
      def push_favorites
        send_js('onRenderFavorites', 'items' => RenderFavorites.read)
      end

      def save_favorites(data)
        RenderFavorites.write(data['items'])
      rescue StandardError => e
        send_js('onRenderFavorites', 'error' => "Không lưu được mục yêu thích: #{e.message}")
      end

      # ---- Mô hình thư viện (tab Mô hình, core/render_assets.rb): tìm như thư viện vật liệu (nguồn polyhaven_model).
      # Tải mô hình (hoặc đọc cache) rồi gửi một file .gltf tự chứa từng đoạn: VGD.onRenderAsset {id, data, done} hoặc
      # {id, error}.
      def asset_get(data)
        id = data['id'].to_s
        fail_with = ->(message) { send_js('onRenderAsset', 'id' => id, 'error' => "Không tải được mô hình: #{message}") }
        files = RenderLibrary.cached_model(id)
        return send_asset(id, files) unless files.empty?
        http_get(RenderLibrary.files_url(id), RenderLibrary::LIST_MAX_BYTES) do |body, error|
          next fail_with.call(error) if error
          begin
            download_all(RenderLibrary.parse_polyhaven_model(body), []) do |got, err|
              next fail_with.call(err) if err
              begin
                send_asset(id, RenderLibrary.store_model(id, got))
              rescue StandardError => e
                fail_with.call(e.message)
              end
            end
          rescue StandardError => e
            fail_with.call(e.message)
          end
        end
      rescue StandardError => e
        fail_with.call(e.message)
      end

      def send_asset(id, files)
        text = RenderLibrary.embed_gltf(files)
        (0...text.size).step(RENDER_CHUNK) do |offset|
          send_js('onRenderAsset', 'id' => id, 'data' => text[offset, RENDER_CHUNK], 'done' => offset + RENDER_CHUNK >= text.size)
        end
      end

      # Thêm hộp thay thế của mô hình tại điểm bấm (như thêm đèn): gửi lại phần đổi ngay. VGD.onRenderAssetResult {pid} |
      # {error}.
      def add_render_asset(data)
        instance = busy { RenderAssets.place(Sketchup.active_model, data, data['point']) }
        send_js('onRenderAssetResult', 'pid' => instance.persistent_id)
        send_render_model(false)
      rescue StandardError => e
        send_js('onRenderAssetResult', 'error' => "Không thêm được mô hình: #{e.message}")
      end

      # Tải lần lượt từng ảnh (Poly Haven): xong hết thì gọi khối với [{name, data}], lỗi thì dừng.
      def download_all(list, got, &block)
        return block.call(got, nil) if list.empty?
        file = list.first
        http_get(file['url'], RenderLibrary::FILE_MAX_BYTES) do |body, error|
          next block.call(nil, error) if error
          download_all(list.drop(1), got + [{ 'name' => file['name'], 'data' => body }], &block)
        end
      end

      def send_library_files(seq, files)
        files.each_with_index do |file, index|
          url = RenderLibrary.data_url(file)
          (0...url.size).step(RENDER_CHUNK) do |offset|
            send_js('onRenderLibraryFile', 'seq' => seq, 'index' => index, 'count' => files.size, 'name' => file['name'],
                                           'data' => url[offset, RENDER_CHUNK], 'done' => offset + RENDER_CHUNK >= url.size)
          end
        end
      end

      # GET bất đồng bộ; khối nhận (body, nil) hoặc (nil, lời báo). Chỉ máy chủ của thư viện.
      def http_get(url, max_size, &block)
        raise ArgumentError, 'địa chỉ không thuộc thư viện.' unless RenderLibrary.allowed_url?(url)
        request = Sketchup::Http::Request.new(url, Sketchup::Http::GET)
        request.headers = { 'User-Agent' => "VGD Render #{VERSION} (SketchUp plugin)" }
        (@http_requests ||= []) << request # giữ tham chiếu tới khi xong (không bị dọn giữa chừng)
        started = request.start do |_request, response|
          @http_requests.delete(request)
          code = response ? response.status_code.to_i : 0
          body = response && response.body
          if code == 200 && body && body.bytesize <= max_size
            block.call(body.b, nil)
          else
            block.call(nil, code == 200 ? 'dữ liệu quá lớn.' : "máy chủ trả lỗi (HTTP #{code}). Kiểm tra mạng rồi thử lại.")
          end
        end
        return if started
        @http_requests.delete(request)
        block.call(nil, 'SketchUp không gửi được yêu cầu tải.')
      end

      # Ảnh PBR gửi lên từng đoạn (như GLB gửi xuống) trước lần lưu thiết lập dùng nó: {id, data, done}. Chỉ giữ trong bộ nhớ
      # tới lần lưu kế tiếp; quá UPLOAD_MAX ký tự thì bỏ hết (giao diện báo lỗi khi lưu: thiếu ảnh).
      UPLOAD_MAX = 64_000_000

      def receive_image_part(data)
        id = data['id']
        return unless id.is_a?(String) && id.match?(RenderMaterials::IMAGE_ID) && data['data'].is_a?(String)
        @image_uploads ||= {}
        part = (@image_uploads[id] ||= { data: +'', done: false })
        part[:data] << data['data']
        part[:done] = data['done'] == true
        @image_uploads = nil if @image_uploads.values.sum { |p| p[:data].bytesize } > UPLOAD_MAX
      end

      # Ảnh đã lưu trong model cho giao diện (bộ nhớ ảnh của giao diện mất khi đóng cửa sổ): từng đoạn RENDER_CHUNK.
      def send_images(ids)
        RenderMaterials.images(Sketchup.active_model, ids).each do |id, url|
          (0...url.size).step(RENDER_CHUNK) do |offset|
            send_js('onRenderImage', 'id' => id, 'data' => url[offset, RENDER_CHUNK], 'done' => offset + RENDER_CHUNK >= url.size)
          end
        end
      end

      def undone
        return if @undo_timer
        @undo_timer = UI.start_timer(UNDO_DELAY, false) do
          @undo_timer = nil
          next unless @render_on
          push_materials
          push_env
          # Hoàn tác sửa đèn (thuộc tính của bản đặt): gửi lại vị trí và thiết lập đèn cùng các node (không đọc lại mặt).
          @tracker.changes.touch if @tracker
          live_changed
        end
      end

      def stop_live
        @tracker.stop if @tracker
        @tracker = nil
        unwatch_env
        @render_known = nil
        unwatch_view
        unwatch_selection
        stop_timer(:@live_timer)
        stop_timer(:@view_timer)
        stop_timer(:@pages_timer)
        stop_timer(:@undo_timer)
      end

      def live_changed
        @live_last = Time.now
        return unless @render_on && live? && @live_timer.nil?
        @live_timer = UI.start_timer(LIVE_DELAY, false) { live_tick }
      end

      def live_tick
        @live_timer = nil
        return unless @dlg && @render_on && live? && @tracker && @tracker.changes.any?
        return if @render_paused # vừa bấm Hủy đọc model: chờ người dùng bấm Đồng bộ / Nhập model
        # Vẫn đang có thay đổi (hoặc đang gửi lần trước): chờ thêm.
        return live_changed_later if @render_busy || Time.now - @live_last < LIVE_DELAY * 0.9
        send_render_model(false)
      end

      def live_changed_later
        @live_timer = UI.start_timer(LIVE_DELAY, false) { live_tick }
      end

      def watch_view
        want = @dlg && @render_on && view_sync? && @tracker
        if want && @view_watcher.nil?
          @view_target = @tracker.model.active_view
          @view_watcher = LiveSync::ViewWatcher.new(method(:view_changed))
          @view_last = nil # khung render có thể đã mất camera (trang nạp lại): lần đổi sau gửi lại
          @view_target.add_observer(@view_watcher)
        elsif !want
          unwatch_view
        end
      end

      def unwatch_view
        @view_target.remove_observer(@view_watcher) if @view_watcher && @view_target
      rescue StandardError
        nil
      ensure
        @view_watcher = nil
        @view_target = nil
      end

      # Camera đổi: đủ lâu từ lần gửi trước thì gửi ngay; chưa thì hẹn một lần cho hết nhịp (gửi camera mới nhất lúc đó).
      def view_changed
        return if @view_timer
        wait = @view_sent ? VIEW_INTERVAL - (clock - @view_sent) : 0
        return send_camera if wait <= 0
        @view_timer = UI.start_timer(wait, false) do
          @view_timer = nil
          send_camera
        end
      end

      # force: gửi cả khi camera không đổi (vừa bật đồng bộ).
      def send_camera(force = false)
        return unless @dlg && @render_on && view_sync?
        cam = ModelExport.camera(Sketchup.active_model.active_view)
        return if !force && cam == @view_last
        @view_last = cam
        @view_sent = clock
        send_js('onRenderCamera', cam)
      end

      def clock
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def stop_timer(name)
        timer = instance_variable_get(name)
        UI.stop_timer(timer) if timer
        instance_variable_set(name, nil)
      end

      def send_js(fn, data)
        @dlg.execute_script("VGD.#{fn}(#{JSON.generate(data)})") if @dlg
      end

      # Phạm vi = các đối tượng đang chọn trong model lúc bấm Làm mới.
      # Đổi lựa chọn trong model thì phải bấm Làm mới để cập nhật.
      def refresh_scope
        @scope_model = Sketchup.active_model
        @scope_ids = @scope_model.selection.to_a.map(&:entityID)
        true
      end

      # entityID chỉ có nghĩa trong đúng model lúc bấm Làm mới. Đã đổi sang file SketchUp khác thì phạm vi cũ bị bỏ
      # (không tìm theo số trong model mới, vì có thể trùng số với đối tượng khác).
      def scope_entities(model)
        return [] unless @scope_model.equal?(model)
        (@scope_ids || []).map { |id| model.find_entity_by_id(id) }.compact
      end

      def scope_tree(model)
        ModelIO.read_entities(scope_entities(model))
      end

      # Đơn vị chiều dài của file SketchUp đang mở (cài đặt Model Info > Units), để giao diện hiện khoảng cách đúng đơn vị đó.
      # Không đọc được thì dùng mm (đơn vị trong dữ liệu 3D).
      LENGTH_UNITS = { 0 => 'in', 1 => 'ft', 2 => 'mm', 3 => 'cm', 4 => 'm' }.freeze

      def length_unit(model)
        LENGTH_UNITS.fetch(model.options['UnitsOptions']['LengthUnit'], 'mm')
      rescue StandardError
        'mm'
      end

      def push_tree
        model = Sketchup.active_model
        entities = scope_entities(model)
        scene = Scene.build_from(entities)
        tree = numbered_tree(model, entities, scene)
        send_js('onTree', 'nodes' => tree, 'message' => scope_message(entities, tree))
        send_scene(scene)
        send_js('onUnits', 'unit' => length_unit(model))
        push_segments(model, entities)
        push_scenes(model, entities)
        send_js('onEnv', 'env' => Phasing.read_env(model), 'images' => Phasing.read_env_images(model))
      end

      # Segment chuyển động đọc từ model. Lỗi đọc thì báo, không làm hỏng sơ đồ (model giữ nguyên).
      def push_segments(model, entities)
        keys = node_keys_by_entity(ModelIO.read_entities(entities))
        resolve = lambda do |pid|
          entity = model.find_entity_by_persistent_id(pid)
          entity && [entity.entityID, keys[entity.entityID]]
        end
        raw = Phasing.read(model)
        decoded = Phasing.decode(raw, resolve)
        # Chỉ hiện segment của món đang chọn; segment của món khác giữ lại để ghi lại khi lưu (không mất, không lẫn vào timeline này).
        shown, @hidden_segments = Phasing.partition(decoded['segments'])
        send_js('onSegments', 'segments' => shown, 'missing' => decoded['missing'], 'stored' => !raw.nil? && !shown.empty?)
      rescue ArgumentError => error
        @hidden_segments = []
        send_js('onSegmentsError', 'message' => error.message)
      end

      # Ghi segment vào model: khóa nhóm -> persistent_id của từng bản trong phạm vi đang chọn.
      # orders: số thứ tự lắp tính từ timeline ([{key, order}], order nil = bỏ số), ghi lên cấu kiện cùng lúc (không đọc lại cây).
      def save_segments(segments, orders = nil)
        model = Sketchup.active_model
        entities = scope_entities(model)
        tree = ModelIO.read_entities(entities)
        pids_for = lambda do |key|
          node = Tree.find(tree, key)
          node ? node['ids'].map { |id| model.find_entity_by_id(id) }.compact.map(&:persistent_id) : []
        end
        data = Phasing.encode(Phasing.merge_hidden(segments, @hidden_segments || []), pids_for)
        busy { Phasing.write(model, data) }
        message = segments_message(segments.size, data['missing'])
        message += timeline_orders(model, orders) if orders.is_a?(Array) && !orders.empty?
        send_js('onToast', 'message' => message)
      end

      def timeline_orders(model, orders)
        changes = orders.to_h { |item| [item.fetch('key'), item.fetch('order')] }
        tree = scope_tree(model)
        orders_message(changes.size, busy { ModelIO.apply_orders(model, tree, Tree.plan(tree, changes)) })
      end

      def orders_message(count, result)
        text = " Đã cập nhật số thứ tự lắp theo timeline (#{count} cấu kiện)."
        return text if result[:skipped].zero?
        text + " Bỏ qua #{result[:skipped]} đối tượng bị khóa (mở khóa rồi bấm Lưu chuyển động lại)."
      end

      # Scene (góc nhìn + nhóm đang ẩn) đọc từ model. Lỗi đọc thì báo, không làm hỏng sơ đồ (model giữ nguyên).
      def push_scenes(model, entities)
        keys = node_keys_by_entity(ModelIO.read_entities(entities))
        resolve = lambda do |pid|
          entity = model.find_entity_by_persistent_id(pid)
          entity && [entity.entityID, keys[entity.entityID]]
        end
        decoded = Phasing.decode_scenes(Phasing.read_scenes(model), resolve)
        send_js('onScenes', 'scenes' => decoded['scenes'], 'shots' => decoded['shots'], 'clips' => decoded['clips'], 'missing' => decoded['missing'])
      rescue ArgumentError => error
        send_js('onScenesError', 'message' => error.message)
      end

      # Ghi scene vào model: khóa nhóm ẩn -> persistent_id của từng bản trong phạm vi đang chọn.
      def save_scenes(scenes, shots = [], clips = [])
        model = Sketchup.active_model
        entities = scope_entities(model)
        tree = ModelIO.read_entities(entities)
        pids_for = lambda do |key|
          node = Tree.find(tree, key)
          node ? node['ids'].map { |id| model.find_entity_by_id(id) }.compact.map(&:persistent_id) : []
        end
        data = Phasing.encode_scenes(scenes, pids_for, shots, clips)
        busy { Phasing.write_scenes(model, data) }
        send_js('onToast', 'message' => "Đã lưu #{scenes.size} scene và #{data['shots'].size} shot. Dùng Ctrl+Z để hoàn tác.")
      end

      # Môi trường (ánh sáng, chỉnh vật liệu) ghi vào model trong một thao tác; vật liệu gốc SketchUp không đổi.
      def save_env(env, images = nil)
        busy { Phasing.write_env(Sketchup.active_model, env, images) }
        send_js('onToast', 'message' => 'Đã lưu môi trường (ánh sáng, vật liệu) vào model. Dùng Ctrl+Z để hoàn tác.')
      end

      def segments_message(count, missing)
        return "Đã lưu #{count} segment chuyển động. Dùng Ctrl+Z để hoàn tác." if missing.zero?
        "Đã lưu #{count} segment. Bỏ qua #{missing} cấu kiện không còn trong model."
      end

      def node_keys_by_entity(nodes, keys = {})
        nodes.each do |node|
          node['ids'].each { |id| keys[id] = node['key'] }
          node_keys_by_entity(node['children'], keys)
        end
        keys
      end

      def scope_message(entities, tree)
        return 'Hãy chọn đối tượng trong model rồi bấm Làm mới.' if entities.empty?
        return 'Vùng chọn không có nhóm hoặc component nào.' if tree.empty?
        nil
      end

      # Cây có số nhãn cho các nhóm có hình học; khớp với số hiện trên mô hình 3D.
      def numbered_tree(model, entities = scope_entities(model), scene = Scene.build_from(entities))
        ids = scene['parts'].map { |part| part['id'] }.compact
        Tree.number(ModelIO.read_entities(entities), ids)
      end

      def suggest_orders
        model = Sketchup.active_model
        tree = numbered_tree(model)
        suggested = Tree.suggest(tree, ModelIO.node_positions(model, tree))
        send_js('onSuggested', 'changes' => suggested.map { |key, order| { 'key' => key, 'order' => order } })
      end

      def base_name(model)
        model.path.to_s.empty? ? 'so-do' : File.basename(model.path, '.skp')
      end

      def select_group(key)
        model = Sketchup.active_model
        node = Tree.find(scope_tree(model), key)
        raise ArgumentError, 'Không tìm thấy cấu kiện, hãy làm mới sơ đồ.' unless node
        count = ModelIO.select(model, node['ids'])
        send_js('onToast', 'message' => "Đã chọn #{count} bản \"#{node['name']}\" trong model.")
      end

      def export_svg
        path = UI.savepanel('Xuất sơ đồ lắp ráp', '', 'so-do-lap-rap.svg')
        return unless path
        path += '.svg' unless path.downcase.end_with?('.svg')
        busy { File.write(path, Tree.svg(scope_tree(Sketchup.active_model)), mode: 'wb') }
        send_js('onToast', 'message' => "Đã xuất sơ đồ: #{path}")
      end

      # Xuất ảnh các góc: giao diện vẽ bằng three.js (style mặc định SketchUp giả lập), rồi gửi từng ảnh về đây ghi ra file.
      IMAGE_FORMATS = %w[png jpg].freeze
      VIDEO_FORMATS = %w[webm mp4].freeze

      # Đuôi file người dùng gõ trong hộp lưu quyết định định dạng; không gõ thì dùng định dạng đã chọn.
      # Trả về [đường dẫn đã chuẩn hóa, định dạng].
      def resolve_format(path, allowed, fallback)
        ext = File.extname(path).delete('.').downcase
        return ["#{path}.#{fallback}", fallback] if ext.empty?
        raise ArgumentError, "Định dạng .#{ext} không được hỗ trợ. Chọn: #{allowed.join(', ')}." unless allowed.include?(ext)
        [path, ext]
      end

      def start_export(payload)
        model = Sketchup.active_model
        fallback = IMAGE_FORMATS.include?(payload['format']) ? payload['format'] : 'png'
        chosen = UI.savepanel('Lưu ảnh các góc, cụm và bước', '', "#{base_name(model)}.#{fallback}")
        return unless chosen
        path, format = resolve_format(chosen, IMAGE_FORMATS, fallback)
        @export = {
          'folder' => File.dirname(path),
          'base' => File.basename(path, File.extname(path)),
          'format' => format,
          'files' => []
        }
        send_js('onExport', 'format' => format)
      end

      # Video lắp ráp: chọn nơi lưu, giao diện quay bằng MediaRecorder rồi gửi file về đây (MP4 chỉ khi máy hỗ trợ).
      VIDEO_EXT = %w[webm mp4].freeze

      def start_video(payload)
        model = Sketchup.active_model
        fallback = VIDEO_FORMATS.include?(payload['format']) ? payload['format'] : 'webm'
        chosen = UI.savepanel('Lưu video lắp ráp', '', "#{base_name(model)}-lap-rap.#{fallback}")
        return unless chosen
        path, format = resolve_format(chosen, VIDEO_FORMATS, fallback)
        @video = { 'path' => path, 'format' => format }
        send_js('onVideo', 'format' => format)
      end

      # Video quay trong giao diện (WebM hoặc MP4): ghi file vào đường dẫn người dùng đã chọn khi bắt đầu xuất.
      def save_video(payload)
        raise 'Chưa chọn nơi lưu video.' unless @video && @video['path']
        ext = payload.fetch('ext')
        raise ArgumentError, "Định dạng video không khớp: #{ext}" unless VIDEO_EXT.include?(ext) && ext == @video['format']
        path = @video['path']
        data = payload.fetch('data').sub(%r{\Adata:video/[a-z0-9.+-]+;base64,}, '')
        busy { File.binwrite(path, Base64.decode64(data)) }
        @video = nil
        send_js('onToast', 'message' => "Đã lưu video: #{path}")
      end

      # Video MP4 bằng ffmpeg đi kèm (xem mp4_export.rb): giao diện vẽ từng khung PNG gửi sang, Ruby ghép nền rồi chuyển file về nơi đã chọn.
      # Dùng chung cho Sơ đồ (owner mặc định, nơi lưu từ start_video, trả lời onMp4*) và video khung Render khi trình duyệt
      # không mã hóa được H.264 (owner 'render', nơi lưu từ render_out_begin, trả lời onRenderMp4*). Mỗi lúc một phiên ghép.
      RENDER_MP4_ADVICE = 'Hãy thử cỡ video nhỏ hơn hoặc ít khung / giây hơn, hoặc dùng SketchUp 2024 trở lên.'.freeze
      MP4_LIMITS = { 'width' => 16..8192, 'height' => 16..8192, 'fps' => 1..120, 'bps' => 100_000..200_000_000, 'total' => 1..36_000 }.freeze
      MP4_POLL_SECONDS = 0.4

      def code_dir
        File.dirname(__dir__.dup.force_encoding(Encoding::UTF_8)) # thư mục mã (cha của ui/), nơi có ffmpeg/
      end

      def mp4_available?
        Mp4Export.available?(Mp4Export.platform, code_dir)
      end

      def mp4_render?
        @mp4_owner == 'render'
      end

      # Nơi lưu file MP4 của phiên ghép (nil: chưa chọn).
      def mp4_target
        return @render_out && @render_out.path_for('', 'mp4') if mp4_render?
        @video && @video['path'] && @video['format'] == 'mp4' ? @video['path'] : nil
      end

      def mp4_js(name, data)
        send_js("#{mp4_render? ? 'onRenderMp4' : 'onMp4'}#{name}", data)
      end

      def mp4_begin(payload)
        @mp4_owner = payload['owner'] == 'render' ? 'render' : 'diagram'
        raise 'Chưa chọn nơi lưu video MP4.' unless mp4_target
        platform = Mp4Export.platform
        raise 'Máy này chưa có ffmpeg đi kèm để xuất MP4.' unless mp4_available?
        values = MP4_LIMITS.map do |key, range|
          value = Integer(payload.fetch(key))
          raise ArgumentError, "Thông số video không hợp lệ: #{key} = #{value}." unless range.cover?(value)
          [key, value]
        end.to_h
        mp4_discard
        @mp4 = Mp4Export.new_job(width: values['width'], height: values['height'], fps: values['fps'], bps: values['bps'],
                                 total: values['total'], exe: Mp4Export.binary(platform, code_dir), platform: platform,
                                 advice: mp4_render? ? RENDER_MP4_ADVICE : nil)
        mp4_js('Ready', {})
      end

      def mp4_frame(payload)
        raise 'Không có phiên ghép MP4 đang chạy.' unless @mp4
        index = Integer(payload.fetch('index'))
        busy { @mp4.write_frame(index, payload.fetch('data')) }
        mp4_js('Ack', 'index' => index)
      end

      def mp4_encode
        raise 'Không có phiên ghép MP4 đang chạy.' unless @mp4
        @mp4.start
        @mp4_timer = UI.start_timer(MP4_POLL_SECONDS, true) { mp4_poll }
      end

      def mp4_poll
        return unless @mp4
        state = @mp4.poll
        case state[:status]
        when :running
          mp4_js('Progress', 'fraction' => state[:progress])
        when :done
          mp4_finish
        when :failed
          message = state[:message]
          mp4_discard
          mp4_js('Failed', 'message' => message)
        end
      end

      # Chuyển file đã ghép về nơi người dùng chọn. Thất bại (ví dụ file đang mở) thì báo rõ, không để mất công ghép: file vẫn nằm ở thư mục tạm cho tới khi đóng.
      def mp4_finish
        target = mp4_target
        busy { mp4_render? ? @render_out.place(@mp4.output, '', 'mp4') : FileUtils.mv(@mp4.output, target) }
        mp4_discard
        @video = nil unless mp4_render?
        mp4_js('Done', 'path' => target)
      rescue StandardError => error
        message = "Ghép xong nhưng không lưu được vào #{target}: #{error.message}"
        mp4_discard
        mp4_js('Failed', 'message' => message)
      end

      def mp4_cancel
        mp4_discard
        mp4_js('Failed', 'cancelled' => true, 'message' => 'Đã hủy xuất MP4.')
      end

      # Dừng bộ hẹn giờ, dừng ffmpeg nếu còn chạy và xóa thư mục tạm.
      def mp4_discard
        UI.stop_timer(@mp4_timer) if @mp4_timer
        @mp4_timer = nil
        @mp4.cancel if @mp4
        @mp4 = nil
      end

      # Lỗi trong lúc ghép: dọn sạch và báo để giao diện thôi chờ (nếu không, giao diện đứng chờ khung tiếp theo).
      def mp4_guard
        yield
      rescue StandardError => error
        mp4_discard
        mp4_js('Failed', 'message' => error.message)
      end

      # Xuất từ khung Render (tab Xuất, render_output.rb): chọn nơi lưu, giao diện gửi từng đoạn, mỗi đoạn trả lời
      # onRenderOutAck để giao diện gửi đoạn kế (không dồn hàng chục MB vào hàng đợi một lúc).
      # Hàng chờ (data['path']): nơi lưu đã chọn lúc thêm việc (render_out_pick), không hỏi lại.
      def render_out_begin(data)
        spec, fallback = render_out_spec(data)
        if data.key?('path')
          problem = queued_path_problem(data['path'])
          return send_js('onRenderOut', 'error' => problem) if problem
          chosen = data['path']
        else
          chosen = UI.savepanel(spec[:title], '', RenderOutput.default_name(Sketchup.active_model.path, data['kind'], fallback))
          return send_js('onRenderOut', 'cancelled' => true) unless chosen
        end
        path, format = resolve_format(chosen, spec[:formats], fallback)
        render_out_discard
        @render_out = RenderOutput::Job.new(path)
        send_js('onRenderOut', 'ok' => true, 'format' => format, 'name' => File.basename(path))
      end

      # Thêm việc vào hàng chờ render: chọn nơi lưu ngay, trả đường dẫn cho giao diện giữ (chưa mở lần xuất).
      def render_out_pick(data)
        spec, fallback = render_out_spec(data)
        id = data['id'].is_a?(Integer) ? data['id'] : nil
        chosen = UI.savepanel(spec[:title], '', RenderOutput.default_name(Sketchup.active_model.path, data['kind'], fallback))
        return send_js('onRenderQueuePick', 'id' => id, 'cancelled' => true) unless chosen
        path, format = resolve_format(chosen, spec[:formats], fallback)
        send_js('onRenderQueuePick', 'id' => id, 'ok' => true, 'path' => path, 'format' => format, 'name' => File.basename(path))
      rescue ArgumentError => error
        send_js('onRenderQueuePick', 'id' => id, 'error' => error.message)
      end

      def render_out_spec(data)
        spec = RenderOutput::KINDS[data['kind']]
        raise ArgumentError, "Loại xuất không hợp lệ: #{data['kind']}" unless spec
        [spec, spec[:formats].include?(data['format']) ? data['format'] : spec[:formats].first]
      end

      # Hàng chờ giữ lại khi đóng cửa sổ (render_queue.rb). Giao diện gửi cả hàng chờ mỗi lần đổi; đang chạy thì chỉ giữ
      # trong bộ nhớ (không mở thao tác model giữa lúc xuất), xong lượt chạy hoặc đóng cửa sổ thì ghi vào model.
      def push_render_queue
        @queue_model = Sketchup.active_model
        send_js('onRenderQueue', 'items' => RenderQueue.read(@queue_model))
      end

      # Mở file .skp khác khi cửa sổ đang mở (0.20.0-beta.43). Hàng chờ thuộc từng model, nên khi model đang mở đổi thì
      # bỏ thay đổi chưa ghi của file cũ (file cũ đã đóng, không ghi được nữa), gửi giao diện hàng chờ của file mới
      # (giao diện dừng lượt đang chạy). Khung render đã có model của file cũ thì (từ 0.20.0-beta.52, anh chọn "Chờ anh bấm
      # Nhập") không tự đọc file mới: thôi theo dõi file cũ, giao diện bỏ model cũ và chờ bấm Nhập model (wait); bảng Góc
      # nhìn, Môi trường, Vật liệu gửi luôn của file mới để lần lưu sau không ghi thiết lập file cũ vào file mới.
      SWITCH_DELAY = 0.2 # giây: SketchUp báo cả mở file lẫn chuyển model cho một lần mở

      def watch_models
        return if @model_watcher
        @model_watcher = LiveSync::ModelSwitchWatcher.new(method(:model_switched))
        Sketchup.add_observer(@model_watcher)
      end

      def unwatch_models
        Sketchup.remove_observer(@model_watcher) if @model_watcher
      rescue StandardError
        nil
      ensure
        @model_watcher = nil
        stop_timer(:@switch_timer)
      end

      def model_switched
        return if @switch_timer
        @switch_timer = UI.start_timer(SWITCH_DELAY, false) do
          @switch_timer = nil
          check_model_switch
        end
      end

      def check_model_switch
        return unless @dlg
        return model_switched if @render_busy # đang gửi model: chờ gửi xong rồi xét lại
        model = Sketchup.active_model
        return if model.nil? || model.equal?(@queue_model)
        @queue_model = model
        @render_queue_dirty = false
        wait = !@tracker.nil?
        stop_live if wait # file cũ đã đóng: thôi theo dõi; lần đọc sau là đọc đủ
        send_js('onRenderModelSwitch', 'items' => RenderQueue.read(model), 'wait' => wait)
        return unless wait
        push_views
        push_env
        push_materials
      end

      def save_render_queue(data)
        @render_queue = data['items']
        @render_queue_model = Sketchup.active_model # đã mở file khác thì thôi, không ghi hàng chờ cũ vào model mới
        @render_queue_dirty = true
        flush_render_queue unless data['running']
      end

      def flush_render_queue
        return unless @render_queue_dirty
        @render_queue_dirty = false
        RenderQueue.write(@render_queue_model, @render_queue) if @render_queue_model.equal?(Sketchup.active_model)
      rescue StandardError => e
        send_js('onRenderQueue', 'error' => "Không lưu được hàng chờ: #{e.message}")
      end

      def queued_path_problem(path)
        return 'Nơi lưu của việc này không hợp lệ.' unless path.is_a?(String) && !path.empty? && File.absolute_path?(path)
        folder = File.dirname(path)
        "Thư mục lưu không còn: #{folder}" unless File.directory?(folder)
      end

      # Chọn hai chiều (từ 0.20.0-beta.34): khung Render đang mở thì theo dõi lựa chọn của SketchUp; gom các lần báo
      # (kéo chọn báo nhiều lần) rồi gửi VGD.onRenderSelection {pid: đầu danh sách | nil, pids: [...]}, chỉ khi đổi.
      SELECT_DELAY = 0.15 # giây

      def watch_selection
        want = @dlg && @render_on && @tracker
        if want && @select_watcher.nil?
          @select_target = @tracker.model.selection
          @select_watcher = LiveSync::SelectionWatcher.new(method(:selection_changed))
          @select_target.add_observer(@select_watcher)
        elsif !want
          unwatch_selection
        end
      end

      def unwatch_selection
        @select_target.remove_observer(@select_watcher) if @select_watcher && @select_target
      rescue StandardError
        nil
      ensure
        @select_watcher = nil
        @select_target = nil
        @selected_pids = nil
        stop_timer(:@select_timer)
      end

      def selection_changed
        return if @select_timer
        @select_timer = UI.start_timer(SELECT_DELAY, false) do
          @select_timer = nil
          push_selection
        end
      end

      def push_selection
        return unless @dlg && @render_on && @tracker
        pids = RenderObjects.selected_pids(@tracker.model)
        return if pids == @selected_pids
        @selected_pids = pids
        send_js('onRenderSelection', 'pid' => pids.first, 'pids' => pids)
      end

      # Chọn đối tượng trong khung render (render_objects.rb): thông tin cho Thuộc tính; chọn đúng đối tượng đó trong SketchUp.
      OBJECT_GONE = 'Đối tượng này không còn trong model.'.freeze

      def render_object_info(data)
        entity = RenderObjects.find(Sketchup.active_model, data['pid'])
        return send_js('onRenderObject', 'pid' => data['pid'], 'error' => OBJECT_GONE) unless entity
        send_js('onRenderObject', RenderObjects.info(entity))
      end

      # Nút Chọn trong SketchUp: {pid: đối tượng chính, pids: mọi đối tượng đang chọn trong khung render (từ beta.42)}.
      # Đối tượng chính không còn thì báo lỗi, không đổi phần chọn; cái khác không còn thì chọn phần còn và báo thiếu.
      def render_object_select(data)
        model = Sketchup.active_model
        pid = data['pid']
        entity = RenderObjects.find(model, pid)
        return send_js('onRenderObject', 'pid' => pid, 'error' => OBJECT_GONE) unless entity
        if model.active_path
          return send_js('onRenderObject', 'pid' => pid,
                                           'error' => 'Đang sửa bên trong một nhóm: bấm Esc trong SketchUp để ra ngoài rồi chọn lại.')
        end
        wanted = RenderObjects.wanted_pids(pid, data['pids'])
        entities = wanted.map { |id| id == pid ? entity : RenderObjects.find(model, id) }.compact
        model.selection.clear
        model.selection.add(entities)
        reply = RenderObjects.info(entity).merge('selected' => true)
        reply['count'] = entities.size if wanted.size > 1
        reply['missing'] = wanted.size - entities.size if entities.size < wanted.size
        send_js('onRenderObject', reply)
      end

      def render_out_part(data)
        raise 'Chưa chọn nơi lưu.' unless @render_out
        busy { @render_out.write(data['key'].to_s, data['ext'], data['index'], data['data'], data['done']) }
        send_js('onRenderOutAck', 'key' => data['key'].to_s, 'index' => data['index'])
      end

      def render_out_end
        job = @render_out
        @render_out = nil
        return unless job
        send_js('onRenderOutDone', 'folder' => job.folder, 'files' => job.files.map { |f| File.basename(f) })
      end

      def render_out_discard
        mp4_discard if mp4_render? # video Render đang ghép bằng ffmpeg: dừng luôn
        @render_out.discard if @render_out
        @render_out = nil
      end

      # Lỗi khi ghi: bỏ file dở và báo để giao diện thôi chờ đoạn trả lời.
      def render_out_guard
        yield
      rescue StandardError => error
        render_out_discard
        send_js('onRenderOutFailed', 'message' => error.message)
      end

      # Tên ảnh chỉ gồm chữ thường, số và dấu gạch ngang (ví dụ truoc, cum-01, buoc-02).
      IMAGE_KEY = /\A[a-z]+(-\d+)?\z/

      def save_image(payload)
        raise 'Chưa chọn nơi lưu ảnh.' unless @export
        key = payload.fetch('key')
        raise ArgumentError, "Tên ảnh không hợp lệ: #{key}" unless IMAGE_KEY.match?(key)
        ext = @export['format']
        path = File.join(@export['folder'], "#{@export['base']}-#{key}.#{ext}")
        data = payload.fetch('data').sub(%r{\Adata:image/[a-z]+;base64,}, '')
        busy { File.binwrite(path, Base64.decode64(data)) }
        @export['files'] << path
      end

      def finish_export
        export = @export
        @export = nil
        return unless export
        csv_path = File.join(export['folder'], "#{export['base']}-danh-sach.csv")
        busy { File.write(csv_path, Tree.csv(numbered_tree(Sketchup.active_model)), mode: 'wb') }
        send_js('onToast', 'message' => "Đã xuất #{export['files'].size} ảnh và danh sách vào #{export['folder']}.")
      end

      # Đánh dấu đang ghi model hoặc file để việc tải lại code không chạy giữa chừng.
      def busy
        @busy = true
        yield
      ensure
        @busy = false
      end
    end
  end
end
