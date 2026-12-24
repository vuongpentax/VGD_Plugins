# VGD Claude Chat

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin.

## Thông tin plugin

- Tên extension: VGD Claude Chat. Namespace: `VGD::ClaudeChat`. Toolbar: `VGD CLD`.
- Loader: `runtime/vgd_claude_chat.rb` (nạp `vgd_claude_chat/main`).
- Phiên bản: `VERSION` trong `runtime/vgd_claude_chat/version.rb`, loader đọc từ đó. README ghi lại số này.
- SketchUp tối thiểu: 2022 (Ruby 2.7). Chỉ chạy trên Windows.
- Dữ liệu người dùng: `%LOCALAPPDATA%\VGD_Claude_Chat` (`settings.json`, `chats/`, `skills/`, `skills_tat/`, `run_<pid>/`).

## Cấu trúc

- `engines.rb`: mỗi hãng một lớp (Claude, Gemini, ChatGPT): tìm chương trình, lệnh cài, đăng nhập, dựng lệnh cho một lượt, đổi sự kiện về dạng chung. Thêm hãng mới chỉ sửa file này.
- `turn.rb`: chạy một lượt hỏi đáp ngầm và đọc dần kết quả. `win_process.rb`: chạy chương trình không hiện cửa sổ, dừng cả cây tiến trình.
- `setup.rb`: cài và đăng nhập bằng nút bấm.
- `mcp_server.rb`, `tools.rb`: máy chủ công cụ trong SketchUp (chạy Ruby, xem model, chụp khung nhìn, xem ảnh dán, hỏi cho phép).
- `chat.rb`: nối giao diện với các phần trên. `store.rb`: cài đặt và đoạn chat theo từng file. `skills.rb`: gói kỹ năng cho Claude. `prompt.md`: hướng dẫn gửi kèm cho model.
- `ui/index.html`: giao diện; `ui/vgd-theme/` là bản sao do `tools/sync_vgd_theme.py` chép.

## Kiểm thử

- `ruby dev/test_engines.rb`: dựng lệnh và đọc sự kiện của từng hãng.
- `ruby dev/test_reload.rb`: mục "Tải lại code" (chạy trên Windows vì `win_process.rb` gọi thư viện của Windows).
- Mẫu sự kiện của Gemini và ChatGPT lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật.

## Đóng gói

- `python dev/package.py` tạo `outputs/vgd_claude_chat_<phiên bản>.rbz`.

## Tài liệu đọc trước khi sửa

- `README.md`.

## Quy tắc riêng

- Plugin chỉ gọi chương trình dòng lệnh chính thức của từng hãng. Không đọc, không lưu, không gửi đi mật khẩu hay khoá đăng nhập của người dùng.
- Máy chủ công cụ chỉ nghe ở `127.0.0.1`, cổng ngẫu nhiên, bắt buộc có mã bí mật tạo mới mỗi lần mở. Không ghi mã này vào lệnh chạy, nhật ký hay khung chat.
- Gemini và ChatGPT chạy trong thư mục riêng của plugin, chỉ được dùng công cụ SketchUp (Gemini bị chặn chạy lệnh, ChatGPT chỉ được đọc). Không bật cờ bỏ qua hỏi quyền của bất kỳ hãng nào.
- Lệnh Ruby có thể xoá file, ghi đè hay chạy chương trình phải hỏi người dùng (`RISKY` trong `tools.rb`). Không nới danh sách này mà không được yêu cầu.
- Tên hãng trong mã (`google`, `openai`) là tên dịch vụ mà plugin nối tới, không phải cấu hình repo cho công cụ AI khác.
