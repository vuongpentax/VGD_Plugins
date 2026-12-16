# VGD Render: lịch sử bàn giao từng bản (beta.6 đến beta.57)

Gộp từ 19 file bàn giao của nhánh duet (nội dung giữ nguyên, mỗi bản một mục `## HANDOFF_...`). Tính năng hiện có xem `TINH_NANG.md`.


---

## HANDOFF_261213.md

### HANDOFF VGD Render, 13/12/2026 (đêm)

## Kết quả

1. Giai đoạn 3 (ánh sáng, môi trường) và giai đoạn 4 (hậu kỳ) đã làm xong theo kế hoạch, bản cuối **VGD Render 0.20.0-beta.19**.
2. File cài: `VGD_Render_v0.20.0-beta.19_261213.rbz` (2.954.290 byte, SHA-256 `46f024e76c81ed92358f1e7338ab2d2a758e5a20fce0ec7c99944227ad0828a9`).
3. Mã nguồn: `VGD_Render_src_0.20.0-beta.19_261213.zip` (3.355.340 byte, SHA-256 `58801d747ddd73fd09f7c8b40a48c97b37f210204df8341bc4df7ceb9020374f`).
4. Đã đẩy lên nhánh `claude/project-thread-f05m7p` (commit `d9b0bb2`), chưa gộp vào main, chưa phát hành.
5. Test tự động đạt hết, kể cả test giao diện Chromium trên CI (sơ đồ lắp ráp 862, Render 154). **Chưa thử trong SketchUp thật, chưa đo tốc độ trên card đồ họa thật.**

## Từng bản (giai đoạn 3 và 4)

1. **beta.12**: tab Môi trường, mặt trời Theo SketchUp (cửa sổ Shadows) hoặc Tự chỉnh tháng, ngày, giờ, độ sáng; tính theo vị trí địa lý của model. Sửa lỗi cấu kiện vẽ chung không đổ / nhận bóng.
2. **beta.13**: bầu trời Phòng chụp, Trời quang, Chiều tà, U ám, ảnh HDRI (file .hdr hoặc thư viện Poly Haven CC0), xoay, độ sáng, làm nền; sương mù theo tầm nhìn.
3. **beta.14**: tab Đèn: đèn điểm, đèn rọi, đèn mảng; bấm lên mặt trong khung render để đặt; công suất (lm), nhiệt độ màu (K), góc chiếu, độ mềm, cỡ mảng. Đèn là component trong model (Ctrl+Z được).
4. **beta.15**: công cụ Đặt đèn ngay trong SketchUp (nút toolbar VGD RND, menu, nút Đặt trong SketchUp ở tab Đèn); gõ 1 / 2 / 3 + Enter đổi loại.
5. **beta.16**: tab Hậu kỳ: AO (che khuất môi trường) và tỏa sáng (bloom).
6. **beta.17**: phản chiếu màn hình (SSR) trên mặt bóng, khử răng cưa Cao (SMAA). AO đổi thành mặc định tắt vì làm chậm rõ.
7. **beta.18**: độ sâu trường ảnh (DOF, nút Lấy nét giữa khung), tối viền.
8. **beta.19**: chỉnh màu: tương phản, bão hòa, nhiệt độ màu, độ nét; nút Về mặc định.

Mọi hiệu ứng hậu kỳ mặc định tắt, lưu vào model cùng thiết lập Môi trường, mức chất lượng Thấp không chạy hậu kỳ.

## Đã kiểm (beta.19)

- Ruby: formats 11, light_tool 19, live_sync 28, mp4 18, phasing 35, reload 38, render_env 62, render_export 37, render_library 31, render_lights 48, render_materials 72, render_views 31, scene 40, scene_send 4, tree 71.
- Node: anim 101, scenes 14, render_views 14, render_materials 61, render_env 65, render_lights 26, shots 23, mp4mux 10, compat (Chromium 88) đạt.
- CI GitHub: Ruby và quy ước repo đạt; giao diện sơ đồ lắp ráp 862 đạt; giao diện Render 154 đạt, 0 lỗi.
- Lỗi CI giữa chừng đã sửa: beta.16 (2 test chậm vì AO bật sẵn), beta.17 (test ảnh HDRI chờ cứng 0,5 giây), beta.19 lần đẩy đầu (lượt hậu kỳ không ghi tắt khi tắt hết).

## Chưa kiểm (cần anh thử trong SketchUp)

1. Mặt trời: hướng Bắc (NorthAngle) giả định lệch theo chiều kim đồng hồ, chưa so với bóng của SketchUp.
2. Đèn: độ sáng thực tế theo lm và màu đèn chỉ kiểm bằng số; công cụ Đặt đèn chỉ chạy với SketchUp giả lập (con trỏ, vạch cam xem trước, ô Measurements chưa thử). Component co giãn không đều có thể lệch hướng chiếu.
3. Hậu kỳ: độ đẹp và tốc độ chỉ thử trong Chromium không card đồ họa. SSR chỉ phản chiếu vật đang thấy trên màn hình (giới hạn của cách làm). DOF là cách nhòe nhanh, mép vật có thể bị viền.
4. Thư viện HDRI và vật liệu CC0: chưa gọi thử máy chủ thật (máy làm bị chặn mạng).
5. Toàn bộ tab Vật liệu của giai đoạn 2 (xem phần giai đoạn 2 bên dưới).

## Việc tiếp theo

1. Anh thử beta.19, báo lỗi để em sửa.
2. Đóng GĐ0: đo tốc độ trên 3 model thật (có và không có hậu kỳ).
3. GĐ5 trở đi theo kế hoạch Ke_hoach_VGD_Render_261213.md, chờ anh hoặc kênh chính bảo làm tiếp.

## Giai đoạn 2 (vật liệu, beta.6 đến beta.11)

1. **beta.6** (kênh chính làm): tab Góc nhìn, mức chất lượng Thấp / Vừa / Cao.
2. **beta.7**: tab Vật liệu như D5: bấm lên vật thể để chọn vật liệu, 7 mẫu (Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây), chỉnh thông số, lưu vào model (Ctrl+Z được).
3. **beta.8**: ảnh PBR (màu, Normal, độ nhám, kim loại, AO, phát sáng, độ đục), Chọn bộ ảnh tự nhận ô theo tên file, trải ảnh (cỡ, xoay, dời, cỡ ô chiếu hộp). Ảnh lưu trong model.
4. **beta.9**: nút Ghi vào vật liệu SketchUp (ghi màu và ảnh màu vào chính vật liệu SketchUp, Ctrl+Z được). Sửa test bấm chọn vật liệu.
5. **beta.10**: thư viện vật liệu CC0 miễn phí (Poly Haven, ambientCG): tìm, bấm Gán để tải bộ ảnh 1K về máy rồi gán; lần sau lấy từ máy.
6. **beta.11**: sửa một mã màu cứng trong CSS của beta.10 (test CI báo). Không đổi tính năng.

### Chưa kiểm của giai đoạn 2

