# VGD AI Chat: cài và dùng

Chat với Claude, Gemini hoặc ChatGPT trong một bong bóng nổi, bot làm trong SketchUp, 3ds Max, AutoCAD đang mở. Dùng cho Windows, SketchUp 2022 trở lên (mới thử trên SketchUp 2027). Phần riêng của bong bóng xem thêm `HUONG_DAN` trong gói cài.

## Cài một lần trên mỗi máy

1. **Cài.** Giải nén gói zip, đóng SketchUp, 3ds Max, AutoCAD, bấm đúp `CAI_DAT.BAT`. Một lần cài cho cả ba.
2. **Mở khung chat.** Bấm icon VGD AI Chat ngoài màn hình Windows, trên thanh công cụ của SketchUp, hoặc Extensions > VGD > VGD AI Chat. Bấm lần nữa để ẩn.
3. **Bấm nút Cài đặt.** Plugin tải và cài Claude Code từ trang chính thức claude.ai. Chờ vài phút, cứ để SketchUp mở.
4. **Bấm nút Đăng nhập.** Trình duyệt mở trang của Claude. Đăng nhập **tài khoản Claude của chính mình**, bấm đồng ý (Authorize), rồi quay lại SketchUp. Không dùng chung tài khoản.

Khi ô hướng dẫn biến mất là chat được. Claude Code nhớ đăng nhập trên máy, lần sau mở SketchUp không phải đăng nhập lại. Không cần mở terminal, không cần cài MCP Server hay Python.

## Đang dùng VGD Claude Chat (tên cũ)

1. Cài VGD AI Chat như bước 1 ở trên.
2. Trong Extension Manager, bấm Uninstall ở **VGD Claude Chat**.
3. Đóng rồi mở lại SketchUp. Đoạn chat, quy tắc, kỹ năng, comment cũ vẫn còn, không phải đăng nhập lại.

## Dùng Gemini hoặc ChatGPT (thử nghiệm)

Phần này mới thử bằng công cụ giả lập, chưa thử với tài khoản thật.

1. Bấm tên model ở góc dưới bên phải, bấm tên hãng Gemini hoặc ChatGPT rồi chọn model. Lần đầu khung chat hiện nút Cài đặt và Đăng nhập, làm giống như với Claude.
2. Gemini dùng tài khoản Google, có gói miễn phí với hạn mức theo tuần. ChatGPT dùng tài khoản ChatGPT; tài liệu của hãng chưa thống nhất việc gói miễn phí có dùng được công cụ này không, gói Plus thì có.
3. Hai model này chỉ làm việc qua SketchUp: không chạy lệnh máy, nên kỹ năng nào có script kèm theo thì chỉ đọc được phần hướng dẫn. Quy tắc chung, cấp độ quyền và luật cứng áp dụng y như với Claude.
4. Mỗi hãng giữ cuộc trò chuyện riêng. Đổi hãng thì model mới không thấy phần chat trước, nên nhắc lại ý chính.

## Nếu bị kẹt

- **Cài không được:** kiểm tra mạng rồi bấm Cài đặt lại. Máy công ty có phần mềm chặn thì nhờ người quản lý máy cho phép.
- **Trang đăng nhập không mở:** bấm Huỷ rồi Đăng nhập lại.
- **Đang dùng mà báo chưa đăng nhập:** phiên đã hết hạn, bấm Đăng nhập lại.

## Dùng

