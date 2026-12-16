# encoding: UTF-8
# LiveSync (như D5): theo dõi thay đổi trong model SketchUp bằng observer, gom lại thành danh sách "bẩn" để lần gửi sau
# chỉ đọc lại phần đã đổi (ModelExport.invalidate). Vị trí các bản đặt luôn đọc lại mỗi lần gửi (rẻ, không đọc mặt).
# Observer chỉ GHI NHẬN, không đọc hay sửa model ngay trong lúc SketchUp đang báo (đọc model ở đó dễ làm SketchUp treo);
# việc đọc làm sau, khi hẹn giờ của Dialog chạy.
module VGD
  module Render
    module LiveSync
      # Những gì đã đổi kể từ lần gửi trước.
      class Changes
        attr_reader :owners, :materials, :layers, :checks

        def initialize
          clear
        end

        def clear
          @owners = []
          @materials = []
          @layers = []
          @checks = {} # owner -> entities: có mục bị xóa, lúc gửi so số mặt để biết hình có đổi không
          @any = false
        end

        def any?
          @any
        end

        def touch
          @any = true
        end

        def owner(id)
          @owners |= [id]
          touch
        end

        def material(id)
          @materials |= [id]
          touch
        end

        def layer(id)
          @layers |= [id]
          touch
        end

        def check(id, entities)
          @checks[id] = entities
          touch
        end
      end

      # Bỏ khỏi known các mesh bị ảnh hưởng. Owner có mục bị xóa: chỉ đọc lại khi số mặt đang thấy khác lần gửi trước
      # (xóa một bản đặt không làm đổi mặt của bản cha).
      def self.apply(known, changes)
        owners = changes.owners.dup
        changes.checks.each do |id, entities|
          next if owners.include?(id)
          faces = entities.count { |entity| entity.is_a?(Sketchup::Face) && ModelIO.visible?(entity) }
          was = known.values.select { |info| info['owner'] == id }.map { |info| info['faces'].to_i }.max.to_i
          owners << id unless faces == was
        end
        ModelExport.invalidate(known, owners: owners, materials: changes.materials, layers: changes.layers)
      end

      def self.owner_of(entities)
        ModelExport.owner_id(entities.parent)
      end

      class EntitiesWatcher < Sketchup::EntitiesObserver
        def initialize(changes, on_change)
          super()
          @changes = changes
          @on_change = on_change
        end

        # Thêm mặt: đổi hình. Thêm bản đặt hay cạnh rời: chỉ đổi vị trí (cạnh chia mặt thì SketchUp báo mặt riêng).
        def onElementAdded(entities, entity)
          note(entities, entity.is_a?(Sketchup::Face))
        end

        # Sửa mặt (vật liệu, ẩn) hay cạnh (mềm, mịn: đổi pháp tuyến): đổi hình. Sửa bản đặt: chỉ vị trí, vật liệu.
        def onElementModified(entities, entity)
          note(entities, entity.is_a?(Sketchup::Face) || entity.is_a?(Sketchup::Edge))
        end

        def onElementRemoved(entities, _entity_id)
          @changes.check(LiveSync.owner_of(entities), entities)
          @on_change.call
        end

        private

        def note(entities, geometry)
          geometry ? @changes.owner(LiveSync.owner_of(entities)) : @changes.touch
          @on_change.call
        end
      end

      class DefinitionsWatcher < Sketchup::DefinitionsObserver
        def initialize(tracker)
          super()
          @tracker = tracker
        end

        def onComponentAdded(_definitions, definition)
          @tracker.watch_entities(definition.entities)
          @tracker.changed
        end
      end

      class MaterialsWatcher < Sketchup::MaterialsObserver
        def initialize(changes, on_change)
          super()
          @changes = changes
          @on_change = on_change
        end

        def onMaterialChange(_materials, material)
          @changes.material(material.entityID)
          @on_change.call
        end

        def onMaterialRemove(_materials, material)
          @changes.material(material.entityID)
          @on_change.call
        end
      end

      class LayersWatcher < Sketchup::LayersObserver
        def initialize(changes, on_change, all_layers)
          super()
          @changes = changes
          @on_change = on_change
          @all_layers = all_layers
        end

        def onLayerChanged(_layers, layer)
          @changes.layer(layer.entityID)
          @on_change.call
        end

        def onLayerRemoved(_layers, layer)
          @changes.layer(layer.entityID)
          @on_change.call
        end

        # Ẩn / hiện thư mục tag (SketchUp 2021+): không biết tag nào trong thư mục, coi mọi tag là đổi.
        def onLayerFolderChanged(_layers, _folder)
          @all_layers.call.each { |id| @changes.layer(id) }
          @on_change.call
        end
      end

      # Đồng bộ góc nhìn (View Sync của D5): mỗi lần camera SketchUp đổi thì báo, Dialog gom rồi gửi camera mới.
      class ViewWatcher < Sketchup::ViewObserver
        def initialize(on_change)
          super()
          @on_change = on_change
        end

        def onViewChanged(_view)
          @on_change.call
        end
      end

      # Chọn hai chiều (từ 0.20.0-beta.34): lựa chọn của SketchUp đổi thì chỉ báo; Dialog gom rồi đọc và gửi khung render.
      class SelectionWatcher < Sketchup::SelectionObserver
        def initialize(on_change)
          super()
          @on_change = on_change
        end

        def onSelectionBulkChange(_selection)
          @on_change.call
        end

        def onSelectionCleared(_selection)
          @on_change.call
        end

        def onSelectionAdded(_selection, _entity)
          @on_change.call
        end

        def onSelectionRemoved(_selection, _entity)
          @on_change.call
        end
      end

      # Mở / tạo / chuyển file .skp khi cửa sổ đang mở (từ 0.20.0-beta.43): chỉ báo; Dialog hẹn giờ rồi so model đang
      # mở với model của hàng chờ (SketchUp có thể báo nhiều lần cho một lần mở file).
      class ModelSwitchWatcher < Sketchup::AppObserver
        def initialize(on_change)
          super()
          @on_change = on_change
        end

        def onNewModel(_model)
          @on_change.call
        end

        def onOpenModel(_model)
          @on_change.call
        end

        def onActivateModel(_model)
          @on_change.call
        end
      end

      # Scene (trang) của SketchUp thêm, xóa, đổi tên, đổi thứ tự, cập nhật: chỉ báo, Dialog hẹn giờ rồi gửi lại danh
      # sách góc nhìn (RenderViews.pages). Không đụng tới hình nên không ghi vào Changes.
      class PagesWatcher < Sketchup::PagesObserver
        def initialize(on_change)
          super()
          @on_change = on_change
        end

        def onContentsModified(_pages)
          @on_change.call
        end

        def onElementAdded(_pages, _page)
          @on_change.call
        end

        def onElementRemoved(_pages, _page)
          @on_change.call
        end
      end

      # Hoàn tác / làm lại trong SketchUp (Ctrl+Z, Ctrl+Y): thuộc tính model (thiết lập vật liệu của Render) có thể đã
      # đổi mà không observer nào khác báo. Chỉ báo, Dialog hẹn giờ rồi gửi lại.
      class UndoWatcher < Sketchup::ModelObserver
        def initialize(on_change)
          super()
          @on_change = on_change
        end

        def onTransactionUndo(_model)
          @on_change.call
        end

        def onTransactionRedo(_model)
          @on_change.call
        end
      end

      # Gắn / gỡ mọi observer trên một model. on_change: gọi mỗi khi có thay đổi (Dialog hẹn giờ gửi). on_pages: gọi
      # khi danh sách Scene của SketchUp đổi; on_undo: khi hoàn tác / làm lại (cả hai không bắt buộc).
      class Tracker
        attr_reader :changes, :model

        def initialize(model, on_pages: nil, on_undo: nil, &on_change)
          @model = model
          @changes = Changes.new
          @on_change = on_change
          @on_pages = on_pages
          @watched = []
          notify = method(:changed)
          @entities_watcher = EntitiesWatcher.new(@changes, notify)
          watch_entities(model.entities)
          model.definitions.each { |definition| watch_entities(definition.entities) }
          attach(model.definitions, DefinitionsWatcher.new(self))
          attach(model.materials, MaterialsWatcher.new(@changes, notify))
          attach(model.layers, LayersWatcher.new(@changes, notify, method(:tag_ids)))
          attach(model.pages, PagesWatcher.new(method(:pages_changed))) if on_pages && model.respond_to?(:pages)
          attach(model, UndoWatcher.new(on_undo)) if on_undo
        end

        def pages_changed
          @on_pages.call if @on_pages
        end

        def watch_entities(entities)
          attach(entities, @entities_watcher)
        end

        def changed
          @on_change.call if @on_change
        end

        # Mọi tag trừ Untagged (tag mặc định không nằm trong thư mục, không ẩn được).
        def tag_ids
          @model.layers.to_a.drop(1).map(&:entityID)
        end

        def stop
          @watched.each do |target, observer|
            begin
              target.remove_observer(observer)
            rescue StandardError
              nil # định nghĩa đã bị xóa: không còn gì để gỡ
            end
          end
          @watched.clear
          @on_change = nil
          @on_pages = nil
        end

        private

        def attach(target, observer)
          target.add_observer(observer)
          @watched << [target, observer]
        end
      end
    end
  end
end
