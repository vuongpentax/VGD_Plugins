# VGD Diagram — Roadmap giao diện kiểu editor video

Trạng thái: **đang chờ mẫu tham khảo từ chủ dự án** trước khi dựng bố cục (Đợt 1). Lỗi khung view đã sửa ở 0.17.0-beta.2.

## Quyết định đã chốt (chủ dự án)

- Làm **kiểu phần mềm dựng video**, **từng đợt**, mỗi đợt gửi RBZ để thử.
- **Xem trước giữ trong cửa sổ plugin** (three.js trong `UI::HtmlDialog`). Không phát animation trên khung nhìn chính của SketchUp, không di chuyển đối tượng thật: plugin vẫn chỉ đọc model (chỉ ghi thuộc tính `VGD_Diagram` khi bấm Lưu).
- Cần tinh chỉnh được: **cỡ chữ** (nhãn, chú thích, tiêu đề bước), **sắp xếp nhãn**, **thời gian riêng từng bước**, **camera theo từng bước**, cùng mọi thông số đã có (màu, kiểu vẽ, guide, tốc độ, tỉ lệ, chất lượng).
- Chủ dự án sẽ gửi thêm **mẫu tham khảo**; đưa vào mục "Mẫu tham khảo" bên dưới rồi mới chốt bố cục.

## Vấn đề của bố cục hiện tại (0.17.0)

- Cột phải xếp chồng dọc: khung 3D, thanh Tách rời, ô chọn, nút Xuất, rồi mục Tùy chọn xuất dài. Mở Tùy chọn thì khung 3D bị ép còn khoảng 180 px (ở cửa sổ 980 × 680), không còn chỗ để xem trước khi chỉnh.
- Mọi thông số nằm chung một mục gập, không phân nhóm theo việc đang làm (khung hình, hình thức, nhãn, thời gian, xuất).
- Chưa có thanh phát / tua cho bước lắp; chưa có nơi nhìn toàn bộ các bước theo thời gian.

## Phác bố cục đề xuất (Đợt 1 và 2)

```
┌────────────────────────────────────────────────────────────────┐
│ VGD Diagram                                              [☾]  │
├──────────────┬───────────────────────────────┬─────────────────┤
│ DANH SÁCH    │ XEM TRƯỚC (đúng khung xuất)   │ THUỘC TÍNH      │
│ [Cây|Thứ tự] │   ┌─────────────────────┐     │ [Khung][Hình]   │
│ cấu kiện     │   │   mô hình 3D        │     │ [Nhãn][Guide]   │
│ và bước      │   │   nhãn, guide       │     │ [Tốc độ][Xuất]  │
│              │   └─────────────────────┘     │ ô chỉnh theo    │
│ [Lưu thứ tự] │  ⏮ ▶ ⏭  0:03 / 0:07   Tách ▓░ │ thẻ đang chọn   │
├──────────────┴───────────────────────────────┴─────────────────┤
│ TIMELINE (Đợt 2): [Bước 1][Bước 2   ][Bước 3]  ▲ đầu phát     │
└────────────────────────────────────────────────────────────────┘
```

- **Xem trước** vẽ đúng trong ô khung xuất (cùng tỉ lệ, cùng góc), thay vì khung 3D tự do có thêm một ô viền: nhìn gì xuất đó.
- **Thuộc tính** chia thẻ theo việc đang làm; mỗi thẻ ngắn, không cuộn dài.
- **Danh sách** (Cây, Thứ tự lắp) giữ như hiện nay, chuyển sang cột trái.
- Chân trang chỉ giữ dòng trạng thái.

### Chỗ đặt các điều khiển hiện có

