# Bàn giao VGD Render 0.20.0-beta.36 đến beta.41 (14/12/2026)

Nhánh `claude/vgd-render-dev`. Chưa gộp vào `main`, chưa phát hành, chưa có trong VGD Center.
Đầu nhánh khi bàn giao: `d5703de`. Sửa lỗi lag đồng bộ góc nhìn trước, rồi làm 5 hướng nâng chất lượng anh chọn ("Làm cả 5"). Mức Thấp / Vừa giữ nhanh; phần nặng chỉ ở mức Cao hoặc lúc xuất ảnh.

| Bản | Việc | Gói RBZ |
|---|---|---|
| beta.36 | Quay view mượt khi bật Đồng bộ góc nhìn (sửa lỗi lag) | có riêng |
| beta.37 | Bóng đổ mềm và rõ hơn | có riêng, **không dùng** (xem dưới) |
| beta.38 | Phản chiếu đúng cảnh xung quanh (mức Cao) | gộp vào beta.41 |
| beta.39 | Ánh sáng hắt trong phòng, AO 32 mẫu (mức Cao) | gộp vào beta.41 |
| beta.40 | Ảnh xuất mịn hơn (cộng dồn tới 64 khung, nắng lệch nhẹ) | gộp vào beta.41 |
| beta.41 | Path tracing khi xuất ảnh, có Hủy | `d5703de` |

**Chỉ cần cài beta.41** (có đủ cả 6 việc). Gói beta.37 đã gửi vào thư mục có lỗi: lọc bóng 16 điểm làm quay view đồng bộ chậm lại (CI đo chỉ còn nhanh 1,6 lần). Đã sửa ở `6fcaf3b` (lúc quay chỉ lọc 5 điểm). beta.38 đến beta.40 không đóng gói riêng vì code xen kẽ nhau trên nhánh; README vẫn ghi lịch sử riêng từng bản.

## 1. Các commit (cũ đến mới)

- `2796f92` test tái hiện quay view lag khi đồng bộ góc nhìn
- `5ec816d` quay view mượt khi đồng bộ góc nhìn
- `7962bc6` cập nhật đồ thị mã
- `8281a15` 0.20.0-beta.36: số phiên bản và README
- `d7ffec8` test bóng mềm và rõ
- `7b9cf16` bóng đổ mềm và rõ hơn
- `f21191f` cập nhật đồ thị mã (bóng mềm)
- `fc3af30` 0.20.0-beta.37: số phiên bản và README
- `ae06e2f` test phản chiếu cảnh xung quanh
- `51fd95b` phản chiếu đúng cảnh xung quanh ở mức Cao
- `f96ef98` test ánh sáng hắt trong phòng và AO chất lượng cao
- `d4847d7` ánh sáng hắt trong phòng và AO chất lượng cao ở mức Cao
- `5b1bdf1` test xuất cộng dồn mịn hơn
- `9325d53` cập nhật đồ thị mã (ánh sáng hắt)
- `ad41a34` ảnh xuất cộng dồn mịn hơn (lệch nắng mỗi khung, thêm 32 và 64 khung)
- `6fcaf3b` quay view đồng bộ lọc bóng 5 điểm (sửa chậm do bóng 16 điểm của beta.37)
- `19805a8` xuống Vừa / Thấp trả vật liệu phản chiếu ngay; test dấu tốc độ không phụ thuộc thời gian vẽ khung
- `d53cb0f` test path tracing khi xuất ảnh
- `9af99ce` gom thư viện path tracing (three-gpu-pathtracer 0.0.28 bản WebGL, three-mesh-bvh 0.9.18, MIT) vào three.bundle.js
- `a02d7c8` xuất ảnh bằng path tracing
- `0e0a531` test path tracing xuất ảnh thu nhỏ trên CI
- `6b8b551` cập nhật đồ thị mã (path tracing)
- `9cc4562` path tracing tự trải môi trường khối lập phương (bộ đổi của thư viện vướng shader three.js r187)
- `75b9a63` 0.20.0-beta.41: README, ghi chú
- `d5703de` cập nhật đồ thị mã

Không force-push, không merge, không tạo PR, không sửa `shared/vgd-center/`.

## 2. Từng việc

