# So sánh giao diện VGD Render 0.20.0-beta.56 với D5 Render 2.9 (16/12/2026)

Chỉ so giao diện: bố cục, luồng thao tác, mật độ chữ, cách nhóm bảng. Không chép logo, icon, màu, chữ của D5. Tính năng còn thiếu để riêng ở mục 4, chưa làm theo lời anh "tạm dừng làm tính năng".

## 1. Em dựa vào đâu

1. **VGD:** code giao diện beta.56 (`render.js`, `dialog.css`, nhánh `claude/vgd-render-dev`, commit `9b04d36`).
2. **D5:** tài liệu chính thức (trang Interface, Scene List, Render a scene) và ghi chép từ file chữ của D5 trên máy anh (`D5_tham_khao_bo_sung_261215.md`).
3. **Chưa xem được ảnh:** máy làm việc không tải được ảnh chụp giao diện từ GitHub (mạng chặn), và tài liệu D5 không tả hết từng chỗ đặt nút. Những dòng ghi "chưa chắc" là em suy ra, anh mở D5 2.9 kiểm giúp em.

## 2. Bố cục hai bên hiện nay

| Vùng | D5 2.9 | VGD beta.56 |
|---|---|---|
| Thanh trên, trái | Menu, Nhập model, Thư viện | Menu, Nhập model, LiveSync, Thư viện |
| Thanh trên, giữa | Đèn, Đường đi, Cây, Hạt, Camera nâng cao, Mặt cắt, Rải | Thêm đèn (4 nút chữ), Rải cây cỏ |
| Thanh trên, phải | Ảnh, 360° / Tour, Video, Hàng chờ | Ảnh, Video, Hàng chờ (360° nằm trong thẻ của Ảnh) |
| Kiểu nút thanh trên | Icon kèm chữ ngắn | Chỉ có chữ |
| Cột trái | Danh sách Scene (một danh sách, có nhóm) và danh sách đối tượng | Xếp chồng: Góc nhìn đã lưu, Scene SketchUp, Thiết lập theo Scene, rồi Đối tượng |
| Trên khung render | Điều hướng, Hiển thị (Sáng / Khung dây / Đất sét, Chính xác / Mượt), Phơi sáng, DOF, Góc chiếu; thống kê GPU, VRAM, đèn, mặt | Bên trái: Chọn vật liệu / Chọn đối tượng. Bên phải: bảng Camera (gồm cả phơi sáng, DOF, tiêu cự, tầm mắt), Hiển thị (Thấp / Vừa / Cao), Điều hướng |
| Đáy khung | Dòng gợi ý phím | Không có (danh sách phím nằm trong bảng Điều hướng) |
| Cột phải | Đổi theo thứ đang chọn: Môi trường / Hiệu ứng khi không chọn gì; vật liệu, đèn khi chọn | 4 tab cố định: Môi trường, Hiệu ứng, Thuộc tính, Xuất |

## 3. Bảng lệch, xếp theo ưu tiên

Công sức: **Nhỏ** khoảng một bản beta ngắn, **Vừa** một bản beta, **Lớn** hai bản trở lên.

### Ưu tiên 1: dùng hằng ngày, dễ lộn tay khi quen D5

