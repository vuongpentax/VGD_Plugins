# VGD AI Chat 0.6.0

Bong bóng chat cho SketchUp, dùng chung với 3ds Max và AutoCAD: gõ yêu cầu, model dựng và sửa hình ngay trong file đang mở. Mỗi người dùng tài khoản của chính mình.

Bản đang thử: 0.6.0-beta.13, thay đổi ở [RELEASE_NOTES_v0.6.0.md](RELEASE_NOTES_v0.6.0.md) (các bản 0.5.1 ở [RELEASE_NOTES_v0.5.1.md](RELEASE_NOTES_v0.5.1.md)). File cài: `VGD_AI_Chat_v0.6.0-beta.13_261231.zip`, bấm `CAI_DAT.BAT` trong đó. Windows, SketchUp 2022 trở lên.

Tới beta.23 plugin tên VGD Claude Chat. SketchUp coi hai tên là hai plugin, nên phải gỡ bản cũ trong Extension Manager; chưa gỡ thì bản này chỉ hiện nút và nhắc gỡ, để hai khung chat không cùng sửa một model. Máy đã có `%LOCALAPPDATA%\VGD_Claude_Chat` thì dùng tiếp thư mục đó, nên đoạn chat, quy tắc, kỹ năng, đường nối với Claude Code và app Claude còn nguyên; máy mới dùng `%LOCALAPPDATA%\VGD_AI_Chat`. Comment và scene trong file `.skp` cũ vẫn đọc được.

## Tính năng

- Chọn model: Claude (Haiku, Sonnet, Opus, Fable), Gemini và ChatGPT (thử nghiệm).
- Cài công cụ và đăng nhập bằng nút bấm, không cần mở terminal.
- Nhắn thêm lúc bot đang làm: tin xếp hàng, bot xong việc trước thì tự làm tới. Sửa, bỏ được khi chưa tới lượt; bấm Dừng hoặc gặp lỗi thì tin còn lại được giữ, chờ bấm Làm tiếp.
- Thêm tệp vào tin nhắn bằng nút, kéo thả hoặc dán: ảnh, PDF, Word, Excel, PowerPoint, tệp chữ, DXF; tệp SketchUp, DWG và mô hình khác thì bot nhập vào model khi được nhờ.
- Bấm ảnh, tệp trong khung chat, chưa gửi hay đã gửi, để xem lại: ảnh phóng to và kéo được, PDF lật trang, Word, Excel hiện phần chữ; loại khác thì mở bằng phần mềm mặc định của máy. Dấu X để bỏ trước khi gửi.
- Ghi chú đánh số trên hình: chụp khung nhìn của SketchUp, 3ds Max, AutoCAD (nút Ghi chú trong bong bóng chung), chụp một vùng màn hình bất kỳ (nút cạnh đó), hoặc mở ảnh, trang PDF rồi bấm Ghi chú; bấm vào chỗ cần sửa, gõ, gửi một lần. Bot làm theo từng số, biết đúng món dưới mỗi số, và đánh dấu xong từng số trong đoạn chat.
- Chạy Ruby trong SketchUp, xem model, chụp khung nhìn, scene, từng món hoặc góc chuẩn để tự kiểm tra; chụp xong trả lại góc nhìn như cũ.
- Máy có plugin Megasu thì bot dùng được công cụ MCP của nó qua khung chat: cùng cấp độ quyền, cùng nút Hoàn tác, Gemini và ChatGPT cũng dùng được.
- Năm cấp độ quyền như app Claude (Manual, Accept edits, Plan, Auto, Bypass permissions), dùng chung cho cả ba hãng.
- Toàn quyền, tắt sẵn: bot làm tới xong không hỏi câu nào, kể cả khi không có ai ở máy. File có sẵn được cất bản cũ trước khi đè, xoá, đổi tên, lấy lại ở mục Bản cũ.
- Luật cứng ở mọi cấp, trừ Toàn quyền: xoá, đổi tên, ghi đè file, lưu model thì hỏi, trừ khi chính tin nhắn người dùng nói rõ đúng file đó. Lệnh lỗi giữa chừng thì huỷ phần vẽ dở, chạy quá 2 phút thì ngắt.
- Nhật ký màn hình (bong bóng chung), tắt sẵn: bot sửa gì trong phần mềm thì chụp lại cửa sổ kèm giờ, việc, file, xong thì ghép thành video tua nhanh. Làm trên máy, không gửi cho bot nên không tốn token.
- Cập nhật (bong bóng chung): tự xem GitHub có bản mới không rồi báo trong khung chat, thông báo Windows và Telegram. Bấm Cập nhật thì tự tải, kiểm gói, cài đè, mở lại; cài hỏng thì trả lại bản đang dùng. Không bao giờ tự cài khi chưa bấm.
- Nhắn từ điện thoại qua bot Telegram riêng của người dùng: bot làm trên máy tính, trả lời và gửi ảnh khung nhìn về điện thoại, xin phép bằng nút bấm. Việc nhắn ở máy tính mà bot cần hỏi, máy không có người thì cũng hỏi qua điện thoại. Đổi cấp độ quyền (kể cả Toàn quyền), model, app, mở phần mềm và file, chụp cửa sổ, đổi đoạn chat, xem hạn mức cũng làm được từ đó. File việc vừa làm ra thì bấm nút để nhận về điện thoại, quá 50 MB thì chép vào Google Drive trên máy; không tự gửi cho ai. Bot dừng thì báo liền kèm nút gỡ. Tắt sẵn; ghép bằng mã QR, chỉ nghe đúng một tài khoản.
- Thông báo của Windows ở góc màn hình khi bot làm xong, gặp lỗi hoặc cần cho phép mà người dùng đang ở phần mềm khác. Bấm vào là mở đúng đoạn chat.
- Mở cùng Windows: bong bóng tự mở lúc đăng nhập, thu gọn sẵn. Tắt sẵn.
- Đoạn chat dài thì tự rút gọn: bot lập phiếu tóm tắt rồi làm tiếp từ phiếu, tin sau nhẹ hơn. Phần chat cũ còn nguyên trên màn hình, phiếu xem và sửa được, nối lại đoạn đầy đủ được, tắt được. Bot trả lời 1 đến 3 câu, hỏi mỗi lần một câu.
- Nói thay vì gõ ở ô nhắn và ô comment: bong bóng tự nghe tiếng Việt ngay trên máy, không gửi tiếng nói đi đâu (xem `mcp/VGD_AI_Chat_Panel/README.md`, mục Giọng nói). Bản cài thiếu phần nghe thì dùng giọng nói của Windows 11 (Win + H).
- Bot đọc câu trả lời thành tiếng, tắt sẵn, có nút loa trên đầu khung. Xoá tất cả đoạn chat cũ bằng một nút.
- Công cụ dựng nhiều khối hộp một lần, đo món nằm trong nhóm, tìm khối chồng nhau. Hướng dẫn dựng hình, vật liệu, scene, LayOut chỉ nạp khi làm đúng việc.
- Sửa món có sẵn bằng công cụ: khoan lỗ và dãy lỗ, vát, bo cạnh, cộng trừ khối, dời, xoay, đổi tên, tag, vật liệu. Cả lần gọi là một bước Undo; món không còn kín thì huỷ.
- Đọc và sửa file LayOut không cần mở LayOut: kiểu kích thước, nhãn, khung hình, cập nhật theo model đang mở, xuất PDF chọn trang. Luôn ghi ra bản mới.
- Bóc khối lượng theo tag, theo từng phòng: sàn, trần, tường đã trừ cửa, len, lan can, cột, dầm, đếm cửa, đèn, đồ. Tự hiểu tên tag có sẵn trong file, tag lạ thì hỏi.
- Soát model: lỗi trong file, đồ đụng nhau, đụng tường, cao độ, thông thuỷ, món hở sàn. Chỉ báo, không tự sửa.
- Tạo cả bộ scene mặt bằng, trần, bốn mặt đứng, phối cảnh cho từng phòng, không đụng scene có sẵn.
- Ghim comment có số lên model, lưu trong file `.skp`: bot đọc, sửa đúng món, trả lời ngay dưới comment.
- Hoàn tác cả lượt bằng một nút. Bot tự lùi được lần sửa gần nhất của chính nó, không đụng tới phần người dùng sửa. Tự chép một bản `.skp` trước khi bot sửa.
- Bot biết nhóm nào đang mở và người dùng vừa tự sửa gì.
- Quy tắc chung: lời dặn của người dùng lưu một chỗ, Claude, Gemini, ChatGPT đều nhận đúng cùng một bộ, ở mọi file. Dặn trong chat thì bot đề nghị, bấm Lưu mới tính.
- Mỗi người tự dạy bot theo cách làm của mình: quy tắc (luôn theo), kinh nghiệm (áp dụng khi gặp đúng việc), kỹ năng (cách làm trọn một loại việc). Gõ tay hoặc đưa file `.md` vào, xem từng mục rồi mới bấm Thêm; bot đề xuất kinh nghiệm trong lúc làm, bấm Lưu mới ghi. Bản cài không kèm thói quen của riêng ai, chỉ có hướng dẫn dùng công cụ.
- Cho Claude Code và app Claude trên cùng máy dùng công cụ SketchUp, không qua khung chat; mở nhiều cửa sổ thì chọn theo tên file. Tắt sẵn; việc cần phép vẫn hỏi trong SketchUp.
- Bot trong khung chat xem, vẽ, sửa luôn trong 3ds Max và AutoCAD trên cùng máy, chung một đoạn chat, cả ba hãng dùng được. Tắt sẵn; cần cài VGD 3dsMax MCP, VGD AutoCAD MCP.
- Bong bóng chung nổi trên mọi cửa sổ Windows ([mcp/VGD_AI_Chat_Panel](../../mcp/VGD_AI_Chat_Panel/README.md)), cài kèm: mép mịn, có chuyển động, tắt hẳn được tại chỗ; nhắn một chỗ, bot làm ở SketchUp, 3ds Max, AutoCAD, hỏi phép ngay trong bong bóng. Nút trên thanh công cụ mở và ẩn nó. SketchUp không còn khung chat riêng; máy chưa cài bong bóng thì nút nhắc chạy `CAI_DAT.BAT`.
- Kỹ năng: một file `.md` là một kỹ năng, hoặc gói `.skill`; xem lại, bật tắt, xoá được, cả ba hãng đọc được (script kèm theo thì chỉ Claude chạy được).
- Mỗi file nhớ các đoạn chat từng làm với nó: mở file nào thì bong bóng mời mở đoạn của file đó. Đoạn chat và 10 đoạn cũ của từng file `.skp` ở các bản trước vẫn mở được.
- Đổi file hay đổi tab giữa chừng thì bot phải xem lại model rồi mới được vẽ, để không vẽ nhầm file.
- Xem model và ảnh gọn trước, cần mới xem kỹ. Hiện thời gian và token của lượt vừa rồi, nhắc mở chat mới khi chat quá dài.
- Hiện hạn mức 5 giờ và hạn mức tuần đã dùng, giờ mở lại.