1. Toàn bộ tab Vật liệu trong hộp thoại SketchUp thật (bấm chọn, thanh trượt, mẫu).
2. Chọn bộ ảnh: hộp chọn file của HtmlDialog trong SketchUp; model nặng lên bao nhiêu khi lưu nhiều ảnh.
3. Ghi vào vật liệu SketchUp: hướng và gốc texture trên mặt trước đây không có texture có thể lệch so với khung Render; màu nhuộm có thể khác.
4. Thư viện CC0: máy làm bản này bị chặn mạng tới Poly Haven và ambientCG, nên cách đọc danh sách và file viết theo tài liệu API công khai, **chưa gọi thử máy chủ thật**. Nếu tìm không ra hoặc báo lỗi, gửi em lời báo trên màn hình.
5. Chỗ lưu ảnh tải về: `%APPDATA%\VGD\RenderLibrary`.

## Ghi chú cũ (beta.6, từ kênh chính)

- Beta.6 xây trên beta.5: tab Góc nhìn (Scene SketchUp + góc tự lưu, khóa VGD_Render/render_views, tối đa 200) và mức chất lượng. Bản đầy đủ ở kênh chính, vgd-render/HANDOFF_261213.md.

---

## HANDOFF_261214.md

### HANDOFF VGD Render, 14/12/2026

## Kết quả

1. Giai đoạn 5 (xuất ảnh, video, 360°) và giai đoạn 6 (thư viện mô hình, rải mô hình) đã làm xong theo kế hoạch, bản cuối **VGD Render 0.20.0-beta.25**. Giai đoạn 7 (path tracing) không làm, theo kế hoạch.
2. File cài: `VGD_Render_v0.20.0-beta.25_261214.rbz` (2.988.162 byte, SHA-256 `5a67fc3bd4c1a1cb209ef772472d83498fa62521d8eeedf08c2a3bc75738237c`).
3. Mã nguồn: `VGD_Render_src_0.20.0-beta.25_261214.zip` (3.433.387 byte, SHA-256 `12a8f27079b57bf92a27b7c4743ff0f427dc31dca25856811277086d84a3d67e`).
4. Đã đẩy lên nhánh `claude/project-thread-f05m7p` (commit `5cf58d6`), chưa gộp vào main, chưa phát hành.
5. Test tự động đạt hết, kể cả test giao diện Chromium trên CI (sơ đồ lắp ráp 862, Render 219). **Chưa thử trong SketchUp thật, chưa đo tốc độ trên card đồ họa thật.**

## Từng bản (giai đoạn 5 và 6)

1. **beta.20**: tab Xuất: Xuất ảnh PNG / JPG đúng góc đang thấy, cỡ Full HD, 2K, 4K, 6K, 8K, tỉ lệ theo khung hoặc 16:9, 3:2, 4:3, 1:1, 9:16; ảnh lớn vẽ từng mảnh rồi ghép; khử răng cưa cộng dồn 1, 4, 8, 16 khung.
2. **beta.21**: ảnh kênh kèm ảnh chính (độ sâu, vùng vật liệu, vùng đối tượng, AO), PNG cạnh ảnh chính, để hậu kỳ Photoshop.
3. **beta.22**: Xuất video MP4: camera bay qua các góc nhìn đã lưu hoặc Scene SketchUp, 720p / 1080p / 4K, 24 / 30 / 60 khung, 2 đến 12 giây mỗi đoạn; mã hóa H.264 trong cửa sổ; thanh tiến độ, nút Hủy.
4. **beta.23**: ảnh 360° (toàn cảnh 2:1) quanh vị trí máy ảnh, Full HD tới 8K.
5. **beta.24**: tab Mô hình: tìm mô hình CC0 trên Poly Haven, bấm Đặt rồi bấm lên mặt trong khung, hoặc kéo thả. Trong SketchUp chỉ đặt hộp thay thế nhẹ (component `VGD Mô hình: <tên>`, dời / xoay / chép / xóa được, Ctrl+Z được). Mô hình tải một lần, lưu trên máy. Sửa test video trên CI (đặt tỉ lệ 16:9), mã plugin không đổi.
6. **beta.25**: Rải trên vùng: chọn trong SketchUp một nhóm có mặt (bãi cỏ, sân), bấm Tạo vùng rải; thêm mô hình (tối đa 6 loại), chỉnh mật độ (0,05 đến 20 / m²), cỡ nhỏ nhất / lớn nhất (20 đến 300 %), xoay ngẫu nhiên, Đổi kiểu rải, Bỏ vùng rải. SketchUp chỉ lưu thiết lập trong nhóm, khung render vẽ (tối đa 10.000 mô hình một vùng).

## Đã kiểm (beta.25)

- Ruby: formats 11, light_tool 19, live_sync 28, mp4 18, phasing 35, reload 38, render_assets 32, render_env 62, render_export 37, render_library 31, render_lights 48, render_materials 72, render_output 22, render_scatter 25, render_views 31, scene 40, scene_send 4, tree 71.
- Node: anim 101, compat (Chromium 88) đạt, mp4mux 10, render_env 65, render_lights 26, render_materials 61, render_output 15, render_scatter 27, render_views 14, scenes 14, shots 23.
- CI GitHub: Ruby và quy ước repo đạt; giao diện sơ đồ lắp ráp 862 đạt; giao diện Render 219 đạt, 0 lỗi.
- Lỗi CI giữa chừng đã sửa: beta.22 / 23 test video ra sai cỡ vì khung xem không phải 16:9 (sửa test ở beta.24, mã plugin đúng).

## Cần anh thử trong SketchUp (theo giai đoạn)

### Giai đoạn 5 (xuất)

1. Xuất ảnh 4K, 8K: thời gian, có bị đơ hay hết bộ nhớ card không; chỗ ghép mảnh có lộ đường nối không (bloom và độ nét tính theo điểm ảnh nên ảnh lớn có thể khác khung xem một chút).
2. Ảnh kênh: mở trong Photoshop, xem các kênh khớp ảnh chính.
3. Video MP4: cần SketchUp 2024 trở lên (mã hóa WebCodecs); cỡ video theo mục Tỉ lệ (Theo khung thì theo khung xem). Thử mở bằng trình phát thường. Đang LiveSync mà sửa model trong lúc xuất có thể lẫn.
4. Ảnh 360°: mở bằng trình xem 360°; không kèm hậu kỳ, không khử răng cưa cộng dồn, ở 8K hơi mềm.

### Giai đoạn 6 (tài nguyên)

1. Thư viện mô hình: **chưa gọi thử máy chủ Poly Haven thật** (máy làm bị chặn mạng), cách đọc danh sách và file viết theo tài liệu công khai. Tìm không ra hoặc báo lỗi thì gửi em lời báo trên màn hình.
2. Hộp thay thế trong SketchUp: đúng chỗ, đúng cỡ, dời / xoay rồi khung render theo đúng; Ctrl+Z.
3. Bấm lên mô hình thật trong khung không chọn được vật liệu của nó (giới hạn bản này).
4. Rải trên vùng: chọn nhóm bãi cỏ rồi tạo vùng; chỉ rải trên mặt nằm ngang (dốc hơn khoảng 60° không rải); thử mật độ cao xem tốc độ; Ctrl+Z thiết lập vùng rải trong SketchUp có thể chưa hiện trong khung tới lần đổi model kế.

