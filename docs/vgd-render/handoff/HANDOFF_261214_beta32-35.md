# Bàn giao VGD Render 0.20.0-beta.32 đến beta.35 (14/12/2026)

Nhánh `claude/vgd-render-dev` (tạo từ `main` 6339de7). Chưa gộp vào `main`, chưa phát hành, chưa có trong VGD Center.
Đầu nhánh khi bàn giao: `606c5d0`. Bốn việc còn thiếu so với D5, mỗi việc một bản beta, test tái hiện trước rồi mới sửa:

| Bản | Việc | Commit đóng gói |
|---|---|---|
| beta.32 | Dấu đèn, viền chọn không lọt vào ảnh, 360°, video xuất ra (cả hàng chờ) | `d39e7a2` |
| beta.33 | Hàng chờ render lưu trong model, đóng mở lại cửa sổ vẫn còn | `fe09d13` |
| beta.34 | Chọn hai chiều: chọn trong SketchUp thì khung render chọn theo | `d80a21a` |
| beta.35 | Mục yêu thích trong thư viện như D5 | `606c5d0` |

## 1. Các commit (cũ đến mới)

- `7de8c55` test tái hiện: dấu đèn lọt vào ảnh và ảnh 360° xuất ra (CI chạy lần đầu báo lỗi đúng như dự kiến: lúc vẽ ảnh còn 4 dấu đèn hiện)
- `230ef36` ẩn dấu đèn và viền chọn khi xuất ảnh, ảnh 360°, video
- `0111e1b` 0.20.0-beta.32: số phiên bản và README
- `d39e7a2` cập nhật đồ thị mã (beta.32)
- `c57d67a` test hàng chờ giữ lại khi đóng cửa sổ (lưu model, việc dở thành chờ)
- `8278156` hàng chờ render lưu trong model, mở lại cửa sổ vẫn còn
- `0b22195` 0.20.0-beta.33: số phiên bản và README
- `fe09d13` cập nhật đồ thị mã (beta.33)
- `47e707a` test chọn hai chiều
- `4633bbe` chọn nhóm, component, đèn trong SketchUp thì khung render chọn theo
- `efe8c03` 0.20.0-beta.34: số phiên bản và README
- `d80a21a` cập nhật đồ thị mã (beta.34)
- `ac1cbe9` test mục yêu thích trong thư viện
- `d87ed96` mục yêu thích trong thư viện như D5
- `5e5fcf0` 0.20.0-beta.35: số phiên bản và README
- `0ab4bd8` cập nhật đồ thị mã (beta.35)
- `606c5d0` sửa test cũ của thư viện vật liệu: bấm đúng nút Gán (mỗi mục nay có thêm nút sao, CI lần đầu báo bấm trúng 2 nút)
Không force-push, không merge, không tạo PR, không sửa `shared/vgd-center/`. Giữ bố cục D5 và nút Ghi vào vật liệu SketchUp.

## 2. Từng việc

### beta.32: thứ phụ trợ không lọt vào file xuất
- Test tái hiện trước: đếm dấu đèn, viền chọn đang hiện ngay lúc vẽ ảnh, ảnh 360°; bản cũ báo lỗi (dấu đèn hiện khi đang ở Chọn đối tượng).
- Sửa: lúc xuất (`out.rendering`) dấu đèn và viền chọn luôn ẩn; mọi đường xuất đi qua `openSession` (ảnh, ảnh kênh, video, cả việc trong hàng chờ) và `renderPanorama` (360°) đều ẩn lúc bắt đầu, hiện lại khi xong.
- File: `ui/render.js` (`markersShown`, `showHelpers`, `openSession`, `renderPanorama`, `out.helpers` cho test), README, CLAUDE.md.
- Test: `dev/test_render_ui.cjs` (ảnh và 360° xuất lúc đang Chọn đối tượng có đèn: 0 thứ phụ trợ; xong thì dấu đèn hiện lại).

