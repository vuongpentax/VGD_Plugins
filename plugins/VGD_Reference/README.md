# VGD Reference 1.0.5

**1.0.5 (icon theo bộ chung nét 1,0).** Đồng bộ icon ảnh tham chiếu (sáng và tối) với bộ icon chung `shared/VGD_ICON_SYSTEM_PREVIEW.html`: nét 1,0, màu nhấn `#B48963` (thay `#A67C58` cũ), cỡ và canh giữa chuẩn. Chỉ đổi hình icon, không đổi tính năng hay cách dùng. Cần mở lại SketchUp để icon thanh công cụ hiện bản mới.

**1.0.4 (theme chung đầy đủ).** Hộp thoại dùng thêm chuẩn điều khiển chung `vgd-theme/vgd-controls.css`: danh sách ảnh không còn hiện thanh cuộn dọc (vẫn cuộn bằng con lăn chuột). Cỡ chữ, khoảng cách và màu giữ nguyên (các màu riêng của từng theme vẫn khai báo theo ba khối token sáng, tối, theo Windows). Hộp thoại này không có ô tick hay nút gạt nên không có thay đổi ở phần đó. Chỉ đổi giao diện. Kiểm tra tự động: `node dev/test_manager.cjs` (Chromium, có thêm đo thanh cuộn của danh sách 14 ảnh; có thử đột biến), `ruby dev/test_reload.rb`; **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa gửi RBZ.

Trước đó, **1.0.4-beta.1 (khóa chuột phải và khóa bôi chữ).** Hộp thoại không còn hiện menu chuột phải mặc định của trình duyệt (Tải lại, Kiểm tra...); riêng trong ô nhập vẫn giữ Sao chép / Dán. Kéo chuột trái không còn bôi xanh chữ hay cả bảng (ô nhập vẫn chọn được chữ). Menu chuột phải riêng của plugin (nếu có) vẫn chạy. Thay đổi nằm ở theme chung (`vgd-theme/vgd-theme.css` và `vgd-theme.js`), không đổi tính năng khác. Vùng cần chép chữ bằng chuột thì thêm class `vgd-selectable`. Kiểm tra tự động: `node tests/test_theme_locks.cjs` (Chromium, từ gốc repo); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa đóng gói.

Phiên bản hiện tại 1.0.3, tối thiểu SketchUp 2023; chi tiết ở [RELEASE_NOTES_v1.0.3.md](RELEASE_NOTES_v1.0.3.md). Kiểm tra: tự động (cú pháp Ruby, JSON, đóng gói RBZ); đã được người phát hành dùng thử trong SketchUp. Các kết quả PASS, ngày tháng và lượt cài ở các mục lịch sử bên dưới thuộc các bản cũ.

`VGD Reference` là tiện ích SketchUp để ghim ảnh phía trên khung nhìn mô hình. Ảnh nằm trong lớp phủ theo màn hình và chỉ được giữ trong phiên SketchUp hiện tại; tiện ích không tạo entity và không ghi dữ liệu ảnh tham chiếu vào file `.skp`.

## Tính năng

