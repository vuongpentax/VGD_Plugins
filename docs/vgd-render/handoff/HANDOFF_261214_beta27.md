# Bàn giao VGD Render 0.20.0-beta.27 (14/12/2026)

Sửa hai lỗi người chấm nêu ở beta.26 (8,5/10). Nhánh `claude/project-thread-f05m7p` (repo vuongpentax/VGD_Plugins), gốc `bb8a1cb` (beta.26), đầu nhánh `518c13c`. Chưa gộp `main`, chưa phát hành, không sửa `shared/vgd-center/`, không force-push.

## 1. Danh sách commit

| Commit | Nội dung |
|---|---|
| `b1532bc` | Test tái hiện hai lỗi trong `dev/test_render_ui.cjs` (đẩy riêng; CI báo đúng 4 lỗi: 23 ô số trống, khung render 375 px) |
| `d0e1996` | Sửa ô số trống: `build()` gọi `renderEnv()` để hiện giá trị mặc định ngay |
| `7d2fe9d` | Thư viện nổi trên khung render như D5, không chiếm chỗ; nút chọn và bảng thông số dời sang phải thư viện khi mở; CLAUDE.md |
| `518c13c` | Số phiên bản 0.20.0-beta.27 (`version.rb`), README (đầu file, trạng thái, lịch sử) |

## 2. Từng mục: đã làm, file, test

1. **Ô số trống ở tab Môi trường** (cũng ở tab Hiệu ứng và bảng Camera).
   - Nguyên nhân: ô số chỉ được điền khi Ruby gửi thiết lập môi trường (`onEnv` → `renderEnv`). Lúc mở cửa sổ, trước khi Ruby trả lời (hoặc khi Ruby không trả lời, như trong ảnh chụp giả lập), 23 ô số để trống, thanh kéo nằm giữa.
   - Sửa: `runtime/vgd_render/ui/render.js`, cuối `build()` gọi `renderEnv()`; ô số hiện giá trị mặc định (giống thiết lập sẽ dùng), Ruby trả lời thì cập nhật như cũ.
   - Test: "chưa có thiết lập môi trường từ Ruby: ô số vẫn hiện giá trị mặc định" (kiểm mọi ô số `data-env` ở ba nơi không trống, không NaN; Độ sáng nắng = 1, Giờ có giá trị). Trước khi sửa: lỗi (23 ô trống). Sau khi sửa: đạt.
2. **Khung render bị bóp ở cửa sổ 1200 px.**
   - Nguyên nhân: beta.26 đặt thư viện (310 px) thành cột chiếm chỗ cạnh cột trái (220 px) và cột phải (260 px), nên khung render còn 375 px.
   - Sửa: thư viện `#rd-lib` chuyển vào trong khung `#rd-view`, nổi ở cạnh trái (như cửa sổ thư viện của D5), có nền và bóng đổ, rộng tối đa bằng khung trừ 40 px. Khi thư viện mở, `#rd-view` có lớp `rd-lib-on`: nút Chọn vật liệu / Chọn đối tượng và bảng thông số dời sang phải thư viện, không bị che. Các phần khác của bố cục D5 giữ nguyên; nút Ghi vào vật liệu SketchUp giữ nguyên.
   - File: `render.js` (vị trí khối thư viện trong `build()`, `setLib`), `ui/dialog.css` (`.rd-lib`, `.rd-lib-on`), `CLAUDE.md` (mục Bố cục Render), `dev/test_render_ui.cjs`.
   - Test (cửa sổ 1200 × 780, mở cột trái, thư viện, cột phải, bảng xuất Ảnh): khung render ≥ 600 px (CI đo 686 px; beta.26 là 375 px); thư viện nằm trong khung, không che nút Chọn vật liệu và bảng thông số; đóng hay mở thư viện thì khung rộng như nhau.
3. **Không làm** (theo yêu cầu): ffmpeg dự phòng video, đổi lại bố cục D5, thêm tính năng.

## 3. Kết quả test

- Máy em: Ruby `dev/test_*.rb` 18 bộ đạt hết (formats 11, light_tool 19, live_sync 28, mp4 18, phasing 35, reload 38, render_assets 32, render_env 62, render_export 37, render_library 31, render_lights 48, render_materials 72, render_output 22, render_scatter 25, render_views 31, scene 40, scene_send 4, tree 71). Node thuần 11 bộ đạt hết (anim 101, compat, mp4mux 10, render_env 65, render_lights 26, render_materials 61, render_output 15, render_scatter 27, render_views 14, scenes 14, shots 23). `tests/test_vgd_conventions.rb` TẤT CẢ ĐẠT. `tests/check_graphs.rb`: VGD_Render chỉ nhắc (sửa nội dung, không thêm, xóa, đổi tên hàm hay file), không cần chạy lại graphify.
- CI run 49215723243 (commit 518c13c, cả hai job đạt): giao diện Render `test_render_ui.cjs` 243 đạt, 0 lỗi; giao diện sơ đồ `test_ui.cjs` 862 đạt; `tests/test_theme_locks.cjs` 48 đạt; Ruby và quy ước repo đạt.
- CI run 49214740994 (commit b1532bc, chỉ có test, chưa sửa): giao diện Render 239 đạt, 4 lỗi, đúng hai lỗi cần sửa.

## 4. File cài

- `VGD_Render_v0.20.0-beta.27_261214.rbz`: 2.991.997 byte, SHA-256 `384162581c62f228a48d4ef690693eedeac404e7bddd780355e5ea2d9facba64`.
- `VGD_Render_src_0.20.0-beta.27_261214.zip` (mã tại `518c13c`: plugins/VGD_Render, workflow CI, quy tắc và bảng icon): 3.463.164 byte, SHA-256 `708d54bf2817f3c0a66f964a684874b6c7beaf1d01d8a1654c36d201ed81dc96`.
- Ảnh giao diện sáng / tối: artifact `vgd-render-screenshots` (11,1 MB, giữ 7 ngày) của run 49215723243 trên GitHub Actions; máy em không tải về được (máy chủ tải artifact bị chặn), anh mở trên GitHub.

## 5. Xác minh

- Tự động: toàn bộ test ở mục 3; giao diện chạy trong Chromium giả lập trên CI (WebGL phần mềm).
- Thủ công: không có.
- Chưa xác minh: CHƯA THỬ TRONG SKETCHUP THẬT (hộp thoại SketchUp, thư viện nổi trên khung, ô số khi mở cửa sổ, cửa sổ hẹp thật).

## 6. Thấy mà chưa làm

- Thư viện nổi che phần trái của khung render khi mở (như D5); muốn thấy cả khung thì đóng thư viện (phím M).
- Cửa sổ rất hẹp (dưới khoảng 1000 px) mở đủ cột trái và cột phải thì khung còn khoảng 500 px; chưa tự thu gọn cột.
- Huy hiệu tốc độ ở giữa phía trên khung có thể nằm dưới thư viện khi khung hẹp.
- Vẫn chưa có so với D5: đèn dải, hàng chờ render, yêu thích trong thư viện, chọn đối tượng SketchUp ngoài đèn, ffmpeg dự phòng video.
