# VGD AI Chat 0.5.1

Đưa plugin vào repo VGD_Plugins, chỉnh theo quy tắc chung, làm cho đỡ tốn token và sửa các lỗi về an toàn file, mất chat, báo sai.

Ảnh 3ds Max đúng màu (beta.45):

- Ảnh khung nhìn 3ds Max trong bảng Ghi chú, và ảnh bot nhận để xem, cùng màu với khung nhìn đang thấy. Bản trước có máy ra ảnh gần trắng xoá vì ảnh bị chỉnh sáng nhiều lần liền.
- Lúc chụp, 3ds Max so màu ảnh với khung nhìn đang hiện trên màn hình để chọn cách chụp đúng, rồi nhớ cho lần sau. Chỉ so màu, phần cửa sổ khác đang che không vào ảnh. Lần đầu nên để khung nhìn 3ds Max lộ ra ít nhất một nửa.

Xác nhận từ xa việc nhắn ở máy tính (beta.44):

- Nhắn việc ở máy tính rồi đi chỗ khác, bot cần xác nhận mà 1 phút không ai đụng chuột, bàn phím thì câu hỏi có nút bấm gửi qua điện thoại đã ghép. Vừa rời máy mà nhắn gì từ điện thoại thì hỏi qua ngay.
- Bấm ở máy hay ở điện thoại đều được, bên nào trước thì tính bên đó. Trả lời qua điện thoại thì kết quả của việc đó cũng gửi về điện thoại. Đang ngồi ở máy thì điện thoại không kêu.
- Nhắn /dung lúc máy đang làm việc nhắn ở máy tính thì có báo đã dừng.

Mở cùng Windows (beta.43):

- Nút gạt Mở cùng Windows trong ngăn bên trái, và trong mục Điện thoại khi đã nối. Tắt sẵn. Bật thì đăng nhập Windows xong bong bóng tự mở, thu gọn sẵn thành nút tròn, không giành con trỏ.
- Ai đã tự chép biểu tượng VGD AI Chat vào thư mục Startup thì cài bản này xong nó cũng mở thu gọn sẵn, và nút gạt đang ở chỗ bật.

Nhắn từ điện thoại qua Telegram (beta.42):

- Mục mới Điện thoại (Telegram) trong ngăn bên trái. Tắt sẵn. Người dùng tự tạo một bot bằng BotFather, dán mã bot một lần, quét mã QR bằng điện thoại, rồi bấm xác nhận ở máy tính.
- Nhắn việc, gửi ảnh cho bot đó thì bot trong khung chat làm trên máy tính, với model và cấp độ quyền đang chọn. Câu trả lời và ảnh khung nhìn chụp sau lần sửa cuối gửi về điện thoại. Đoạn chat ở máy tính cũng thấy, ghi rõ là nhắn từ điện thoại.
- Việc cần phép thì điện thoại hiện câu hỏi với nút bấm ghi rõ làm gì, file nào. Bấm ở máy tính cũng được, bên nào trước thì tính bên đó. Nút dùng một lần, để quá 30 phút thì hỏi lại.
- Chữ nhắn từ điện thoại không bao giờ được tính là lời cho phép xoá, lưu đè, kể cả khi ghi rõ tên file, vì có thể đọc bằng giọng nói và nghe sai.
- Tin nhắn lúc máy tắt, ngủ hoặc mất mạng: máy mở lại thì hỏi có làm không, không tự làm.
- Lệnh trên điện thoại: /trangthai, /dung, /moi. Tắt hoặc ngắt điện thoại ở máy tính lúc nào cũng được.
- Tin và ảnh đi qua máy chủ Telegram. Chưa nghe được tin thoại, chưa nhận tệp; nói thì bấm micro trên bàn phím điện thoại.

Word, Excel, PowerPoint đang mở (beta.41):

- Nút Craft đổi tên thành App, có thêm Excel, Word, PowerPoint. Máy có cài phần mềm nào thì hiện phần mềm đó, tắt sẵn, bật từng cái.
- Bật rồi thì bot đọc và sửa thẳng trong file đang mở, nhìn thấy ngay. Excel: ghi ô, công thức, định dạng, sắp xếp, table, biểu đồ. Word: chèn, sửa, xoá đoạn, tìm thay chữ, bảng, ảnh, comment. PowerPoint: thêm, sửa slide, chữ, ảnh, bảng, và bot xem lại được ảnh slide.
- Trước lần sửa đầu tiên của mỗi tin nhắn, bản đang có được cất vào `sao_luu\Office` trong thư mục dữ liệu của khung chat, đoạn chat ghi rõ đường dẫn. Word chưa lưu lần nào thì không có bản để cất, lùi bằng Ctrl+Z.
- Sửa chưa phải là lưu. Lưu, lưu đè thì hỏi theo cấp độ quyền như mọi file khác, trừ khi tin nhắn đã nói rõ.
- Macro không chạy khi bot mở file. Công thức lấy số từ mạng, từ file khác thì bot không ghi được.
- Chỉ gửi thêm công cụ của phần mềm đang bật, nên tắt thì tin nhắn không nặng thêm.

Nhẹ token hơn mỗi tin (beta.40):

- Chỉ gửi hướng dẫn của phần mềm đang mở và app Craft đang bật. Mở thêm phần mềm giữa chừng thì gửi thêm đúng phần đó một lần, không gửi lại từ đầu.
- Với Claude: bỏ các kỹ năng lập trình và lời dặn về git mà Claude Code tự kèm theo, khung chat không dùng tới.
- Đo với cùng bộ việc: một câu hỏi ngắn khi chỉ mở SketchUp gửi ít hơn 26%, mở cả ba phần mềm ít hơn 19% (Claude). ChatGPT, Gemini giảm ít hơn.
- Công cụ, luật an toàn và chỗ hỏi phép giữ nguyên. Đóng phần mềm giữa chừng thì công cụ của nó vẫn còn trong đoạn chat đó, gọi tới thì báo chưa mở.
- Dòng token ghi rõ hơn: hãng nào không tách phần đọc lại thì ghi "tính cả phần đọc lại".

