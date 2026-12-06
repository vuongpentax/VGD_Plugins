# frozen_string_literal: true
require 'tmpdir'

module VGD
  module Scenes
    # Geometry and camera of VGD scenes for the Layout Designer, read only. Faces become triangles in world millimetres, so the dialog
    # can draw each viewport with an orthographic camera at the exact paper scale. Section cuts and smooth shading are not carried over.
    module DesignerScene
      MAX_TRIANGLES = 100_000
      MAX_SCENES = 20
      MM_PER_INCH = 25.4
      MAX_TEXTURE_BYTES = 1_500_000
      MAX_TEXTURE_TOTAL = 8_000_000

      # { 'views' => { scene id => { 'key', 'camera' } }, 'geoms' => { key => geometry }, 'warnings' => [...] }
      # Scenes not made by VGD (no recorded source) are left out: the dialog keeps their frame only.
      def self.scenes(model, ids)
        ids = Array(ids).map(&:to_s).uniq
        raise ArgumentError, "Tối đa #{MAX_SCENES} scene mỗi lần." if ids.length > MAX_SCENES
        result = { 'views' => {}, 'geoms' => {}, 'warnings' => [] }
        total = 0
        ids.each do |id|
          page = SceneStore.find(model, id)
          paths = SceneStore.owned?(page) ? SceneStore.metadata(page)['paths'] : nil
          next unless paths.is_a?(Array) && !paths.empty?
          key = paths.to_json
          unless result['geoms'].key?(key)
            geometry = geometry(model, paths, MAX_TRIANGLES - total)
            total += geometry['triangles']
            result['warnings'] << "#{page.name}: model quá nặng, chỉ vẽ một phần (tối đa #{MAX_TRIANGLES} tam giác)." if geometry['truncated']
            result['geoms'][key] = geometry
          end
          result['views'][id] = { 'key' => key, 'camera' => camera(page), 'perspective' => page.camera.perspective? }
        end
        result
      end

      def self.camera(page)
        view = page.camera
        { 'eye' => mm(view.eye), 'target' => mm(view.target), 'up' => view.up.to_a.map { |value| value.round(6) } }
      end

      def self.mm(point)
        point.to_a.map { |value| (value * MM_PER_INCH).round(2) }
      end

      # { 'parts' => [{ positions, uvs?, mats? }], 'materials' => [{ color, alpha, texture }], 'bounds' => [min, max], 'triangles', 'truncated' }
      def self.geometry(model, paths, budget)
        state = { 'parts' => [], 'materials' => [], 'triangles' => 0, 'truncated' => false, 'bounds' => nil, budget: budget, ids: {}, bytes: 0 }
        paths.each do |ids|
          path, transform, entities = Geometry.resolve(model, ids)
          next if path.any? { |entity| !visible?(entity) }
          collect(entities, transform, path.map(&:material).compact.last, state)
        end
        %i[budget ids bytes].each { |key| state.delete(key) }
        state
      end

      def self.visible?(entity)
        return false if entity.respond_to?(:hidden?) && entity.hidden?
        layer = entity.respond_to?(:layer) ? entity.layer : nil
        layer.nil? || !layer.respond_to?(:visible?) || layer.visible?
      end

      def self.collect(entities, transform, inherited, state)
        faces = entities.select { |entity| entity.is_a?(Sketchup::Face) && visible?(entity) }
        add_part(faces, transform, inherited, state) unless faces.empty?
        entities.each do |entity|
          next unless Geometry.instance?(entity) && visible?(entity)
          return if state['truncated']
          children = entity.is_a?(Sketchup::Group) ? entity.entities : entity.definition.entities
          collect(children, transform * entity.transformation, entity.material || inherited, state)
        end
      end

      def self.add_part(faces, transform, inherited, state)
        part = { 'positions' => [], 'uvs' => [], 'mats' => [] }
        faces.each do |face|
          material = face.material || face.back_material || inherited
          index = material_index(material, state)
          textured = index >= 0 && state['materials'][index]['texture'] ? true : false
          back = face.material.nil? && !face.back_material.nil?
          mesh = face.mesh(textured ? (back ? 2 : 1) : 0)
          mesh.polygons.each do |polygon|
            corners = polygon.map { |signed| [mm(mesh.point_at(signed.abs).transform(transform)), textured ? uv(mesh, signed.abs, back) : [0.0, 0.0]] }
            (1...corners.size - 1).each do |k|
              if state['triangles'] >= state[:budget]
                state['truncated'] = true
                break
              end
              state['triangles'] += 1
              [corners[0], corners[k], corners[k + 1]].each do |point, coordinates|
                part['positions'].concat(point)
                part['uvs'].concat(coordinates)
                grow(state, point)
              end
              part['mats'] << index
            end
            break if state['truncated']
          end
          break if state['truncated']
        end
        part.delete('uvs') unless part['mats'].any? { |index| index >= 0 && state['materials'][index]['texture'] }
        part.delete('mats') unless part['mats'].any? { |index| index >= 0 }
        state['parts'] << part unless part['positions'].empty?
      end

      def self.grow(state, point)
        bounds = state['bounds'] ||= [point.dup, point.dup]
        3.times do |axis|
          bounds[0][axis] = [bounds[0][axis], point[axis]].min
          bounds[1][axis] = [bounds[1][axis], point[axis]].max
        end
      end

      def self.uv(mesh, index, back)
        uvq = mesh.uv_at(index, !back).to_a
        q = uvq[2].to_f.abs < 1e-9 ? 1.0 : uvq[2].to_f
        [(uvq[0] / q).round(4), (uvq[1] / q).round(4)]
      end

      def self.material_index(material, state)
        return -1 if material.nil?
        key = material.object_id
        return state[:ids][key] if state[:ids].key?(key)
        color = material.color
        state['materials'] << { 'color' => [color.red, color.green, color.blue], 'alpha' => material.alpha.to_f, 'texture' => texture_data(material, state) }
        state[:ids][key] = state['materials'].size - 1
      end

      # Texture as a data URL; nil (use the plain colour) when too large or unreadable.
      def self.texture_data(material, state)
        texture = material.texture
        return nil if texture.nil?
        path = File.join(Dir.tmpdir, "vgd_scenes_texture_#{Process.pid}_#{state['materials'].size}.jpg")
        texture.write(path)
        bytes = File.binread(path)
        return nil if bytes.bytesize > MAX_TEXTURE_BYTES || state[:bytes] + bytes.bytesize > MAX_TEXTURE_TOTAL
        state[:bytes] += bytes.bytesize
        'data:image/jpeg;base64,' + [bytes].pack('m0')
      rescue StandardError
        nil
      ensure
        File.delete(path) if path && File.exist?(path)
      end
    end
  end
end
