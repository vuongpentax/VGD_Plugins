# VGD AI Chat 0.6.0

Nhắn thêm được khi bot đang làm, không phải dừng việc đang chạy.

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