### Giai đoạn 3 và 4

1. Mặt trời: hướng Bắc (NorthAngle) giả định lệch theo chiều kim đồng hồ, chưa so với bóng của SketchUp.
2. Đèn: độ sáng theo lm và màu chỉ kiểm bằng số; công cụ Đặt đèn chỉ chạy với SketchUp giả lập. Component co giãn không đều có thể lệch hướng chiếu.
3. Hậu kỳ: độ đẹp và tốc độ chỉ thử trong Chromium không card đồ họa. SSR chỉ phản chiếu vật đang thấy; DOF mép vật có thể bị viền.
4. Thư viện HDRI và vật liệu CC0: chưa gọi thử máy chủ thật.

### Giai đoạn 2

Xem mục "Chưa kiểm của giai đoạn 2" bên dưới.

## Việc tiếp theo

1. Anh thử beta.25 trong SketchUp, báo lỗi để em sửa (sửa xong thành beta.26).
2. Đóng GĐ0: đo tốc độ trên 3 model thật (có và không có hậu kỳ, có vùng rải).
3. Giai đoạn 7 (path tracing) đang chờ, chỉ làm khi anh bảo.
4. Phát hành: chưa gộp main, chưa có trong VGD Center; chỉ làm khi anh yêu cầu.

## Giai đoạn 3 và 4 (ánh sáng, môi trường, hậu kỳ, beta.12 đến beta.19)

1. **beta.12**: tab Môi trường, mặt trời Theo SketchUp (cửa sổ Shadows) hoặc Tự chỉnh tháng, ngày, giờ, độ sáng; tính theo vị trí địa lý của model. Sửa lỗi cấu kiện vẽ chung không đổ / nhận bóng.
2. **beta.13**: bầu trời Phòng chụp, Trời quang, Chiều tà, U ám, ảnh HDRI (file .hdr hoặc thư viện Poly Haven CC0), xoay, độ sáng, làm nền; sương mù theo tầm nhìn.
3. **beta.14**: tab Đèn: đèn điểm, đèn rọi, đèn mảng; bấm lên mặt trong khung render để đặt; công suất (lm), nhiệt độ màu (K), góc chiếu, độ mềm, cỡ mảng. Đèn là component trong model (Ctrl+Z được).
4. **beta.15**: công cụ Đặt đèn ngay trong SketchUp (nút toolbar VGD RND, menu, nút Đặt trong SketchUp ở tab Đèn); gõ 1 / 2 / 3 + Enter đổi loại.
5. **beta.16**: tab Hậu kỳ: AO (che khuất môi trường) và tỏa sáng (bloom).
6. **beta.17**: phản chiếu màn hình (SSR) trên mặt bóng, khử răng cưa Cao (SMAA). AO đổi thành mặc định tắt vì làm chậm rõ.
7. **beta.18**: độ sâu trường ảnh (DOF, nút Lấy nét giữa khung), tối viền.
8. **beta.19**: chỉnh màu: tương phản, bão hòa, nhiệt độ màu, độ nét; nút Về mặc định.

Mọi hiệu ứng hậu kỳ mặc định tắt, lưu vào model cùng thiết lập Môi trường, mức chất lượng Thấp không chạy hậu kỳ.


## Giai đoạn 2 (vật liệu, beta.6 đến beta.11)

1. **beta.6** (kênh chính làm): tab Góc nhìn, mức chất lượng Thấp / Vừa / Cao.
2. **beta.7**: tab Vật liệu như D5: bấm lên vật thể để chọn vật liệu, 7 mẫu (Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây), chỉnh thông số, lưu vào model (Ctrl+Z được).
3. **beta.8**: ảnh PBR (màu, Normal, độ nhám, kim loại, AO, phát sáng, độ đục), Chọn bộ ảnh tự nhận ô theo tên file, trải ảnh (cỡ, xoay, dời, cỡ ô chiếu hộp). Ảnh lưu trong model.
4. **beta.9**: nút Ghi vào vật liệu SketchUp (ghi màu và ảnh màu vào chính vật liệu SketchUp, Ctrl+Z được). Sửa test bấm chọn vật liệu.
5. **beta.10**: thư viện vật liệu CC0 miễn phí (Poly Haven, ambientCG): tìm, bấm Gán để tải bộ ảnh 1K về máy rồi gán; lần sau lấy từ máy.
6. **beta.11**: sửa một mã màu cứng trong CSS của beta.10 (test CI báo). Không đổi tính năng.

### Chưa kiểm của giai đoạn 2

1. Toàn bộ tab Vật liệu trong hộp thoại SketchUp thật (bấm chọn, thanh trượt, mẫu).
2. Chọn bộ ảnh: hộp chọn file của HtmlDialog trong SketchUp; model nặng lên bao nhiêu khi lưu nhiều ảnh.
3. Ghi vào vật liệu SketchUp: hướng và gốc texture trên mặt trước đây không có texture có thể lệch so với khung Render; màu nhuộm có thể khác.
4. Thư viện CC0: máy làm bản này bị chặn mạng tới Poly Haven và ambientCG, nên cách đọc danh sách và file viết theo tài liệu API công khai, **chưa gọi thử máy chủ thật**. Nếu tìm không ra hoặc báo lỗi, gửi em lời báo trên màn hình.
5. Chỗ lưu ảnh tải về: `%APPDATA%\VGD\RenderLibrary`.

## Ghi chú cũ (beta.6, từ kênh chính)

- Beta.6 xây trên beta.5: tab Góc nhìn (Scene SketchUp + góc tự lưu, khóa VGD_Render/render_views, tối đa 200) và mức chất lượng. Bản đầy đủ ở kênh chính, vgd-render/HANDOFF_261213.md.

---

## HANDOFF_261214_beta26.md

### Bàn giao VGD Render 0.20.0-beta.26 (14/12/2026)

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

---

## HANDOFF_261214_beta27.md

### Bàn giao VGD Render 0.20.0-beta.27 (14/12/2026)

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

---

## HANDOFF_261214_beta28-31.md

### Bàn giao VGD Render 0.20.0-beta.28 đến beta.31 (14/12/2026)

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

---

## HANDOFF_261214_beta32-35.md

### Bàn giao VGD Render 0.20.0-beta.32 đến beta.35 (14/12/2026)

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

---

## HANDOFF_261214_beta36-41.md

### Bàn giao VGD Render 0.20.0-beta.36 đến beta.41 (14/12/2026)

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

---

## HANDOFF_261215_beta42-43.md

### Bàn giao VGD Render 0.20.0-beta.42 đến beta.43 (15/12/2026)

Nhánh `claude/vgd-render-dev` trên `vuongpentax/VGD_Plugins`, nối tiếp beta.41 (d5703de). Chưa gộp `main`, chưa phát hành.
Đầu nhánh lúc bàn giao: **70d2674**. CI run 49469309817 đạt cả hai job (Ruby + quy ước, giao diện Playwright 350 đạt / 0 lỗi).

