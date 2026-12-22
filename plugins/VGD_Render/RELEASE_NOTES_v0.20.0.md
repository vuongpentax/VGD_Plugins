# VGD Render 0.20.0

Bản đầu tiên phát hành của VGD Render, thay thế VGD Diagram (đổi tên ở 0.20.0-beta.2). Danh sách tính năng đầy đủ: `docs/vgd-render/TINH_NANG.md`.

- **Render thời gian thực kiểu D5:** đọc toàn bộ model đang thấy, vật liệu và texture SketchUp, LiveSync khi sửa model, điều hướng Tự do / Đi bộ, camera, góc nhìn và Scene.
- **Sơ đồ lắp ráp** (từ VGD Diagram cũ): cây cấu kiện, số thứ tự lắp, timeline, xuất SVG / CSV.
- Toolbar `VGD RND`, menu `Extensions → VGD → VGD Render`, có mục `Tải lại code`.
- Dữ liệu lưu trong model ở mục `VGD_Render`; **không đọc dữ liệu của Diagram cũ**.

**Chưa kiểm tra trong SketchUp thật** từ beta.28 đến beta.57, chưa đo tốc độ trên model lớn; thư viện CC0 online chưa gọi máy chủ thật. Hãy thử kỹ trong SketchUp trước khi dùng cho việc quan trọng.

Kiểm tra: tự động bằng mô phỏng và Chromium.
