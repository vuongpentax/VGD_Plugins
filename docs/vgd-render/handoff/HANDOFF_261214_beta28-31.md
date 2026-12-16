# Bàn giao VGD Render 0.20.0-beta.28 đến beta.31 (14/12/2026)

Nhánh `claude/vgd-render-dev` (tạo từ `main` 6339de7). Chưa gộp vào `main`, chưa phát hành, chưa có trong VGD Center.
Đầu nhánh khi bàn giao: `b7288cb`. Bốn việc anh giao, mỗi việc một bản beta:

| Bản | Việc | Commit đóng gói |
|---|---|---|
| beta.28 | Video Render dùng chung ffmpeg của Sơ đồ khi không mã hóa H.264 được | `66875a4` |
| beta.29 | Đèn dải (phím 4, đặt trong khung và bằng công cụ Đặt đèn) | `194ac55` |
| beta.30 | Hàng chờ render | `8f62a49` |
| beta.31 | Chọn đối tượng SketchUp trong khung render | `b7288cb` |

## 1. Các commit (cũ đến mới)

- `75bdc2a` test tái hiện: video Render chưa dùng được ffmpeg đi kèm khi không có H.264
- `7c4a2b9` video Render dùng chung ffmpeg của Sơ đồ khi trình duyệt không mã hóa được H.264
- `66875a4` 0.20.0-beta.28: số phiên bản và README
- `11d1e27` cập nhật đồ thị mã nguồn (beta.28)
- `2271ab2` test cho đèn dải (chưa có)
- `04b6d1c` thêm đèn dải (phím 4, đặt trong khung và bằng công cụ Đặt đèn)
- `194ac55` 0.20.0-beta.29: số phiên bản và README
- `52aae3b` test cho hàng chờ render (chưa có)
- `8df4959` hàng chờ render (nút bên phải thanh trên, thêm ảnh / 360° / video, chạy lần lượt)
- `1848065` 0.20.0-beta.30: số phiên bản và README
- `8f62a49` cập nhật đồ thị mã nguồn (beta.29, beta.30)
- `c1799a9` test chọn đối tượng SketchUp trong khung render (beta.31)
- `a05df2d` chọn đối tượng SketchUp trong khung render, hiện thông tin ở Thuộc tính, chọn trong SketchUp
- `768ae56` 0.20.0-beta.31: phiên bản, README và CLAUDE.md
- `8364355` cập nhật đồ thị mã nguồn (beta.31)
- `b7288cb` sửa test giao diện: nhận InstancedMesh qua `isInstancedMesh` (three.js vẫn ghi type là Mesh)

Không force-push, không merge, không tạo PR, không sửa `shared/vgd-center/`.

## 2. Từng việc

### beta.28: video Render dùng chung ffmpeg của Sơ đồ
- Máy không mã hóa H.264 trong cửa sổ (SketchUp 2022, 2023, hoặc cỡ / số khung bị từ chối) thì khung Render vẽ từng khung, gửi PNG sang Ruby và ghép MP4 bằng chính ffmpeg đi kèm của video Sơ đồ (`mp4_export.rb`, `mp4_begin` có `owner: 'render'`). Không thêm file ffmpeg nào, bộ cài không lớn thêm.
- File: `ui/render.js` (`renderVideoFfmpeg`, `videoFrame`), `ui/dialog.js` (`ffmpegOk`, hook `mp4Begin/mp4Frame/mp4Encode`, chuyển `onRenderMp4*`), `ui/dialog.rb`, `core/render_output.rb` (`Job#place`), `core/mp4_export.rb`.
- Test: `dev/test_mp4.rb`, `dev/test_render_output.rb`, `dev/test_render_ui.cjs` (ffmpeg giả: đủ khung, thứ tự, lỗi thiếu ffmpeg).

