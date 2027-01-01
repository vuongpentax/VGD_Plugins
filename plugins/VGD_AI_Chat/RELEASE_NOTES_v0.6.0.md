# VGD AI Chat 0.6.0

Một công trình nhiều phần mềm thì có bot điều phối chia việc. Nhắn thêm được khi bot đang làm, không phải dừng việc đang chạy. Đoạn chat dài thì tự rút gọn cho đỡ token.

Megasu và 3ds Max (beta.13):

- Megasu: bot vẽ xong thì bấm lệnh Megasu bằng tay vẫn ăn. Bot gọi lệnh Megasu không còn bị chặn vì Megasu đọc file cài đặt của chính nó.
- Bot dùng được bộ công cụ MCP của Megasu ngay trong khung chat, theo đúng cấp độ quyền, có hoàn tác. Lệnh dọn file (quick_purge) hay treo nên bot không được gọi.
- 3ds Max: chụp theo góc (trên, trước, phối cảnh...) chạy được. Xoá, sửa món theo id không còn báo "không có món".
- Lỗi MAXScript chỉ đúng dòng sai kèm đoạn mã. Bot chạy được tệp .ms có sẵn, sai dòng nào sửa dòng đó, đỡ tốn token.
- Chụp soi đường lưới, khung dây, phóng tới đúng món. Render thử, lấy ảnh render gần nhất.
- Xem cảnh có số mặt, số đỉnh, modifier, RAM đang dùng. Lệnh chạy quá 2 phút, làm máy gần hết RAM hoặc thêm hơn 5 triệu mặt thì tự dừng và trả cảnh lại như cũ. Bấm Dừng thì vòng lặp đang chạy cũng dừng.
- Dựng lưới từ danh sách đỉnh và mặt, thêm và sửa modifier, tìm và chạy script, lệnh đã cài.
- Bot xem được cả cửa sổ 3ds Max và hộp thoại của script, bấm được nút trong đó. Mỗi lần bấm đều hỏi, trừ cấp Toàn quyền. Hộp an toàn của 3ds Max và ô hỏi phép của VGD thì chỉ người dùng bấm.

Nghe, nói tiếng Việt ngay trên máy (beta.12):

- Nút micro: máy tự nghe tiếng Việt, không cần mạng, tiếng nói không gửi đi đâu. Chữ hiện vào ô, số được in đậm để soi lại rồi mới gửi. Lần đầu tải gói 39 MB.
- Tin thoại Telegram: bot nghe được. Có số, có lời xoá hay lưu đè, hoặc nghe chưa chắc thì bot chép lại lời nghe được, bấm Đúng rồi mới làm, kể cả ở Toàn quyền.
- Nút loa: bot đọc câu trả lời thành tiếng trong khung chat, tắt sẵn. Sáu giọng Bắc, Trung, Nam, đọc ngay trên máy. Lần đầu tải 97 MB. Bấm loa hoặc micro là bot im.
- Nút Xoá tất cả đoạn chat cũ ở cuối ngăn trái: hỏi một lần, có số đoạn. Giữ đoạn đang mở, đoạn đang làm dở; không đụng file thiết kế, bản cũ.
- Lời nói không bao giờ được tính là cho phép xoá, đổi tên, lưu đè.
- Gói cài nặng hơn vì có thêm phần nghe và phần đọc.

Gửi file, hạn mức, mở app từ Telegram (beta.11):

- Việc xong có file thì Telegram có nút, bấm là nhận về điện thoại. Lấy file khác: /gui, hoặc /gui rồi tên file. File gốc (skp, max, dwg...) thì có nút nhờ bot xuất ảnh hay PDF trước.
- File quá 50 MB, Telegram không gửi được, thì chép thêm một bản vào thư mục GUI KHACH trong Google Drive trên máy. Không đè file trùng tên, không tự chia sẻ, không tự gửi cho khách.
- /hanmuc: từng hãng còn bao nhiêu phần trăm, cửa sổ 5 giờ và tuần, giờ mở lại.
- /mo hiện mọi phần mềm có trên máy; bấm mở là bật luôn cho bot dùng. /app có nút Tắt hết app.
- Nhắn ngắn như "còn bao nhiêu hạn mức", "mở Photoshop", "gửi file" thì máy làm liền, không tốn token. /rutgon rút gọn đoạn chat dài.
- Bảng chia việc: nút Chat ngay trên dòng của từng việc, khỏi sổ ra; trên Telegram cũng có.
- Sửa lỗi từ beta.8: bấm /mo lúc thư mục dự án có file thì điện thoại nhắn tiếp không ai trả lời, phải mở lại khung chat.

Nút Cập nhật (beta.10):