Thêm tám app Craft (beta.39):

- Nút Craft có thêm CADCraft, DeckCraft, FilmCraft, LightCraft, PhotoCraft, SoundCraft, VectorCraft, WordCraft bên cạnh GridCraft, PdfCraft. Máy có app nào thì hiện app đó, tắt sẵn, bật từng app.
- Bot mở, tạo, sửa, xem hình rồi lưu ra file của từng app: dwg, dxf, pptx, docx, svg, ai, psd, ảnh, phim mp4, âm thanh. Chữ tiếng Việt có dấu ra đúng; CADCraft thì phải dùng kiểu chữ Arial, bot được dặn sẵn.
- Vẫn một thư mục chung: bot chỉ đọc, ghi trong thư mục đã chọn, lưu đè thì hỏi và chép bản cũ lại. Script, plugin, tải thêm, xoá hay đổi tên file, đổi cài đặt của app thì không cho.
- Bật cả tám app cũng chỉ thêm sáu công cụ cho bot, nên tin nhắn không nặng thêm theo số app.

Bỏ khung chat riêng trong SketchUp (beta.38):

- Chỉ còn một bong bóng chung. Nút trên thanh công cụ và menu VGD AI Chat mở, ẩn nó; mục "Khung chat riêng trong SketchUp" đã bỏ. Máy chưa cài bong bóng thì nút nhắc chạy CAI_DAT.BAT.
- Comment ghim trên model: nút Comment nằm trên đầu bong bóng khi SketchUp đang mở. Bấm chọn món trong SketchUp thì bong bóng lên trước để gõ. Comment đã ghim còn nguyên.
- Đoạn chat theo từng file: mở file nào thì bong bóng mời mở đoạn chat của file đó, danh sách cũng xếp các đoạn đó lên đầu. Đoạn chat cũ trong SketchUp, kể cả đoạn đã cất, nằm chung trong danh sách, không phải làm gì thêm.
- Mục Kết nối của SketchUp thành mục Claude bên ngoài trong bong bóng, câu hỏi cho phép cũng hiện ở đó. Đã nối Claude Code, app Claude từ trước thì khỏi nối lại.
- Phải mở lại SketchUp sau khi cài.

Sửa gấp Gemini (beta.37):

- Gemini chạy lại được: hết báo `invalid value for setting "agentMode"`. Bản beta.35, beta.36 gửi cho chương trình của Google một giá trị mà nó không nhận. Quyền vẫn như cũ: Gemini không tự duyệt, chỉ dùng công cụ của khung chat, cần phép thì hỏi.

Nhiều đoạn chat, chụp vùng (beta.36):

- Bong bóng chung chạy được nhiều đoạn chat cùng lúc, tối đa 4. Đang làm mà bấm Chat mới thì đoạn cũ làm tiếp phía sau; mỗi đoạn một ô trên đầu khung, có dấu đang làm, chờ cho phép, vừa xong. Bỏ một ô thì đoạn đó vẫn nằm trong danh sách cũ.
- Hai đoạn cần cùng một cửa sổ phần mềm thì đoạn sau chờ đoạn trước xong lượt, không sửa đè lên nhau.
- Nút Chụp vùng cạnh nút Ghi chú: kéo chọn một vùng bất kỳ trên màn hình, như trang LayOut, ảnh vào ô nhắn, bấm vào ảnh thì ghi chú lên được. Chỉ chụp khi người dùng bấm.
- LayOut: hãng không cho chương trình khác điều khiển cửa sổ LayOut đang mở. Bot xem ảnh chụp vùng, đọc và sửa file .layout đã lưu qua SketchUp, ra bản _V2 rồi đưa tên file để bấm mở.
- Khung chat riêng trong SketchUp: máy đã có bong bóng chung thì khung này áp mép phải, khỏi có hai bong bóng (đã tự chọn chỗ thì giữ nguyên). Đang làm dở mà bấm Chat mới thì không còn làm dừng việc đang làm.

Sửa theo lần chạy thử trên máy thật (beta.35):

- File, thư mục bot nhắc tới thì bấm được: bấm tên để mở, nút nhỏ bên cạnh để mở thư mục chứa nó. Chỉ thành nút khi có thật trên máy; file chạy được, file có macro thì chỉ chỉ chỗ nằm, không mở.
- Ảnh khung nhìn 3ds Max hết sáng lóa, cùng màu với khung nhìn đang thấy.
- Khung chat kéo to nhỏ được bằng mép hoặc góc, có nút thu nhỏ và phóng to. Để kiểu Tự do thì có nút của Windows và ô trên thanh tác vụ.
- Chọn thư mục bằng bảng của Windows Explorer, dán đường dẫn vào được.
- Khung chat riêng trong SketchUp: hết cảnh nút tròn hiện một mẩu khung chat, mép phải bị cắt.
- Bong bóng chung: mở lâu cả ngày, khoá máy, đổi màn hình hay phần vẽ trang của Windows tắt ngang thì tự về lại đúng chỗ, tự hiện lại.
- Gemini: hết cảnh gọi công cụ rồi im. Model nào làm xong mà không trả lời thì khung chat nhắc nó một lần, vẫn im thì báo rõ.
- Đoạn chat không còn bị mất khi SketchUp và bong bóng cùng ghi đúng một lúc.
- Nhờ bot mở SketchUp, 3ds Max, AutoCAD thì nó mở được.
- 3ds Max: phần nối chờ chương trình mở xong hẳn mới chạy.
- Có tệp mã mới, nên phải mở lại SketchUp sau khi cài.

Bảng tính và PDF bằng app Craft (beta.34):

