# Khung VGD AI Chat trong 3ds Max, AutoCAD

Khung chat của VGD AI Chat, mở ngay trong 3ds Max và AutoCAD, chung một đoạn chat với khung chat trong SketchUp: đang nhắn bên này, qua bên kia nhắn tiếp, bot nhớ hết. Mỗi lúc chỉ một bên chạy.

Phiên bản đi cùng VGD AI Chat: 0.5.1-beta.26. Chưa chạy thử trong 3ds Max và AutoCAD thật; xem "Trạng thái kiểm thử".

| Phần mềm | Khung chat |
| --- | --- |
| 3ds Max 2022 trở lên | Cửa sổ riêng, kiểu bong bóng nổi hoặc áp mép vùng nhìn, đi theo 3ds Max (menu VGD, VGD AI Chat) |
| AutoCAD 2022 trở lên | Cửa sổ riêng, kiểu bong bóng nổi hoặc áp mép vùng vẽ như trong SketchUp (lệnh `VGDCHAT`) |
| AutoCAD LT 2024 trở lên | Như AutoCAD |
| AutoCAD LT 2022, 2023 | Không có, vì hai bản đó không cho chạy AutoLISP |

## Cách làm

- `app/`: chương trình khung chat, chạy bằng Ruby đi kèm. Nó nạp đúng các tệp Ruby và trang giao diện của `plugins/VGD_AI_Chat`, chỉ thay những chỗ gắn với SketchUp. Nhờ vậy cấp độ quyền, luật xoá và lưu, model, quy tắc, kỹ năng ở ba phần mềm là một.
- `window/`: cửa sổ (C#, WebView2) dùng cho cả hai. Không nhúng trang vào trong cửa sổ 3ds Max: trên Windows, trình duyệt kèm Qt 5.15 và 6.5 (bản của 3ds Max 2022, 2025) làm cả chương trình tắt ngang khi bấm vào ô nhắn, tức là 3ds Max tắt theo và mất cảnh chưa lưu. Cửa sổ riêng có hỏng thì 3ds Max vẫn chạy.
- Trong phần mềm đang mở khung, khung chat tự xét quyền và hỏi: phần nối trả "vé" cho việc cần phép, khung chat xét theo tin nhắn và cấp độ quyền rồi gọi lại kèm vé (`vgd_max_mcp/ve.py`, `src/Khung.cs`). Với hai phần mềm còn lại thì bên đó tự hỏi như trước.
- Đoạn chat chung nằm trong thư mục dữ liệu của AI Chat trên máy (`shared.rb`). Không có gì gửi ra ngoài ngoài những gì khung chat trong SketchUp vẫn gửi cho hãng của model đang chọn.

## Cài, đóng gói

`python plugins/VGD_AI_Chat/dev/package.py <phiên bản>` rồi `python mcp/VGD_AI_Chat_Panel/dev/package.py <yymmdd>`: ra một gói zip có cả ba phần. Cách cài cho người dùng: [HUONG_DAN.md](HUONG_DAN.md).

Gói kèm Ruby 3.2 (RubyInstaller) và Microsoft WebView2 SDK, giấy phép nằm trong `khung/giay_phep`.

## Trạng thái kiểm thử

- Đã test tự động: khung chat thật với phần nối thật, 3ds Max giả, cửa sổ AutoCAD giả, chuột và bàn phím thật, Claude Code giả; cài bằng `CAI_DAT.BAT`; ba khung cùng mở trên Windows của GitHub Actions.
- Chưa xác minh: 3ds Max, AutoCAD, SketchUp thật; Claude, Gemini, ChatGPT thật trong hai khung này.