### beta.29: đèn dải
- Loại đèn thứ tư `strip` (phím 4, nút thứ tư trên thanh), vẽ bằng RectAreaLight bề ngang 2 cm, chỉnh chiều dài ở Thuộc tính; đặt bằng bấm lên mặt trong khung hoặc công cụ Đặt đèn trong SketchUp (dấu `VGD Đèn dải`).
- File: `core/render_lights.rb`, `anim/render_lights.js`, `ui/light_tool.rb`, `ui/render.js`, README.
- Test: `dev/test_render_lights.rb` (53), `dev/test_render_lights.cjs` (33), `dev/test_light_tool.rb` (20), `dev/test_render_ui.cjs`.

### beta.30: hàng chờ render
- Nút **Hàng chờ** bên phải thanh trên như D5, bảng nổi bên phải khung. Bảng Ảnh / 360° / Video có **Thêm vào hàng chờ...**: hỏi nơi lưu ngay, giữ góc nhìn, cỡ, thiết lập lúc thêm. **Chạy hàng chờ** xuất lần lượt không hỏi lại; việc lỗi ghi lỗi rồi chạy tiếp; **Dừng** / Hủy dừng cả hàng chờ (việc sau vẫn chờ); xong trả góc nhìn và báo tóm tắt.
- File: `ui/dialog.rb` (`render_out_pick`, `render_out_begin` nhận `path`, `queued_path_problem`), `anim/render_output.js` (`queueLabel`, `queueNext`, `queueSummary`), `ui/dialog.js`, `ui/render.js`, `ui/dialog.css`, CLAUDE.md, README.
- Test: `dev/test_render_output.rb` (31), `dev/test_render_output.cjs` (16), `dev/test_render_ui.cjs` (thêm, chạy lần lượt đúng góc, lỗi một việc, Dừng giữa chừng).

### beta.31: chọn đối tượng SketchUp
- Công cụ **Chọn đối tượng** (góc trái trên khung) nay chọn được nhóm / component ngoài cùng (như SketchUp khi không sửa bên trong nhóm): viền cam, tab Thuộc tính hiện tên, loại, định nghĩa, tag, vật liệu, kích thước mm, số bản. Dấu đèn vẫn được ưu tiên; bấm chỗ trống bỏ chọn.
- Nút **Chọn trong SketchUp** chọn đúng đối tượng đó trong SketchUp. Đang sửa bên trong nhóm thì không đổi phần chọn, báo bấm Esc; đối tượng đã xóa thì báo không còn.
- Viền không lẫn vào ảnh, 360°, video xuất ra; ở Chọn vật liệu thì ẩn viền.
- File: mới `core/render_objects.rb`; `core/model_export.rb` (node ngoài cùng ghi `extras.pid`), `ui/dialog.rb` (`render_object_info`, `render_object_select`), `ui/dialog.js`, `ui/render.js` (`pickModelAt`, `objectPid`, `selectObject`, `objectBox`, `markObject`, `renderObject`), `ui/dialog.css`, `code_files.rb`, `reload.rb`, `dev/package.py`, CLAUDE.md, README.
- Test: mới `dev/test_render_objects.rb` (9), `dev/test_render_export.rb` (39, thêm 2 kiểm pid), `dev/test_render_ui.cjs` (bấm ghế trong InstancedMesh, viền, thông tin, chọn trong SketchUp, lỗi, bỏ chọn).
- CI lần đầu báo lỗi ở chính test mới (dò `type === 'InstancedMesh'`, nhưng three.js vẫn ghi `Mesh`); sửa test ở `b7288cb`, CI lần hai đạt.

## 3. Kết quả test

| Bộ test | beta.28 | beta.29 | beta.30 | beta.31 |
|---|---|---|---|---|
| CI run | 49224234298 đạt | 49224814389 đạt | 49225918576 đạt | 49228141390 đạt |
| `test_render_ui.cjs` (CI) | 248 | 253 | 263 | 274 |
| `test_ui.cjs` sơ đồ (CI) | 862 | 862 | 862 | 862 |
| `test_theme_locks.cjs` (CI) | 48 | 48 | 48 | 48 |