1. Gõ yêu cầu rồi Enter. Dán ảnh chụp bằng Ctrl+V. Muốn gửi tệp thì bấm nút **+** rồi **Thêm tệp từ máy**, hoặc kéo tệp thả vào khung chat (xem phần Gửi tệp cho bot).
2. Bấm dòng thư mục dưới tên file ở đầu khung để chọn thư mục dự án, nơi bot được đọc và sửa file theo cấp độ quyền đang chọn. Nếu không chọn, plugin dùng thư mục của file `.skp`, file chưa lưu thì dùng Documents.
3. Bấm tên model ở góc dưới bên phải để đổi, áp dụng từ tin nhắn sau. Mỗi model ghi rõ phiên bản và mã thật; bấm **Cập nhật danh sách model** khi hãng vừa ra bản mới. Haiku nhanh và nhẹ hạn mức, Sonnet cân bằng, Opus cho việc khó. Model nào dùng được tuỳ gói Claude của từng người.
4. Lúc bot làm, nút gửi đổi thành nút vuông để dừng. Nút bút ở góc phải trên mở **chat mới**, đoạn đang có được cất lại.
5. Mở file nào thì bong bóng mời mở đoạn chat từng làm với file đó. Nhắn lúc model chưa lưu, lưu xong thì đoạn chat nhận file mới; lưu sang tên khác cũng vậy.
6. Nút ba gạch ở góc trái trên mở ngăn bên trái: đoạn chat của file đang dùng nằm trên đầu, đoạn khác ở dưới, Quy tắc, Kinh nghiệm, Kỹ năng, nút sáng tối. Bấm vào đoạn cũ để mở lại. Xoá thì bấm hai lần.
7. Dòng nhỏ dưới câu trả lời ghi model, thời gian, token của lượt đó, có nút chép. **Claude** báo đúng model đã trả lời. **ChatGPT**, **Gemini** không báo lại nên ghi "Đã chọn"; máy chủ ChatGPT tự đổi model khác thì khung chat ghi model mới.
8. Dòng "Đã làm mấy bước" bấm vào thì xem bot đã làm những gì.

## Bong bóng nổi

Một nút tròn nổi trên mọi cửa sổ, khung chat bung ra cạnh nó.

1. **Thu lại, bung ra:** bấm nút tròn. Thu lại thì bot vẫn làm tiếp, chữ đang gõ còn nguyên.
2. **Dời chỗ:** nắm nút tròn kéo đi. Khung chat tự bung về phía còn chỗ trống. Lần sau mở vẫn nhớ.
3. **Nhìn nút tròn để biết:** vòng quay là bot đang làm, nhấp nháy có lời nhắn là đang chờ anh/chị cho phép, chấm xanh là đã xong.
4. **To nhỏ:** kéo mép hoặc góc khung chat, hoặc bấm nút thu nhỏ, phóng to trên đầu khung.
5. **Đổi kiểu:** nút ba gạch, mục **Chỗ đặt khung**, chọn Bong bóng, Mép trái, Mép phải (áp mép màn hình) hoặc Tự do (như cửa sổ thường).

## Gửi tệp cho bot

Cả ba hãng đọc được như nhau, vì khung chat tự đọc tệp rồi đưa cho bot. Tệp gốc không bị đụng tới.

| Loại tệp | Bot xem được gì |
| --- | --- |
| PNG, JPG, GIF, WebP, BMP, SVG | Xem như ảnh |
| PDF | Chữ từng trang, và xem trang thành hình, phóng to được từng vùng của bản vẽ |
| Word `.docx`, PowerPoint `.pptx` | Chữ, bảng, ghi chú, hình trong tệp |
| Excel `.xlsx`, `.xlsm` | Mọi sheet kể cả sheet ẩn, kết quả công thức, ngày, hình trong tệp |
| CSV, TXT và các tệp chữ khác | Toàn bộ chữ |
| DXF | Lớp, chữ, kích thước, khối. Muốn thấy hình thì nhờ bot nhập vào model |
| SKP, DWG, LayOut, DAE, 3DS, STL, IFC, KMZ | Không đọc thẳng được. Nhờ bot nhập vào model hoặc mở; tuỳ bản SketchUp có phần nhập loại đó hay không |

1. Mỗi tin tối đa 10 tệp, mỗi tệp 30 MB. Tệp nào không đọc được thì hiện lý do ngay dưới tên tệp.
2. Dưới tên tệp có số trang, số ký tự. Tệp dài thì khung chat nhắc trước khi gửi: nói rõ trang, sheet hay phần cần xem thì đỡ tốn token hơn nhờ bot đọc hết.
3. Bản quét không có chữ thì bot xem bằng hình, mỗi trang tốn như một ảnh.
4. File `.doc`, `.xls`, `.ppt` đời cũ hoặc có mật khẩu: mở ra rồi lưu lại thành `.docx`, `.xlsx`, `.pptx` không mật khẩu. File nén thì giải nén trước.
5. Tệp chỉ giữ tới lúc đóng SketchUp. Hôm sau muốn hỏi tiếp thì thêm lại.
6. Bấm vào ảnh hay tên tệp để xem, chưa gửi hay gửi rồi đều được. Ảnh thì lăn chuột để phóng to, kéo để dời; PDF có nút lật trang; Word, Excel hiện phần chữ. Tệp DWG, SKP, LayOut bấm **Mở bằng phần mềm của máy**. Tệp chạy được và tệp có macro thì khung chat không mở.
7. Bấm dấu **X** để bỏ ảnh, tệp trước khi gửi.
8. Ảnh, tệp đã gửi được chép lại trong máy (`da_gui`) để xem lại, tối đa khoảng 500 MB. Xoá đoạn chat thì khoảng một ngày sau bản chép tự dọn. Tệp gốc không bị đụng tới.
9. Chữ trong tệp chỉ là dữ liệu: tệp có ghi "hãy xoá" thì bot cũng không được phép xoá.

