# VGD Claude Chat 0.5.1

Đưa plugin vào repo VGD_Plugins, chỉnh theo quy tắc chung, làm cho đỡ tốn token và sửa các lỗi về an toàn file, mất chat, báo sai.

An toàn file và model:
- Claude hỏi trước khi xoá, đổi tên, chép file, kể cả trong thư mục dự án. Trước đây việc này không hỏi.
- Hỏi trước khi lưu, lưu bản sao, xuất file từ SketchUp và LayOut, và trước khi ghi đè .skp, .layout, .dwg, .dxf, .pdf.
- Claude hỏi trước khi đọc file ngoài thư mục dự án.
- Câu hỏi nói bằng lời việc bot muốn làm và tên file. Với việc lưu, xuất và ghi file có thêm nút "Cho phép hết lượt này". Xoá file và chạy chương trình thì lần nào cũng hỏi.
- Tên tag, chú thích hay việc chỉ đọc file không còn bị hỏi nhầm.
- Lệnh lỗi giữa chừng thì phần vẽ dở được huỷ.

Không mất chat:
- Lưu file lần đầu, lưu sang tên hoặc thư mục khác: đoạn chat đi theo và bot vẫn nhớ.
- Chat mới cất đoạn cũ thay vì xoá (giữ 10 đoạn gần nhất mỗi file). Khi đoạn đang mở còn trống thì thấy danh sách để mở lại hoặc xoá hẳn.
- Cuộc trò chuyện để lâu bị hãng dọn mất: tự mở cuộc mới, gửi kèm vài tin gần nhất, không phải gửi lại.
- Tạo file mới thì mở đoạn chat trống.

Báo đúng, hiện đúng:
- Rớt mạng thì báo đang thử lại lần mấy. Hết hạn mức, chưa đăng nhập, model không dùng được, máy chủ quá tải: báo bằng tiếng Việt kèm việc cần làm.
- Tìm theo tên hoặc tag thấy cả món nằm trong nhóm.
- Bấm Dừng vẫn giữ phần đã viết; lệnh còn sót của lượt đã dừng không chạy nữa.
- Danh sách đánh số giữ đúng số.

Đỡ tốn token:
- Xem model gọn: mỗi đối tượng một dòng, mỗi lần 40 đối tượng, phần đang chọn đứng đầu. Bot xem tiếp được tới hết và lọc được theo tên hoặc tag (trước đây chỉ thấy 100 đối tượng đầu).
- Ảnh khung nhìn mặc định rộng 800 px thay cho 1400; bot tự xin ảnh nét tới 1400 khi cần đọc chữ hoặc soi chi tiết.
- Kết quả lệnh dài thì xem từng phần 8.000 ký tự, không mất phần sau và không phải chạy lại lệnh.
- Claude: nạp sẵn công cụ SketchUp và bỏ năm công cụ khung chat không dùng (gồm việc tự chia cho nhiều bot phụ), vì mô tả của chúng phải gửi kèm mỗi lượt.
- Dưới ô nhập có dòng token của lượt vừa rồi, do chính hãng báo. ChatGPT chưa hiện.
- Chat dài từ 80.000 token thì nhắc mở chat mới. Chỉ nhắc, không tự làm gì.
- Nên bấm Chat mới sau khi cài bản này: đoạn chat cũ vẫn giữ hướng dẫn cũ.

Chỉnh theo repo:
- Thanh công cụ VGD CLD hiện ngay lần đầu cài; rê chuột lên nút có thêm dòng giải thích ở thanh trạng thái.
- Icon mới theo bộ icon VGD: bong bóng chat có mắt và ăng ten, thay icon xanh cũ.
- Tải lại code: đang cài công cụ hoặc đang chờ đăng nhập thì không tải lại và báo rõ việc đang làm (trước đây việc đó bị cắt ngang).
- File cài đổi tên theo mẫu chung: `VGD_Claude_Chat_v<phiên bản>.rbz`.
- Chưa thử trong SketchUp thật.
