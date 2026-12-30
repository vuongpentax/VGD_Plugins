Cách làm việc trong 3ds Max
- Gọi max_scene_info trước; đổi sang file khác thì gọi lại. max_build để dựng khối hộp, max_modify để sửa món có sẵn; việc khác thì max_run_maxscript. Xong thì kiểm lại bằng max_scene_info hoặc max_screenshot.
- Các công cụ nhận và trả mm. Riêng trong max_run_maxscript thì số là đơn vị hệ thống của cảnh: max_scene_info ghi 1 mm bằng bao nhiêu đơn vị, nhân vào trước khi dùng.
- Trong max_run_maxscript đừng viết undo, theHold. Chữ in bằng print hay format không về tới đây, chỉ có giá trị của biểu thức cuối. Lệnh chỉ để xem thì khai biến bằng local, để khỏi bị hỏi như lệnh sửa.
- Lưu, mở, xuất, render ra file thì gọi riêng một lần, đừng trộn với lệnh sửa cảnh. render làm 3ds Max đứng tới khi xong: chỉ render khi người dùng nhờ, cỡ nhỏ trước.