## 1. Các commit

| Commit | Việc |
|---|---|
| e3e650d | test chọn nhiều đối tượng (viết trước, tái hiện) |
| 1c5b99e | code chọn nhiều đối tượng |
| 33213b1 | 0.20.0-beta.42: số phiên bản, README, ghi chú CLAUDE.md |
| 2a37ac6 | test hàng chờ nạp lại khi mở file .skp khác (viết trước, tái hiện) |
| f90effb | đồ thị mã (chọn nhiều) |
| 41064e5 | code hàng chờ tự đổi theo file đang mở |
| c615683 | test tải lại giữ một observer theo dõi mở file |
| face3cf | 0.20.0-beta.43: số phiên bản, README, ghi chú CLAUDE.md |
| 44f5a54 | sửa test giao diện (chờ thông tin đối tượng trước khi bấm Chọn trong SketchUp; giữ việc xuất khi đổi file) |
| 70d2674 | đồ thị mã (hàng chờ theo file đang mở) |

## 2. Từng việc

1. **Chọn nhiều đối tượng (beta.42).** Ở chế độ Chọn đối tượng, phím như SketchUp: Ctrl + bấm thêm, Shift + bấm thêm / bớt, Ctrl + Shift + bấm bớt, bấm thường chỉ còn cái vừa bấm. Mỗi đối tượng một khung viền, tab Thuộc tính ghi số đang chọn và hiện thông tin cái bấm sau cùng. Nút **Chọn trong SketchUp** chọn đủ cả danh sách (cái đã bị xóa thì bỏ qua, báo số thiếu). Chọn hai chiều cả danh sách: chọn nhiều nhóm / component trong SketchUp thì khung render chọn theo (mặt rời và đèn lẫn trong nhiều thứ thì bỏ qua). Danh sách gửi sang Ruby sai kiểu hoặc quá 500 thì chỉ chọn đối tượng chính.
2. **Hàng chờ theo file đang mở (beta.43).** Mở, tạo mới hay chuyển sang file .skp khác khi cửa sổ VGD Render đang mở thì Hàng chờ tự đổi sang hàng chờ đã lưu trong file đó (chưa có thì rỗng), báo trên dòng thông báo. Đang xuất hay đang chạy hàng chờ thì dừng (bỏ file dở). Thay đổi hàng chờ chưa ghi của file cũ thì bỏ, không ghi nhầm vào file mới. Đang ở Render thì đọc lại cả model mới; đang ở Sơ đồ lắp ráp thì đọc lại khi bấm sang Render. Cách làm: `LiveSync::ModelSwitchWatcher` (AppObserver) gắn khi mở cửa sổ, gỡ khi đóng; gom 0,2 giây rồi so model đang mở với model của hàng chờ.
3. **Yêu thích thư viện: giữ theo máy, không đổi code.** File `favorites.json` cạnh thư mục `%APPDATA%\VGD\RenderLibrary` (từ beta.35), dùng chung mọi model trên máy đó. Lý do giữ: mục yêu thích là mục thư viện tải về máy (vật liệu, HDRI, mô hình CC0), cũng nằm theo máy; D5 cũng giữ yêu thích theo máy. Không thấy lỗi thật nên không đổi. Đổi máy thì mất danh sách yêu thích (chép `favorites.json` sang máy mới là được).

## 3. Kết quả test

- Máy làm việc (Linux, Ruby giả lập SketchUp): mọi `dev/test_*.rb` đạt (có `test_render_objects.rb` 30, `test_render_queue.rb` 31, `test_reload.rb` 39); mọi `dev/test_*.cjs` không phải giao diện đạt; `tests/test_vgd_conventions.rb` đạt; `tests/check_graphs.rb` không có đồ thị cũ.
- CI run 49469309817 (70d2674): Test Ruby và quy ước repo đạt; Test giao diện (Playwright, Chromium giả lập) 350 đạt / 0 lỗi, có 2 mục mới về đổi file và 12 mục chọn nhiều.
- Lần CI trước (33213b1) hỏng ở test giao diện chọn nhiều: test bấm nút Chọn trong SketchUp khi Ruby giả chưa trả thông tin đối tượng (nút nằm trong phần thông tin nên còn ẩn). Lỗi ở test, không phải code; đã sửa test (44f5a54).

## 4. Gói cài

- `VGD_Render_v0.20.0-beta.43_261215.rbz`: SHA-256 `46dab054ce2039b2cf3dee6b949605df5714b61d93d804d12ccc488176a568a9`, 3.080.413 byte, đóng từ 70d2674 bằng `dev/package.py`.
- `VGD_Render_v0.20.0-beta.43_261215_rbz.zip`: bọc RBZ để app không đổi đuôi thành .bin (giải nén ra file .rbz rồi cài).
- `VGD_Render_src_0.20.0-beta.43_261215.zip`: mã nguồn plugin tại 70d2674.
- Không đóng gói riêng beta.42 (beta.43 đã gồm cả beta.42).

## 5. Đã xác minh / chưa xác minh

- Đã xác minh tự động: các test ở mục 3.
- Đã xác minh thủ công: không có.
- **Chưa xác minh trong SketchUp thật**: phím Ctrl / Shift khi bấm trong khung render của HtmlDialog trên Windows; SketchUp báo `onOpenModel` / `onActivateModel` / `onNewModel` khi cửa sổ đang mở (Windows mở file khác là đóng file cũ); đọc lại model mới khi đổi file; dừng xuất khi đổi file.

## 6. Thấy mà chưa làm

- Khi đổi file mà đang ở Sơ đồ lắp ráp, theo dõi thay đổi (LiveSync) vẫn gắn vào model cũ đã đóng cho tới khi bấm sang Render; không gây lỗi trong test nhưng chưa thử trên SketchUp thật.
- Sơ đồ lắp ráp (cây, timeline) khi đổi file không nằm trong việc này, giữ như cũ.
- Đổi đối tượng chính khi chọn nhiều: nút Chọn trong SketchUp ẩn trong lúc chờ Ruby trả thông tin đối tượng mới (thường rất nhanh), như khi chọn một.

---

## HANDOFF_261215_beta44-45.md

### Bàn giao VGD Render 0.20.0-beta.44 đến beta.45 (15/12/2026)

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

---

## HANDOFF_261215_beta46.md

### Bàn giao VGD Render 0.20.0-beta.46 (chuột như D5), 15/12/2026

Nhánh `claude/vgd-render-dev` (chưa gộp main, không phát hành). Đầu nhánh `32fe5fb`, CI run 49496984492 đạt.
Theo lời anh: "Theo D5"; "thêm cái là dupclick chuột trái là zoom lại đối tượng nhé"; "phím Q em giữ như cũ".

## 1. Commit