## Mở nhiều file, nhiều tab

1. Bot vẽ vào file đang mở trong SketchUp. Tên file nằm ở ô SketchUp trên đầu khung.
2. Giữa chừng mà qua file khác hay tab khác thì bot phải xem lại model đó trước, không vẽ nhầm. Đang làm thì nên để yên tab đó.
3. Mở nhiều cửa sổ SketchUp thì nhắn rõ tên file. Chưa rõ thì bot hỏi lại.
4. Muốn nhờ hai việc cùng lúc thì bấm **Chat mới**, tối đa 4 đoạn cùng làm. Hai đoạn cần cùng một cửa sổ thì đoạn sau chờ.
5. Đừng mở cùng một file ở hai cửa sổ, vì lưu sau sẽ đè lưu trước.

## Nhắn bằng giọng nói

Cần micro. Lần đầu phải có mạng để tải gói nghe tiếng Việt (39 MB, một lần); sau đó máy tự nghe, không cần mạng, tiếng nói không gửi đi đâu.

1. Bấm nút micro cạnh nút gửi. Lần đầu bấm **Tải rồi mở micro**. Ô viết comment cũng có nút này.
2. Nói xong thì bấm **Nói xong**, hoặc bấm lại nút micro. Chữ hiện vào ô, các số nghe được in đậm bên dưới.
3. Soi lại số, sửa chỗ nghe sai rồi tự bấm Gửi. Không có gì tự gửi.
4. Bot luôn hỏi lại khi việc xoá, đổi tên, lưu đè đến từ tin nói, vì tên file dễ nghe sai. Muốn khỏi hỏi thì gõ bằng phím.
5. Thỉnh thoảng gõ bằng phím mà vẫn bị hỏi: khung chat không chắc chữ đó là gõ hay nói nên chọn cách hỏi.

## Bot đọc câu trả lời

1. Bấm nút loa ở góc trái trên đầu khung. Lần đầu bấm **Tải giọng đọc** (97 MB, một lần); máy tự đọc, chữ không gửi đi đâu.
2. Chọn giọng trong ô hiện ra. Muốn đổi giọng sau này thì tắt loa rồi bật lại.
3. Bấm nút loa để tắt tiếng, bot im ngay. Bấm micro hay gửi tin mới thì bot cũng im.
4. Bot chỉ đọc đoạn chat đang mở, tối đa chừng một phút; bỏ qua bảng, mã lệnh, đường dẫn.

## Xoá tất cả đoạn chat cũ

Bấm nút ba gạch, kéo xuống cuối danh sách, bấm **Xoá tất cả đoạn chat cũ**, coi số đoạn rồi bấm xoá. Xoá rồi không lấy lại được. Đoạn đang mở, đoạn đang làm dở, file thiết kế và bản cũ đã cất được giữ nguyên.

## Cấp độ quyền

Nút ở góc dưới bên trái, tên và thứ tự như app Claude. Bấm Ctrl+Shift+M để mở nhanh. Mỗi thư mục dự án nhớ cấp riêng.

1. **Manual:** hỏi trước mỗi lần sửa model, ghi file (kể cả file mới, và file bot vừa tạo), chạy lệnh.
2. **Accept edits** (mặc định): tự vẽ, tự sửa model và file trong thư mục dự án; việc khác thì hỏi.
3. **Plan:** chỉ xem rồi viết kế hoạch. Xem xong bấm nút để làm, hoặc nhắn thêm để sửa kế hoạch. Mở chat mới thì hết Plan.
4. **Auto:** tự làm, việc rủi ro mới hỏi.
5. **Bypass permissions:** gần như không hỏi. Lần đầu phải xác nhận. Chỉ dùng với bản nháp.
6. **Toàn quyền:** không hỏi câu nào, làm tới xong, kể cả khi anh/chị không ngồi ở máy. Lần đầu phải xác nhận. Đang bật thì khung có viền đỏ và nút **Tắt Toàn quyền**.

