# Bong bóng VGD AI Chat dùng chung

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. Phần chat là mã của `plugins/VGD_AI_Chat`, đọc `CLAUDE.md` của plugin đó trước. File này chỉ ghi phần riêng.

## Thông tin

- Không phải plugin SketchUp: một chương trình Ruby, một cửa sổ C#, cài cùng hai phần nối `mcp/VGD_3dsMax_MCP`, `mcp/VGD_AutoCAD_MCP`.
- Phiên bản: không có số riêng, đi theo `VERSION` của VGD AI Chat; ghi lại ở `README.md`.
- Cài vào `%LOCALAPPDATA%\Programs\VGD_AI_Chat` (`ruby/`, `app/`, `chat/`, `VGD_AI_Chat.exe`). Dữ liệu dùng chung với plugin (`Store.root`); lỗi ghi ở `khung_loi.txt`, trình duyệt của cửa sổ ở `trinh_duyet/`.

## Cấu trúc

- `window/Khung.cs`: cửa sổ WebView2, mỗi phiên Windows một cái. Sự kiện `VGD_AI_Chat_chung`: chương trình mở sau báo cái đang chạy ẩn hoặc hiện rồi thoát. Sự kiện `VGD_AI_Chat_tat`: bộ cài bảo nó tắt. Sự kiện `VGD_AI_Chat_mo`: bấm biểu tượng ngoài màn hình lần nữa, thì hiện và bung chứ không ẩn. Tham số `hien` (SketchUp mở khi Claude bên ngoài cần hỏi): đang chạy rồi thì thôi, không đụng gì. Tham số `cung_windows` (biểu tượng trong Startup): thu gọn sẵn (`khung.rb` nhận `gon`), không giành con trỏ, đang chạy rồi thì thôi. Cửa sổ trong suốt; trang báo qua `chrome.webview`: `tron`, `vuong` (đã biết vẽ kiểu nào, cho hiện), `keo` (vừa kéo nút tròn, cửa sổ tự chạy theo chuột), `tu_do`, `gan` (khung tự do như cửa sổ thường, hay bong bóng và áp mép), `phan_mem` (xin danh sách phần mềm), `cung_windows` (hỏi có đang mở cùng Windows không), `cung_windows 1`, `cung_windows 0` (bật, tắt; tình trạng là có hay không tệp trong Startup, không ghi ở đâu khác), `mo <su|max|cad> <số thứ tự>`.
- `window/PhanMem.cs`: ba phần mềm trên máy (cài bản nào, đang chạy không, biểu tượng), mở hoặc đưa ra trước. Trang chỉ gửi được số thứ tự trong danh sách do nó tự tìm, không gửi được đường dẫn.
- `window/ChupVung.cs`: chụp một vùng màn hình, trang báo `chup`, ảnh trả về trang bằng tin `anh_chup`. Chỉ chạy khi người dùng bấm: không làm công cụ cho bot gọi, không ghi ảnh ra đĩa.
- `window/ThongBao.cs`: thông báo của Windows (NotifyIcon) và biểu tượng ở khay khi có thông báo chưa xem. `app/notice.rb` quyết báo gì (`BAO {...}`), cửa sổ quyết có hiện không. Bấm vào thì trang nhận `mo_doan`.
- `window/VGD_AI_Chat.ico`: hình chú robot của `icon.svg` trên nền nâu của theme.
- `app/khung.rb`: phần chat, `VGD_AI_Chat.exe` mở nó kèm số cửa sổ. Nói với cửa sổ qua stdout (`TRANG`, `HIEN`, `LEN`, `PHANMEM`, `TAT`), xem đầu tệp.
- `app/ui.rb`: thay cho `Sketchup`, `UI` của SketchUp, chỉ những hàm khung chat gọi. `app/page.rb`, `app/bridge.js`: đưa trang cho trình duyệt qua cổng trong máy, có khoá mỗi lần mở một khác.
- `app/apps.rb`: đường tới từng cửa sổ của ba phần mềm, chọn cửa sổ. `app/panel_tools.rb`: công cụ, vé và câu hỏi. `app/panel.rb`: `Panel < Chat`, chỉ thay các hàm chừa sẵn trong `chat.rb`; `EveryUndo` là hoàn tác ở cả ba. `app/window_dock.rb`: chỗ đặt trên màn hình. Ghi chú trên khung nhìn: `Panel#note_view` gọi `vgd/goc_nhin` (trả ảnh và `goc`, dữ liệu riêng của từng phần mềm), `Panel#note_spot` gọi `vgd/cho` kèm `goc` đó (trả tên món `cho`, chỗ cho bot `tai`); phần mềm không phải nhớ gì.
- `app/parts.rb`, `app/huong_dan/*.md`: hướng dẫn gửi cho model, chia theo phần mềm. `chung.md` gửi luôn, phần khác chỉ gửi khi phần mềm đó mở hoặc app Craft đó bật. Phần đã gửi ghi trong `huong_dan` của đoạn chat và giữ tới hết cuộc trò chuyện với hãng; phần thêm giữa chừng đi trong tin nhắn, vì Claude Code giữ nguyên lời dẫn của lượt đầu.
- `app/su_side.rb`: hai mục mà việc nằm trong SketchUp, trang ở đây: comment ghim, Claude bên ngoài. Chỉ chuyển lần bấm của người dùng, không có công cụ cho model. Số của câu hỏi là `<tiến trình>:<số>` vì gom của mọi cửa sổ.
- Đoạn chat theo file nằm trong `app/panel.rb` (`chats_in_files`, `about?`, `offer`): đoạn mới nhớ file trong `cac_tep`; đoạn của khung chat trong SketchUp ở các bản trước nằm ở `Store.chat_file(<đường dẫn .skp>)` kèm `old`, mở và ghi ngay tại tệp đó. Chat mới hay xoá một đoạn không được làm mất đoạn khác trong cùng tệp.
- `app/rooms.rb`: nhiều đoạn chat cùng làm. Mỗi đoạn là một `Panel` đủ bộ (đường nối, công cụ, `Gate`, hoàn tác, bản riêng của các lớp hãng, thư mục tệp của lượt); trang chỉ nói với một đoạn, là `Page#dialog`. `Rooms#claim` giữ cửa sổ phần mềm cho một đoạn tới hết lượt. Thêm trạng thái dùng chung giữa các đoạn thì để ở `Rooms`, đừng để ở biến của lớp.
- `app/queue_room.rb`: tin gửi lúc bot đang làm. `QueueRoom` đặt chồng lên `Panel` sau `PhoneRoom`, mỗi đoạn chat một hàng chờ, tin từ điện thoại vào chung. Tới lượt thì đi đúng đường của một tin thường (`start_turn`), nên cấp độ quyền, `Consent` chỉ xét tin đó. `held`: tin bị giữ sau khi dừng hoặc lỗi. Trang: `ui/queue.js` của plugin.
- `app/jobs.rb`, `app/jobs_room.rb`: bot điều phối. `Jobs` là bảng và luật (thử bằng `dev/test_bang_viec.rb`), `JobsRoom` đặt chồng lên `Panel` sau cùng, một đoạn chat có thể là đoạn điều phối (`boss?`) hoặc đoạn làm một việc (`job?`). Ba chỗ chừa sẵn trong `chat.rb` cho nó: `turn_mode`, `engine_mode`, `plan_turn?`. Lời do bot điều phối viết đi qua `by_boss`, chữ không bao giờ tới `Consent`; đừng mở đường nào khác. Trang: `ui/jobs.js` của plugin.
- `app/craft.rb`: GridCraft, PdfCraft của ArtCraft. `Craft` giữ hàng rào thư mục (cài đặt `thu_muc_craft`), `Grid` và `Pdf` là bộ công cụ cho model. Tìm app ở chỗ cài mặc định và khoá registry `App Paths`; bật tắt nằm trong cài đặt `noi` (`grid`, `pdf`).
- `app/craft_kits.rb`: tám app Craft kia, lớp `Kit` với sáu công cụ `craft_*` dùng chung (AppLinks ghép một lần cho mọi app đang bật). Mỗi app một lớp nhỏ: nhóm lệnh cho chạy (`GROUPS` trừ `CLOSED`), lệnh đọc file (`LOADS`), ghi file (`MAKES`, `FOLDERS`), cờ mở app.
- `app/office.rb`: Word, Excel, PowerPoint đang mở. Mỗi phần mềm một lớp `OfficeApps::App` (dùng cách nói chuyện của `Links::Cad`), khai công cụ, xét đường dẫn, trả `Job` để `PanelTools#in_office` hỏi phép. `app/office/noi.rb` là chương trình con, `com.rb` là phần chung (gọi lại khi Office bận, cất bản cũ `keep`, `steps`), `excel.rb`, `word.rb`, `ppt.rb` là từng phần mềm. Bật tắt trong cài đặt `noi` (`excel`, `word`, `ppt`).
- `app/phone.rb`: điện thoại qua Telegram: ghép, nhận tin, câu hỏi có nút. `app/phone_room.rb`: `PhoneRoom` đặt chồng lên `Panel` (`prepend`), mọi lời, câu hỏi, ảnh của lượt bắt đầu từ điện thoại đi qua đây; `@by_phone` là lượt đó; `@away` là lượt nhắn ở máy tính mà câu hỏi đã gửi qua điện thoại (`Phone#later`, `ask_away`, `PhoneLink::Idle` đo bao lâu không ai đụng máy). `app/phone/telegram.rb`: gọi Bot API và `Line`, hai luồng phụ chỉ đẩy kết quả vào hàng đợi, luồng chính lấy ở `Phone#tick`. `app/phone/web.rb`: WinHTTP, DPAPI. `app/phone/words.rb`: Markdown sang HTML của Telegram. Trang: `ui/phone.js` của plugin, có bộ vẽ mã QR.
- `installer/CAI_DAT.BAT`, `dev/package.py`: gói cài. Ruby và WebView2 tải lúc đóng gói, kiểm SHA-256, không commit.

