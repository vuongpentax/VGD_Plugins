# encoding: UTF-8

module VGD
  module AiChat
    # Ảnh khung nhìn SketchUp cho người dùng chấm ghi chú, và tìm món nằm dưới từng chỗ chấm. Chỉ xem, không sửa gì.
    # Bốn tia ở bốn góc khung nhìn được nhớ kèm ảnh, nên chấm xong mà người dùng đã xoay góc khác thì vẫn ra đúng món.
    module NoteView
      WIDTH = 1800
      # Tia nhìn song song bắt đầu lùi ra ngoài model chừng này lần cỡ model
      BACK = 2

      class << self
        def take(model)
          view = model.active_view
          file = File.join(Store.run_dir, 'ghi_chu.jpg')
          width = WIDTH.clamp(200, [view.vpwidth.to_i * 2, 200].max)
          PinView.without_pins do
            view.write_image(filename: file, width: width, height: (width * view.vpheight / view.vpwidth.to_f).round, antialias: true, compression: 0.88, scale_factor: [width / view.vpwidth.to_f, 1.0].max)
          end
          { 'anh' => [File.binread(file)].pack('m0'), 'kieu' => 'image/jpeg', 'goc' => { 'tia' => corners(view), 'phoi_canh' => view.camera.perspective?, 'tep' => Windows.path(model) } }
        end

        # x, y từ 0 tới 1. cho: tên món cho người dùng xem. tai: chỗ đó cho bot
        def at(model, look, x, y)
          rays = look['tia']
          return unless rays.is_a?(Array) && rays.size == 4 && look['tep'] == Windows.path(model)

          from, way = ray(rays, x, y, look['phoi_canh'] == true, model)
          point, path = model.raytest([Geom::Point3d.new(*from), Geom::Vector3d.new(*way)], true)
          return { 'cho' => 'chỗ trống', 'tai' => 'không có món nào ở đúng chỗ chấm' } unless point

          items = path.to_a.select { |entity| Pins::INSTANCES.include?(entity.typename) }
          items = path.to_a.last(1) if items.empty?
          names = Pins.names(items)
          place = point.to_a.map { |v| v.to_f * 25.4 }.map { |v| v.round(1).to_s.sub(/\.0\z/, '') }.join(', ')
          { 'cho' => names.join(' › '), 'tai' => "SketchUp, món #{names.join(' > ')} (id #{items.map(&:persistent_id).join('.')}), chỗ chấm #{place} mm trong model" }
        end

        # Tia đi qua một chỗ của ảnh, tính từ tia ở bốn góc: trên trái, trên phải, dưới trái, dưới phải
        def ray(rays, x, y, deep, model)
          middle = Solids.unit(rays.map { |_, way| Solids.unit(way) }.reduce { |a, b| a.zip(b).map(&:sum) })
          # Đưa về cùng một mặt phẳng trước mắt thì đi đều giữa các góc
          spots = rays.first(3).map { |from, way| deep ? from.zip(way).map { |a, b| a + b / Solids.dot(way, middle) } : flat(from, rays[0][0], middle) }
          spot = spots[0].each_index.map { |i| spots[0][i] + (spots[1][i] - spots[0][i]) * x + (spots[2][i] - spots[0][i]) * y }
          return [rays[0][0], Solids.unit(spot.zip(rays[0][0]).map { |a, b| a - b })] if deep

          far = model.bounds.empty? ? 1000.0 : model.bounds.diagonal.to_f * BACK + 1000
          [spot.zip(middle).map { |a, b| a - b * far }, middle]
        end

        private

        def corners(view)
          wide, tall = view.vpwidth, view.vpheight
          [[0, 0], [wide, 0], [0, tall], [wide, tall]].map { |x, y| view.pickray(x, y).map { |part| part.to_a.map(&:to_f) } }
        end

        def flat(from, base, middle)
          off = Solids.dot(from.zip(base).map { |a, b| a - b }, middle)
          from.zip(middle).map { |a, b| a - b * off }
        end
      end
    end
  end
end