## Cách hoạt động

Với mỗi tin nhắn, plugin chạy ngầm chương trình dòng lệnh chính thức của hãng (Claude Code, Antigravity CLI, Codex CLI) và cho nó nối vào một máy chủ công cụ nhỏ nằm trong SketchUp, chỉ nghe ở `127.0.0.1`, có mã bí mật tạo mới mỗi lượt chat. Kết nối cho Claude bên ngoài là một máy chủ khác, xem mục dưới. Việc đăng nhập do các chương trình đó tự giữ; plugin không đọc mật khẩu hay khoá đăng nhập.

### Claude bên ngoài (`outside.rb`, `outside_server.rb`, `outside/bridge.js`)

Mục Claude bên ngoài trong ngăn bên trái của bong bóng. Bật thì SketchUp mở thêm một máy chủ công cụ thứ hai, tách hẳn máy chủ của khung chat:

1. **Địa chỉ và khoá cố định**: chỉ nghe ở `127.0.0.1`, cổng trong khoảng 47823 tới 47842, khoá ngẫu nhiên 64 ký tự nằm trong `settings.json`, đổi khi người dùng bấm Đổi khoá. Từ chối mọi yêu cầu có `Origin` (trang web), tên máy lạ, sai khoá.
2. **Claude Code** nối thẳng qua HTTP: nút Nối với Claude Code chạy `claude mcp add-json` với tên `vgd-sketchup`. **App Claude** không nối được địa chỉ trong máy, nên plugin tạo gói `.mcpb`: một cầu nối Node nhỏ, đọc địa chỉ và khoá trên máy mỗi lần gọi, trong gói không có khoá.
3. **Quyền**: ba mức Chỉ xem, Hỏi trước mỗi lần sửa (mặc định), Tự sửa model. Xoá, lưu đè, ghi file, comment người khác viết thì mức nào cũng hỏi, trong bong bóng. Chữ do chương trình bên ngoài gửi tới không bao giờ được tính là lời cho phép. Không bấm trong 3 phút rưỡi thì coi như chưa làm.
4. **Đúng file**: phiên mới, đổi tab, đổi file thì phải xem model lại rồi mới được sửa.
   - Nhiều cửa sổ SketchUp: một cửa sổ giữ địa chỉ cố định và chuyển việc sang cửa sổ được chọn (`windows.rb`, `relay.rb`). Mỗi cửa sổ có thêm một cổng riêng chỉ nghe trong máy, khoá tính từ khoá chính, đổi theo từng lần mở; tệp `cua_so/<số>.json` chỉ ghi cổng và file đang mở.
   - Công cụ `windows` chọn theo đúng tên file, đường dẫn hoặc số cửa sổ; gần giống hay trùng tên thì không đoán. Từ hai cửa sổ mà chưa chọn thì chưa xem, chưa sửa gì. Việc chuyển đi có ghi đường dẫn file, cửa sổ nhận so lại ngay trước khi đụng vào model, khác là từ chối.
   - SketchUp 2027: mỗi cửa sổ chỉ tính tab đang mở. Nút Nối cửa sổ SketchUp đang làm vẫn dùng được để đổi cửa sổ giữ kết nối.
