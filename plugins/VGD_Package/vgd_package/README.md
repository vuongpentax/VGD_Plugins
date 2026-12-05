# VGD Package 0.2.0-beta.7 — Bản thử

**0.2.0-beta.7 (giao diện gọn lại theo bố cục script Collect Asset).** Hộp thoại chia hai cột: bên trái các nhóm *Quét*, *Collect* (ba công tắc: đổi đường dẫn Enscape, chỉ đối tượng đang chọn, copy .skp; nút *Collect* và *Tạo zip*), *Tìm map thiếu*, *Nâng cao* (đóng sẵn: Set path, Strip paths, Del missing); bên phải số liệu, bộ lọc, bảng tài nguyên và *Xuất CSV*; chân hộp thoại có thông báo (rê chuột để đọc đủ) và nút *Nhật ký*. Công tắc được nhớ giữa các lần mở. Chức năng không đổi so với beta.6 (nút zip thay cho công tắc zip). Kiểm tra tự động: `test_collect.rb` (47), `test_reload.rb` (11), `test_scan.rb` (17), `test_dialog.cjs` (24, kể cả không tràn trang ở 900x640 và 720x480). Chưa thử trong SketchUp/Enscape thật.

Trước đó, **0.2.0-beta.6 (List Assets và sửa hàng loạt)**: lọc, xuất CSV, Set path / Strip paths / Del missing.

Trước đó, **0.2.0-beta.5 (hoàn thiện Collect)**: gom theo vật chọn, hỏi từng file trùng, tiến độ, nhật ký, copy .skp.

Trước đó, **0.2.0-beta.4 (Tìm & nối lại)**: nút Tìm & nối lại map Enscape thiếu theo tên file.

Trước đó, **0.2.0-beta.3 (bộ cài hoàn chỉnh hơn).** Thêm **nút trên thanh công cụ `VGD PKG`** (icon `package.svg`): bấm khi hộp thoại đóng thì mở, bấm lại thì đóng; menu Extensions → VGD → VGD Package → Mở VGD Package dùng cùng lệnh. Menu và thanh công cụ chỉ có hiệu lực sau khi mở lại SketchUp. **Collect** nay có hai công tắc: *Đổi đường dẫn map Enscape về maps/* (mặc định bật) và *Xuất thêm file zip (kèm file .skp)*. Gom file vào `maps/` như cũ (texture SketchUp, texture nhúng, map phụ Enscape và ảnh Enscape nhúng; file trùng tên bị ghi đè, khác nội dung thì hỏi). Khi bật đổi đường dẫn, các `<Filepath>` của Enscape trong model thành `maps/<tên file>` (một bước Ctrl+Z; chỉ thay đúng chữ đường dẫn, giữ nguyên phần XML khác); file thiếu giữ nguyên. Khi xuất zip, `maps.zip` chứa bản sao .skp (đã đổi đường dẫn) cạnh thư mục `maps/`, giải nén ra là mở được. Texture SketchUp nằm sẵn trong .skp nên không đổi. **Chưa kiểm chứng:** Enscape có đọc đường dẫn tương đối `maps/...` hay không (chưa thử với Enscape thật; nên thử trên bản sao model), chưa thử trong SketchUp thật. Kiểm tra tự động: `ruby test/test_collect.rb` (27), `ruby test/test_reload.rb` (11), `ruby test/test_scan.rb` (17), `node test/test_dialog.cjs` (12, Chromium). Bản thử, chưa phát hành.

Trước đó, **0.2.0-beta.2/1 (nút Collect, chưa đổi đường dẫn)**: gom file vào `maps/` và zip.

Trước đó, **0.1.9 (theme chung đầy đủ)**, chỉ đổi giao diện; chi tiết bên dưới.

**0.1.9 (theme chung đầy đủ).** Hộp thoại dùng thêm chuẩn điều khiển chung `vgd-theme/vgd-controls.css`: bảng danh sách không còn hiện thanh cuộn dọc (vẫn cuộn bằng con lăn chuột); tiêu đề giữ cỡ cũ. Hộp thoại không có ô tick hay nút gạt và không có mã màu cứng. Chỉ đổi giao diện. Kiểm tra tự động: `ruby test/test_reload.rb`, `ruby tests/test_vgd_conventions.rb`; **chưa thử trong SketchUp thật**, chưa có test Chromium riêng cho thanh cuộn của hộp thoại này. Bản thử, chưa phát hành.

Trước đó, **0.1.8 (khóa chuột phải và khóa bôi chữ).** Hộp thoại không còn hiện menu chuột phải mặc định của trình duyệt (Tải lại, Kiểm tra...); riêng trong ô nhập vẫn giữ Sao chép / Dán. Kéo chuột trái không còn bôi xanh chữ hay cả bảng (ô nhập vẫn chọn được chữ). Menu chuột phải riêng của plugin (nếu có) vẫn chạy. Thay đổi nằm ở theme chung (`vgd-theme/vgd-theme.css` và `vgd-theme.js`), không đổi tính năng khác. Vùng cần chép chữ bằng chuột thì thêm class `vgd-selectable`. Kiểm tra tự động: `node tests/test_theme_locks.cjs` (Chromium, từ gốc repo); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa đóng gói.

Baseline nghiên cứu 0.1.3: source đã đối chiếu 15 entry trong RBZ local của repo nguồn; không suy ra phát hành công khai hoặc native validation. Layout giữ loader ở cấp trên thư mục vgd_package để bảo toàn đường dẫn builder. Không kèm RBZ/ZIP. Đợt chuyển repository chỉ đối chiếu source/checksum; chưa chạy lại test tự động hoặc kiểm thử native SketchUp. Các kết quả PASS bên dưới thuộc lịch sử workspace nguồn.

Plugin độc lập cho SketchUp 2022 trở lên. Phiên bản này có lớp nhận diện API tương thích, quét texture vật liệu SketchUp và kiểm tra thuộc tính Enscape chỉ đọc. Có nút Collect để gom texture; chưa có chức năng liên kết lại đường dẫn.

## Cài đặt

Cài gói RBZ 0.2.0-beta.7 qua Extension Manager (bản 0.1.3 đã xác minh riêng; từ 0.1.9 trở đi chưa xác minh trong SketchUp); artifact không nằm trong thư mục source này. Mở tại Extensions → VGD → VGD Package → Mở VGD Package.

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