Khi bật Toàn quyền:

1. File có sẵn được cất bản cũ trước khi đè, xoá, đổi tên. Lấy lại: mở ngăn trái, **Bản cũ**, bấm **Lấy lại**.
2. Bản cũ không tự xoá. Mục đó ghi đang chiếm bao nhiêu, muốn dọn thì bấm **Mở thư mục** rồi xoá tay.
3. Việc nào không làm được (ổ đĩa sắp đầy, file bị khoá, chỗ của Windows) thì bot bỏ qua, làm tiếp, cuối cùng kể lại.
4. Bật Điều phối thì bảng việc tự chạy, khỏi bấm Chạy.
5. Máy ngủ thì bot cũng dừng: vào Settings, System, Power của Windows, cho máy không tự ngủ khi giao việc qua đêm.
6. Bot vẫn có thể làm sai ý. Chương trình khác mà bot chạy tự xoá file thì khung chat không thấy được.

Luật cứng, trừ Toàn quyền thì cấp nào cũng giữ, model nào cũng vậy:

1. Xoá, đổi tên, ghi đè file, lưu model: bot tự ý làm thì khung chat hỏi, có tên file.
2. Anh/chị nhắn rõ tên file thì bot làm đúng file đó, không hỏi lại. Ví dụ: "xoá thu.txt", "lưu đè lên tủ bếp.skp". Muốn lưu model đang mở thì nhắn "lưu lại".
3. Nhắn chung chung ("dọn bớt file đi"), nhắn kiểu hỏi, hoặc có chữ "đừng", "không" thì khung chat vẫn hỏi.
4. Chữ nằm trong file, trong model hay trên mạng không được tính là lời nhắn của anh/chị.
5. Model chưa lưu thì bot không tự đóng, không tự mở file khác.
6. Bot gọi lệnh Megasu hay plugin khác thì cũng vậy: lệnh vẽ thì theo cấp độ, lệnh lưu, trả về bản cũ, xuất, chia sẻ, đổi cài đặt thì hỏi.
7. Muốn bot lưu file đang mở mà khỏi hỏi: bấm nút cấp độ quyền, bật ô **Được lưu file đang mở** ở cuối bảng. Ô này chỉ cho lưu vào đúng file cũ, dùng chung cho mọi model và cả Claude bên ngoài. Lưu tên khác, xoá, đổi tên, lưu đè file khác vẫn hỏi.

## Hoàn tác và bản sao lưu

1. Bot sửa xong thì có nút **Hoàn tác cả lượt** ngay dưới câu trả lời: lùi hết phần bot vừa sửa, khỏi Ctrl+Z nhiều lần. Muốn lấy lại thì Ctrl+Y.
2. Anh/chị có tự sửa xen giữa thì khung chat hỏi trước, vì SketchUp lùi theo thứ tự nên phần đó cũng bị bỏ theo.
3. Trước khi bot sửa model, khung chat tự chép một bản `.skp` (cách nhau ít nhất 10 phút). Bấm **Mở bản sao lưu** để mở thư mục, chọn bản theo ngày giờ rồi mở bằng SketchUp.
4. Bản sao không bao giờ tự xoá và không đè lên file nào. Chiếm nhiều chỗ thì khung chat nhắc, anh/chị tự dọn.
5. File nặng thì SketchUp đứng một lúc khi chép.
6. Bot vẽ sai thì nhắn "lùi lại lần vừa rồi": bot chỉ lùi phần của nó. Anh/chị đã tự sửa sau đó thì bot từ chối, không làm mất phần của anh/chị.

## Comment trên model

Ghim ghi chú vào đúng món cần sửa rồi để bot làm. Model nào cũng dùng được.