5. **Bot trong bong bóng đang làm ở cửa sổ đó** thì việc từ bên ngoài chờ. Tắt bong bóng vẫn dùng được, cần hỏi thì bong bóng tự mở. Máy chưa cài bong bóng thì việc cần phép bị từ chối.
6. **Hướng dẫn, quy tắc và kinh nghiệm** gửi kèm kết quả công cụ đầu tiên, và gửi lại khi vừa đổi. Công cụ gắn với khung chat (tệp gửi kèm, kỹ năng, đề nghị quy tắc, đề xuất kinh nghiệm) thì không đưa ra ngoài.
7. Có nút hoàn tác riêng, và chép `.skp` trước khi sửa như khung chat.

### Bong bóng chung làm việc trong SketchUp (`desk.rb`, `peer.rb`)

1. SketchUp mở một cổng trong máy cho bong bóng, có khoá đổi mỗi lần mở, chỉ khi bong bóng đã cài. Cổng này chỉ nhận đúng chương trình Ruby trong thư mục cài của bong bóng (hỏi Windows xem tiến trình nào ở đầu bên kia). Tách hẳn với đường nối cho Claude bên ngoài.
2. Mọi việc đều qua `Gate`, `Guard`, `Tools`. Việc cần phép thì SketchUp giữ lại, gửi câu hỏi về bong bóng, người dùng bấm rồi mới làm.
3. Nhật ký việc bot làm và hoàn tác nằm bên SketchUp; người dùng tự sửa xen vào thì từ chối lùi.

4. Comment ghim và đường nối cho Claude bên ngoài vẫn nằm trong SketchUp, trang của chúng ở bong bóng: có đổi thì SketchUp tăng số `dem` trong tệp của cửa sổ đó, bong bóng thấy thì hỏi lại (`vgd/khung`, `vgd/ghim`, `vgd/ngoai`).

### Đoạn chat (`shared.rb`, `store.rb`)

Mỗi tin nhắn là một lần chạy riêng của chương trình của hãng, đoạn chat nằm trong thư mục dữ liệu:

1. `doan_chung.json` ghi đoạn vừa nhắn gần nhất và nhắn ở đâu. Mở lại bong bóng thì theo đoạn đó. Mỗi đoạn ghi tối đa 8 file nó từng làm (`cac_tep`), để khi dùng lại file đó thì mời mở đúng đoạn.
2. Đoạn chat nằm ở `chats/doan_<id>.json`, giữ 40 đoạn gần nhất. Đoạn của từng file `.skp` từ các bản trước nằm ở tệp đặt theo đường dẫn file, kèm các đoạn đã cất; bong bóng đọc và ghi đúng tệp đó, không chép đi chỗ khác.
3. `dang_chay/<số tiến trình>.json` có mặt khi đang chạy, để SketchUp còn khung chat của bản cũ không trả lời cùng lúc.
4. Bản beta.24 trở về trước vẫn đọc được mọi đoạn của file `.skp`; đoạn không có file thì bản đó không hiện, tệp vẫn còn trên máy.

### 3ds Max và AutoCAD trong khung chat (`links.rb`, `relay.rb`)

Hai phần nối (VGD 3dsMax MCP, VGD AutoCAD MCP, thư mục `mcp/`) là chương trình riêng, cài riêng. Khung chat không đưa thẳng chúng cho từng hãng mà nhận công cụ của chúng vào máy chủ công cụ của mình rồi chuyển tiếp, nên:

1. **Ba hãng như nhau**: Claude, Gemini, ChatGPT thấy cùng một bộ công cụ, tên thêm đầu `max_`, `cad_`. Phần mô tả nào Gemini không nhận thì đổi cách ghi, gọi thì đổi lại.
2. **Quyền**: bên nào giữ quyền bên đó, ô hỏi do 3ds Max, AutoCAD hiện. Khung chat chỉ làm chặt thêm: Plan chỉ cho công cụ xem; Manual hỏi trong khung chat khi bên đó đang để tự sửa. Không cấp nào, không câu nhắn nào làm bên đó bớt hỏi.
3. **3ds Max**: gọi máy chủ HTTP trong 3ds Max, cổng và khoá đọc từ cài đặt của phần nối mỗi lần gọi, chỉ gửi khi tiến trình 3ds Max ghi trong đó còn chạy. **AutoCAD**: chạy `VGD_AutoCAD_MCP.exe mcp`, đóng theo khung chat, theo công tắc, và mở lại khi sang cuộc trò chuyện khác.
4. **Danh sách công cụ** hỏi lại mỗi lượt, giữ bản gần nhất trong `noi_max.json`, `noi_cad.json`. Bật cả hai thì mỗi yêu cầu dài thêm khoảng 10.000 ký tự, nên không dùng thì tắt.
5. Hoàn tác cả lượt và sao lưu `.skp` không tính phần bên kia; hai phần nối tự sao lưu và có công cụ lùi riêng.

### Dạy bot bằng file .md

1. Khung chat đọc file ngay trong trang, chỉ lấy chữ. Quy tắc, kinh nghiệm: mỗi gạch đầu dòng là một ý, tựa đề là tên việc. Kỹ năng: cả file là một kỹ năng, lấy tên và mô tả từ phần khai báo, tựa đề, dòng `> Dùng khi:`; thiếu mô tả thì người dùng ghi thêm.
2. Người dùng thấy từng mục, bỏ tick mục không lấy, bấm Thêm mới lưu.
3. Kỹ năng từ file `.md` chỉ giữ tên, mô tả, nội dung: phần xin quyền, hook bị bỏ, lệnh tự chạy của Claude Code (dấu ! trước dấu nháy ngược) bị tách ra thành chữ thường.
4. Kinh nghiệm nhiều quá 4.000 ký tự thì chỉ gửi phần mới nhất và tên các việc còn lại, bot tự tìm bằng `read_experience`.
5. Quy tắc, kinh nghiệm, kỹ năng không đổi được cấp độ quyền và luật cứng, và không bao giờ được tính là lời cho phép.
6. Tới beta.31 mọi máy theo một bộ quy chuẩn tải từ GitHub. Từ beta.32 bỏ hẳn, plugin không nối mạng để lấy hướng dẫn nữa. Bản đã tải trong `%LOCALAPPDATA%` không dùng tới, cũng không bị xoá.