1. `298dcbd` test chuột như D5 (viết trước, lúc đó chạy sẽ hỏng).
2. `6f0d94d` code chuột như D5 và bấm đúp phóng tới vật.
3. `aa5ba37` số bản 0.20.0-beta.46, README, ghi chú CLAUDE.md.
4. `d3d8314` đồ thị mã (graphify).
5. `c1ba255` test: Alt + cuộn không hiện dấu Tốc độ; Vừa khung lại sau test bấm đúp.
6. `32fe5fb` sửa: dấu Tốc độ chỉ hiện khi tốc độ thật sự đổi.

## 2. Từng việc

1. **Kéo chuột trái**: xoay quanh điểm dưới con trỏ. Bấm không kéo (nhích dưới 5 điểm ảnh) vẫn là chọn vật liệu /
   đối tượng như cũ.
2. **Giữ con lăn kéo**: dời camera, giữ hướng nhìn (chuột giữa không còn xoay).
3. **Alt + cuộn**: phóng to / thu nhỏ bằng góc mở (mỗi nấc 1,1 lần, 15-120°), camera đứng yên.
4. **Bấm đúp chuột trái lên vật**: camera giữ hướng nhìn, tới vừa đủ để cả group / component ngoài cùng nằm gọn giữa
   khung (mặt rời: phần bấm trúng; vùng rải: cả vùng). Bấm chỗ trống không làm gì; tắt khi Đi bộ, đặt đèn, đặt mô hình.
5. Giữ nguyên: chuột phải nhìn quanh, chuột phải + cuộn đổi tốc độ, W A S D, Q xuống / E lên, Shift, Space, F8 / P.
6. Lỗi CI lần 1 tìm ra: đổi góc mở (Alt + cuộn, ô FOV, phơi sáng...) cũng hiện dấu "Tốc độ" giữa khung. Đã sửa:
   dấu chỉ hiện khi tốc độ đổi.
7. Bảng "Phím và chuột" và chú thích khung render ghi lại theo cách mới.
8. Kế hoạch: gạch địa hình theo quy tắc mới của anh, ghi quy tắc ở đầu file; thêm mục 6b từ file tham khảo D5 3.1.

## 3. Test

- Ruby: 21 bộ đạt hết (test_render_* , test_reload 39, test_scene 40...). Node không giao diện: 11 bộ đạt hết.
- `tests/check_graphs.rb`, `tests/test_vgd_conventions.rb`: đạt.
- CI giao diện (Playwright, card đồ họa giả bằng CPU): `test_render_ui.cjs` 369 đạt, 0 lỗi (beta.45 là 362); các bộ
  khác đạt hết.
- Test mới: kéo trái xoay; nhích nhẹ không xoay; con lăn dời giữ hướng; Alt + cuộn đổi góc mở lên và xuống;
  Alt + cuộn không hiện dấu Tốc độ; bấm đúp vừa khung đối tượng (tâm, khoảng cách theo góc mở, giữ hướng);
  bấm đúp chỗ trống đứng yên.

## 4. Gói

- `VGD_Render_v0.20.0-beta.46_261215.rbz` (gửi kèm dạng `_rbz.zip`; giải nén ra .rbz rồi cài)
- SHA-256 `99a6d702c086cc9418514a0a02f3ca251b5aac043969ed9430252aa248ef02e1`, 3.088.102 byte, đóng từ `32fe5fb`.
- Mã nguồn: `VGD_Render_src_0.20.0-beta.46_261215.zip`.

## 5. Đã xác minh

- Tự động: các test trên.
- Thủ công: không.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới 46). Cần thử nhất: Alt + cuộn trong HtmlDialog trên
  Windows (Alt có thể gọi menu SketchUp), bấm đúp trên model lớn, chuột giữa dời trên chuột không có nút giữa rời.

## 6. Thấy nhưng chưa làm

1. Chế độ Sơ đồ lắp ráp vẫn dùng chuột kiểu SketchUp (ngoài phạm vi).
2. Phần phím còn lại của đợt A (Shift gấp 4, Alt đổi kiểu điều hướng, Z, L, I, lăn chuột khi đang đi đổi tốc độ,
   F9 / F2 / F12...): chưa làm, ghi trong kế hoạch mục 6 và 6b.
3. Bấm đúp ở chế độ Đi bộ không phóng (để khỏi bay khỏi mặt sàn); D5 làm gì ở chế độ này chưa rõ.

---

## HANDOFF_261215_beta47.md

### Bàn giao VGD Render 0.20.0-beta.47 (cuộn chuột như D5), 15/12/2026

Nhánh `claude/vgd-render-dev` (chưa gộp main, không phát hành). Đóng gói từ `a286bc3`, CI run 49526052109 đạt.
Theo lời anh: "Bỏ Alt + cuộn".

## 1. Commit

1. `8932f95` test cuộn chuột như D5 (viết trước, lúc đó chạy sẽ hỏng).
2. `14c9442` code: bỏ Alt + cuộn; đang giữ W A S D / Q / E mà cuộn thì đổi tốc độ.
3. `b5381a5` số bản 0.20.0-beta.47, README, ghi chú CLAUDE.md.
4. `46b0d62` đồ thị mã (graphify).
5. `a286bc3` test: chuột phải + cuộn chờ dấu Tốc độ lần trước tự ẩn rồi mới đo.

## 2. Từng việc

1. **Bỏ Alt + cuộn** (D5 không có): giữ Alt mà cuộn thì vẫn tiến / lùi như cuộn thường, góc mở không đổi.
   Góc mở chỉnh ở ô Camera như trước.
2. **Đang đi mà cuộn thì đổi tốc độ**: đang giữ W, A, S, D, Q hoặc E mà lăn chuột thì đổi tốc độ (như giữ chuột phải
   mà lăn), có dấu "Tốc độ" giữa khung.
3. Bảng "Phím và chuột", chú thích khung render và thanh Tốc độ ghi lại theo cách mới.
4. Lỗi CI lần đầu: test chuột phải + cuộn đọc dấu Tốc độ còn sót từ test trước (lỗi của test, không phải code). Đã sửa
   test: chờ dấu cũ tự ẩn. Lần chạy kế, 2 test đo tốc độ khác trượt vì máy CI hôm đó chậm gần gấp đôi (dịch shader 79 giây
   thay vì 50); chạy lại cùng mã thì đạt hết.

## 3. Test

- Ruby: 21 bộ đạt hết. Node không giao diện: 11 bộ đạt hết.
- `tests/check_graphs.rb`, `tests/test_vgd_conventions.rb`: đạt.
- CI giao diện (Playwright, card đồ họa giả bằng CPU): `test_render_ui.cjs` 369 đạt, 0 lỗi.
- Test mới: Alt + cuộn không đổi góc mở và vẫn tiến / lùi; giữ W + cuộn lên tăng tốc độ, có dấu Tốc độ, góc mở không
  đổi; giữ Q + cuộn xuống giảm tốc độ.

## 4. Gói

