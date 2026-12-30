# Bong bóng VGD AI Chat dùng chung

Một bong bóng chat nổi trên mọi cửa sổ của Windows, dùng cho SketchUp, 3ds Max và AutoCAD. Đang mở phần mềm nào thì bong bóng vẫn ở đó; nhắn một chỗ, bot làm ở cả ba.

Phiên bản đi cùng VGD AI Chat: 0.5.1-beta.41. Xem "Trạng thái kiểm thử".

| Từ đâu | Mở bong bóng |
| --- | --- |
| Màn hình Windows | Biểu tượng VGD AI Chat, không cần mở phần mềm nào |
| SketchUp 2022 trở lên | Nút VGD AI Chat trên thanh công cụ (cần cài plugin `plugins/VGD_AI_Chat`) |
| 3ds Max 2022 trở lên | Menu VGD, VGD AI Chat |
| AutoCAD 2022 trở lên, LT từ 2024 | Lệnh `VGDCHAT` |

- Trên đầu khung có ba ô ghi phần mềm nào đang mở file nào, đang làm ở đâu. Bấm ô thì mở phần mềm đó, đang mở thì đưa cửa sổ ra trước; chuột phải để chọn bản khác. Đèn đỏ là chưa mở, xanh là đang mở, vàng là còn thay đổi chưa lưu (AutoCAD LT không hỏi được nên không có vàng). Câu hỏi cho phép của cả ba hiện ngay trong bong bóng, ghi rõ phần mềm và file.
- Nút Ghi chú: chụp khung nhìn của cửa sổ đang mở, bấm lên hình để đánh số chỗ cần sửa, gõ, gửi một lần. Phần mềm cho biết món nằm dưới từng số.
- Nút Chụp vùng: kéo chọn một vùng bất kỳ trên màn hình, ảnh vào ô nhắn, ghi chú lên được. Dùng cho LayOut và phần mềm khác không nối được.
- Nhiều đoạn chat cùng làm, tối đa 4: đang làm mà mở chat mới thì đoạn cũ chạy tiếp phía sau, mỗi đoạn một ô trên đầu khung. Hai đoạn cần cùng một cửa sổ phần mềm (hoặc cùng một app Craft) thì đoạn sau chờ đoạn trước xong lượt.
- Một phần mềm mở nhiều cửa sổ mà tin nhắn chưa rõ file nào thì bot phải hỏi lại, không tự chọn.
- Hoàn tác cả lượt lùi phần bot vừa làm ở cả ba.
- Khung chat to nhỏ được: kéo mép hoặc góc phía đối diện nút tròn, có nút thu nhỏ và phóng to trên đầu khung; bong bóng đứng nguyên. Để kiểu Tự do thì nó là cửa sổ thường, có nút của Windows và ô trên thanh tác vụ.
- Bot nhắc tới file, thư mục có thật trên máy thì bấm vào tên là mở, nút nhỏ bên cạnh mở thư mục chứa nó.
- Nút App bên cạnh ba ô, phần Word, Excel, PowerPoint: bật phần mềm nào thì bot đọc, sửa thẳng trong file đang mở ở đó. Chỉ hiện khi máy có Office bản cài, tắt sẵn. Bản trước khi sửa được cất lại, lưu đè thì hỏi trước trừ khi tin nhắn đã nói rõ.
- Cũng nút App, phần app Craft: cho bot làm việc bằng mười app Craft của ArtCraft (GridCraft, PdfCraft, CADCraft, DeckCraft, FilmCraft, LightCraft, PhotoCraft, SoundCraft, VectorCraft, WordCraft), chỉ hiện khi máy đã cài. Tắt sẵn, bật từng app, chọn một thư mục; bot chỉ dùng file trong thư mục đó, lưu đè thì hỏi trước trừ khi tin nhắn đã nói rõ, và chép bản cũ lại. Không kèm app trong gói.
- Phần mềm cần làm chưa mở thì nhờ bot mở được, hoặc bấm ô của nó. Đóng hết cả ba thì khoảng nửa phút sau bong bóng tự tắt, trừ khi nó được mở từ biểu tượng ngoài màn hình: khi đó nó ở lại tới lúc người dùng tắt. Tắt tại chỗ: dấu x nhỏ hiện khi rê chuột vào nút tròn, hoặc nút ba gạch, Tắt bong bóng; có hỏi lại trước khi tắt.
- SketchUp đang mở thì trên đầu khung có thêm nút Comment: ghim lời dặn vào đúng món trên model. Bấm chọn chỗ trong SketchUp, gõ và quản lý trong bong bóng.
- Đoạn chat theo từng file: mở file nào thì các đoạn từng làm với file đó lên đầu danh sách, và bong bóng mời mở đoạn đó. Đoạn chat của khung riêng trong SketchUp ở các bản trước (kể cả đoạn đã cất) nằm chung trong danh sách này.
- Mục Claude bên ngoài: bật, tắt và trả lời câu hỏi cho Claude Code, app Claude đang làm trong SketchUp.
- SketchUp không còn khung chat riêng (từ beta.38). Chưa cài bong bóng thì nút trên thanh công cụ nhắc chạy `CAI_DAT.BAT`.

