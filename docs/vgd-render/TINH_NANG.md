# VGD Render 0.20.0-beta.57: các tính năng đã có

Ngày 17/12/2026. Tổng hợp từ README, CLAUDE.md và các bản bàn giao của plugin (đã gộp vào `main` qua PR 56 và PR 58).
**Tất cả đều đã qua test tự động (Chromium giả lập + Ruby giả lập SketchUp). Chưa tính năng nào từ beta.28 đến beta.57 được thử trong SketchUp thật.** Chưa phát hành, chưa có trong VGD Center.

## 1. Hai chế độ trong một cửa sổ
- Mở cửa sổ là **Render** chiếm cả cửa sổ (như D5); nút **Render | Sơ đồ lắp ráp** ở thanh tiêu đề. Nhớ chế độ lần trước.
- **Sơ đồ lắp ráp** (từ VGD Diagram cũ): cây cấu kiện, số thứ tự lắp theo timeline, timeline chuyển động nhiều làn, scene, shot, camera, nhiều clip, xuất SVG / CSV / ảnh / video.
- Dữ liệu lưu trong model ở mục `VGD_Render` (không đọc dữ liệu của Diagram cũ).

## 2. Đưa model vào Render
- Đọc **toàn bộ model đang thấy** (không cần chọn), vật liệu và texture SketchUp, cấu kiện giống nhau vẽ chung cho nhẹ.
- **Đọc từng lượt** (0,05 giây rồi nhường SketchUp) nên không đứng hình; màn chờ logo VGD, thanh tiến trình, nút Hủy.
- **LiveSync:** sửa trong SketchUp thì khoảng 0,4 giây sau khung render cập nhật, chỉ gửi phần đổi. Nút bật/tắt; **Đồng bộ góc nhìn** theo camera SketchUp (tối đa 60 lần mỗi giây, quay view vẽ nhẹ).
- Mở file .skp khác thì khung bỏ model cũ và chờ bạn bấm **Nhập model**.
- Toolbar VGD RND: Render, Đồng bộ, LiveSync, Đồng bộ góc nhìn, Đặt đèn.

## 3. Điều hướng và camera (theo D5)
- Chuột: kéo trái xoay quanh điểm dưới con trỏ, giữ con lăn kéo để dời camera, chuột phải nhìn quanh, đúp chuột phóng tới vật.
- Kiểu **Tự do** và **Đi bộ** (mắt 1,6 m, va chạm), W A S D Q E, cuộn khi đang đi đổi tốc độ.
- Phím như D5 2.9: Shift ×4, Shift+Space ×2, Alt+V, Z, I, G, L, Alt+L, F9, F2, Shift+H, M, phím ~.
- Camera: phép chiếu 2 điểm tụ, góc mở / tiêu cự mm, tầm mắt, mặt cắt gần, khóa điều hướng, về góc trước.

## 4. Góc nhìn và Scene
- Dùng **Scene của SketchUp** (chỉ đọc) và góc nhìn tự lưu (tối đa 200), mỗi góc có tỉ lệ khung riêng, hiện khung tỉ lệ trên khung xem.
- **Thiết lập theo Scene** (như D5): mỗi scene lưu môi trường và hậu kỳ, bay chuyển cảnh, hàng chờ và video theo từng scene.
- Ảnh thu nhỏ cho góc nhìn và Scene (chỉ trên máy).

## 5. Vật liệu (tab Thuộc tính)
- Bấm lên vật để chọn vật liệu; 7 mẫu: Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây.
- Ảnh PBR (màu, Normal, độ nhám, kim loại, AO, phát sáng, độ đục), tự nhận ô theo tên file, chỉnh cỡ / xoay / dời. Ảnh lưu trong model.
- Thiết lập vật liệu lưu trong Render (hoàn tác bằng Ctrl+Z). Nút **Ghi vào vật liệu SketchUp** là chỗ duy nhất sửa vật liệu SketchUp (giữ theo ý bạn).
- **Chọn đối tượng** SketchUp (nhóm / component, chọn nhiều), xem thông tin, nút Chọn trong SketchUp; chọn **hai chiều** (chọn trong SketchUp thì khung render chọn theo).

## 6. Ánh sáng và môi trường
- **Mặt trời** theo cửa sổ Shadows của SketchUp hoặc tự chỉnh tháng, ngày, giờ, độ sáng.
- **Bầu trời:** Phòng chụp, Trời quang, Chiều tà, U ám, ảnh HDRI; xoay, độ sáng, làm nền; **sương mù**.
- **Đèn:** điểm, rọi, mảng, **dải** (phím 1 đến 4); đặt bằng bấm lên mặt trong khung hoặc công cụ **Đặt đèn** trong SketchUp; công suất lm, nhiệt độ màu K, góc chiếu, độ mềm. Đèn là component trong model.
- Bóng đổ mềm và rõ, theo mét.

