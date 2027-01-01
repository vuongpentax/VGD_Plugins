# VGD Dim · 4.0.4

**4.0.4 (icon theo bộ chung nét 1,0).** Đồng bộ 2 icon (Dim, Smart Dim) với bộ icon chung `shared/VGD_ICON_SYSTEM_PREVIEW.html`: nét 1,0, màu nhấn `#B48963` (thay `#A67C58` cũ), cỡ và canh giữa chuẩn. Chỉ đổi hình icon, không đổi tính năng hay cách dùng. Cần mở lại SketchUp để icon thanh công cụ hiện bản mới.

**4.0.3 (theme chung đầy đủ).** Hộp thoại dùng thêm chuẩn điều khiển chung `vgd-theme/vgd-controls.css`: 17 ô tick thành nút gạt 40 × 22 px (hiệu ứng 180 ms, vẫn là checkbox nên không đổi cách lưu hay đọc), không hiện thanh cuộn dọc (vẫn cuộn bằng con lăn chuột), tiêu đề mục giữ cỡ 12 px. Bỏ khai báo trùng `--vgd-on-accent` trong `dialog.css` (lấy từ theme chung). Chỉ đổi giao diện; không đổi tính năng. Kiểm tra tự động: `node dev/test_ui.cjs` (Chromium, có thử đột biến: bỏ link controls hoặc bỏ class nút gạt thì test báo lỗi), `ruby dev/test_reload.rb`, `ruby dev/test_toolbar.rb`, `dev/check_ruby.cjs`, `python dev/package.py`; **chưa thử trong SketchUp thật**; `dev/test_deploy.py` cần Windows (PowerShell) nên chưa chạy ở đây. Bản thử, chưa phát hành, chưa gửi RBZ.

Trước đó, **4.0.3-beta.1 (khóa chuột phải và khóa bôi chữ).** Hộp thoại không còn hiện menu chuột phải mặc định của trình duyệt (Tải lại, Kiểm tra...); riêng trong ô nhập vẫn giữ Sao chép / Dán. Kéo chuột trái không còn bôi xanh chữ hay cả bảng (ô nhập vẫn chọn được chữ). Menu chuột phải riêng của plugin (nếu có) vẫn chạy. Thay đổi nằm ở theme chung (`vgd-theme/vgd-theme.css` và `vgd-theme.js`), không đổi tính năng khác. Vùng cần chép chữ bằng chuột thì thêm class `vgd-selectable`. Kiểm tra tự động: `node tests/test_theme_locks.cjs` (Chromium, từ gốc repo); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa đóng gói.

Bản ổn định 4.0.3 (chi tiết ở [RELEASE_NOTES_v4.0.3.md](RELEASE_NOTES_v4.0.3.md); bản ổn định trước là 4.0.2). Kiểm tra: tự động bằng mô phỏng (các test trong `dev/` chạy với SketchUp giả lập); đã được người phát hành dùng thử trong SketchUp (các test tự động chạy với SketchUp giả lập). Các kết quả PASS, ngày tháng và lượt cài ở các mục lịch sử bên dưới thuộc các bản cũ.

Tiếp tục từ **VGD_Dim_6.rbz (Claude 3.2.0)** theo yêu cầu 07/10/2026. Sidebar 6 mục và scope chung; giữ palette T+ / VGD, có theme sáng/tối. Đọc [DEVELOPMENT_NOTES.md](DEVELOPMENT_NOTES.md) cho rà soát/giới hạn/checklist native.