## Kiểm thử

- Linux: `ruby dev/test_tools.rb`; `ruby dev/test_craft.rb` (hàng rào và danh sách lệnh của app Craft, không cần app); `python3 dev/test_chung.py <Test.exe>`, với `Test.exe` là bộ test của phần nối AutoCAD dựng bằng mcs. `dev/win_process_linux.rb` thay chỗ mở chương trình con. Đặt `VGD_TEST_CRAFT` là thư mục có `<app>-cli` của mười app bản Linux thì `test_chung.py` chạy thêm với app thật; trên Windows `test_windows.py` tải, kiểm SHA-256 rồi cài cả mười app.
- Windows: `dev/test_windows.py` đóng gói, cài rồi chạy tất cả với bản đã cài, kể cả cửa sổ thật với chuột và bàn phím (`test_cua_so.py`), chỉ trên GitHub Actions (`vgd-ai-chat-panel-tests.yml`).
- Office: `ruby dev/test_office.rb` với `dev/office_gia.rb` thay lớp WIN32OLE (Linux và Windows). `dev/test_office_windows.py` (chỉ GitHub Actions, `test_windows.py` gọi) chạy `noi.rb` bằng Ruby trong gói với `dev/ExcelGia.cs` qua COM thật, và so tên lệnh COM với bộ khai báo của Microsoft.
- Hàng chờ, có gì thì báo: `python3 dev/test_hang_cho.py` (Linux và Windows). Thông báo hiện thật: `dev/test_thong_bao.py` (chỉ GitHub Actions).
- Bot điều phối: `ruby dev/test_bang_viec.rb`, `python3 dev/test_dieu_phoi.py` (Linux và Windows).
- Điện thoại: `python3 dev/test_dien_thoai.py` với `dev/telegram_gia.py`; trên Linux `dev/web_linux.rb` thay WinHTTP, DPAPI. Bản đã cài trên Windows chạy qua `dev/khung_dien_thoai.rb`, vì bản thật cố ý không có cách đổi địa chỉ Telegram. `dev/test_dien_thoai_windows.rb` thử WinHTTP, DPAPI thật.
- `dev/claude_gia.py` là Claude Code giả: gọi công cụ theo lời dặn viết trong tin nhắn. `dev/sketchup_gia.rb` là SketchUp giả với `desk.rb` thật. Đạt không có nghĩa là chạy được trên phần mềm thật.

