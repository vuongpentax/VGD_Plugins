# VGD Dim

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Dim. Namespace: `VGD::Dim`.
- Loader: `runtime/vgd_dim.rb`; thư mục mã `runtime/vgd_dim/`.
- Phiên bản: `runtime/vgd_dim/version.rb`.
- SketchUp tối thiểu: 2022.

## Cấu trúc

- `runtime/`: mã chạy.
- `dev/`: `package.py`, `deploy.ps1`, `native_smoke.rb`, `build_ui.py`, các file `test_*` và `check_ruby.cjs`.

## Kiểm thử

- Menu và Tải lại code (mục lẻ ngoài menu, mở cửa sổ khi tải lại): `ruby dev/test_reload.rb` (chạy từ `plugins/VGD_Dim`; giả lập SketchUp, nạp mã thật).
- Toolbar hiện lần đầu cài: `ruby dev/test_toolbar.rb` (chạy từ `plugins/VGD_Dim`; giả lập SketchUp, nạp mã thật).
- Test nằm trong `dev/`: `test_core.rb`, `test_engine.rb`, `test_smartdim.rb`, `test_store.rb`, `test_regression.rb`, `test_fixture.rb`, `test_native_style.rb`, `test_ui.cjs`, `test_deploy.py`, `check_ruby.cjs`. Tài liệu không ghi lệnh chạy riêng từng file; xem đầu mỗi file.
- Trạng thái chức năng và phần chưa xác minh native: `FEATURE_STATUS.md`, `DEVELOPMENT_NOTES.md`.

## Đóng gói

- `python dev/package.py` tạo RBZ, source ZIP, `outputs/PACKAGES_SHA256.json`.

## Tài liệu đọc trước khi sửa

- `README.md`, `DEVELOPMENT_NOTES.md`, `FEATURE_STATUS.md`, `ANNOTATION_REQUIREMENTS.md`, `SELECTION_REQUIREMENTS.md`.

## Quy tắc riêng

Yêu cầu mới ngày 2026-10-07: tiếp tục VGD_Dim_6.rbz, sidebar, mặt cắt/Scene/Tag, thay bộ Dim trùng, one-touch, giới hạn xoay và tách Units. Chỉ phát triển Dim; không sửa Cabinet/Scenes/Importer/Library.

- Tên VGD Dim; loader vgd_dim.rb, namespace VGD::Dim, thư mục vgd_dim. Style T+ sáng/nâu đồng.
- Phạm vi selected/context/model, mặc định selected; bộ lọc nested/components/hidden/locked. Definition dùng chung dedup, ảnh hưởng các bản sao và giải thích trên UI.
- Smart Dim: trục riêng của tủ, upright yaw/mirror/axis scale; không gắn nhãn projected size cho tilt/shear/khác hệ trục. Group owned metadata, thay bộ cùng nguồn/mặt/Scene sau khi dựng xong; không xóa trùng tên hoặc Group có nội dung thêm tay. Tag mặt cắt riêng, Dim nội bộ Untagged; giữ selection. Không tạo edge/mesh.
- Scene: chỉ riêng Tag bộ Smart và các Scene lưu Tags; không update camera/style hay tự bật flag Scene. Tủ/Group cũ V6 không có metadata không tự xóa. Xem DEVELOPMENT_NOTES.md.
- UI 6 tab, scope chung và theme sáng/tối. Sửa giao diện thẳng trong `runtime/vgd_dim/dialog.html`/`dialog.css`/`dialog.js`: `dev/build_ui.py` đã lệch với HTML đang dùng (thiếu thanh bên có mô tả, nút theme chung, link `vgd-theme/`, class `vgd-ui`, `vgd-switch-input`), chạy sẽ ghi đè mất; import_claude_ui.py là lịch sử. Hộp thoại dùng bộ theme chung `vgd-theme/` (vgd-theme.css, vgd-controls.css, vgd-theme.js); ô tick là `<input type="checkbox" class="vgd-switch-input">` (nút gạt 40 × 22), khóa localStorage `vgd.dim.theme`.
- Core style: màu tùy bật; Dim endpoint/orientation/position; Label endpoint/leader; Text/Label tag 000 TEXT.
- Rebuild Dim tuyến tính theo mẫu Model Info. Giữ điểm/liên kết/text override/style/attributes; tạo xong mới xóa Dim cũ; lỗi giữ bản cũ, radial skip, cập nhật selection sang replacement. Không hứa giữ persistent ID.
- APPLY mẫu Model Info chỉ Dim/Text chọn trực tiếp trên Windows English. Native Undo riêng, lỗi một phần báo rõ; không nói đã xác minh native nếu chưa chạy.
- Preset và Auto-Style lưu cục bộ. Auto mặc định tắt, observers phải trì hoãn setters, suspend khi thao tác manual, tắt/reload dọn observers/timers, không cản Undo.
- Units tách hoàn toàn khỏi STYLE/Core.run/preset, chỉ apply_units_model từ nút riêng. Mở numeric text mặc định tắt. Animation không có Undo; không hứa Undo Scene/Options nếu chưa kiểm chứng native.
- Không popup hoàn tất; lỗi/kết quả inline. Không nạp dev/claude_reference vào runtime.
- Kiểm thử có ý nghĩa geometry/scopes/rebuild/error/services/UI. Deploy whitelist 35 file, backup/hash, không tác động plugin khác.