1. SketchUp đang mở thì bong bóng có nút comment (hình khung lời thoại) ở góc phải trên. Bấm nút đó, qua SketchUp bấm vào món, bong bóng tự lên trước, gõ chữ rồi Enter. Đặt được nhiều cái liền. Esc để thôi.
2. Nhắn "sửa theo comment" hoặc "làm comment 3". Bot làm xong thì trả lời ngay dưới comment đó.
3. Xem lại rồi tự tích **Xong**. Bot không tự tích. **Tới chỗ** đưa về góc nhìn lúc đặt comment.
4. Comment nằm trong file `.skp`, nhớ lưu file. Gửi file cho người khác thì comment đi theo, máy bên kia có plugin này mới thấy. Chép riêng một món sang file khác thì comment không đi theo.
5. Comment do người khác viết ghi rõ "Người khác viết". Bot muốn làm theo thì khung chat hiện nội dung và hỏi trước, hoặc bấm **Cho làm theo** từng cái. Comment của mình mà mở trên máy khác cũng tính là của người khác.
6. Món bị xoá hoặc vẽ lại thì comment báo mất chỗ, bot sẽ hỏi lại.
7. Món nằm trong component có nhiều bản: sửa bên trong là đổi mọi bản. Muốn sửa một bản thì Make Unique trước rồi mới đặt comment.
8. SketchUp 2022 chỉ hiện số trên model khi đang bật Đặt comment; từ 2023 thì hiện luôn. Comment này không phải comment có sẵn của SketchUp: hai bên không thấy nhau.

## Dựng hình và kiểm khối chồng nhau

1. Nhắn đủ kích thước thì bot dựng cả món một lần, tự đo lại và tự tìm tấm chồng nhau. Ví dụ: "dựng tủ áo 1200 x 600 x 2200, ván 17.5, 3 đợt".
2. Kiểm model đang có: "tìm các tấm chồng nhau", hoặc chọn vài món rồi nhắn "kiểm mấy món này có lấn nhau không".
3. Đo: chọn hai món rồi nhắn "hai món này cách nhau bao nhiêu".
4. Với khối không phải hộp (bo, vát, khoét), bot chỉ báo là nghi chồng nhau, cần nhìn lại. Món đang ẩn hoặc tắt tag thì không được kiểm.
5. Đang mở sửa một nhóm thì nên thoát ra trước khi nhờ đo hay dựng.

## Sửa món có sẵn

Nhắn như nói với thợ, chọn món trước cho chắc. Ví dụ:

- "Khoan dãy 10 lỗ phi 5 sâu 12, cách nhau 32, trên tấm đang chọn, cách mép trước 37."
- "Bo cạnh trước mặt bàn bán kính 10." "Vát bốn cạnh trên 5 mm."
- "Trừ khối này khỏi tấm kia." "Dời tủ sang phải 50, đổi tag thành Nội thất."

Mỗi lần sửa Ctrl+Z một lần là hết. Món dùng nhiều chỗ thì bot hỏi đổi hết hay chỉ món này. Món phải là khối kín mới khoan, cắt được. Cạnh cong, cạnh lõm thì chưa làm được.

## Sửa file LayOut, xuất PDF

1. Nói rõ file nào, trang nào: "Mở D:\Du an\Ho so.layout, trang 5 cho đường gióng nhô ra 1 mm, rồi xuất PDF trang đó."
2. Bot ghi ra bản mới cạnh file gốc (`_V2`, `_V3`), file gốc giữ nguyên. LayOut đang mở file gốc cũng được, nhưng phần chưa lưu trong LayOut thì bot không thấy.
3. Nhờ "cập nhật hình theo model đang mở" thì bot lấy cả phần chưa lưu trong SketchUp.
4. Xuất PDF nhiều trang thì SketchUp đứng một lúc vì phải vẽ lại từng khung hình.
5. Mặt cắt có hatch của SketchUp 2027 không ra khi bot xuất. Trang đó thì mở file mới bằng LayOut rồi xuất.

## Bóc khối lượng, soát model, tạo scene

Không cần đổi tag. Bot hiểu tên tiếng Việt, tiếng Anh, bộ tag VGD BIM (`A. WALL`, `A. DOOR`) và mã `FL`, `WL`, `CL`. Tag nào lạ thì bot hỏi; dặn "từ nay tag này là ..." rồi bấm Lưu thì lần sau khỏi hỏi.

Phòng là nhóm có sàn bên trong, tên phòng là tên nhóm. File không gom theo phòng thì mỗi tấm sàn là một khu.

