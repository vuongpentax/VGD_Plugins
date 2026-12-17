# VGD Package 0.2.0-beta.7 (bản thử)

- Nút **VGD PKG** trên thanh công cụ (bấm mở, bấm lại đóng).
- **Collect**: gom texture SketchUp, texture nhúng và map phụ Enscape vào thư mục `maps/`, danh sách ghi trong `maps/_vgd_collect.json`.
- Tùy chọn **đổi đường dẫn map Enscape** về `maps/<tên file>` (hoàn tác bằng Ctrl+Z).
- Tùy chọn **xuất `maps.zip`** kèm bản sao file .skp, để gửi sang máy khác.
- Chưa kiểm chứng với Enscape thật và chưa thử trong SketchUp thật: hãy thử trên bản sao model.
- Mới trong beta.4: nút **Tìm & nối lại**: chọn thư mục (ví dụ `maps` vừa giải nén), plugin tìm các map Enscape bị thiếu theo tên file (có tùy chọn tìm cả thư mục con) và đổi đường dẫn sang file tìm thấy (Ctrl+Z được). Dùng ở máy nhận nếu Enscape không đọc đường dẫn tương đối `maps/...`.
- Bảng quét hiển thị thêm các map phụ Enscape (OK / MISSING).
- Mới trong beta.5: công tắc **Chỉ gom đối tượng đang chọn**; **hỏi từng file trùng tên** (ghi đè / đổi tên / giữ file cũ) kèm "áp dụng cho tất cả"; tiến độ trên thanh trạng thái; nút **Nhật ký** (file `maps/_vgd_collect.log`); công tắc **Copy file .skp** vào thư mục gom.
- Mới trong beta.6: **lọc danh sách** (Tất cả / Có / Thiếu / Trong SKP) và **Xuất danh sách (CSV)**; mục **Nâng cao** với *Set path*, *Strip paths*, *Del missing* cho map Enscape (xem trước số lượng, xác nhận, Ctrl+Z được).
- Mới trong beta.7: **giao diện gọn lại theo bố cục script Collect Asset**: cột điều khiển bên trái (Quét, Collect, Tìm map thiếu, Nâng cao), kết quả bên phải, thanh trạng thái và nút Nhật ký ở chân; nút **Tạo zip** riêng cạnh Collect; các công tắc được nhớ giữa các lần mở.
