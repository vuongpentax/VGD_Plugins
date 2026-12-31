# Hướng dẫn dùng VGD 3dsMax MCP

## Cài

1. Giải nén file zip, được file `.mzp`.
2. Mở 3ds Max, kéo file `.mzp` thả vào khung nhìn. Không kéo được thì vào menu Scripting → Run Script, chọn file đó.
3. Hiện "Đã cài" thì đóng rồi mở lại 3ds Max. Bảng **VGD 3dsMax MCP** tự hiện.
4. Các lần sau mở bảng ở menu **VGD**. Không thấy menu thì vào Customize User Interface, tìm nhóm lệnh **VGD**, gán **VGD MCP** vào phím hoặc toolbar.

Gỡ: đóng 3ds Max, xoá thư mục `%APPDATA%\Autodesk\ApplicationPlugins\VGD_3dsMax_MCP`.

## Nối với Claude

1. Trong bảng, tích **Cho Claude kết nối**.
2. **Claude Code:** bấm **Nối với Claude Code**, rồi mở phiên Claude Code mới.
3. **App Claude:** bấm **Tạo gói cho app Claude**, bấm đúp file `.mcpb` trong thư mục vừa mở, bấm Install.
4. Nhắn thử: "xem cảnh 3ds Max đang mở".

Claude trên web hay điện thoại không nối được, chỉ Claude trên cùng máy.

## Quyền

1. **Chỉ xem:** xem, đo, chụp. Không sửa gì.
2. **Hỏi trước mỗi lần sửa** (mặc định): ô hỏi hiện trong 3ds Max, bấm **Cho phép lần này**, hoặc **Cho vẽ, sửa 10 phút** cho khỏi hỏi liên tục.
3. **Tự sửa cảnh:** vẽ, sửa không hỏi.

Mức nào thì lưu, xoá, ghi đè, xuất file, chạy chương trình cũng hỏi, có tên file. Nhắn trong Claude "cứ làm đi" không thay được lần bấm trong 3ds Max. Không bấm trong 3 phút rưỡi thì coi như chưa làm.

## Hoàn tác và sao lưu

1. Mỗi lần Claude sửa là một bước, Ctrl+Z là về. Lệnh lỗi giữa chừng thì tự trả cảnh như cũ.
2. Trước đợt sửa đầu tiên, và sau mỗi lần nghỉ quá 10 phút, có một bản `.max` được chép riêng. Bấm **Mở bản sao lưu** để lấy. Bản sao không tự xoá.

## Gặp trục trặc

1. **Claude nói chưa cho kết nối:** mở 3ds Max, xem bảng đang tích và ghi "Đã nối".
2. **Mở hai cửa sổ 3ds Max:** Claude làm ở cửa sổ ghi "Đã nối". Muốn đổi thì bấm **Nhận việc ở cửa sổ này** ở cửa sổ kia.
3. **Không hiện bảng:** mở Scripting → MAXScript Listener, chụp dòng có chữ `VGD 3dsMax MCP` gửi lại.