- Có bản mới trên GitHub thì khung chat tự báo: một dòng trên ô nhắn, thông báo của Windows, và tin Telegram nếu đã nối điện thoại. Mỗi bản báo một lần, có nút Để sau.
- Bấm Cập nhật, ở máy hay trên điện thoại, thì tự tải, cài đè rồi mở lại. Không phải tải gói, giải nén, chạy CAI_DAT.BAT bằng tay nữa.
- Không bao giờ tự cài khi chưa bấm. Bot đang làm dở thì chờ xong việc và hết tin chờ mới cập nhật.
- Gói phải đúng mã SHA-256 mới cài. Cài hỏng hoặc bản mới không mở lên được thì tự trả lại bản đang dùng và nói lý do.
- Giữ nguyên đoạn chat, cài đặt, quy tắc, kỹ năng, nối điện thoại, chữ đang gõ dở.
- SketchUp, 3ds Max, AutoCAD đang mở thì không bị tắt; phần của phần mềm đó lên bản mới sau khi đóng nó.
- Kiểm tra bằng tay: nút ba gạch, Cập nhật; hoặc /capnhat trên Telegram. Tắt nhận bản thử (beta) ở đó.

Nhật ký màn hình (beta.9):

- Bật ở ngăn trái, mục Nhật ký màn hình, hoặc /nhatky trên Telegram. Tắt sẵn.
- Bot sửa gì trong SketchUp, 3ds Max, AutoCAD, Office, phần mềm thiết kế thì chụp lại cửa sổ đó, ghi một dòng: giờ, phần mềm, việc, file. Xong việc thì ghép thành một video tua nhanh, mỗi bước 1,5 giây. Bảng điều phối nhiều phần mềm thì chung một cuốn.
- Chụp và ghép trên máy, bằng bộ làm video có sẵn của Windows. Không gửi ảnh cho bot, không tốn token. Bấm /nhatky thì video mới đi qua Telegram.
- Chụp không được thì ghi lý do vào dòng đó, bot vẫn làm tiếp.
- Chiếm tối đa 1 GB, đầy thì bỏ cuốn cũ nhất.

Điều khiển hết từ Telegram (beta.8):

- Lệnh nằm trong nút Menu của Telegram, bấm là chính: /trangthai có nút dẫn tới mọi thứ, /quyen, /model, /app, /mo, /chup, /doan, /bancu, /dieuphoi, /dung, /moi.
- /quyen đổi được cả sáu cấp, bật được Toàn quyền ngay từ điện thoại, lần đầu có lời cảnh báo và nút xác nhận. Chỉ tài khoản đã ghép bấm được.
- /mo mở SketchUp, 3ds Max, AutoCAD và app đang bật, mở thẳng file gần đây, hoặc tìm file theo tên (gõ không dấu cũng được). /chup gửi ảnh cả cửa sổ, kể cả khi bị cửa sổ khác che hay đang thu nhỏ.
- Bot dừng thì điện thoại được báo liền, kể cả việc nhắn ở máy tính rồi đi: lỗi, hết hạn mức (báo giờ mở lại), phần mềm chưa mở, hộp thoại đang chặn, mất mạng. Mỗi thứ có nút gỡ: Thử lại, Làm tiếp, Đổi model, mở phần mềm, hoặc bấm đúng nút của hộp thoại đó.
- Ở Toàn quyền thì hết hạn mức, máy chủ quá tải, mất mạng là tự hẹn làm tiếp, có nút thôi.
- Vẫn phải làm ở máy tính: ghép điện thoại, đăng nhập lại Claude, Gemini, ChatGPT, cài phần mềm, hộp thoại quyền quản trị của Windows, mở máy, đánh thức máy, mở khoá màn hình.

Toàn quyền (beta.7):

- Cấp độ quyền thứ sáu, tắt sẵn: bot làm tới xong không hỏi câu nào, dùng được khi đi ngủ hay ra ngoài. Áp dụng cho Claude, Gemini, ChatGPT, mọi phần mềm và app đã nối, tin từ điện thoại, và bot điều phối (bảng việc tự chạy).
- Trước khi đè, xoá, đổi tên file có sẵn thì tự cất bản cũ. Mục Bản cũ ở ngăn trái: xem danh sách, bấm Lấy lại, biết đang chiếm bao nhiêu ổ đĩa. Không tự xoá bản nào.
- Cất không được thì bỏ qua đúng việc đó, làm tiếp, cuối lượt kể lại đã đè, xoá, bỏ qua những gì.
- Không đụng Windows, Program Files, gốc ổ đĩa, cài đặt và khoá của khung chat: từ chối luôn chứ không hỏi. Claude bên ngoài không được cấp này.
- Hộp thoại do lệnh của bot mở ra không làm phần mềm đứng chờ: hộp chỉ có OK thì tự đóng, hộp phải chọn thì không mở.
- Năm cấp cũ giữ nguyên, Bypass vẫn hỏi khi xoá, lưu đè.

