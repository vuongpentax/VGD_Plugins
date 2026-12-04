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
      module_function

      # => { items:, conflicts:, total_bytes:, missing:, tmpdir: }
      def plan(model)
        tmpdir = Dir.mktmpdir('vgd_collect')
        items = []
        model.materials.each do |material|
          sketchup_items(material, tmpdir, items)
          enscape_items(material, model, tmpdir, items)
        end
        items = items.uniq { |item| [item[:source].downcase] }
        found = items.select { |item| item[:status] == 'OK' }
        {
          items: items, tmpdir: tmpdir,
          missing: items.reject { |item| item[:status] == 'OK' },
          conflicts: find_conflicts(found),
          total_bytes: found.sum { |item| File.size(item[:source]) }
        }
      end

      def discard(plan)
        FileUtils.rm_rf(plan[:tmpdir]) if plan && plan[:tmpdir]
      end

      # on_conflict: :overwrite (ghi đè file trùng tên) hoặc :rename (thêm _2, _3...)
      def run(plan, dest_dir, on_conflict: :overwrite, zip: false)
        maps_dir = File.join(dest_dir, FOLDER)
        FileUtils.mkdir_p(maps_dir)
        used = {}
        entries = plan[:items].map do |item|
          next item.merge(file: nil) unless item[:status] == 'OK'
          name = target_name(item, used, on_conflict)
          target = File.join(maps_dir, name)
          FileUtils.cp(item[:source], target) unless File.exist?(target) && File.identical?(item[:source], target)
          item.merge(file: name)
        end
        manifest = File.join(maps_dir, MANIFEST)
        File.write(manifest, JSON.pretty_generate(manifest_data(entries)), encoding: 'UTF-8')
        result = { maps_dir: maps_dir, copied: entries.count { |e| e[:file] }, missing: plan[:missing].size, manifest: manifest }
        if zip
          files = entries.map { |e| e[:file] }.compact.uniq + [MANIFEST]
          result[:zip] = ZipWriter.write(File.join(dest_dir, "#{FOLDER}.zip"),
                                         files.map { |name| ["#{FOLDER}/#{name}", File.join(maps_dir, name)] })
        end
        result
      ensure
        discard(plan)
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
          source = resolve(ref[:path], model)
          status = source ? 'OK' : 'MISSING'
          found_names << base_name(ref[:path]).downcase if source
          items << { origin: 'enscape', material: ref[:material_name], channel: ref[:channel],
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

      def resolve(path, model)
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

      def target_name(item, used, on_conflict)
        name = base_name(item[:source])
        key = name.downcase
        sha = Digest::SHA256.file(item[:source]).hexdigest
        if on_conflict == :rename && used[key] && used[key] != sha
          ext = File.extname(name)
          stem = File.basename(name, ext)
          n = 2
          n += 1 while used.key?("#{stem}_#{n}#{ext}".downcase) && used["#{stem}_#{n}#{ext}".downcase] != sha
          name = "#{stem}_#{n}#{ext}"
          key = name.downcase
        end
        used[key] = sha
        name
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
