# Bàn giao VGD Render 0.20.0-beta.49 (15/12/2026)

Nhánh `claude/vgd-render-dev` (chưa gộp main). Việc: tăng tốc path tracing tiếp (dừng sớm khi ảnh đủ mịn, xét các cách giảm thời gian vẽ mẫu khác), có ô bật / tắt và ngưỡng trong bảng xuất, thanh tiến trình đúng, số trước / sau cùng cảnh đo như beta.48.

## 1. Commit

| Commit | Nội dung |
|---|---|
| d86af9e | Test trước: mốc đo, độ hạt theo ô, ngưỡng, ô Dừng sớm, đo trước / sau, đường chia ô, đo số lần dội |
| 024ec1a | Code: dừng sớm theo ô 256, ghép ô rồi khử nhiễu cả mảnh, ô Dừng sớm, thanh tiến trình không lùi |
| c8e8ca3 | Sửa test: thanh tiến trình chỉ ghi khâu path tracing (khâu ghi file sau đó tính lại từ 0, không phải lỗi) |
| 1a7a91c | Đổi số phiên bản 0.20.0-beta.49 (version.rb, README, CLAUDE.md); bản đóng gói từ commit này |
| 143ea05 | Cập nhật đồ thị mã (graph.json, GRAPH_REPORT.md) |

## 2. Từng việc

1. **Dừng sớm khi đủ mịn** (ô mới "Dừng sớm" trong bảng Ảnh, chỉ mở khi Cách vẽ là Path tracing):
   - Chia mỗi mảnh thành ô 256 × 256 điểm. Mỗi ô dò tới mốc 4, 8, 16, 32... mẫu; ở mỗi mốc chụp ảnh ô và so với mốc trước (chênh độ sáng trung bình, lấy ô con 32 × 32 tệ nhất). Dưới ngưỡng thì ô đó thôi dò.
   - Mức: Tắt (dò đủ số mẫu như beta.48), Khi mịn vừa (nhanh, ngưỡng 2,5), **Khi mịn (mặc định, 1,5)**, Khi rất mịn (0,8). Số mẫu đã chọn thành số mẫu tối đa. Dưới 16 mẫu thì không dừng sớm (mốc so đầu tiên là 8).
   - Các ô xong được chép vào một ảnh số thực cỡ cả mảnh, rồi mới khử nhiễu cả mảnh một lần: bộ lọc nhìn qua đường chia ô nên không lộ đường nối (đo: chênh ở đường chia ô 0,20, thấp hơn chênh giữa ô 1,67).
   - Thanh tiến trình tính theo diện tích ô và số mẫu ước cần, không chạy lùi; chữ tiến độ ghi "mảnh 1 / 1, ô 3 / 12, mẫu 16 / 32".
2. **Các cách giảm thời gian vẽ mẫu khác (đã đo):**
   - Giảm số lần dội tia 6 → 3: chỉ nhanh dưới 1 % đến 3 % (3275 → 3252 ms vẽ mẫu), không đáng mất ánh sáng hắt nên giữ 6.
   - Cắt tia ngẫu nhiên (russian roulette): thư viện three-gpu-pathtracer đã có sẵn từ lần dội thứ 3, không cần thêm.
   - Chia ô (tile): đã có từ trước (mảnh 2048, phần nhỏ 512), nay thêm ô 256 cho dừng sớm.

## 3. Test và số đo

- Node: test_render_output đạt (thêm mốc đo, độ hạt theo ô, số mẫu ước cần, tiến độ theo ô). Ruby: mọi dev/test_*.rb đạt. Repo: test_vgd_conventions đạt, check_graphs không có đồ thị cũ.
- CI giao diện (Playwright, card đồ họa giả lập bằng CPU): run 49548945698 trên 1a7a91c đạt 382/0. Lần đầu (024ec1a) trượt 1 test do test ghi cả thanh của khâu ghi file (đã sửa test ở c8e8ca3, code không đổi).
- Số đo CI, cùng cảnh như beta.48 (1024 × 546), chỉ để so tương đối:

| Việc | Trước (vẽ đủ, như beta.48) | Sau (dừng sớm mức Khi mịn) |
|---|---|---|
| Tối đa 32 mẫu | 27,6 s (lần chạy 1: 26,5 s) | 19,5 s (lần 1: 18,6 s), nhanh hơn 1,41 tới 1,42 lần |
| Số ô dừng sớm | không có | 8 / 12 ô (ít nhất 8 mẫu, nhiều nhất 32, trung bình 16,8) |
| Tốn thêm để đo độ hạt | 0 | 92 ms |
| Độ sáng trung bình ảnh | 209,1 | 209,5 (như nhau) |
| 4 mẫu, 6 → 3 lần dội | 3275 ms vẽ mẫu | 3252 ms vẽ mẫu |

- Lợi nhiều hơn khi chọn nhiều mẫu (256, 512, 1024): ô trời, tường trơn dừng ở vài chục mẫu, chỉ góc tối, kính, bóng mềm dò tới mức tối đa. Cảnh test nhỏ, nhiều vật trong khung nên số lợi còn thấp.

## 4. RBZ

- `VGD_Render_v0.20.0-beta.49_261215.rbz`: SHA-256 `d6c8ffad839aa60668f5c06a7124750e35923f74db34cdf77e69853c26be05c4`, 3.095.379 byte, đóng từ 1a7a91c bằng `dev/package.py`.
- Gửi kèm `_rbz.zip` (app đổi đuôi .rbz thành .bin khi tải) và `VGD_Render_src_0.20.0-beta.49_261215.zip`.

## 5. Đã xác minh

- Tự động: test Ruby, Node, test repo, CI giao diện (ở trên).
- Thủ công: chưa.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới beta.49). Ngưỡng các mức đặt theo cảnh test; trên ảnh thật có thể cần chỉnh lại sau khi anh xem thử.

## 6. Thấy nhưng chưa làm

- Ngưỡng dừng sớm chưa chỉnh theo ảnh thật (cần anh xuất thử vài cảnh ở mức Khi mịn, xem có còn hạt ở góc tối không).
- Khử nhiễu Mạnh ở 2 mẫu có lúc chỉ giảm độ hạt khoảng 15 % (từ beta.48).
- Bản kế: màn hình chờ logo VGD + thanh tiến trình + nút Hủy khi bật Render đọc model (anh yêu cầu 15/12 13:12), rồi đợt A.
