# Phần nối MCP cho phần mềm khác

Mỗi thư mục là một phần nối riêng, cho Claude (Claude Code, app Claude trên cùng máy) xem và sửa file đang mở trong một phần mềm ngoài SketchUp. Đây không phải plugin SketchUp nên không nằm trong `plugins/` và không qua VGD Center.

| Thư mục | Phần mềm | Bản hỗ trợ |
| --- | --- | --- |
| [VGD_3dsMax_MCP](VGD_3dsMax_MCP/README.md) | 3ds Max | 2022 trở lên |
| [VGD_AutoCAD_MCP](VGD_AutoCAD_MCP/README.md) | AutoCAD | 2022 trở lên; AutoCAD LT từ 2024 |

Luật chung, giữ giống đường nối ngoài của VGD Claude Chat:

1. Tắt sẵn, chỉ người dùng bật. Chỉ nối trong máy: có khoá (3ds Max) hoặc không mở cổng nào (AutoCAD).
2. Ba mức: Chỉ xem, Hỏi trước mỗi lần sửa (mặc định), Tự sửa. Xoá, lưu, ghi file thì mức nào cũng hỏi, bằng ô hỏi trên máy người dùng.
3. Chữ do Claude gửi tới không bao giờ được tính là lời người dùng cho phép.
4. Phải xem file trước khi sửa; đổi sang file khác thì phải xem lại.
5. Sao lưu trước khi sửa, mỗi lần gọi là một bước hoàn tác.
