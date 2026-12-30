# VGD AI Chat 0.6.0

Một công trình nhiều phần mềm thì có bot điều phối chia việc. Nhắn thêm được khi bot đang làm, không phải dừng việc đang chạy.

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
