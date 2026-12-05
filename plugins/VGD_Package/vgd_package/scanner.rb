# frozen_string_literal: true

module VGD
  module Pack
    class Scanner
      def scan(model = Sketchup.active_model)
        assets = []
        model.materials.each do |material|
          assets.concat(Adapters::SketchUpTexture.scan(material))
          assets.concat(Adapters::SketchUpPBR.scan(material))
        end
        assets
      end

      def report(model = Sketchup.active_model)
        assets = scan(model)
        rows = assets.map(&:to_h) + enscape_rows(model)
        counts = rows.each_with_object(Hash.new(0)) { |row, memo| memo[row['status']] += 1 }
        {
          'format' => 'VGD_PACK_SCAN',
          'plugin_version' => PLUGIN_VERSION,
          'created_at' => Time.now.iso8601,
          'model' => model_path(model),
          'capabilities' => Compatibility.capabilities(model),
          'summary' => counts,
          'assets' => rows
        }
      end

      CSV_COLUMNS = %w[material_name channel source_type status filename filesize current_path].freeze

      # Danh sách tài nguyên dạng CSV (UTF-8 có BOM để Excel đọc đúng tiếng Việt).
      def self.to_csv(report)
        quote = ->(value) { "\"#{value.to_s.gsub('"', '""')}\"" }
        lines = [CSV_COLUMNS.map { |c| quote.call(c) }.join(',')]
        report['assets'].each { |row| lines << CSV_COLUMNS.map { |c| quote.call(row[c]) }.join(',') }
        "\uFEFF#{lines.join("\r\n")}\r\n"
      end

      private

      # Map phụ Enscape (đường dẫn trong Enscape.Material): OK nếu file mở được, MISSING nếu không.
      def enscape_rows(model)
        model.materials.flat_map do |material|
          Adapters::EnscapeFiles.file_references(material).map do |ref|
            found = Collector.resolve_path(ref[:path], model)
            { 'material_name' => ref[:material_name], 'channel' => ref[:channel], 'current_path' => ref[:path],
              'status' => found ? 'OK' : 'MISSING', 'source_type' => 'enscape', 'filename' => File.basename(ref[:path].tr('\\', '/')),
              'filesize' => found ? File.size(found) : nil, 'sha256' => nil, 'exportable' => false, 'error' => nil }
          end
        end
      rescue StandardError
        []
      end

      def model_path(model)
        model.path.to_s
      rescue StandardError
        ''
      end
    end
  end
end
