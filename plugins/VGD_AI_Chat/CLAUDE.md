# VGD AI Chat

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD AI Chat. Namespace: `VGD::AiChat`.
- Loader: `runtime/vgd_ai_chat.rb` (nạp `vgd_ai_chat/main`).
- Menu: Extensions → VGD → VGD AI Chat (VGD AI Chat, Tải lại code). Toolbar: `VGD AIC`, một nút ẩn / hiện bong bóng chung (`Desk.toggle_bubble`). SketchUp không có khung chat riêng (icon `icon.svg`, bản gốc là `ai_chat` trong `shared/VGD_ICON_SYSTEM_PREVIEW.html`).
- Phiên bản: `VERSION` trong `runtime/vgd_ai_chat/version.rb`, loader đọc từ đó; README ghi lại số này. Đóng gói cần có `RELEASE_NOTES_v<x.y.z>.md`.
- Tên cũ: VGD Claude Chat (tới 0.5.1-beta.23). Giữ nguyên các tên cũ sau vì đổi là mất dữ liệu của người dùng: thư mục `%LOCALAPPDATA%\VGD_Claude_Chat` nếu đã có (`Store::FOLDERS`, `outside/bridge.js`), các bảng `VGD_ClaudeChat_*` trong model, khoá theme `vgd.claude_chat.theme`, `preferences_key` của hộp thoại, mã lớp phủ comment. Gate chặn bot đụng cả hai tên. Bản cũ còn cài thì `old_version?` trong `main.rb` không cho chạy.
- SketchUp tối thiểu: 2022 (Ruby 2.7). Chỉ chạy trên Windows.
- Dữ liệu người dùng: `%LOCALAPPDATA%\VGD_AI_Chat` (`settings.json`, `quy_tac.json`, `kinh_nghiem.json`, `chats/`, `skills/`, `skills_tat/`, `sao_luu/`, `app_claude/`, `run_<pid>/`). Trong model chỉ lưu comment ghim (bảng thuộc tính `Pins::TABLE`) và dấu hoàn tác của lượt chat và của Claude bên ngoài (`TurnUndo::TABLE`).

## Cấu trúc

