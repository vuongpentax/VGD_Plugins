# VGD Claude Chat 0.5.1

Đưa plugin vào repo VGD_Plugins, chỉnh theo quy tắc chung và làm cho đỡ tốn token.

Đỡ tốn token:
- Xem model gọn: mỗi đối tượng một dòng, mỗi lần 40 đối tượng, phần đang chọn đứng đầu. Bot xem tiếp được tới hết và lọc được theo tên hoặc tag (trước đây chỉ thấy 100 đối tượng đầu).
- Ảnh khung nhìn mặc định rộng 800 px thay cho 1400; bot tự xin ảnh nét tới 1400 khi cần đọc chữ hoặc soi chi tiết.
- Kết quả lệnh dài thì xem từng phần 8.000 ký tự, không mất phần sau và không phải chạy lại lệnh.
- Claude: nạp sẵn công cụ SketchUp và bỏ năm công cụ khung chat không dùng (gồm việc tự chia cho nhiều bot phụ), vì mô tả của chúng phải gửi kèm mỗi lượt.
- Dưới ô nhập có dòng token của lượt vừa rồi, do chính hãng báo. ChatGPT chưa hiện.
- Chat dài từ 80.000 token thì nhắc mở chat mới. Chỉ nhắc, không tự xoá.
- Nên bấm Chat mới sau khi cài bản này: đoạn chat cũ vẫn giữ hướng dẫn cũ.

Chỉnh theo repo:
- Thanh công cụ VGD CLD hiện ngay lần đầu cài; rê chuột lên nút có thêm dòng giải thích ở thanh trạng thái.
- Icon mới theo bộ icon VGD: bong bóng chat có mắt và ăng ten, thay icon xanh cũ.
- Tải lại code: đang cài công cụ hoặc đang chờ đăng nhập thì không tải lại và báo rõ việc đang làm (trước đây việc đó bị cắt ngang).
- File cài đổi tên theo mẫu chung: `VGD_Claude_Chat_v<phiên bản>.rbz`.
- Chưa thử trong SketchUp thật.