## Cách làm

- `app/`: phần chat, chạy bằng Ruby đi kèm. Nó nạp đúng các tệp Ruby và trang giao diện của `plugins/VGD_AI_Chat`, chỉ thay những chỗ gắn với SketchUp. Nhờ vậy cấp độ quyền, luật xoá và lưu, model, quy tắc, kỹ năng là một.
- `window/`: cửa sổ (C#, WebView2), mỗi phiên Windows chỉ một; cũng ở đây là phần tìm ba phần mềm trên máy (Program Files, registry, bản từng thấy chạy) và mở chúng. Mở lần nữa từ phần mềm khác thì ẩn hoặc hiện đúng cửa sổ đó.
- Cửa sổ có nền trong suốt: trang tự vẽ nút tròn, khung chat với mép mịn và bóng đổ. Phần chat chỉ cắt bớt chỗ trống, nới 14 điểm quanh mỗi hình, để chuột bấm xuyên qua được.
- Ba phần mềm giữ phần làm việc của mình: SketchUp qua `desk.rb` của plugin, 3ds Max qua `vgd_max_mcp/ve.py`, AutoCAD qua `VGD_AutoCAD_MCP.exe khung`. Phần mềm nhận việc trả "vé" hoặc câu hỏi cho việc cần phép; bong bóng xét theo tin nhắn và cấp độ quyền, hỏi người dùng, rồi mới trả lời lại.
- SketchUp và 3ds Max chỉ nhận lệnh từ đúng chương trình trong `%LOCALAPPDATA%\Programs\VGD_AI_Chat`, có khoá đổi mỗi lần mở. Đường nối cho Claude bên ngoài vẫn là máy chủ khác nằm trong SketchUp, tắt sẵn; bong bóng chỉ là chỗ bấm.
- App Craft: phần chat mở `gridcraft-cli mcp`, `pdfcraft-cli mcp` có sẵn trong app, chạy ngầm. Hai chương trình đó tự ghi đè không hỏi, GridCraft 0.20.0 còn đọc được file ở mọi chỗ trên máy, nên `app/craft.rb` không đưa thẳng công cụ của app cho model: chỉ có bộ công cụ riêng, lệnh theo danh sách cho phép, mọi đường dẫn đều kiểm trước. Tám app kia (`app/craft_kits.rb`) đi chung sáu công cụ `craft_*`, chọn app bằng tham số, nên bật thêm app không làm danh sách công cụ dài ra. Sáu app được dặn thêm chỉ đọc ghi trong thư mục đã chọn; FilmCraft 0.21.1 và LightCraft 0.24.0 không có cờ đó, nên chỉ có hàng rào của khung chat. SoundCraft lưu phiên thì tạo thêm thư mục `Audio Files` cạnh file.
- Word, Excel, PowerPoint: `app/office.rb` khai công cụ, xét đường dẫn; `app/office/noi.rb` chạy riêng một chương trình con cho mỗi phần mềm, nói chuyện với Office đang mở qua COM (`win32ole`). Tách riêng để Office có đứng chờ hộp thoại thì khung chat vẫn chạy. Cách làm dựa theo dự án office-mcp (MIT, `app/office/GIAY_PHEP.txt`), mã viết lại bằng Ruby. Không cho: macro, đường dẫn mạng, công thức gọi ra mạng hay file khác. Word không có lệnh chép bản đang mở nên bản cất là bản trên đĩa.
- Không nhúng trình duyệt vào trong 3ds Max: trên Windows, trình duyệt kèm Qt 5.15 và 6.5 làm cả chương trình tắt ngang khi bấm vào ô nhắn, mất cảnh chưa lưu.
- LayOut không cho chương trình khác điều khiển cửa sổ đang mở: Ruby API của LayOut chỉ chạy bên trong SketchUp và làm trên file .layout. Nên bot chỉ xem ảnh chụp vùng, và đọc, sửa file đã lưu bằng `layout_info`, `layout_edit` (cần mở SketchUp), ra file mới.
- Đoạn chat chung nằm trong thư mục dữ liệu của AI Chat trên máy (`shared.rb`). Ngoài tin nhắn, tệp và kết quả công cụ gửi cho hãng của model đang chọn thì không có gì gửi ra ngoài.

## Cài, đóng gói

`python mcp/VGD_AI_Chat_Panel/dev/package.py <yymmdd>`: ra một gói zip, người dùng chạy một tệp `CAI_DAT.BAT` là cài cả ba. Quay lại bản cũ thì chạy `CAI_DAT.BAT` của gói cũ. Phần SketchUp chép thẳng vào `Plugins` của từng bản từ 2022 trong thư mục người dùng, đúng tệp như trong .rbz. Cách cài cho người dùng: [HUONG_DAN.md](HUONG_DAN.md).

Gói kèm Ruby 3.2 (RubyInstaller) và Microsoft WebView2 SDK, giấy phép nằm trong `khung/giay_phep`. Ruby đã bỏ những phần khung chat không dùng (danh sách ở đầu `dev/package.py`), gồm cả `openssl`, `net/http`, `uri`, `csv`. Mã mới cần tới phần đã bỏ thì `package.py` báo và không đóng gói; bỏ tên đó khỏi danh sách để đưa lại vào.

## Trạng thái kiểm thử

- Đã test tự động trên Windows của GitHub Actions: cài bằng `CAI_DAT.BAT`, phần chat, cửa sổ và đường nối thật, chuột và bàn phím thật; ba phần mềm và Claude Code là giả.
- App Craft: test với GridCraft 0.20.0, PdfCraft 0.23.2, CADCraft 0.22.1, DeckCraft 0.21.0, FilmCraft 0.21.1, LightCraft 0.24.0, PhotoCraft 0.25.0, SoundCraft 0.21.0, VectorCraft 0.27.0, WordCraft 0.22.0 thật, cài từ bộ cài Windows của hãng; model vẫn là giả.
- Word, Excel, PowerPoint: phần tính chạy với Office giả (`dev/test_office.rb`); lớp COM của Windows và Ruby trong gói chạy với một Excel giả viết bằng C#; tên lệnh đã so với bộ khai báo của Microsoft (`dev/test_office_windows.py`). Chưa chạy với Office thật lần nào.
- Người dùng đã chạy beta.34 với SketchUp 2027, 3ds Max thật, ChatGPT và Gemini thật; các lỗi thấy được đã sửa ở beta.35 nhưng chưa chạy lại trên phần mềm thật.
- Chưa xác minh: comment, đoạn chat theo file và Claude bên ngoài qua bong bóng (beta.38) với SketchUp thật; AutoCAD thật; Gemini thật với cách cho phép mới của beta.35; máy có hai màn hình khác tỉ lệ phóng to.