Điều phối và nhiều việc cùng lúc từ điện thoại (beta.6):

- Sửa lỗi: bảng việc đang chạy mà nhắn thêm việc từ điện thoại thì không có nút Chạy cho việc mới, phải ra máy bấm. Giờ bảng mới tới thành tin mới, có nút chạy đúng việc vừa thêm.
- Sửa lỗi: nhiều việc chạy song song thì câu xin phép của việc trong bảng bị giữ ở máy tính khi máy vừa có người đụng tới. Giờ bảng bấm từ điện thoại thì mọi câu xin phép tới thẳng điện thoại, mỗi việc một tin, ghi việc nào, phần mềm nào, định làm gì; bấm ở một bên thì nút bên kia hết hiệu lực.
- Chia việc ở máy tính rồi đi chỗ khác thì bảng cũng qua điện thoại. Có người ở máy mà 3 phút không ai bấm thì cũng gửi.
- Ở cấp độ Plan, nút Chạy trên điện thoại cho chọn hỏi từng bước hoặc tự sửa, không phải ra máy đổi.
- /dung dừng được cả bảng việc. /trangthai đưa bảng xuống dưới cùng. Bảng tạm dừng vì hết hạn mức thì có nút Chạy tiếp trên điện thoại.
- Mức quyền, luật xoá và lưu đè, khoá theo tài khoản Telegram giữ nguyên.

Nối CorelDRAW, Illustrator, Photoshop, Archicad (beta.5):

- Nút App có thêm mục Phần mềm thiết kế, tắt sẵn, bật từng phần mềm.
- CorelDRAW, Illustrator: bot đọc, vẽ, sửa thẳng trong bản vẽ đang mở: khung, chữ, đường, hàn, cắt, viền quanh chữ, kích thước, lớp, trang. Đúng cỡ thật, mm.
- Photoshop: chữ, hình, đặt ảnh, chỉnh màu bằng lớp riêng, tách nền, cắt, đổi cỡ, xuất ảnh. Lớp nền không bị đụng tới.
- Archicad (25 tới 30): đọc tầng, phần tử, thuộc tính, bảng số liệu; vẽ và sửa tường, sàn, cửa, chữ, kích thước...; xem ảnh cửa sổ; xuất bộ Publisher ra thư mục mới. Cần người dùng tự cài add-on miễn phí Tapir, bot chỉ cách.
- Bot tự xem ảnh vừa làm, phóng gần được từng hình, từng lớp. Xuất PDF, SVG, PNG, JPG, EPS, DXF, lưu cho bản cũ mở được.
- Chữ giữ là chữ, đúng font. Máy thiếu font thì bot báo. Font VNI, TCVN3 thì tự đổi bảng mã.
- Một lần bot làm là một lần Ctrl+Z. Bản trước khi sửa được cất lại. Lưu, xuất đè thì hỏi như cũ, ở mọi cấp độ quyền.
- Tự dò bản trên máy: CorelDRAW từ X4, Illustrator và Photoshop từ CS5, Archicad từ 25. Lệnh nào bản cũ không có thì bot nói rõ. Mới test với bản giả, chưa chạy với phần mềm thật.

Đỡ token (beta.4):

- Đoạn chat dài tới chừng 40 nghìn token thì bot tự lập một phiếu tóm tắt: đang làm gì, đã làm gì, số đo, file, lời dặn, việc còn dở. Tin sau làm tiếp từ phiếu, không gửi lại kết quả đo, danh sách món, ảnh chụp đã dùng xong. Đo trên đoạn mẫu 40 tin: nhẹ hơn khoảng 30% cả đoạn (số ước tính, xem README của bong bóng).
- Kèm phiếu còn có tin người dùng đã nhắn và hai lượt cuối chép nguyên văn, ảnh và tệp đã gửi, ghi chú trên ảnh chưa làm xong. Bot cần chuyện cũ thì tự tìm lại trong đoạn chat.
- Phần chat cũ trên màn hình còn nguyên. Bấm vào phiếu để xem, sửa; chưa nhắn gì thêm thì nối lại đoạn đầy đủ được.
- Phiếu không bao giờ được tính là lời cho phép: xoá, đổi tên, lưu đè vẫn hỏi như cũ, cho cả Claude, Gemini, ChatGPT.
- Lập phiếu mất vài giây tới vài chục giây, chạy ngầm, bot không đụng vào phần mềm nào. Nhắn lúc đó thì tin chờ một chút. Không lập được thì giữ đoạn đầy đủ, chat như thường.
- Tắt, hoặc bấm Rút gọn ngay: bấm dòng hạn mức cuối khung.
- Đoạn điều phối đang có bảng việc, đoạn làm một việc của bảng, kế hoạch đang chờ duyệt thì không rút gọn.
- Bot trả lời 1 đến 3 câu, cần hỏi thì mỗi lần một câu kèm lựa chọn đánh số. Cảnh báo, lỗi, chỗ ước tính, việc chưa xong, danh sách người dùng xin thì vẫn ghi đủ.

