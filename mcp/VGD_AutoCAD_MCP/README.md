# VGD AutoCAD MCP 0.1.0

Cho Claude trên cùng máy xem, vẽ và sửa bản vẽ trong AutoCAD đang mở.

Bản đang thử: 0.1.0-beta.2, thay đổi ở [RELEASE_NOTES_v0.1.0.md](RELEASE_NOTES_v0.1.0.md). File cài: `VGD_AutoCAD_MCP_v0.1.0-beta.2.zip`. Windows, AutoCAD 2022 trở lên, AutoCAD LT 2024 trở lên. Cách cài và dùng: [HUONG_DAN.md](HUONG_DAN.md).

## Công cụ

| Công cụ | Việc |
| --- | --- |
| `cad_info` | File, đơn vị, lớp, block, kiểu chữ, kiểu kích thước, số đối tượng |
| `read_objects` | Từng đối tượng: loại, lớp, toạ độ, chữ, mã. Lọc theo lớp, loại, vùng, phần đang chọn |
| `draw` | Đường, chữ nhật, tròn, cung, chữ, kích thước, tô, chèn block, nhiều hình một lần |
| `modify` | Dời, xoay, tỉ lệ, nhân bản, đổi lớp, màu, chữ, xoá |
| `run_lisp` | Chạy AutoLISP cho mọi việc khác, kể cả lưu, in, xuất (luôn hỏi) |
| `screenshot` | Ảnh vùng vẽ |
| `undo_last` | Lùi lần sửa gần nhất của Claude |
| `windows` | Chọn cửa sổ AutoCAD khi mở nhiều cửa sổ |
| `read_more` | Xem tiếp kết quả dài |

## Cách hoạt động

- `VGD_AutoCAD_MCP.bundle/`: một tệp AutoLISP nạp vào mỗi bản vẽ. Dùng AutoLISP vì AutoCAD LT không nhận .NET, còn AutoCAD thì đổi bản .NET theo năm.
- `src/`: chương trình `VGD_AutoCAD_MCP.exe` (C#). `CAI_DAT.BAT` biên dịch nó ngay trên máy người dùng bằng `csc.exe` có sẵn trong Windows, nên zip không chứa tệp `.exe` nào và không phải cài gì thêm.
- Claude khởi động chương trình đó và nói chuyện qua stdio, không mở cổng mạng nào. Chương trình ghi việc vào `%LOCALAPPDATA%\VGD_AutoCAD_MCP\viec`, gõ một dòng vào dòng lệnh AutoCAD (ActiveX với bản đầy đủ, WM_COPYDATA với LT, cuối cùng là gõ từng chữ), rồi đọc tệp trả lời.
- Lệnh `VGDCHAT` mở bong bóng VGD AI Chat khi máy có cài `mcp/VGD_AI_Chat_Panel`. Bong bóng chạy chương trình này kiểu `khung` (`src/Khung.cs`): báo các cửa sổ AutoCAD đang mở, mỗi việc ghi rõ cửa sổ nào, việc cần phép thì bong bóng hỏi thay cho ô hỏi ở đây. Chỉ bong bóng đã cài gọi được kiểu này.
- Quyền, ô hỏi, sao lưu nằm ở chương trình, không nằm trong AutoCAD.

## Giới hạn

- AutoCAD LT 2022, 2023 không có AutoLISP nên không hỗ trợ được.
- Bộ lọc AutoLISP (`Risk.cs`) nhận ra lệnh theo chữ trong code, đỡ được việc vô ý chứ không phải hàng rào chống được mọi cách viết. Hàm lạ thì coi như có sửa nên có thể hỏi thừa.
- Người dùng đang gõ lệnh hay mở hộp thoại thì Claude phải chờ.
- Chỉ xem được bản vẽ đang hiện trên cùng của cửa sổ AutoCAD đã chọn.
- Bản sao lưu lấy từ đĩa, không có phần chưa lưu.
- `undo_last` không nhận ra khi người dùng vừa đổi thuộc tính bằng bảng Properties, có thể lùi nhầm bước đó.
- LISPSYS = 0 thì chữ tiếng Việt có thể sai; `cad_info` báo khi gặp.

## Trạng thái kiểm thử

- Đã xác minh tự động trên Windows (GitHub Actions): biên dịch bằng `csc.exe`, `CAI_DAT.BAT`, bảng điều khiển, ô hỏi, WM_COPYDATA, gõ từng chữ, chụp cửa sổ, Claude Code thật nối được, gói `.mcpb` chạy với Node. Tệp AutoLISP chạy trong **AutoCAD giả** (`dev/autolisp_gia.py`).
- **Chưa xác minh**: AutoCAD và AutoCAD LT thật ở mọi bản, gồm việc tự nạp bundle, ActiveX, từng lệnh vẽ và hoàn tác; cài `.mcpb` vào app Claude thật.