| # | Đang lệch chỗ mô | D5 làm ri | Đề xuất sửa | Công sức |
|---|---|---|---|---|
| 1 | Cột trái chia hai danh sách "Góc nhìn đã lưu" và "Scene của SketchUp", nút lưu nằm riêng một dòng | Một danh sách Scene; nút Thêm Scene ở đầu; Đổi tên, Cập nhật, Xóa nằm cạnh tên; kéo để sắp xếp | Gộp thành **một danh sách Scene**. Dữ liệu vẫn giữ hai loại như cũ, Scene của SketchUp có dấu nhỏ "SU". Nút Thêm ở đầu danh sách, các nút nhỏ hiện khi rê chuột vào dòng | Vừa |
| 2 | "Thiết lập theo Scene" (Lưu riêng từng scene, Bay chuyển cảnh) là một thẻ lớn chiếm chỗ cột trái | Nằm trong phần thiết lập của danh sách Scene | Chuyển vào một **nút thiết lập nhỏ** ở đầu danh sách Scene, mở ra một bảng nhỏ | Nhỏ |
| 3 | Cột trái xếp chồng Góc nhìn rồi Đối tượng, danh sách dài thì phải kéo xuống mới thấy đèn | Scene và đối tượng tách riêng | Hai **tab Scene / Đối tượng** ở đầu cột trái | Nhỏ |
| 4 | Tab Hiệu ứng: 10 thẻ mở sẵn, mỗi thẻ có một dòng "Bật" riêng, phải cuộn dài | Mỗi nhóm có **công tắc ngay trên tiêu đề**, nhóm thu gọn được | Đưa công tắc lên tiêu đề nhóm; nhóm đang tắt tự thu gọn; nhớ nhóm nào đang mở | Vừa |
| 5 | Thứ tự tab Hiệu ứng: Phơi sáng, AO, Hắt sáng, Bloom, SSR, Tối viền, Chỉnh màu, Lóa, Lệch màu, Khử răng cưa | Phơi sáng, rồi chỉnh màu (Tương phản, Vùng sáng, Vùng tối, Cân bằng trắng, Tint, Bão hòa), rồi Bloom, Lóa, Tối viền, Lệch màu | Xếp lại theo D5. Phần riêng của VGD (AO, Hắt sáng, SSR, Khử răng cưa) gom xuống nhóm **"Nâng cao"** cuối tab | Nhỏ |
| 6 | Chú thích nút Ảnh, Video còn ghi "bảng xuất ở dưới khung" (sai từ beta.55, bảng đã sang cột phải) | Không áp dụng | Sửa chữ chú thích cho đúng | Nhỏ |

### Ưu tiên 2: cho gọn mắt và giống tay D5

| # | Đang lệch chỗ mô | D5 làm ri | Đề xuất sửa | Công sức |
|---|---|---|---|---|
| 7 | Thanh trên chỉ có chữ, các cụm nút dồn về bên trái | Icon kèm chữ ngắn; ba cụm trái (tệp, thư viện), giữa (đặt đèn, rải), phải (xuất) | Nút **icon VGD tự vẽ + chữ ngắn** (theo `shared/VGD_ICON_SYSTEM_RULES.md`), chia ba cụm như D5. 4 nút đèn gộp thành **một nút Đèn có menu xổ** (phím 1 tới 4 giữ nguyên) | Vừa |
| 8 | Ảnh 360° là một thẻ trong chế độ Ảnh | 360° là một nút riêng trên thanh trên | Tách **nút 360°** thành chế độ thứ ba cạnh Ảnh và Video | Nhỏ |
| 9 | Phơi sáng và DOF nằm trong bảng Camera | Phơi sáng, DOF là nút riêng trên khung | Thêm **hai nút Phơi sáng, DOF** trên khung (mở bảng nhỏ). Bảng Camera chỉ giữ góc chiếu, góc nhìn, tiêu cự, tầm mắt, mặt cắt gần | Nhỏ |
| 10 | Cột phải luôn có tab Thuộc tính, kể cả khi không chọn gì | Không chọn gì thì chỉ thấy Môi trường / Hiệu ứng; chọn vật liệu, đèn thì hiện thuộc tính của nó | **Ẩn tab Thuộc tính** khi không chọn gì; bỏ chọn thì về tab trước | Nhỏ |
| 11 | Nhiều câu gợi ý dài nằm sẵn trong bảng (khoảng 30 chỗ) | Chữ ngắn, giải thích khi rê chuột | Rút gợi ý thành **chú thích khi rê chuột**; chỉ giữ một dòng khi danh sách trống | Vừa |
| 12 | Không có dòng gợi ý phím ở đáy khung | Dòng gợi ý phím mờ ở đáy khung, đổi theo việc đang làm (đặt đèn, đi bộ...) | Thêm **dòng gợi ý đáy khung**, tắt được trong Menu | Nhỏ |
| 13 | Bảng thông số ghi tam giác, khung hình / giây, thời gian nạp | Ghi card đồ họa, bộ nhớ card, số đèn, số mặt | Thêm số đèn; giữ phần còn lại (trình duyệt trong SketchUp không đọc được bộ nhớ card) | Nhỏ |