- Bong bóng nối thêm GridCraft (bảng tính) và PdfCraft (PDF) của ArtCraft, dùng bản đã cài sẵn trên máy. Gói cài không kèm hai app này.
- Máy có app thì bên cạnh ba ô phần mềm mới hiện nút Craft. Tắt sẵn, bật từng app trong đó. Ba ô SketchUp, 3ds Max, AutoCAD giữ nguyên.
- Phải chọn một thư mục, bot chỉ mở và ghi file trong thư mục đó. Lưu đè file có sẵn thì hỏi trước, trừ khi tin nhắn đã nói rõ; bản cũ được chép vào `sao_luu/App Craft` của AI Chat trước khi đè.
- App chạy ngầm, không mở cửa sổ. Bot làm xong phải lưu ra file, muốn xem thì mở file đó.
- Bảng tính: đọc, ghi ô và công thức, định dạng, sắp xếp, lọc, bảng tổng hợp, biểu đồ, xem hình trang tính. PDF: đọc chữ, tìm, xem trang, ghép, tách, xoay, xoá trang, ghi chú, đóng dấu, xuất ra loại khác.
- Không cho: chạy macro và mã Python, mở link, in, ký, đặt hay gỡ mật khẩu PDF.
- GridCraft xuất PDF thì mất chữ có dấu, nên bot không xuất PDF từ bảng tính. PdfCraft chưa viết được chữ có dấu lên trang PDF.

Bộ cài nhẹ lại (beta.33):

- Bộ cài từ 9,4 MB còn 5,2 MB. Bỏ những phần của Ruby đi kèm mà khung chat không dùng tới. Tính năng giữ nguyên.
- Vẫn kèm Ruby vì bong bóng phải chạy được cả khi không mở SketchUp. Ruby này chỉ nằm trong thư mục của bong bóng, không cài vào Windows, không đụng Ruby của SketchUp.

Mỗi người tự dạy bot theo cách làm của mình (beta.32):

- Quy tắc, kinh nghiệm, kỹ năng đều thêm được bằng file `.md`: bấm Thêm từ file .md hoặc kéo file thả vào mục, chọn nhiều file một lần được. Khung chat hiện từng mục để xem, bỏ tick mục không lấy, bấm Thêm mới lưu.
- Mục Kinh nghiệm mới: ghi dần điều rút ra khi làm, theo từng việc. Bot cũng đề xuất sau khi được chỉ chỗ sai; đề xuất nằm trên ô nhắn, bấm Lưu mới ghi, không chặn việc đang làm. Sửa, xoá, tắt phần đề xuất được. Claude, Gemini, ChatGPT dùng chung.
- Kỹ năng: một file `.md` là một kỹ năng, xem lại chữ bên trong và xoá được. Gói `.skill` vẫn thêm như trước.
- Bỏ bộ quy chuẩn dựng hình dùng chung và phần tự tải từ GitHub. Bản cài chỉ còn hướng dẫn dùng công cụ, không có cỡ ván, cách đặt tên của riêng ai. Bản đã tải trên máy không dùng nữa.
- Quy tắc, kinh nghiệm, kỹ năng không đổi được cấp độ quyền, không được tính là lời cho phép xoá hay lưu đè. File `.md` không tự chạy lệnh hay tự xin quyền được.
- Quy tắc, kỹ năng đã lưu giữ nguyên khi cài đè. Có tệp mã mới, nên phải mở lại SketchUp sau khi cài.

Ghi chú đánh số ngay trên hình (beta.31):

- Nút Ghi chú ở ô nhắn của bong bóng: chụp khung nhìn đang mở của SketchUp, 3ds Max hay AutoCAD, bấm vào chỗ cần sửa là có số 1, 2, 3, gõ cần sửa chi bên cạnh. Cùng một cách làm ở cả ba phần mềm.
- Chấm trúng món nào thì hiện tên món đó: cụm và món trong SketchUp, nhóm và món trong 3ds Max, đối tượng, lớp và toạ độ trong AutoCAD. Bot nhận đúng món, không phải đoán theo hình. Chấm xong mà xoay góc nhìn khác vẫn ra đúng món.
- Ghi được lên cả ảnh dán, trang PDF, và ảnh đã gửi trước đó: mở ảnh ra rồi bấm Ghi chú. Nhiều ảnh trong một tin thì số đếm liền nhau.
- Kéo số để dời, bấm X để bỏ, các số sau tự dồn lại. Chưa gửi mà đóng khung thì ghi chú vẫn còn trong tin đang soạn.
- Gửi một lần cho mọi ghi chú. Bot làm lần lượt, xong số nào đánh dấu số đó kèm một câu đã làm chi; số chưa rõ thì hỏi lại. Bấm vào từng dòng để xem lại đúng chỗ trên hình, tự đánh dấu cũng được.
- Chữ trong ghi chú không được tính là cho phép xoá hay lưu đè, bot vẫn hỏi như thường. Comment ghim trên model SketchUp giữ như cũ, comment của người khác vẫn phải hỏi trước.
- AutoCAD đang chạy dở một lệnh thì chưa chụp được. Cửa sổ có nhiều khung nhìn chia đôi thì có lúc chỉ ghi được lên hình, không ra tên đối tượng.
- Màn hình thấp: lời báo dài gọn còn hai dòng, không đẩy hàng quyền và model ra ngoài khung.

Xem lại ảnh và tệp, mở chat từ màn hình Windows, ba ô mở phần mềm (beta.30):

