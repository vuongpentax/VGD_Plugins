# VGD Claude Chat

Khung chat trong SketchUp: gõ yêu cầu, model dựng và sửa hình ngay trong file đang mở. Mỗi người dùng tài khoản của chính mình.

Phiên bản: 0.5.0 (bản thử). File cài: `vgd_claude_chat_0.5.0.rbz`. Windows, SketchUp 2022 trở lên.

## Tính năng

- Chọn model: Claude (Haiku, Sonnet, Opus, Fable), Gemini và ChatGPT (thử nghiệm).
- Cài công cụ và đăng nhập bằng nút bấm, không cần mở terminal.
- Dán ảnh, chạy Ruby trong SketchUp, xem model, chụp khung nhìn để tự kiểm tra.
- Hỏi trước khi chạy lệnh có thể xoá file, ghi đè hoặc chạy chương trình khác.
- Thêm và bật tắt gói kỹ năng `.skill` (chỉ Claude dùng).
- Mỗi file `.skp` nhớ riêng đoạn chat.

## Cách hoạt động

Với mỗi tin nhắn, plugin chạy ngầm chương trình dòng lệnh chính thức của hãng (Claude Code, Antigravity CLI, Codex CLI) và cho nó nối vào một máy chủ công cụ nhỏ nằm trong SketchUp, chỉ nghe ở `127.0.0.1`, có mã bí mật tạo mới mỗi lần mở. Việc đăng nhập do các chương trình đó tự giữ; plugin không đọc mật khẩu hay khoá đăng nhập.

Hướng dẫn cho người dùng: `HUONG_DAN.md`.

## Tải lại code

Extensions > VGD > VGD Claude Chat > Tải lại code. Thay đổi về menu, toolbar hoặc bộ theo dõi đổi file (`main.rb`) chỉ có hiệu lực sau khi mở lại SketchUp.

## Trạng thái kiểm thử

Đã kiểm trong SketchUp 2027:
- `dev/test_engines.rb` và `dev/test_reload.rb` đạt (nạp trong Ruby của SketchUp).
- Một lượt chat đầy đủ với chương trình giả lập của cả ba hãng: gửi tiếng Việt, gọi công cụ, dán ảnh, nối tiếp cuộc trò chuyện, dừng, báo lỗi.
- Claude Code thật nối được với máy chủ công cụ và nhận đúng gói kỹ năng (chưa đăng nhập).

Chưa xác minh:
- Trò chuyện thật với tài khoản thật của cả ba hãng; cài và đăng nhập trọn vẹn.
- Định dạng sự kiện của Gemini và ChatGPT mới dựa theo tài liệu.
- SketchUp 2022 đến 2026.
