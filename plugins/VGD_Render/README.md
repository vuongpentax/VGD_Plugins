# VGD Render 0.1.0-beta.1

Plugin SketchUp render thời gian thực model đang mở bằng three.js (WebGL), hướng tới cách dùng giống D5 Render. Đây là bản đầu của **Giai đoạn 0 (nền móng)** trong kế hoạch 8 giai đoạn.

- File cài: `VGD_Render_v0.1.0-beta.1.rbz`.
- Yêu cầu: SketchUp 2023 trở lên, Windows (máy chính để thử). Card đồ họa hỗ trợ WebGL2.
- Mở: toolbar **VGD RND** (bấm lần nữa để đóng) hoặc Extensions → VGD → VGD Render.
- Menu và toolbar mới chỉ hiện sau khi mở lại SketchUp. Mục **Tải lại code** (Extensions → VGD → VGD Render) nạp lại mã sau khi cài đè bản mới.

## Trạng thái

**0.1.0-beta.1 (Giai đoạn 0, nền móng).**

- **three.js r187** (bản mới nhất lúc làm), ánh sáng vật lý chuẩn, tone mapping ACES, màu sRGB. Ánh sáng và môi trường còn tạm (mặt trời cố định có bóng, môi trường phòng dựng sẵn); giai đoạn 3 mới làm mặt trời theo giờ, HDRI.
- **Gửi model dạng GLB nhị phân** (glTF 2.0) thay cho JSON. Mỗi component chỉ gửi hình một lần, các bản đặt chỉ gửi vị trí.
- **Instancing:** component lặp lại (ghế, cửa, cây) gom thành một lần vẽ trên card đồ họa. Bản lật gương vẽ riêng.
- **UV cho mọi mặt**, kể cả mặt chưa có texture (chiếu phẳng, 1 = 1 m), để giai đoạn 2 gán vật liệu PBR.
- **Khung xem tạm:** chuột trái hoặc giữa kéo để xoay, Shift + kéo hoặc chuột phải để dời, lăn để phóng to tại con trỏ. Nút **Làm mới** (đọc lại model), **Vừa khung**, **Góc SketchUp** (về góc nhìn đang xem trong SketchUp lúc làm mới). Điều hướng Orbit / Fly / Walk như Diagram là giai đoạn 1.
- **Bảng thông số** góc dưới trái: số tam giác, mesh, bản đặt, nhóm vẽ chung, lần vẽ mỗi khung, khung hình / giây, thời gian đọc model và nạp, dung lượng GLB. Dùng để đo tốc độ trên model thật.
- Chưa có LiveSync (tự cập nhật khi sửa model): giai đoạn 1. Hiện phải bấm Làm mới.

**Đã xác minh tự động:** GLB hợp lệ (đọc lại cấu trúc, instancing, UV, màu, trong suốt, chỉ số 16/32 bit; file mẫu qua Khronos glTF Validator không lỗi), menu / toolbar / Tải lại code bằng giả lập, khung render trong Chromium (nạp nhiều đoạn, instancing, góc SketchUp, lỗi dữ liệu hỏng, nạp lại không cộng dồn), mã giao diện không dùng tính năng mới hơn Chromium 88.

**Chưa xác minh (cần thử trong SketchUp thật):** cài và mở plugin; đọc model thật (đặc biệt texture, vật liệu kế thừa, mặt cong); tốc độ đọc model của Ruby và tốc độ khung hình trên card đồ họa thật; model lớn (mục tiêu: 2 triệu tam giác mở dưới 15 giây, từ 30 khung / giây); chạy trên SketchUp 2023 (Chromium 88).
