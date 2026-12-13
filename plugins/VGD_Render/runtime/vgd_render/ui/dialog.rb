# encoding: UTF-8
require 'json'
require_relative '../version'
require_relative '../core/glb_writer'
require_relative '../core/model_export'
module VGD
  module Render
    # Hộp thoại khung render. Ruby đọc model thành GLB rồi gửi sang JS từng đoạn base64 (HtmlDialog không có kênh
    # nhị phân; trang mở bằng file:// nên JS không tự đọc được file tạm).
    module Dialog
      extend self

      CHUNK = 2_000_000 # ký tự base64 mỗi lần execute_script

      def visible?
        @dlg && @dlg.visible?
      end

      def busy?
        @busy ? true : false
      end

      def close
        @dlg.close if @dlg
        @dlg = nil
      end

      def show
        if visible?
          @dlg.bring_to_front
          return
        end
        @dlg = UI::HtmlDialog.new(dialog_title: 'VGD Render', preferences_key: 'VGDRender',
                                  width: 1200, height: 800, min_width: 720, min_height: 520,
                                  resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
        @dlg.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'dialog.html'))
        callback('ready') do
          send_js('onVersion', 'version' => VERSION)
          send_model
        end
        callback('refresh') { send_model }
        @dlg.show
      end

      def callback(name, &block)
        @dlg.add_action_callback(name) do |_context, payload|
          begin
            block.call(payload)
          rescue StandardError => error
            send_js('onError', 'message' => "#{error.class}: #{error.message}")
          end
        end
      end

      def send_js(fn, data)
        @dlg.execute_script("VGD.#{fn}(#{JSON.generate(data)})") if @dlg
      end

      # Đọc cả model đang mở (mọi thứ đang thấy) và gửi sang khung render.
      def send_model
        return if @busy
        @busy = true
        begin
          transfer_model
        ensure
          @busy = false
        end
      end

      def transfer_model
        model = Sketchup.active_model
        started = Time.now
        data, stats = ModelExport.build(model)
        glb = GlbWriter.build(**data)
        stats['export_ms'] = ((Time.now - started) * 1000).round
        stats['bytes'] = glb.bytesize
        encoded = [glb].pack('m0')
        send_js('onModelBegin', 'stats' => stats, 'camera' => ModelExport.camera(model.active_view),
                                'chunks' => (encoded.size.to_f / CHUNK).ceil)
        (0...encoded.size).step(CHUNK) { |offset| send_js('onModelChunk', encoded[offset, CHUNK]) }
        send_js('onModelEnd', {})
      end
    end
  end
end
