# Bàn giao VGD Render 0.20.0-beta.56 (15/12/2026): hết đợt A

Bản này gồm cả phần của beta.54 và beta.55 (hai bản đó không gửi riêng vì CI phát hiện lỗi, đã sửa trong beta.56). Dừng sau đợt A theo lời anh; đợt B, C, D chờ anh thử và báo ổn định.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main, từ `9f3caef` beta.53)

1. beta.54: `c0a0784` test trước, `34d6d91` code (tự phơi sáng, lóa ống kính, lệch màu viền), `939a9fe` phiên bản, `c267aaf` đồ thị, `e1a7392` test in lỗi JS, `f6207f1` sửa lỗi JS (phơi sáng chạy trước khi tạo điều hướng).
2. beta.55: `55688b1` test trước, `08ad7ea` code (tab Xuất, kéo cỡ các thanh, ảnh thu nhỏ), `6b3a7d7` phiên bản, `5ea017b` đồ thị.
3. beta.56: `e8d9ac4` test trước, `92fd73f` code (phím, tiêu cự, tầm mắt, khóa, về góc trước), `ce41db6` test + `83179bd` sửa Tự phơi sáng, `a542d74` phiên bản, `316565b` đồ thị.
4. Sửa sau CI: `7525572`, `d8d2f6b`, `c2b5698`, `d46fe40` (test), `4ffa823` và `bd8e858` (code: tính lại tỉ lệ khung), `9b04d36` README.

## 2. Từng mục

1. **Tự phơi sáng** (tab Hiệu ứng, mặc định tắt): tự chỉnh sáng theo cảnh trong ±5 EV; ô Phơi sáng thành mức bù thêm. Khi xuất, cả ảnh và cả video dùng một mức.
2. **Lóa ống kính** khi thấy mặt trời (Trời quang, Chiều tà; bị che thì yếu đi) và **Lệch màu viền**. Hình lóa VGD tự vẽ.
3. **Xuất ảnh / video gọn như D5 2.9**: bấm Ảnh hay Video thì thiết lập nằm ở tab Xuất cuối cột phải, khung render không bị che. Video có dải góc nhìn dưới khung.
4. **Kéo cỡ các thanh** như thanh tray: cột trái, cột phải, thư viện, thanh trên, dải Video. Nhớ cỡ, bấm đúp mép về mặc định, khung render luôn còn ít nhất 320 px.
5. **Ảnh thu nhỏ** cho góc nhìn đã lưu và Scene: tự vẽ ngầm khi khung rảnh; bấm tới góc nào thì chụp lại đúng thiết lập góc đó. Chỉ giữ trên máy, không ghi vào model.
6. **Phím theo D5 2.9**: Shift ×4, Shift + Space ×2, Space chậm ×0,25; Alt + V đổi Tự do / Đi bộ; Z phóng tới vật đang chọn; I / G Chọn vật liệu / đối tượng; L ẩn hiện dấu đèn; Alt + L tầm chiếu đèn; F9 ẩn hiện mọi bảng; F2 xem nhanh.
7. **Bảng Camera**: ô Tiêu cự mm và ô Tầm mắt (m). **Bảng Điều hướng**: Khóa điều hướng và Về góc trước (tối đa 20 bước).
8. Sửa: ô Phơi sáng bị Tự phơi sáng kéo ngược; khung đổi cỡ lúc đang xuất hay khi bật tắt dải Video thì máy ảnh giữ tỉ lệ cũ (hình kéo dãn).

## 3. Test và số đo

1. CI run 49609056413 (`9b04d36`): đạt cả hai job. Giao diện `test_render_ui.cjs` 475 đạt 0 lỗi (beta.53: 420); `test_ui.cjs` 862 đạt.
2. Các lần CI trước lỗi và đã sửa: beta.54 lỗi JS khi mở (sửa `f6207f1`); Tự phơi sáng kéo ngược ô bù (lỗi thật, sửa `83179bd`); test mở lại cửa sổ dùng sai cách mở trang Playwright (sửa test); tỉ lệ khung sau khi đổi chế độ Video sang Ảnh (lỗi thật, sửa `4ffa823`, `bd8e858`, test chỉnh theo bố cục mới).
3. Trên máy làm việc: mọi test Node không cần trình duyệt, mọi test Ruby, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
4. Số đo CI: path tracing 1024 cạnh 4 mẫu ~6,0 s; dừng sớm 32 mẫu nhanh 1,74 lần; quay view đồng bộ vẽ nhẹ nhanh 22,9 lần. Không đổi so với beta.53.
5. Không tải được ảnh giao diện từ CI về để so trước / sau (mạng của máy làm việc chặn nơi lưu ảnh của GitHub). Ảnh vẫn có ở mục `vgd-render-screenshots` của run trên GitHub.

## 4. File cài

1. `VGD_Render_v0.20.0-beta.56_261215.rbz`, SHA-256 `8cf65892cf16ed0ae8d6fa864b40206a27fdf119a93e3dd77509134ed47c8483`, 3.120.733 byte, đóng gói từ `9b04d36` bằng `dev/package.py`.
2. `VGD_Render_v0.20.0-beta.56_261215_rbz.zip` (bọc zip vì app đổi đuôi .rbz thành .bin), `VGD_Render_src_0.20.0-beta.56_261215.zip` (mã nguồn).

## 5. Đã xác minh

1. Tự động: toàn bộ test ở mục 3.
2. Thủ công: chưa.
3. Chưa xác minh: chưa thử trên SketchUp thật (beta.28 đến beta.56).

## 6. Thấy nhưng chưa làm, rủi ro

1. Alt + V và Alt + L có thể không tới được khung Render trên Windows, vì Alt mở menu SketchUp. Nếu không ăn, em đổi phím khác.
2. F12 (hủy xem trước) chưa làm: VGD chưa có xem trước dần để hủy.
3. Thu nhỏ cửa sổ không tự co lại cột trái / phải đã kéo to.
4. Ảnh thu nhỏ vẽ lại sau mỗi lần LiveSync cập nhật model; ảnh tự vẽ ngầm không có hậu kỳ, ảnh chụp khi bấm tới thì có.
5. Tầm chiếu đèn (Alt + L) vẽ hình cầu cho cả đèn mảng và đèn dải.
6. F2 lưu luôn mức Thấp cho lần sau.
7. Xoay nghiêng (roll) không làm, theo kế hoạch.
8. Độ mạnh Vùng sáng / Vùng tối (beta.53) vẫn chờ anh xem.
9. Test "quay view khi đồng bộ (chất lượng Cao, có AO)" đôi khi trượt trên CI (có từ trước).
