# Bàn giao VGD Render 0.20.0-beta.26 (14/12/2026)

Nhánh `claude/project-thread-f05m7p` (repo vuongpentax/VGD_Plugins), gốc `c1186c2`, đầu nhánh `bb8a1cb`. Chưa gộp `main`, chưa phát hành, không sửa `shared/vgd-center/`.

## 1. Danh sách commit

| Commit | Nội dung |
|---|---|
| `0735da9` | Sửa icon Đặt đèn `ui/light.svg` theo quy tắc icon VGD; thêm `rd_light` vào `shared/VGD_ICON_SYSTEM_PREVIEW.html`, ghi chú mục 10 `shared/VGD_ICON_SYSTEM_RULES.md` |
| `8a58b56` | Bản 0.20.0-beta.26: sắp lại giao diện Render theo bố cục D5 (`render.js`, `dialog.css`), test giao diện, script chụp ảnh sáng / tối, README, CLAUDE.md, CI chạy thêm `tests/test_theme_locks.cjs`, đồ thị mã |
| `2ef65c1` | Test giao diện: bấm chỗ trống trên thanh trên để đóng bảng nổi |
| `bb8a1cb` | Xin Ruby danh sách góc nhìn một lần (`askViews`); test mở đúng thẻ xuất, bấm điểm trống trên khung; đồ thị mã |

## 2. Từng mục: đã làm, file, test

1. **Nút "Ghi vào vật liệu SketchUp": GIỮ NGUYÊN** (theo lời anh 14/12 10:18: "vẫn giữ nút đó để ghi áp vật liệu từ thư viện online"; trái với file hướng dẫn beta.26 của người chấm, file đó đề nghị bỏ). Nút `#rd-mat-writeback` nay nằm trong tab Thuộc tính của cột phải. Test cũ về nút Ghi vẫn chạy và đạt (bật / tắt theo điều kiện, gửi Ruby, lời báo).
2. **Icon**: `ui/light.svg` vẽ lại: nét nhấn `#B48963` (tia sáng) vẽ TRƯỚC nét chính `#292B2D`, cỡ tương đương 17,19 (rộng 16, cao 18,47), tâm (12; 11,91), chân đèn tách khỏi bóng đèn, khoảng hở ≥ 1,2. Thêm `rd_light` vào bảng xem icon chung và ghi chú mục 10 quy tắc. Bốn icon Render khác (live_sync, sync, render, view_sync) đo lại: đã đúng thứ tự nét và cỡ, không sửa. Kiểm tra: đo bằng cairosvg (khung bao, tâm, cỡ); `ruby tests/test_vgd_conventions.rb` đạt.
3. **Bố cục giống D5** (chỉ bố cục và phím tắt; không dùng logo, icon, chữ, màu của D5):
   - Thanh trên: Menu (Theo góc SketchUp, Thông số, ẩn / hiện cột trái, cột phải, nút trên khung), Nhập model, LiveSync, Thư viện, nút thêm đèn (điểm / rọi / mảng), Rải; bên phải Ảnh, Video.
   - Cột trái: Góc nhìn (Scene SketchUp, góc đã lưu) trên; Đèn, Vùng rải dưới.
   - Khung giữa: góc trái Chọn vật liệu / Chọn đối tượng; góc phải bảng nổi Camera (phép chiếu, FOV, phơi sáng, mặt cắt, độ sâu trường ảnh), Hiển thị (Thấp / Vừa / Cao, giữ nguyên), Điều hướng (Tự do / Đi bộ, Vừa khung, Góc SketchUp, tốc độ, Mặc định, phím). Bấm ra ngoài thì đóng, một bảng một lúc.
   - Cột phải: Môi trường, Hiệu ứng, Thuộc tính (tự mở khi chọn vật liệu, đèn, vùng rải).
   - Thư viện thành cột riêng: Vật liệu, HDRI, Mô hình.
   - Ảnh / Video mở bảng xuất dưới khung; Video có dải góc nhìn theo thứ tự (bấm để nhảy tới).
   - Phím: Shift + H nút trên khung, ~ cột phải, M thư viện, 1 / 2 / 3 thêm đèn (bỏ qua khi đang gõ).
   - File: `runtime/vgd_render/ui/render.js`, `ui/dialog.css`, `dev/test_render_ui.cjs`, `dev/shot_render_ui.cjs`, `README.md`, `CLAUDE.md` (mục "Bố cục Render"), `version.rb`.
   - Test: `dev/test_render_ui.cjs` sửa mọi chỗ tab cũ, thêm kiểm tra thanh trên, nút trên khung, bảng nổi, Menu, Shift + H, ~, M, phím 2, dải góc video; hàm `reveal` mở chỗ chứa trước khi bấm như người dùng.
