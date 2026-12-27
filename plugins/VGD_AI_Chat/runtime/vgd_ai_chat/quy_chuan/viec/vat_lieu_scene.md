# Vật liệu, hatch mặt cắt, tag và scene
> Dùng khi: xoay vân, hatch mặt cắt, tag và scene

## Vật liệu và vân
1. Dùng vật liệu có sẵn trong file trước. Gán cho cả group hoặc component, trừ khi cần xoay vân từng mặt.
2. Xem ảnh vật liệu để biết vân chạy ngang hay dọc trên ảnh. Mặc định vân chạy theo cạnh dài của tấm.
3. Các tấm cùng một dải, cùng một bộ thì cùng một hướng vân.
4. Sửa hoặc dựng lại hình xong thì căn lại vân ngay, làm đủ cho các bản sao.
5. Xoay vân trên một mặt: `face.position_material(material, [điểm, uv, điểm, uv, ...], true)`, rồi đo lại bằng `face.get_UVHelper`.

## Hatch mặt cắt (SketchUp 2027)
1. Hatch gắn vào vật liệu đang dùng, không tạo vật liệu mới chỉ để làm hatch. Tên hatch đặt theo vật liệu.
2. Mẫu có sẵn nằm trong thư mục `HatchPatterns/Default Hatching` của SketchUp, đuôi `.skh`.
3. `pat = model.hatch_patterns.add('TÊN', 'đường dẫn .skh')`, rồi `material.hatch_pattern = pat`. Group cũng có `hatch_pattern=`.
4. Tắt ô Override Section Fill by Style thì hatch của vật liệu mới hiện: `model.rendering_options['DefaultSectionFillStyleEnabled'] = false`. Việc này đổi kiểu hiển thị, nói trước với người dùng.
5. Hatch ăn theo vật liệu của cả group, không theo màu tô từng mặt bên trong. Món bị kéo giãn (scale khác 1) có thể mất nét hatch.
6. Bản cũ hơn 2027 không có lệnh này: kiểm `model.respond_to?(:hatch_patterns)` trước.

## Tag và scene
1. Tag gán cho group, component; mặt và cạnh để ở Untagged.
2. Tag mới tạo sẽ hiện ở mọi scene cũ. Đặt rõ cho từng scene: `page.set_visibility(layer, true/false)`, rồi chuyển qua từng scene, đọc `layer.visible?` để kiểm. Xong thì trả về scene người dùng đang xem.
3. Các scene cùng góc nhìn thì dùng chung một camera, để hình không giật.
4. Chi tiết bị tấm khác che: đặt một bản sao trên tag riêng ở chỗ trống rồi chụp ở đó.
5. Cả bộ mặt bằng, trần, mặt đứng, phối cảnh: gọi make_scenes. Muốn ẩn trần, đồ rời ở mặt bằng thì tắt tag trước rồi tạo, xong bật lại.
6. Không đổi scene, kiểu hiển thị người dùng đã tự chỉnh nếu chưa được nhờ.