### Cấp độ quyền và luật cứng

| Cấp | Trong SketchUp, cả ba hãng | Công cụ riêng của Claude Code |
| --- | --- | --- |
| Manual | Xem thì chạy, còn lại hỏi từng lần, kể cả tạo file mới trong thư mục dự án | Hỏi trước khi ghi file, chạy lệnh |
| Accept edits (mặc định) | Tự vẽ, sửa model, ghi file mới trong thư mục dự án; việc khác hỏi | Như app Claude |
| Plan | Chỉ xem, viết kế hoạch, bấm nút mới làm | Như app Claude |
| Auto | Tự làm; chạy chương trình, dùng mạng, đổi cài đặt, nạp code khác thì hỏi | Bộ xét duyệt AI của Claude Code |
| Bypass permissions | Gần như không hỏi, phải xác nhận một lần mới bật được | Như app Claude |
| Toàn quyền | Không hỏi câu nào, phải xác nhận một lần mới bật được | Chạy như Bypass, hook của khung chat cất bản cũ rồi cho chạy, hoặc từ chối |

Khác app Claude: "sửa file" ở đây tính cả sửa model; bộ xét duyệt AI của Auto chỉ xét công cụ riêng của Claude Code, còn lệnh SketchUp thì xét theo danh sách việc rủi ro có sẵn trong plugin; Gemini và ChatGPT không có công cụ nào ngoài công cụ SketchUp.

Luật cứng có hiệu lực ở mọi cấp trừ Toàn quyền, nằm trong mã của plugin (`gate.rb`, `guard.rb`), không dựa vào lời dặn model:
1. Xoá, đổi tên, dời file hay thư mục: hỏi từng lần, có tên đầy đủ.
2. Ghi đè file đang có, lưu đè model: hỏi từng lần. Riêng `model.save` của file đang mở vào đúng đường dẫn cũ thì khỏi hỏi khi người dùng bật ô "Được lưu file đang mở" (mặc định tắt, chỉ bật được trong khung chat; tin có chữ nói thì vẫn hỏi).
3. Chính tin nhắn người dùng vừa gõ nói rõ tên file thì làm đúng file đó, không hỏi lại, có ghi trong khung chat. Câu hỏi, câu phủ định, nói chung chung thì không tính. Chữ trong file, model, trang web không bao giờ được tính.
4. File do chính bot tạo ra từ tin nhắn đó thì bot được sửa và xoá tiếp. Riêng cấp Manual và Claude bên ngoài thì lần nào cũng hỏi.
5. Bấm "Cho phép hết lượt này" cho việc ghi file thì chỉ tính trong thư mục dự án; ghi ra ngoài phải khai để hỏi riêng.
6. Ổ đĩa, Windows, Program Files, thư mục người dùng, cả thư mục dự án: luôn hỏi, dù đã nhắn.
7. Model chưa lưu thì không tự đóng, không tự mở file khác.
8. Trong lệnh Ruby không được xoá, ghi file bằng lệnh của máy.
9. Lệnh Ruby không đọc, không ghi được cài đặt, đoạn chat và bản sao lưu của khung chat.
10. Việc bot nhờ plugin khác làm cũng theo các luật trên. Lệnh Megasu chỉ vẽ, chọn, đổi góc nhìn (danh sách trong `plugin_commands.rb`) thì theo cấp độ như lệnh vẽ; lệnh còn lại, kể cả lệnh mới chưa có trong danh sách, thì hỏi ở mọi cấp. Plugin ghi cài đặt và file tạm của chính nó thì không hỏi.

Toàn quyền thay câu hỏi bằng bản cũ (`full_access.rb`, `stash.rb`):
1. File có sẵn sắp bị đè, xoá, đổi tên thì chép vào `%LOCALAPPDATA%\VGD_AI_Chat\sao_luu\toan_quyen` trước. Xoá cả thư mục thì chép cả thư mục. File chưa đổi từ lần chép trước thì dùng chung một bản.
2. Chép không được (ổ đĩa còn dưới 2 GB sau khi chép, file đang bị khoá) thì bỏ qua đúng việc đó, ghi lại, làm tiếp việc khác. Cuối lượt khung chat kể đã đè, xoá bao nhiêu file, bỏ qua việc nào.
3. Không biết chắc lệnh đụng file nào (đường dẫn ghép trong MAXScript, AutoLISP, lệnh máy có biến) thì từ chối kèm cách viết lại, bot tự viết lại rồi làm. Trong SketchUp thì soi được lúc chạy nên đường dẫn ghép cũng được.
4. Từ chối luôn: Windows, Program Files, gốc ổ đĩa, thư mục người dùng, cả thư mục dự án, AppData, mã và dữ liệu của khung chat, khoá đăng nhập, chỗ tự chạy cùng Windows, lệnh tắt máy, tắt chương trình, sửa ổ đĩa, registry.
5. Hộp thoại chỉ có nút OK thì tự đóng, hộp phải chọn thì không cho mở, để phần mềm không đứng chờ. File đang mở chưa lưu thì bot phải lưu trước khi mở file khác.
6. Bảng của bot điều phối tự chạy, việc trong bảng không dừng lại hỏi.
7. Không áp cho Claude bên ngoài. File trên OneDrive, SharePoint mở thẳng từ web thì không cất được, dùng lịch sử phiên bản ở đó.

Giới hạn: một chương trình khác do bot chạy (người dùng đã cho phép, hoặc ở cấp Auto, Bypass, Toàn quyền) mà tự nó xoá file thì plugin không thấy được. Code cố tình giấu ý định cũng có thể lọt. Công cụ của plugin khác mà người dùng tự bấm tiếp sau khi lệnh của bot đã xong thì là việc của người dùng, khung chat không xét.

### Dựng, đo, tìm khối chồng nhau

1. **`build`** (`builder.rb`): nhận danh sách món (tên, cỡ, vị trí, tính bằng mm), dựng trong một thao tác, sai một món thì huỷ hết. Món đặt nhiều chỗ thành component. Dựng xong tự đo lại, báo khối không kín và chỗ chồng nhau. Đi qua cùng cổng quyền với lệnh Ruby: Plan từ chối, Manual hỏi.
2. **`measure`** (`solids.rb`): cỡ theo trục riêng của món và vị trí thật trong model, đúng cả khi nhóm ngoài bị xoay hoặc kéo giãn.
3. **Chồng nhau:** hai hộp chữ nhật thì chắc chắn, lấn dưới 0,1 mm coi như chạm. Hình khác thì chỉ báo "nghi", vì mới loại được các cặp có mặt phẳng tách rời. Bỏ qua món ẩn, món không kín và nói rõ đã bỏ qua bao nhiêu.
4. Đang mở sửa một nhóm thì hai công cụ này dừng lại, vì SketchUp đổi cách trả toạ độ của nhóm đang mở.