## 7. Hiệu ứng (tab Hiệu ứng, như D5 2.9)
- Phơi sáng (vùng sáng, vùng tối), **Tự phơi sáng**, chỉnh màu (tương phản, bão hòa, cân bằng trắng K + Tint, độ nét), Bloom, **Lóa ống kính**, Tối viền, **Lệch màu viền**.
- Nâng cao: AO, ánh sáng hắt trong phòng, phản chiếu SSR, khử răng cưa SMAA, độ sâu trường ảnh (lấy nét giữa khung).
- Mức hiển thị **Thấp / Vừa / Cao** (Thấp không chạy hậu kỳ). Hiệu ứng mặc định tắt.

## 8. Xuất ảnh, 360°, video
- Ảnh PNG / JPG tới 8K (vẽ từng mảnh rồi ghép), tỉ lệ 16:9, 3:2, 4:3, 1:1, 9:16 hoặc theo khung; khử răng cưa cộng dồn tới 64 khung.
- **Path tracing** khi xuất ảnh (thư viện MIT): có Hủy, thanh tiến trình, **dừng sớm** khi đủ mịn, **khử nhiễu** Tắt / Nhẹ / Mạnh.
- **Ảnh kênh** kèm ảnh chính: độ sâu, vùng vật liệu, vùng đối tượng, AO.
- **Ảnh 360°** (nút riêng).
- **Video MP4** bay qua các góc nhìn hoặc Scene, 720p đến 4K; máy không mã hóa H.264 được thì **dùng ffmpeg đi kèm** (Windows và macOS).
- **Hàng chờ render:** thêm ảnh / 360° / video, chạy lần lượt; lưu trong model, mở lại file vẫn còn.
- Dấu đèn, viền chọn không lọt vào ảnh xuất.

## 9. Thư viện và mô hình (CC0, cần mạng)
- Vật liệu (Poly Haven, ambientCG), HDRI, mô hình glTF; ảnh tải về lưu trên máy (`%APPDATA%\VGD\RenderLibrary`).
- **Yêu thích** (sao) cho cả ba loại, dùng chung mọi model.
- Mô hình đặt bằng bấm lên mặt trong khung; trong SketchUp chỉ có hộp thay thế nhẹ.
- **Rải mô hình** trên vùng (cây, cỏ, đá): tối đa 6 loại, mật độ, cỡ, xoay ngẫu nhiên; SketchUp chỉ lưu thiết lập.

## 10. Giao diện (theo D5 2.9, màu và icon VGD)
- Thanh trên: Menu, Nhập model, LiveSync, Thư viện, thêm đèn, Rải, Ảnh / 360° / Video, Hàng chờ.
- Cột trái tab **Scene / Đối tượng**; cột phải **Môi trường / Hiệu ứng / Thuộc tính / Xuất**; Thư viện nổi trên khung.
- Kéo đổi cỡ các thanh (nhớ cỡ, bấm đúp về mặc định); dòng gợi ý phím (tắt được ở Menu).

## 11. Điều cần biết trước khi dùng thật
- Chưa thử SketchUp thật, chưa đo tốc độ trên card đồ họa thật (máy bạn RTX 3060).
- Thư viện tải mạng chưa gọi thử máy chủ thật từ máy làm việc.
- Video 4K / 60 khung có thể bị từ chối nếu không có ffmpeg; cần SketchUp 2024 trở lên cho mã hóa trong cửa sổ.
- Alt+V, Alt+L có thể bị menu SketchUp nuốt. Chưa có bản dành cho macOS biểu tượng PDF.

## 12. Kế hoạch còn lại (theo kế hoạch D5 2.9 của duet)
- Beta.58: gộp danh sách Scene, icon thanh trên.
- Đợt B, C, D của kế hoạch: chờ bạn thử rồi báo ổn định (chi tiết trong `docs/vgd-render/ke-hoach/`).
- Phát hành: chưa; chỉ làm khi bạn yêu cầu.

## 13. Tài liệu gốc
- Kế hoạch và so sánh D5 (5 file): `docs/vgd-render/ke-hoach/`.
- Bản bàn giao từng bản beta (gộp một file): `docs/vgd-render/LICH_SU_BAN_GIAO.md`.
