# VGD AutoCAD MCP

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. Luật chung của các phần nối: `mcp/README.md`. File này chỉ ghi phần riêng.

## Thông tin

- Không phải plugin SketchUp: bundle AutoLISP của AutoCAD, cộng một chương trình C# biên dịch trên máy người dùng.
- Phiên bản: `App.Version` trong `src/Store.cs`; ghi lại ở `README.md`, và số không có hậu tố ở `PackageContents.xml` (hai chỗ).
- Tối thiểu: AutoCAD 2022 (R24.1), AutoCAD LT 2024.
- Dữ liệu người dùng: `%LOCALAPPDATA%\VGD_AutoCAD_MCP` (`cai_dat.json`, `sao_luu/`, `app_claude/`, `viec/`).

## Cấu trúc

- `VGD_AutoCAD_MCP.bundle/Contents/vgd_mcp.lsp`: nhận việc, bước hoàn tác, hàm đọc và vẽ, lệnh `VGDMCP`.
- `src/`: `Program.cs` (không tham số là bảng, `mcp` là chạy cho Claude, `khung` là chạy cho bong bóng VGD AI Chat), `Server.cs` (MCP), `Session.cs` (quyền, chọn cửa sổ), `Khung.cs` (phiên của bong bóng VGD AI Chat, kể cả chụp khung nhìn và dò đối tượng cho ghi chú đánh số: trả vé thay cho ô hỏi), `Tools.cs` (công cụ), `Risk.cs` (lọc AutoLISP), `Lisp.cs` (đọc, viết AutoLISP), `Acad.cs` (gửi việc vào AutoCAD), `Shot.cs`, `Ui.cs` (bảng, ô hỏi), `Join.cs` (nối Claude Code, gói `.mcpb`), `Store.cs`, `huong_dan.md` (gửi cho Claude).
- `CAI_DAT.BAT`: biên dịch, chép vào thư mục người dùng.

## Kiểm thử

- Trên Linux (mono): biên dịch `src/*.cs dev/Test.cs` với `-main:VGD.AutoCad.Tests`, chạy `mono Test.exe python3 <thư mục này>`.
- Trên Windows: `dev/test_windows.py`, chỉ chạy trên máy test vì có cài vào thư mục người dùng; GitHub Actions chạy tự động (`vgd-mcp-tests.yml`).
- Đều dùng AutoCAD giả `dev/autolisp_gia.py`; đạt không có nghĩa là chạy được trên AutoCAD thật.

## Đóng gói

`python mcp/VGD_AutoCAD_MCP/dev/package.py` từ gốc repo.

## Quy tắc riêng

- C# chỉ dùng cú pháp C# 5 và thư viện .NET Framework 4: `csc.exe` của Windows không nhận mới hơn.
- `vgd_mcp.lsp` và `CAI_DAT.BAT` chỉ dùng chữ ASCII. Câu báo từ AutoLISP viết không dấu, đổi có dấu ở `Clear` trong `Acad.cs`.
- Chuỗi trong tệp việc phải cắt ngắn (`Lisp.LongText`): `read` của AutoLISP hỏng với chuỗi dài.
- Không dùng hàm AutoLISP mà LT không có (tạo đối tượng COM ngoài, .NET, ObjectARX).
- Thêm hàm vào danh sách chỉ đọc của `Risk.cs` chỉ khi biết chắc nó không sửa bản vẽ; thêm ca vào `dev/Test.cs`.
- `Risk.Clear` chỉ trả True khi mọi lời gọi đụng file đều viết thẳng đường dẫn đã khai. Không nới.
- Chữ từ Claude không bao giờ được tính là người dùng cho phép.