| Điều khiển hiện nay | Chỗ mới |
| --- | --- |
| Số trên mô hình (công tắc, kiểu) | Thuộc tính → Nhãn |
| Khung xuất (công tắc, tỉ lệ) | Thuộc tính → Khung; công tắc nhanh ở góc xem trước |
| Tách rời, Cụm, Hướng tách, Góc nhìn, Khoảng cách | Dưới xem trước (thanh phát) và Thuộc tính → Hình |
| Phát lắp ráp, Đặt lại | Thanh phát dưới xem trước |
| Bảng màu, Kiểu vẽ, màu riêng, nền trong suốt | Thuộc tính → Hình |
| Guide | Thuộc tính → Guide |
| Tốc độ, nối bước, mũi tên | Thuộc tính → Tốc độ |
| Chất lượng video, kích thước, khung/giây, bitrate | Thuộc tính → Xuất |
| Nút Xuất SVG, Ảnh, Video | Thuộc tính → Xuất (và nút nhanh trên đầu) |

## Các đợt

1. **Đợt 1: bố cục và xem trước.** Ba vùng (Danh sách, Xem trước, Thuộc tính), xem trước vẽ trong ô khung xuất, thanh phát, thẻ Thuộc tính, lưu trạng thái bố cục (kích thước vùng, thẻ đang mở). Giữ nguyên toàn bộ hành vi và cài đặt hiện có.
2. **Đợt 2: timeline.** Mỗi bước là một khối trên trục thời gian, đầu phát kéo tua được, bấm khối để chọn bước; hiện tổng thời lượng.
3. **Đợt 3: cỡ chữ, sắp xếp nhãn, thời gian riêng từng bước.** Cỡ chữ tách riêng cho nhãn, chú thích bước, dòng "Lắp ráp hoàn chỉnh"; nhãn dạt trái / phải / tự chia, độ dày đường nối, kéo nhãn tới chỗ mong muốn; kéo mép khối trên timeline để đổi thời gian bay và nghỉ của từng bước.
4. **Đợt 4: camera theo từng bước.** Mỗi bước có thể có góc nhìn / phóng to riêng (camera đổi giữa video).

## Quyết định còn mở

- **Nơi lưu thông số riêng từng bước** (Đợt 3 và 4): trong thuộc tính `VGD_Diagram` của đối tượng (theo model, bấm Lưu mới ghi) hay chỉ trong cài đặt trình duyệt của hộp thoại (theo máy, không theo model). Nghiêng về thuộc tính `VGD_Diagram`, vì khác máy mở cùng model vẫn ra cùng video; cần chủ dự án duyệt.
- **Cỡ cửa sổ tối thiểu.** Ba cột cần rộng hơn 720 px. Đề xuất: ở cửa sổ hẹp, cột Thuộc tính thu thành ngăn kéo hoặc thẻ; hoặc nâng tối thiểu (hiện 720 × 560, `Dialog.show`). Cần chọn.
- **Xem trước trong ô khung xuất** đổi cách vẽ khung 3D (camera, kích thước vẽ, vị trí nhãn và guide); cần thử kỹ ở nhiều tỉ lệ.

## Rủi ro và việc chưa xác minh

- Mọi bố cục và hiệu năng chỉ thử bằng Chromium; **chưa thử trong `UI::HtmlDialog` thật** (kéo thả, đổi cỡ cửa sổ, WebCodecs, tốc độ dựng video cỡ lớn).
- Thay đổi lớn một lúc dễ phát sinh lỗi; vì vậy chia đợt, mỗi đợt kèm test giao diện (`dev/test_ui.cjs`) và ảnh chụp bố cục ở 720 × 560, 980 × 680, 1280 × 800.
- Không dùng framework giao diện mới: tiếp tục HTML / CSS / JavaScript thuần theo `shared/HUONG_DAN_THEME.md`.

## Mẫu tham khảo

(Chờ chủ dự án gửi. Ghi chú từng mẫu: lấy gì làm chuẩn, bỏ gì.)

## Nhật ký

- 0.17.0-beta.2: sửa lỗi khung 3D bị kéo giãn và lệch ô khung khi mở Tùy chọn xuất hoặc đổi cỡ cửa sổ (nguyên nhân: bộ vẽ chỉ được đặt lại khi cửa sổ đổi cỡ, không khi khung 3D đổi cỡ; nay theo dõi bằng `ResizeObserver`).
