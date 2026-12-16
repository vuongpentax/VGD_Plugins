# Bàn giao VGD Render 0.20.0-beta.44 đến beta.45 (15/12/2026)

Nhánh `claude/vgd-render-dev` trên `vuongpentax/VGD_Plugins`, nối tiếp beta.43 (70d2674). Chưa gộp `main`, chưa phát hành.
Đầu nhánh lúc bàn giao: **6248c29**. CI run 49490564544 đạt cả hai job (Ruby + quy ước, giao diện Playwright 362 đạt / 0 lỗi).

Kèm theo cùng đợt (không phải code): `D5_checklist_261215.md` (bảng so tính năng D5) và `Ke_hoach_theo_D5_2.9_261215.md`
(kế hoạch sửa và bổ sung theo D5 2.9, chờ anh duyệt).

## 1. Các commit

| Commit | Việc |
|---|---|
| ad7a89c | test khử nhiễu path tracing (viết trước, tái hiện) |
| b773769 | code khử nhiễu path tracing khi xuất (Tắt / Nhẹ / Mạnh) |
| 13f3ee5 | 0.20.0-beta.44: số phiên bản, README, ghi chú CLAUDE.md |
| 77c9233 | đồ thị mã (khử nhiễu) |
| 7d91f7c | test tỉ lệ khung hình theo góc nhìn / Scene (viết trước, tái hiện) |
| 1f3b7ce | code tỉ lệ khung hình riêng từng góc nhìn và Scene, khung tỉ lệ trên khung xem |
| 1d86af9 | 0.20.0-beta.45: số phiên bản, README, ghi chú CLAUDE.md |
| 62d041e | đồ thị mã (tỉ lệ theo góc nhìn) |
| f36b805 | sửa test khử nhiễu: đo độ hạt trong lòng mặt phẳng |
| 6248c29 | sửa test tỉ lệ theo Scene: không giả định khung xem hẹp hơn 16:9 |

## 2. Từng việc

1. **Khử nhiễu path tracing (beta.44).** Bảng Ảnh có ô **Khử nhiễu**: Tắt / Nhẹ / Mạnh, mặc định Nhẹ; chỉ mở khi chọn
   Path tracing (vẽ Thường thì khóa). Sau khi đủ số mẫu, plugin vẽ thêm một ảnh dẫn (hướng mặt và độ sâu) rồi lọc à-trous
   nhiều lượt: chỉ làm mịn giữa các điểm cùng mặt, cùng độ sâu, nên cạnh vật và mép khung giữ nét. Nhẹ 3 lượt, Mạnh 5 lượt.
   Tốn rất ít (CI đo 27 ms cho ảnh 160 × 90, mức Mạnh); không đổi độ sáng ảnh. Lựa chọn nhớ như các ô khác của bảng Ảnh.
2. **Tỉ lệ khung hình theo góc nhìn / Scene (beta.45, như D5).** Bấm một góc nhìn đã lưu hay một Scene ở cột trái thì góc
   đó thành **đang chọn** (tên đậm, có dấu). Đổi ô **Tỉ lệ** khi đang chọn thì tỉ lệ lưu vào góc đó trong model:
   góc lưu trong Render ghi cùng góc nhìn; Scene SketchUp ghi vào thuộc tính của Scene (một thao tác, Ctrl + Z được).
   Lần sau bấm lại góc đó thì ô Tỉ lệ tự đổi theo. Khung xem hiện **khung tỉ lệ** (viền, ngoài khung tối đi); ảnh, video,
   ảnh 360° và việc thêm vào hàng chờ đều theo tỉ lệ của góc đang chọn. Xoay, đi lại bằng chuột vẫn giữ góc đang chọn
   (vào scene canh camera rồi xuất). Nút **Bỏ chọn góc nhìn** về tỉ lệ chung như cũ; góc đang chọn bị xóa thì tự bỏ chọn.
   Scene đã đổi tên hay xóa trong SketchUp mà chưa nạp lại thì báo "Scene đã đổi trong SketchUp, hãy chọn lại."
   **Đổi hành vi:** tỉ lệ rộng hơn khung xem giờ cắt trên dưới (như D5), trước đây thì lấy rộng ra hai bên.

