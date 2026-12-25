# VGD Claude Chat

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Claude Chat. Namespace: `VGD::ClaudeChat`.
- Loader: `runtime/vgd_claude_chat.rb` (nạp `vgd_claude_chat/main`).
- Menu: Extensions → VGD → VGD Claude Chat (VGD Claude Chat, Tải lại code). Toolbar: `VGD CLD`, một nút bật / tắt khung chat (icon `icon.svg`, bản gốc là `claude_chat` trong `shared/VGD_ICON_SYSTEM_PREVIEW.html`).
- Phiên bản: `VERSION` trong `runtime/vgd_claude_chat/version.rb`, loader đọc từ đó; README ghi lại số này. Đóng gói cần có `RELEASE_NOTES_v<x.y.z>.md`.
- SketchUp tối thiểu: 2022 (Ruby 2.7). Chỉ chạy trên Windows.
- Dữ liệu người dùng: `%LOCALAPPDATA%\VGD_Claude_Chat` (`settings.json`, `chats/`, `skills/`, `skills_tat/`, `run_<pid>/`). Không lưu gì vào model.

## Cấu trúc

- `runtime/vgd_claude_chat/`:
  - `main.rb`: menu, toolbar, theo dõi đổi file, Tải lại code, danh sách file `CODE_FILES` (dùng chung cho lúc khởi động và lúc tải lại).
  - `chat.rb`: nối giao diện với các phần dưới. `store.rb`: cài đặt và đoạn chat theo từng file `.skp`. `skills.rb`: gói kỹ năng cho Claude. `prompt.md`: hướng dẫn gửi kèm cho model.
  - `engines.rb`: mỗi hãng một lớp (Claude, Gemini, ChatGPT): tìm chương trình, lệnh cài, đăng nhập, dựng lệnh cho một lượt, đổi sự kiện về dạng chung. Thêm hãng mới chỉ sửa file này.
  - `turn.rb`: chạy một lượt hỏi đáp ngầm và đọc dần kết quả. `setup.rb`: cài và đăng nhập bằng nút bấm. `win_process.rb`: chạy chương trình không hiện cửa sổ, dừng cả cây tiến trình.
  - `risk.rb`: nhận ra lệnh Ruby phải hỏi người dùng. `ruby_runner.rb`: chạy lệnh Ruby của bot, huỷ thao tác vẽ dở khi lỗi.
  - `mcp_server.rb`, `tools.rb`: máy chủ công cụ trong SketchUp (chạy Ruby, xem model, chụp khung nhìn, xem tiếp kết quả dài, xem ảnh dán, hỏi cho phép).
  - `ui/index.html`: giao diện (HTML, CSS, JS trong một file); `ui/vgd-theme/`: bộ theme chung.
- `dev/`: test và `package.py`.
- `HUONG_DAN.md`: hướng dẫn cho người dùng cuối.

## Kiểm thử

Chạy từ `plugins/VGD_Claude_Chat`:
- `ruby dev/test_engines.rb`: dựng lệnh và đọc sự kiện của từng hãng. Mẫu sự kiện của Gemini và ChatGPT lấy từ tài liệu của hãng, chưa đối chiếu với bản chạy thật.
- `ruby dev/test_tools.rb`: công cụ SketchUp trả về gọn mà vẫn xem được hết, cỡ ảnh, hỏi cho phép (SketchUp giả, chỉ chạy ngoài SketchUp).
- `ruby dev/test_chat.rb`: các tình huống làm việc với khung chat (lưu file, phiên cũ mất, bấm Dừng, lỗi của hãng, hỏi cho phép, đoạn cũ) bằng mã thật của khung chat, SketchUp và chương trình của hãng là giả (chỉ chạy ngoài SketchUp).
- `ruby dev/test_reload.rb`: toolbar và Tải lại code (giả lập SketchUp, nạp mã thật).
- `node dev/test_ui.cjs`: giao diện (cần Playwright; `VGD_PLAYWRIGHT_MODULE` nếu không cài local).
- GitHub tự chạy năm test trên cùng quy ước repo và khóa theme: `.github/workflows/vgd-claude-chat-tests.yml` (Ruby 2.7 và 3.3 trên Windows). Bốn test Ruby cũng chạy được trên Linux, nhưng không chạm tới thư viện Windows trong `win_process.rb`.
- Phần chưa kiểm trong SketchUp thật: xem `README.md` mục "Trạng thái kiểm thử".

## Đóng gói