### beta.36: sửa lag đồng bộ góc nhìn
- Nguyên nhân (test tái hiện trước): mỗi lần đổi camera chờ 0,1 giây mới gửi (tối đa 10 lần / giây, nhảy từng nấc); gửi cả camera trùng; khung render vẽ đủ chất lượng (AO, bóng) mỗi lần nhận camera.
- Sửa: camera gửi ngay, tối đa 60 lần / giây (dồn thì gửi camera mới nhất cuối nhịp), bỏ camera trùng. Trong lúc quay vẽ nhẹ (bỏ hậu kỳ, không vẽ lại bản đồ bóng, lọc bóng 5 điểm); dừng tay 0,25 giây thì vẽ lại đủ chất lượng. Ảnh, video, 360° xuất ra không đổi.
- **Đo được (CI, Chromium vẽ bằng CPU, mức Cao, bật AO, 30 khung camera):** lần đầu 859 / 81 ms mỗi khung (nhanh hơn 10,6 lần); các lần chạy sau 14 đến 17 lần (lần cuối 1122,7 / 68,6 ms, nhanh 16,4 lần). Phía SketchUp camera tới sớm hơn tối đa 0,1 giây, dày gấp 6 lần.
- File: `core/live_sync.rb`, `ui/render.js`. Test: `dev/test_live_sync.rb`, `dev/test_render_ui.cjs`.

### beta.37: bóng đổ mềm và rõ hơn
- Khung bóng mặt trời ôm sát hộp bao model theo tia nắng (còn 63% diện tích so với quả cầu cũ), điểm ảnh bóng 1,8 mm trên model mẫu: cạnh bóng rõ, sát chân đồ hơn.
- Độ mềm viền tính theo mét (nắng ~2 cm, u ám ~10 cm), model lớn nhỏ mềm như nhau. Mức Cao lọc 16 điểm (nhòe tối đa 8 điểm ảnh), Vừa giữ 5 điểm.
- Cách làm: sửa đoạn lọc bóng PCF của three.js r187 lúc dựng (chỉ bản đồ bóng 4096); three.js khác thì để nguyên.

### beta.38: phản chiếu đúng cảnh xung quanh (mức Cao)
- Máy ảnh dừng 0,3 giây thì chụp cảnh 6 hướng tại chỗ máy ảnh (256 điểm ảnh mỗi hướng), vật liệu bóng và kim loại phản chiếu ảnh đó (thấy đồ đạc, tường, cửa sổ). Đang quay không chụp; dời quá 5 cm mới chụp lại; ảnh chụp không có dấu đèn. Một lần chụp 1 đến 4 ms. Xuống Vừa / Thấp thì trả vật liệu như cũ ngay.

### beta.39: ánh sáng hắt trong phòng, AO kỹ hơn (mức Cao)
- Tab Hiệu ứng có **Ánh sáng hắt trong phòng** (mặc định bật, 0 đến 2): ánh sáng môi trường lấy từ ảnh chụp của beta.38, nên tường sáng, sàn màu hắt lên đồ vật như dội một lần. AO 32 mẫu (trước 16), Vừa giữ 16.
- Trên model mẫu ngoài trời độ sáng trung bình gần như không đổi (167,0 bật / 167,2 tắt); phòng kín mới khác rõ, CI chưa đo được.

### beta.40: ảnh xuất mịn hơn
- Khử răng cưa thêm 32 và 64 khung; từ 4 khung trở lên mỗi khung hướng nắng lệch nhẹ (tối đa ~0,6°), cộng lại viền bóng mềm dần ra xa chân vật như thật. Khung xem không đổi. Đo: 1 khung 221 đến 306 ms, 4 khung 714 đến 1066 ms (ảnh nhỏ, CPU).

### beta.41: path tracing khi xuất ảnh
- Bảng Ảnh có **Cách vẽ**: Thường hoặc **Path tracing**, **Số mẫu** 64 / 128 / 256 (mặc định) / 512 / 1024. Khung xem vẫn vẽ thường; ảnh xuất và việc ảnh trong Hàng chờ dùng path tracing.
- Vẽ từng phần tối đa 512 điểm ảnh, mỗi lượt ~0,06 giây rồi nhường: tiến độ và nút **Hủy** chạy được, SketchUp không treo (CI đo giao diện trễ 0 ms khi đang vẽ). Hủy giữa chừng trả máy ảnh, dấu đèn như cũ.
- Đo trên CI (CPU): dựng cảnh 0,2 đến 0,25 giây (7 mesh); lần đầu dịch shader 50 đến 66 giây (mỗi lần mở cửa sổ một lần); sau đó 1 mẫu ảnh 192 × 102 mất 0,1 đến 0,16 giây. Máy có card đồ họa nhanh hơn nhiều.
- Thư viện three-gpu-pathtracer 0.0.28 (bản WebGL cuối; từ 0.0.29 chỉ WebGPU) và three-mesh-bvh 0.9.18, MIT, gom vào `vendor/three.bundle.js` (thêm ~210 KB), giấy phép ở `vendor/PATHTRACER_LICENSE.txt`.

