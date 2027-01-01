# VGD 3dsMax MCP 0.1.0

Cho Claude trên cùng máy xem, dựng và sửa cảnh trong 3ds Max đang mở.

Bản đang thử: 0.1.0-beta.3, thay đổi ở [RELEASE_NOTES_v0.1.0.md](RELEASE_NOTES_v0.1.0.md). File cài: `VGD_3dsMax_MCP_v0.1.0-beta.3.mzp`. Windows, 3ds Max 2022 trở lên. Cách cài và dùng: [HUONG_DAN.md](HUONG_DAN.md).

## Công cụ

| Công cụ | Việc |
| --- | --- |
| `scene_info` | File, đơn vị, lớp, camera, phần đang chọn, số mặt, RAM, từng món (cỡ, vị trí mm, số mặt, modifier). Lọc theo tên, lớp, loại |
| `build` | Dựng nhiều khối hộp, hoặc lưới từ đỉnh và mặt, một lần; nhiều chỗ thì thành instance, gom nhóm |
| `modify` | Dời, xoay, đổi tên, lớp, vật liệu, nhân bản, ẩn, hiện, xoá món; thêm, sửa, bỏ modifier |
| `run_maxscript` | Chạy MAXScript, hoặc một tệp `.ms` có sẵn kèm tham số, cho mọi việc khác. Lỗi có số dòng, có cả chữ in ra Listener |
| `macro` | Tìm và chạy macroscript đã cài. Lệnh chạy sau khi trả lời, nên không lùi được bằng `undo_last` |
| `screenshot` | Ảnh khung nhìn, góc chuẩn, qua camera hoặc phóng tới món; kiểu thấy cạnh lưới, khung dây; render thử, ảnh render gần nhất |
| `undo_last` | Lùi lần sửa gần nhất của Claude |
| `read_more` | Xem tiếp kết quả dài |

## Cách hoạt động

- `runtime/` là gói plugin theo chuẩn ApplicationPlugins của Autodesk. `installer/` chép gói đó vào `%APPDATA%\Autodesk\ApplicationPlugins\VGD_3dsMax_MCP`, không cần quyền quản trị.
- Mã chạy bằng Python có sẵn trong 3ds Max (3.7 ở bản 2022, 3.11 ở bản 2025, 2026), không cài thêm gì. Máy chủ MCP chạy bằng một timer trên luồng chính, vì `pymxs` chỉ gọi được từ luồng chính.
- Địa chỉ `127.0.0.1`, cổng trong khoảng 47843 tới 47862, khoá ngẫu nhiên nằm trong `%LOCALAPPDATA%\VGD_3dsMax_MCP\settings.json`. Từ chối yêu cầu có `Origin` (trang web), tên máy lạ, sai khoá.
- Claude Code nối thẳng qua HTTP. App Claude nối qua gói `.mcpb`, trong gói không có khoá.
- Mở nhiều cửa sổ 3ds Max thì một cửa sổ nhận việc; muốn đổi thì bấm Nhận việc ở cửa sổ này.
- 3ds Max 2027.3 có MCP riêng của Autodesk (bản thử). Phần nối này không dùng tới và không đụng vào nó.

- `chat.py`, `ve.py`, `peer.py`: menu VGD, VGD AI Chat mở bong bóng chat chung khi máy có cài `mcp/VGD_AI_Chat_Panel`. Bong bóng đi đường riêng, khoá đổi mỗi lần mở 3ds Max, 3ds Max chỉ nhận đúng chương trình của bong bóng đã cài; việc cần phép thì trả vé cho bong bóng hỏi. Đường cho Claude bên ngoài không đổi: công tắc, mức quyền, ô hỏi trong 3ds Max như trước.

## Giới hạn

- Ảnh khung nhìn được so màu với màn hình lúc chụp. Chưa so được lần nào (khung nhìn bị che kín, 3ds Max thu nhỏ, máy đang khoá) thì ảnh có thể sáng hơn thật.

- Bộ lọc MAXScript (`risk.py`) nhận ra lệnh theo chữ trong code, đỡ được việc vô ý chứ không phải hàng rào chống được mọi cách viết. Hàm lạ thì coi như có sửa nên có thể hỏi thừa.
- Tự dừng giữa chừng (`chay.py`) chỉ được ở vòng lặp viết dạng `do ( ... )`, `collect ( ... )`, vì MAXScript chạy trên luồng chính, không ai ngắt từ ngoài được. Một lệnh nặng nằm trọn trong 3ds Max (TurboSmooth nhiều lần) thì chạy tới xong rồi mới đếm mặt và huỷ. Tệp `.ms` tự nạp tệp khác, định nghĩa macroscript, thuộc tính riêng thì chạy nguyên, không có chỗ dừng.
- Tệp `.mse` mã hoá thì không soi được nên luôn hỏi.
- Render, mở file nặng làm 3ds Max đứng tới khi xong, vì chạy trên luồng chính.
- `undo_last` từ chối khi có thao tác khác xen vào, kể cả bấm chọn món.
- Nhân bản cả nhóm thì dùng `run_maxscript`.

## Trạng thái kiểm thử

- Đã xác minh tự động: bộ lọc lệnh, công cụ, đường nối HTTP, quyền, ô hỏi, gói `.mcpb` chạy với Node, Claude Code thật nối được. Tất cả với **3ds Max giả** (`dev/fake_max.py`), trên Windows với Python 3.7 + PySide2, 3.11 và 3.13 + PySide6.
- **Chưa xác minh**: 3ds Max thật ở mọi bản, gồm việc cài bằng `.mzp`, menu VGD, `pymxs` thật, màu ảnh khung nhìn, sao lưu; cài `.mcpb` vào app Claude thật.