- Dấu x trên bong bóng hết bị mẻ góc. Chỗ cắt của cửa sổ được soi lại ở 5 tỉ lệ màn hình, cả bốn góc, mọi trạng thái của nút tròn.
- Bấm ảnh, tệp trong khung chat để xem, chưa gửi hay gửi rồi đều được: ảnh phóng to, kéo được; PDF lật trang; Word, Excel, PowerPoint, DXF hiện phần chữ. Khung tự rộng ra trong lúc xem. Loại khác thì mở bằng phần mềm mặc định của máy; tệp chạy được, tệp có macro thì không mở.
- Ảnh sắp gửi có dấu X riêng để bỏ; trước đây bấm vào ảnh là mất ảnh.
- Tin đã gửi hiện hình nhỏ và tên tệp. Ảnh, tệp đã gửi được chép lại trong máy, tối đa khoảng 500 MB, tự dọn khi đoạn chat bị xoá. Tin gửi từ các bản trước chỉ có dòng chữ, không xem lại được.
- Biểu tượng VGD AI Chat ngoài màn hình Windows: mở khung chat mà không cần mở phần mềm nào, và khung ở lại tới khi tắt.
- Ba ô SketchUp, 3ds Max, AutoCAD trên đầu khung lấy biểu tượng của phần mềm trên máy. Bấm để mở, đang mở thì đưa cửa sổ ra trước; chuột phải để chọn bản khác. Đèn đỏ là chưa mở, xanh là đang mở, vàng là còn thay đổi chưa lưu, rê chuột thì hiện chữ. AutoCAD LT không cho hỏi đã lưu chưa, nên chỉ có xanh và đỏ.
- Có tệp mã mới, nên phải mở lại SketchUp sau khi cài.

Bong bóng mịn và sinh động hơn, tắt hẳn được (beta.29):

- Bong bóng chung hết răng cưa: nút tròn và khung chat có mép mịn, có bóng đổ, ở mọi tỉ lệ hiển thị.
- Bấm nút tròn thì khung bung ra từ chính nút đó, bấm nữa thì thu về. Nút lớn nhẹ khi rê chuột, lún khi nhấn, nổi lên khi kéo; kéo chạy theo từng khung hình của màn hình. Windows đang tắt hiệu ứng thì không có chuyển động.
- Tắt hẳn bong bóng tại chỗ: dấu x nhỏ khi rê chuột vào nút tròn, hoặc nút ba gạch, Tắt bong bóng. Có hỏi lại, nói rõ mở lại ở đâu; bot đang làm dở, đang chờ cho phép hay tin đang soạn thì nói rõ sẽ mất gì.
- Khung chat:
  - Đầu khung có nền riêng, tách khỏi phần chat. Ô phần mềm: đang làm thì viền nâu, vừa dùng thì nền nâu nhạt, chưa mở thì chỉ có viền mờ.
  - Cấp quyền, model, hạn mức gom về một dòng; ô nhắn thấp lại khi chưa gõ, nên phần chat rộng thêm khoảng hai dòng.
  - Ô hỏi phép: lệnh dài tự xuống dòng, không bị cắt ở mép.
  - Gợi ý lúc mới mở xếp thành cột; bốn nút Chỗ đặt khung xếp hai hàng, chữ không bị ngắt.
  - Tin vừa gửi và câu hỏi mới trồi nhẹ lên.
- Gói cài bỏ phần cài tay, chỉ còn một tệp `CAI_DAT.BAT`. Quay lại bản cũ thì chạy `CAI_DAT.BAT` của gói cũ.
- Khung chat riêng trong SketchUp có giao diện mới, nhưng kiểu bong bóng ở đó vẫn còn răng cưa: hộp thoại của SketchUp không làm nền trong suốt được.

Cài một lần cho cả ba phần mềm (beta.28):

- Gói cài chỉ còn một tệp `CAI_DAT.BAT`: bấm đúp là cài cho SketchUp (mọi bản từ 2022 trên máy), 3ds Max, AutoCAD, khỏi vào Extension Manager.
- Phần mềm nào đang mở thì bộ cài nhắc đóng rồi mới cài, không tự tắt. Cài xong ghi rõ đã cài cho phần mềm nào, bản nào.
- Cài đè bản cũ được; đoạn chat, quy tắc, kỹ năng, comment giữ nguyên.

Một bong bóng cho cả ba phần mềm (beta.27):

- Chỉ còn một bong bóng, nổi trên mọi cửa sổ Windows, thay cho ba cái riêng. Đang mở phần mềm nào cũng nhắn được, bot tự làm ở SketchUp, 3ds Max, AutoCAD, khỏi chuyển cửa sổ và khỏi bật công tắc.
- Câu hỏi cho phép của cả ba hiện ngay trong bong bóng, ghi rõ phần mềm và file. Trên đầu khung có ba ô: phần mềm nào đang mở file nào, đang làm ở đâu.
- Mở nhiều file cùng phần mềm mà nhắn chưa rõ thì bot hỏi lại, không tự chọn.
- Hoàn tác cả lượt lùi phần bot làm ở cả ba phần mềm.
- Nút VGD AI Chat trong SketchUp mở bong bóng này. Khung chat cũ vẫn còn ở menu, mục Khung chat riêng trong SketchUp: cần tới nó khi đặt comment lên model, muốn đoạn chat riêng cho từng file, hay nối Claude bên ngoài. Chưa cài bong bóng thì nút vẫn mở khung cũ.
- Không đổi: năm cấp độ quyền, luật xoá, ghi đè, lưu, đường nối cho Claude bên ngoài.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp, 3ds Max, AutoCAD.

Bong bóng nổi (beta.26):

- Khung chat có kiểu mới: một nút tròn nổi trên vùng vẽ. Bấm thì khung chat bung ra cạnh nó, bấm nữa thì thu lại. Nắm nút tròn kéo đi đâu trong vùng vẽ cũng được, lần sau mở vẫn ở chỗ đó.
- Đang thu lại mà bot cần phép thì nút tròn nhấp nháy và có lời nhắn bên cạnh. Bot đang làm thì có vòng quay, làm xong thì có chấm xanh.
- Ai chưa từng chọn chỗ đặt khung thì mở lên là kiểu này. Kiểu áp mép và khung tự do vẫn còn, ở nút ba gạch, mục Chỗ đặt khung.
- Giống nhau trong SketchUp, 3ds Max, AutoCAD.

