# VGD Claude Chat: cài và dùng

Chat với Claude, Gemini hoặc ChatGPT ngay trong SketchUp. Dùng cho Windows, SketchUp 2022 trở lên (mới thử trên SketchUp 2027).

## Cài một lần trên mỗi máy

1. **Cài plugin.** Trong SketchUp: Extensions > Extension Manager > Install Extension, chọn file `VGD_Claude_Chat_v<phiên bản>.rbz`.
2. **Mở khung chat.** Bấm icon khung chat trên thanh công cụ, hoặc Extensions > VGD > VGD Claude Chat. Bấm lần nữa để đóng.
3. **Bấm nút Cài đặt.** Plugin tải và cài Claude Code từ trang chính thức claude.ai. Chờ vài phút, cứ để SketchUp mở.
4. **Bấm nút Đăng nhập.** Trình duyệt mở trang của Claude. Đăng nhập **tài khoản Claude của chính mình**, bấm đồng ý (Authorize), rồi quay lại SketchUp. Không dùng chung tài khoản.

Khi ô hướng dẫn biến mất là chat được. Claude Code nhớ đăng nhập trên máy, lần sau mở SketchUp không phải đăng nhập lại. Không cần mở terminal, không cần cài MCP Server hay Python.

## Dùng Gemini hoặc ChatGPT (thử nghiệm)

Phần này mới thử bằng công cụ giả lập, chưa thử với tài khoản thật.

1. Chọn Gemini hoặc ChatGPT trong ô **Model** ở góc dưới bên trái. Lần đầu khung chat hiện nút Cài đặt và Đăng nhập, làm giống như với Claude.
2. Gemini dùng tài khoản Google, có gói miễn phí với hạn mức theo tuần. ChatGPT dùng tài khoản ChatGPT; tài liệu của hãng chưa thống nhất việc gói miễn phí có dùng được công cụ này không, gói Plus thì có.
3. Hai model này chỉ làm việc trong SketchUp: không sửa file dự án, không dùng Kỹ năng.
4. Mỗi hãng giữ cuộc trò chuyện riêng. Đổi hãng thì model mới không thấy phần chat trước, nên nhắc lại ý chính.

## Nếu bị kẹt

- **Cài không được:** kiểm tra mạng rồi bấm Cài đặt lại. Máy công ty có phần mềm chặn thì nhờ người quản lý máy cho phép.
- **Trang đăng nhập không mở:** bấm Huỷ rồi Đăng nhập lại.
- **Đang dùng mà báo chưa đăng nhập:** phiên đã hết hạn, bấm Đăng nhập lại.

## Dùng

1. Gõ yêu cầu rồi Enter. Dán ảnh chụp bằng Ctrl+V.
2. Bấm **Thư mục** ở đầu khung để chọn thư mục Claude được đọc và sửa file; ngoài thư mục đó thì hỏi trước. Nếu không chọn, plugin dùng thư mục của file `.skp`, file chưa lưu thì dùng Documents.
3. Chọn **Model** ở góc dưới bên trái, đổi lúc nào cũng được, áp dụng từ tin nhắn sau. Haiku nhanh và nhẹ hạn mức, Sonnet cân bằng, Opus cho việc khó. Model nào dùng được tuỳ gói Claude của từng người.
4. **Dừng** để ngắt giữa chừng. **Chat mới** để cất đoạn đang có và bắt đầu lại; đoạn cũ hiện ngay trong khung chat trống, bấm **Mở lại** hoặc **Xoá hẳn** (giữ 10 đoạn gần nhất mỗi file).
5. Mỗi file `.skp` nhớ riêng đoạn chat của nó, lưu sang tên khác thì đoạn chat đi theo. File chưa lưu lần nào thì đóng là mất.

## Đỡ tốn token

1. Dưới ô nhập có dòng **Token lượt này**, hiện sau khi trả lời xong: phần gửi mới, phần đọc lại (đoạn chat cũ gửi kèm, tính nhẹ hơn) và phần trả lời. Số này do Claude hoặc Gemini báo. ChatGPT chưa hiện.
2. Chat càng dài thì lượt nào cũng gửi kèm càng nhiều. Khi quá dài, khung chat nhắc mở chat mới. Làm sang việc khác thì nên bấm **Chat mới**; đang làm dở thì bấm **Để sau**. Khung chat không tự xoá gì.
3. Chọn trước vật cần sửa rồi mới nhắn, bot thấy ngay mà không phải dò cả file.
4. Bot xem model và ảnh gọn trước. Cần nhìn kỹ thì cứ nhắn "chụp nét hơn" hoặc "xem hết danh sách".

## Kỹ năng (skill)

Không có skill vẫn dựng hình được. Plugin đã kèm quy tắc chung VGD: đơn vị mm, ván 17.5, cách đặt tên, component, tag. Yêu cầu trong chat luôn được ưu tiên hơn quy tắc này.

1. Bấm **Kỹ năng** ở đầu khung, rồi **Thêm skill** và chọn file `.skill`.
2. Tích hoặc bỏ tích để bật tắt từng skill. Áp dụng từ tin nhắn sau.
3. Claude tự dùng skill khi gặp đúng việc. Muốn chắc thì nhắc tên skill trong yêu cầu.

Skill có thể kèm lệnh chạy trên máy. Khung chat sẽ báo trước khi thêm; chỉ thêm skill từ người mình tin.

## Cần biết

- Trong thư mục đã chọn, Claude tạo và sửa file chữ, bảng tính… mà không hỏi lại. File .skp, .layout, .dwg, .dxf, .pdf thì hỏi.
- Khi bot muốn xoá, lưu, xuất, ghi đè file, chạy chương trình khác hoặc dùng mạng, khung chat hỏi trước và nói rõ việc gì. **Cho phép hết lượt này** chỉ áp dụng cho việc lưu, xuất, ghi file tới khi bot trả lời xong. Lệnh Ruby chỉ đọc file thì không hỏi. Bộ lọc này không bắt được mọi trường hợp, nên hãy lưu file trước khi giao việc lớn.
- Dựng hình sai thì Ctrl+Z. Bot làm nhiều bước thì phải Ctrl+Z nhiều lần. Xoá hay ghi đè file thì Ctrl+Z không lấy lại được.
- Nhờ bot sửa file LayOut thì đóng file đó trong LayOut trước, và nên làm trên bản sao.
- Lệnh nặng làm SketchUp đứng một lúc. Nút Dừng chỉ có tác dụng sau khi lệnh đó chạy xong.
- Plugin không đọc hay giữ mật khẩu. Việc đăng nhập diễn ra trên trang của từng hãng.
- Nội dung chat, ảnh và thông tin model Claude đọc được gửi tới hãng của model đang chọn (Anthropic, Google hoặc OpenAI) qua tài khoản của người dùng. Đoạn chat cũng lưu trên máy, trong `%LOCALAPPDATA%\VGD_Claude_Chat`.
