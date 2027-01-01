# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require 'digest'
require 'json'
require 'time'

module VGD
  module Pack
    # Gom mọi texture của model (SketchUp + map phụ Enscape) vào thư mục `maps`, tùy chọn kèm file zip.
    # Không sửa model. Bước `plan` chỉ đọc (texture nhúng được xuất ra thư mục tạm); `run` mới ghi vào thư mục đích.
    module Collector
      FOLDER = 'maps'
      MANIFEST = '_vgd_collect.json'
      LOG = '_vgd_collect.log'
      module_function

      # => { items:, conflicts:, total_bytes:, missing:, tmpdir: }
      # only: nil (cả model) hoặc danh sách vật liệu cần gom (ví dụ materials_of(selection)).
      def plan(model, only: nil)
        tmpdir = Dir.mktmpdir('vgd_collect')
        items = []
        materials = only ? model.materials.select { |m| only.any? { |o| o.equal?(m) } } : model.materials
        materials.each do |material|
          sketchup_items(material, tmpdir, items)
          enscape_items(material, model, tmpdir, items)
        end
        refs = items.select { |item| item[:origin] == 'enscape' && item[:status] == 'OK' }
        items = items.uniq { |item| [item[:source].downcase] }
        found = items.select { |item| item[:status] == 'OK' }
        {
          items: items, refs: refs, tmpdir: tmpdir,
          missing: items.reject { |item| item[:status] == 'OK' },
          conflicts: find_conflicts(found),
          total_bytes: found.sum { |item| File.size(item[:source]) }
        }
      end

      # Vật liệu đang dùng bởi các đối tượng (mặt, nhóm, component, kể cả lồng nhau).
      def materials_of(entities)
        found = []
        seen = {}
        walk = lambda do |list|
          list.each do |entity|
            [:material, :back_material].each do |getter|
              material = entity.respond_to?(getter) ? entity.public_send(getter) : nil
              found << material if material && found.none? { |m| m.equal?(material) }
            end
            definition = entity.respond_to?(:definition) ? entity.definition : nil
            children = definition ? definition.entities : (entity.respond_to?(:entities) ? entity.entities : nil)
            next unless children
            key = definition || entity
            next if seen[key.object_id]
            seen[key.object_id] = true
            walk.call(children)
          end
        end
        walk.call(entities)
        found
      end

      def discard(plan)
        FileUtils.rm_rf(plan[:tmpdir]) if plan && plan[:tmpdir]
      end

      # on_conflict: khi hai file KHÁC nội dung cùng tên (trong cùng đợt hoặc đã có sẵn trong maps/):
      #   :overwrite (ghi đè), :keep (giữ file cũ, không chép), :rename (thêm _2, _3...), :skip (bỏ qua file này);
      #   hoặc một Proc nhận { name:, source:, material: } và trả về một trong bốn giá trị trên.
      # relink: model => đổi đường dẫn map Enscape trong model thành `maps/<tên file>` (một bước Ctrl+Z; chưa kiểm chứng với Enscape thật).
      # model: dùng để lưu bản sao .skp (vào maps.zip nếu zip, vào thư mục đích nếu copy_skp); relink cũng được tính là model.
      # progress: Proc nhận (đã làm, tổng, tên file). Nhật ký ghi ở result[:log] và maps/_vgd_collect.log.
      def run(plan, dest_dir, on_conflict: :overwrite, zip: false, relink: nil, model: nil, copy_skp: false, progress: nil)
        maps_dir = File.join(dest_dir, FOLDER)
        FileUtils.mkdir_p(maps_dir)
        resolver = on_conflict.respond_to?(:call) ? on_conflict : ->(_info) { on_conflict }
        log = ["Bắt đầu gom #{Time.now.iso8601}", "Thư mục đích: #{maps_dir}"]
        used = {}
        errors = 0
        total = plan[:items].size
        entries = plan[:items].each_with_index.map do |item, index|
          progress.call(index + 1, total, base_name(item[:source])) if progress
          unless item[:status] == 'OK'
            log << "THIẾU  #{item[:material]} / #{item[:channel]}: #{item[:original]}"
            next item.merge(file: nil)
          end
          begin
            name, copy = target_name(item, used, maps_dir, resolver)
            unless name
              log << "BỎ QUA #{item[:original]}"
              next item.merge(file: nil)
            end
            target = File.join(maps_dir, name)
            if copy && !(File.exist?(target) && File.identical?(item[:source], target))
              FileUtils.cp(item[:source], target)
              log << "CHÉP   #{item[:source]} -> #{target}"
            else
              log << "GIỮ    #{target} (đã có, dùng lại)"
            end
            item.merge(file: name)
          rescue StandardError => e
            errors += 1
            log << "LỖI    #{item[:source]}: #{e.message}"
            item.merge(file: nil)
          end
        end
        manifest = File.join(maps_dir, MANIFEST)
        File.write(manifest, JSON.pretty_generate(manifest_data(entries)), encoding: 'UTF-8')
        result = { maps_dir: maps_dir, copied: entries.count { |e| e[:file] }, missing: plan[:missing].size, errors: errors, manifest: manifest }
        result[:relinked] = relink_model(relink, plan[:refs], entries) if relink
        log << "Đã đổi #{result[:relinked]} đường dẫn Enscape trong model." if relink
        skp_model = relink || model
        skp = skp_model && ((zip || copy_skp) ? save_skp_copy(skp_model, plan[:tmpdir], log) : nil)
        if copy_skp && skp
          target = File.join(dest_dir, File.basename(skp))
          if same_file?(target, skp_model.path)
            log << "BỎ QUA copy .skp: trùng đúng file đang mở (#{target})"
          else
            FileUtils.cp(skp, target)
            result[:skp] = target
            log << "CHÉP   .skp -> #{target}"
          end
        end
        if zip
          files = entries.map { |e| e[:file] }.compact.uniq + [MANIFEST]
          zip_entries = files.map { |name| ["#{FOLDER}/#{name}", File.join(maps_dir, name)] }
          zip_entries.unshift([File.basename(skp), skp]) if skp
          result[:zip] = ZipWriter.write(File.join(dest_dir, "#{FOLDER}.zip"), zip_entries)
          log << "ZIP    #{result[:zip]}"
        end
        log << "Xong: chép #{result[:copied]}, thiếu #{result[:missing]}, lỗi #{errors}."
        result[:log] = log
        result[:log_file] = File.join(maps_dir, LOG)
        File.write(result[:log_file], log.join("\n") + "\n", encoding: 'UTF-8')
        result
      ensure
        discard(plan)
      end

      # Số file đã có sẵn trong dest_dir/maps với cùng tên nhưng nội dung khác (để biết có nên hỏi "áp dụng cho tất cả").
      def existing_conflicts(plan, dest_dir)
        maps_dir = File.join(dest_dir, FOLDER)
        plan[:items].count do |item|
          next false unless item[:status] == 'OK'
          target = File.join(maps_dir, base_name(item[:source]))
          File.file?(target) && Digest::SHA256.file(target).hexdigest != Digest::SHA256.file(item[:source]).hexdigest
        end
      end

      # Tìm các map phụ Enscape đang thiếu (không mở được ở đường dẫn đã lưu) trong `folder` theo TÊN FILE,
      # rồi (apply: true) đổi đường dẫn trong model thành đường dẫn đầy đủ của file tìm thấy (một bước Ctrl+Z).
      # Dùng ở máy nhận sau khi giải nén zip, nhất là khi Enscape không nhận đường dẫn tương đối `maps/...`.
      # => { found:, still_missing:, relinked: } (relinked chỉ có khi apply)
      def resolve(model, folder, subfolders: true, apply: false)
        index = {}
        pattern = subfolders ? '**/*' : '*'
        Dir.glob(pattern, base: folder).sort.each do |relative|
          full = File.join(folder, relative)
          index[base_name(full).downcase] ||= full if File.file?(full)
        end
        plan = {}
        total = found = 0
        model.materials.each do |material|
          Adapters::EnscapeFiles.file_references(material).each do |ref|
            next if resolve_path(ref[:path], model)
            total += 1
            hit = index[base_name(ref[:path]).downcase]
            next unless hit
            found += 1
            (plan[material] ||= {})[ref[:path]] = hit
          end
        end
        result = { found: found, still_missing: total - found }
        return result unless apply && !plan.empty?
        model.start_operation('VGD Package: Nối lại map thiếu', true)
        begin
          result[:relinked] = plan.sum { |material, mapping| Adapters::EnscapeFiles.relink(material, mapping) }
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        result
      end

      # Sửa hàng loạt đường dẫn map Enscape (chỉ chữ trong XML, không đụng file):
      #   :set_path => đổi mọi đường dẫn sang `folder/<tên file>`; :strip => chỉ giữ tên file;
      #   :delete_missing => xóa đường dẫn của file không mở được.
      # apply: false chỉ đếm (xem trước). => { count: } (một bước Ctrl+Z khi apply)
      def bulk_paths(model, mode, folder: nil, apply: false)
        plan = {}
        model.materials.each do |material|
          Adapters::EnscapeFiles.file_references(material).each do |ref|
            new_path = case mode
                       when :set_path then File.join(folder, base_name(ref[:path]))
                       when :strip then base_name(ref[:path])
                       when :delete_missing then resolve_path(ref[:path], model) ? nil : ''
                       else raise ArgumentError, "mode không hợp lệ: #{mode}"
                       end
            next if new_path.nil? || new_path == ref[:path]
            (plan[material] ||= {})[ref[:path]] = new_path
          end
        end
        count = plan.sum { |_material, mapping| mapping.size }
        return { count: count } unless apply && count.positive?
        model.start_operation("VGD Package: #{mode}", true)
        begin
          changed = plan.sum { |material, mapping| Adapters::EnscapeFiles.relink(material, mapping) }
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        { count: changed }
      end

      # Đổi đường dẫn map Enscape của mọi vật liệu đã gom thành `maps/<tên>`. Trả về số đường dẫn đã đổi.
      def relink_model(model, refs, entries)
        names = entries.each_with_object({}) { |e, h| h[e[:source].downcase] = e[:file] if e[:file] }
        by_material = refs.group_by { |ref| ref[:material_object] }
        changed = 0
        model.start_operation('VGD Package: Collect', true)
        begin
          by_material.each do |material, list|
            mapping = list.each_with_object({}) do |ref, h|
              file = names[ref[:source].downcase]
              h[ref[:original].strip] = "#{FOLDER}/#{file}" if file
            end
            changed += Adapters::EnscapeFiles.relink(material, mapping)
          end
          model.commit_operation
        rescue StandardError
          model.abort_operation
          raise
        end
        changed
      end

      def skp_name(model)
        path = model.path.to_s
        path.empty? ? 'VGD_Package_model.skp' : File.basename(path.tr('\\', '/'))
      end

      def sketchup_items(material, tmpdir, items)
        Adapters::SketchUpTexture.scan(material).concat(Adapters::SketchUpPBR.scan(material)).each do |asset|
          source = asset.current_path
          if asset.status == 'EMBEDDED'
            source = export_embedded(asset, tmpdir)
            status = source ? 'OK' : 'MISSING'
          else
            status = asset.status == 'OK' ? 'OK' : 'MISSING'
          end
          items << { origin: 'sketchup', material: asset.material_name, channel: asset.channel,
                     original: asset.current_path, source: source.to_s, status: status }
        end
      end

      def enscape_items(material, model, tmpdir, items)
        found_names = []
        Adapters::EnscapeFiles.file_references(material).each do |ref|
          source = resolve_path(ref[:path], model)
          status = source ? 'OK' : 'MISSING'
          found_names << base_name(ref[:path]).downcase if source
          items << { origin: 'enscape', material: ref[:material_name], material_object: material, channel: ref[:channel],
                     original: ref[:path], source: (source || ref[:path]), status: status }
        end
        Adapters::EnscapeFiles.embedded_images(material).each do |image|
          name = base_name(image[:filename_hint])
          name = "#{safe(material.name)}_#{image[:channel]}.png" if name.empty?
          next if found_names.include?(name.downcase)
          path = unique_tmp(tmpdir, name)
          File.binwrite(path, image[:data])
          items << { origin: 'enscape_embedded', material: image[:material_name], channel: image[:channel],
                     original: image[:filename_hint], source: path, status: 'OK' }
        end
      end

      def resolve_path(path, model)
        candidates = [path]
        model_dir = model.path.to_s.empty? ? nil : File.dirname(model.path)
        candidates << File.join(model_dir, path) if model_dir
        candidates << File.join(model_dir, FOLDER, base_name(path)) if model_dir
        candidates.find { |candidate| File.file?(candidate) }
      rescue StandardError
        nil
      end

      def export_embedded(asset, tmpdir)
        name = base_name(asset.current_path)
        name = "#{safe(asset.material_name)}_#{asset.channel}.png" if name.empty?
        name += '.png' if File.extname(name).empty?
        path = unique_tmp(tmpdir, name)
        asset.texture.write(path)
        File.file?(path) ? path : nil
      rescue StandardError
        nil
      end

      def unique_tmp(tmpdir, name)
        dir = Dir.mktmpdir('t', tmpdir)
        File.join(dir, name)
      end

      def base_name(path)
        File.basename(path.to_s.tr('\\', '/'))
      end

      def safe(text)
        text.to_s.gsub(/[^\p{Alnum}_-]+/, '_')
      end

      # Hai file khác nội dung nhưng cùng tên (không phân biệt hoa thường) sẽ đè lên nhau.
      def find_conflicts(found)
        found.group_by { |item| base_name(item[:source]).downcase }.filter_map do |name, group|
          next if group.map { |item| Digest::SHA256.file(item[:source]).hexdigest }.uniq.size < 2
          { name: name, sources: group.map { |item| item[:original] }, materials: group.map { |item| item[:material] }.uniq }
        end
      end

      # => [tên file trong maps/, có cần chép không]; tên nil nghĩa là bỏ qua file này.
      def target_name(item, used, maps_dir, resolver)
        name = base_name(item[:source])
        key = name.downcase
        sha = Digest::SHA256.file(item[:source]).hexdigest
        existing = used[key] || existing_sha(File.join(maps_dir, name))
        if existing && existing != sha
          action = resolver.call(name: name, source: item[:source], material: item[:material])
          case action
          when :skip then return [nil, false]
          when :keep then used[key] ||= existing; return [name, false]
          when :rename
            name = free_name(name, sha, used, maps_dir)
            key = name.downcase
          end
        end
        used[key] = sha
        [name, true]
      end

      def existing_sha(path)
        File.file?(path) ? Digest::SHA256.file(path).hexdigest : nil
      end

      def free_name(name, sha, used, maps_dir)
        ext = File.extname(name)
        stem = File.basename(name, ext)
        n = 2
        loop do
          candidate = "#{stem}_#{n}#{ext}"
          taken = used[candidate.downcase] || existing_sha(File.join(maps_dir, candidate))
          return candidate if taken.nil? || taken == sha
          n += 1
        end
      end

      def save_skp_copy(model, tmpdir, log)
        path = File.join(tmpdir, skp_name(model))
        model.save_copy(path)
        path
      rescue StandardError => e
        log << "LỖI    không lưu được bản sao .skp: #{e.message}"
        nil
      end

      def same_file?(a, b)
        b.to_s != '' && File.expand_path(a).casecmp?(File.expand_path(b.to_s.tr('\\', '/')))
      end

      def manifest_data(entries)
        {
          'format' => 'VGD_PACK_COLLECT', 'plugin_version' => PLUGIN_VERSION, 'created_at' => Time.now.iso8601,
          'folder' => FOLDER,
          'entries' => entries.map do |e|
            { 'material' => e[:material], 'channel' => e[:channel], 'origin' => e[:origin], 'status' => e[:status],
              'original_path' => e[:original], 'file' => e[:file] && "#{FOLDER}/#{e[:file]}" }
          end
        }
      end
    end
  end
end
