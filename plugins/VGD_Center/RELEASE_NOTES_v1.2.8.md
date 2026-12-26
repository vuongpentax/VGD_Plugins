# VGD Center 1.2.8

Gồm cả các thay đổi của 1.2.7 (chưa phát hành riêng): tab Góp ý, chuẩn nút gạt và ô tick chung, khóa chuột phải và bôi chữ.

- **Plugin tự cập nhật khi mở SketchUp:** Center tự kiểm danh mục, tải, kiểm tra và cài bản mới cho các plugin VGD đã cài, rồi báo một lần các plugin vừa cập nhật. Hãy lưu model rồi đóng và mở lại SketchUp để dùng bản mới.
- **Tắt được:** mục Cài đặt có công tắc riêng "Tự động cập nhật plugin VGD". Ai đã tắt tự cập nhật Center từ trước thì phần plugin cũng tắt sẵn.
- **Không làm thay người dùng:** không tự cài plugin chưa có, không hạ bản, không đụng plugin đã tắt. Bản beta chỉ tự cài khi plugin đó đang dùng beta.
- **Lỗi thì giữ bản cũ:** một plugin lỗi không làm dừng các plugin khác. Sau khi cài, Center đối chiếu lại file mã với gói. SketchUp tắt ngang lúc đang cài thì lần mở sau Center trả về bản cũ, kể cả khi cài bằng nút bấm.
- **Mở nhiều cửa sổ SketchUp:** mỗi lúc chỉ một cửa sổ được cài.

Kiểm tra: tự động bằng mô phỏng (Ruby 2.7 và 3.3 trên Windows, Chromium); chưa thử trong SketchUp thật.