### Sửa món (`modify`: `editor.rb`, `shape.rb`)

1. Một danh sách bước chạy trong một thao tác, sai một bước thì huỷ hết. Kiểm đủ dữ liệu trước khi đụng vào model.
2. Khoan, vát, bo, cộng trừ làm trên một bản phóng to (SketchUp bỏ mất cạnh ngắn hơn khoảng 0,025 mm), kiểm khối kín và thể tích, rồi đưa hình về lại đúng món đó. Món giữ nguyên id, tên, tag, vật liệu.
3. `tam`, `diem` tính bằng mm từ góc nhỏ nhất của món theo trục riêng, đúng cỡ thật cả khi món bị xoay, kéo giãn, nằm trong nhóm.
4. Component hoặc nhóm chứa nó có nhiều bản: từ chối và nói mấy bản, tới khi gọi lại với `tat_ca` hoặc `rieng`.
5. Chưa làm được: cạnh cong, cạnh lõm, món có nhóm con bên trong. Chỗ ba cạnh bo gặp nhau là giao góc, không thành chỏm cầu.

### File LayOut (`layout_info`, `layout_edit`: `layout_book.rb`)

1. Mở một bản chép trong thư mục tạm, file gốc chỉ được đọc. Ghi ra `_V2`, `_V3`... chưa có file nào dùng (cả `.layout` lẫn `.pdf`), không có đường ghi đè. Ghi xong mở lại so từng trang, sai thì xoá bản vừa ghi.
2. `nho` là đoạn đường gióng nhô qua đường kích thước: `end_arrow_size` của `DIMENSION_START_EXTENSION_LINE` và `DIMENSION_END_EXTENSION_LINE`, đổi từ mm sang pt.
3. Xuất PDF: khung kiểu ảnh đổi sang ảnh kèm nét, `render` từng khung, độ nét cao; các thay đổi này không ghi vào file `.layout`.
4. Cập nhật hình: thay bản `.skp` nhúng trong gói `.layout` bằng bản chép của model đang mở, khi chắc đó là model của file; không chắc thì từ chối và nói vì sao.
5. Dùng API có từ LayOut 2020.1 nên chạy từ SketchUp 2022. Xuất các trang rời nhau trong một PDF cần SketchUp 2024. Hatch mặt cắt của SketchUp 2027 không ra khi xuất bằng API, phải xuất từ LayOut.

### Bot tự hoàn tác (`undo_last`: `own_undo.rb`)

1. Lùi một lần gọi công cụ gần nhất của bot, gọi tiếp thì lùi thêm lần trước đó, qua cả lượt trước. Đi qua cổng quyền như một lần sửa.
2. SketchUp không cho biết bước trên cùng là của ai, nên chỉ lùi khi mọi thao tác từ lần sửa đó tới giờ đều có dấu của bot. Người dùng vừa sửa, vừa Ctrl+Z, hoặc plugin khác xen vào thì từ chối.
3. Lùi từng bước, sau mỗi bước soát lại dấu. Lỡ trúng bước không phải của bot thì làm lại bước đó ngay rồi dừng.
4. Claude bên ngoài: phiên nào chỉ lùi được việc của phiên đó.

### Chụp ảnh (`screenshot`: `shot.rb`, `view_state.rb`)

Chụp theo scene hoặc món thì nhớ camera, scene, tag, mặt cắt, style, bóng trước khi đổi, chụp xong trả lại và soát lại, còn khác thì nói rõ. Không ghi thêm bước Undo nào.

### Giọng nói

Từ beta.12 bong bóng tự nghe, tự đọc trên máy: `ui/voice.js`, `ui/read.js`, phần Ruby ở `mcp/VGD_AI_Chat_Panel/app`. Mục 1 dưới đây là đường lui khi bản cài thiếu phần nghe; mục 2, 3 đúng cho cả hai.

1. `voice.rb` chỉ gửi tổ hợp Win + H cho Windows sau khi giao diện đưa con trỏ vào ô. Windows nghe và gõ chữ vào ô. Plugin không thu âm, không nhận âm thanh. Windows gửi âm thanh tới Microsoft, nên lần đầu phải bấm đồng ý.
2. Không tự gửi tin. Phím Enter do bảng micro gõ hộ cũng không gửi.
3. Tin có chữ nói không được tính là lời cho phép xoá, đổi tên, lưu đè: khung chat luôn hỏi lại. Giao diện nhận ra chữ nói qua nút micro, và qua việc chữ vào ô mà không có phím nào được bấm (khi người dùng tự bấm Win + H). Không chắc thì coi là chữ nói. Bộ gõ tiếng Việt chỉ thay chữ trong từ đang gõ nên không bị nhận nhầm.
4. Windows cũ hơn 11 thì báo, vì tiếng Việt chỉ có ở Windows 11. Đang chọn ngôn ngữ khác hoặc chưa cài Tiếng Việt thì chỉ cách đổi.

### Nhiều tab (SketchUp 2027)

1. Mỗi tab là một `Tab` (`tab.rb`): đoạn chat, chữ gõ dở, phần hoàn tác, cấp Plan riêng, kể cả tab chưa lưu. Tab kéo ra thành cửa sổ rời cũng vậy.
2. Đổi tab thì khung chat đổi theo. SketchUp có báo qua `onActivateModel`, nhưng tài liệu không hứa chắc trên Windows, nên khung chat còn tự xem lại nửa giây một lần (0,1 giây khi bot đang làm).
3. Mỗi lần bot đụng vào model đều kiểm lại tab ngay trước khi chạy, kể cả sau khi bấm Cho phép. Đang ở tab khác thì lệnh chờ người dùng quay lại, khung chat ghi rõ đang chờ tab nào. Tab đã đóng thì dừng lượt.
4. Lệnh của bot mở hoặc đóng file làm SketchUp chuyển tab thì phần còn lại của lệnh bị ngắt. Khi mở nhiều tab, bot không được hẹn giờ chạy sau.
5. Mỗi lúc chỉ một tab được bot làm. Tab khác muốn nhắn thì chờ xong hoặc bấm Dừng.
6. SketchUp 2022 tới 2026 chỉ mở một file mỗi cửa sổ nên phần này không bật (`Tab.multi?`).

### Tên model