Bản beta.31, chạy trên máy làm việc (và job Ruby của CI cũng đạt):
- Ruby: formats 11, light_tool 20, live_sync 28, mp4 22, phasing 35, reload 38, render_assets 32, render_env 62, render_export 39, render_library 31, render_lights 53, render_materials 72, render_objects 9, render_output 31, render_scatter 25, render_views 31, scene 40, scene_send 4, tree 71: tất cả đạt.
- Node (không cần trình duyệt): anim 101, compat OK, mp4mux 10, render_env 65, render_lights 33, render_materials 61, render_output 16, render_scatter 27, render_views 14, scenes 14, shots 23: tất cả đạt.
- Repo: `tests/test_vgd_conventions.rb` TẤT CẢ ĐẠT, `tests/check_graphs.rb` không có đồ thị cũ.

## 4. File cài (thư mục vgd-render)

| Bản | RBZ | SHA-256 | Dung lượng |
|---|---|---|---|
| beta.28 | `VGD_Render_v0.20.0-beta.28_261214.rbz` | `557cdee84bb86bfde3960625c34e23025c43ba12bcb22fbc30a1c04d3f3b9f57` | 2.993.676 byte |
| beta.29 | `VGD_Render_v0.20.0-beta.29_261214.rbz` | `cefe7acd81832a86cef59b1f271c8b688a6b766a67181293f4509b51a59a0322` | 2.994.137 byte |
| beta.30 | `VGD_Render_v0.20.0-beta.30_261214.rbz` | `b04ccf82ba6b3a9c0bcf2e89684c5a3b96bced6502ed178fb5f1f4339195abe4` | 2.997.408 byte |
| beta.31 | `VGD_Render_v0.20.0-beta.31_261214.rbz` | `6e8d22625c163daae9c48cb08452902005bbf2a4d90e73d22da5e15f21445040` | 3.000.573 byte |

Mỗi bản có thêm `..._rbz.zip` (bọc RBZ vì app đổi đuôi .rbz thành .bin khi tải; giải nén ra file .rbz) và mã nguồn `VGD_Render_src_0.20.0-beta.NN_261214.zip`. Chỉ cần cài beta.31 (có đủ cả 4 việc).

## 5. Đã xác minh tới đâu

- **Tự động:** toàn bộ test Ruby, Node và test giao diện Chromium trên CI ở bảng trên.
- **Thủ công:** chưa.
- **Chưa xác minh:** CHƯA thử bản nào trong SketchUp thật. Cần thử: video MP4 bằng ffmpeg trên SketchUp 2022 / 2023; đèn dải và công cụ Đặt đèn; hàng chờ xuất nhiều việc thật (ảnh lớn, video) trên máy thật; chọn đối tượng và nút Chọn trong SketchUp (phần chọn thật, khi đang sửa trong nhóm, sau khi xóa đối tượng).

## 6. Thấy nhưng chưa làm

- Hàng chờ chỉ giữ trong lúc mở cửa sổ, đóng cửa sổ thì mất (chưa lưu vào model).
- Chọn chỉ một chiều (khung render → SketchUp): chọn bên SketchUp chưa tự hiện viền bên khung render. Chưa chọn được nhiều đối tượng một lúc, chưa sửa vị trí / vật liệu đối tượng từ Thuộc tính.
- Mặt nằm thẳng trong model (không thuộc nhóm) không chọn được ở chế độ Chọn đối tượng.
- Dấu đèn (khi đang ở Chọn đối tượng) có thể lọt vào ảnh xuất ra, vì dấu đèn không ẩn khi xuất (viền chọn mới thì đã ẩn). Chưa kiểm, chưa sửa vì ngoài phạm vi.
- Còn so với D5: mục yêu thích trong thư viện.
