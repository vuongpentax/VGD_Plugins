# Bàn giao VGD Render 0.20.0-beta.57 (16/12/2026): giao diện theo D5 2.9, cách A

Bản này chỉ sửa giao diện, không thêm tính năng. Làm các mục 2, 3, 4, 5, 6, 8, 10, 12 của bảng so sánh `So_sanh_giao_dien_D5_2.9_261216.md` (cách A anh chọn). Mục 1 (gộp danh sách Scene) và mục 7 (icon thanh trên) để beta.58, chỉ làm khi anh báo bản này ổn.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main, từ `9b04d36` beta.56)

1. `55b3162` test trước (bố cục mới, sửa test cũ, ảnh chụp giao diện).
2. `ab394a8` code + số phiên bản + README + CLAUDE.md của plugin + đồ thị.
3. `31b9c57` sửa lỗi JavaScript CI tìm ra (id nhóm gập chưa nạp).
4. `14f189e` sửa test (thẻ Thiết lập bị test trước mở sẵn).

## 2. Từng mục

1. **Nút 360° riêng** (mục 8) giữa Ảnh và Video: tab Xuất 360° chỉ có Cỡ ảnh, Định dạng và thẻ 360°. Tab Xuất ảnh không còn thẻ 360°.
2. **Cột trái chia tab Scene / Đối tượng** (mục 3): đèn và vùng rải ở tab Đối tượng. Nhớ tab đang mở.
3. **Thiết lập theo Scene gói vào nút "Thiết lập"** cạnh chữ Scene (mục 2): hai công tắc Lưu riêng từng Scene, Bay giữa các Scene. Mặc định đóng.
4. **Tab Hiệu ứng xếp như D5** (mục 4, 5): Phơi sáng, Chỉnh màu, Bloom, Lóa ống kính, Tối viền, Lệch màu viền, rồi nhóm Nâng cao (AO, ánh sáng hắt trong phòng, phản chiếu SSR, SMAA). Nút gạt ở dòng tiêu đề; bấm tiêu đề để gập / mở, có nhớ; nhóm đang tắt thì gập sẵn, bật lên thì tự mở.
5. **Tab Thuộc tính chỉ hiện khi đang chọn** (mục 10): bỏ chọn thì ẩn và về tab trước đó.
6. **Dòng gợi ý phím** mờ ở đáy khung (mục 12): đổi theo Đi bộ, đặt đèn, đặt mô hình. Tắt ở Menu > Gợi ý phím. Không có trong ảnh xuất.
7. **Sửa chú thích cũ** (mục 6): nút Ảnh, Video, Hàng chờ, nút ẩn cột trái nói đúng chỗ mới.

## 3. Test và số đo

1. CI run 49696837963 (`14f189e`): đạt cả hai job. `test_render_ui.cjs` 497 đạt 0 lỗi (beta.56: 475). Ảnh giao diện chụp đủ 24 ảnh.
2. Test mới: 360°, tab cột trái và nhớ, nút Thiết lập, thứ tự tab Hiệu ứng, gập / mở và nhớ, nhóm tự mở khi bật nút gạt, dòng gợi ý (mặc định, Đi bộ, đặt đèn, tắt / bật ở Menu), tab Thuộc tính ẩn / hiện / về tab cũ, chú thích nút Ảnh.
3. Hai lần CI trước lỗi, đã sửa: lần 1 lỗi JavaScript khi mở Render (lỗi thật, id nhóm gập chưa nạp); lần 2 ba lỗi do chính test (thẻ Thiết lập đã bị test trước mở).
4. Trên máy làm việc: mọi test Node không cần trình duyệt, mọi test Ruby, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.

## 4. File cài

1. `VGD_Render_v0.20.0-beta.57_261216.rbz`, SHA-256 `af2156b428516cf8a5b267e7f8aad0d1f494ce2a2562fc71a59fde545aa35e67`, 3.123.367 byte, đóng gói từ `14f189e` bằng `dev/package.py`.
2. `VGD_Render_v0.20.0-beta.57_261216_rbz.zip` (bọc zip vì app đổi đuôi .rbz thành .bin), `VGD_Render_src_0.20.0-beta.57_261216.zip` (mã nguồn).

## 5. Đã xác minh

1. Tự động: toàn bộ test ở mục 3.
2. Thủ công: chưa.
3. Chưa xác minh: chưa thử trên SketchUp thật (beta.28 đến beta.57).

## 6. Thấy nhưng chưa làm, rủi ro

1. Danh sách vật liệu nay chỉ mở được bằng cách bấm lên một vật thể (vì tab Thuộc tính ẩn khi chưa chọn). Nếu anh muốn xem cả danh sách khi chưa chọn gì, em thêm một lối vào.
2. Tab Thuộc tính không tự mở lại khi mở cửa sổ lần sau (luôn mở ở tab Môi trường hay tab trước đó).
3. Ở chế độ 360°, khung tỉ lệ trên khung render ẩn đi (ảnh 360° không theo khung).
4. Dòng gợi ý dùng chữ VGD tự viết, không chép chữ của D5.
5. Mục 1 (gộp danh sách Scene) và mục 7 (icon thanh trên) chờ beta.58.
6. Rủi ro cũ còn đó: Alt + V, Alt + L có thể bị menu SketchUp nuốt; test "quay view khi đồng bộ" đôi khi trượt trên CI.
