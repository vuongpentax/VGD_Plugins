# Bong bóng VGD AI Chat dùng chung

Một bong bóng chat nổi trên mọi cửa sổ của Windows, dùng cho SketchUp, 3ds Max và AutoCAD. Đang mở phần mềm nào thì bong bóng vẫn ở đó; nhắn một chỗ, bot làm ở cả ba.

Phiên bản đi cùng VGD AI Chat: 0.5.1-beta.28. Chưa chạy thử với phần mềm thật; xem "Trạng thái kiểm thử".

| Phần mềm | Mở bong bóng |
| --- | --- |
| SketchUp 2022 trở lên | Nút VGD AI Chat trên thanh công cụ (cần cài plugin `plugins/VGD_AI_Chat`) |
| 3ds Max 2022 trở lên | Menu VGD, VGD AI Chat |
| AutoCAD 2022 trở lên, LT từ 2024 | Lệnh `VGDCHAT` |

- Trên đầu khung có ba ô ghi phần mềm nào đang mở file nào, đang làm ở đâu. Câu hỏi cho phép của cả ba hiện ngay trong bong bóng, ghi rõ phần mềm và file.
- Một phần mềm mở nhiều cửa sổ mà tin nhắn chưa rõ file nào thì bot phải hỏi lại, không tự chọn.
- Hoàn tác cả lượt lùi phần bot vừa làm ở cả ba.
- Phần mềm cần làm phải đang mở. Đóng hết cả ba thì khoảng nửa phút sau bong bóng tự tắt.
- Chỉ có trong khung chat riêng của SketchUp (menu VGD, VGD AI Chat, Khung chat riêng trong SketchUp): đặt comment lên model, đoạn chat riêng cho từng file, mục Kết nối cho Claude bên ngoài.

## Cách làm

- `app/`: phần chat, chạy bằng Ruby đi kèm. Nó nạp đúng các tệp Ruby và trang giao diện của `plugins/VGD_AI_Chat`, chỉ thay những chỗ gắn với SketchUp. Nhờ vậy cấp độ quyền, luật xoá và lưu, model, quy tắc, kỹ năng là một.
- `window/`: cửa sổ (C#, WebView2), mỗi phiên Windows chỉ một. Mở lần nữa từ phần mềm khác thì ẩn hoặc hiện đúng cửa sổ đó.
- Ba phần mềm giữ phần làm việc của mình: SketchUp qua `desk.rb` của plugin, 3ds Max qua `vgd_max_mcp/ve.py`, AutoCAD qua `VGD_AutoCAD_MCP.exe khung`. Phần mềm nhận việc trả "vé" hoặc câu hỏi cho việc cần phép; bong bóng xét theo tin nhắn và cấp độ quyền, hỏi người dùng, rồi mới trả lời lại.
- SketchUp và 3ds Max chỉ nhận lệnh từ đúng chương trình trong `%LOCALAPPDATA%\Programs\VGD_AI_Chat`, có khoá đổi mỗi lần mở. Không nới đường nối cho Claude bên ngoài: công tắc và ô hỏi bên đó giữ nguyên.
- Không nhúng trình duyệt vào trong 3ds Max: trên Windows, trình duyệt kèm Qt 5.15 và 6.5 làm cả chương trình tắt ngang khi bấm vào ô nhắn, mất cảnh chưa lưu.
- Đoạn chat chung nằm trong thư mục dữ liệu của AI Chat trên máy (`shared.rb`). Không có gì gửi ra ngoài ngoài những gì khung chat trong SketchUp vẫn gửi cho hãng của model đang chọn.

## Cài, đóng gói

`python plugins/VGD_AI_Chat/dev/package.py <phiên bản>` rồi `python mcp/VGD_AI_Chat_Panel/dev/package.py <yymmdd>`: ra một gói zip, người dùng chạy một tệp `CAI_DAT.BAT` là cài cả ba. Phần SketchUp chép thẳng vào `Plugins` của từng bản từ 2022 trong thư mục người dùng, đúng tệp như trong .rbz. Cách cài cho người dùng: [HUONG_DAN.md](HUONG_DAN.md).

Gói kèm Ruby 3.2 (RubyInstaller) và Microsoft WebView2 SDK, giấy phép nằm trong `khung/giay_phep`.

## Trạng thái kiểm thử

- Đã test tự động trên Windows của GitHub Actions: cài bằng `CAI_DAT.BAT`, phần chat, cửa sổ và đường nối thật, chuột và bàn phím thật; ba phần mềm và Claude Code là giả.
- Chưa xác minh: SketchUp, 3ds Max, AutoCAD thật; Claude, Gemini, ChatGPT thật trong bong bóng này; máy có hai màn hình khác tỉ lệ phóng to.