- SketchUp 2023 trở lên trên Windows 10/11.
- Lớp phủ theo màn hình, có thể bật/tắt trong bảng **Overlays** của SketchUp.
- Thêm ảnh từ máy, kéo ảnh/link ảnh từ trình duyệt hoặc dán ảnh từ bộ nhớ tạm Windows.
- Nhận JPG/JPEG, PNG, BMP, TIFF/TGA; chuyển WebP, GIF, AVIF, SVG, ICO và các định dạng khác qua bộ giải mã của HtmlDialog hoặc Windows. HEIC/HEIF và các định dạng cần codec chỉ nhận được khi máy có bộ giải mã phù hợp.
- Quản lý nhiều ảnh bằng hình thu nhỏ; có chức năng ẩn/hiện, khóa và xóa.
- Bảng quản lý tiếng Việt với nút chuyển giao diện sáng/tối; icon trên toolbar giữ nguyên.
- Di chuyển bằng chuột trái hoặc giữ chuột phải trên ảnh đang chỉnh sửa; xoay bằng tay nắm tròn phía trên ảnh và giữ Shift để bắt góc 90°.
- Đổi kích thước giữ tỷ lệ, phóng to tại vị trí con trỏ, giữ Space và kéo để lia nội dung, khôi phục thu phóng, cắt ảnh và chỉnh mức hiển thị.
- Xóa tất cả ảnh tham chiếu bằng một nút, có xác nhận trước khi gỡ.
- Kéo thả ảnh từ File Explorer, Pinterest và các website vào bảng quản lý. Ưu tiên file ảnh được kéo theo, rồi nguồn ảnh trong HTML/URL; hỗ trợ link trang công khai có metadata ảnh.
- Khi bảng hẹp, các nút chính chỉ hiện icon và chú thích khi rê chuột. Từ 420 px trở lên, hiện icon, tên và mô tả ngắn.
- Texture được lưu đệm và giải phóng khi xóa ảnh, đổi model, tắt lớp phủ hoặc thoát SketchUp.
- Tọa độ màn hình được chuyển đổi qua một bộ xử lý chung cho SketchUp 2023/2024 và 2025 trở lên.

## Cài đặt

Trong SketchUp, mở **Extension Manager → Install Extension** và chọn file `VGD_Reference_v1.0.3.rbz`. Khởi động lại SketchUp sau khi cài. Mở **Extensions → VGD → VGD Reference → Mở bảng quản lý** hoặc nhấn nút **VGD Reference** trên thanh công cụ.

## Kéo ảnh từ Pinterest / web

Giữ chuột trên ảnh đang xem trong trình duyệt, kéo sang bảng **VGD Reference** rồi thả. Bảng sẽ báo đang nhận ảnh và thêm hình thu nhỏ khi xong. Có thể kéo nhiều file ảnh từ Explorer hoặc kéo một link ảnh/trang công khai. Với nguồn `i.pinimg.com`, tiện ích thử bản gốc trước và quay lại URL đã kéo nếu bản gốc không có.

Ảnh đầu vào tối đa 20 MiB, tối đa 32 triệu pixel; PNG sau chuyển đổi tối đa 64 MiB. Ảnh động dùng một khung hình tĩnh. Các định dạng có bộ giải mã phù hợp sẽ được chuyển sang PNG tạm, giữ độ trong suốt nếu nguồn có. Không thể cam kết mọi định dạng riêng như PSD/RAW hoặc mọi codec trên mọi máy. Trang yêu cầu đăng nhập hoặc chặn tải có thể không nhận được bằng link trang; khi đó kéo trực tiếp ảnh hoặc tải ảnh về máy rồi thả.

## Cách hoạt động

Ảnh chỉ tồn tại tạm thời trong phiên SketchUp. Đóng hoặc chuyển model sẽ xóa danh sách ảnh tham chiếu. Đóng bảng quản lý không làm ẩn ảnh. Có thể bật hoặc tắt lớp phủ trong bảng Overlays. Ảnh đã khóa ở trạng thái thụ động; chọn ảnh trong bảng quản lý để chỉnh sửa lại.

## Đóng gói

Chạy `node plugins/VGD_Reference/dev/package.cjs` từ thư mục workspace để tạo file RBZ, source ZIP và mã SHA-256 riêng cho mỗi archive. Script tạo lại icon/manifest, đối chiếu phiên bản và kiểm tra từng file giải nén trùng byte với nguồn. Gói cài đặt chỉ chứa bộ nạp và các file runtime của VGD Reference.

## Icon và giao diện

Icon ảnh có ghim trên toolbar luôn giữ nguyên. Nút ở góc bảng quản lý chuyển giao diện sáng/tối và lưu lựa chọn cho lần mở sau; màu giao diện không thay đổi icon SketchUp.

## Trạng thái kiểm tra

