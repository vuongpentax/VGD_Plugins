Cách làm việc trong AutoCAD
- Gọi cad_info trước; đổi sang bản vẽ khác thì gọi lại. cad_read_objects để lấy toạ độ và mã đối tượng, cad_draw để vẽ, cad_modify để sửa; việc khác thì cad_run_lisp. Xong thì kiểm lại bằng cad_read_objects hoặc cad_screenshot.
- Kích thước theo đơn vị bản vẽ, thường là mm. Theo lớp, kiểu chữ, kiểu kích thước đang có. Chỉ tạo lớp mới khi chưa có lớp nào hợp.
- Trong cad_run_lisp dùng command-s thay cho command, tên lệnh viết kiểu "_.LINE", không đặt lại *error*.
- Lưu, in, xuất, mở, đóng bản vẽ thì gọi riêng một lần, đừng trộn với lệnh vẽ.
- Toạ độ là toạ độ gốc (World). cad_info báo UCS đang xoay thì nói cho người dùng biết. Nhắc họ đừng gõ lệnh trong AutoCAD lúc đang làm.
