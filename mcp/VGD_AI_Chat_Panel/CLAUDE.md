# Khung VGD AI Chat trong 3ds Max, AutoCAD

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. Phần chat là mã của `plugins/VGD_AI_Chat`, đọc `CLAUDE.md` của plugin đó trước. File này chỉ ghi phần riêng.

## Thông tin

- Không phải plugin SketchUp: một chương trình Ruby, một cửa sổ C#, cài cùng hai phần nối `mcp/VGD_3dsMax_MCP`, `mcp/VGD_AutoCAD_MCP`.
- Phiên bản: không có số riêng, đi theo `VERSION` của VGD AI Chat; ghi lại ở `README.md`.
- Cài vào `%LOCALAPPDATA%\Programs\VGD_AI_Chat` (`ruby/`, `app/`, `chat/`, `VGD_AI_Chat.exe`). Dữ liệu dùng chung với plugin (`Store.root`); lỗi ghi ở `khung_loi.txt`, trình duyệt của cửa sổ ở `trinh_duyet/`.

## Cấu trúc

- `app/khung.rb`: chương trình chính. Nói với bên mở nó qua stdin, stdout, xem đầu tệp.
- `app/ui.rb`: thay cho `Sketchup`, `UI` của SketchUp, chỉ những hàm khung chat gọi. `app/page.rb`, `app/bridge.js`: đưa trang của khung chat cho trình duyệt qua cổng trong máy, có khoá mỗi lần mở một khác.
- `app/panel.rb`: `Panel < Chat`, chỉ thay các hàm chừa sẵn trong `chat.rb`. `app/home.rb`: đường tới phần mềm đang chứa khung và tới SketchUp. `app/panel_tools.rb`: công cụ. `app/window_dock.rb`: áp mép vùng vẽ AutoCAD, vùng nhìn 3ds Max. `app/max.md`, `app/cad.md`: hướng dẫn gửi cho model.
- `window/Khung.cs`: cửa sổ WebView2. AutoCAD mở nó bằng lệnh `VGDCHAT`, 3ds Max mở nó từ `chat.py` của phần nối.
- `installer/CAI_DAT.BAT`, `dev/package.py`: gói cài. Ruby và WebView2 tải lúc đóng gói, kiểm SHA-256, không commit.

## Kiểm thử

- Linux: `python3 dev/test_max.py`; `python3 dev/test_cad.py <Test.exe>` và `python3 dev/test_ba_ben.py <Test.exe>`, với `Test.exe` là bộ test của phần nối AutoCAD dựng bằng mcs. `dev/win_process_linux.rb` thay chỗ mở chương trình con.
- Windows: `dev/test_windows.py` đóng gói, cài rồi chạy tất cả với bản đã cài, kể cả cửa sổ thật với chuột và bàn phím (`test_max_dock.py`, `test_cua_so.py`), chỉ trên GitHub Actions (`vgd-ai-chat-panel-tests.yml`).
- `dev/claude_gia.py` là Claude Code giả: gọi công cụ theo lời dặn viết trong tin nhắn. Ba phần mềm đều là giả; đạt không có nghĩa là chạy được trên phần mềm thật.

## Quy tắc riêng

- Không chép mã chat ra đây. Cần khác thì thêm hàm chừa sẵn vào `chat.rb`, rồi thay trong `panel.rb`.
- Người dùng bấm trong khung chat mới là cho phép. Vé (`_meta.ve_vgd`) chỉ dùng một lần, đúng y việc đã xin.
- `VGD_KHUNG` chứa khoá của phần nối 3ds Max: đọc xong phải xoá khỏi biến môi trường, không để lọt sang chương trình của hãng, không ghi ra tệp.
- Không nhúng trình duyệt vào tiến trình của 3ds Max, AutoCAD: nó tắt ngang là mất việc chưa lưu của người dùng (lý do ở `README.md`).
- `CAI_DAT.BAT` chỉ dùng chữ ASCII, xuống dòng CRLF. `Khung.cs` chỉ dùng cú pháp C# 5.
