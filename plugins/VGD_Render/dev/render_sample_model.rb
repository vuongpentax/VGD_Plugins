# encoding: UTF-8
# Model mẫu dựng bằng SketchUp giả lập (render_fake_sketchup.rb), dùng cho test xuất GLB và test giao diện.
# Chạy riêng để ghi file GLB: ruby dev/render_sample_model.rb <đường dẫn.glb> [số bản ghế] [số mặt mỗi ghế] [--live] [--lights] [--assets] [--scatter]
require 'zlib'
require 'json'
require_relative 'render_fake_sketchup'
require_relative '../runtime/vgd_render/core/model_io'
require_relative '../runtime/vgd_render/core/glb_writer'
require_relative '../runtime/vgd_render/core/model_export'
require_relative '../runtime/vgd_render/core/render_scatter'

module SampleModel
  module_function

  # Ảnh PNG 2 x 2 hợp lệ (ô cờ), đủ để GLTFLoader nạp texture.
  def png
    chunk = ->(type, data) { [data.bytesize].pack('N') + type + data + [Zlib.crc32(type + data)].pack('N') }
    rows = ["\0" + [200, 150, 90, 90, 60, 40].pack('C*'), "\0" + [90, 60, 40, 200, 150, 90].pack('C*')].join
    "\x89PNG\r\n\x1a\n".b + chunk.call('IHDR', [2, 2, 8, 2, 0, 0, 0].pack('NNCCCCC')) +
      chunk.call('IDAT', Zlib::Deflate.deflate(rows)) + chunk.call('IEND', '')
  end

  # Ghế = mặt ngồi + lưng, chia nhỏ thêm `strips` dải để tăng số tam giác khi đo tốc độ.
  def chair_definition(strips)
    faces = Sketchup.box_faces(18, 18, 2).each { |f| f.material = nil }
    back = Sketchup.box_faces(18, 2, 20)
    back.each { |f| f.instance_variable_set(:@points, f.instance_variable_get(:@points).map { |x, y, z| [x, y + 16, z + 2] }) }
    strips.times do |i|
      x = i * 18.0 / strips
      faces << Sketchup::Face.new([[x, 0, 2.01], [x + 18.0 / strips, 0, 2.01], [x + 18.0 / strips, 18, 2.01], [x, 18, 2.01]], [0, 0, 1])
    end
    Sketchup::ComponentDefinition.new('Ghế', faces + back)
  end

  def build(chairs: 12, strips: 0)
    wood = Sketchup::Material.new('Gỗ', [150, 105, 70], texture: Sketchup::Texture.new('go.png', png))
    red = Sketchup::Material.new('Đỏ', [190, 40, 40])
    glass = Sketchup::Material.new('Kính', [160, 200, 230], alpha: 0.35)
    stone = Sketchup::Material.new('Sàn', [210, 205, 195])
    floor = Sketchup.box_faces(240, 240, 1).each { |f| f.material = stone }
    chair = chair_definition(strips)
    items = floor.dup
    per_row = [Math.sqrt(chairs).ceil, 1].max
    chairs.times do |i|
      t = Geom::Transformation.translation(20 + (i % per_row) * 26, 20 + (i / per_row) * 26, 1)
      items << Sketchup::ComponentInstance.new(chair, t, name: "Ghế #{i + 1}")
    end
    red_chair = Sketchup::ComponentInstance.new(chair, Geom::Transformation.translation(200, 200, 1))
    red_chair.material = red # mặt không có vật liệu lấy màu đỏ của bản này
    items << red_chair
    items << Sketchup::ComponentInstance.new(chair, Geom::Transformation.mirror_x(230)) # bản lật gương
    table = Sketchup::ComponentDefinition.new('Bàn', Sketchup.box_faces(60, 30, 28).each { |f| f.material = wood })
    items << Sketchup::Group.new(table, Geom::Transformation.translation(90, 160, 1))
    pane = Sketchup::ComponentDefinition.new('Kính', [Sketchup::Face.new([[0, 0, 0], [60, 0, 0], [60, 0, 40], [0, 0, 40]], [0, -1, 0])])
    pane.entities.each { |f| f.material = glass }
    items << Sketchup::Group.new(pane, Geom::Transformation.translation(90, 150, 30))
    hidden = Sketchup::Group.new(Sketchup::ComponentDefinition.new('Ẩn', Sketchup.box_faces(5, 5, 5)), Geom::Transformation.new)
    hidden.hidden = true
    items << hidden
    Sketchup::Model.new(items)
  end

  def glb(model)
    data, stats, = VGD::Render::ModelExport.build(model)
    [VGD::Render::GlbWriter.build(**data), stats]
  end