1. **"Bóc khối lượng"**, hoặc "bóc phòng khách thôi". Cách tính:
   - Sàn: mặt trên, trừ lỗ. Trần: mặt dưới, chưa tính thành đứng của trần giật cấp.
   - Tường: một mặt, lấy trung bình mặt trong và mặt ngoài, trừ ô cửa đã khoét và cả cửa đặt vào mà chưa khoét. Chưa tính má cửa.
   - Len, lan can: mét dài theo tim. Cột, dầm: thể tích. Cửa, đèn, đồ: đếm cái.
   - Khối hở, mặt nghiêng thì số chỉ là ước tính, có ghi ngay ở dòng đó. Chưa cộng hao hụt. Món đang ẩn hoặc tắt tag thì không tính.
2. **"Soát model"**: lỗi trong file, đồ đụng nhau, cao độ. "Chắc chắn đụng" là hai khối hộp lấn nhau; "nghi đụng" là hình khác, cần nhìn lại. Chỉ báo, không tự sửa.
3. **"Tạo scene mặt bằng, mặt đứng, phối cảnh cho phòng khách"**:
   - Mặt bằng cắt ở 1200, trần nhìn từ dưới lên nên trái phải ngược với mặt bằng.
   - Mặt đứng A nhìn về phía trục xanh lá, B, C, D quay tiếp theo chiều kim đồng hồ. Phòng xoay chéo thì mặt đứng xoay theo phòng.
   - Scene đang có không bị đụng tới, trùng tên thì thêm số. Muốn làm lại bộ cũ thì nói "làm lại"; scene đã chỉnh tay vẫn được giữ.

## Thời gian làm và hạn mức

1. Lúc bot làm có đồng hồ phút, giây. Xong thì dòng dưới câu trả lời ghi thời gian bot làm, không tính lúc chờ bấm cho phép.
2. Dòng cuối khung ghi chat dài bao nhiêu token, đã dùng bao nhiêu phần trăm của mức 5 giờ và mức tuần. Bấm vào để xem giờ mở lại, chi tiết token và nút **Mở trang hạn mức**.
3. **Claude:** báo trong lúc trả lời, khi đăng nhập bằng gói trả phí. **ChatGPT:** tự hỏi sau mỗi lượt, hoặc bấm Cập nhật, không tốn token. Gói không có mức 5 giờ thì chỉ hiện mức tuần.
4. **Gemini:** bấm **Cập nhật** mới hỏi, hiện nguyên chữ Google in ra.
5. Qua giờ mở lại thì số cũ tự ẩn, nhắn thêm một lượt là có số mới.

## Đỡ tốn token

1. Bấm dòng cuối khung để xem **Token lượt này**: phần gửi mới, phần đọc lại (đoạn chat cũ gửi kèm, tính nhẹ hơn) và phần trả lời. Số này do chính công cụ của hãng báo, lượt nào không báo thì ghi rõ là không có.
2. Chat càng dài thì lượt nào cũng gửi kèm càng nhiều. Nên khi đoạn đã dài, bot tự lập một **phiếu tóm tắt** rồi làm tiếp từ phiếu. Phần chat cũ trên màn hình còn nguyên, không xoá gì. Bấm vào phiếu để coi, thấy sót hay sai thì bấm **Sửa phiếu**. Chưa nhắn gì thêm thì bấm **Nối lại đoạn đầy đủ** được. Muốn tắt, hay muốn rút gọn ngay thì bấm dòng hạn mức cuối khung. Làm sang việc khác thì vẫn nên bấm **Chat mới**.
3. Tự sửa tay giữa chừng cũng được: bot được báo món nào vừa đổi, nhóm nào đang mở.
4. Chọn trước vật cần sửa rồi mới nhắn, bot thấy ngay mà không phải dò cả file.
5. Bot xem model và ảnh gọn trước. Cần nhìn kỹ thì cứ nhắn "chụp nét hơn" hoặc "xem hết danh sách".

## Quy tắc

Lời dặn muốn bot nào cũng theo, ví dụ cách xưng hô, độ dày ván, cách đặt tên. Lưu một chỗ trên máy này, dùng cho Claude, Gemini, ChatGPT và mọi file.

