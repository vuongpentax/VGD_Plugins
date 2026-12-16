# HANDOFF VGD Render, 14/12/2026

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