- `runtime/vgd_ai_chat/`:
  - `main.rb`: menu, toolbar, theo dõi đổi file, Tải lại code, danh sách file `CODE_FILES` (dùng chung cho lúc khởi động và lúc tải lại).
  - `chat.rb`: nối giao diện với các phần dưới; chỉ là lớp gốc cho `Panel` của bong bóng, không ai mở nó trong SketchUp. `store.rb`: cài đặt và đoạn chat theo từng file `.skp`. `skills.rb`: gói kỹ năng (Claude tự nạp, hãng khác đọc qua công cụ `read_skill`). `rules.rb`: quy tắc chung của người dùng cho cả ba hãng. `prompt.md`: hướng dẫn gửi kèm cho model.
  - `tab.rb`: một file đang mở và phần khung chat gắn với nó. Trong `chat.rb`, `@tab` là tab đang hiện, `@work` là tab của lượt đang chạy; code của một lượt phải dùng `@work` và `log_work`, không dùng `Sketchup.active_model`. Công cụ đụng model đi qua `Chat#when_here`.
  - `engines.rb`: mỗi hãng một lớp (Claude, Gemini, ChatGPT): tìm chương trình, lệnh cài, đăng nhập, dựng lệnh cho một lượt, đổi sự kiện về dạng chung. Thêm hãng mới chỉ sửa file này.
  - `turn.rb`: chạy một lượt hỏi đáp ngầm và đọc dần kết quả. `setup.rb`: cài và đăng nhập bằng nút bấm. `win_process.rb`: chạy chương trình không hiện cửa sổ, dừng cả cây tiến trình.
  - `gate.rb`: cổng quyền chung cho ba hãng, sáu cấp độ và luật cứng khi lưu, xoá. `full_access.rb`: cấp Toàn quyền, chỉ trả lời chạy hoặc từ chối, không bao giờ hỏi. `stash.rb`: cất bản cũ trước khi đè, xoá, đổi tên ở cấp đó, danh sách và Lấy lại (trang: `ui/kept.js`). `consent.rb`: đọc tin nhắn người dùng xem có nói rõ file nào không. `guard.rb`: chặn xoá, ghi đè, chạy chương trình ngay lúc lệnh Ruby đang chạy, theo đường dẫn thật. Ô "Được lưu file đang mở" (`save_open` trong `settings.json`) chỉ mở cho `Model#save` vào đúng file: xem `Gate#saves_open?` và `Guard#in_place?`. `plugin_commands.rb`: danh sách lệnh Megasu chỉ vẽ, chọn, xem; lệnh ngoài danh sách phải hỏi.
  - `megasu_tools.rb`: nói chuyện với chương trình MCP của Megasu (`%LOCALAPPDATA%\Megasu\mcp`), chọn đúng cửa sổ SketchUp này. Bot chỉ thấy hai công cụ `megasu`, `megasu_doc`; mọi lần gọi qua `Gate#megasu`. Bước vẽ của Megasu được `OwnUndo`, `TurnUndo` mượn dấu (`borrow`) để vẫn lùi được.
  - `risk.rb`: xếp loại lệnh Ruby (việc rủi ro, chỉ đọc). `ruby_runner.rb`: chạy lệnh Ruby của bot, huỷ thao tác vẽ dở khi lỗi, ngắt khi quá giờ.
  - `pins.rb`: comment ghim trên model (lưu, chữ ký người viết, tìm lại món). `pin_view.rb`: vẽ số lên khung nhìn (lớp phủ, công cụ đặt ghim). `pin_panel.rb`: ngăn Comment, phần nằm trong SketchUp; do `Desk` giữ, trang ở bong bóng (`app/su_side.rb`).
  - `meter.rb`: đồng hồ của lượt, token của lượt từ số cộng dồn. `limits.rb`: hạn mức 5 giờ và tuần. `models.rb`: danh sách và tên thật của model. `query.rb`: chạy lệnh hỏi công cụ của hãng ngoài lượt chat, dùng chung cho hai file đó.
  - `builder.rb`: dựng nhiều khối hộp trong một thao tác. `solids.rb`: đo theo toạ độ thật, tìm khối chồng nhau (phần `class << self` là phép tính thuần, không gọi SketchUp).
  - `editor.rb`: công cụ `modify`, sửa món có sẵn; cắt gọt trên bản phóng to rồi thay hình ngay trong định nghĩa của món. `shape.rb`: phép tính trên các mặt của món (trong hay ngoài khối, cạnh lồi, lưỡi vát và bo), không gọi SketchUp.
  - `layout_book.rb`: đọc, sửa file LayOut trên bản chép, xuất PDF, thay `.skp` nhúng trong gói `.layout`. Tên file ra do `Tools#layout_targets` chọn, không bao giờ là file đang có.
  - `tag_kinds.rb`: đoán tag là sàn, tường, đèn...; không đoán được thì trả nil để hỏi, không gán bừa. `survey.rb`: chia model thành món và phòng. `takeoff.rb` (bóc khối lượng), `checkup.rb` (soát, chỉ đọc), `scenes.rb` (tạo scene) đều dùng `Survey`.
  - `turn_undo.rb`: hoàn tác cả lượt. `own_undo.rb`: bot tự lùi lần sửa gần nhất của nó, chỉ khi chứng minh được không lùi trúng việc của người khác. `shot.rb`: chụp theo scene, món, góc chuẩn; `view_state.rb`: nhớ và trả lại góc nhìn, dùng chung với `scenes.rb`. `changes.rb`: phần người dùng tự sửa giữa hai lượt. `backup.rb`: chép `.skp` trước khi bot sửa.
  - `guides.rb`: hướng dẫn kỹ thuật kèm plugin, mỗi tệp `huong_dan/*.md` là một chủ đề của công cụ `guide`. `teach.rb`: tách file `.md` người dùng đưa vào thành quy tắc, kinh nghiệm hoặc kỹ năng. `experience.rb`: kinh nghiệm và đề xuất đang chờ. `ui/teach.js`: phía trang của ba mục đó.
  - `mcp_server.rb`, `tools.rb`: máy chủ công cụ trong SketchUp (chạy Ruby, dựng khối hộp, đo, xem model, chụp khung nhìn, xem tiếp kết quả dài, xem ảnh dán, đọc và trả lời comment, hỏi cho phép).
  - `dock.rb`: khung chat áp mép vùng vẽ như tray, đi theo cửa sổ, thu gọn. `bubble.rb`: kiểu bong bóng nổi, nằm trong `Dock`; cỡ nút tròn, khoảng hở, ô lời nhắn phải khớp với CSS của `body.bubble`, `#bubble` trong `ui/index.html`. `soft?`: cửa sổ trong suốt của bong bóng chung, trang tự vẽ mép và chuyển động (`body.soft`); hộp thoại SketchUp luôn là false. `win_window.rb`: hỏi vị trí cửa sổ và dời khung chat bằng hàm của Windows (Fiddle), tính bằng điểm ảnh thật.
  - `outside.rb`: cho Claude Code, app Claude trên cùng máy dùng các công cụ đó (mục Claude bên ngoài): bật tắt, khoá, hỏi phép, nhiều cửa sổ, hoàn tác riêng. `outside_server.rb`: cổng riêng, kế thừa `McpServer`. `mcpb.rb`, `outside/bridge.js`: gói cài và cầu nối cho app Claude. `outside/huong_dan.md`: hướng dẫn gửi kèm kết quả đầu tiên. `windows.rb`: các cửa sổ SketchUp đang mở, chọn theo tên file. `relay.rb`: chuyển một lần gọi sang cửa sổ khác. Việc chuyển đi luôn kèm đường dẫn file, cửa sổ nhận phải so lại (`Outside#wrong_file`).
  - `desk.rb`, `peer.rb`: chỗ bong bóng chung nhờ việc trong SketchUp. Cổng riêng, chỉ nhận chương trình trong thư mục cài của bong bóng; việc nào cũng qua `Gate`, `Guard`, `Tools`, câu hỏi gửi về bong bóng. Không dùng chung phiên, khoá hay công tắc với `outside.rb`. `vgd/khung`, `vgd/ghim`, `vgd/ngoai` là việc người dùng bấm trên trang (comment, Claude bên ngoài): bot không có công cụ nào dẫn tới đó. Có gì đổi thì gọi `changed`, bong bóng xem `dem` trong tệp của cửa sổ rồi hỏi lại.
  - `shared.rb`: đoạn chat của bong bóng chung, và chuyện mỗi lúc chỉ một bên chạy, tất cả qua tệp trong `Store.root`. Bong bóng (`mcp/VGD_AI_Chat_Panel`) chạy **đúng mã trong thư mục này** ngoài SketchUp, với `Sketchup.active_model` là nil: đổi `CODE_FILES`, `Chat`, `Tab`, `Tools`, `Links`, `Dock`, `ui/index.html` thì chạy cả test bên đó. Chỗ nào bên đó cần khác thì có hàm riêng để thay (`first_tab`, `new_links`, `new_tools`, `new_dock`, `own_tools`, `place_line`, `old_list`, `undone_line`), không viết `if` theo tên phần mềm.
  - `Gate#linked`: việc cần phép trong phần mềm đang chứa khung chat. Phần nối trả vé ghi loại việc và file, `Gate` xét như với lệnh Ruby; `ro` là false (đường dẫn ghép, nằm trong biến) thì tin nhắn không được tính là đã nhờ, phải hỏi.
  - `links.rb`: khung chat dùng 3ds Max, AutoCAD qua hai phần nối trong `mcp/`. Công cụ bên đó đi qua máy chủ của khung chat, `Tools#linked` chỉ được làm chặt thêm quyền, không bao giờ nới. `relay.rb` dùng chung với phần nhiều cửa sổ. Thư mục cài đặt của hai phần nối được `Gate#own_roots` giữ như thư mục của khung chat.
  - `voice.rb`: gửi Win + H để mở nhập giọng nói của Windows, chỉ khi bong bóng không có phần nghe trên máy. Phần nhận ra chữ nói nằm trong `ui/index.html` (`watchKey`, `watchInput`); tin có chữ nói thì `Gate` nhận `text` rỗng, không bao giờ được tính là lời cho phép.
  - `ui/voice.js` (thu tiếng, dải soi số), `ui/read.js` (phát tiếng bot đọc): việc nặng ở `mcp/VGD_AI_Chat_Panel/app` (`voice_room.rb`, `doc_room.rb`). Đang thu thì không phát tiếng. Test: `node dev/test_giong_noi_ui.cjs` với micro giả của Chromium.
  - `attachments.rb`: tệp gửi kèm tin nhắn (nhận từng khúc, lấy chữ, giữ trong thư mục tạm). `office.rb`: đọc `.docx`, `.xlsx`, `.pptx` bằng Ruby thuần. `dxf.rb`: tóm tắt DXF. `ui/files.js`: phía trang (loại tệp nào nhận, lý do từ chối, đọc và vẽ PDF).
  - `places.rb`, `ui/places.js`: file, thư mục bot nhắc tới thành nút. Trang đoán chữ giống đường dẫn, Ruby xem có thật không. Chữ của bot là dữ liệu: chỉ nhận đường dẫn có ổ đĩa, không hỏi thử đường dẫn mạng, loại không nằm trong `OPENS` thì chỉ chỉ chỗ nằm.
  - `sent_files.rb`: bản chép ảnh, tệp đã gửi (`Store.root/da_gui/`), để xem lại từ đoạn chat; tự dọn khi không đoạn chat nào nhắc tới. `ui/viewer.js`: khung xem trong trang; `Dock#wide=` nới khung ra trong lúc xem.
  - `notes.rb`: ghi chú đánh số trên ảnh, từ lúc trang gửi tới lúc đánh dấu xong; nằm trong dòng tin ở đoạn chat (`gui[].ghi`, `gc`). `note_view.rb`: chụp khung nhìn SketchUp và tìm món dưới chỗ chấm theo tia nhớ kèm ảnh. `ui/notes.js`: phần chấm số trong khung xem. Chữ trong ghi chú không bao giờ đi vào `Consent`.
  - `ui/queue.js`: tin chờ phía trên ô nhắn của bong bóng chung; phần chạy nằm ở `mcp/VGD_AI_Chat_Panel/app/queue_room.rb`. Chưa nhận tin `queue` nào thì trang như không có hàng chờ.
  - `ui/jobs.js`: nút Điều phối và bảng chia việc; phần chạy nằm ở `mcp/VGD_AI_Chat_Panel/app/jobs_room.rb`. Chưa nhận tin `board` thì không hiện gì.
  - `ui/brief.js`: phiếu tóm tắt trong đoạn chat, công tắc Tự rút gọn; phần chạy nằm ở `mcp/VGD_AI_Chat_Panel/app/brief_room.rb`. Chưa nhận tin `brief` thì không hiện gì.
  - `ui/diary.js`: mục Nhật ký màn hình của bong bóng chung; phần chạy ở `mcp/VGD_AI_Chat_Panel/app/nhat_ky.rb`.
  - `ui/update.js`: mục Cập nhật và dòng báo có bản mới của bong bóng chung; phần chạy ở `mcp/VGD_AI_Chat_Panel/app/cap_nhat.rb`. Trang chỉ chuyển lần bấm, lời phát hành luôn đặt bằng `textContent`.
  - `ui/phone.js`: mục Điện thoại (Telegram) của bong bóng chung và bộ vẽ mã QR; phần chạy nằm ở `mcp/VGD_AI_Chat_Panel/app/phone.rb` và các tệp `phone_*.rb` cạnh đó. `dien_thoai.json` được `Gate`, `Guard` giữ như `settings.json`.
  - `ui/vendor/`: pdf.js và core-js đóng gói bằng `dev/pdf_bundle/build.mjs`, không sửa tay.
  - `ui/index.html`: giao diện (HTML, CSS, JS trong một file); `ui/vgd-theme/`: bộ theme chung.
