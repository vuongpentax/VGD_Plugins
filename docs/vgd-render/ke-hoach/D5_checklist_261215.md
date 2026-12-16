# Checklist tính năng D5 Render so với VGD Render (15/12/2026)

So với VGD Render 0.20.0-beta.43 (nhánh `claude/vgd-render-dev`, 70d2674).

## Nguồn em đọc

Tính năng D5 lấy từ các trang chính thức sau, đọc ngày 15/12/2026:

1. Trang tính năng: https://www.d5render.com/features
2. Tài liệu D5:
   - https://docs.d5render.com/getting-started/d5-workflow/interface-shortcuts-camera
   - https://docs.d5render.com/getting-started/d5-workflow/image-animation-output
   - https://docs.d5render.com/user-guide/material
   - https://docs.d5render.com/user-guide/widget/how-to-use-advanced-camera-tool-beta-widget
3. Ghi chú phát hành trên diễn đàn D5:
   - What's new 2.6 (camera theo scene có tỉ lệ khung)
   - What's new 2.10 (path tracing)

Phần VGD Render em đối chiếu từ code và README trên nhánh.

## Các chữ dùng trong bảng

- **Có:** đã làm. Số beta ghi khi em chắc chắn; không chắc số thì chỉ ghi "có".
- **Một phần:** đã làm được một phần, chưa bằng D5.
- **Thiếu:** chưa làm, làm được bằng three.js trong cửa sổ plugin.
- **Ngoài tầm:** cần máy chủ AI, kính VR, dịch vụ đám mây hoặc nhân render riêng, nên khó làm trong plugin SketchUp.

## Những chỗ chưa chắc

1. Trang tài liệu D5 tả sơ sài. Mục phím tắt để trống; trang camera nói "nhiều thông số khác" mà không kể tên.
2. Danh sách tỉ lệ khung 16:9, 3:2, 4:3, 1:1 và khung dọc em lấy từ trang Advanced Camera. Không chắc camera của scene thường cũng dùng đúng danh sách đó.
3. Trang tài liệu D5 không nhắc khử nhiễu (denoise) cho path tracing. Ghi chú bản 2.10 chỉ nói số mẫu (SPP), độ chính xác GI và số lần dội phản chiếu. Nên mục khử nhiễu là việc anh yêu cầu, em không đọc được từ tài liệu D5.

## 1. Camera và góc nhìn (Scene)

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Danh sách scene, bấm để vào camera của scene | Có, beta.6 | Cột trái Góc nhìn: Scene SketchUp và góc nhìn lưu trong model |
| **Tỉ lệ khung hình riêng cho từng scene, khung xem hiện đúng tỉ lệ** (bản 2.6) | **Thiếu** | Tỉ lệ hiện chỉ có ở bảng Ảnh, dùng chung cho mọi góc. **Làm ở beta.45** |
| Góc mở hoặc tiêu cự lưu theo scene | Có | Mỗi góc nhìn lưu góc mở |
| 2 điểm tụ | Có | Lưu theo góc nhìn |
| Phơi sáng | Một phần | Có ±3 EV nhưng dùng chung, không lưu theo scene |
| Tự chỉnh phơi sáng (auto exposure) | Thiếu | |
| Mặt cắt gần của camera (clipping) | Một phần | Có 0–20 m, dùng chung, không lưu theo scene |
| Độ sâu trường ảnh (DOF) | Một phần | Có, nhưng dùng chung, không lưu theo scene |
| Xoay ngang camera (roll) | Thiếu | |
| Chiếu song song (orthographic, mặt bằng, mặt đứng) | Thiếu | |
| Chế độ hiển thị: có sáng, khung dây, đất sét (clay) | Thiếu | Chỉ có mức chất lượng Thấp / Vừa / Cao |
| Đi bộ (Walk): va chạm, lên bậc | Có | |
| Advanced Camera: camera riêng, xem trước trong ô nhỏ (PiP) | Thiếu | |
| Phím tắt tự đặt | Thiếu | Có phím cố định Shift + H, ~, M, 1–4, F8, P, W A S D Q E |

