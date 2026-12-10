# VGD Scenes 1.6.3-beta.1

- **Mỗi view một trang:** tab Dàn trang có nút gạt mới (mặc định tắt). Khi bật, mỗi view nằm trên một trang riêng, tự chọn tỷ lệ chuẩn nhỏ nhất vừa khổ giấy; tối đa 20 trang. Khi tắt, mọi thứ hoạt động như trước.
- **Dim tổng trong LayOut:** nút gạt mới ở mục Xuất (mặc định tắt). Mỗi view có dim rộng và cao do LayOut quản lý, sửa được trong LayOut; view ISO không có dim.
- **Chừa lề bốn phía** (trên, dưới, trái, phải) cho khung tên và ký hiệu; view không được đặt vào vùng chừa.
- **Kiểu vẽ viewport:** Vector (mặc định), Hybrid hoặc Raster để giảm dung lượng file `.layout`.

Kiểm tra: tự động bằng mô phỏng và Chromium; chưa thử trong SketchUp và LayOut thật.

- Layout (bản đầu): hộp thoại lớn để dàn scene lên giấy với bảng lề ISO/TCVN hoặc tự nhập, vùng chừa, kéo view, lưu bố cục trong file SketchUp, xuất PDF/LayOut. Giao diện xếp giống LayOut: thanh menu, Default Tray bên phải, Document Setup và Export là hộp thoại, bảng Pages thêm/xóa/đổi thứ tự/đổi tên trang, Cut/Paste view giữa các trang, công cụ Text (có chữ tự động) và Dimension, chữ dưới mỗi view sửa được, dim tự động khi dàn trang (phủ bì hoặc 2 tầng, chỉ dim phần nhìn thấy, tag loại trừ, mức dim tối thiểu), bảng Layers (ẩn/hiện, khóa, thêm, xóa) và chỉnh màu, cỡ cho Text, Dim, chú thích view, công cụ Line và Rectangle. Hiện model 3D trong khung view (song song), chưa thử trong SketchUp/LayOut thật.