- `VGD_Render_v0.20.0-beta.47_261215.rbz` (gửi kèm dạng `_rbz.zip`; giải nén ra .rbz rồi cài)
- SHA-256 `cca5a6813c31e8f2c7c56d1dca97422b1befb1af5831659f7621105a207f5499`, 3.088.140 byte, đóng từ `a286bc3`.
- Mã nguồn: `VGD_Render_src_0.20.0-beta.47_261215.zip`.

## 5. Đã xác minh

- Tự động: các test trên.
- Thủ công: không.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới 47). Cần thử nhất: giữ W rồi lăn chuột trong HtmlDialog trên
  Windows (bàn phím và chuột cùng lúc), chuột không có con lăn rời.

## 6. Thấy nhưng chưa làm

1. Phím còn lại của đợt A (Shift gấp 4, Alt đổi kiểu điều hướng, Z, L, I, F9 / F2 / F12): chưa làm, theo kế hoạch.
2. Đang làm tiếp beta.48: thanh tiến trình + Hủy cho mọi kiểu xuất, tăng tốc path tracing (theo lời anh).

---

## HANDOFF_261215_beta48.md

### Bàn giao VGD Render 0.20.0-beta.48 (15/12/2026)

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

---

## HANDOFF_261215_beta49.md

### Bàn giao VGD Render 0.20.0-beta.49 (15/12/2026)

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

---

## HANDOFF_261215_beta50.md

### Bàn giao VGD Render 0.20.0-beta.50 (15/12/2026)

Việc: anh hỏi bật Render có quét cả file không, rồi muốn có **màn hình chờ logo VGD, thanh tiến trình và nút Hủy** khi đọc model. Làm sau beta.49, trước đợt A.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `97fb346` test viết trước: `dev/test_render_progress.rb` (23 kiểm tra) + 7 kiểm tra giao diện trong `dev/test_render_ui.cjs`, thêm test mới vào CI.
2. `fd277df` Ruby: `ModelExport::Job` đọc từng lượt, `Dialog` hẹn giờ từng lượt, báo tiến trình, `render_cancel`.
3. `f652e70` giao diện: màn chờ logo VGD, thanh tiến trình, thời gian, nút Hủy, nút Đọc lại.
4. `ed64264` phiên bản 0.20.0-beta.50 (version.rb, README, CLAUDE.md).
5. `d5add2a` đồ thị mã nguồn.

## 2. Từng mục

1. **Đọc từng lượt:** trước đây bật Render đọc cả model một mạch trên luồng chính, file nặng thì SketchUp đứng hình tới khi xong. Nay mỗi lượt đọc 0,05 giây rồi nhường SketchUp (`UI.start_timer`), giữa các lượt hộp thoại vẽ màn chờ và nhận nút Hủy. Đọc theo ngăn xếp thay cho đệ quy, đúng thứ tự cũ nên GLB ra giống từng byte. Không dùng Fiber (mã gốc SketchUp chạy trên ngăn xếp nhỏ của Fiber dễ làm SketchUp thoát).
2. **Tiến trình:** trước khi đọc, đếm số mặt cần đọc (mỗi định nghĩa một phần việc, bỏ phần khung render đã có khi cập nhật LiveSync) để tính phần trăm. Thanh tiến trình: đọc 0 đến 85%, nhận 90%, dựng khung 97%. Có "Đã chạy X giây · còn khoảng Y giây".
3. **Màn chờ:** logo VGD của plugin (tự đổi theo giao diện sáng / tối), chữ, thanh tiến trình, thời gian, nút Hủy. Đọc đủ (bật Render, Nhập model, đổi file) hiện ngay; cập nhật LiveSync nhỏ vẫn chỉ hiện chữ "Đang cập nhật", đọc lâu hơn 0,5 giây mới hiện màn chờ.
4. **Hủy:** dừng đọc, bỏ hết phần đã đọc, model SketchUp không đổi. Có model rồi thì khung giữ model đang xem và báo bấm Nhập model / Đồng bộ để đọc lại; lần đầu chưa có model thì hiện nút **Đọc lại model**. Hủy lúc đã gửi xong (khung đang nhận / dựng) thì khung bỏ model mới. Sau Hủy, LiveSync không tự đọc lại cả file khi sửa model.
5. Đóng cửa sổ giữa lúc đọc: dừng hẳn. Lỗi giữa chừng (vd. xóa đối tượng lúc đang đọc): báo lỗi, lần sau đọc đủ. Đang đọc thì "Tải lại code" vẫn bị chặn như trước.

## 3. Test và số đo

- CI run 49559438739 (commit ed64264): đạt cả hai job. Ruby: mọi test đạt, có `test_render_progress.rb` 23/23. Giao diện: `test_render_ui.cjs` 390 đạt 0 lỗi, `test_ui.cjs` 862 đạt. CI trên f652e70 (run 49556767604) cũng đạt.
- Đo trên máy ảo, model giả lập 156 nghìn tam giác (60 nghìn mặt rời + 3000 component × 2 bản), chạy bản cũ và mới **trong cùng một lần chạy**, 7-9 lần, lấy trung vị:
  - Chỉ đọc, một mạch: cũ 1394 / mới 1378 ms (mặt rời); 645 / 658 ms (component); 2216 / 2165 ms (cả hai). Ngang nhau, GLB giống từng byte.
  - Đọc + ghi GLB: cũ đọc một mạch 2547 ms, mới đọc từng lượt 2690 ms (+6%, gồm cả lượt đếm mặt). 41 lượt, 95% lượt ≤ 55 ms, lượt dài nhất 100 ms (lúc đó SketchUp đứng tối đa ~0,1 giây thay vì ~2,5 giây).
- Máy ảo đo dao động ±10%, chỉ để so tương đối.

## 4. File cài

- `VGD_Render_v0.20.0-beta.50_261215.rbz` (đóng từ ed64264), SHA-256 `50ca587995e8913a9732d4ed94bee4f483ca763a14cdf221b55d36ce73e15504`, 3.099.218 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.50_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.50_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test Ruby (SketchUp giả lập) và giao diện (Chromium trên CI) ở trên.
- Thủ công: chưa.
- Chưa xác minh: chạy trong SketchUp thật. Thời gian chờ giữa các lượt hẹn giờ của SketchUp (mỗi lượt có thể thêm vài ms đến ~16 ms, 41 lượt có thể thêm khoảng 0,1 đến 0,7 giây) và việc hộp thoại vẽ kịp màn chờ giữa các lượt chỉ đo được trên máy thật. beta.28 đến 50 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Đổi sang file khác lúc đang bật Render vẫn tự đọc file mới (giờ có màn chờ và Hủy được). Nếu anh muốn đổi file thì không tự đọc, chờ bấm Nhập model, em làm thêm được.
2. Đọc lại sau khi Hủy luôn là đọc đủ (vì phần đã đọc bị bỏ).
3. Kế tiếp theo kế hoạch: đợt A (Scene lưu môi trường + hậu kỳ, bảng hậu kỳ theo D5 2.9, phím còn lại).

---

## HANDOFF_261215_beta51.md

### Bàn giao VGD Render 0.20.0-beta.51 (15/12/2026)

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

---

## HANDOFF_261215_beta52.md

