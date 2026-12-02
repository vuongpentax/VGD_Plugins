module VGD
  module BIM
    module UI
      # Theo dõi việc lưu file SketchUp để Save As sang tên khác mang theo ảnh và cài đặt ngay lúc lưu (xem core/sidecar.rb).
      # Không phụ thuộc cửa sổ nào đang mở: chỉ ghi nhớ đường dẫn của model lúc mở / tạo, và đọc lại thư mục sau mỗi lần lưu.
      # Ngoài ra ModelSettings.folder luôn tự phát hiện việc đổi đường dẫn khi có ai đọc ảnh hay cài đặt, nên nếu SketchUp không gọi
      # observer này (bản cũ, sự kiện không bắn) thì ảnh vẫn được chép ở lần truy cập đầu tiên sau khi lưu.
      module SaveWatcher
        # Gắn vào từng model: sau khi lưu thì kiểm tra lại thư mục dữ liệu.
        if defined?(::Sketchup::ModelObserver)
          class ModelWatch < ::Sketchup::ModelObserver
            def onPostSaveModel(model); SaveWatcher.saved(model); end
            def onSaveModel(model); SaveWatcher.saved(model); end
          end
        end

        # Mở / tạo / chuyển sang file khác: gắn observer cho model đó.
        if defined?(::Sketchup::AppObserver)
          class AppWatch < ::Sketchup::AppObserver
            def onNewModel(model); SaveWatcher.attach(model); end
            def onOpenModel(model); SaveWatcher.attach(model); end
            def onActivateModel(model); SaveWatcher.attach(model); end
          end
        end

        @attached = {}.compare_by_identity unless defined?(@attached) && @attached

        # Gọi một lần lúc nạp plugin (không gọi lại khi "Tải lại code"): theo dõi model đang mở và mọi model mở sau đó.
        def self.start
          return false unless defined?(AppWatch) && ::Sketchup.respond_to?(:add_observer)
          ::Sketchup.add_observer(AppWatch.new)
          attach(::Sketchup.active_model)
          true
        rescue StandardError => error
          BIM.log("Không theo dõi được việc lưu file: #{error.message}")
          false
        end

        def self.attach(model)
          return false unless model && defined?(ModelWatch) && model.respond_to?(:add_observer)
          return false if @attached[model]
          model.add_observer(ModelWatch.new)
          @attached[model] = true
          ModelSettings.folder(model) # ghi nhớ đường dẫn hiện tại để lần lưu sau biết file đã đổi tên
          true
        rescue StandardError => error
          BIM.log("Không gắn được theo dõi lưu file: #{error.message}")
          false
        end

        def self.saved(model)
          ModelSettings.folder(model) # đường dẫn đổi (Save As) thì Sidecar chép thư mục sang tên mới
        rescue StandardError => error
          BIM.log("Lỗi sau khi lưu file: #{error.message}")
        end
      end
    end
  end
end
