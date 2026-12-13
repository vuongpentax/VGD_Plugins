# VGD Render — hướng dẫn cho Claude

## Thông tin plugin

- Tên extension: `VGD Render`; loader `runtime/vgd_render.rb`; mã trong `runtime/vgd_render/`, namespace `VGD::Render`.
- Toolbar: `VGD RND`, nút bật / tắt (`VGD::Render.toggle_dialog`). Menu con: `Extensions → VGD → VGD Render`, có mục `Tải lại code`; mục menu của hộp thoại chỉ mở (`show_dialog`).
- Phiên bản: `runtime/vgd_render/version.rb`; README phải khớp khi đổi. Số phiên bản hiện dưới logo (Ruby gửi `onVersion` khi `ready`).
- Mục tiêu: render thời gian thực model SketchUp bằng three.js (WebGL, raster), cách dùng giống D5 Render. Kế hoạch 8 giai đoạn (0–7) do chủ dự án duyệt: Claude Doc "Kế hoạch VGD Render" (https://claude.ai/artifact/QHQTjdbH9SMb45LB9GR3bN). Path tracing chỉ quyết sau giai đoạn 5.
- SketchUp tối thiểu: 2023 (chủ dự án chốt). SketchUp 2022 và 2023 cùng dùng Chromium 88 (CEF 88), 2024 dùng Chromium 112: mã giao diện phải chạy trên Chromium 88 (`dev/test_compat.cjs`).

## Cấu trúc

```text
runtime/vgd_render.rb            loader
runtime/vgd_render/
├── main.rb  version.rb  code_files.rb  reload.rb     nạp, phiên bản, danh sách file, tải lại code
├── core/    glb_writer.rb  model_export.rb          Ruby: ghi GLB (thuần), đọc model SketchUp
├── ui/      dialog.rb  dialog.html  dialog.css  viewer.js  render.svg  vgd-theme/
└── vendor/  three.bundle.js  THREE_LICENSE.txt      three.js đã gom (dựng bằng dev/three_bundle/)
```

- `core/glb_writer.rb`: dữ liệu thuần Ruby → GLB 2.0 (không gọi API SketchUp). Màu sRGB đổi sang tuyến tính, mọi vật liệu `doubleSided`, texture nằm trong BIN, chỉ số 16 bit khi ≤ 65.535 đỉnh.
- `core/model_export.rb`: model → meshes / nodes / materials. MỖI định nghĩa thành một mesh ở tọa độ riêng (inch), mỗi bản là một node có ma trận; khóa mesh = (định nghĩa, vật liệu kế thừa của bản cha), vì mặt không vật liệu lấy màu bản cha như SketchUp. Node gốc `ROOT_MATRIX` đổi inch → mét và Z lên → Y lên (`to_render` dùng cùng phép đổi cho camera). Mặt có texture lấy UV của SketchUp (v lật cho glTF), mặt không texture chiếu phẳng theo mặt, đơn vị mét. Chỉ đọc đối tượng đang thấy (`visible?`: ẩn, tag, thư mục tag).
- `ui/dialog.rb`: `send_model` đọc cả model, ghi GLB, gửi sang JS từng đoạn base64 `CHUNK` ký tự (`onModelBegin` / `onModelChunk` / `onModelEnd`); trong lúc gửi `busy?` đúng (chặn Tải lại code). Trang mở bằng file:// nên JS không tự đọc file tạm được.
- `ui/viewer.js`: renderer ACES, `RoomEnvironment` làm môi trường tạm, mặt trời tạm có bóng; `buildInstances` gom mesh cùng hình học + vật liệu (≥ 2 bản, không lật gương) thành `InstancedMesh`; `OrbitControls` (chuột trái / giữa xoay, Shift hoặc chuột phải dời). Hook kiểm thử: `VGD.__debug()`, `__render()`, `__colors()`.
- `vendor/three.bundle.js`: three.js + GLTFLoader, OrbitControls, RoomEnvironment gom thành MỘT file IIFE (biến toàn cục `THREE`), dịch về chrome88, vì Chromium chặn ES module từ file://. KHÔNG sửa tay: đổi bản three.js thì sửa `dev/three_bundle/package.json` rồi `cd dev/three_bundle && npm ci && node build.mjs`. Không dùng CDN (plugin phải chạy khi không có mạng).
- `ui/vgd-theme/`: bản copy của `shared/vgd-theme` (`tools/sync_vgd_theme.py`), không sửa tay.
- `code_files.rb`: danh sách file nạp, MỘT nơi cho `main.rb` và `reload.rb`. Thêm file thì thêm vào đây và `dev/package.py`.

## Kiểm thử

- `ruby dev/test_export.rb`: xuất GLB từ model giả lập (`dev/fake_sketchup.rb`, `dev/sample_model.rb`).
- `ruby dev/test_reload.rb`: menu, toolbar bật / tắt, tải lại nhiều lần, lỗi cú pháp.
- `node dev/test_ui.cjs [thư mục ảnh]`: khung render trong Chromium (Playwright, WebGL bằng swiftshader); có thư mục thì chụp ảnh sáng / tối. Cần `ruby` để dựng GLB mẫu.
- `node dev/test_compat.cjs`: mã giao diện và bundle không dùng tính năng mới hơn Chromium 88 (cần `npm ci` trong `dev/three_bundle`).
- `ruby dev/sample_model.rb <file.glb> [số ghế] [số dải]`: GLB mẫu để thử tay.
- `ruby tests/test_vgd_conventions.rb` (gốc repo) sau khi đổi tên, menu, toolbar.
- Tốc độ trong Chromium của test là WebGL phần mềm: không dùng làm số đo tốc độ thật.

## Đóng gói

`python dev/package.py` (từ thư mục plugin). Ghi SHA-256 khi gửi RBZ. `outputs/`, `*.rbz`, `dev/three_bundle/node_modules/` không commit.

## Tài liệu đọc trước khi sửa

- `README.md` (trạng thái, phần chưa xác minh).
- Kế hoạch (Claude Doc ở trên) để biết việc nào đã duyệt.
- `shared/HUONG_DAN_THEME.md` mục 9, 10 (chuẩn giao diện dialog).

## Quy tắc riêng

- Chỉ đọc model. Giai đoạn 0 không ghi gì vào model.
- Màu trong khung render là ảnh render, không đổi theo theme giao diện (nền khung 3D cố định).