### Bàn giao VGD Render 0.20.0-beta.52 (15/12/2026)

Việc: anh trả lời câu hỏi mở file .skp khác khi đang ở Render: **"Chờ anh bấm Nhập"**. Bản ni không tự đọc file mới nữa.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `4d081ba` test viết trước: `dev/test_render_queue.rb` (thay 3 kiểm tra cũ "đọc lại cả model mới" bằng 8 kiểm tra mới), 5 kiểm tra giao diện trong `dev/test_render_ui.cjs`.
2. `75e6773` Ruby (`Dialog#check_model_switch`) và giao diện (`render.js` `waitForImport`).
3. `7903ad0` phiên bản 0.20.0-beta.52 (version.rb, README, CLAUDE.md).
4. `ff5c19e` đồ thị mã nguồn.

## 2. Từng mục

1. **Không tự đọc file mới:** khung render đã có model của file cũ mà mở file khác (hay tạo file mới) thì Ruby thôi theo dõi file cũ, không đọc file mới. Lần đọc sau là đọc đủ.
2. **Màn chờ:** khung bỏ model, đèn, vùng rải, đối tượng đang chọn của file cũ (sửa tiếp sẽ ghi nhầm vào file mới), hiện "SketchUp vừa mở file khác. Bấm Nhập model để đọc file này." kèm nút **Nhập model**. Nút Nhập model trên thanh trên và nút Đồng bộ trên toolbar SketchUp cũng đọc được.
3. **Bảng chuyển sang file mới ngay:** Góc nhìn, Môi trường, Vật liệu gửi của file mới, nên sửa môi trường hay vật liệu trong lúc chờ không ghi thiết lập của file cũ vào file mới. Hàng chờ đổi theo file như từ beta.43.
4. Trong lúc chờ, LiveSync không tự đọc.
5. **Đang ở Sơ đồ lắp ráp** mà mở file khác: khung cũng bỏ model cũ; bật lại Render thì tự đọc file mới như lần mở đầu (giống trước, vì bật Render là anh muốn xem).

## 3. Test và số đo

- CI run 49574436161 (7903ad0) và 49574491281 (ff5c19e): đạt cả hai job. Ruby: mọi test đạt, `test_render_queue.rb` 36/36. Giao diện: `test_render_ui.cjs` 416 đạt 0 lỗi (beta.51: 411), `test_ui.cjs` đạt.
- Trên máy làm việc: mọi test Ruby, test Node không cần trình duyệt, `test_compat.cjs`, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
- Không có số đo tốc độ (việc này không đổi tốc độ đọc).

## 4. File cài

- `VGD_Render_v0.20.0-beta.52_261215.rbz` (đóng từ ff5c19e), SHA-256 `a82c95205054fd3ed3fbf71dd1ab369b7bc8e12077385af9d74000529cead98a`, 3.107.931 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.52_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.52_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test ở mục 3 (SketchUp giả lập, Chromium trên CI).
- Thủ công: chưa.
- Chưa xác minh: chạy trong SketchUp thật (SketchUp trên Windows báo mở file qua AppObserver đúng như giả lập hay không). beta.28 đến 52 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Trong lúc chờ, vài thao tác trên khung tự đọc file mới vì chính thao tác đó cần model mới: Ghi vào vật liệu SketchUp, thêm / xóa đèn, vùng rải, mô hình thư viện. Đây là việc anh chủ động bấm nên em để nguyên.
2. Test "quay view khi đồng bộ (chất lượng Cao, có AO): vẽ nhẹ trong lúc quay" phụ thuộc tốc độ máy CI (một lần lỗi ở beta.50), chưa sửa.
3. Kế tiếp đợt A: bảng hậu kỳ theo D5 2.9 (phơi sáng sang Hậu kỳ, tự phơi sáng, Vùng sáng / Vùng tối, cân bằng trắng K + Tint, lóa ống kính, quang sai màu), phím còn lại, tiêu cự mm, nghiêng, tầm mắt.

---

## HANDOFF_261215_beta53.md

### Bàn giao VGD Render 0.20.0-beta.53 (15/12/2026)

Việc: đợt A mục 3, bảng Hiệu ứng theo D5 2.9 (phần 1). Phần 2 (tự phơi sáng, lóa ống kính, lệch màu viền) để beta.54.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `72be27e` test viết trước: `dev/test_render_env.cjs` (cân bằng trắng, đổi nhiệt độ cũ, giới hạn mới), `dev/test_render_env.rb` (41 mức đổi khớp JS, mặc định mới), `dev/test_render_ui.cjs` (ô Phơi sáng ở tab Hiệu ứng, các ô chỉnh màu mới).
2. `88b49ef` code: `anim/render_env.js`, `core/render_env.rb`, `ui/render.js`, `dev/render_env_cases.json` (sinh lại), `CLAUDE.md`.
3. `0212b86` phiên bản 0.20.0-beta.53 (version.rb, README).
4. `6226986` đồ thị mã nguồn.
5. `9f3caef` sửa test giao diện: so số thực có sai số (code không đổi, xem mục 3).

## 2. Từng mục

1. **Phơi sáng ở tab Hiệu ứng** như D5: thẻ Phơi sáng nằm đầu tab. Ô ở bảng Camera giữ làm lối tắt; hai ô là một giá trị, đổi chỗ này chỗ kia đổi theo. Vẫn lưu theo Scene như beta.51.
2. **Vùng sáng** (-1 đến 1): âm kéo lại chi tiết chỗ cháy sáng, dương làm chỗ sáng sáng hơn. Chỉ tác động phần có độ sáng trên 0,4.
3. **Vùng tối** (-1 đến 1), đúng chiều D5: dương làm chỗ tối tối sâu hơn, âm làm thấy chi tiết chỗ tối nhưng ngả xám.
4. **Cân bằng trắng** theo độ K (2000 đến 12.000 K, bước 50, mặc định 6500 K là giữ nguyên) và **Tint** (-1 đến 1, dương ngả hồng tím, âm ngả xanh lá), thay ô Nhiệt độ màu -1 đến 1. Chiều như máy ảnh: K cao hơn 6500 thì ảnh ấm hơn, thấp hơn thì lạnh hơn. Độ sáng chung giữ nguyên.
5. **Model cũ:** model và Scene đã lưu "Nhiệt độ màu" cũ tự đổi sang độ K có tỉ lệ đỏ / xanh dương gần như cũ (lệch dưới 2%): -1 thành 4750 K, -0,5 thành 5500 K, 0,5 thành 7450 K, 1 thành 9650 K. Ruby và JS tính giống hệt (test so đủ 41 mức).
6. Nút **Về mặc định** đưa về 6500 K, còn lại 0. Hậu kỳ chỉ chạy khi có ô khác mặc định (như trước).

## 3. Test và số đo

