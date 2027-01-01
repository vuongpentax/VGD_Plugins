# VGD 3dsMax MCP

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. Luật chung của các phần nối: `mcp/README.md`. File này chỉ ghi phần riêng.

## Thông tin

- Không phải plugin SketchUp: gói ApplicationPlugins của 3ds Max, mã Python + MAXScript.
- Phiên bản: `VERSION` trong `runtime/Contents/vgd_max_mcp/__init__.py`; ghi lại ở `README.md`, và số không có hậu tố ở `AppVersion` của `PackageContents.xml`.
- Tối thiểu: 3ds Max 2022, tức **Python 3.7** và PySide2. Không dùng cú pháp, thư viện mới hơn.
- Dữ liệu người dùng: `%LOCALAPPDATA%\VGD_3dsMax_MCP` (`settings.json`, `sao_luu/`, `app_claude/`).

## Cấu trúc

- `runtime/Contents/menu.ms` (macroscript, menu từ bản 2025, nạp trước khi dựng menu), `khoi_dong.ms` (chạy Python, menu tới bản 2024).
- `runtime/Contents/vgd_max_mcp/`: `main.py` (timer, nối các phần), `server.py` (HTTP, MCP), `link.py` (bật tắt, mức quyền, câu hỏi, phiên), `scene.py` (công cụ), `chay.py` (chạy MAXScript, tệp `.ms`: chỗ dừng, số dòng lỗi, chữ in ra), `may.py` (RAM), `mcp_tools.py` (khai báo công cụ), `note_view.py` (ghi chú đánh số của bong bóng: chụp khung nhìn, dò món dưới chỗ chấm), `true_color.py` (so ảnh khung nhìn với màn hình để đúng màu; cách chụp dò được nhớ ở `anh_khung_nhin` trong `settings.json`), `risk.py` (lọc MAXScript), `panel.py` (bảng, ô hỏi), `claude_code.py` (nối Claude Code, gói `.mcpb`), `bridge.js`, `huong_dan.md` (gửi cho Claude), `ve.py` (đường riêng có vé cho bong bóng VGD AI Chat), `peer.py` (chỉ nhận đúng chương trình của bong bóng), `chat.py` (mở bong bóng, `mcp/VGD_AI_Chat_Panel`).
- `installer/`: `mzp.run`, `cai_dat.ms`. Thêm thư mục con trong `runtime/` thì ghi thêm vào `cai_dat.ms`.

## Kiểm thử

Cần PySide6 (hoặc PySide2). Từ thư mục này: `python dev/test_risk.py`, `python dev/test_scene.py`, `python dev/test_link.py`, `python dev/test_chat.py`. Dùng 3ds Max giả `dev/fake_max.py`; đạt không có nghĩa là chạy được trên 3ds Max thật.

## Đóng gói

`python mcp/VGD_3dsMax_MCP/dev/package.py` từ gốc repo. Gửi người dùng: bọc `.mzp` trong zip.

## Quy tắc riêng

- `pymxs` chỉ gọi từ luồng chính: mọi thứ chạy trong `main._tick`, không tạo luồng.
- Tệp `.ms` có tiếng Việt phải lưu UTF-8 có BOM.
- Thêm hàm MAXScript vào `READS` của `risk.py` chỉ khi biết chắc nó không sửa cảnh; thêm ca vào `dev/test_risk.py`.
- Id đưa cho Claude là `node.inode.handle`, tra ngược bằng `maxOps.getNodeByHandle`. Đừng dùng `getHandleByAnim`: dãy số khác.
- `chay.guarded` chêm lời gọi vào mã sắp chạy, không được đổi số dòng, và không chêm vào thứ 3ds Max cất lại (macroscript, thuộc tính riêng): lần mở sau sẽ thiếu hàm.
- Tệp `.ms` phải soi nội dung (`risk`) như lệnh viết thẳng, và dấu nội dung (`Plan.stamp`) nằm trong vé.
- `risk.clear` chỉ trả True khi mọi lời gọi đụng file đều viết thẳng đường dẫn đã khai: khung chat dựa vào đó để khỏi hỏi lại khi tin nhắn đã nhờ rõ. Không nới.
- Đường của bong bóng chung (`ve.py`) ghi cổng, khoá vào `%LOCALAPPDATA%\VGD_3dsMax_MCP\noi_khung\<số tiến trình>.json`, khoá đổi mỗi lần mở 3ds Max, và chỉ nhận chương trình trong thư mục cài của bong bóng (`peer.py`). Không dùng chung khoá, phiên hay công tắc với đường cho Claude bên ngoài (`server.py`).
- Ảnh khung nhìn: không tin `getPixels`, `gammaCorrect`, `gamma` của 3ds Max, vì tuỳ máy chúng chỉnh sáng khác nhau; chỉ tin màn hình. Tệp PNG gửi đi không được có `gAMA`, `iCCP`: trình duyệt đọc thấy là đổi màu thêm lần nữa. Điểm ảnh màn hình chỉ để so, không đưa vào ảnh.
- Chữ từ Claude không bao giờ được tính là người dùng cho phép.