Một đoạn chat cho SketchUp, 3ds Max, AutoCAD (beta.25):
- Khung chat này mở được ngay trong 3ds Max (2022 trở lên) và AutoCAD (2022 trở lên, LT từ 2024), cài bằng gói đi kèm. Đủ như trong SketchUp: chọn model, năm cấp độ quyền, luật xoá và lưu, quy tắc, kỹ năng, gửi tệp, hoàn tác cả lượt.
- Cả ba dùng chung một đoạn: đang nhắn ở SketchUp, qua 3ds Max hay AutoCAD nhắn tiếp, bot nhớ hết. Đoạn của phần mềm khác thì SketchUp hiện nút Nối tiếp ở đây; muốn về đoạn riêng của file thì bấm Về đoạn của file này.
- Mỗi lúc chỉ một bên chạy. Bên kia đang chạy thì khung báo tên và có nút Dừng.
- Dưới tin nhắn có ghi nhắn ở phần mềm nào.
- Đoạn chat cũ của từng file `.skp`, quy tắc, kỹ năng, comment giữ nguyên. Cài lại beta.24 thì vẫn còn đủ; riêng đoạn mở từ 3ds Max, AutoCAD thì bản đó không hiện.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Đổi tên thành VGD AI Chat (beta.24):
- Trước tên VGD Claude Chat. Tên Claude giờ chỉ còn ở chỗ chọn model và chỗ nối với Claude Code, app Claude.
- Phải gỡ VGD Claude Chat trong Extension Manager rồi mở lại SketchUp. Chưa gỡ thì bấm nút mới sẽ được nhắc, khung chat mới chưa chạy.
- Đoạn chat, quy tắc, kỹ năng, bản sao lưu, comment trong file, đường nối với Claude Code và app Claude dùng tiếp được, không phải làm lại.
- Thanh công cụ tên mới VGD AIC nên hiện ở chỗ mặc định, kéo lại chỗ cũ một lần.

Khung chat dùng luôn 3ds Max và AutoCAD (beta.23):
- Mục Kết nối trong ngăn bên trái có hai công tắc Dùng 3ds Max, Dùng AutoCAD, tắt sẵn. Bật thì bot trong khung chat xem, vẽ, sửa được trong phần mềm đó, cùng một đoạn chat với SketchUp.
- Dùng được với cả Claude, Gemini, ChatGPT. Cần cài VGD 3dsMax MCP, VGD AutoCAD MCP trước (3ds Max 2022, AutoCAD 2022, AutoCAD LT 2024 trở lên) và tích "Cho Claude kết nối" bên đó.
- Ô hỏi phép hiện ở phần mềm đó. Xoá, lưu, ghi file bên đó thì lần nào cũng hỏi, ở mọi cấp, kể cả Bypass. Cấp Plan chỉ xem. Cấp Manual thì khung chat hỏi thêm khi bên đó đang để tự sửa.
- Bấm Dừng thì việc đang chờ bên đó cũng dừng. Nút Hoàn tác cả lượt chỉ lùi phần trong SketchUp.
- Bot không đọc được khoá và không tự đổi được mức quyền của hai phần nối.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Chụp theo scene, chọn cửa sổ, bot tự hoàn tác (beta.22):
- Bot chụp được theo tên scene, theo món (tự zoom vừa món) hoặc theo góc chuẩn (trước, sau, trái, phải, trên, dưới, phối cảnh), ảnh rộng tới 1600 dù khung vẽ nhỏ hơn. Chụp xong góc nhìn, scene, tag ẩn hiện trở lại như cũ.
- Bot làm sai thì tự lùi đúng lần sửa gần nhất của nó. Có thao tác của người dùng hoặc plugin khác xen vào thì từ chối, không đụng tới phần đó.
- Claude bên ngoài: mở nhiều cửa sổ SketchUp thì chọn được cửa sổ theo tên file. Chưa chọn thì chưa làm; cửa sổ đã chọn đóng hoặc mở file khác thì phải chọn lại. Kết quả nào cũng ghi tên file đang nối, câu hỏi cho phép hiện ở đúng cửa sổ có file đó.
- Chụp và tự hoàn tác dùng cho Claude, Gemini, ChatGPT và Claude bên ngoài.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp, ở mọi cửa sổ.

Sửa món, file LayOut, lưu không hỏi (beta.21):
- Bot khoan lỗ, dãy lỗ, vát, bo cạnh, cộng trừ khối, dời, xoay, đổi tên, tag, vật liệu bằng công cụ có sẵn. Mỗi lần là một bước Undo. Món hết kín thì huỷ, component có nhiều bản thì hỏi đổi hết hay tách riêng.
- Bot đọc và sửa file LayOut mà không cần mở LayOut hay SketchUp thứ hai: kiểu kích thước (kể cả đoạn đường gióng nhô ra), nhãn, scene, tỉ lệ khung hình, cập nhật hình theo model đang mở, xuất PDF chọn trang. Luôn ghi ra bản mới `_V2`, `_V3`, file gốc giữ nguyên.
- Ô "Được lưu file đang mở" trong bảng cấp độ quyền, mặc định tắt. Bật thì bot và Claude bên ngoài lưu file đang mở vào đúng chỗ cũ mà không hỏi. Xoá, đổi tên, lưu tên khác, lưu đè file khác vẫn hỏi; tin có chữ nói vẫn hỏi. Bot không tự bật được.
- Dùng cho Claude, Gemini, ChatGPT và Claude bên ngoài.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Lệnh của plugin khác cũng theo luật cứng (beta.20):
- Bot gọi lệnh Megasu có lưu, trả về bản cũ, nhập, xuất, chia sẻ, đổi cài đặt, hoặc lệnh khung chat chưa biết: hỏi trước ở mọi cấp. Lệnh vẽ, chọn, đổi góc nhìn chạy như cũ, không hỏi thêm.
- Bot nhờ plugin khác xoá, ghi đè, lưu file, đóng model chưa lưu, chạy chương trình thì theo đúng luật như khi bot tự làm. Plugin ghi cài đặt và file tạm của chính nó thì không vướng.
- Cấp Plan không chạy lệnh nào của plugin khác. Áp dụng cho Claude, Gemini, ChatGPT và Claude bên ngoài.
- Sửa: bot lưu model đang mở, bấm cho phép xong mà vẫn bị chặn rồi hỏi lại lần nữa.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Cấp Manual hỏi đủ (beta.19):
- Manual hỏi cả khi bot tạo file mới trong thư mục dự án, sửa hay xoá file bot vừa tạo. Trước đây vài trường hợp bot làm luôn. Áp dụng cho Claude, Gemini, ChatGPT và Claude bên ngoài.
- Nhắn "lưu" hay "xoá file kia" thì chỉ đúng việc đó khỏi hỏi; bot kèm thêm việc khác thì hỏi.
- "Cho phép hết lượt này" cho việc ghi file chỉ tính trong thư mục dự án.
- Bốn cấp còn lại không đổi.
- Từ beta.18 lên thì cài đè rồi bấm Tải lại code. Từ bản cũ hơn thì đóng và mở lại SketchUp.