## 3. Kết quả test

- Máy làm việc (Linux, Ruby giả lập SketchUp): mọi `dev/test_*.rb` đạt (có `test_render_views.rb` 38); mọi
  `dev/test_*.cjs` không phải giao diện đạt (có `test_render_views.cjs` 19, `test_render_output.cjs` 23);
  `tests/test_vgd_conventions.rb` đạt; `tests/check_graphs.rb` không có đồ thị cũ.
- CI run 49490564544 (6248c29): Test Ruby và quy ước repo đạt; Test giao diện (Playwright, Chromium) 362 đạt / 0 lỗi.
- Hai lần CI trước hỏng, đều do test, không do code:
  1. Run 49487099971 (77c9233): phép đo khử nhiễu tính cả cạnh vật (model chỉ chiếm khoảng 5% khung) nên độ hạt giảm
     chưa tới ngưỡng. Sửa test (f36b805): đo trong lòng mặt phẳng; nay độ hạt 57,22 → 20,78 khi chọn Mạnh.
  2. Run 49488867035 (f36b805): test tỉ lệ giả định khung xem hẹp hơn 16:9; cửa sổ CI rộng hơn (1,87) nên khung cắt hai
     bên là đúng. Sửa test (6248c29) tính theo khung xem thật; cả hai cách cắt đã có test riêng của `frameFit`.

## 4. Gói cài

- `VGD_Render_v0.20.0-beta.45_261215.rbz`: SHA-256 `9ec6f682acadca0cff8f48919e4f4e47f74499442ab8db9795549380ec799a84`,
  3.086.891 byte, đóng từ 6248c29 bằng `dev/package.py`.
- `VGD_Render_v0.20.0-beta.45_261215_rbz.zip`: bọc RBZ để app không đổi đuôi thành .bin (giải nén ra file .rbz rồi cài).
- `VGD_Render_src_0.20.0-beta.45_261215.zip`: mã nguồn plugin tại 6248c29.
- Không đóng gói riêng beta.44 (beta.45 đã gồm cả beta.44).

## 5. Đã xác minh / chưa xác minh

- Đã xác minh tự động: các test ở mục 3.
- Đã xác minh thủ công: không có.
- **Chưa xác minh trong SketchUp thật**: khử nhiễu trên card đồ họa thật (khử nhiễu dùng ảnh số thực; máy nào trình duyệt
  của SketchUp không vẽ được loại ảnh này thì chưa biết sẽ ra sao); ghi tỉ lệ vào Scene SketchUp và Ctrl + Z; khung tỉ lệ khi kéo giãn cửa sổ.
  beta.28 tới beta.45 đều chưa thử trên máy thật.

## 6. Thấy mà chưa làm

- Ảnh path tracing lớn hơn 2048 điểm ảnh vẽ từng mảnh; khử nhiễu chạy riêng từng mảnh nên có thể thấy đường nối nhẹ
  giữa các mảnh ở mức Mạnh (đã ghi trong README).
- Danh sách số mẫu path tracing vẫn bắt đầu từ 64; có khử nhiễu rồi thì 16 hay 32 mẫu có thể đủ dùng thử nhanh.
- Video dùng một tỉ lệ cho cả đoạn (tỉ lệ của góc đang chọn), không đổi tỉ lệ giữa các góc.
- Scene SketchUp tên rỗng: tỉ lệ vẫn lưu theo số thứ tự, nhưng đổi chỗ Scene trong SketchUp thì báo phải chọn lại.
- D5 lưu theo Scene cả môi trường, hậu kỳ, DOF, mặt cắt gần; VGD mới lưu tỉ lệ. Đã đưa vào kế hoạch (beta.47).
