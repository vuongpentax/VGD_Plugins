# VGD AutoCAD MCP 0.1.0

Bản đầu: cho Claude Code và app Claude trên cùng máy xem, vẽ, sửa bản vẽ trong AutoCAD 2022 trở lên, AutoCAD LT 2024 trở lên.

beta.2:
- Lệnh `VGDCHAT` mở khung VGD AI Chat (cài bằng gói VGD AI Chat).
- Đếm nhiều lần sửa liền nhau, để khung chat lùi được cả lượt. Vừa đóng, mở hay tự hoàn tác thì `undo_last` từ chối.
- Ô hỏi không còn ghi tên lệnh như `_.QSAVE` thành tên file.

beta.1:
- Xem bản vẽ, vẽ, sửa đối tượng, chạy AutoLISP, chụp vùng vẽ, hoàn tác lần sửa của chính Claude.
- Ba mức quyền, mặc định hỏi trước mỗi lần sửa. Lưu, in, xoá, ghi file luôn hỏi.
- Sao lưu bản vẽ trước mỗi đợt sửa.
- Chưa thử trên AutoCAD thật.