## 2. Vật liệu

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Mẫu vật liệu (D5 có 10 mẫu) | Có, beta.7–11 | 7 mẫu: Chung, Kính, Kim loại, Nước, Vải, Phát sáng, Lá cây |
| Bộ ảnh PBR: màu, Normal, độ nhám, kim loại, AO, phát sáng, độ đục | Có | Có nút Chọn bộ ảnh, tự nhận ô theo tên file |
| Trải ảnh UV: cỡ, xoay, dời | Có | |
| Triplanar, UV riêng cho từng ảnh, đảo ảnh, chỉnh màu ảnh | Thiếu | |
| Tự tạo Normal từ ảnh màu | Thiếu | |
| Gồ ghề thật (displacement) | Một phần | Có ô Độ gồ ghề; chưa có Tessellation hay Height Field |
| Sơn xe hai lớp, xuyên sáng (SSS), cỏ, nước chảy, video trên mặt | Thiếu | |
| Xáo UV cho bớt lặp (UV Randomizer) | Thiếu | |
| Decal (biển hiệu, vết bẩn dán lên mặt) | Thiếu | |
| Lưu vật liệu vào thư viện riêng trên máy | Thiếu | Hiện chỉ có Yêu thích, beta.35 |
| Ghi lại vào vật liệu SketchUp | Có, beta.9 | D5 không có; giữ theo ý anh |
| Thư viện vật liệu | Có, beta.10 | Poly Haven và ambientCG, CC0 |

## 3. Ánh sáng

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Đèn điểm, rọi, mảng | Có, GĐ3 (beta.12–15) | |
| Đèn dải | Có, beta.29 | |
| Đèn đĩa, đèn sân khấu, máy chiếu | Thiếu | |
| File IES | Thiếu | |
| Lấy đèn có sẵn trong SketchUp (Light Sync) | Thiếu | Đèn VGD là component riêng, có công cụ Đặt đèn trong SketchUp |
| Ánh sáng thể tích (tia nắng xuyên sương) | Thiếu | |
| Ánh sáng hắt (GI) | Có, beta.39 | Mức Cao, cùng AO |
| Path tracing | Có, beta.41 | Chỉ khi xuất ảnh, 64–1024 mẫu |
| **Khử nhiễu path tracing** | **Thiếu** | **Làm ở beta.44** (anh yêu cầu) |
| Cộng dồn mẫu ngay trên khung xem | Một phần | Cộng dồn chỉ có khi xuất (beta.40) |

## 4. Môi trường

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Mặt trời theo vị trí, ngày giờ | Có, GĐ3 | Theo SketchUp hoặc tự chỉnh; hướng Bắc chưa thử chắc |
| Bầu trời mẫu, HDRI riêng, xoay HDRI | Có | |
| Sương mù | Một phần | Sương theo tầm nhìn; chưa có sương mô phỏng chảy quanh vật |
| Thời tiết: mây, gió, mưa, tuyết | Thiếu | |
| Trời đêm: trăng, sao, Ngân Hà | Thiếu | |
| Biển: sóng, bọt | Thiếu | Có mẫu vật liệu Nước |
| Cây đổi màu theo mùa | Thiếu | |
| Nền phông xa (backdrop) | Thiếu | |

## 5. Hiệu ứng (hậu kỳ)

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| AO, bloom, phản chiếu màn hình, DOF, tối viền | Có, GĐ4 (beta.16–19) | |
| Chỉnh màu: tương phản, bão hòa, nhiệt độ màu, độ nét | Có | |
| Đường cong tông màu, LUT .cube | Thiếu | |
| Lóa ống kính, lệch màu viền | Thiếu | |
| Viền nét (outline) | Thiếu | |
| Mờ chuyển động (motion blur) | Thiếu | |
| Hệ màu ACEScg | Một phần | Có tone mapping ACES, không có lựa chọn hệ màu |

