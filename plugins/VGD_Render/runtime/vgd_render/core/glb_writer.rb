# encoding: UTF-8
require 'json'
# Ghi file glTF nhị phân (GLB 2.0) từ dữ liệu thuần Ruby. Không gọi API SketchUp, test được ngoài SketchUp.
#
# Đầu vào:
#   meshes:    [{ 'name', 'primitives' => [{ 'material' => chỉ số hoặc nil, 'positions' => [x y z ...],
#                 'normals' => [...], 'uvs' => [u v ...], 'indices' => [...] }] }]
#   nodes:     [{ 'name', 'matrix' => 16 số (cột trước, như glTF) hoặc nil, 'mesh' => chỉ số hoặc nil,
#                 'children' => [chỉ số node] }]
#   roots:     chỉ số các node gốc của scene
#   materials: [{ 'name', 'color' => [r, g, b] (0..255), 'alpha' => 0..1,
#                 'image' => { 'bytes' => chuỗi nhị phân, 'mime' => 'image/jpeg' | 'image/png' } hoặc nil,
#                 'key' => khóa vật liệu SketchUp (RenderMaterials.key) hoặc nil, ghi vào extras.vgd }]
# Một mesh dùng ở nhiều node = vẽ một lần, nhân bản nhiều chỗ (khung render gom thành instancing).
module VGD
  module Render
    module GlbWriter
      extend self

      MAGIC = 0x46546C67      # 'glTF'
      CHUNK_JSON = 0x4E4F534A # 'JSON'
      CHUNK_BIN = 0x004E4942  # 'BIN\0'
      FLOAT = 5126
      UINT16 = 5123
      UINT32 = 5125
      ARRAY_BUFFER = 34962
      ELEMENT_ARRAY_BUFFER = 34963
      GENERATOR = 'VGD Render'.freeze

      def build(meshes:, nodes:, roots:, materials:)
        @bin = String.new(encoding: Encoding::BINARY)
        @gltf = { 'asset' => { 'version' => '2.0', 'generator' => GENERATOR },
                  'buffers' => [], 'bufferViews' => [], 'accessors' => [] }
        @gltf['materials'] = materials.map { |material| material_json(material) } unless materials.empty?
        @gltf['meshes'] = meshes.map { |mesh| mesh_json(mesh) } unless meshes.empty?
        @gltf['nodes'] = nodes.map { |node| node_json(node) } unless nodes.empty?
        @gltf['scenes'] = [{ 'nodes' => roots }]
        @gltf['scene'] = 0
        pad!(@bin, "\0")
        @gltf['buffers'] << { 'byteLength' => @bin.bytesize }
        %w[images textures samplers].each { |key| @gltf.delete(key) if @gltf[key].nil? || @gltf[key].empty? }
        assemble
      end

      private

      def assemble
        json = JSON.generate(@gltf).b
        pad!(json, ' ')
        total = 12 + 8 + json.bytesize + 8 + @bin.bytesize
        [MAGIC, 2, total].pack('V3') +
          [json.bytesize, CHUNK_JSON].pack('V2') + json +
          [@bin.bytesize, CHUNK_BIN].pack('V2') + @bin
      end

      # Mọi đoạn dữ liệu bắt đầu ở bội số của 4 byte (yêu cầu của glTF cho float và chỉ số).
      def pad!(data, filler)
        data << filler.b * ((4 - data.bytesize % 4) % 4)
      end

      def view(bytes, target = nil)
        pad!(@bin, "\0")
        entry = { 'buffer' => 0, 'byteOffset' => @bin.bytesize, 'byteLength' => bytes.bytesize }
        entry['target'] = target if target
        @bin << bytes
        @gltf['bufferViews'] << entry
        @gltf['bufferViews'].size - 1
      end

      def accessor(values, type, width)
        count = values.size / width
        entry = { 'bufferView' => view(values.pack('e*'), ARRAY_BUFFER), 'componentType' => FLOAT,
                  'count' => count, 'type' => type }
        if type == 'VEC3' # POSITION bắt buộc có min / max
          columns = (0...3).map { |axis| (axis...values.size).step(3).map { |i| values[i] } }
          entry['min'] = columns.map(&:min)
          entry['max'] = columns.map(&:max)
        end
        @gltf['accessors'] << entry
        @gltf['accessors'].size - 1
      end

      def index_accessor(indices, vertex_count)
        small = vertex_count <= 65_535
        bytes = indices.pack(small ? 'v*' : 'V*')
        @gltf['accessors'] << { 'bufferView' => view(bytes, ELEMENT_ARRAY_BUFFER),
                                'componentType' => small ? UINT16 : UINT32, 'count' => indices.size, 'type' => 'SCALAR' }
        @gltf['accessors'].size - 1
      end

      def mesh_json(mesh)
        primitives = mesh['primitives'].map do |prim|
          vertex_count = prim['positions'].size / 3
          attributes = { 'POSITION' => accessor(prim['positions'], 'VEC3', 3) }
          attributes['NORMAL'] = accessor(prim['normals'], 'VEC3', 3) if prim['normals'] && !prim['normals'].empty?
          attributes['TEXCOORD_0'] = accessor(prim['uvs'], 'VEC2', 2) if prim['uvs'] && !prim['uvs'].empty?
          entry = { 'attributes' => attributes, 'indices' => index_accessor(prim['indices'], vertex_count) }
          entry['material'] = prim['material'] if prim['material']
          entry
        end
        { 'name' => mesh['name'].to_s, 'primitives' => primitives }
      end

      def node_json(node)
        entry = { 'name' => node['name'].to_s }
        entry['matrix'] = node['matrix'] if node['matrix']
        entry['mesh'] = node['mesh'] if node['mesh']
        entry['children'] = node['children'] if node['children'] && !node['children'].empty?
        entry['extras'] = node['extras'] if node['extras']
        entry
      end

      # SketchUp vẽ hai mặt của mặt phẳng, nên mọi vật liệu là doubleSided. Màu SketchUp là sRGB như baseColorFactor
      # của glTF cần tuyến tính: đổi ở đây để màu trong khung render khớp màu SketchUp.
      def material_json(material)
        rgb = material['color'].map { |value| srgb_to_linear(value / 255.0).round(5) }
        alpha = material['alpha'].to_f.clamp(0.0, 1.0)
        pbr = { 'baseColorFactor' => rgb + [alpha], 'metallicFactor' => 0.0, 'roughnessFactor' => 0.8 }
        image = material['image']
        if image
          pbr['baseColorFactor'] = [1.0, 1.0, 1.0, alpha] # texture đã mang màu, giống SketchUp
          pbr['baseColorTexture'] = { 'index' => texture(image) }
        end
        entry = { 'name' => material['name'].to_s, 'pbrMetallicRoughness' => pbr, 'doubleSided' => true }
        entry['alphaMode'] = 'BLEND' if alpha < 1.0 || (image && image['mime'] == 'image/png' && image['alpha'])
        entry['extras'] = { 'vgd' => material['key'] } if material['key'] # bảng Vật liệu tìm thiết lập theo khóa này
        entry
      end

      def texture(image)
        (@gltf['samplers'] ||= [{ 'wrapS' => 10_497, 'wrapT' => 10_497 }]) # REPEAT: texture SketchUp lặp lại
        (@gltf['images'] ||= []) << { 'bufferView' => view(image['bytes'].b), 'mimeType' => image['mime'] }
        (@gltf['textures'] ||= []) << { 'sampler' => 0, 'source' => @gltf['images'].size - 1 }
        @gltf['textures'].size - 1
      end

      def srgb_to_linear(c)
        c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4
      end
    end
  end
end