- CI run 49582837355 (9f3caef): đạt cả hai job. Giao diện `test_render_ui.cjs` 420 đạt 0 lỗi (beta.52: 416).
- CI lần đầu (88b49ef, 6226986) lỗi 1 test: test so Vùng tối với đúng 0,3 nhưng giá trị làm tròn theo bước là 0.30000000000000004 (cách làm tròn có từ trước, Ruby cũng ra vậy). Em sửa test cho so có sai số, không đổi code.
- Trên máy làm việc: mọi test Ruby (`test_render_env.rb` 69 đạt), test Node (`test_render_env.cjs` 79 đạt), `test_compat.cjs`, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
- Không có số đo tốc độ: lượt chỉnh màu thêm vài phép tính mỗi điểm ảnh, không đáng kể.

## 4. File cài

- `VGD_Render_v0.20.0-beta.53_261215.rbz` (đóng từ 9f3caef), SHA-256 `2d1c12d79a23760e45fd38801164d3612284643c72d298fb973c96e696919f93`, 3.110.294 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.53_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.53_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test ở mục 3 (SketchUp giả lập, Chromium trên CI).
- Thủ công: chưa.
- Chưa xác minh: màu ra trên SketchUp thật có vừa mắt không (độ mạnh của Vùng sáng / Vùng tối em tự chọn, D5 không công bố công thức); beta.28 đến 53 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Kế tiếp (beta.54): Tự phơi sáng (khi xuất từng mảnh phải dùng chung một mức), lóa ống kính, lệch màu viền; lóa cầu vồng quanh mặt trời nếu còn sức.
2. Sau đó: phím còn lại của đợt A, tiêu cự mm, tầm mắt.
3. Test "quay view khi đồng bộ (chất lượng Cao, có AO)" vẫn phụ thuộc tốc độ máy CI, chưa sửa.

---

## HANDOFF_261215_beta56.md

### Bàn giao VGD Render 0.20.0-beta.56 (15/12/2026): hết đợt A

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

---

## HANDOFF_261216_beta57.md

### Bàn giao VGD Render 0.20.0-beta.57 (16/12/2026): giao diện theo D5 2.9, cách A

Bản này chỉ sửa giao diện, không thêm tính năng. Làm các mục 2, 3, 4, 5, 6, 8, 10, 12 của bảng so sánh `So_sanh_giao_dien_D5_2.9_261216.md` (cách A anh chọn). Mục 1 (gộp danh sách Scene) và mục 7 (icon thanh trên) để beta.58, chỉ làm khi anh báo bản này ổn.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main, từ `9b04d36` beta.56)

1. `55b3162` test trước (bố cục mới, sửa test cũ, ảnh chụp giao diện).
2. `ab394a8` code + số phiên bản + README + CLAUDE.md của plugin + đồ thị.
3. `31b9c57` sửa lỗi JavaScript CI tìm ra (id nhóm gập chưa nạp).
4. `14f189e` sửa test (thẻ Thiết lập bị test trước mở sẵn).

## 2. Từng mục

1. **Nút 360° riêng** (mục 8) giữa Ảnh và Video: tab Xuất 360° chỉ có Cỡ ảnh, Định dạng và thẻ 360°. Tab Xuất ảnh không còn thẻ 360°.
2. **Cột trái chia tab Scene / Đối tượng** (mục 3): đèn và vùng rải ở tab Đối tượng. Nhớ tab đang mở.
3. **Thiết lập theo Scene gói vào nút "Thiết lập"** cạnh chữ Scene (mục 2): hai công tắc Lưu riêng từng Scene, Bay giữa các Scene. Mặc định đóng.
4. **Tab Hiệu ứng xếp như D5** (mục 4, 5): Phơi sáng, Chỉnh màu, Bloom, Lóa ống kính, Tối viền, Lệch màu viền, rồi nhóm Nâng cao (AO, ánh sáng hắt trong phòng, phản chiếu SSR, SMAA). Nút gạt ở dòng tiêu đề; bấm tiêu đề để gập / mở, có nhớ; nhóm đang tắt thì gập sẵn, bật lên thì tự mở.
5. **Tab Thuộc tính chỉ hiện khi đang chọn** (mục 10): bỏ chọn thì ẩn và về tab trước đó.
6. **Dòng gợi ý phím** mờ ở đáy khung (mục 12): đổi theo Đi bộ, đặt đèn, đặt mô hình. Tắt ở Menu > Gợi ý phím. Không có trong ảnh xuất.
7. **Sửa chú thích cũ** (mục 6): nút Ảnh, Video, Hàng chờ, nút ẩn cột trái nói đúng chỗ mới.

## 3. Test và số đo

1. CI run 49696837963 (`14f189e`): đạt cả hai job. `test_render_ui.cjs` 497 đạt 0 lỗi (beta.56: 475). Ảnh giao diện chụp đủ 24 ảnh.
2. Test mới: 360°, tab cột trái và nhớ, nút Thiết lập, thứ tự tab Hiệu ứng, gập / mở và nhớ, nhóm tự mở khi bật nút gạt, dòng gợi ý (mặc định, Đi bộ, đặt đèn, tắt / bật ở Menu), tab Thuộc tính ẩn / hiện / về tab cũ, chú thích nút Ảnh.
3. Hai lần CI trước lỗi, đã sửa: lần 1 lỗi JavaScript khi mở Render (lỗi thật, id nhóm gập chưa nạp); lần 2 ba lỗi do chính test (thẻ Thiết lập đã bị test trước mở).
4. Trên máy làm việc: mọi test Node không cần trình duyệt, mọi test Ruby, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.

## 4. File cài

1. `VGD_Render_v0.20.0-beta.57_261216.rbz`, SHA-256 `af2156b428516cf8a5b267e7f8aad0d1f494ce2a2562fc71a59fde545aa35e67`, 3.123.367 byte, đóng gói từ `14f189e` bằng `dev/package.py`.
2. `VGD_Render_v0.20.0-beta.57_261216_rbz.zip` (bọc zip vì app đổi đuôi .rbz thành .bin), `VGD_Render_src_0.20.0-beta.57_261216.zip` (mã nguồn).

## 5. Đã xác minh

1. Tự động: toàn bộ test ở mục 3.
2. Thủ công: chưa.
3. Chưa xác minh: chưa thử trên SketchUp thật (beta.28 đến beta.57).

## 6. Thấy nhưng chưa làm, rủi ro

1. Danh sách vật liệu nay chỉ mở được bằng cách bấm lên một vật thể (vì tab Thuộc tính ẩn khi chưa chọn). Nếu anh muốn xem cả danh sách khi chưa chọn gì, em thêm một lối vào.
2. Tab Thuộc tính không tự mở lại khi mở cửa sổ lần sau (luôn mở ở tab Môi trường hay tab trước đó).
3. Ở chế độ 360°, khung tỉ lệ trên khung render ẩn đi (ảnh 360° không theo khung).
4. Dòng gợi ý dùng chữ VGD tự viết, không chép chữ của D5.
5. Mục 1 (gộp danh sách Scene) và mục 7 (icon thanh trên) chờ beta.58.
6. Rủi ro cũ còn đó: Alt + V, Alt + L có thể bị menu SketchUp nuốt; test "quay view khi đồng bộ" đôi khi trượt trên CI.
