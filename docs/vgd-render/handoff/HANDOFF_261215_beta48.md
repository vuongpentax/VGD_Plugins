# Bàn giao VGD Render 0.20.0-beta.48 (15/12/2026)

Nhánh `claude/vgd-render-dev` (chưa gộp main). Việc: thanh tiến trình + Hủy cho mọi kiểu xuất, tăng tốc path tracing (anh: "render hơi lâu", chậm nhất là Path tracing).

## 1. Commit

| Commit | Nội dung |
|---|---|
| ee13022 | Test trước: thanh tiến trình, dùng lại cảnh, gom lượt vẽ, đo từng khâu |
| b8b8d8c | Code: thanh tiến trình mọi kiểu xuất; path tracing giữ cảnh, gom lượt vẽ, chép lên khung 1 lần/mảnh, dựng sẵn |
| afbedc9 | Test đo cách cũ và cách mới trong cùng một lần chạy |
| 161739f | Cách đo cũ (chỉ cho test, cờ `legacy`) |
| 6acedc4 | Đổi số phiên bản 0.20.0-beta.48 (version.rb, README, CLAUDE.md) |
| 189ccc2 | Cập nhật đồ thị mã (graph.json, GRAPH_REPORT.md) |
| 9ce94f0 | Nới test khử nhiễu (tạm, thay bằng commit sau) |
| 09d8d3b | Sửa gốc test khử nhiễu: path tracing trong test vẽ với mẫu ngẫu nhiên cố định (`stableNoise`), so Tắt / Mạnh trên cùng một ảnh nhiễu; bản đóng gói từ commit này |

## 2. Từng việc

1. **Thanh tiến trình khi xuất:** thanh chạy tới và dòng "25% · đã chạy 0:10 · còn khoảng 0:30" cho ảnh thường (từng mảnh), path tracing (phần trăm theo diện tích mảnh), 360°, video, ghép MP4, ghi file; khi chạy Hàng chờ dòng này hiện cạnh trạng thái hàng chờ. "Còn khoảng" chỉ hiện sau 1,5 giây và 2 % để khỏi nhảy lung tung. Hủy như cũ, thanh ẩn khi hủy.
2. **Path tracing nhanh hơn:**
   - Mỗi mảnh chỉ chép ảnh lên khung vẽ 1 lần (trước: chép sau mỗi lượt vẽ, 4 đến 16 lần mỗi mẫu).
   - Gom nhiều lượt vẽ rồi mới chờ card 1 lần (trên card thật nhanh, lô lớn hơn; trên CI mỗi lượt đã lâu nên lô = 1).
   - Giữ cảnh và BVH giữa các lần xuất khi model không đổi (khóa theo mesh, hình, vật liệu, vị trí); model đổi thì dựng lại.
   - Chọn Path tracing ở bảng xuất là dựng sẵn cảnh và dịch shader ngay, không chờ tới lúc bấm Xuất. Đổi sang cách vẽ khác thì thả cảnh.
3. **Chưa làm:** dừng sớm khi ảnh đã đủ mịn (ứng viên cho bản sau).

## 3. Test và số đo

- Node: test_render_output 101 đạt (thêm 5 nhóm: đồng hồ, phần trăm, ước còn lại, dòng tiến trình, cỡ lô). Ruby: mọi file dev/test_*.rb đạt. Repo: test_vgd_conventions đạt, check_graphs KHỚP.
- CI giao diện (Playwright, card đồ họa giả lập bằng CPU): run 49542269721 trên 09d8d3b đạt 377/0 (cả job Ruby). Trước đó run 49533380757 trên 6acedc4 đạt 377/0.
- Hai lần CI giữa chừng trượt 1 test: (a) đo quay view đồng bộ 794 ms/khung vì máy CI chậm (bình thường khoảng 50 ms, cùng mã các lần khác đạt); (b) test khử nhiễu Mạnh trượt vì mỗi lần một ảnh nhiễu ngẫu nhiên khác (đã trượt cả ở beta.47). Đã sửa (b) tận gốc ở 09d8d3b.
- Số đo CI (chỉ để so tương đối, card thật nhanh hơn nhiều):

| Việc | Trước (cách cũ) | Sau (cách mới) |
|---|---|---|
| Xuất 1024 × 546, 4 mẫu, cùng lần chạy | 4202 ms / 3923 ms (2 lần CI), 16 lần chép lên khung | 3747 ms / 3571 ms, 1 lần chép (nhanh hơn 1,10 tới 1,12 lần) |
| Dịch shader lần xuất đầu tiên | khoảng 50 s lúc bấm Xuất | làm lúc chọn Path tracing; lúc xuất 0 ms |
| Dựng cảnh (BVH) | mỗi lần xuất | chỉ khi model đổi (cảnh test 7 mesh nên chỉ 2 ms; model thật lớn thì lợi nhiều hơn) |

- Phần lớn thời gian còn lại là vẽ mẫu (khoảng 195 ms mỗi lượt trên CPU giả lập). Muốn nhanh hơn nữa phải giảm số mẫu cần vẽ: dừng sớm khi đủ mịn, hoặc khử nhiễu mạnh hơn để dùng ít mẫu.

## 4. RBZ

- `VGD_Render_v0.20.0-beta.48_261215.rbz`: SHA-256 `6d87dbbdd8d13e39eaa02f0c54c85ca1a366c8a12ef68ef09eed6725cc111e99`, 3.091.783 byte, đóng từ 09d8d3b bằng `dev/package.py`.
- Gửi kèm `_rbz.zip` (app đổi đuôi .rbz thành .bin khi tải) và `VGD_Render_src_0.20.0-beta.48_261215.zip`.

## 5. Đã xác minh

- Tự động: test Ruby, Node, test repo, CI giao diện (ở trên).
- Thủ công: chưa.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới beta.48). Số đo trên card thật chưa có.

## 6. Thấy nhưng chưa làm

- Dừng sớm khi đủ mịn cho path tracing.
- Khử nhiễu Mạnh ở 2 mẫu có lúc chỉ giảm độ hạt khoảng 15 % (ảnh nhiễu có điểm sáng gắt); có thể cải thiện bộ lọc ở bản sau.
- Đợt A còn: Scene lưu môi trường + hậu kỳ, bảng hậu kỳ theo D5, phím Shift×4, Alt đổi điều hướng, Z, L, I, F9/F2/F12.
