# VGD Diagram 0.19.0

Bản phát hành đầu tiên của VGD Diagram: vẽ sơ đồ cây lắp ráp và dựng video lắp ráp theo cách dùng của D5 Render. Yêu cầu SketchUp 2022 trở lên.

## Tính năng chính

- **Sơ đồ lắp ráp:** cây cấu kiện (gom bản giống nhau kèm số lượng), nhãn số trên cây và trên mô hình 3D, xuất SVG, ảnh theo cụm và theo bước, danh sách CSV.
- **Thứ tự lắp lấy theo timeline (như D5):** mỗi segment đi vào là một bước, bắt đầu sớm hơn thì số nhỏ hơn. Ghi vào model khi bấm Lưu chuyển động. Đề xuất thứ tự tạo sẵn timeline từ dưới lên. Nhóm mẹ hiện số nhỏ nhất của nhóm con.
- **Timeline chuyển động:** nhiều làn, kéo thả, thu phóng (Alt + cuộn), chọn nhiều, chuột phải và phím tắt (Ctrl + C / X / V / D / A, Ctrl + Z / Ctrl + Shift + Z, Delete, Space phát / dừng).
- **Mẫu chuyển động:** Theo Tách rời, Rơi xuống, Nâng lên, Gom vào / Nổ ra, Bay vào / Bay ra theo hướng, Trượt 4 hướng, Phóng vào / Thu nhỏ, Mở / Đóng cánh, Tháo dỡ. Có easing, nhịp, sắp xếp, khoảng cách, ẩn / hiện trước và sau, hiệu ứng Xoay, Nảy khi chạm, Phình.
- **Chọn cấu kiện kiểu D5:** bấm thẻ mẫu để tạo segment, chọn trên 3D, cây hoặc tag, phím G chọn cả nhóm, Xong.
- **Scene, shot, camera:** lưu góc nhìn và nhóm đang ẩn; làn shot (Add Current View, Alt + C); camera bay giữa shot, easing và chuyển động camera (quay quanh, tiến / lùi, nâng / hạ); Camera tự do khi phát.
- **Nhiều Clip** trong một model, mỗi clip timeline và shot riêng, dùng chung scene.
- **Khung 3D:** xoay, lia, thu phóng giống SketchUp; di chuyển Orbit / Fly / Walk như D5 (Orbit xoay quanh điểm dưới con trỏ; Walk đi bộ trên mặt sàn, mắt 1,6 m, không xuyên vật thể); nút Camera chỉnh góc nhìn FOV, tốc độ chuột, tầm mắt Walk; tách rời theo cụm; bảng màu, kiểu vẽ, màu và texture của SketchUp; ẩn / khóa nhóm, bảng Tag.
- **Môi trường (như D5):** tab Môi trường chỉnh ánh sáng (hướng, độ cao, độ sáng mặt trời, ánh sáng nền, đổ bóng, bóng mềm) và vật liệu theo từng vật liệu SketchUp (màu, độ bóng, kim loại, độ trong, bump từ texture hoặc ảnh tự chọn lưu trong model, phát sáng); render raster nhẹ; không sửa vật liệu SketchUp, ảnh và video xuất dùng cùng thiết lập.
- **Xuất:** ảnh PNG / JPG (khung tỉ lệ, nền trong suốt), video WebM hoặc MP4 (H.264, có ffmpeg đi kèm).
- **An toàn dữ liệu:** chỉ ghi vào model khi bấm Lưu; đóng hộp thoại khi còn thay đổi thì được hỏi lưu; Tải lại code không cần mở lại SketchUp.

## Lưu ý khi nâng cấp

- Model đã đặt thứ tự lắp bằng bản thử cũ: nếu chưa có timeline, timeline được tạo từ thứ tự cũ (số giữ nguyên). Nếu đã có timeline mà số lệch, số theo timeline sẽ thay số cũ khi bấm Lưu chuyển động; số trên sơ đồ / ảnh có thể khác bản đã gửi trước.
- Model lưu nhiều clip mà mở bằng bản thử trước 0.19.0-beta.41 thì mọi clip hiện chung một timeline.

## Kiểm tra

Đã kiểm tra tự động (Ruby, JavaScript, giao diện trong Chromium). Đã thử trong SketchUp thật: _(điền sau khi thử)_.