- **Dim thủ công và vùng**: tạo Dimension native bằng cách chọn hai điểm rồi chọn phía đặt đường dim. Đặt Boundary bằng hai góc đối diện; Smart Dim chỉ đo chi tiết nằm hoàn toàn trong vùng đang hoạt động. Tạo Detail Region có tên bên trong Boundary để giới hạn đo vào chi tiết nhỏ. Vùng được lưu trong model và có thể chọn/xóa từ giao diện.
- **Smart Dim**: chọn Group/Component tủ; đo ±X/±Y/±Z theo trục riêng của tủ, camera hoặc gần gốc; ngang/đứng, nối tiếp/tổng, offset và lọc theo mm. Hỗ trợ xoay Z tùy góc, mirror X/Y, scale theo trục. Chặn tủ nghiêng/shear/khối khác hệ trục. Dim native gom trong Group có metadata; chạy lại cùng tủ/mặt/Scene thay bộ cũ sau khi dựng thành công. Không xóa Group chỉ vì trùng tên; bộ V6 cũ không có metadata cần xóa thủ công một lần.
- **Mặt cắt / Scene**: ưu tiên một mặt cắt đang bật, song song trục tủ; Group/Tag `000_DIM_SEC_<tên mặt cắt>` riêng (ví dụ `000_DIM_SEC_A-A`); mặt thường dùng `000_DIM_<tên view>` (`000_DIM_TOP`, `000_DIM_FRONT`…). Dim bên trong Untagged; Group giữ Tag. Tùy chọn gắn Scene hiện tại cô lập riêng Tag này ở các Scene có lưu Tags, không ghi camera/style. Scene hiện tại chưa lưu Tags sẽ báo lỗi; bỏ tùy chọn để dùng Tag chung. Không có Scene thì bộ chưa gắn Scene.
- **Một chạm**: nút Smart Dim riêng trên toolbar/menu dùng options và style của lần đo thành công cuối. Cấu hình lưu JSON Base64 an toàn trên máy; không lưu khi validation hoặc tạo Dim thất bại.
- **Quét/Áp style**: Đang chọn (mặc định), Group đang mở, Toàn model. Bộ lọc nested/component/ẩn/khóa. Definition dùng chung sửa một lần và ảnh hưởng các bản sao; Make Unique nếu muốn sửa riêng.
- **Dimension**: màu tùy bật, endpoint, hướng chữ song song/theo màn hình, Above/Center/Outside. Dim thường vào 000 DIM; Dim Smart mới giữ Untagged để Group/Scene quản lý hiển thị.
- **Text/Label**: màu riêng, kiểu leader và endpoint Label. Đưa vào 000 TEXT.
- **Model Info**: mở bảng Dimensions/Text. **Làm mới size** tạo lại Dim tuyến tính với font/size/Height mặc định của Model Info và sao chép điểm đo, liên kết, text override, màu, tag, endpoint, vị trí chữ và attributes. Dim bán kính bỏ qua; lỗi sao chép giữ bản cũ. Persistent ID của Dim làm mới thay đổi.
- **APPLY mẫu Model Info**: cầu nối nút Update selected trên Windows English cho Dim/Text chọn trực tiếp; tách khỏi phạm vi quét và không ghi đè màu bằng form. Native font/Height/Undo chưa xác minh trực tiếp.
- **Preset/Auto-Style**: lưu cục bộ trên máy. Preset hệ thống không ghi đè/xóa. Auto-Style tắt mặc định, áp màu/endpoint/leader/tag cho annotation mới bằng observer trì hoãn; annotation mới dùng mẫu chữ Model Info. Không mang preset/Auto-Style theo SKP.
- **Animation**: ghi ShowTransition/TransitionTime/SlideTime/LoopSlideshow trong model. Không chạy slideshow và không có Undo.
- **Đơn vị model**: nút riêng “Áp đơn vị cho toàn model”, có readback/rollback; APPLY style và preset không ghi đơn vị. Tùy chọn mở chữ Dim dạng số mặc định tắt, giữ chữ có lời mô tả và bỏ nhóm khóa.

Các lệnh Dim không có popup hoàn tất; kết quả/lỗi của thao tác Dim nằm trong dòng trạng thái dialog. VGD Dim không tự kiểm tra hay cài cập nhật: VGD Center báo bản mới và cài (từ 4.0.2 plugin không còn bộ tự cập nhật riêng). Thay font trong Model Info rồi lưu SKP để mẫu đi cùng file. APPLY style không tự đổi font; dùng Làm mới size hoặc APPLY mẫu Model Info.

## Mã nhập

Lịch sử files.zip 3.0 và các snapshot runtime V6 được giữ ở repo nguồn cũ. Bản chuyển này chỉ giữ dev/claude_v6_reference/vgd_dim/dialog.html vì dev/build_ui.py còn đọc trực tiếp HTML này. Không nạp reference vào runtime; CSS/JS runtime được giữ nguyên.

