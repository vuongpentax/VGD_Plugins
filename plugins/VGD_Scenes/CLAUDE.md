# VGD Scenes

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Scenes. Namespace: `VGD::Scenes`.
- Loader: `runtime/vgd_scenes.rb` (nạp `vgd_scenes/main`).
- Phiên bản: hằng `VERSION` trong `runtime/vgd_scenes.rb` và trong `runtime/vgd_scenes/main.rb`; hai chỗ phải khớp.
- SketchUp tối thiểu: 2022 (Ruby 2.7). SketchUp 2022 không có Overlay API; dùng Tool.
- Dữ liệu: `%APPDATA%/VGD/Scenes/scene_clipboard_v1.json`.

## Cấu trúc

- `runtime/`: loader và thư mục `vgd_scenes/`. Layout: `designer.rb` (hộp thoại riêng, lưu bố cục trong model, dàn trang), `designer_scene.rb` (hình học 3D và camera của scene, chỉ đọc), `designer/` (`designer.html/css/js`, giao diện dùng theme chung qua `../vgd-theme`; `ortho.js` tính khung nhìn trực giao; `viewer.js` vẽ model bằng three.js; `dock.js` luật xếp bảng trái/phải/ẩn, thuần túy; `sheet_ops.js` thêm/xóa/dời trang, cắt/dán view, thuần túy; `vendor/three.min.js` r150 copy từ VGD Diagram, không sửa), `auto_dim.rb` (dim tự động khi dàn trang: chi tiết nhìn thấy, tag loại trừ, mức tối thiểu; phần tính thuần túy), `layout_doc.rb` (luật lề, tỉ lệ, tự điền chữ, vùng chừa; thuần túy, không gọi SketchUp).
- `dev/`: test, `package.py`, `deploy.ps1`, `native_smoke.rb`, `check_ruby27.py`, `package.json`.
- `research/`: tư liệu nghiên cứu.

## Kiểm thử

- Tải lại code: `ruby dev/test_reload.rb` (chạy từ `plugins/VGD_Scenes`; giả lập SketchUp, kiểm tra mục menu, không nhân đôi giao diện, lỗi file giữ bản đang chạy).
- Từ `plugins/VGD_Scenes/dev`: `npm install` một lần, rồi `npm test` (cần Node 20+ và Chromium của Playwright). Có thể chạy riêng `npm run test:ruby`. Thư viện Node chỉ phục vụ kiểm tra, không cần cho runtime.
- Từ gốc repo, nếu có SketchUp 2022 và Python 3.8+: `python plugins/VGD_Scenes/dev/check_ruby27.py` để kiểm tra thêm bằng Ruby 2.7.2 của SketchUp 2022 (đường dẫn khác đặt qua biến môi trường, xem README).
- Layout giả lập (không cần SketchUp): `dev/test_layout_doc.rb`, `dev/test_designer_flow.rb`, `dev/test_designer_dialog.rb`, `dev/test_sheet_items.rb`, `dev/test_auto_dim.rb`, `dev/test_designer_scene.rb` (chạy trong `npm run test:ruby`), `node dev/test_designer_ortho.cjs`, `node dev/test_designer_dock.cjs`, `node dev/test_designer_sheet_ops.cjs` và `node dev/test_designer_ui.cjs`, `node dev/test_designer_save_ui.cjs`, `node dev/test_designer_edit_ui.cjs`, `node dev/test_designer_notes_ui.cjs`, `node dev/test_designer_layers_ui.cjs`, `node dev/test_designer_shapes_ui.cjs`, `node dev/test_designer_dock_ui.cjs` (giao diện, Chromium).
- Chưa xác minh native: tạo scene và export trong SketchUp thật, LayOut API; xem `HANDOFF.md` mục "Kiểm tra và việc cần tiếp tục".

## Đóng gói

- `python dev/package.py` tạo RBZ. RBZ là ZIP của **nội dung** `runtime/` (loader và thư mục ngang hàng), không bọc thêm thư mục `runtime`. Khi runtime đổi thì tạo lại RBZ.
- `dev/deploy.ps1` mặc định cài vào SketchUp 2022 (allowlist file, có backup/rollback); dùng `-PluginRoot` cho bản khác.
- Không đưa `node_modules`, file xuất thử hay bản sao cài đặt lên git.

## Tài liệu đọc trước khi sửa

- `README.md`, `HANDOFF.md` (yêu cầu người dùng, phạm vi bảo vệ khi cài, lịch sử thay đổi).

## Quy tắc riêng

- Không dùng `SectionPlane.deactivate` hoặc `Entities.bounds`. Cẩn thận `Styles.selected_style=` với `active_style` trên SketchUp trước 2025.
- Không xóa definition, attribute, scene cũ hay mặt cắt thuộc plugin khác. Chỉ thao tác scene không do VGD tạo khi người dùng chọn.
- Preview mặt cắt dùng operation thường, không dùng transparent operation. Chưa có observer chặn Save khi đang preview, nên tắt preview trước khi lưu SKP. Native Undo/Redo trong lúc preview chưa được kiểm chứng; không khẳng định đã loại bỏ mọi crash.
- `dev/native_smoke.rb` chỉ chạy với model rỗng; guard từ chối model có geometry hoặc scene. Không bỏ guard để chạy trong bản vẽ đang làm.
- Giao diện dùng bộ theme chung `runtime/vgd_scenes/vgd-theme/` (bản sao do `tools/sync_vgd_theme.py` chép, không sửa tay): `<body class="vgd-ui">`; tùy chọn là `<input type="checkbox" class="vgd-switch-input">` (nút gạt 40 × 22), ô chọn trong danh sách scene là `class="vgd-checkbox"` (15 × 15); tiêu đề h1/h2 viết `.vgd-ui h1`/`.vgd-ui h2`. `test_cleanup_ui.cjs` cấm một số chuỗi trong `dialog.css` (kể cả `1.4`), nên không ghi chú kiểu đó vào CSS. Danh sách file deploy trong `dev/deploy.ps1` phải có `vgd-controls.css`.
