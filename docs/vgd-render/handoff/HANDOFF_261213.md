# HANDOFF VGD Render, 13/12/2026 (đêm)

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
