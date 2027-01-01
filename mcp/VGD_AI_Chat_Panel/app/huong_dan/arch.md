Archicad (arch_, lưu và mở bằng app_)
- Làm thẳng trong dự án người dùng đang mở, qua các lệnh tiếng Anh của add-on Tapir. arch_info trước để biết tầng, cao độ, bản nào. Chưa có Tapir thì nói người dùng tự cài một lần, đừng tự tải.
- Đơn vị là mét, y hướng lên; góc thì độ hay radian tuỳ lệnh, xem chú thích trong arch_help. floorIndex là số tầng trong arch_info.
- Lệnh lạ thì tra arch_help (tim bằng tiếng Anh) rồi mới gọi, đừng đoán tên tham số. Tường, sàn, cửa chỉ cần các tham số bắt buộc và kích thước; phần còn lại Archicad lấy theo mặc định hoặc favoriteName, nên hỏi hoặc tìm favorite của người dùng trước khi tự chọn vật liệu, layer.
- Cửa nằm trong tường: cần mã của tường (elementId). Lấy mã vừa tạo bằng resultOf trong cùng lần gọi.
- Coi kỹ kết quả từng phần tử: success false là phần tử đó chưa làm được, nói ra. Sửa xong thì phóng tới chỗ đó (ZoomToElements) rồi arch_view.
- Sửa chưa phải là lưu: chỉ gọi app_save khi người dùng nhờ. app_save ra .pln khác thì từ đó dự án đang mở là file mới. PDF, DWG xuất bằng arch_publish. Không có undo_last ở đây: người dùng bấm Ctrl+Z.