Phép thử trực tiếp trên SketchUp 24.0.484 với bộ máy đồ họa mới đã xác nhận UV dạng mảng hiển thị đủ nội dung ảnh, trong khi UV dạng `Geom::Vector3d` chỉ hiện màu phẳng. Beta.5 dùng UV dạng mảng và sửa các lệnh cập nhật viewport gọi nhầm `View#valid?`. Người dùng đã xác nhận ảnh tham chiếu thật hiển thị đầy đủ sau khi nạp bản sửa. Kiểm tra Ruby và kiểm tra hồi quy cho UV ảnh đầy đủ, UV ảnh đã cắt, cập nhật viewport và các thao tác trong bộ nhớ đều đạt.

Cần kiểm tra tiếp độ trong suốt, bộ nhớ tạm, kéo thả, DPI và các bản SketchUp khác theo danh sách trong `dev/MANUAL_VERIFICATION.md`. Kéo chuột phải và xoay dùng khi ảnh đang ở chế độ chỉnh sửa; chọn dòng ảnh hoặc bấm nút chỉnh sửa để vào chế độ này.

SVG và bảng quản lý beta.6 đã được xem ảnh render và kiểm tra tự động bằng Edge ở cả hai theme, gồm setting icon toolbar, mọi callback nút và kích thước tối thiểu 280×340. Ruby kiểm tra 21 file runtime, đường dẫn icon và các fixture hồi quy đều đạt. Chưa kiểm tra icon/theme beta.6 trực tiếp trong SketchUp; xác nhận native ở trên áp dụng cho bản sửa hiển thị ảnh beta.5.

Các thao tác mới trong 1.0.1 cần được kiểm tra trực tiếp trên bản SketchUp và bộ máy đồ họa đang dùng. Kiểm tra đóng gói chỉ xác nhận nội dung archive khớp nguồn, không thay thế phép thử chuột, xoay, giao diện hoặc hiệu năng link web trong SketchUp.

Ảnh được vẽ trong vùng viewport của SketchUp, trên hình học và nội dung khung nhìn. API Overlay không vẽ đè lên thanh menu, toolbar, tray hoặc các cửa sổ giao diện native; muốn phủ lên các phần đó cần một cửa sổ Windows riêng, có thể che nút và tương tác của SketchUp, nên bản này giữ ảnh trong viewport.

## SketchUp 2022

**Bản 1.0.3 chưa hỗ trợ SketchUp 2022; minimum vẫn là SketchUp 2023.** Overlay chỉ có từ SU2023. SU2022 giới hạn texture theo vòng đời Ruby Tool, nên fallback Tool chưa giữ được ảnh thụ động khi dùng các công cụ dựng hình như bản Overlay. Bộ nạp và runtime kiểm tra phiên bản/capability trước khi nạp lớp Overlay. Chi tiết và probe phát triển độc lập nằm trong [đánh giá SU2022](dev/SU2022_COMPATIBILITY.md).

## Chẩn đoán hiển thị

`dev/diagnose_rendering.rb` vẽ tám ô thử trong SketchUp và ghi báo cáo vào `outputs/render-diagnostics/`. Báo cáo kiểm tra dữ liệu ảnh đã giải mã, texture ID, View, UV, phiên bản và bộ máy đồ họa. Trên máy đã kiểm tra, `View#write_image` không chứa Ruby overlay; kết quả ảnh xuất được đánh dấu chưa đủ để kết luận và cần đối chiếu ảnh chụp màn hình.

`dev/apply_render_fix.rb` nạp bản sửa UV beta.5 vào phiên SketchUp đang chạy để kiểm tra, giữ danh sách ảnh hiện tại và gỡ các ô thử. Script này không nâng cấp toàn bộ luồng nhập ảnh. Để dùng đầy đủ bản mới, cài gói beta.7 trở lên và khởi động lại SketchUp.

## Tải lại code

Menu **Extensions → VGD → VGD Reference → Tải lại code** nạp lại mã sau khi cài đè bản mới mà không cần mở lại SketchUp (không cho tải lại khi đang chỉnh sửa hoặc nhập ảnh; giữ nguyên ảnh đang có). Menu và toolbar mới chỉ có tác dụng sau khi mở lại SketchUp. Kiểm tra: `ruby dev/test_reload.rb` (chạy từ `plugins/VGD_Reference`, bằng giả lập SketchUp).
