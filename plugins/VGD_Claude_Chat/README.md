# VGD Claude Chat 0.5.1

Khung chat trong SketchUp: gõ yêu cầu, model dựng và sửa hình ngay trong file đang mở. Mỗi người dùng tài khoản của chính mình.

Bản đang thử: 0.5.1-beta.4, thay đổi ở [RELEASE_NOTES_v0.5.1.md](RELEASE_NOTES_v0.5.1.md). File cài: `VGD_Claude_Chat_v0.5.1-beta.4.rbz`. Windows, SketchUp 2022 trở lên.

## Tính năng

- Chọn model: Claude (Haiku, Sonnet, Opus, Fable), Gemini và ChatGPT (thử nghiệm).
- Cài công cụ và đăng nhập bằng nút bấm, không cần mở terminal.
- Dán ảnh, chạy Ruby trong SketchUp, xem model, chụp khung nhìn để tự kiểm tra.
- Hỏi trước khi xoá, lưu, xuất, ghi đè file, chạy chương trình khác hoặc đọc file ngoài thư mục dự án. Lệnh lỗi giữa chừng thì huỷ phần vẽ dở.
- Thêm và bật tắt gói kỹ năng `.skill` (chỉ Claude dùng).
- Mỗi file `.skp` nhớ riêng đoạn chat, giữ thêm 10 đoạn cũ mở lại được.
- Xem model và ảnh gọn trước, cần mới xem kỹ. Hiện token của lượt vừa rồi (Claude, Gemini) và nhắc mở chat mới khi chat quá dài.

## Cách hoạt động

Với mỗi tin nhắn, plugin chạy ngầm chương trình dòng lệnh chính thức của hãng (Claude Code, Antigravity CLI, Codex CLI) và cho nó nối vào một máy chủ công cụ nhỏ nằm trong SketchUp, chỉ nghe ở `127.0.0.1`, có mã bí mật tạo mới mỗi lượt chat. Việc đăng nhập do các chương trình đó tự giữ; plugin không đọc mật khẩu hay khoá đăng nhập.

Hướng dẫn cho người dùng: `HUONG_DAN.md`.

## Tải lại code

Extensions > VGD > VGD Claude Chat > Tải lại code. Thay đổi về menu, toolbar hoặc bộ theo dõi đổi file (`main.rb`) chỉ có hiệu lực sau khi mở lại SketchUp.

## Trạng thái kiểm thử

Đã kiểm tự động (ngoài SketchUp), bản 0.5.1-beta.4:
- `dev/test_engines.rb`, `dev/test_tools.rb`, `dev/test_chat.rb`, `dev/test_reload.rb`: Ruby 2.7 và 3.3 trên Windows.
- `dev/test_ui.cjs` và test khóa theme chung: Chromium của Playwright.
- Cả hai nhóm chạy trên GitHub mỗi lần đẩy mã (`.github/workflows/vgd-claude-chat-tests.yml`).

Đã chạy với Claude Code thật (2.1.358, Linux), máy chủ Claude giả và SketchUp giả: xoá file trong dự án, ghi đè .skp, đọc ngoài dự án đều hỏi; đọc, sửa file thường và dùng skill trong dự án không hỏi; đổi thư mục vẫn nối tiếp; phiên cũ mất thì tự mở cuộc mới; rớt mạng thì báo.

Đã đo lượng dữ liệu gửi đi, beta.2 so với beta.3 (beta.4 chưa đo lại). Đây là số ký tự chữ, không phải token thật và không phải phần trăm hạn mức: phần gửi lại được tính nhẹ hơn. Cách đo: Claude Code thật (2.1.358, Linux) với máy chủ giả trong máy và SketchUp giả, hai tin nhắn liên tiếp, mỗi tin xem model, chạy một lệnh, chụp một ảnh.

| Model | beta.2 | beta.3 | Giảm |
| --- | --- | --- | --- |
| 10 đối tượng | 563 nghìn | 303 nghìn | 46% |
| 60 đối tượng | 712 nghìn | 330 nghìn | 54% |
| 60 đối tượng, bot xem thêm trang sau ở cả hai tin | 712 nghìn | 437 nghìn | 39% |
| 300 đối tượng | 833 nghìn | 330 nghìn | 60% |

Ảnh khung nhìn 1920 x 1000, tính theo công thức của Anthropic: khoảng 1.350 token còn khoảng 435 mỗi ảnh.

Đã kiểm trong SketchUp 2027 với bản 0.5.0 (theo ghi chép của bản đó, chưa làm lại cho 0.5.1):
- Một lượt chat đầy đủ với chương trình giả lập của cả ba hãng: gửi tiếng Việt, gọi công cụ, dán ảnh, nối tiếp cuộc trò chuyện, dừng, báo lỗi.
- Claude Code thật nối được với máy chủ công cụ và nhận đúng gói kỹ năng (chưa đăng nhập).

Chưa xác minh:
- Trong SketchUp thật: Ctrl+Z sau khi lệnh lỗi bị huỷ, đoạn chat đi theo khi lưu file, bấm Dừng rồi gửi ngay, lưu file .layout đang mở trong LayOut.
- Claude Code trên Windows dùng PowerShell: việc hỏi trước khi xoá dựa theo tài liệu của hãng.
- Bản 0.5.1 trong SketchUp thật.
- Trò chuyện thật với tài khoản thật của cả ba hãng; cài và đăng nhập trọn vẹn. Trong đó có mức giảm token thật và con số ở dòng token.
- Định dạng sự kiện của Gemini và ChatGPT mới dựa theo tài liệu.
- SketchUp 2022 đến 2026.