Khung chat nằm như tray (beta.18):
- Khung chat áp sát mép phải vùng vẽ, cao bằng vùng vẽ, đi theo khi dời hay kéo cỡ SketchUp. Không che tray và toolbar gắn ở cạnh.
- Nút thu gọn ở góc phải trên: còn một dải mỏng, chat vẫn chạy. Dải có đồng hồ khi bot đang làm, sáng lên khi chờ cho phép. Bấm vào là mở ra, chữ đang gõ còn nguyên.
- Ngăn bên trái có mục Chỗ đặt khung: Mép trái, Mép phải, Tự do (như trước). Kéo khung ra giữa cũng thành tự do. Có nhớ bên và bề rộng.
- SketchUp không cho plugin nằm trong tray thật, nên khung đè lên phần vùng vẽ ở mép đó. Cần nhìn hết thì thu gọn.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Claude bên ngoài kết nối vào SketchUp (beta.17):
- Mục Kết nối trong ngăn bên trái: Claude Code và app Claude trên cùng máy xem, dựng, sửa được model đang mở, khỏi qua khung chat. Tắt sẵn, không mở ra mạng.
- Nối bằng nút bấm: Nối với Claude Code, hoặc tạo gói cài cho app Claude. Có nút đổi khoá, gỡ, và danh sách việc vừa làm.
- Ba mức: Chỉ xem, Hỏi trước mỗi lần sửa (mặc định), Tự sửa model. Xoá, lưu đè, ghi file, comment người khác viết thì luôn hỏi trong SketchUp; nhắn cho phép ở bên ngoài không tính.
- Đổi tab, đổi file thì phải xem lại model rồi mới được sửa. Khung chat đang làm thì bên ngoài chờ.
- Claude bên ngoài cũng nhận quy chuẩn và quy tắc của mình. Có nút hoàn tác riêng.
- Khung chat dùng như cũ. Bot trong khung chat không đọc được tệp cài đặt, vì trong đó có khoá kết nối.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Quy chuẩn từ repo chung (beta.15, beta.16; đã bỏ ở beta.32):
- Mục Quy chuẩn trong ngăn bên trái: bot theo bộ quy chuẩn trong repo công khai VGD_Claude_Chat_Skills, mọi máy dùng chung, không cần khoá hay tài khoản. Sửa ở repo, mở lại SketchUp là bot theo bản mới, có báo vừa đổi cái chi. Muốn lấy ngay thì bấm Kiểm tra bản mới.
- Cả ba hãng theo cùng một bộ; đổi giữa đoạn chat thì tin sau theo ngay.
- Mất mạng thì dùng bản đã tải; bản mới bị lỗi thì giữ bản cũ và nói lý do; chưa tải lần nào thì dùng bản kèm plugin như trước.
- Quy tắc tự viết vẫn ưu tiên hơn, cấp độ quyền và luật xoá, lưu đè không đổi.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Bóc khối lượng, soát model, tạo scene (beta.14):
- Bóc khối lượng: nhờ "bóc khối lượng" là ra bảng theo phòng, theo tag, có tổng. Tường tính một mặt, trừ ô cửa đã khoét và cả cửa đặt vào mà chưa khoét. Số nào ước tính thì ghi rõ, chưa cộng hao hụt.
- Không cần đổi tag: hiểu tên tiếng Việt, tiếng Anh, bộ tag VGD BIM, mã FL, WL, CL. Tag lạ thì hỏi, dặn một lần là nhớ được. Không gắn tag thì đoán theo tên và có nói.
- Soát model: mặt rời, khối hở, mặt lộn, trùng khít, kéo giãn, chưa gắn tag; đồ đụng nhau hay đụng tường, lấn bao nhiêu mm; cốt sàn, thông thuỷ dưới 2400, món hở hoặc lún sàn. Chỉ báo, muốn sửa thì nhờ tiếp.
- Tạo scene: mặt bằng cắt ở 1200, trần nhìn từ dưới lên, mặt đứng A, B, C, D theo đúng góc xoay của phòng, phối cảnh tầm mắt 1600. Trùng tên thì thêm số, không đè. Xong trả lại góc nhìn, tag, mặt cắt như trước.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Thêm tệp thay cho thêm ảnh (beta.13):
- Nút + nhận ảnh, PDF, Word, Excel, PowerPoint, CSV, tệp chữ, DXF; kéo thả và dán cũng được. Claude, Gemini, ChatGPT đọc như nhau.
- PDF: bot đọc chữ, xem trang thành hình và phóng to từng vùng bản vẽ. Excel: đủ các sheet, kết quả công thức, ngày, hình.
- SKP, DWG, LayOut và mô hình khác: bot nhập vào model khi được nhờ.
- Dưới tên tệp có số trang, số ký tự; tệp dài thì nhắc trước khi gửi, tệp không đọc được thì nói lý do.
- Chữ trong tệp chỉ là dữ liệu, không thành quy tắc và không tính là lời cho phép xoá hay lưu đè.
- Gói cài nặng thêm khoảng nửa MB vì kèm phần đọc PDF (pdf.js, giấy phép Apache-2.0).
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Quy tắc chung cho mọi model (beta.12):
- Mục Quy tắc trong ngăn bên trái: viết, sửa, xoá lời dặn. Claude, Gemini, ChatGPT nhận đúng cùng một bộ, ở mọi file; đổi model hay sửa quy tắc giữa chừng thì tin nhắn sau theo ngay.
- Dặn "từ nay nhớ là..." trong chat thì bot đề nghị câu sẽ lưu, bấm Lưu mới tính. Quy tắc không đổi được cấp độ quyền và luật cứng về xoá, lưu đè.
- Gemini và ChatGPT đọc được kỹ năng đang bật, trước đây chỉ Claude.
- Tắt bộ nhớ riêng của Claude Code trong khung chat để ba hãng làm việc giống nhau. Ghi chú cũ vẫn còn trên máy.
- Bot không ghi được vào thư mục cài đặt, quy tắc, đoạn chat của khung chat.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Giao diện mới và tên model (beta.11):
- Khung chat sắp xếp theo app Claude trên máy tính, giữ màu và chữ VGD: ngăn bên trái có đoạn chat cũ và kỹ năng, ô nhắn bo tròn cao dần theo chữ, bảng chọn model và cấp độ quyền có lời giải thích.
- Model hiện đúng phiên bản, ví dụ Opus 5.6 thay cho Opus hay Mặc định. Danh sách hỏi từ công cụ của từng hãng, không tốn token.
- Dưới mỗi câu trả lời ghi model, thời gian, token của lượt đó. Claude báo đúng model đã trả lời; ChatGPT và Gemini không báo lại thì ghi là model đã chọn.
- Các bước bot làm được giữ lại, thu gọn thành một dòng, bấm để xem. Có nút chép câu trả lời, nút thêm ảnh từ máy.
- Đoạn chat cũ mở được bất cứ lúc nào; đoạn đang hiện được cất lại. Xoá đoạn cũ phải bấm hai lần.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Nhiều tab trong SketchUp 2027 (beta.10):
- Mỗi tab một đoạn chat riêng, kể cả tab chưa lưu. Đổi tab thì khung chat đổi theo, chữ gõ dở ở lại đúng tab.
- Bot chỉ vẽ vào tab đã gửi tin. Qua tab khác thì bot chờ và báo đang chờ tab nào; đóng tab đó thì bot dừng.
- Comment, sao lưu, hoàn tác cả lượt, luật cứng khi lưu và xoá đều theo đúng file của tab.
- SketchUp 2022 tới 2026 chạy như trước.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Giọng nói (beta.9):
- Nút micro ở ô nhắn và ô comment, mở nhập giọng nói của Windows 11 (Win + H). Nghe được tiếng Việt, miễn phí, không cài thêm. Âm thanh gửi tới Microsoft, lần đầu có hỏi.
- Chữ hiện trong ô để xem lại, không tự gửi. Tin có chữ nói thì việc xoá, đổi tên, lưu đè luôn hỏi lại.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Dựng, đo, kiểm chồng nhau (beta.8):
- Bot dựng cả món nhiều tấm trong một lần, một bước Ctrl+Z, xong tự đo lại và tìm tấm chồng nhau. Dùng được với cả Claude, Gemini, ChatGPT, theo đúng cấp độ quyền đang chọn.
- Đo được món nằm trong nhóm lồng nhau, bị xoay hoặc kéo giãn. Đo khoảng hở giữa hai món.
- Tìm khối chồng nhau trong cả model hoặc phần đang chọn.
- Hướng dẫn dựng hình và hướng dẫn vật liệu, hatch, scene: bot chỉ mở khi làm đúng việc đó.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Thời gian, token, hạn mức (beta.7):
- Đồng hồ phút, giây lúc bot làm. Xong thì ghi tổng thời gian của lượt, tách riêng lúc chờ bấm cho phép.
- Token của lượt giờ có cả ChatGPT. Hãng không báo thì ghi rõ, không ước lượng.
- Hạn mức 5 giờ và hạn mức tuần: đã dùng bao nhiêu phần trăm, giờ mở lại theo giờ máy, nút mở trang hạn mức của hãng.