## Cài / chạy

Gói tạo theo version trong runtime/vgd_dim/version.rb; source ZIP cùng phiên bản. Extension/toolbar tên **VGD Dim**, loader vgd_dim.rb và namespace VGD::Dim tiếp tục dùng để tránh tạo plugin thứ hai. Cài bằng Extension Manager → Install Extension, rồi khởi động lại SketchUp để nhận toolbar mới.

dev/deploy.ps1 chỉ cài whitelist 35 file vào SU2022, sao lưu và kiểm tra SHA256. Trong app đang mở có thể dùng Extensions → VGD → VGD Dim → Tải lại code. Khởi động lại SketchUp để tên extension/toolbar cập nhật hoàn toàn.

Ruby Console:

```ruby
load File.join(Sketchup.find_support_file('Plugins'), 'vgd_dim', 'reload.rb')
```

## Kiểm tra

check_ruby.cjs: cú pháp; scopes/filters/dedup; style/Units tách riêng; rebuild/metadata/failure; Smart yaw/mirror/scale/section/normals, ownership/replacement/Scene rollback, one-touch/persistence; preset/auto/animation và native bridge mô phỏng. test_store.rb: cấu hình SU2022/Unicode/kiểu JSON, khởi động khi dữ liệu hỏng. test_ui.cjs: 6 bảng, callback vùng và Dim thủ công, payload, keyboard, scope chung, busy, theme lưu lại, toàn bộ bảng ở 760/740/540/360px. test_deploy.py: whitelist 35 file/backup/cài lặp/guard/Cabinet; test_update_installer.ps1: cập nhật trong fixture, giữ file ngoài whitelist và bản sao cũ.

## Thay đổi 3.3.0-beta.8

Thanh điều hướng hiển thị icon, tên và mô tả khi panel rộng; ở 740 px trở xuống chỉ hiện icon và giữ tooltip. Phạm vi áp dụng chuyển vào vùng nội dung ở chế độ hẹp. Nhấn Esc hoặc hủy Dim thủ công luôn mở khóa lại giao diện; hot-reload nạp cả module Boundary và Dim thủ công.

## Cập nhật online pilot

Bản beta.6 thêm Dim thủ công và quản lý vùng đo. Người dùng beta.5 cài beta.6 một lần qua VGD Center hoặc Extension Manager; các bản sau cài qua VGD Center (bộ tự cập nhật riêng đã bỏ từ 4.0.2).

## Sửa lỗi khởi động 3.0.1-beta.1 — 05/10/2026

SketchUp 2022 có thể báo SyntaxError ngay trong read_default khi đọc chuỗi JSON chứa dấu nháy. Store chuyển sang key json2_* với JSON mã hóa Base64. Trên Windows, cấu hình Auto-Style, Smart Dim và preset cũ được khôi phục từ section VGDDim trong PrivatePreferences.json bằng JSON.parse, không eval hoặc sửa tệp cấu hình native. Không đọc cấu hình của plugin khác. Cấu hình lỗi dùng giá trị mặc định; Auto-Style mặc định tắt nên không chặn khởi động. Sau khi cập nhật, lưu bản vẽ, đóng tất cả cửa sổ SketchUp và mở lại.

Kết quả fixture không xác nhận font, liên kết hoặc Undo thực tế trong SketchUp. Kết quả fixture trước đây nằm trong outputs/VALIDATION.json của workspace nguồn, không được chuyển vào repo này. Các phần native vẫn beta cho đến khi kiểm chứng trong app.

Tài liệu chính thức: [DimensionLinear](https://ruby.sketchup.com/Sketchup/DimensionLinear.html), [Entities.add_dimension_linear](https://ruby.sketchup.com/Sketchup/Entities.html#add_dimension_linear-instance_method), [Entity.parent](https://ruby.sketchup.com/Sketchup/Entity.html#parent-instance_method), [Model Info fonts](https://help.sketchup.com/en/sketchup/adding-text-labels-and-dimensions-model).
