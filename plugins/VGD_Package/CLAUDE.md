# VGD Package

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Package. Namespace: `VGD::Pack`.
- Loader: `vgd_package.rb` ở gốc plugin (nạp `vgd_package/vgd_pack`).
- Phiên bản: `extension.version` trong `vgd_package.rb`; `README` nằm trong `vgd_package/README.md` và cũng ghi số phiên bản.
- SketchUp tối thiểu: 2022.
- Trạng thái: bản nghiên cứu. Trong catalog của VGD Center plugin này ở trạng thái `in_development`, chưa phát hành.

## Cấu trúc

- `vgd_package/`: `vgd_pack.rb`, `package.svg` (icon toolbar `VGD PKG`), `asset.rb`, `scanner.rb`, `collector.rb` (gom texture), `zip_writer.rb`, `compatibility.rb`, `adapters/` (gồm `enscape_files.rb`), `ui/` (HtmlDialog), `research/` (kết quả khảo sát Enscape), `build_package.ps1`, `README.md`.

## Kiểm thử

- Tải lại code: `ruby test/test_reload.rb` (chạy từ `plugins/VGD_Package`; giả lập SketchUp, kiểm tra mục menu, không nhân đôi giao diện, lỗi file giữ bản đang chạy).
- Gom texture, đọc map phụ Enscape và zip: `ruby test/test_collect.rb` (dữ liệu giả; cấu trúc Enscape chưa đối chiếu Enscape thật).
- Giao diện: `node test/test_dialog.cjs` (Chromium, giả lập `sketchup`; cần Playwright).
- Quét và tương thích API: `ruby test/test_scan.rb` (giả lập SketchUp; kiểm tra `Compatibility`, `Asset`, `Scanner`, adapter texture).
- Theo `vgd_package/README.md` đã kiểm tra cú pháp JavaScript, cấu trúc RBZ, tài nguyên giao diện và SHA-256; chưa chạy smoke test trong SketchUp.
- Khi thêm hoặc sửa chức năng, ghi rõ cách kiểm tra đã dùng và phần chưa xác minh.

## Đóng gói

- `vgd_package/build_package.ps1` (PowerShell). File `.rbz` không đưa vào git.

## Tài liệu đọc trước khi sửa

- `vgd_package/README.md`, `vgd_package/research/PHASE0_ENSCAPE_FINDINGS.md`.

## Quy tắc riêng

- Quét dự án chỉ đọc, không ghi file. Collect copy file ra thư mục người dùng chọn; chỉ khi người dùng bật công tắc mới đổi `<Filepath>` Enscape trong model thành `maps/<tên>` (một bước Ctrl+Z), bằng cách thay đúng chữ trong chuỗi XML gốc. Việc Enscape nhận đường dẫn tương đối chưa được kiểm chứng với Enscape thật. Kiểm tra Enscape hiện chỉ ở chế độ đọc; không relink khi chưa có báo cáo từ model Enscape thật.
- Báo cáo có thể chứa đường dẫn tuyệt đối và giá trị attribute: không đưa báo cáo thật của người dùng vào repo.