## 6. Xuất ảnh, video, hàng chờ

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Ảnh độ phân giải cao | Có, beta.20 | Tới 8K; D5 tới 16K |
| Ảnh nền trong suốt | Thiếu | |
| Ảnh kênh: Material ID, AO, Z-depth | Có, beta.21 | Thêm kênh đối tượng; thiếu kênh AI và kênh Normal |
| Video 4K | Một phần, beta.22, beta.28 | MP4 bay qua các góc nhìn; thiếu AVI và chuỗi ảnh khung |
| Mẫu chuyển động camera: xoay quanh, lia | Thiếu | Video chỉ bay giữa các góc nhìn đã lưu |
| Ảnh 360° | Có, beta.23 | |
| Tour 360, VR, XR | Ngoài tầm | |
| Hàng chờ render | Có, beta.30, beta.33, beta.43 | Lưu trong model, theo file đang mở |
| Chọn nhiều scene đưa vào hàng chờ, sửa hàng loạt cỡ, định dạng, kênh | Thiếu | Hiện thêm từng việc |
| Diễn hoạt lắp ráp (Phasing) | Có | Ở chế độ Sơ đồ lắp ráp (từ VGD Diagram) |
| Người, xe đi theo đường (Path Animation) | Thiếu | |

## 7. Thư viện, rải, cảnh

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| Thư viện mô hình | Có, beta.24 | Poly Haven CC0 |
| Mô hình chuyển động (cây đung đưa, người, xe), hạt (lửa, khói) | Thiếu | |
| Rải trên vùng (Scatter) | Có, beta.25 | |
| Cọ vẽ cây, rải theo đường | Thiếu | |
| Địa hình | Thiếu | |
| Tạo thành phố từ OSM | Thiếu | |
| Yêu thích | Có, beta.35 | Lưu theo máy |
| Cây tài nguyên trong cảnh | Một phần | Cột trái có danh sách đèn và vùng rải; chưa có cây theo nhóm / layer |
| Mặt cắt, hộp cắt (Section) | Thiếu | |

## 8. Đồng bộ với SketchUp

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| LiveSync (sửa model là cập nhật ngay) | Có, GĐ1 | |
| Đồng bộ góc nhìn | Có | Sửa lag ở beta.36 |
| Chọn đối tượng hai chiều | Có, beta.31, beta.34, beta.42 | D5 không có |
| Đọc vật liệu SketchUp | Có | |
| Giữ cấu trúc nhóm, layer | Có | Dùng cho Phasing |

## 9. AI và dịch vụ

| Tính năng D5 | VGD Render | Ghi chú |
|---|---|---|
| AI Enhancer, Style Transfer, Inpainting, Material Snap, khớp bầu trời, tạo mô hình bằng AI | Ngoài tầm | Cần máy chủ AI |
| D5 Studio (đám mây), Teams | Ngoài tầm | |
| Siêu phân giải DLSS, XeSS | Ngoài tầm | Cần quyền gọi card đồ họa, trình duyệt trong SketchUp không có |

## Gợi ý thứ tự làm tiếp

Làm sau beta.44 và beta.45. Anh chọn nghe:

1. Lưu theo scene luôn phơi sáng, DOF, mặt cắt gần, đi cùng beta.45.
2. Chọn nhiều scene đưa vào hàng chờ và sửa hàng loạt.
3. Ảnh nền trong suốt.
4. Chế độ hiển thị đất sét / khung dây và chiếu song song.
5. Mẫu camera video: xoay quanh, lia.
6. LUT .cube, lóa ống kính, outline.
7. Đèn IES, đèn đĩa.
8. Mặt cắt / hộp cắt.
9. Trời đêm, mây, mưa.
10. Decal, triplanar, UV Randomizer.