1. Danh sách model hỏi từ chính công cụ của hãng (`models.rb`), không tốn token, nhớ 12 giờ; công cụ vừa cập nhật hoặc đăng nhập lại thì hỏi lại. Chưa hỏi được thì hiện tên tắt và ghi là chưa biết bản nào.
   - Claude: câu chào mà Agent SDK gửi cho Claude Code, câu trả lời có mã thật của từng tên tắt (đã thử với 2.1.358). Dạng này không có trong tài liệu dòng lệnh nên có thể đổi; đổi thì quay về tên tắt.
   - ChatGPT: `codex app-server`, lệnh `model/list` (đã thử với 0.180). Model mặc định cũng được gửi đúng mã, để model hiện ra là model được gọi.
   - Gemini: `agy models`, theo tài liệu, chưa chạy được agy thật. Chỉ lấy model của Google.
2. Model đã trả lời ghi dưới câu trả lời. Claude Code báo mã model trong từng câu trả lời, kể cả khi tự đổi model giữa lượt. Codex chỉ báo khi máy chủ đổi sang model khác; agy không báo. Hai hãng này ghi là "Đã chọn".

### Giao diện

Bố cục theo app Claude trên máy tính (tab Code, tra 25/12/2026): ngăn bên trái có đoạn chat cũ, ô nhắn bo tròn có nút thêm và nút gửi, dưới ô nhắn là cấp độ quyền, model và mức đã dùng; các bước bot làm được thu gọn. Màu, chữ, nút gạt, ngăn trượt theo theme chung VGD; không dùng logo hay màu của Claude.

### Thời gian, token, hạn mức

1. **Đồng hồ:** tính ở phía SketchUp (`meter.rb`), lúc chờ người dùng bấm được đếm riêng.
2. **Token:** số do công cụ của hãng báo. Codex báo số cộng dồn cả cuộc trò chuyện (đã thử với 0.180) nên trừ phần các lượt trước; sau lượt bị dừng thì không trừ được, lượt kế để trống.
3. **Hạn mức** (`limits.rb`): plugin không đọc khoá đăng nhập, không tự gọi máy chủ của hãng.
   - Claude: sự kiện `rate_limit_event` có sẵn trong luồng trả lời.
   - ChatGPT: `codex app-server`, lệnh `account/rateLimits/read`, không tốn token.
   - Gemini: `agy usage`, chỉ khi bấm nút. Google cho chạy agy nguyên bản từ công cụ khác, nhưng nhân viên Google từng trả lời trên diễn đàn (11/2026) là chưa hỗ trợ app ngoài hỏi hạn mức, nên không tự chạy.

### Hoàn tác, sao lưu, phần người dùng tự sửa

1. **Hoàn tác cả lượt:** mỗi thao tác của bot ghi một dấu vào model ngay trong thao tác đó, nên lùi tới khi dấu trở về như đầu lượt là vừa đủ. SketchUp chỉ lùi theo thứ tự: có thao tác của người dùng xen giữa thì hỏi trước, nói rõ mấy thao tác. Tối đa 100 bước. File đã lưu, xuất thì Undo không lấy lại được.
2. **Sao lưu:** trước lệnh sửa model đầu tiên, nếu bản gần nhất đã quá 10 phút (model chép lâu thì giãn ra). Chép bằng `save_copy` vào `%LOCALAPPDATA%\VGD_AI_Chat\sao_luu`, tên theo ngày giờ. Không ghi đè, không tự xoá; quá 5 GB thì nhắc.
3. **Người dùng tự sửa:** so vị trí, cỡ, tên, vật liệu, tag của các group, component lúc bot xong lượt trước với lúc gửi tin mới. Mặt, cạnh rời ngoài nhóm và model trên 5.000 món thì không so.

### Comment ghim trên model

Ruby API của SketchUp (tới bản 2027) không cho đọc comment có sẵn của SketchUp, nên plugin có loại ghim riêng.
1. Ghim lưu trong bảng thuộc tính của model, không gắn lên món. Mỗi ghim nhớ đường dẫn mã món từ nhóm ngoài vào trong, vị trí so với món, và góc nhìn. Chép món không nhân đôi ghim. Món bị xoá hoặc vẽ lại thì ghim báo mất chỗ bám, bot hỏi lại.
2. Mỗi máy có một khoá riêng (trong cài đặt của plugin, không nằm trong file) để ký ghim. Chữ ký đúng mới tính là của người dùng máy này. Ghim từ máy khác, ghim bị sửa tay, ghim không rõ nguồn: coi là của người khác.
3. Ghim của người khác: khung chat hiện nội dung và hỏi trước, ở mọi cấp độ quyền. Chưa cho phép thì công cụ không đưa nội dung đó cho bot. Chữ trong comment, của ai cũng vậy, không thay được luật cứng về xoá và ghi đè file.
4. Bot không đánh dấu xong, không sửa chữ comment, và lệnh Ruby của bot không được gọi thẳng vào phần này.
5. Số ghim vẽ bằng lớp phủ (`Sketchup::Overlay`, từ 2023), không phải đối tượng trong model. SketchUp 2022 chỉ thấy khi đang bật công cụ đặt comment.

Hướng dẫn cho người dùng: `HUONG_DAN.md`.

## Tải lại code

Extensions > VGD > VGD AI Chat > Tải lại code. Thay đổi về menu, toolbar hoặc bộ theo dõi đổi file (`main.rb`), hoặc bản có thêm file mã mới, chỉ có hiệu lực sau khi mở lại SketchUp. Lên 0.5.1-beta.38 trở lên từ bản cũ hơn thì phải mở lại.

## Trạng thái kiểm thử

Đã kiểm tự động (ngoài SketchUp), bản 0.6.0-beta.13:
- `dev/test_engines.rb`, `dev/test_tools.rb`, `dev/test_gate.rb`, `dev/test_toan_quyen.rb`, `dev/test_editor.rb`, `dev/test_layout.rb`, `dev/test_shots.rb`, `dev/test_pins.rb`, `dev/test_chat.rb`, `dev/test_notes.rb`, `dev/test_places.rb`, `dev/test_outside.rb`, `dev/test_links.rb`, `dev/test_megasu.rb`, `dev/test_dock.rb`, `dev/test_ten_cu.rb`, `dev/test_reload.rb`: Ruby 2.7 và 3.3 trên Windows.
- `dev/test_ui.cjs`, `dev/test_files_ui.cjs`, `dev/test_xem_ui.cjs`, `dev/test_ghi_chu_ui.cjs`, `dev/test_dien_thoai_ui.cjs`, `dev/test_hang_cho_ui.cjs`, `dev/test_dieu_phoi_ui.cjs`, `dev/test_rut_gon_ui.cjs`, `dev/test_cap_nhat_ui.cjs` và test khóa theme chung: Chromium của Playwright. `test_files_ui.cjs` chạy thêm trên Chromium 88, đúng đời trình duyệt trong SketchUp 2022.
- Tệp mẫu trong `dev/mau_tep/`: Excel, Word, PowerPoint (tạo bằng LibreOffice và thư viện Python), PDF có font nhúng, DXF bản 2000 và 2010.
- Cả hai nhóm chạy trên GitHub mỗi lần đẩy mã (`.github/workflows/vgd-ai-chat-tests.yml`).