Làm việc yên tâm hơn (beta.7):
- Nút Hoàn tác cả lượt: lùi hết phần bot vừa sửa. Có phần tự sửa xen giữa thì hỏi trước.
- Tự chép một bản `.skp` trước khi bot sửa, có nút mở thư mục bản sao. Không ghi đè, không tự xoá bản nào.
- Bot biết anh/chị đang mở nhóm nào, vừa tự sửa hay hoàn tác gì.
- Bảng hiện thành bảng. Link bấm được, mở bằng trình duyệt, có hiện tên trang thật.
- Bot có hướng dẫn riêng về LayOut, chỉ đọc khi làm LayOut: lưu ra tên mới, nhắc đóng file, xuất PDF đủ nét.
- Lệnh không tự mở thao tác thì được bọc giúp: một lần Ctrl+Z là hết, lỗi giữa chừng thì tự huỷ.

Sửa lỗi (beta.7):
- Chặt thêm luật cứng về file: các cách đọc, ghi, mở file ít gặp cũng đi qua cùng một cổng. Lệnh của bot không đụng được vào cài đặt, đoạn chat, bản sao lưu của khung chat.
- Một công cụ bị lỗi thì bot nhận câu báo lỗi, lượt chat không bị đứt.
- Nội dung comment chưa được cho phép không lọt ra qua kết quả lệnh khác.
- Đang nhìn ở góc 2 điểm tụ thì chụp theo comment không làm mất góc đó.
- Mở lại đúng file đang mở thì danh sách comment được đọc lại.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Comment ghim trên model (beta.6):
- Nút Comment ở đầu khung chat: bấm vào món, gõ chữ, có số hiện trên model. Nhắn "sửa theo comment" hoặc "làm comment 3" là bot sửa đúng món đó, rồi trả lời dưới comment.
- Comment lưu trong file `.skp`, nhớ món, vị trí và góc nhìn, kể cả món nằm trong nhóm lồng nhau. Người dùng tự đánh dấu xong.
- Comment do người khác viết, hoặc không rõ ai viết: hỏi trước ở mọi cấp độ quyền, chưa cho thì bot không thấy nội dung.
- Món bị xoá hoặc vẽ lại thì bot hỏi lại, không đoán.
- SketchUp 2022 chỉ hiện số khi đang bật Đặt comment.
- Hàng nút đầu khung chat xuống dòng riêng cho đủ chỗ.
- Bản này có file mới: cài xong phải đóng và mở lại SketchUp.

