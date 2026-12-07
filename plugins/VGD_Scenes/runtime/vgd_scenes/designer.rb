# frozen_string_literal: true

module VGD
  module Scenes
    # Layout: a large dialog that lays scenes on paper (margins, free-space zones, auto plan) and exports through
    # SheetBuilder. The document is kept in the model; the plan is rebuilt by SheetLayout, so the dialog never decides geometry.
    module Designer
      ATTRIBUTE = 'layout_doc'
      PLAN_ATTRIBUTE = 'layout_plan'   # the pages as last saved, hand edits included

      def self.load(model)
        LayoutDoc.sanitize_doc(JSON.parse(model.get_attribute(DICT, ATTRIBUTE, '{}')))
      rescue StandardError
        LayoutDoc.default_doc
      end

      # Saves the settings and, when given, the pages as they are on screen (checked like an export), so the next opening shows them.
      def self.save(model, raw, raw_plan = nil)
        doc = LayoutDoc.sanitize_doc(raw)
        plan = raw_plan && keep_pad(SheetLayout.sanitize(model, raw_plan), raw_plan)
        model.start_operation('VGD Layout: lưu bố cục', true)
        model.set_attribute(DICT, ATTRIBUTE, JSON.generate(doc))
        model.set_attribute(DICT, PLAN_ATTRIBUTE, plan ? JSON.generate(plan) : '')
        model.commit_operation
        { success: true, saved: true, doc: doc, message: plan ? "Đã lưu bố cục #{plan['sheets'].length} trang trong file SketchUp." : 'Đã lưu thiết lập trong file SketchUp (chưa có trang).' }
      rescue StandardError
        model.abort_operation
        raise
      end

      # The saved pages, checked again against the scenes now in the model. Returns [plan or nil, warning or nil].
      def self.saved_plan(model, doc)
        text = model.get_attribute(DICT, PLAN_ATTRIBUTE, '').to_s
        return [nil, nil] if text.empty?
        raw = JSON.parse(text)
        [with_texts(model, doc, keep_pad(SheetLayout.sanitize(model, raw), raw)), nil]
      rescue StandardError => e
        [nil, "Bố cục đã lưu không mở được (#{e.message}). Hãy dàn tự động lại."]
      end

      def self.keep_pad(plan, raw)
        pad = raw['pad_model_mm']
        plan['pad_model_mm'] = pad.to_f if pad.is_a?(Numeric) && pad.finite? && pad >= 0 && pad <= 5000
        plan
      end

      def self.with_texts(model, doc, plan)
        names = SceneStore.list(model).to_h { |scene| [scene[:id], scene[:group]] }
        plan['texts'] = LayoutDoc.sheet_texts(doc, model.path, plan['sheets'].map { |sheet| names[sheet.first && sheet.first['id']] })
        plan['typed_names'] = doc['page_names']
        plan
      end

      def self.state(model)
        doc = load(model)
        plan, plan_warning = saved_plan(model, doc)
        scenes = SceneStore.list(model).select { |scene| scene[:owned] }
        { model: model.object_id.to_s, title: model.title.empty? ? 'Model chưa lưu' : model.title, doc: doc, scenes: scenes,
          papers: ScalePlan::PAPERS.transform_values { |size| size.map(&:to_f) }, presets: LayoutDoc::MARGIN_PRESETS,
          needs_save: model.path.to_s.empty?, save_reminder: LayoutDoc::SAVE_REMINDER, plan: plan, plan_warning: plan_warning }
      end

      # Plan for the scenes of the document, inside the margins, with the views that touch a free-space zone named.
      def self.plan(model, raw)
        doc = LayoutDoc.sanitize_doc(raw)
        items = SheetLayout.items(model, doc['ids'])
        options = options_of(doc)
        plan = SheetLayout.plan(items, options)
        plan['sheets'].each do |sheet|
          sheet.each do |entry|
            entry['caption'] = LayoutDoc.default_caption(entry['role'], entry['label'])
            entry['show_scale'] = true
            entry['layer'] = 'views'
            entry['cap_layer'] = 'captions'
            entry['cap_color'] = LayoutDoc::DEFAULT_COLOR
            entry['cap_size'] = LayoutDoc::CAPTION_SIZE_DEFAULT
          end
        end
        plan['layers'] = LayoutDoc.default_layers
        plan['items'] = Array.new(plan['sheets'].length) { [] }
        plan['warnings'] += auto_dims(model, doc, plan)
        with_texts(model, doc, plan)
        plan['warnings'] += plan['sheets'].each_with_index.flat_map do |sheet, index|
          hit = LayoutDoc.overlapping(sheet, doc['zones'])
          hit.empty? ? [] : ["Trang #{index + 1}: #{hit.join(', ')} chạm vùng chừa."]
        end
        { success: true, doc: doc, plan: plan, message: plan['warnings'].empty? ? "Đã dàn #{items.length} view lên #{plan['sheets'].length} trang." : plan['warnings'].join(' ') }
      end

      # Dimension notes for the views of the plan (ISO and perspective views have none). A view that cannot be measured is
      # reported, never stops the plan.
      def self.auto_dims(model, doc, plan)
        return [] if doc['auto_dim'] == 'off'
        paper = SheetBuilder::PAPER_MM[plan['paper']]
        warnings = []
        found = {}
        counter = 0
        plan['sheets'].each_with_index do |sheet, index|
          sheet.each do |entry|
            next if entry['label'].to_s.upcase == 'ISO'
            begin
              page = SceneStore.find(model, entry['id'])
              measured = found.fetch(entry['id']) { found[entry['id']] = AutoDim.parts(model, page, doc['dim_exclude_tags']) }
              notes = AutoDim.items(entry, measured, doc['auto_dim'], doc['dim_min_mm'], paper)
              warnings << "#{entry['name']}: chưa đo được dim tự động (scene không do VGD tạo hoặc là view phối cảnh)." if measured.nil?
              notes.each { |note| plan['items'][index] << note.merge('id' => "a#{counter += 1}") }
            rescue StandardError => e
              warnings << "#{entry['name']}: không dim tự động được (#{e.message})."
            end
          end
        end
        warnings
      end

      def self.options_of(doc)
        Scenes.options('paper' => doc['paper'], 'scale_mode' => 'auto')
              .merge(LayoutDoc.plan_options(doc['margins']))
              .merge('one_per_sheet' => doc['one_per_sheet'], 'scales' => LayoutDoc.scales(doc['scale_set']))
      end

      class << self
        def open
          if @dialog && @dialog.visible?
            @dialog.bring_to_front
            send_event('state', state(Sketchup.active_model))
            return
          end
          @dialog = ::UI::HtmlDialog.new(dialog_title: "VGD Layout · #{VERSION}", preferences_key: 'VGD.Scenes.Designer.v1',
            scrollable: false, resizable: true, width: 1180, height: 800, min_width: 900, min_height: 600, style: ::UI::HtmlDialog::STYLE_DIALOG)
          @dialog.set_file(File.join(__dir__.dup.force_encoding(Encoding::UTF_8), 'designer', 'designer.html'))
          @dialog.add_action_callback('ready') { |_context, _payload| send_event('state', state(Sketchup.active_model)) }
          @dialog.add_action_callback('action') do |_context, payload|
            send_event('result', handle(payload))
          end
          @dialog.set_on_closed { @dialog = nil }
          @dialog.show
        end

        def handle(payload)
          data = JSON.parse(payload)
          raise ArgumentError, 'Dữ liệu giao diện không hợp lệ.' unless data.is_a?(Hash)
          model = Sketchup.active_model
          raise ArgumentError, 'Model đã đổi. Mở lại Layout.' unless data['model'].to_s == model.object_id.to_s
          case data['action']
          when 'plan' then Designer.plan(model, data['doc'])
          when 'save' then Designer.save(model, data['doc'], data['plan'])
          when 'geometry'
            found = DesignerScene.scenes(model, data['ids'])
            { success: true, views: found['views'], geoms: found['geoms'], warnings: found['warnings'] }
          when 'item'
            # One scene's data for a view frame (Layout: double-click a view to show another scene).
            item = SheetLayout.items(model, [data['id'].to_s]).first
            item['caption'] = LayoutDoc.default_caption(item['role'], item['label'])
            { success: true, item: item, message: 'Đã đổi scene của view. Chú thích đặt lại theo scene mới.' }
          when 'export' then Scenes.sheet_export(model, data.merge('use_title_block' => false))
          when 'open'
            Scenes.sheet_open(data['what'])
            { success: true, message: 'Đã mở file vừa xuất.' }
          else raise ArgumentError, 'Thao tác không tồn tại.'
          end
        rescue StandardError => e
          { success: false, message: e.message }
        end

        def send_event(event, data)
          return unless @dialog && @dialog.visible?
          @dialog.execute_script("window.VGDDesigner && window.VGDDesigner.receive(#{event.to_json}, #{data.to_json});")
        rescue StandardError => e
          puts "[VGD Scenes] Designer: #{e.message}"
        end
      end
    end
  end
end
