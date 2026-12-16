# Bàn giao VGD Render 0.20.0-beta.51 (15/12/2026)

Việc: đợt A mục 1 theo kế hoạch D5 2.9: **Scene lưu môi trường và hậu kỳ như D5**, kèm bay chuyển cảnh bật / tắt và hàng chờ, video theo thiết lập từng scene.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `f3f9f91` test viết trước: `dev/test_render_look.rb` (25 kiểm tra), `dev/test_render_look.cjs` (11), 19 kiểm tra giao diện trong `dev/test_render_ui.cjs`, thêm vào CI.
2. `70219e1` Ruby: `core/render_look.rb` (mới), lưu thiết lập vào góc nhìn đã lưu và Scene SketchUp (thuộc tính trang), chế độ lưu riêng / áp dụng chung lưu theo model, HDRI đang được scene dùng không bị dọn.
3. `991110b` JS dùng chung: `anim/render_look.js` (mới), góc nhìn giữ thiết lập khi đổi tỉ lệ / sửa / đổi tên, video lấy được đoạn và vị trí trong đoạn.
4. `4d31172` giao diện: thẻ "Thiết lập theo Scene", chấm đánh dấu, Cập nhật / Chép / Dán, bay chuyển cảnh, hàng chờ và video theo thiết lập từng scene.
5. `a8a8da5` phiên bản 0.20.0-beta.51 (version.rb, README, CLAUDE.md).
6. `dc8815f` đồ thị mã nguồn.
7. `cbc0643` sửa một bước test giao diện viết sai (bấm đóng bảng Hàng chờ đã tự mở).

## 2. Từng mục

1. **Mỗi scene lưu môi trường và hậu kỳ:** bầu trời / HDRI / mặt trời, phơi sáng, cắt gần. Áp cho góc nhìn đã lưu của VGD Render và cả Scene của SketchUp.
2. **Hai chế độ như D5** (thẻ "Thiết lập theo Scene", công tắc "Lưu riêng từng scene"): bật (mặc định) thì bấm scene nào đọc thiết lập scene đó; tắt (áp dụng chung) thì giữ thiết lập đang chỉnh khi đổi scene. Chế độ lưu theo từng model.
3. **Cập nhật:** nút Cập nhật lưu camera kèm thiết lập vào scene; đang chỉnh khác thiết lập đã lưu thì nút sáng lên để nhắc. Scene có thiết lập riêng có chấm nhỏ cạnh tên.
4. **Chép / Dán:** chép thiết lập scene này dán sang scene khác.
5. **Bay chuyển cảnh:** công tắc "Bay chuyển cảnh" (mặc định bật, nhớ trong máy). Bay 1 giây; bấm phím đi, kéo chuột hay lăn chuột thì dừng bay. Đang xuất ảnh thì không bay.
6. **Hàng chờ và video:** mỗi mục hàng chờ giữ thiết lập scene lúc thêm, khi xuất chờ HDRI tải xong rồi mới chụp. Video đi qua nhiều scene thì môi trường và hậu kỳ chuyển dần giữa các scene. Xuất xong trả lại thiết lập đang xem.

## 3. Test và số đo

- CI run 49569227629 (commit cbc0643): đạt cả hai job. Ruby: mọi test đạt, có `test_render_look.rb` 25/25. Giao diện: `test_render_ui.cjs` 411 đạt 0 lỗi (beta.50: 390), `test_ui.cjs` đạt, `test_render_look.cjs` 11/11.
- Trên máy làm việc: các test Ruby, test Node không cần trình duyệt, `test_compat.cjs`, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
- Lần chạy CI đầu trên 4d31172 lỗi ở đúng một bước test viết sai (bấm nút đóng bảng Hàng chờ rồi bấm Xuất hàng chờ bị ẩn); 18 kiểm tra mới khác đã đạt; sửa test ở cbc0643.

## 4. File cài

- `VGD_Render_v0.20.0-beta.51_261215.rbz` (đóng từ cbc0643), SHA-256 `ed10c2cc275202befec47a242b1f9f6256d6b770459cb2454c7d24f070d5bc48`, 3.107.425 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.51_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.51_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test ở mục 3 (SketchUp giả lập, Chromium trên CI).
- Thủ công: chưa.
- Chưa xác minh: chạy trong SketchUp thật (ghi thuộc tính vào Scene SketchUp, Ctrl+Z sau khi Cập nhật, cảm giác bay 1 giây, thời gian chờ HDRI khi xuất hàng chờ). beta.28 đến 51 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Anh đã chọn "Chờ anh bấm Nhập" khi mở file khác lúc đang Render: làm ở beta.52.
2. Test "quay view khi đồng bộ (chất lượng Cao, có AO): vẽ nhẹ trong lúc quay" một lần lỗi trên CI ở commit đồ thị beta.50 (máy CI vẽ một khung ~791 ms, lâu hơn 250 ms chờ), lần khác đạt. Test phụ thuộc tốc độ máy, chưa sửa.
3. Kế tiếp đợt A: bảng hậu kỳ theo D5 2.9 (phơi sáng sang Hậu kỳ, tự phơi sáng, Vùng sáng / Vùng tối, cân bằng trắng K + Tint, lóa ống kính, quang sai màu), phím còn lại, tiêu cự mm, nghiêng, tầm mắt.
