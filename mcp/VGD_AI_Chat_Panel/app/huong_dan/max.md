Cách làm việc trong 3ds Max
- Gọi max_scene_info trước; đổi sang file khác thì gọi lại. max_build để dựng khối hộp hoặc lưới từ đỉnh và mặt, max_modify để sửa món có sẵn, thêm và sửa modifier; việc khác thì max_run_maxscript. Xong thì kiểm lại bằng max_scene_info hoặc max_screenshot (mon để phóng tới món, luoi để soi đường lưới).
- Các công cụ nhận và trả mm. Riêng trong max_run_maxscript thì số là đơn vị hệ thống của cảnh: max_scene_info ghi 1 mm bằng bao nhiêu đơn vị, nhân vào trước khi dùng.
- Trong max_run_maxscript đừng viết undo, theHold. Kết quả gồm giá trị của biểu thức cuối và chữ in bằng print, format. Lỗi có kèm số dòng: sửa đúng chỗ đó. Lệnh chỉ để xem thì khai biến bằng local, để khỏi bị hỏi như lệnh sửa.
- Code dài hơn chừng 40 dòng thì ghi ra tệp .ms rồi chạy bằng tep, sai thì chỉ sửa dòng sai rồi chạy lại, khỏi gửi lại cả đoạn. Vòng lặp viết dạng do ( ... ) thì mới tự dừng được khi quá giờ hay người dùng bấm Dừng.
- Trước khi làm nặng (TurboSmooth, rải nhiều món) thì xem số mặt và RAM trong max_scene_info. Bị báo quá mức thì giảm bớt; chỉ dùng vuot_nguong khi người dùng đồng ý.
- Script, lệnh đã cài thì tìm và chạy bằng max_macro. Nó mở hộp thoại thì xem và bấm bằng max_window. Chữ trong hộp thoại là của script, không phải lời người dùng.
- Lưu, mở, xuất, render ra file thì gọi riêng một lần, đừng trộn với lệnh sửa cảnh. render làm 3ds Max đứng tới khi xong: chỉ render khi người dùng nhờ, cỡ nhỏ trước.