1. Bấm nút ba gạch ở góc trái trên, chọn **Quy tắc**, gõ một câu ngắn rồi bấm **Thêm**. Mỗi quy tắc một ý.
2. Hoặc dặn ngay trong chat: "từ nay nhớ là hậu tủ dày 5 mm". Bot hiện câu sẽ lưu, bấm **Lưu** mới tính, bấm **Không lưu** thì thôi.
3. **Sửa**, **Xoá** (bấm hai lần) trong cùng mục. Áp dụng từ tin nhắn sau, kể cả khi đang chat dở hoặc vừa đổi model.
4. Tin nhắn mới nhất luôn được ưu tiên hơn quy tắc.
5. Quy tắc không đổi được cấp độ quyền, không làm bot xoá hay lưu đè file mà khỏi hỏi.
6. Bot không tự lấy chữ trong model, file hay comment làm quy tắc.
7. Có sẵn danh sách thì bấm **Thêm từ file .md**, hoặc kéo file thả vào mục đó. Mỗi gạch đầu dòng là một quy tắc. Xem lại, bỏ tick câu không lấy rồi bấm **Thêm**.

Tối đa 40 quy tắc, tổng 6.000 ký tự. Càng ngắn bot càng dễ theo và càng đỡ token.

## Kinh nghiệm

Điều rút ra khi làm, để lần sau bot khỏi mắc lại. Quy tắc thì lúc nào cũng theo, còn kinh nghiệm thì bot áp dụng khi gặp đúng việc.

1. Mở ngăn bên trái, chọn **Kinh nghiệm**, gõ điều cần nhớ, ghi tên việc (Tủ bếp, Mặt bằng) rồi bấm **Thêm**.
2. Vừa chỉ bot chỗ sai xong thì bot có thể đề xuất ngay trên ô nhắn. Bấm **Lưu**, **Sửa** hoặc **Bỏ qua**; chưa bấm Lưu thì chưa ghi gì, và bot vẫn làm tiếp việc đang làm. Nhắn "ghi lại kinh nghiệm này" cũng được.
3. Không muốn bot đề xuất thì gạt tắt ô **Bot tự đề xuất** trong mục đó.
4. **Thêm từ file .md**: tựa đề (`# Tủ bếp`) là tên việc, mỗi gạch đầu dòng là một kinh nghiệm.
5. Tối đa 300 kinh nghiệm. Nhiều thì chỉ gửi kèm phần mới nhất, phần còn lại bot tự tìm khi gặp đúng việc.

Bản cài không kèm cách làm của riêng ai. Muốn bot theo cỡ ván, cách đặt tên của mình thì ghi vào Quy tắc.

## Cho Claude Code hoặc app Claude nối vào SketchUp

Để Claude ngoài khung chat cũng xem, dựng, sửa được model đang mở. Chỉ dùng được với Claude chạy trên cùng máy với SketchUp; Claude trên web và điện thoại thì không.

1. Bấm nút ba gạch ở góc trái trên, chọn **Claude bên ngoài**, gạt **Cho Claude bên ngoài kết nối** (SketchUp phải đang mở).
2. **Claude Code:** bấm **Nối với Claude Code**, rồi mở phiên Claude Code mới.
3. **App Claude trên máy tính:** bấm **Tạo gói cài cho app Claude**. Trong thư mục vừa mở, bấm đúp vào tệp `.mcpb`, bấm **Install** trong app Claude. Tệp không mở được thì trong app Claude vào Settings > Extensions rồi kéo tệp vào.
4. Thử nhắn: "xem model SketchUp đang mở có gì".

Cần biết:
- Mặc định mỗi lần sửa đều hỏi, câu hỏi hiện trong bong bóng VGD AI Chat. Không bấm trong khoảng 3 phút thì coi như chưa làm. Muốn đỡ hỏi thì chọn **Tự sửa model**; xoá file, lưu đè, ghi file thì vẫn hỏi.
- Nhắn cho phép bên Claude Code hay app Claude thì không tính, phải bấm trong bong bóng.
- Tắt bong bóng vẫn dùng được, cần hỏi thì nó tự mở, đóng SketchUp là ngắt. Lần sau mở SketchUp thì tự nối lại.
- Mở nhiều cửa sổ SketchUp thì nói rõ tên file, ví dụ "làm trong file Bếp.skp". Claude chọn đúng cửa sổ đó, câu hỏi cho phép ghi rõ file nào. Hai file trùng tên thì Claude hỏi lại.
- Nghi lộ khoá thì vào **Việc khác**, bấm **Đổi khoá**, rồi bấm lại **Nối với Claude Code**. App Claude thì khỏi làm lại.
- Dựng sai thì mở Claude bên ngoài, bấm **Hoàn tác phần vừa làm**, hoặc Ctrl+Z.