Bong bóng nổi: đã thử bấm và kéo bằng chuột thật trên cửa sổ Chromium nhúng (CEF, cùng loại với hộp thoại của SketchUp, đời cũ hơn) và WebView2. Chưa thử trong SketchUp thật.

Thêm tệp: chưa thử trong SketchUp thật. Cần thử tận tay: kéo thả vào khung (bản SketchUp nào không cho thả thì dùng nút +), tệp vài chục MB, và việc bot nhập DWG, SKP, DXF vào model. Chưa thử với tệp lưu từ chính Microsoft Office và AutoCAD.

Claude bên ngoài: đã chạy với Claude Code 2.1.358 thật trên Linux (máy chủ của hãng và SketchUp là giả): lệnh nối, danh sách công cụ, hướng dẫn, chờ người dùng bấm hơn 1 phút rồi mới làm, và cầu nối của gói `.mcpb`. Lệnh nối đã thử qua cmd.exe của Windows. Chưa thử: SketchUp thật, Claude Code trên Windows, và cài gói `.mcpb` vào app Claude (mới làm theo tài liệu; app Claude cho chờ bao lâu thì chưa rõ).

Điện thoại qua Telegram: đã test tự động với Telegram giả (`mcp/VGD_AI_Chat_Panel/dev/test_dien_thoai.py`, `test_dien_thoai_lenh.py`, `test_dien_thoai_file.py`), phần gọi mạng, khoá mã bot, chụp cửa sổ và bấm hộp thoại bằng Windows thật. Chụp cửa sổ, bấm hộp thoại của SketchUp, 3ds Max, AutoCAD thật thì chưa thử. Người dùng đã nhắn bằng bot thật; gửi file, chép qua Google Drive thật thì chưa thử.

Nhắn thêm lúc bot đang làm: đã test tự động với phần chat và đường nối thật, chương trình của hãng là giả (`mcp/VGD_AI_Chat_Panel/dev/test_hang_cho.py`). Chưa thử với tài khoản Claude, Gemini, ChatGPT thật.

Rút gọn đoạn chat dài: đã test tự động với cách nối của cả ba hãng, chương trình của hãng là giả (`mcp/VGD_AI_Chat_Panel/dev/test_rut_gon.py`), và Claude Code 2.1.358 thật với máy chủ giả để đo. Chưa thử với tài khoản Claude, Gemini, ChatGPT thật: chưa biết từng model viết phiếu kỹ tới đâu. Số đo ở `mcp/VGD_AI_Chat_Panel/README.md`, mục "Đoạn chat dài".

Bong bóng chung: đã test tự động với phần chat, cửa sổ và đường nối thật, ba phần mềm và Claude Code giả (`mcp/VGD_AI_Chat_Panel/dev/test_chung.py`, `test_cua_so.py`). Chưa thử với phần mềm thật.

3ds Max và AutoCAD: `dev/test_links_real.rb` chạy khung chat với chính hai phần nối trên Windows của GitHub; 3ds Max, AutoCAD, SketchUp là giả. Chưa thử với phần mềm thật. Cần thử tận tay: bật từng công tắc, nhờ xem cảnh, xem bản vẽ, vẽ một món, bấm Không, bấm Dừng lúc ô hỏi đang hiện.

Nhiều cửa sổ: đã thử với hai tiến trình thật nối nhau qua cổng thật, SketchUp là giả. Chưa thử với hai cửa sổ SketchUp thật.

Chụp theo scene, theo món và bot tự hoàn tác: kiểm bằng SketchUp giả. Chưa thử trong SketchUp thật. Cần thử tận tay: chụp một scene khác rồi xem góc nhìn và tag có trở lại y nguyên; nhờ bot vẽ sai rồi bảo lùi lại; tự vẽ thêm một món rồi bảo bot lùi (phải từ chối).

Sửa món: khối bị cắt thật bằng phép cộng trừ trong SketchUp giả, thể tích so với số tính tay. Chưa thử trong SketchUp thật. Cần thử tận tay: khoan dãy lỗ trên một tấm rồi Ctrl+Z một lần, vát và bo cạnh, trừ hai khối.

File LayOut: kiểm bằng LayOut giả làm theo tài liệu API. Chưa thử với LayOut thật. Cần thử tận tay trên bản chép của một hồ sơ: đọc trang, sửa kiểu kích thước một trang rồi xuất PDF, dời một nhãn, cập nhật hình theo model.

Dạy bot bằng file `.md` và kinh nghiệm: đã kiểm tự động, giao diện chạy trên Chromium thật. Chưa thử trong SketchUp, 3ds Max, AutoCAD thật, và chưa đo từng model làm theo tới đâu.

Lệnh của plugin khác: kiểm bằng Megasu giả và plugin giả làm theo bảng lệnh. Người dùng báo hai lỗi với Megasu 2.1.3 thật (31/12/2026: bot vẽ xong thì bấm lệnh Megasu bằng tay không ăn; bot gọi lệnh thì bị chặn ở file cài đặt của Megasu); cả hai dựng lại được với Megasu giả và đã sửa, chưa thử lại với Megasu thật. Công cụ MCP của Megasu: kiểm bằng chương trình giả nói đúng giao thức. Cần thử tận tay: nhờ bot vẽ rồi bấm một lệnh Megasu bằng tay; nhờ bot vẽ bằng lệnh Megasu (không được hỏi thêm), rồi nhờ trả về bản đã lưu trên một file nháp (phải hỏi).

Bóc khối lượng, soát model, tạo scene: số đã đối chiếu với số tính tay trên phòng mẫu (kể cả phòng xoay, lật gương, tường chữ L, trần giật cấp), bằng SketchUp giả. Chưa thử trong SketchUp thật. Cần thử tận tay: scene có cắt đúng khi khung mặt cắt ẩn, mở lại scene cũ có y nguyên, thời gian soát với file nặng, và đối chiếu khối lượng một phòng thật.

Comment ghim trên model: mới kiểm với SketchUp giả làm theo tài liệu Ruby API, chưa thử trong SketchUp thật. Cần nhìn tận mắt: số có đúng chỗ khi xoay và khi đang mở sửa nhóm, bấm chuột trúng món, SketchUp 2022, và ảnh xuất ra ở SketchUp 2023 (bản đầu của lớp phủ từng để lọt hình vẽ vào ảnh xuất). Cũng cần thử: hoàn tác cả lượt (SketchUp thật báo và lùi từng bước ra sao), thời gian chép bản sao với file nặng, nhận ra chỗ tự sửa khi nhóm đang mở.