## 3. Kết quả test

| Bản | CI run | `test_render_ui.cjs` |
|---|---|---|
| beta.36 | 49246926463 đạt | đạt |
| beta.37 (code `7b9cf16`) | 49246986777 đạt; bản lên số `fc3af30` lỗi đo lag, sửa ở `6fcaf3b` | |
| beta.38 đến 40 (`19805a8`) | 49250993021 đạt | 326 |
| beta.41 (`d5703de`) | 49256797630 đạt | 331 |

Bản beta.41 trên CI: Ruby 16 bộ (formats 11 đến tree 71, gồm live_sync, render_env 64, render_materials 72, render_queue 21, render_favorites 13...) tất cả đạt; Node anim 101, render_output 20, render_env 68, render_materials 61, render_lights 33, render_scatter 27, mp4mux 10... tất cả đạt; giao diện Render 331 / 0 lỗi; sơ đồ 862, theme 48 đạt. Repo: `tests/test_vgd_conventions.rb` đạt, `tests/check_graphs.rb` không có đồ thị cũ.

## 4. File cài (thư mục vgd-render)

| Bản | RBZ | SHA-256 | Dung lượng |
|---|---|---|---|
| beta.36 | `VGD_Render_v0.20.0-beta.36_261214.rbz` | `1b6b3a9d3212aab0c86817ba9d2a26b4d38f8a4a6c0195488153fefe5e30760a` | 3.008.194 byte |
| beta.37 (không dùng) | `VGD_Render_v0.20.0-beta.37_261214.rbz` | `f73933d70376c7163b6fead58238f6525311006e422bb3f07d94fadc9aed2dcd` | 3.009.923 byte |
| **beta.41** | `VGD_Render_v0.20.0-beta.41_261214.rbz` | `c375160981066ac472d6f6b9deeadbea0aace96368ea253339a16287ec8cf3ce` | 3.078.104 byte |

Mỗi bản có `..._rbz.zip` (bọc RBZ vì app đổi đuôi .rbz thành .bin; giải nén ra .rbz) và mã nguồn `VGD_Render_src_0.20.0-beta.NN_261214.zip`.

## 5. Đã xác minh tới đâu

- **Tự động:** toàn bộ test Ruby, Node và test giao diện Chromium trên CI ở bảng trên (Chromium vẽ bằng CPU, không card đồ họa).
- **Thủ công:** chưa.
- **Chưa xác minh:** CHƯA thử bản nào trong SketchUp thật. Cần thử: bật Đồng bộ góc nhìn rồi quay view trong SketchUp (độ mượt thật tùy máy và card); bóng nắng ở model lớn và nhỏ; mặt bóng, kim loại ở mức Cao có thấy đồ đạc; phòng kín có sáng hắt; xuất ảnh 16 / 64 khung; xuất path tracing 256 mẫu ảnh Full HD (thời gian, Hủy giữa chừng, lần đầu chờ dịch shader).

## 6. Thấy nhưng chưa làm

- Phản chiếu và ánh sáng hắt lấy theo vị trí máy ảnh: mặt bóng hay vật ở xa máy ảnh hơi lệch. Video và 360° dùng ảnh chụp ở góc đầu.
- Path tracing không kèm hậu kỳ (AO, tỏa sáng, DOF, tối viền, chỉnh màu), không dùng đèn nền bán cầu; ảnh kênh vẫn vẽ thường; vùng rải rất dày làm dựng cảnh lâu.
- Lần đầu dịch shader path tracing: trên Windows mà trình duyệt SketchUp không dịch song song được thì khung có thể đứng vài giây ở chữ "đang dịch shader".
- Còn từ trước: chọn nhiều đối tượng, yêu thích theo máy (không theo model), mở .skp khác khi cửa sổ đang mở thì hàng chờ không tự nạp lại.