### beta.33: hàng chờ giữ lại khi đóng cửa sổ
- Hàng chờ lưu trong model (thuộc tính `VGD_Render` / `queue`, JSON), thao tác trong suốt (không thêm bước Ctrl+Z). Đóng mở lại cửa sổ, hay lưu .skp rồi mở lại, vẫn còn. Việc đang xuất dở lúc đóng thì thành **Chờ**, ghi "Chưa xong: cửa sổ đóng khi đang xuất."; việc đã xong, lỗi, đã hủy giữ nguyên.
- Kiểm dữ liệu khi đọc: loại việc, đường dẫn tuyệt đối đúng đuôi, cỡ 1..16384, góc nhìn hợp lệ, video cần ít nhất 2 góc; tối đa 50 việc, 1 MB. Đang chạy hàng chờ thì để dành, ghi một lần khi xong lượt hoặc khi đóng cửa sổ (chỉ ghi nếu model đó còn đang mở).
- File: mới `core/render_queue.rb`; `ui/dialog.rb` (`render_queue`, `render_queue_save`, `flush_render_queue`), `ui/dialog.js`, `ui/render.js` (`onQueue`, `saveQueue`, `queueSnapshot`), `code_files.rb`, `reload.rb`, `dev/package.py`, workflow CI, README, CLAUDE.md.
- Test: mới `dev/test_render_queue.rb` (21), `dev/test_render_ui.cjs` (xin hàng chờ một lần, ghép việc đã lưu, gửi lưu khi chạy / xong / xóa).

### beta.34: chọn hai chiều
- Chọn một nhóm hoặc component trong SketchUp thì khung render tự bật Chọn đối tượng, hiện viền và tab Thuộc tính; chọn đèn thì chọn đèn đó; bỏ chọn thì khung render bỏ chọn. Đang sửa trong nhóm thì lấy nhóm ngoài cùng đang mở.
- Gọn, không làm chậm: chỉ theo dõi khi khung Render đang mở (`SelectionObserver`), gom các lần báo 0,15 giây, chỉ gửi một mã đối tượng khi lựa chọn đổi; cùng đối tượng (do nút Chọn trong SketchUp) thì không làm lại.
- File: `core/live_sync.rb` (`SelectionWatcher`), `core/render_objects.rb` (`selected_pid`), `ui/dialog.rb` (`watch_selection`, `selection_changed`, `push_selection`), `ui/dialog.js`, `ui/render.js` (`onSelection`), README, CLAUDE.md.
- Test: `dev/test_render_objects.rb` (24), `dev/test_render_ui.cjs`; giả lập SketchUp thêm `Selection` có observer.

### beta.35: yêu thích trong thư viện
- Mỗi vật liệu, HDRI, mô hình trong thư viện có nút ☆ (bấm thành ★). Nút **★ Yêu thích** cạnh ô tìm của từng danh mục chỉ hiện mục đã đánh sao (vật liệu gồm cả Poly Haven và ambientCG); bấm Gán / Dùng / Đặt ngay từ đó, không cần tìm lại.
- Lưu trên máy, không theo model: `favorites.json` cạnh các thư mục tải về (`%APPDATA%\VGD\RenderLibrary`), dùng chung mọi model, tối đa 500 mục, ghi qua file tạm. File hỏng coi như rỗng; ghi lỗi thì báo trên khung render. Địa chỉ tải ambientCG lưu sẵn nhưng vẫn kiểm lại lúc tải.
- File: mới `core/render_favorites.rb`; `core/render_library.rb` (tách `root`), `ui/dialog.rb` (`render_favorites`, `render_favorites_save`), `ui/dialog.js`, `ui/render.js` (`favs`, `favButton`, `toggleFav`, `setFavOnly`, `onFavorites`), `ui/dialog.css` (chỉ dùng biến `--vgd-*`), `code_files.rb`, `reload.rb`, `dev/package.py`, workflow CI, README, CLAUDE.md.
- Test: mới `dev/test_render_favorites.rb` (13), `dev/test_render_ui.cjs` (sao tắt khi chưa nhận danh sách, đánh / bỏ sao gửi cả danh sách, lọc ba danh mục, Gán từ Yêu thích đúng nguồn ambientCG, báo lỗi, không xin lại khi mở lại thư viện).

## 3. Kết quả test

