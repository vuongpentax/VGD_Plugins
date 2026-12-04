# frozen_string_literal: true

require 'rexml/document'
require 'base64'

module VGD
  module Pack
    module Adapters
      # Đọc (không sửa) các map phụ Enscape lưu trong attribute của vật liệu:
      # đường dẫn file trong `Enscape.Material/MaterialData` và ảnh nhúng trong `Enscape.TextureData`.
      # Cấu trúc theo research/PHASE0_ENSCAPE_FINDINGS.md; chưa kiểm chứng với Enscape thật.
      module EnscapeFiles
        module_function

        # => [{ material_name:, channel:, path: }] (đường dẫn như đã lưu, có thể tuyệt đối hoặc chỉ tên file)
        def file_references(material)
          xml = dictionary_value(material, 'Enscape.Material', 'MaterialData')
          return [] unless xml.is_a?(String)
          root = REXML::Document.new(xml.strip).root
          return [] unless root
          refs = []
          root.each_recursive do |node|
            next unless node.name.end_with?('Texture')
            path = node.elements['Filepath'] && node.elements['Filepath'].text.to_s.strip
            next if path.nil? || path.empty?
            refs << { material_name: material.name.to_s, channel: node.name.sub(/Texture\z/, '').downcase, path: path }
          end
          refs
        rescue StandardError
          []
        end

        # => [{ material_name:, channel:, filename_hint:, data: }] ảnh nhúng đã giải mã Base64
        def embedded_images(material)
          dictionary = material.attribute_dictionary('Enscape.TextureData') if material.respond_to?(:attribute_dictionary)
          return [] unless dictionary
          dictionary.each_pair.flat_map do |key, xml|
            next [] unless xml.is_a?(String)
            root = REXML::Document.new(xml.strip).root
            next [] unless root
            hint = root.elements['FilenameHint']
            content = root.elements['Base64Content']
            next [] unless content && !content.text.to_s.strip.empty?
            [{ material_name: material.name.to_s, channel: key.to_s.sub(/TextureData\z/, '').downcase,
               filename_hint: hint ? hint.text.to_s.strip : '', data: Base64.decode64(content.text.to_s) }]
          rescue StandardError
            []
          end
        rescue StandardError
          []
        end

        def dictionary_value(material, dictionary_name, key)
          dictionary = material.attribute_dictionary(dictionary_name)
          dictionary && dictionary[key]
        end
      end
    end
  end
end