4. **ffmpeg dự phòng cho video**: chưa làm (đề xuất, chờ anh quyết).

## 3. Kết quả test

- Máy em: Ruby `dev/test_*.rb` 18 bộ đều đạt (formats 11, light_tool 19, live_sync 28, mp4 18, phasing 35, reload 38, render_assets 32, render_env 62, render_export 37, render_library 31, render_lights 48, render_materials 72, render_output 22, render_scatter 25, render_views 31, scene 40, scene_send 4, tree 71). Node thuần 11 bộ đều đạt (anim 101, compat, mp4mux 10, render_env 65, render_lights 26, render_materials 61, render_output 15, render_scatter 27, render_views 14, scenes 14, shots 23). `tests/test_vgd_conventions.rb` TẤT CẢ ĐẠT. `tests/check_graphs.rb`: KHỚP VGD_Render.
- CI (run 49208633852, commit bb8a1cb, cả hai job đạt): Ruby như trên; giao diện sơ đồ `test_ui.cjs` 862 đạt; giao diện Render `test_render_ui.cjs` 239 đạt, 0 lỗi; `tests/test_theme_locks.cjs` 48 đạt; chụp 24 ảnh (12 màn hình × sáng / tối, độ nét gấp đôi).
- Hai lần CI trước lỗi do chính test (bấm phần tử rỗng, mở nhầm chế độ xuất, điểm bấm bị bảng thông số che, xin danh sách góc nhìn hai lần); đã sửa ở `2ef65c1`, `bb8a1cb`.

## 4. File cài

- `VGD_Render_v0.20.0-beta.26_261214.rbz`: 2.991.829 byte, SHA-256 `32796ee04148bbbdaaa2f9ac34a90f47edacb04e69957603c01b968ce71c50ec`.
- `VGD_Render_src_0.20.0-beta.26_261214.zip` (mã tại `bb8a1cb`: plugins/VGD_Render, workflow CI, quy tắc và bảng icon): 3.461.772 byte, SHA-256 `608201ce33b376be023cccf3e90362cf517eb4375d59ca8383d5a15c9a9d5cd5`.
- Ảnh giao diện: artifact `vgd-render-screenshots` của run 49208633852 (giữ 7 ngày) trên GitHub Actions; máy em không tải về được (máy chủ tải artifact bị chặn), anh mở trên GitHub.

## 5. Xác minh

- Tự động: toàn bộ test ở mục 3; giao diện chạy trong Chromium giả lập trên CI (WebGL phần mềm).
- Thủ công: không có.
- Chưa xác minh: chạy trong SketchUp thật (hộp thoại SketchUp, phím Shift + H, ~, M, 1 / 2 / 3 trong hộp thoại thật, cỡ cửa sổ nhỏ). Ảnh chụp chỉ là trình duyệt giả lập.

## 6. Thấy mà chưa làm

- So với D5 còn thiếu: đèn dải (chỉ có điểm / rọi / mảng), hàng chờ render, mục yêu thích trong thư viện, "Chọn đối tượng" mới chọn được đèn (chưa chọn hình SketchUp khác), ffmpeg dự phòng cho video.
- Cửa sổ hẹp (1200 px) mà mở cả cột trái, thư viện và cột phải thì khung render còn khoảng 400 px và bảng thông số che giữa khung; có thể ẩn bảng thông số hoặc đóng thư viện. Chưa sửa.
- Phím ~ theo mã phím Backquote; bàn phím khác kiểu Mỹ có thể nằm chỗ khác, chưa thử.