| Bộ test | beta.32 | beta.33 | beta.34 | beta.35 |
|---|---|---|---|---|
| CI run | 49231763164 đạt | 49232718509 đạt | 49233116227 đạt | 49235239904 đạt |
| `test_render_ui.cjs` (CI) | 277 | 283 | 288 | 299 |
| `test_ui.cjs` sơ đồ (CI) | 862 | 862 | 862 | 862 |
| `test_theme_locks.cjs` (CI) | 48 | 48 | 48 | 48 |

Bản beta.35, chạy trên máy làm việc (job Ruby của CI cũng đạt):
- Ruby: formats 11, light_tool 20, live_sync 28, mp4 22, phasing 35, reload 38, render_assets 32, render_env 62, render_export 39, render_favorites 13, render_library 31, render_lights 53, render_materials 72, render_objects 24, render_output 31, render_queue 21, render_scatter 25, render_views 31, scene 40, scene_send 4, tree 71: tất cả đạt.
- Node (không cần trình duyệt): anim 101, compat OK, mp4mux 10, render_env 65, render_lights 33, render_materials 61, render_output 16, render_scatter 27, render_views 14, scenes 14, shots 23: tất cả đạt.
- Repo: `tests/test_vgd_conventions.rb` TẤT CẢ ĐẠT, `tests/check_graphs.rb` không có đồ thị cũ.

## 4. File cài (thư mục vgd-render)

| Bản | RBZ | SHA-256 | Dung lượng |
|---|---|---|---|
| beta.32 | `VGD_Render_v0.20.0-beta.32_261214.rbz` | `b5c883dc358d1a69b9f1981665b4218c4cd15f52420e27056c5843440a951069` | 3.000.860 byte |
| beta.33 | `VGD_Render_v0.20.0-beta.33_261214.rbz` | `20119c5aebfa82b437e56dc308108e68aba899ba7dd0cb2cf815f1424f81d7f4` | 3.003.596 byte |
| beta.34 | `VGD_Render_v0.20.0-beta.34_261214.rbz` | `95ffa54a78015d881432911b0b0db1c9e0b32b425a99351c400979410a3e4e0b` | 3.004.567 byte |
| beta.35 | `VGD_Render_v0.20.0-beta.35_261214.rbz` | `b912ce4bf25b77b66693004d810a81ed0f448fae33ac0298eb9abf5e70a14623` | 3.007.403 byte |

Mỗi bản có thêm `..._rbz.zip` (bọc RBZ vì app đổi đuôi .rbz thành .bin khi tải; giải nén ra file .rbz) và mã nguồn `VGD_Render_src_0.20.0-beta.NN_261214.zip`. Chỉ cần cài beta.35 (có đủ cả 4 việc).

## 5. Đã xác minh tới đâu

- **Tự động:** toàn bộ test Ruby, Node và test giao diện Chromium trên CI ở bảng trên.
- **Thủ công:** chưa.
- **Chưa xác minh:** CHƯA thử bản nào trong SketchUp thật. Cần thử: xuất ảnh / 360° / video lúc đang Chọn đối tượng có đèn (xem file không có dấu đèn); thêm việc vào hàng chờ, đóng cửa sổ, lưu .skp, mở lại; chọn nhóm / component / đèn trong SketchUp (cả kéo chọn nhiều, đang sửa trong nhóm) xem khung render có theo và có giật không; đánh sao, đóng SketchUp, mở lại còn sao. Danh sách thư viện vẫn chưa thử với máy chủ Poly Haven / ambientCG thật.

## 6. Thấy nhưng chưa làm

- Đang mở cửa sổ mà mở file .skp khác thì bảng hàng chờ không tự nạp hàng chờ của file mới (đóng mở lại cửa sổ thì có).
- Chọn nhiều thứ trong SketchUp thì khung render không đổi (chưa có chọn nhiều bên khung render). Mặt rời không thuộc nhóm vẫn không chọn được.
- Yêu thích theo máy, không đi theo model; máy khác không thấy. Chưa có sắp xếp, nhóm (thư mục) yêu thích như D5.
- README mục Kiểm thử chưa liệt kê `test_render_objects.rb`, `test_render_queue.rb` (có trong CI và CLAUDE.md).