- Từ gốc repo: `python plugins/VGD_Claude_Chat/dev/package.py <phiên bản>`, ra `outputs/local_release_<phiên bản>/VGD_Claude_Chat_v<phiên bản>.rbz`, kèm SHA-256. Không ghi đè gói đã có.
- Chưa có trong `shared/vgd-center/catalog.json`; chỉ thêm khi phát hành, theo `shared/VGD_CENTER_ARCHITECTURE.md`.

## Tài liệu đọc trước khi sửa

- `README.md` (cách hoạt động, trạng thái kiểm thử), `HUONG_DAN.md` (những gì đã hứa với người dùng), `shared/HUONG_DAN_THEME.md` (giao diện).

## Quy tắc riêng

- Plugin chỉ gọi chương trình dòng lệnh chính thức của từng hãng. Không đọc, không lưu, không gửi đi mật khẩu hay khoá đăng nhập của người dùng.
- Máy chủ công cụ chỉ nghe ở `127.0.0.1`, cổng ngẫu nhiên, bắt buộc có mã bí mật tạo mới mỗi lượt chat (lệnh còn sót của lượt đã dừng bị từ chối). Không ghi mã này vào lệnh chạy, nhật ký hay khung chat.
- Gemini và ChatGPT chạy trong thư mục riêng của plugin, chỉ được dùng công cụ SketchUp (Gemini bị chặn chạy lệnh, ChatGPT chỉ được đọc). Không bật cờ bỏ qua hỏi quyền của bất kỳ hãng nào.
- Lệnh Ruby có thể xoá, lưu, xuất, ghi đè file hay chạy chương trình phải hỏi người dùng (`RULES` trong `risk.rb`). Không nới danh sách này mà không được yêu cầu. Thêm luật thì thêm cả mẫu phải hỏi lẫn mẫu không được hỏi nhầm vào `dev/test_tools.rb`.
- Claude Code chạy ở chế độ `default`, không dùng `acceptEdits` (chế độ đó cho xoá file trong thư mục làm việc mà không hỏi). Ghi file thường trong thư mục dự án thì `approve` trong `tools.rb` tự cho phép; file thiết kế, file ẩn và mọi thứ ngoài thư mục đó thì hỏi.
- "Cho phép hết lượt này" chỉ dành cho lưu, xuất và ghi file (`REPEATABLE`), hết lượt là hết hiệu lực. Xoá file và chạy chương trình thì lần nào cũng hỏi.
- Theo dõi thao tác dở bằng cách bọc ba hàm `start_operation`, `commit_operation`, `abort_operation` trên model trong lúc chạy lệnh, không dùng `ModelObserver`: từ SketchUp 2016 các sự kiện đó chỉ tới sau khi thao tác đã đóng.
- Công cụ trả về gọn trước, nhưng phải nói rõ còn bao nhiêu chưa hiện và cách xem tiếp; không cắt bớt im lặng. Riêng câu trả lời của `approve` không được ngắt, vì ngắt là hỏng nội dung file người dùng vừa cho phép ghi.
- Token chỉ hiện số do chính công cụ của hãng báo, không ước lượng. Chat dài thì chỉ nhắc, không tự xoá, không tự cắt, không tự đổi model.
- Mô tả công cụ và `prompt.md` gửi kèm mỗi lượt: thêm chữ vào đó là thêm token cho mọi tin nhắn.
- API SketchUp chỉ gọi được từ luồng chính: máy chủ công cụ và lượt chat chạy bằng `UI.start_timer`, không tạo `Thread`.
- Tải lại code bị chặn khi đang trả lời, đang cài hoặc đang chờ đăng nhập (`busy_reason` trong `chat.rb`). Thêm việc chạy ngầm mới thì thêm vào đây.
- `main.rb` và loader không được nạp lại khi Tải lại code: sửa hai file đó, hoặc thêm file vào `CODE_FILES`, thì phải mở lại SketchUp.
- Giao diện dùng bộ theme chung `ui/vgd-theme/` (bản sao do `tools/sync_vgd_theme.py` chép, không sửa tay): `<body class="vgd-ui">`, khóa lưu theme `vgd.claude_chat.theme`, ô chọn kỹ năng là `class="vgd-checkbox"`, vùng tin nhắn có `vgd-selectable` để chép chữ. Màu chỉ dùng `--vgd-*`; `dev/test_ui.cjs` cấm mã màu hex trong trang.
- Chữ từ model và từ người dùng phải qua `escapeHtml` hoặc `textContent` trước khi vào trang.
- Tên hãng trong mã (`google`, `openai`) là tên dịch vụ mà plugin nối tới, không phải cấu hình repo cho công cụ AI khác.
