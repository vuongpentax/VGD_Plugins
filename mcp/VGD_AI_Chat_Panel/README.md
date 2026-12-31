# Bong bóng VGD AI Chat dùng chung

Một bong bóng chat nổi trên mọi cửa sổ của Windows, dùng cho SketchUp, 3ds Max và AutoCAD. Đang mở phần mềm nào thì bong bóng vẫn ở đó; nhắn một chỗ, bot làm ở cả ba.

Phiên bản đi cùng VGD AI Chat: 0.6.0-beta.13. Xem "Trạng thái kiểm thử".

| Từ đâu | Mở bong bóng |
| --- | --- |
| Màn hình Windows | Biểu tượng VGD AI Chat, không cần mở phần mềm nào |
| SketchUp 2022 trở lên | Nút VGD AI Chat trên thanh công cụ (cần cài plugin `plugins/VGD_AI_Chat`) |
| 3ds Max 2022 trở lên | Menu VGD, VGD AI Chat |
| AutoCAD 2022 trở lên, LT từ 2024 | Lệnh `VGDCHAT` |

- Trên đầu khung có ba ô ghi phần mềm nào đang mở file nào, đang làm ở đâu. Bấm ô thì mở phần mềm đó, đang mở thì đưa cửa sổ ra trước; chuột phải để chọn bản khác. Đèn đỏ là chưa mở, xanh là đang mở, vàng là còn thay đổi chưa lưu (AutoCAD LT không hỏi được nên không có vàng). Câu hỏi cho phép của cả ba hiện ngay trong bong bóng, ghi rõ phần mềm và file.
- Nút Ghi chú: chụp khung nhìn của cửa sổ đang mở, bấm lên hình để đánh số chỗ cần sửa, gõ, gửi một lần. Phần mềm cho biết món nằm dưới từng số.
- Nút Chụp vùng: kéo chọn một vùng bất kỳ trên màn hình, ảnh vào ô nhắn, ghi chú lên được. Dùng cho LayOut và phần mềm khác không nối được.
- Nhắn thêm lúc bot đang làm: tin xếp hàng trên ô nhắn (tối đa 10 cho mỗi đoạn chat), bot xong việc trước thì tự làm tới, mỗi tin một lượt. Chưa tới lượt thì sửa, bỏ được. Bấm Dừng hoặc gặp lỗi thì tin còn lại bị giữ tới khi bấm Làm tiếp. Tin chờ không trả lời câu xin phép; cấp độ quyền và luật xoá, lưu chỉ xét tin đó khi tới lượt nó.
- Thông báo của Windows ở góc màn hình khi bot cần cho phép, làm xong hết các tin, hoặc gặp lỗi. Không báo khi người dùng đang nhìn khung chat hoặc tự bấm Dừng. Bấm vào thì mở đúng đoạn chat; không cho phép được ngay trên thông báo.
- Nút Điều phối: bot của đoạn chat đó chỉ xem và chia việc, đưa bảng việc (tối đa 8), mỗi việc một phần mềm. Mỗi việc có nút Chat ngay trên dòng của nó để xem đoạn chat của bot làm việc đó. Bấm Chạy thì mỗi việc có một bot riêng, hai bot cùng lúc, chạy đúng thứ tự; số liệu của việc trước giao cho việc sau bằng phiếu có tên, giá trị, đơn vị, file nguồn, thiếu số hay đơn vị thì khung chat trả lại. Việc hỏng thì chỉ các việc chờ nó đứng lại. File nguồn bị sửa sau khi đo thì đo lại rồi mới làm tiếp.
- Đoạn chat dài thì tự rút gọn thành phiếu tóm tắt rồi làm tiếp từ phiếu, xem "Đoạn chat dài". Tắt được ở ô hạn mức cuối khung.
- Nhiều đoạn chat cùng làm, tối đa 4 (không tính các đoạn làm việc trong bảng): đang làm mà mở chat mới thì đoạn cũ chạy tiếp phía sau, mỗi đoạn một ô trên đầu khung. Hai đoạn cần cùng một cửa sổ phần mềm (hoặc cùng một app Craft) thì đoạn sau chờ đoạn trước xong lượt.
- Một phần mềm mở nhiều cửa sổ mà tin nhắn chưa rõ file nào thì bot phải hỏi lại, không tự chọn.
- Hoàn tác cả lượt lùi phần bot vừa làm ở cả ba, cho tin gần nhất.
- Khung chat to nhỏ được: kéo mép hoặc góc phía đối diện nút tròn, có nút thu nhỏ và phóng to trên đầu khung; bong bóng đứng nguyên. Để kiểu Tự do thì nó là cửa sổ thường, có nút của Windows và ô trên thanh tác vụ.
- Bot nhắc tới file, thư mục có thật trên máy thì bấm vào tên là mở, nút nhỏ bên cạnh mở thư mục chứa nó.
- Nút App bên cạnh ba ô, phần Word, Excel, PowerPoint: bật phần mềm nào thì bot đọc, sửa thẳng trong file đang mở ở đó. Chỉ hiện khi máy có Office bản cài, tắt sẵn. Bản trước khi sửa được cất lại, lưu đè thì hỏi trước trừ khi tin nhắn đã nói rõ.
- Cũng nút App, phần Phần mềm thiết kế: CorelDRAW (từ X4), Illustrator (từ CS5), Photoshop (từ CS5), tự dò bản có trên máy. Bot đọc, vẽ, sửa, xem ảnh, xuất file ngay trong file đang mở; Corel và Illustrator đúng cỡ mm. Archicad (25 tới 30): vẽ, sửa, đọc số liệu, xem ảnh, xuất bộ Publisher, cần người dùng tự cài thêm add-on miễn phí [Tapir](https://github.com/ENZYME-APD/tapir-archicad-automation/releases). Tắt sẵn, luật lưu và xoá như Office.
- Cũng nút App, phần app Craft: cho bot làm việc bằng mười app Craft của ArtCraft (GridCraft, PdfCraft, CADCraft, DeckCraft, FilmCraft, LightCraft, PhotoCraft, SoundCraft, VectorCraft, WordCraft), chỉ hiện khi máy đã cài. Tắt sẵn, bật từng app, chọn một thư mục; bot chỉ dùng file trong thư mục đó, lưu đè thì hỏi trước trừ khi tin nhắn đã nói rõ, và chép bản cũ lại. Không kèm app trong gói.
- Phần mềm cần làm chưa mở thì nhờ bot mở được, hoặc bấm ô của nó. Đóng hết cả ba thì khoảng nửa phút sau bong bóng tự tắt, trừ khi nó được mở từ biểu tượng ngoài màn hình: khi đó nó ở lại tới lúc người dùng tắt. Tắt tại chỗ: dấu x nhỏ hiện khi rê chuột vào nút tròn, hoặc nút ba gạch, Tắt bong bóng; có hỏi lại trước khi tắt.
- Mở cùng Windows (nút ba gạch, cũng có trong mục Điện thoại khi đã nối): tắt sẵn. Bật thì đăng nhập Windows xong bong bóng tự mở, thu gọn sẵn, không giành con trỏ; khung để tự do thì nằm dưới thanh tác vụ. Đó là một biểu tượng trong thư mục Startup của người dùng; Windows có thể tắt nó ở Task Manager, Startup apps, khi đó bật lại ở đó.
- SketchUp đang mở thì trên đầu khung có thêm nút Comment: ghim lời dặn vào đúng món trên model. Bấm chọn chỗ trong SketchUp, gõ và quản lý trong bong bóng.
- Đoạn chat theo từng file: mở file nào thì các đoạn từng làm với file đó lên đầu danh sách, và bong bóng mời mở đoạn đó. Đoạn chat của khung riêng trong SketchUp ở các bản trước (kể cả đoạn đã cất) nằm chung trong danh sách này.
- Mục Claude bên ngoài: bật, tắt và trả lời câu hỏi cho Claude Code, app Claude đang làm trong SketchUp.
- Mục Điện thoại (Telegram): nhắn từ điện thoại, bot làm trên máy này rồi trả lời về điện thoại. Tắt sẵn, xem "Điện thoại qua Telegram". Đang bật thì bong bóng không tự tắt khi đóng hết phần mềm.
- SketchUp không còn khung chat riêng (từ beta.38). Chưa cài bong bóng thì nút trên thanh công cụ nhắc chạy `CAI_DAT.BAT`.

## Cách làm

- `app/`: phần chat, chạy bằng Ruby đi kèm. Nó nạp đúng các tệp Ruby và trang giao diện của `plugins/VGD_AI_Chat`, chỉ thay những chỗ gắn với SketchUp. Nhờ vậy cấp độ quyền, luật xoá và lưu, model, quy tắc, kỹ năng là một.
- `window/`: cửa sổ (C#, WebView2), mỗi phiên Windows chỉ một; cũng ở đây là phần tìm ba phần mềm trên máy (Program Files, registry, bản từng thấy chạy) và mở chúng. Mở lần nữa từ phần mềm khác thì ẩn hoặc hiện đúng cửa sổ đó.
- Cửa sổ có nền trong suốt: trang tự vẽ nút tròn, khung chat với mép mịn và bóng đổ. Phần chat chỉ cắt bớt chỗ trống, nới 14 điểm quanh mỗi hình, để chuột bấm xuyên qua được.
- Ba phần mềm giữ phần làm việc của mình: SketchUp qua `desk.rb` của plugin, 3ds Max qua `vgd_max_mcp/ve.py`, AutoCAD qua `VGD_AutoCAD_MCP.exe khung`. Phần mềm nhận việc trả "vé" hoặc câu hỏi cho việc cần phép; bong bóng xét theo tin nhắn và cấp độ quyền, hỏi người dùng, rồi mới trả lời lại.
- SketchUp và 3ds Max chỉ nhận lệnh từ đúng chương trình trong `%LOCALAPPDATA%\Programs\VGD_AI_Chat`, có khoá đổi mỗi lần mở. Đường nối cho Claude bên ngoài vẫn là máy chủ khác nằm trong SketchUp, tắt sẵn; bong bóng chỉ là chỗ bấm.
- App Craft: phần chat mở `gridcraft-cli mcp`, `pdfcraft-cli mcp` có sẵn trong app, chạy ngầm. Hai chương trình đó tự ghi đè không hỏi, GridCraft 0.20.0 còn đọc được file ở mọi chỗ trên máy, nên `app/craft.rb` không đưa thẳng công cụ của app cho model: chỉ có bộ công cụ riêng, lệnh theo danh sách cho phép, mọi đường dẫn đều kiểm trước. Tám app kia (`app/craft_kits.rb`) đi chung sáu công cụ `craft_*`, chọn app bằng tham số, nên bật thêm app không làm danh sách công cụ dài ra. Sáu app được dặn thêm chỉ đọc ghi trong thư mục đã chọn; FilmCraft 0.21.1 và LightCraft 0.24.0 không có cờ đó, nên chỉ có hàng rào của khung chat. SoundCraft lưu phiên thì tạo thêm thư mục `Audio Files` cạnh file.
- Word, Excel, PowerPoint: `app/office.rb` khai công cụ, xét đường dẫn; `app/office/noi.rb` chạy riêng một chương trình con cho mỗi phần mềm, nói chuyện với Office đang mở qua COM (`win32ole`). Tách riêng để Office có đứng chờ hộp thoại thì khung chat vẫn chạy. Cách làm dựa theo dự án office-mcp (MIT, `app/office/GIAY_PHEP.txt`), mã viết lại bằng Ruby. Không cho: macro, đường dẫn mạng, công thức gọi ra mạng hay file khác. Word không có lệnh chép bản đang mở nên bản cất là bản trên đĩa.
- Phần mềm thiết kế: `app/design.rb` khai công cụ, đi chung đường xét quyền, chương trình con và chỗ cất bản cũ với Office; `app/design/` là phần nói chuyện với từng phần mềm. Bot chỉ gọi được các việc đã khai (vẽ khung, chữ, đường, hàn, dim, xuất...), không gửi được mã chạy trong phần mềm. Cả lần gọi là một bước Ctrl+Z. Chữ giữ là chữ, thiếu font thì báo chứ không thay; font VNI, TCVN3 thì tự đổi mã. Bản cất là file trên đĩa, giữ 5 bản gần nhất, file trên 300 MB thì không cất. Illustrator, Photoshop chỉ nhận mã ExtendScript qua COM, nên `adobe.rb` gửi đúng mã viết sẵn (`*.jsx`) kèm tham số dạng dữ liệu. Cách gọi vài lệnh Corel học từ CorelX và coreldraw_mcp (MIT, `app/design/GIAY_PHEP.txt`).
- Archicad không có COM: từ bản 25 nó tự nghe lệnh JSON ở cổng 19723 tới 19743 trong máy, `app/design/archicad.rb` gửi thẳng vào đó. Lệnh có sẵn của hãng ít, nên phần đọc kỹ, vẽ, sửa đi qua add-on Tapir (MIT). Gói không kèm và không tự tải Tapir. Bot chỉ gọi được 211 lệnh trong `app/design/archicad_lenh.json` (làm bằng `dev/bang_lenh_archicad.py` từ tài liệu Tapir), đã bỏ các lệnh ghi file, mở, đóng dự án, chạy lệnh menu; lưu và xuất đi đường `app_save`, `arch_publish` có xét quyền. Tapir từ 2.2.0 thì cả lần gọi là một bước Ctrl+Z và lỗi giữa chừng tự trả lại như cũ; bản cũ hơn làm từng lệnh. Dự án Teamwork: bot không tự gửi thay đổi lên máy chủ.
- Không nhúng trình duyệt vào trong 3ds Max: trên Windows, trình duyệt kèm Qt 5.15 và 6.5 làm cả chương trình tắt ngang khi bấm vào ô nhắn, mất cảnh chưa lưu.
- LayOut không cho chương trình khác điều khiển cửa sổ đang mở: Ruby API của LayOut chỉ chạy bên trong SketchUp và làm trên file .layout. Nên bot chỉ xem ảnh chụp vùng, và đọc, sửa file đã lưu bằng `layout_info`, `layout_edit` (cần mở SketchUp), ra file mới.
- Đoạn chat chung nằm trong thư mục dữ liệu của AI Chat trên máy (`shared.rb`). Ngoài tin nhắn, tệp và kết quả công cụ gửi cho hãng của model đang chọn thì không có gì gửi ra ngoài.

## Bot điều phối

`app/jobs.rb` (bảng và luật, không dính tới model hay cửa sổ), `app/jobs_room.rb` (chạy bảng), `app/huong_dan/dieu_phoi.md` (lời dẫn), trang ở `ui/jobs.js` của plugin.

1. Chạy bảng là việc của khung chat, không phải của model: xem ai xong, mở bot mới, chuyển số liệu đều không tốn lượt nào của bot điều phối. Bot điều phối chỉ chạy khi người dùng nhắn.
2. Bot điều phối xét quyền như cấp Plan nên không sửa được gì. Bot làm việc dùng cấp độ quyền đang chọn, chỉ thấy công cụ của đúng một phần mềm.
3. Lời giao do bot điều phối viết **không bao giờ là lời cho phép**: `Gate` xét như tin có giọng nói. Bảng đưa ra hay vừa sửa thì phải người dùng bấm Chạy mới làm.
4. Ba lựa chọn nằm ở đầu `app/jobs.rb`: `TOGETHER` (mấy bot cùng lúc), `SHOW_SHEET` (dừng cho người dùng xem phiếu trước khi giao việc sau), `MODEL` (model của các bot làm việc).
5. Bảng nằm trong đoạn chat (`bang`), tắt mở lại vẫn còn, việc đang dở ghi là đã dừng và chờ bấm Chạy tiếp.
6. Hết hạn mức, mất mạng, chưa đăng nhập thì cả bảng dừng, vì việc nào chạy tiếp cũng hỏng theo.
7. Từ điện thoại: chia việc, thêm việc lúc bảng đang chạy, bấm Chạy, Chạy tiếp, Dừng hết, Làm lại, Bỏ, xem đoạn chat của từng việc (nút Chat 1, Chat 2...) đều làm được. Bảng mới hay vừa thêm việc là một tin mới, tin cũ mất nút; còn lại thì đổi tại chỗ. Bảng đang điều khiển từ đâu (`board_hand`) thì câu xin phép của mọi việc trong bảng tới thẳng đó, không xét có ai ở máy hay không. Bảng chia ở máy mà chờ người (bấm Chạy, hỏng, cần hỏi) thì qua điện thoại theo đúng cách của câu hỏi, xem mục Điện thoại.

## Đoạn chat dài

`app/brief.rb` (khi nào, viết gì, chép kèm gì), `app/brief_room.rb` (chạy), trang ở `ui/brief.js` của plugin.

1. Tin nào cũng phải gửi lại cả đoạn chat cũ. Trong đoạn mẫu, chừng một nửa phần đó là kết quả công cụ đã dùng xong (danh sách món, số đo, ảnh). Claude Code, Codex tự rút gọn rất trễ, nên khung chat làm sớm hơn.
2. Xong một lượt mà đoạn đã dài (`Brief::LONG` với Claude, `Brief::HISTORY` với hãng không báo) thì nhờ chính bot đó viết phiếu, ngay lúc hãng còn nhớ sẵn đoạn chat nên đọc lại rẻ. Claude thì viết ở một nhánh riêng, cuộc trò chuyện cũ không bị đụng.
3. Tin sau mở cuộc trò chuyện mới, gửi kèm: phiếu, tin người dùng đã nhắn (nguyên văn, mỗi tin tối đa 1.200 ký tự, tất cả 6.000), hai lượt cuối, ảnh và tệp đã gửi, ghi chú trên ảnh chưa xong. Còn thiếu thì bot tìm bằng `old_chat`.
4. Phiếu **không bao giờ là lời cho phép**, và bot được dặn đo lại số trước khi sửa theo số đó. Phần nối 3ds Max, AutoCAD vẫn bắt xem cảnh trước khi sửa ở cuộc mới.
5. Không rút gọn: đoạn điều phối đang có bảng, đoạn làm một việc của bảng, kế hoạch đang chờ duyệt, lượt vừa hỏng. Lập phiếu hỏng thì giữ đoạn đầy đủ.

Đo ngày 30/12/2026 bằng Claude Code 2.1.358 thật, khung chat thật, máy chủ của hãng và 3ds Max giả; cùng một đoạn mẫu 40 tin. Số token là ước tính (3,2 ký tự một token, ảnh 640), quy về giá của phần gửi mới: đọc lại từ bộ nhớ đệm tính 0,1, ghi bộ nhớ đệm tính 2.

| | beta.3 | beta.4 |
| --- | --- | --- |
| Cả 40 tin | 679 nghìn | khoảng 475 nghìn, nhẹ hơn 30% (có tính công lập phiếu) |
| Phần gửi kèm ở tin thứ 40 | khoảng 60 nghìn | khoảng 18 nghìn |

Đoạn ngắn hơn chừng 20 tin thì gần như không khác. Rút gọn sớm hơn (30 nghìn) thì nhẹ thêm nhưng phải lập phiếu nhiều lần hơn, dễ rơi chi tiết, nên chọn 40 nghìn. Chưa so câu trả lời của model thật trước và sau khi rút gọn; Gemini và ChatGPT chưa đo.

## Nhật ký màn hình

`app/nhat_ky.rb` (khi nào ghi, cất ở đâu), `app/man_hinh.rb` và `window/ManHinh.cs` (chụp), `window/GhepPhim.cs` (ghép video), `ui/diary.js` của plugin (trang).

1. Tắt sẵn. Bật thì mỗi lần bot gọi một công cụ sửa (không tính công cụ chỉ xem) là chụp cửa sổ phần mềm đó và ghi giờ, phần mềm, việc, file. Các bước sát nhau dưới 2 giây thì chung một ảnh.
2. Bot không biết có nhật ký, không nhận ảnh nào, nên không tốn token. Chụp và ghép ở tiến trình riêng, ưu tiên thấp, bot không phải chờ.
3. Một lượt nhắn là một cuốn; bảng điều phối thì cả bảng một cuốn. Xong thì ghép H.264 1600 x 900 bằng Media Foundation của Windows, rồi bỏ ảnh rời. Video được giữ dưới 45 MB để bot Telegram gửi được (Telegram giới hạn 50 MB), nhiều bước quá thì mỗi bước hiện ngắn lại, cả video không quá 10 phút.
4. Windows bản N chưa cài Media Feature Pack thì không có bộ làm video: giữ ảnh và tạo trang lật từng ảnh. Không kèm ffmpeg, vì thêm hơn chục MB cho mọi người mà ít máy cần.
5. Cửa sổ bị che, nằm ở màn hình khác vẫn chụp được. Đang thu nhỏ thì chỉ mở ra khi không có ai ở máy, không giành con trỏ. Máy khoá màn hình hoặc phần mềm đang bận thì có thể không chụp được: khi đó nhờ SketchUp, 3ds Max, AutoCAD tự vẽ khung nhìn, thưa nhất 20 giây một lần; phần mềm khác thì ghi lý do.
6. Cất trong `nhat_ky` cạnh các đoạn chat, tối đa 1 GB, quá thì bỏ cuốn cũ nhất. Khung chat tắt ngang thì lần sau ghép nốt.

## Điện thoại qua Telegram

`app/phone.rb` (ghép, nhận, gửi, nút bấm), `app/phone_menu.rb` (lệnh và bảng chọn), `app/phone_file.rb` (gửi file), `app/chuyen_file.rb` (file nào gửi được, chép vào Google Drive), `app/han_muc.rb` (chữ của hạn mức), `app/phone_watch.rb` (báo khi bot dừng, nút gỡ), `app/phone_room.rb` (chỗ dính vào từng đoạn chat), `app/lam_tiep.rb` (tự hẹn làm tiếp), `app/man_hinh.rb` và `window/ManHinh.cs` (chụp cửa sổ, hộp thoại), `app/phone/` (gọi Telegram, WinHTTP, DPAPI, đổi chữ).

1. Bot do người dùng tự tạo bằng BotFather, nên không có máy chủ nào của mình. Máy này tự hỏi Telegram có tin mới không (`getUpdates`), không mở cổng nào ra mạng.
2. Ghép: dán mã bot ở máy tính, quét mã QR hoặc nhắn 8 số, rồi người ngồi ở máy bấm xác nhận đúng tên tài khoản. Mã sống 10 phút, gõ sai 5 lần thì bỏ. Sau đó chỉ nghe đúng tài khoản đó, trong khung chat riêng với bot; ai khác nhắn thì bỏ qua, không trả lời.
3. Mã bot và tài khoản được nghe nằm chung một khối khoá bằng DPAPI của Windows (`dien_thoai.json`): chép qua máy khác hay sửa tay đều không dùng được. Mã không hiện lại trên trang, không ghi nhật ký, không gửi cho model; `Gate`, `Guard` không cho bot đọc, ghi tệp này. Chương trình khác chạy cùng tài khoản Windows thì DPAPI không chặn được.
4. Khác với Claude bên ngoài: chữ từ chương trình bên ngoài không bao giờ là lời người dùng, nên cũng không bấm phép từ đó được. Điện thoại đã ghép là chính người dùng: tin là lời của họ, và **nút bấm trên điện thoại là cho phép**. Nhưng **chữ trong tin thì không**: không biết được tin gõ hay đọc bằng micro của bàn phím, nên xử như tin có giọng nói, `Consent` không xét, ô "Được lưu file đang mở" không áp dụng. Việc cần phép luôn phải bấm. Tin chuyển tiếp thì ghi rõ là chữ của người khác.
5. Nút bấm: mỗi nút mang mã ngẫu nhiên gắn với đúng một câu hỏi, dùng một lần. Quá 30 phút, hoặc bấm lúc máy mất mạng, thì không tính và hỏi lại. Mở lại khung chat thì mọi nút cũ hết hiệu lực. Lệnh dài thì gửi đủ thành tệp trước rồi mới hỏi; gửi không được thì chỉ bấm được ở máy tính.
6. Tin tồn lúc máy tắt, ngủ, mất mạng quá 2 phút: hỏi có làm không. Lệnh /dung, /moi tồn thì bỏ. Tin gửi lúc bot đang bận thì vào chung hàng chờ với tin gõ ở máy; /dung giữ các tin chờ lại rồi hỏi làm tiếp hay bỏ. Telegram chỉ giữ tin 24 giờ.
7. Việc nhắn ở máy tính thì ở lại máy tính. Riêng khi bot cần hỏi mà câu hỏi còn treo và máy không ai đụng chuột, bàn phím 60 giây (hoặc điện thoại vừa được dùng sau lần cuối đụng máy), câu hỏi được gửi qua điện thoại, ghi rõ là việc nhắn ở máy tính. Có người ở máy mà để 3 phút không ai bấm (`PATIENCE`) thì cũng gửi. Bấm bên nào trước thì tính bên đó. Từ câu hỏi đó, lời và kết quả của lượt cũng gửi qua điện thoại; có người trả lời ở máy thì thôi gửi. Câu hỏi của Claude bên ngoài vẫn chỉ hỏi ở máy tính.
8. Sáu cấp độ quyền và luật xoá, lưu dùng đúng `Gate` như tin ở máy tính, cho cả ba hãng. Chủ dự án chọn (31/12/2026): điện thoại đổi được mọi cấp, kể cả bật Bypass và Toàn quyền lần đầu, sau một lời cảnh báo và một nút xác nhận riêng. Đổi lúc bot đang làm thì từ lượt sau mới áp dụng, muốn liền thì có nút dừng rồi làm tiếp.
9. Ai vào được tài khoản Telegram đã ghép thì sai việc được máy: khoá theo tài khoản, không khoá theo chiếc điện thoại. Nên bật mật khẩu hai lớp của Telegram.
10. Tin thoại: máy này tự nghe ra chữ rồi mới giao cho bot, xem "Giọng nói". Chưa có: nhận tệp.
11. Lượt nhắn ở máy tính mà xong hoặc hỏng lúc máy không có người (`Phone#ending`): lời cuối, lý do hỏng và nút gỡ được gửi qua điện thoại. Có người đụng máy sau lúc xong thì thôi.
12. Đang làm thì cứ 10 giây xem cửa sổ các phần mềm một lần, bằng tiến trình riêng (`VGD_AI_Chat.exe viec`), phần mềm có treo thì khung chat không treo theo. Hộp thoại thấy hai lần liền mới báo, một hộp báo một lần; bảng tiến trình chỉ có nút Cancel thì bỏ qua. Hộp thoại không dùng nút của Windows (3ds Max vẽ bằng Qt) thì không đọc được nút, chỉ gửi ảnh và cho bấm Enter hoặc Esc.
13. Ảnh /chup, ảnh hộp thoại đi qua máy chủ Telegram, và chỉ gửi khi người dùng gọi hoặc khi có hộp thoại đang chặn. Bot không có công cụ nào gọi được phần chụp và bấm này.
14. Tự làm tiếp chỉ có ở Toàn quyền: hết hạn mức thì chờ tới giờ hãng báo mở lại, quá tải hay mất mạng thì chờ 2 phút rồi dài dần, tối đa 6 lần. Nhắn tin mới, bấm Dừng là hết hẹn.
15. Không làm từ điện thoại được: ghép máy, đăng nhập lại tài khoản của hãng, cài phần mềm, hộp thoại quyền quản trị (UAC), mở máy, đánh thức máy, mở khoá màn hình. Màn hình đang khoá thì có thể không chụp được cả cửa sổ; ba phần mềm chính vẫn tự vẽ được khung nhìn.
16. Gửi file: chỉ khi người dùng bấm đúng tên file, chỉ tới tài khoản đã ghép, kể cả ở Toàn quyền. Bot không có công cụ nào dẫn tới phần này. Nút hiện khi lượt vừa xong có ghi file ra đĩa (trong thư mục dự án hoặc chỗ bot có nhắc); file cũ chỉ được nhắc tên thì không tính. File của chính khung chat (mã khoá, đoạn chat, cài đặt) thì không gửi. File gốc thì hỏi lại, có nút nhờ bot xuất ảnh hoặc PDF.
17. File quá 50 MB (mức của Bot API) thì chép vào `GUI KHACH` trong Google Drive trên máy: ghi tên tạm rồi mới đổi tên, trùng tên thì thêm số, ổ đĩa phải còn dư 1 GB. Drive tự tìm được khi là ổ ảo mang nhãn Google Drive hoặc thư mục có dấu của Drive trong `desktop.ini`; không chắc, hoặc có hơn một, thì hỏi rồi nhớ (`thu_muc_gui`). Khung chat không biết Drive đã đẩy lên xong chưa, không tạo link chia sẻ.
18. Lời thường (`app/phone/loi_thuong.rb`): cả tin phải khớp trọn một mẫu ngắn mới tính là lệnh, còn lại đều gửi cho bot. Bot đang làm hay đang hỏi thì ít mẫu hơn.
19. /hanmuc: ChatGPT hỏi được ngay; Claude chỉ báo số trong lúc trả lời; Gemini chỉ hỏi khi bấm nút và hiện nguyên chữ của hãng.

## Giọng nói

Nghe: `nghe/` (VGD_nghe.exe, dựng từ [TinyASR](https://github.com/dkaraush/tinyasr)), `app/nghe.rb`, `app/nghe_chu.rb`, `app/voice_room.rb`, `app/phone_voice.rb`. Đọc: `doc/` (VGD_doc.exe, dựng từ [vina-tts](https://github.com/musknguyen-dev/vina-tts)), `app/doc.rb`, `app/doc_chu.rb`, `app/doc_room.rb`. Chung: `app/goi_tieng.rb`. Trang: `ui/voice.js`, `ui/read.js` của plugin.

1. Nghe và đọc đều chạy trên máy này. Chỉ có hai lần gọi ra mạng là tải gói tiếng Việt 39 MB và gói giọng 97 MB từ GitHub, đúng SHA-256 ghi trong mã mới nhận, để trong thư mục dữ liệu (`nghe/`) nên cập nhật khung chat không phải tải lại. Phải người dùng bấm mới tải (tin thoại đầu tiên thì tự tải gói nghe và báo trên Telegram).
2. Tiếng thu được xoá ngay khi nghe xong. Bot không có công cụ nào thu tiếng, nghe hay đọc.
3. Tên phần mềm nghe theo âm ("sờ két up") được đổi lại đúng tên (`Heard`). Số thì giữ nguyên như nghe được, in ra cho người dùng soi: máy có thể nghe dính số ("1200 sâu 600" thành "126600").
4. Khung chat: chữ vào ô, người dùng tự gửi. Telegram: có số, có lời xoá hay lưu đè, hoặc nghe chưa chắc thì gửi lại lời nghe được kèm nút, bấm Đúng mới giao cho bot, kể cả ở Toàn quyền. Tin nói không bao giờ vào `Consent`.
5. Đọc trả lời: chỉ đoạn đang hiện, chỉ lượt nhắn ở máy tính, tối đa khoảng 700 ký tự, chia đoạn ngắn để dừng được ngay. Đang thu micro thì trang không phát tiếng, để micro khỏi nghe lại lời bot.
6. Giọng do vina-tts dựng sẵn, giấy phép Apache 2.0. Không dùng phần chép giọng người khác, phần Supertonic (giấy phép riêng) và phần gọi mạng của vina-tts. Giấy phép đủ bộ nằm trong `khung/giay_phep`.
7. Hai chương trình dựng trên GitHub Actions (`vgd-ai-chat-nghe.yml`, `vgd-ai-chat-doc.yml`) từ đúng commit ghi trong đó, có `Cargo.lock`, rồi ghi vào `win/` kèm SHA256SUMS; `package.py` kiểm lại.

Đo trên máy chủ Windows của GitHub: đọc câu 7,7 giây hết 1 giây, cao nhất 159 MB bộ nhớ. Nghe thử giọng người thật (bộ mẫu công khai) sai khoảng 5% số chữ. Chưa đo với giọng Quảng Nam.

## Cập nhật ngay trong khung chat

`app/cap_nhat.rb` (khi nào xem, báo, chờ bot xong), `app/cap_nhat/ban.rb` (chọn bản trên GitHub, tải, kiểm gói), `app/cap_nhat/cai.rb` (cất bản cũ, chạy bộ cài, trả lại), `ui/update.js` của plugin (trang).

1. Chỉ xem GitHub Release của `vuongpentax/VGD_Plugins`, tag `vgd-ai-chat-v<phiên bản>`, tệp `VGD_AI_Chat_v<phiên bản>[_yymmdd].zip`. Đẩy mã lên nhánh thì không ai được báo; có Release mới báo. Xem lúc mở và mỗi 6 giờ, không gửi gì về máy hay người dùng.
2. Lời phát hành phải có dòng `SHA-256: <mã>` và khớp mã GitHub tự tính cho tệp; thiếu, lệch, sai kho, sai tên thì coi như không có bản đó. Mã này chặn gói hỏng, gói bị tráo; không chặn được khi tài khoản GitHub của chủ dự án bị chiếm.
3. Chỉ người dùng bấm (trên trang, hoặc nút trên Telegram đã ghép) mới cài. Bot không có công cụ nào cho việc này.
4. Bấm rồi thì tải, chờ mọi đoạn chat, bảng việc, tin chờ, nhật ký xong hết mới tắt khung chat. Trình cài chạy bằng Ruby trong gói mới, cất bản đang dùng vào `cap_nhat/ban_cu`, chạy đúng `CAI_DAT.BAT` của gói đó, mở lại, rồi chờ trang báo chạy được trong 2 phút. Không thấy báo thì trả lại bản cũ.
5. Phần mềm đang mở thì không đụng tới, ghi lại và cập nhật phần đó khi nó đóng. Trong lúc đó phần nối bản cũ vẫn làm việc với khung chat mới.
6. Mất điện đúng lúc đang chép tệp thì khung chat có thể không mở lên: chạy lại `CAI_DAT.BAT`. Đoạn chat, cài đặt nằm chỗ khác nên không mất.

Đăng một bản: đóng gói, rồi `python mcp/VGD_AI_Chat_Panel/dev/dang_ban.py <gói.zip> [tệp ghi tên riêng]`. Nó soi gói xem có lẫn đường dẫn, địa chỉ mail, tên riêng không, rồi in tên bản, tag, lời phát hành (lấy từ mục của bản đó trong `RELEASE_NOTES`) và đường dẫn mở sẵn trang tạo Release. Nó không đăng gì. Danh sách tên riêng để ngoài repo.

`.github/workflows/vgd-ai-chat-release.yml` làm trọn việc đó bằng một lần bấm trên GitHub (Actions, Đăng bản VGD AI Chat, Run workflow, gõ đúng số phiên bản); chỉ chạy khi mọi bài test của commit đó đã đạt. GitHub chỉ cho bấm khi tệp này đã nằm trên `main`.

## Cài, đóng gói

`python mcp/VGD_AI_Chat_Panel/dev/package.py <yymmdd>`: ra một gói zip, người dùng chạy một tệp `CAI_DAT.BAT` là cài cả ba. Quay lại bản cũ thì chạy `CAI_DAT.BAT` của gói cũ. Phần SketchUp chép thẳng vào `Plugins` của từng bản từ 2022 trong thư mục người dùng, đúng tệp như trong .rbz. Cách cài cho người dùng: [HUONG_DAN.md](HUONG_DAN.md).

Gói kèm Ruby 3.2 (RubyInstaller) và Microsoft WebView2 SDK, giấy phép nằm trong `khung/giay_phep`. Ruby đã bỏ những phần khung chat không dùng (danh sách ở đầu `dev/package.py`), gồm cả `openssl`, `net/http`, `uri`, `csv`. Mã mới cần tới phần đã bỏ thì `package.py` báo và không đóng gói; bỏ tên đó khỏi danh sách để đưa lại vào.

## Trạng thái kiểm thử

- Đã test tự động trên Windows của GitHub Actions: cài bằng `CAI_DAT.BAT`, phần chat, cửa sổ và đường nối thật, chuột và bàn phím thật; ba phần mềm và Claude Code là giả.
- App Craft: test với GridCraft 0.20.0, PdfCraft 0.23.2, CADCraft 0.22.1, DeckCraft 0.21.0, FilmCraft 0.21.1, LightCraft 0.24.0, PhotoCraft 0.25.0, SoundCraft 0.21.0, VectorCraft 0.27.0, WordCraft 0.22.0 thật, cài từ bộ cài Windows của hãng; model vẫn là giả.
- Word, Excel, PowerPoint: phần tính chạy với Office giả (`dev/test_office.rb`); lớp COM của Windows và Ruby trong gói chạy với một Excel giả viết bằng C#; tên lệnh đã so với bộ khai báo của Microsoft (`dev/test_office_windows.py`). Chưa chạy với Office thật lần nào.
- CorelDRAW: chỉ chạy với Corel giả (`dev/test_design.rb`, tên lệnh theo tài liệu của Corel). Illustrator, Photoshop: mã `.jsx` chạy thật trong Node với cây đối tượng giả (`dev/adobe_gia.cjs`), tên lệnh đã so với bộ khai báo Types-for-Adobe (Illustrator 2015.3, 2022; Photoshop 2015.5). Phần hỏi Windows về bản cài, cửa sổ đang mở chạy trên Windows thật. Archicad: chạy với một Archicad giả nghe đúng kiểu lệnh qua cổng (`dev/archicad_gia.rb`), tên lệnh và tham số theo tài liệu Tapir ngày 30/12/2026. Chưa chạy với CorelDRAW, Illustrator, Photoshop, Archicad thật bản nào.
- Người dùng đã chạy beta.34 với SketchUp 2027, 3ds Max thật, ChatGPT và Gemini thật; các lỗi thấy được đã sửa ở beta.35. Chạy lại ngày 30/12/2026 thì ảnh khung nhìn 3ds Max vẫn sáng lóa; sửa tiếp ở beta.45, chưa chạy lại trên 3ds Max thật.
- Xem và bấm hộp thoại của script 3ds Max (`max_window`): `dev/test_tools.rb` với cửa sổ giả, `dev/test_man_hinh_windows.py` với cửa sổ Windows thật. Chưa thử với hộp thoại của 3ds Max thật.
- Điện thoại: `dev/test_dien_thoai.py`, `dev/test_dien_thoai_lenh.py` (lệnh, báo khi dừng), `dev/test_dien_thoai_file.py` (gửi file, hạn mức, mở phần mềm), `dev/test_loi_thuong.rb` với Telegram giả (`dev/telegram_gia.py`), màn hình giả, ổ đĩa giả, khung chat và đường nối thật; `dev/test_man_hinh_windows.py` chụp và bấm hộp thoại trên cửa sổ thật của Windows, chưa phải của SketchUp, 3ds Max, AutoCAD, và ghép video bằng Media Foundation thật; `dev/test_dien_thoai_windows.rb` với WinHTTP, DPAPI thật và một lần hỏi máy chủ thật của Telegram bằng mã bịa. Người dùng đã nhắn bằng bot thật; gửi file gần 50 MB, Google Drive thật và số hạn mức thật trên Telegram thì chưa thử.
- Nhắn thêm lúc bot đang làm: `dev/test_hang_cho.py`, `dev/test_dien_thoai.py` với Claude Code giả và Telegram giả. Chưa chạy với Claude, Gemini, ChatGPT thật.
- Rút gọn đoạn dài: `dev/test_phieu.rb`, `dev/test_rut_gon.py` với Claude Code, Codex, Antigravity giả. Chưa chạy với tài khoản thật, nên chưa biết phiếu của từng model kỹ tới đâu.
- Toàn quyền từ đầu tới cuối, không ai bấm: `dev/test_toan_quyen.py` (SketchUp giả, 3ds Max giả, Claude Code giả, đường nối thật).
- Bot điều phối: `dev/test_bang_viec.rb` (luật của bảng), `dev/test_dieu_phoi.py` với SketchUp giả, 3ds Max giả, Claude Code giả, đường nối thật; phần điện thoại trong `dev/test_dien_thoai.py` và `dev/test_dien_thoai_dieu_phoi.py` (Photoshop giả, Corel giả chạy song song, Telegram giả). Chưa chạy với model thật nên chưa biết bot chia việc có khéo không, và chưa chạy với phần mềm thật.
- Cập nhật: `dev/test_cap_nhat.rb`, `dev/test_cap_nhat.py` với GitHub giả, Telegram giả, trình cài giả; `dev/test_cap_nhat_windows.py` cài đè thật trên Windows từ gói cũ lên gói mới và trả lại khi hỏng, vẫn với GitHub giả. Chưa cập nhật từ một Release thật, và chưa thử khi SketchUp, 3ds Max, AutoCAD thật đang mở.
- Giọng nói: `dev/test_nghe.rb` (đổi tên, bắt số, chữ để đọc; trên Windows tải gói thật rồi đọc ra tiếng và tự nghe lại), `dev/test_giong_noi.py` với chương trình nghe, đọc giả và Telegram giả, `dev/test_giong_noi_ui.cjs` của plugin với micro giả của Chromium. Chưa thử với micro, loa thật, chưa nhận tin thoại Telegram thật.
- Chưa xác minh: comment, đoạn chat theo file và Claude bên ngoài qua bong bóng (beta.38) với SketchUp thật; AutoCAD thật; Gemini thật với cách cho phép mới của beta.35; máy có hai màn hình khác tỉ lệ phóng to.