## Quy tắc riêng

- Không chép mã chat ra đây. Cần khác thì thêm hàm chừa sẵn vào `chat.rb`, rồi thay trong `panel.rb`.
- Hướng dẫn và mô tả công cụ gửi kèm mọi tin nhắn, nên giữ gọn: điều chỉ đúng với một phần mềm để ở phần của nó, điều mô tả công cụ đã nói thì không lặp lại, lưu ý riêng của một app Craft để ở `NOTE` trong `craft_kits.rb`. Luật an toàn luôn nằm ở `huong_dan/chung.md`. Danh sách công cụ không được đổi giữa cuộc trò chuyện nếu không cần, vì hãng phải đọc lại cả đoạn từ đầu.
- Người dùng bấm trong bong bóng mới là cho phép. Vé (`_meta.ve_vgd`) chỉ dùng một lần, đúng y việc đã xin. Câu hỏi nào cũng phải ghi phần mềm và file.
- Tin trong hàng chờ không được trả lời câu xin phép nào, không được vào `Consent` trước khi tới lượt.
- Có hơn một cửa sổ mà chưa chọn rõ thì từ chối, không đoán. Cửa sổ đã chọn đóng rồi thì không tự nhảy qua cửa sổ khác trong cùng lượt.
- App Craft không tự rào: chúng ghi đè không hỏi và GridCraft đọc được mọi file. Không đưa thẳng công cụ hay lệnh của app cho model, không tin cờ giới hạn thư mục của app; lệnh mới phải thêm vào danh sách cho phép trong `craft.rb` và khai rõ file nó đọc, ghi. Danh sách công cụ hai app gộp lại dưới 13.000 ký tự, sáu công cụ `craft_*` dưới 4.500.
- Tám app trong `craft_kits.rb`: `Kit#fenced` chặn đường dẫn ở mọi tham số không khai trong `LOADS`, `MAKES`, `FOLDERS`. App lên bản mới thì coi lại lệnh nào nhận file (`list_commands` của app) trước khi mở thêm nhóm. FilmCraft tự thêm đuôi vào tên file khi `format` không khớp đuôi, nên `format` luôn đi theo đuôi.
- Office: chương trình con không hỏi phép, nên đường dẫn, quyền phải xét xong ở `office.rb`, `panel_tools.rb` trước khi gọi. Sửa file nào cũng phải qua `editable` để cất bản cũ trước. Dùng lệnh COM có sau Office 2013 thì phải có đường lui và thêm vào `NEWER` trong `test_office_windows.py`. Danh sách công cụ mỗi phần mềm dưới 4.500 ký tự, cả ba dưới 9.500.
- Điện thoại: chữ trong tin không được vào `Consent`; người khác tài khoản đã ghép thì không trả lời gì. Mã bot nằm trong địa chỉ gọi Telegram, nên không ghi địa chỉ vào lỗi hay nhật ký. Mã chạy ở luồng phụ của `Line` không được đụng tới khung chat. `post` nhận bảng khoá chữ, đừng thêm tham số có tên vào nó.
- Khoá trong `noi_khung/` chỉ dùng cho bong bóng; model không được đọc (`gate.rb`, `guard.rb`).
- Không nhúng trình duyệt vào tiến trình của 3ds Max, AutoCAD (lý do ở `README.md`).
- Khoảng nới `Bubble::PAD` (14) phải khớp `--pad` trong `ui/index.html`; mọi thứ trang vẽ quanh nút tròn và khung, kể cả bóng đổ và lúc đang chuyển động, phải nằm gọn trong đó, không thì lộ mép cắt. `Bubble::SHRINK` phải dài hơn chuyển động thu của trang.
- Thông báo của Windows không được có nút cho phép: phép chỉ bấm được ở chỗ đọc đủ câu hỏi.
- Bong bóng không được giành con trỏ khi người dùng đang ở phần mềm khác.
- `CAI_DAT.BAT` không tự tắt phần mềm đang mở, không đụng plugin khác trong `Plugins`, không tự gỡ VGD Claude Chat, không đổi Loading Policy của SketchUp. Một phần hỏng thì các phần kia vẫn cài và cuối cùng phải báo.
- `CAI_DAT.BAT` chỉ dùng chữ ASCII, xuống dòng CRLF. `window/*.cs` chỉ dùng cú pháp C# 5; thêm tệp thì thêm cả vào lệnh csc trong `CAI_DAT.BAT` và `dev/package.py`.
