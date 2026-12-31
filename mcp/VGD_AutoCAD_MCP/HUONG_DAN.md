# Hướng dẫn dùng VGD AutoCAD MCP

## Máy nào dùng được

1. AutoCAD 2022 trở lên (bản đầy đủ).
2. AutoCAD LT 2024 trở lên. **AutoCAD LT 2022, 2023 không dùng được**, vì Autodesk chưa cho hai bản đó chạy AutoLISP.
3. Windows 10, 11. Không có bản cho máy Mac.

## Cài

1. Bấm chuột phải file zip, chọn **Extract All**.
2. Vào thư mục vừa giải nén, bấm đúp **CAI_DAT.BAT**. Windows hiện bảng xanh thì bấm More info → Run anyway.
3. Hiện "DA CAI XONG" và bảng **VGD AutoCAD MCP** mở lên.
4. Đóng AutoCAD rồi mở lại. AutoCAD hỏi về tệp `vgd_mcp.lsp` thì chọn **Always Load**.
5. Lần sau muốn mở bảng thì gõ lệnh **VGDMCP** trong AutoCAD.

Cài bản mới: chạy `CAI_DAT.BAT` của bản mới, đè lên được, không cần nối lại với Claude.

Gỡ: bấm **Gỡ khỏi Claude Code** trong bảng, đóng AutoCAD và Claude, rồi xoá hai thư mục `%LOCALAPPDATA%\VGD_AutoCAD_MCP` (có bản sao lưu bản vẽ trong đó) và `%APPDATA%\Autodesk\ApplicationPlugins\VGD_AutoCAD_MCP.bundle`.

## Nối với Claude

1. Trong bảng, tích **Cho Claude kết nối**.
2. **Claude Code:** bấm **Nối với Claude Code**, rồi mở phiên Claude Code mới.
3. **App Claude:** bấm **Tạo gói cho app Claude**, bấm đúp file `.mcpb` trong thư mục vừa mở, bấm Install.
4. Mở một bản vẽ rồi nhắn thử: "xem bản vẽ AutoCAD đang mở".

Claude trên web hay điện thoại không nối được, chỉ Claude trên cùng máy.

## Quyền

1. **Chỉ xem:** xem, đo, chụp. Không sửa gì.
2. **Hỏi trước mỗi lần sửa** (mặc định): ô hỏi hiện trên màn hình, bấm **Cho phép lần này**, hoặc **Cho vẽ, sửa 10 phút** cho khỏi hỏi liên tục.
3. **Tự sửa bản vẽ:** vẽ, sửa không hỏi.

Mức nào thì lưu, in, xoá file, ghi đè, chạy chương trình cũng hỏi, có tên file. Nhắn trong Claude "cứ làm đi" không thay được lần bấm ở ô hỏi. Không bấm trong 3 phút rưỡi thì coi như chưa làm.

## Hoàn tác và sao lưu

1. Mỗi lần Claude sửa là một bước, Ctrl+Z là về. Lệnh lỗi giữa chừng thì tự trả bản vẽ như cũ.
2. Trước đợt sửa đầu tiên, và sau mỗi lần nghỉ quá 10 phút, bản vẽ **đang lưu trên đĩa** được chép riêng. Phần chưa lưu không có trong bản chép, nên lưu trước khi nhờ Claude sửa. Bấm **Mở bản sao lưu** để lấy. Bản sao không tự xoá.

## Gặp trục trặc

1. **Claude nói AutoCAD chưa nhận việc:** bấm Esc trong AutoCAD, đóng hộp thoại đang mở, rồi nhờ lại. Đừng gõ lệnh lúc Claude đang vẽ.
2. **Gõ VGDMCP báo không có lệnh:** đóng mở lại AutoCAD, hỏi về tệp thì chọn Always Load. Vẫn không có thì chạy lại `CAI_DAT.BAT`.
3. **AutoCAD chạy bằng quyền quản trị (Run as administrator):** Claude không gửi việc vào được. Mở AutoCAD kiểu bình thường.
4. **Mở nhiều cửa sổ AutoCAD:** nói tên bản vẽ cho Claude chọn.
5. **Windows chặn chương trình (Smart App Control):** chụp màn hình gửi lại. Đừng tắt phần bảo vệ đó đi, tắt rồi khó bật lại.