Bot điều phối (beta.3):

- Nút Điều phối cạnh ô nhắn. Bật lên thì bot chỉ xem và chia việc: mỗi việc một phần mềm (SketchUp, 3ds Max, AutoCAD, Word, Excel, PowerPoint, app Craft đang bật), tối đa 8 việc, đưa ra một bảng để xem trước. Muốn đổi thì nhắn, chỉ việc vừa đổi phải duyệt lại.
- Bấm Chạy thì mỗi việc có một bot riêng, hai bot cùng lúc, hai bot không bao giờ làm chung một cửa sổ. Việc nào chờ số liệu thì tự chờ; số đo đi bằng phiếu có tên, giá trị, đơn vị, file nguồn. Phiếu thiếu số hoặc sai đơn vị thì khung chat không nhận.
- Bảng đổi ngay tại chỗ khi có việc xong, hỏng hoặc đang hỏi. Bấm vào dòng để xem lời giao, số liệu, file làm ra, hoặc mở đoạn chat của việc đó mà nói thẳng với bot.
- Việc hỏng thì chỉ các việc chờ nó đứng lại; Làm lại, Bỏ, Dừng hết, Chạy tiếp ngay trên bảng. Hết hạn mức hay mất mạng thì cả bảng tạm dừng, việc đã xong giữ nguyên.
- File nguồn bị sửa sau khi đã đo thì bot đo lại rồi mới làm việc sau; việc đã xong theo số cũ thì bảng ghi rõ.
- Bấm Chạy chỉ duyệt cách chia việc. Lời bot điều phối viết không được tính là lời cho phép: xoá, đổi tên, lưu đè file thì từng bot vẫn hỏi, ở cấp độ quyền nào cũng vậy.
- Điện thoại: /dieuphoi để bật, tắt; bảng là một tin có nút Chạy, tự đổi khi có việc xong.
- Mỗi việc là một lượt chat riêng, nên tốn hạn mức hơn nhắn một bot.

Thông báo của Windows (beta.2):

- Bot làm xong, gặp lỗi hoặc cần cho phép thì Windows hiện thông báo ở góc màn hình, như mọi phần mềm khác. Bấm vào thì khung chat mở ra đúng đoạn đó.
- Đang ngồi nhìn khung chat, tự bấm Dừng, hoặc còn tin chờ chưa làm hết thì không báo. Việc nhắn từ điện thoại thì báo ở điện thoại, trừ khi cần cho phép.
- Thông báo không có nút cho phép: phải mở khung chat, đọc rồi mới bấm.
- Muốn tắt thì vào Settings, System, Notifications của Windows, gạt tắt VGD AI Chat.

Nhắn chen, tin xếp hàng (beta.1):

- Bot đang làm vẫn gõ và gửi tiếp được, kèm ảnh, tệp, ghi chú như thường. Tin nằm chờ phía trên ô nhắn, bot xong việc trước thì tự làm tới, mỗi tin một lượt, đúng thứ tự gửi. Tối đa 10 tin chờ cho mỗi đoạn chat.
- Tin chưa tới lượt thì bấm Sửa để đưa về ô nhắn, bấm Bỏ để thôi.
- Bấm Dừng thì dừng việc đang chạy, tin chờ được giữ lại; bấm Làm tiếp hoặc Bỏ hết. Lượt đang chạy bị lỗi (hết hạn mức, mất mạng) cũng giữ lại như vậy.
- Tin chờ không bao giờ được tính là trả lời cho câu xin phép. Bot đang hỏi thì vẫn phải bấm nút ở câu hỏi. Tới lượt tin nào thì cấp độ quyền, luật xoá và lưu mới xét theo đúng tin đó, cho cả Claude, Gemini, ChatGPT.
- Tin nhắn từ điện thoại và tin gõ ở máy tính nằm chung một hàng chờ. /dung ở điện thoại không còn bỏ mất tin đang chờ, mà hỏi làm tiếp hay bỏ.
- Hoàn tác cả lượt chỉ lùi phần làm cho tin gần nhất.
- Đóng bong bóng khi còn tin chờ thì có hỏi trước; đóng rồi thì tin chờ mất.

Sửa lỗi:

- Phần mềm khác (diệt virus, đồng bộ) giữ tệp đoạn chat một chốc thì bot không còn bị dừng ngang; đoạn chat được ghi lại sau.