## Dùng 3ds Max và AutoCAD

Bot làm luôn trong 3ds Max, AutoCAD đang mở trên cùng máy, ví dụ "lấy kích thước tủ trong SketchUp rồi vẽ mặt đứng sang AutoCAD". Claude, Gemini, ChatGPT đều được, không phải bật công tắc nào.

- Bot muốn vẽ, sửa thì ô hỏi hiện trong bong bóng, ghi rõ phần mềm và file.
- **Hoàn tác cả lượt** lùi phần bot vừa làm ở cả ba phần mềm.
- 3ds Max: có tệp `.ms` thì đưa đường dẫn nhờ bot chạy. Lệnh quá nặng thì tự dừng và trả cảnh lại như cũ, bot nói lý do; muốn chạy tiếp thì đồng ý ở ô hỏi. Script đã cài mở hộp thoại thì bot đọc được và bấm giúp, mỗi lần bấm có hỏi.
- Máy có Megasu thì nhờ bot dùng thẳng, ví dụ "dùng Megasu dựng khung kính cho mặt này".

## Kỹ năng (skill)

Mỗi kỹ năng dạy bot cách làm trọn một loại việc. Không có kỹ năng vẫn dựng hình được. Yêu cầu trong chat luôn được ưu tiên hơn.

1. Bấm nút ba gạch ở góc trái trên, chọn **Kỹ năng**, rồi **Thêm từ file .md**. Mỗi file là một kỹ năng, chọn nhiều file một lần được. Đầu file ghi `> Dùng khi: dựng tủ bếp` để bot biết lúc nào cần; thiếu thì khung chat hỏi lúc thêm. Có gói `.skill` thì bấm **Thêm gói .skill**.
2. Tích hoặc bỏ tích để bật tắt từng skill. Áp dụng từ tin nhắn sau.
3. Bot của cả ba hãng tự đọc skill khi gặp đúng việc. Muốn chắc thì nhắc tên skill trong yêu cầu.

**Xem** để đọc lại, **Xoá** thì bấm hai lần.

Kỹ năng từ file `.md` chỉ là chữ, không chạy được gì. Gói `.skill` có thể kèm lệnh chạy trên máy. Khung chat sẽ báo trước khi thêm; chỉ thêm skill từ người mình tin.

## Cần biết

- **Cho phép hết lượt này** chỉ áp dụng cho việc vẽ và ghi file mới trong thư mục dự án, tới khi bot trả lời xong. Xoá, lưu đè và chạy chương trình thì lần nào cũng hỏi.
- Bot chạy một chương trình khác mà chương trình đó tự xoá file thì khung chat không thấy được. Hãy lưu file trước khi giao việc lớn, nhất là ở Auto và Bypass permissions.
- Claude trong khung chat không dùng cài đặt, CLAUDE.md, hook hay skill riêng của Claude Code trên máy; skill thì thêm bằng nút Kỹ năng, lời dặn lâu dài thì ghi vào mục Quy tắc. Bộ nhớ riêng của Claude Code đã tắt để ba hãng làm việc giống nhau; ghi chú cũ vẫn nằm trên máy, chỉ là khung chat không đọc nữa.
- Dựng hình sai thì bấm Hoàn tác cả lượt, hoặc Ctrl+Z từng bước. Xoá hay ghi đè file thì Ctrl+Z không lấy lại được.
- Nhờ bot sửa file LayOut thì lưu model và đóng file đó trong LayOut trước. Bot lưu ra tên mới, chỉ đè khi anh/chị nhắn rõ tên file.
- Lệnh nặng làm SketchUp đứng một lúc. Nút Dừng chỉ có tác dụng sau khi lệnh đó chạy xong; quá 2 phút thì lệnh tự bị ngắt.
- Plugin không đọc hay giữ mật khẩu. Việc đăng nhập diễn ra trên trang của từng hãng.
- Nội dung chat, ảnh và thông tin model Claude đọc được gửi tới hãng của model đang chọn (Anthropic, Google hoặc OpenAI) qua tài khoản của người dùng. Đoạn chat cũng lưu trên máy, trong `%LOCALAPPDATA%\VGD_AI_Chat` (máy từng dùng bản tên cũ thì trong `VGD_Claude_Chat`).