end

if $PROGRAM_NAME == __FILE__
  path = ARGV[0] or abort('Cần đường dẫn file .glb')
  model = SampleModel.build(chairs: (ARGV[1] || 12).to_i, strips: (ARGV[2] || 0).to_i)
  write = lambda do |file, data, stats, update|
    bytes = VGD::Render::GlbWriter.build(**data)
    File.binwrite(file, bytes)
    meta = { 'stats' => stats.merge('bytes' => bytes.bytesize, 'export_ms' => 0), 'update' => update }
    meta['camera'] = VGD::Render::ModelExport.camera(Sketchup::Model.new.active_view) unless update
    File.write(file.sub(/\.glb\z/, '.json'), JSON.generate(meta))
    stats
  end
  # --lights: thêm bốn đèn (điểm trên sàn, rọi chiếu xuống, mảng rộng 2 m chiếu xuống, dải dài 1,5 m chiếu xuống), như bấm đặt trong khung render.
  if ARGV.include?('--lights')
    lights = VGD::Render::RenderLights
    lights.place(model, 'point', [2.0, 0.0254, -2.0], [0, 1, 0])
    spot = lights.place(model, 'spot', [1.0, 2.4, -1.0], [0, -1, 0])
    lights.write(model, spot.persistent_id, 'power' => 1200, 'angle' => 40)
    rect = lights.place(model, 'rect', [3.0, 2.4, -1.0], [0, -1, 0])
    lights.write(model, rect.persistent_id, 'width' => 2)
    strip = lights.place(model, 'strip', [0.5, 2.4, -2.0], [0, -1, 0]) # đèn dải dài 1,5 m (0.20.0-beta.29)
    lights.write(model, strip.persistent_id, 'length' => 1.5)
  end
  # --assets: hai hộp thay thế của một mô hình thư viện (rộng 0,5, cao 0,9, sâu 0,4 m) trên sàn, bản thứ hai xoay 90°.
  if ARGV.include?('--assets')
    assets = VGD::Render::RenderAssets
    asset = { 'id' => 'ghe_thu', 'name' => 'Ghế thử', 'size' => [0.5, 0.9, 0.4] }
    assets.place(model, asset, [1.0, 0.0, -1.0])
    turned = assets.place(model, asset, [2.0, 0.0, -1.0])
    o = turned.transformation.to_a[12, 3]
    turned.instance_variable_set(:@transformation, Geom::Transformation.new([0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0] + o + [1]))
  end
  # --scatter: nhóm bãi cỏ 2 × 1 m (mặt úp như mặt vẽ trên mặt đất của SketchUp) là vùng rải mô hình ghe_thu, 5 cái / m².
  if ARGV.include?('--scatter')
    m = 1 / 0.0254
    lawn = Sketchup::ComponentDefinition.new('Bãi cỏ', [Sketchup::Face.new([[0, 0, 0], [0, m, 0], [2 * m, m, 0], [2 * m, 0, 0]], [0, 0, -1])])
    group = Sketchup::Group.new(lawn, Geom::Transformation.translation(3 * m, 2 * m, 1.5))
    model.entities << group
    model.selection << group
    VGD::Render::RenderScatter.create(model, 'items' => [{ 'id' => 'ghe_thu', 'name' => 'Ghế thử', 'size' => [0.5, 0.9, 0.4] }], 'density' => 5, 'seed' => 3)
  end
  data, stats, known = VGD::Render::ModelExport.build(model)
  puts JSON.generate(write.call(path, data, stats, false))
  # --live: thêm hai bản cập nhật LiveSync như Ruby gửi: không đổi gì (_same) và ghế bị sửa hình, dời một ghế (_chair).
  if ARGV.include?('--live')
    same, same_stats, = VGD::Render::ModelExport.build(model, known)
    write.call(path.sub(/\.glb\z/, '_same.glb'), same, same_stats, true)
    chair = model.entities.find { |e| e.is_a?(Sketchup::ComponentInstance) && e.name.start_with?('Ghế ') }
    chair.instance_variable_set(:@transformation, Geom::Transformation.translation(-60, -60, 1))
    fewer = VGD::Render::ModelExport.invalidate(known, owners: [chair.definition.entityID])
    edit, edit_stats, = VGD::Render::ModelExport.build(model, fewer)
    write.call(path.sub(/\.glb\z/, '_chair.glb'), edit, edit_stats, true)
  end
end