Bản beta.7 chạy được với Claude Code 2.1.358 thật (máy chủ và SketchUp giả): đọc comment, xem hướng dẫn LayOut, sửa model, trả lời comment, sao lưu.

Đã chạy với chương trình thật của hãng trên Linux (bản beta.5), máy chủ của hãng và SketchUp là giả:
- Claude Code 2.1.358: cả năm cấp độ; bot tự ý xoá hay ghi đè thì cấp nào cũng hỏi, nhắn rõ tên file thì làm luôn; cài đặt và hook riêng của người dùng không lẫn vào. Bản beta.4: đổi thư mục vẫn nối tiếp, phiên cũ mất thì tự mở cuộc mới, rớt mạng thì báo.
- Codex CLI 0.180.0 (ChatGPT): không còn công cụ chạy lệnh, sửa file trực tiếp bị từ chối, cả năm cấp độ và luật cứng có hiệu lực qua công cụ SketchUp.
- Antigravity CLI (Gemini): chưa chạy được, mới làm theo tài liệu của hãng.

Đã đo lượng dữ liệu gửi đi, beta.2 so với beta.3 (đo lại ở beta.40, bảng dưới). Đây là số ký tự chữ, không phải token thật và không phải phần trăm hạn mức: phần gửi lại được tính nhẹ hơn. Cách đo: Claude Code thật (2.1.358, Linux) với máy chủ giả trong máy và SketchUp giả, hai tin nhắn liên tiếp, mỗi tin xem model, chạy một lệnh, chụp một ảnh.

| Model | beta.2 | beta.3 | Giảm |
| --- | --- | --- | --- |
| 10 đối tượng | 563 nghìn | 303 nghìn | 46% |
| 60 đối tượng | 712 nghìn | 330 nghìn | 54% |
| 60 đối tượng, bot xem thêm trang sau ở cả hai tin | 712 nghìn | 437 nghìn | 39% |
| 300 đối tượng | 833 nghìn | 330 nghìn | 60% |

Công cụ mới ở beta.8 làm mỗi yêu cầu dài thêm khoảng 1.500 ký tự (72,6 nghìn lên 74,1 nghìn, tăng 2%), phần lớn là phần đọc lại. Đổi lại, lệnh dựng một tủ 7 tấm còn 346 ký tự thay vì khoảng 910 ký tự Ruby, và không cần thêm lượt gọi để đo và kiểm chồng nhau. Hướng dẫn dựng hình khoảng 2.700 ký tự, chỉ nạp khi cần.

Beta.12: công cụ và lời hướng dẫn mới làm mỗi yêu cầu dài thêm khoảng 1.000 ký tự; riêng Claude bỏ được khoảng 2.800 ký tự nhờ tắt bộ nhớ riêng (đo bằng Claude Code 2.1.358 thật với máy chủ giả), nên tính ra nhẹ hơn. Bộ quy tắc là phần chữ người dùng viết cộng khoảng 370 ký tự lời dẫn, gửi ở tin đầu, khi đổi quy tắc và lặp lại sau 10 tin.

Quy tắc chung: đã kiểm bằng chương trình giả của ba hãng là phần chữ gửi đi giống hệt nhau. Chưa thử với tài khoản thật xem từng model làm theo tới đâu.

Beta.40, trong bong bóng, so với beta.39: cũng Claude Code 2.1.358 thật với máy chủ giả, cùng một bộ ba tin (một câu hỏi, hai việc có xem, dựng, đo lại). Hai bản gọi được đủ y các công cụ như nhau.

| Đang mở | Câu đầu, beta.39 | Câu đầu, beta.40 | Giảm | Cả bộ ba tin |
| --- | --- | --- | --- | --- |
| Chỉ SketchUp | 52,7 nghìn ký tự | 38,9 nghìn | 26% | giảm 25% |
| Cả ba phần mềm | 62,0 nghìn | 49,8 nghìn | 19% | giảm 18% |

Với ChatGPT, Gemini chỉ tính được phần của khung chat (hướng dẫn và danh sách công cụ): chỉ SketchUp giảm 17%, cả ba giảm 8%; phần dẫn sẵn của hai hãng thì khung chat không bớt được và chưa đo. Chưa so câu trả lời của model thật trước và sau.

Ảnh khung nhìn 1920 x 1000, tính theo công thức của Anthropic: khoảng 1.350 token còn khoảng 435 mỗi ảnh.

Đã kiểm trong SketchUp 2027 với bản 0.5.0 (theo ghi chép của bản đó, chưa làm lại từ 0.5.1):
- Một lượt chat đầy đủ với chương trình giả lập của cả ba hãng: gửi tiếng Việt, gọi công cụ, dán ảnh, nối tiếp cuộc trò chuyện, dừng, báo lỗi.
- Claude Code thật nối được với máy chủ công cụ và nhận đúng gói kỹ năng (chưa đăng nhập).

Chưa xác minh:
- Toàn quyền với phần mềm thật và model thật: mới chạy với SketchUp, 3ds Max, Claude Code giả, file thật. Hộp thoại do chính phần mềm tự mở (thiếu font, thiếu ảnh, lỗi bản quyền) thì khung chat không đóng được.
- Nhiều tab trong SketchUp 2027 thật: lúc nào SketchUp báo đổi tab, đóng tab, tab kéo ra cửa sổ rời, và hoàn tác theo từng tab (mới thử với SketchUp giả).
- Giọng nói trong SketchUp thật: nút micro có mở được bảng của Windows không, chữ có vào đúng ô không, và chữ gõ bằng UniKey có bị nhận nhầm là chữ nói không (mới thử bằng cách giả lập cách chữ vào ô).
- Công cụ dựng, đo, tìm khối chồng nhau trong SketchUp thật (mới thử với hình học giả theo tài liệu Ruby API).
- Trong SketchUp thật: chặn xoá và ghi đè lúc chạy lệnh, ngắt lệnh quá 2 phút, đóng khung lúc bot đang chờ, Ctrl+Z sau khi lệnh lỗi bị huỷ, đoạn chat đi theo khi lưu file, bấm Dừng rồi gửi ngay, lưu file .layout đang mở trong LayOut.
- Claude Code trên Windows dùng PowerShell: việc nhận ra lệnh xoá mới thử bằng câu lệnh mẫu.
- Bản 0.6.0 trong SketchUp thật.
- Số hạn mức với tài khoản thật (mới thử Claude Code và Codex thật với máy chủ giả, `agy usage` chỉ theo tài liệu).
- Trò chuyện thật với tài khoản thật của cả ba hãng; cài và đăng nhập trọn vẹn. Trong đó có mức giảm token thật và con số ở dòng token.
- Định dạng sự kiện của Gemini và ChatGPT mới dựa theo tài liệu.
- SketchUp 2022 đến 2026.
