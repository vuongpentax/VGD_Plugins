# VGD Package 0.2.0-beta.2 — Bản thử

**0.2.0-beta.2 (nút Collect; beta.1 + thêm test giao diện Chromium).** Thêm nút **Collect**: gom texture của model vào thư mục `maps` do người dùng chọn (kèm tùy chọn xuất `maps.zip` để gửi sang máy khác). Gom gồm: texture màu nền và PBR của SketchUp, texture nhúng trong .skp (xuất ra file), file map phụ Enscape (đường dẫn trong `Enscape.Material`) và ảnh map phụ Enscape nhúng (`Enscape.TextureData`). Có file `maps/_vgd_collect.json` ghi danh sách. Quy tắc: file trùng tên trong `maps` bị ghi đè; nếu hai file *khác nội dung* trùng tên thì hỏi ghi đè hay thêm số thứ tự; file thiếu trên máy này được bỏ qua và báo. **Không sửa model và chưa đổi đường dẫn map Enscape**: chưa chứng minh được Enscape tải lại map khi đổi đường dẫn, nên bước đó chờ có người thử với Enscape thật. Texture của SketchUp nằm sẵn trong file .skp nên không cần đổi đường dẫn. Kiểm tra tự động: `ruby test/test_collect.rb` (dữ liệu giả, cấu trúc Enscape dựng theo `research/PHASE0_ENSCAPE_FINDINGS.md`), `ruby test/test_scan.rb`, `ruby test/test_reload.rb`, `node test/test_dialog.cjs` (Chromium: nút Collect, công tắc zip, không có thanh cuộn dọc). **Chưa thử trong SketchUp thật, chưa thử với Enscape thật.** Bản thử, chưa phát hành.

Trước đó, **0.1.9 (theme chung đầy đủ)**, chỉ đổi giao diện; chi tiết bên dưới.

**0.1.9 (theme chung đầy đủ).** Hộp thoại dùng thêm chuẩn điều khiển chung `vgd-theme/vgd-controls.css`: bảng danh sách không còn hiện thanh cuộn dọc (vẫn cuộn bằng con lăn chuột); tiêu đề giữ cỡ cũ. Hộp thoại không có ô tick hay nút gạt và không có mã màu cứng. Chỉ đổi giao diện. Kiểm tra tự động: `ruby test/test_reload.rb`, `ruby tests/test_vgd_conventions.rb`; **chưa thử trong SketchUp thật**, chưa có test Chromium riêng cho thanh cuộn của hộp thoại này. Bản thử, chưa phát hành.

Trước đó, **0.1.8 (khóa chuột phải và khóa bôi chữ).** Hộp thoại không còn hiện menu chuột phải mặc định của trình duyệt (Tải lại, Kiểm tra...); riêng trong ô nhập vẫn giữ Sao chép / Dán. Kéo chuột trái không còn bôi xanh chữ hay cả bảng (ô nhập vẫn chọn được chữ). Menu chuột phải riêng của plugin (nếu có) vẫn chạy. Thay đổi nằm ở theme chung (`vgd-theme/vgd-theme.css` và `vgd-theme.js`), không đổi tính năng khác. Vùng cần chép chữ bằng chuột thì thêm class `vgd-selectable`. Kiểm tra tự động: `node tests/test_theme_locks.cjs` (Chromium, từ gốc repo); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa đóng gói.

Baseline nghiên cứu 0.1.3: source đã đối chiếu 15 entry trong RBZ local của repo nguồn; không suy ra phát hành công khai hoặc native validation. Layout giữ loader ở cấp trên thư mục vgd_package để bảo toàn đường dẫn builder. Không kèm RBZ/ZIP. Đợt chuyển repository chỉ đối chiếu source/checksum; chưa chạy lại test tự động hoặc kiểm thử native SketchUp. Các kết quả PASS bên dưới thuộc lịch sử workspace nguồn.

Plugin độc lập cho SketchUp 2022 trở lên. Phiên bản này có lớp nhận diện API tương thích, quét texture vật liệu SketchUp và kiểm tra thuộc tính Enscape chỉ đọc. Có nút Collect để gom texture; chưa có chức năng liên kết lại đường dẫn.

## Cài đặt

Cài gói RBZ 0.2.0-beta.2 qua Extension Manager (bản 0.1.3 đã xác minh riêng; từ 0.1.9 trở đi chưa xác minh trong SketchUp); artifact không nằm trong thư mục source này. Mở tại Extensions → VGD → VGD Package → Mở VGD Package.

## Chức năng hiện tại

- **Quét dự án** đọc texture diffuse và các texture PBR mà SketchUp hiện tại expose qua API.
- `OK` nghĩa là đường dẫn texture đang tồn tại. `EMBEDDED` nghĩa là SketchUp trả về texture hợp lệ và API có phương thức xuất texture; thao tác quét không ghi file. `MISSING` là đường dẫn không tồn tại và texture không thể xuất theo API đang có. `UNKNOWN` là lỗi khi đọc API.
- **Kiểm tra Enscape** đọc attribute dictionaries của model, vật liệu, entity và component definition, sau đó xuất `VGD_Package_Enscape_Research.json`. Báo cáo giữ giá trị gốc và tìm đường dẫn trong XML/JSON đã tuần tự hóa. Plugin không sửa model.
- Báo cáo có thể chứa đường dẫn tuyệt đối và giá trị attribute; hãy xem lại trước khi chia sẻ.

## Tương thích API

Plugin chuyển phiên bản SketchUp dạng `22.x`, `23.x`, `24.x` thành năm tương ứng để kiểm tra yêu cầu 2022+. Texture diffuse dùng `Material#texture`, `Texture#filename` và `Texture#write`, các API đã có từ trước phiên bản tối thiểu. Getter PBR chỉ được gọi khi runtime phát hiện method tương ứng. SketchUp Ruby API tài liệu hóa texture normal, roughness, AO và metallic từ SketchUp 2025.

Enscape hiện chỉ được kiểm tra ở chế độ đọc. Cần báo cáo từ model có Enscape để xác định dictionary/key/channel thực tế trước khi cân nhắc relink.

## Kiểm thử

Đã kiểm tra cú pháp JavaScript, cấu trúc RBZ, tài nguyên giao diện và SHA-256. Chưa chạy smoke test bên trong SketchUp 2022 hoặc phiên bản mới hơn trong môi trường tạo gói này.

## Tải lại code

Menu **Extensions → VGD → VGD Package → Tải lại code** nạp lại mã sau khi cài đè bản mới mà không cần mở lại SketchUp (đóng và mở lại cửa sổ đang mở; lỗi file thì giữ bản đang chạy). Menu mới chỉ có tác dụng sau khi mở lại SketchUp. Kiểm tra: `ruby test/test_reload.rb` (chạy từ `plugins/VGD_Package`).