- `dev/`: test và `package.py`.
- `HUONG_DAN.md`: hướng dẫn cho người dùng cuối.

## Kiểm thử

Chạy từ `plugins/VGD_AI_Chat`:
- `ruby dev/test_places.rb`: nhận, mở file bot nhắc tới.
- `ruby dev/test_engines.rb`: dựng lệnh và đọc sự kiện của từng hãng. Mẫu sự kiện của Gemini và ChatGPT lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật.
- `ruby dev/test_tools.rb`: công cụ SketchUp trả về gọn mà vẫn xem được hết, cỡ ảnh, xếp loại lệnh rủi ro và lệnh chỉ đọc (SketchUp giả, chỉ chạy ngoài SketchUp).
- `ruby dev/test_toan_quyen.rb`: cấp Toàn quyền: loạt file bị đè, xoá, đổi tên, lệnh máy, vé của phần mềm khác, chỗ cấm, hết chỗ trống, lấy lại (file thật trong thư mục tạm, chỉ chạy ngoài SketchUp). Có người bấm trong test này là hỏng.
- `ruby dev/test_gate.rb`: năm cấp độ còn hỏi, luật cứng, lệnh của plugin khác (Megasu giả), câu nhắn được tính là yêu cầu, các cách đi vòng để xoá hay ghi đè (SketchUp giả, xoá file thật trong thư mục tạm, chỉ chạy ngoài SketchUp).
- `ruby dev/test_megasu.rb`: công cụ Megasu với chương trình MCP giả: quyền, chọn cửa sổ, hoàn tác, lệnh treo (chỉ chạy ngoài SketchUp).
- `ruby dev/test_teach.rb`: tách file `.md`, giới hạn, kỹ năng viết từ file `.md`, dữ liệu bản cũ, và bản cài không kèm thói quen của riêng ai.
- `ruby dev/test_solids.rb`: công cụ dựng, đo, tìm khối chồng nhau, bằng hình học giả có phép xoay và giãn (chỉ chạy ngoài SketchUp).
- `ruby dev/test_editor.rb`: sửa món, khối bị cắt thật bằng `dev/fake_khoi.rb`, so với số tính tay (chỉ chạy ngoài SketchUp).
- `ruby dev/test_layout.rb`: đọc, sửa file LayOut, xuất PDF, bằng `dev/fake_layout.rb` (gói `.layout` giả là zip thật; chỉ chạy ngoài SketchUp).
- `ruby dev/test_shots.rb`: chụp theo scene, món, góc chuẩn và trả lại góc nhìn (chỉ chạy ngoài SketchUp).
- `ruby dev/test_survey.rb`: bóc khối lượng, soát model, tạo scene trên phòng mẫu có số tính tay. SketchUp giả dùng chung nằm ở `dev/fake_hinh.rb`.
- `ruby dev/test_pins.rb`: comment ghim (nhóm lồng nhau, chép món, Make Unique, bung nhóm, Undo, file từ máy khác, ghim bị sửa tay, SketchUp 2022), bằng SketchUp giả làm theo tài liệu Ruby API (chỉ chạy ngoài SketchUp).
- `python dev/test_bong_bong.py`: bong bóng nổi trên cửa sổ Chromium nhúng thật, chuột thật (Windows, Python 3.9 có cefpython3; chạy trên GitHub Actions).
- `dev/fake_model.rb`: model giả có Undo, dùng chung cho các test.
- `ruby dev/test_notes.rb`: ghi chú đánh số (tia nhìn, món dưới chỗ chấm, tin gửi bot, đánh dấu xong).
- `ruby dev/test_chat.rb`: các tình huống làm việc với khung chat (hoàn tác cả lượt, tự sửa xen giữa, sao lưu, lưu file, phiên cũ mất, bấm Dừng, lỗi của hãng, cấp độ quyền với cả ba hãng, kế hoạch, hai cửa sổ cùng file, tin nháp, đoạn cũ) bằng mã thật của khung chat, SketchUp và chương trình của hãng là giả (chỉ chạy ngoài SketchUp).
- `ruby dev/test_outside.rb`: đường nối cho Claude bên ngoài, bằng socket thật; có Node thì chạy cả `outside/bridge.js`, trên Windows thì chạy lệnh nối qua cmd.exe thật; cửa sổ SketchUp thứ hai là một tiến trình thật, `dev/cua_so_gia.rb` (chỉ chạy ngoài SketchUp).
- `ruby dev/test_desk.rb`: bong bóng chung nhờ việc trong SketchUp, comment và Claude bên ngoài qua bong bóng.
- `ruby dev/test_links.rb`: khung chat với 3ds Max, AutoCAD; hai phần nối là `dev/noi_gia.rb`. `VGD_MCP_DIR=<thư mục mcp> ruby dev/test_links_real.rb`: với hai phần nối thật (phần AutoCAD chỉ chạy trên GitHub Actions vì có cài đặt).
- `ruby dev/test_shared.rb`: đoạn chat dùng chung, phía SketchUp; bên kia là một tiến trình thật. `ruby dev/test_tickets.rb`: vé xin phép (`Gate#linked`).
- `ruby dev/test_dock.rb`: khung áp mép, bằng cửa sổ giả; trên Windows thì chạy thêm với cửa sổ Windows thật (chỉ chạy ngoài SketchUp).
- `dev/fake_sketchup.rb`: SketchUp, hộp thoại và chương trình của hãng giả, dùng chung cho `test_chat.rb` và `test_outside.rb`.
- `ruby dev/test_ten_cu.rb`: lên từ bản tên cũ còn đủ dữ liệu, máy mới dùng tên mới.
- `ruby dev/test_reload.rb`: toolbar và Tải lại code (giả lập SketchUp, nạp mã thật).
- `node dev/test_ui.cjs`, `node dev/test_files_ui.cjs`, `node dev/test_xem_ui.cjs`, `node dev/test_ghi_chu_ui.cjs`, `node dev/test_hang_cho_ui.cjs`, `node dev/test_rut_gon_ui.cjs`, `node dev/test_dieu_phoi_ui.cjs`, `node dev/test_cap_nhat_ui.cjs`: giao diện, hàng chờ, bảng việc của bot điều phối, ghi chú trên ảnh, thêm tệp và PDF, xem lại tệp, ba ô phần mềm, soi hình cắt của bong bóng ở mọi tỉ lệ màn hình (lấy hình cắt từ `test_dock.rb`, nên cần Ruby) (cần Playwright; `VGD_PLAYWRIGHT_MODULE` nếu không cài local).
- GitHub tự chạy các test trên cùng quy ước repo và khóa theme: `.github/workflows/vgd-ai-chat-tests.yml` (Ruby 2.7 và 3.3 trên Windows). Các test Ruby cũng chạy được trên Linux, nhưng không chạm tới thư viện Windows trong `win_process.rb`.
- Phần chưa kiểm trong SketchUp thật: xem `README.md` mục "Trạng thái kiểm thử".