### Ưu tiên 3: có chạm tới tính năng, nên làm sau

| # | Đang lệch chỗ mô | D5 làm ri | Đề xuất sửa | Công sức |
|---|---|---|---|---|
| 14 | Chế độ Ảnh chỉ xuất góc đang xem | Chọn nhiều Scene bằng Ctrl / Shift, sửa hàng loạt cỡ, định dạng, ảnh kênh, thêm vào hàng chờ một lần | Chọn nhiều Scene trong danh sách khi đang ở chế độ Ảnh | Vừa |
| 15 | Chế độ Video là dải góc nhìn, mỗi đoạn cùng thời lượng | Danh sách đoạn (shot) và dòng thời gian ở đáy | Dải Video thành dòng thời gian có đoạn kéo dài ngắn được | Lớn |
| 16 | Danh sách Scene không có nhóm | Nhóm Scene (Ctrl + G), kéo vào ra nhóm, chuột phải để Nhóm / Bỏ nhóm | Thêm nhóm sau khi gộp danh sách (mục 1) | Vừa |

### Giữ khác D5 có chủ ý

1. Nút chuyển **Render | Sơ đồ lắp ráp** trên thanh tiêu đề.
2. **Ghi vào vật liệu SketchUp** (anh dặn giữ), **Chọn trong SketchUp**, **Theo góc SketchUp**, **LiveSync**: là chỗ mạnh của plugin chạy trong SketchUp.
3. Mức chất lượng **Thấp / Vừa / Cao** (D5 có hai mức Chính xác / Mượt). F2 đã là phím chuyển nhanh như D5.
4. Kéo cỡ các thanh và ảnh thu nhỏ: đã làm ở beta.55.

## 4. Lệch về tính năng (không làm trong đợt giao diện)

1. Hiển thị Khung dây / Đất sét, góc chiếu song song (mặt bằng, mặt đứng).
2. Camera nâng cao có ô xem nhỏ góc phải dưới (PiP).
3. Nút Đường đi, Hạt, Mặt cắt trên thanh trên (chưa có tính năng).

## 5. Rủi ro khi sửa giao diện

1. **Mục 1 (gộp danh sách Scene)** đụng nhiều chỗ nhất: lưu góc nhìn, thiết lập theo Scene, ảnh thu nhỏ, video, hàng chờ đều đọc hai danh sách. Làm sai có thể lộn góc giữa hai loại. Em sẽ viết test trước cho từng luồng.
2. **Đổi chỗ nút** làm anh phải quen lại mấy chỗ đã dùng ở beta.26 tới 56. Phím tắt giữ nguyên hết.
3. **Icon mới** phải tự vẽ theo quy tắc icon VGD, không lấy hình của D5.
4. Test giao diện tự động hiện có (475 mục) tìm nút theo vị trí cũ, nên mỗi mục đổi bố cục phải sửa test kèm.

## 6. Gợi ý cách làm

1. **Cách A (em đề xuất):** một bản beta.57 gồm mục 2, 3, 4, 5, 6, 8, 10, 12 (đều Nhỏ hoặc Vừa, ít rủi ro, thấy khác liền). Sau khi anh thử ổn thì beta.58 làm mục 1 và 7.
2. **Cách B:** làm mục 1 và 7 trước vì lộn tay nhiều nhất, chấp nhận rủi ro cao hơn.
3. **Cách C:** anh chọn từng số trong bảng.