Cấp độ quyền và luật cứng (beta.5):
- Ô chọn năm cấp độ như app Claude: Manual, Accept edits (mặc định), Plan, Auto, Bypass permissions. Dùng chung cho Claude, Gemini và ChatGPT, nhớ theo thư mục dự án.
- Cấp nào cũng giữ: bot tự ý xoá, đổi tên, ghi đè file hoặc lưu model thì hỏi, có tên file đầy đủ. Tin nhắn nói rõ tên file thì làm đúng file đó, không hỏi lại.
- Chặn ngay lúc lệnh chạy, theo đường dẫn thật, nên viết vòng vèo cũng không né được.
- Plan: bot chỉ xem và viết kế hoạch, bấm nút mới làm.
- Gemini và ChatGPT chỉ còn đường qua công cụ SketchUp. ChatGPT không tự chạy lệnh đọc file trên máy nữa.
- Claude trong khung chat không dùng cài đặt, CLAUDE.md, hook, skill riêng của Claude Code trên máy.

Sửa thêm (beta.5):
- Lệnh chạy quá 2 phút tự ngắt, không làm SketchUp đứng mãi.
- Hàm và hằng số bot đặt ra không lẫn vào SketchUp và plugin khác.
- Hai cửa sổ mở cùng một file không ghi đè đoạn chat của nhau. Mất điện lúc đang ghi không làm hỏng đoạn chat.
- Đang kéo lên đọc phần trên thì không bị giật xuống. Đóng khung rồi mở lại vẫn còn tin và ảnh đang soạn.
- Đóng khung lúc bot đang chờ trả lời, hoặc lúc bot làm xong, thì nhắc ở thanh trạng thái.
- Đang cài hoặc đăng nhập thì không đổi được hãng, khỏi bị cắt ngang.
- Dọn thư mục tạm sót lại khi SketchUp bị tắt ngang. Ảnh JPG, WebP, GIF dán vào được gửi đúng loại.
- Từ bản cũ hơn lên thì phải đóng và mở lại SketchUp, Tải lại code không đủ.

An toàn file và model:
- Claude hỏi trước khi xoá, đổi tên, chép file, kể cả trong thư mục dự án. Trước đây việc này không hỏi.
- Claude hỏi trước khi đọc file ngoài thư mục dự án.
- Câu hỏi nói bằng lời việc bot muốn làm và tên file. Với việc vẽ và ghi file mới có thêm nút "Cho phép hết lượt này".
- Tên tag, chú thích hay việc chỉ đọc file không còn bị hỏi nhầm.
- Lệnh lỗi giữa chừng thì phần vẽ dở được huỷ.

Không mất chat:
- Lưu file lần đầu, lưu sang tên hoặc thư mục khác: đoạn chat đi theo và bot vẫn nhớ.
- Chat mới cất đoạn cũ thay vì xoá (giữ 10 đoạn gần nhất mỗi file). Khi đoạn đang mở còn trống thì thấy danh sách để mở lại hoặc xoá hẳn.
- Cuộc trò chuyện để lâu bị hãng dọn mất: tự mở cuộc mới, gửi kèm vài tin gần nhất, không phải gửi lại.
- Tạo file mới thì mở đoạn chat trống.

Báo đúng, hiện đúng:
- Rớt mạng thì báo đang thử lại lần mấy. Hết hạn mức, chưa đăng nhập, model không dùng được, máy chủ quá tải: báo bằng tiếng Việt kèm việc cần làm.
- Tìm theo tên hoặc tag thấy cả món nằm trong nhóm.
- Bấm Dừng vẫn giữ phần đã viết; lệnh còn sót của lượt đã dừng không chạy nữa.
- Danh sách đánh số giữ đúng số.

Đỡ tốn token:
- Xem model gọn: mỗi đối tượng một dòng, mỗi lần 40 đối tượng, phần đang chọn đứng đầu. Bot xem tiếp được tới hết và lọc được theo tên hoặc tag (trước đây chỉ thấy 100 đối tượng đầu).
- Ảnh khung nhìn mặc định rộng 800 px thay cho 1400; bot tự xin ảnh nét tới 1400 khi cần đọc chữ hoặc soi chi tiết.
- Kết quả lệnh dài thì xem từng phần 8.000 ký tự, không mất phần sau và không phải chạy lại lệnh.
- Claude: nạp sẵn công cụ SketchUp và bỏ năm công cụ khung chat không dùng (gồm việc tự chia cho nhiều bot phụ), vì mô tả của chúng phải gửi kèm mỗi lượt.
- Dưới ô nhập có dòng token của lượt vừa rồi, do chính hãng báo. ChatGPT chưa hiện.
- Chat dài từ 80.000 token thì nhắc mở chat mới. Chỉ nhắc, không tự làm gì.
- Nên bấm Chat mới sau khi cài bản này: đoạn chat cũ vẫn giữ hướng dẫn cũ.

Chỉnh theo repo:
- Thanh công cụ VGD AIC hiện ngay lần đầu cài; rê chuột lên nút có thêm dòng giải thích ở thanh trạng thái.
- Icon mới theo bộ icon VGD: bong bóng chat có mắt và ăng ten, thay icon xanh cũ.
- Tải lại code: đang cài công cụ hoặc đang chờ đăng nhập thì không tải lại và báo rõ việc đang làm (trước đây việc đó bị cắt ngang).
- File cài đổi tên theo mẫu chung: `VGD_AI_Chat_v<phiên bản>.rbz`.
- Chưa thử trong SketchUp thật.