## Đóng gói

- Từ gốc repo: `python plugins/VGD_AI_Chat/dev/package.py <phiên bản>`, ra `outputs/local_release_<phiên bản>/VGD_AI_Chat_v<phiên bản>.rbz`, kèm SHA-256. Không ghi đè gói đã có.
- Chưa có trong `shared/vgd-center/catalog.json`; chỉ thêm khi phát hành, theo `shared/VGD_CENTER_ARCHITECTURE.md`.

## Tài liệu đọc trước khi sửa

- `README.md` (cách hoạt động, trạng thái kiểm thử), `HUONG_DAN.md` (những gì đã hứa với người dùng), `shared/HUONG_DAN_THEME.md` (giao diện).

## Quy tắc riêng

- Plugin chỉ gọi chương trình dòng lệnh chính thức của từng hãng. Không đọc, không lưu, không gửi đi mật khẩu hay khoá đăng nhập của người dùng.
- Máy chủ công cụ của khung chat chỉ nghe ở `127.0.0.1`, cổng ngẫu nhiên, bắt buộc có mã bí mật tạo mới mỗi lượt chat (lệnh còn sót của lượt đã dừng bị từ chối). Không ghi mã này vào lệnh chạy, nhật ký hay khung chat.
- Đường nối cho Claude bên ngoài (`outside.rb`) là máy chủ khác, tắt sẵn, cổng và khoá cố định, không dùng chung khoá với khung chat. Khoá chỉ nằm trong `settings.json` và trong lệnh người dùng bấm chép hoặc bấm nối: không vào nhật ký, đoạn chat, trạng thái gửi cho trang, gói `.mcpb`. Giữ đủ ba lớp chặn: có `Origin` là từ chối, `Host` lạ là từ chối, sai khoá là từ chối.
- `dock.rb`, `win_window.rb` chỉ được dời, cắt cửa sổ của chính khung chat. Với cửa sổ SketchUp thì chỉ hỏi vị trí: không móc, không dời, không đổi kiểu, không đụng tray, registry, cài đặt của SketchUp. Lỗi thì về khung tự do.
- Claude bên ngoài: `Gate` luôn nhận `text: ''` và `folder: ''`, vì chữ chương trình ngoài gửi tới không phải lời người dùng. Không thêm mức Auto, Bypass, Toàn quyền. Việc cần phép hỏi bằng thẻ trong bong bóng (chưa cài bong bóng thì từ chối), chỉ việc vẽ mới được cho phép 10 phút. Phiên mới hoặc đổi model thì phải `model_info` trước khi đụng vào.
- Chỉ sửa cài đặt của chương trình khác (`claude mcp ...`) khi người dùng bấm nút.
- `Outside` giữ sẵn cài đặt trong bộ nhớ (`refresh`): `Guard` chặn đọc `settings.json` trong lúc `run_ruby` chạy, mà sự kiện của SketchUp có thể tới đúng lúc đó.
- Cấp độ quyền theo ô chọn của app Claude (chủ dự án yêu cầu "giống hệt"): tên, thứ tự ở `Gate::MODES`; Toàn quyền là cấp riêng của khung chat, đứng cuối. Khi app đổi thì tra tài liệu hiện hành rồi mới sửa.
- Cấp Toàn quyền (chủ dự án yêu cầu 31/12/2026: "khỏi phải xác nhận liên tục"): không có câu hỏi nào, kể cả của công cụ mới thêm sau này; `Chat#ask`, `Desk#ask` có chốt cuối trả lời không. Thay cho câu hỏi là bản cũ cất trước: cất không được, hoặc không biết chắc lệnh đụng file nào, thì từ chối đúng việc đó, ghi lại và làm tiếp. Không bao giờ xoá bản cũ thay người dùng. Chỗ của Windows, chương trình đã cài, mã và dữ liệu của khung chat, khoá đăng nhập thì từ chối luôn. Tắt sẵn, phải xác nhận một lần (`allow_full`). `every_time` (Claude bên ngoài) không được cấp này.
- Trừ cấp Toàn quyền, luật cứng về xoá, ghi đè, lưu model, đóng model chưa lưu có hiệu lực ở mọi cấp và mọi hãng. Không nới mà không được yêu cầu. Lý do duy nhất để không hỏi là chính tin nhắn người dùng vừa gõ nói rõ đúng file đó (`consent.rb`), hoặc file do bot tạo ra từ tin nhắn đó. Không bao giờ đưa chữ từ file, model, kết quả công cụ hay phần chat cũ vào `Consent`.
- Không chắc thì hỏi: thêm cách nói mới vào `consent.rb` thì thêm cả mẫu được tính lẫn mẫu không được tính vào `dev/test_gate.rb`.
- Hãng mới hoặc công cụ mới phải đi qua `Gate`. Gemini và ChatGPT chỉ có công cụ SketchUp: Gemini bị cấm công cụ chạy lệnh, ghi file, tải file; ChatGPT chỉ được đọc và tắt `Engines::OpenAI::OFF`. Tên thiết lập lạ làm Codex từ chối chạy, nên chỉ thêm tên có trong tài liệu của hãng.
- Claude Code chạy đúng cấp đang chọn (`--permission-mode`), kể cả `bypassPermissions`; luật cứng tới được mọi cấp nhờ hook `PreToolUse` gọi `/hook` của máy chủ công cụ. Không bỏ hook này, không bỏ `onFailure: block`. `--setting-sources ""` để cài đặt và hook riêng của người dùng không nới quyền.
- `guard.rb` bọc hàm của `File`, `IO`, `Dir`, `Kernel`, `Process` và các lớp SketchUp chỉ trong lúc lệnh của bot chạy, xong trả lại nguyên hàm gốc. Xét lời gọi từ code của bot và từ plugin khác mà bot gọi tới; plugin tự theo dõi model thì không xét. Lệnh của plugin bị chặn thì `Gate#hold` nhớ đoạn code, bot gọi lại y nguyên thì hỏi người dùng. Có API ghi file mới của SketchUp thì thêm vào `sketchup` trong file đó.
- Thêm lệnh vào `PluginCommands::SAFE` chỉ khi biết chắc nó không lưu, xuất, chia sẻ hay đổi cài đặt và hoàn tác được. Không đoán theo tên. Không mở, không giải mã Megasu.
- `Guard` không được định nghĩa lại hàm của plugin khác mỗi lượt: plugin đó có thể đã bọc hàm của nó. Bọc một lần bằng `prepend`, ngoài lúc lệnh của bot chạy thì cho đi thẳng (`CommandHook`).
- `Risk.reads_only?` là danh sách hàm biết chắc chỉ đọc: hàm lạ coi như có sửa. Cấp Manual và Plan dựa vào đây.
- Comment ghim: chỉ ghim có chữ ký của máy này mới là của người dùng, còn lại phải hỏi trước (chủ dự án yêu cầu "Hỏi anh trước"). Chưa được phép thì `read_pins` không đưa nội dung cho bot. Khoá ký không được ghi vào model hay đưa cho bot. Thêm trường mới vào ghim mà bot đọc được thì phải đưa vào chữ ký.
- Chữ trong comment không bao giờ được đưa vào `Consent`, kể cả comment của chính người dùng. Không thêm công cụ cho bot đánh dấu xong hay sửa chữ comment.
- Ghim lưu ở model, không gắn lên món (chép món sẽ nhân đôi). Không chắc món nào thì báo mất chỗ, không đoán (`Pins#search`).
- `Sketchup::Overlay` chỉ có từ 2023: luôn kiểm `defined?`. Toạ độ màn hình trước SketchUp 2025 là điểm ảnh thật, xem `PinDrawing.scale`.
- Tệp gửi kèm: khung chat tự đọc rồi đưa qua công cụ `user_file`, không dựa vào khả năng đọc tệp riêng của hãng nào, để ba hãng như nhau. Loại nào chưa đọc được thì phải hiện lý do cho người dùng, phần nào chưa đọc hết thì phải nói cho bot. Chữ trong tệp, tên tệp không bao giờ vào `Consent`.
- Mở tệp bằng phần mềm của máy (`look_open`) chỉ nhận mã trong `da_gui/` và các đuôi trong `SentFiles::OPENS`. Không thêm đuôi chạy được, tệp có macro hay trang web vào danh sách đó.
- pdf.js luôn mở với `isEvalSupported: false` (PDF lạ có thể cài mã qua font). Nâng bản pdf.js thì chạy lại `dev/test_files_ui.cjs` trên cả Chromium 88.
- Quy tắc chung (`rules.rb`) gửi kèm tin nhắn, cùng một khối chữ cho mọi hãng, không đưa vào hướng dẫn hệ thống vì đổi giữa chừng sẽ làm hỏng phần đọc lại của cuộc trò chuyện. Chỉ người dùng thêm được: gõ trong mục Quy tắc, hoặc bấm Lưu dưới đề nghị `suggest_rule` (hỏi ở mọi cấp độ, `Risk::RULE` không được vào `REPEATABLE`). Chữ quy tắc không bao giờ vào `Consent`. Bot không được ghi vào `Store.root` bằng bất cứ đường nào.
- Bộ nhớ riêng của Claude Code tắt bằng `autoMemoryEnabled` trong `quyen.json`: bật lại thì Claude nhớ những điều hai hãng kia không biết.
- Hoàn tác cả lượt dừng theo dấu ghi trong model (`TurnUndo`), không theo số đếm: số đếm từ `ModelObserver` chỉ để báo người dùng. Công cụ mới có sửa model thì phải gọi `mark` trong chính thao tác của nó.
- Bản sao lưu, bản cũ của Toàn quyền: không bao giờ ghi đè hay tự xoá.
- Bóc khối lượng: số nào không đo được thật thì ghi "ước tính" và lý do ngay ở dòng đó; tag chưa rõ, món ẩn, cửa chưa khoét phải nói ra. Không bắt người dùng đổi tag.
- Tạo scene: không sửa, không xoá scene, mặt cắt của người dùng; `lam_lai` chỉ bỏ scene do `Scenes` tạo mà góc nhìn còn y nguyên. Xong phải trả lại mọi thứ trong `Scenes#snapshot`. Mặt cắt để ẩn (`hidden`), chiều mặt cắt là chiều nhìn, giống VGD Scenes.
- Link bot viết chỉ mở qua `open_link` (chỉ nhận http, https), không để trang của khung chat tự chuyển địa chỉ.
- Hướng dẫn dài để trong `huong_dan/` (dòng `> Dùng khi:` là mô tả cho bot), không thêm vào `prompt.md`. Mỗi file kèm plugin phải vừa một trang kết quả (`PAGE_TEXT`).
- Mỗi người một cách làm (chủ dự án quyết 28/12/2026): `prompt.md`, `huong_dan/`, `app/huong_dan/` của bong bóng chỉ ghi cách dùng công cụ và API cho đúng, không ghi cỡ ván, cách đặt tên hay thói quen của ai. Plugin không tải hướng dẫn từ mạng.
- Kinh nghiệm, kỹ năng, file `.md`: chỉ người dùng bấm mới lưu. `suggest_experience` chỉ để lại đề xuất, không chờ, và đề xuất chưa lưu thì không gửi cho hãng nào. Chữ trong đó không bao giờ vào `Consent`. Kỹ năng từ file `.md` phải qua `Teach.quiet` và chỉ giữ tên, mô tả, vì Claude Code tự chạy lệnh nằm trong SKILL.md trước khi hook của khung chat kịp chặn.
- Cấp Manual và Claude bên ngoài (`Gate` với `every_time`): ghi, xoá file nào cũng hỏi, kể cả file bot vừa tạo. Chỉ khỏi hỏi khi tin nhắn nói rõ và lệnh chỉ đụng file (`Risk.only_files?`).
- "Cho phép hết lượt này" chỉ dành cho `REPEATABLE`, hết lượt là hết hiệu lực. Xoá, lưu đè và chạy chương trình thì lần nào cũng hỏi.
- Theo dõi thao tác dở bằng cách bọc ba hàm `start_operation`, `commit_operation`, `abort_operation` trên model trong lúc chạy lệnh, không dùng `ModelObserver`: từ SketchUp 2016 các sự kiện đó chỉ tới sau khi thao tác đã đóng.
- Công cụ trả về gọn trước, nhưng phải nói rõ còn bao nhiêu chưa hiện và cách xem tiếp; không cắt bớt im lặng. Riêng câu trả lời của `approve` không được ngắt, vì ngắt là hỏng nội dung file người dùng vừa cho phép ghi.
- Token và hạn mức chỉ hiện số do chính công cụ của hãng báo, không ước lượng, không đọc khoá đăng nhập để tự hỏi máy chủ. `agy usage` chỉ chạy khi người dùng bấm (`limits_after_turn?` là false). Chat dài thì tự rút gọn thành phiếu (chủ dự án yêu cầu ở beta.4; `mcp/VGD_AI_Chat_Panel/app/brief_room.rb`), tắt được: đoạn chat của người dùng không bị xoá hay cắt, không tự đổi model, tắt rồi thì chỉ nhắc.
- Mô tả công cụ và `prompt.md` gửi kèm mỗi lượt: thêm chữ vào đó là thêm token cho mọi tin nhắn.
- API SketchUp chỉ gọi được từ luồng chính: máy chủ công cụ và lượt chat chạy bằng `UI.start_timer`, không tạo `Thread`. Riêng `Timeout` ngắt lệnh quá giờ (`RubyRunner::SECONDS`) có luồng canh giờ của Ruby, luồng đó không gọi API.
- Tải lại code bị chặn khi đang trả lời, đang cài hoặc đang chờ đăng nhập (`busy_reason` trong `chat.rb`). Thêm việc chạy ngầm mới thì thêm vào đây.
- `main.rb` và loader không được nạp lại khi Tải lại code: sửa hai file đó, hoặc thêm file vào `CODE_FILES`, thì phải mở lại SketchUp.
- Giao diện dùng bộ theme chung `ui/vgd-theme/` (bản sao do `tools/sync_vgd_theme.py` chép, không sửa tay): `<body class="vgd-ui">`, khóa lưu theme `vgd.claude_chat.theme`, ô chọn kỹ năng là `class="vgd-checkbox"`, vùng tin nhắn có `vgd-selectable` để chép chữ. Màu chỉ dùng `--vgd-*`, trừ ba màu đèn báo đỏ, xanh, vàng (`.led`) do chủ dự án chọn, đèn nào cũng phải kèm chữ; `dev/test_ui.cjs` cấm mã màu hex trong trang.
- Chữ từ model và từ người dùng phải qua `escapeHtml` hoặc `textContent` trước khi vào trang.
- Tên hãng trong mã (`google`, `openai`) là tên dịch vụ mà plugin nối tới, không phải cấu hình repo cho công cụ AI khác.
