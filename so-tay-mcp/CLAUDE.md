# Sổ tay vẽ SketchUp bằng MCP: đọc trước khi làm

Bộ file ni hướng dẫn Claude dựng hình trong SketchUp qua MCP, ưu tiên ribbon Megasu.

1. Luôn đọc trước: `00_Muc_luc_261221.md`, `01_Quy_tac_chung_261221.md`, rồi `05_Rut_kinh_nghiem_261222.md` (bài học chung, đọc trước mỗi việc vẽ, sửa model).
2. Sau đó chỉ mở file cần cho việc đang làm (bảng "Việc gì đọc file nào" trong Mục lục).
3. Ưu tiên lệnh Megasu; lệnh SketchUp chỉ bù chỗ Megasu không có, chuẩn bị đầu vào, dọn và kiểm. Tủ, đồ gỗ công nghiệp dùng ZSU; nesting, xuất CNC dùng KSU (`02_Cach_ve_261221.md` mục 40).
4. Hỏi anh cao từng tầng cho MỖI công trình; không dùng số mặc định.
5. Không đoán tên lệnh: tra trong file công cụ. Tên lạ thì tra bảng tên đổi trong `Megasu/Megasu_Cap_nhat_261221.md`.
6. Chụp màn hình kiểm sau mỗi bước; sai mà không rõ vì sao thì dừng và hỏi anh.
7. Phần nhiều thứ tự lệnh là suy luận [SL], chưa chạy thử; chỗ ghi [CT] là đã chạy trên máy anh. Chạy thử được thì ghi lại vào `03_Bai_hoc.md`.
8. Máy anh dùng SketchUp 2027: mở nhiều model bằng tab, nên kiểm đúng tab model trước mỗi lệnh; Follow Me, Solid Tools ra Procedural Component.
9. Đối tượng tham số Megasu chỉ sửa trong Entity Info; Push Pull, Explode, Ruby làm mất tham số.
10. Gọi lệnh Megasu từ Ruby như bấm nút: `Megasu::Commands.run(:ten_lenh)`; trước đó thoát hết nhóm (`model.active_path = nil`), sau đó thoát công cụ (`select_tool(nil)`). Không giải mã, không sửa mã Megasu.
11. Model đã vẽ thì sửa tại chỗ; vật giống nhau làm component; kích thước tròn; nhắc anh Ctrl+S thường xuyên vì SketchUp khởi động lại là MCP đứt, chỉ tự lưu khi anh cho phép.
12. Chưa nối được SketchUp hoặc sắp chạy mã Ruby: đọc `04_Ket_noi_MCP_261221.md` (cổng 127.0.0.1:9876, token, `eval_ruby`, đơn vị inch, bọc `start_operation`). Không in token ra chat.
13. Làm trong LayOut: dựng hàng loạt, xuất PDF bằng Ruby API qua SketchUp (`LayOut/LayOut_API_261221.md`); chỉnh trong cửa sổ LayOut bằng chuột theo `LayOut/LayOut_Cong_cu_261221.md` Phần E (chụp màn hình trước, sau mỗi bước; chọn công cụ bằng phím tắt; gõ số vào ô Measurements; kiểm đúng tab tài liệu). Không dùng API ghi vào file đang mở trong LayOut.

Cấu trúc:
- `00_Muc_luc_261221.md`: bảng tra việc và file, công cụ đang có, cách thêm công cụ mới.
- `01_Quy_tac_chung_261221.md`: chọn công cụ, điều phải hỏi anh, quy ước model, vòng dựng chuẩn, rủi ro.
- `02_Cach_ve_261221.md`: 36 việc, 14 quy trình (thêm tủ ZSU, nesting và xuất CNC KSU), danh sách kiểm, quy cách nhà theo VTBIM.
- `03_Bai_hoc.md`: lỗi đã gặp và cách sửa, ghi dần.
- `05_Rut_kinh_nghiem_261222.md`: sổ rút kinh nghiệm dựng hình anh viết, dùng chung mọi dự án.
- `04_Ket_noi_MCP_261221.md`: cách AI nối vào SketchUp qua MCP, quy tắc khi chạy mã, lỗi kết nối.
- `Megasu/Megasu_Cong_cu_261221.md`, `Megasu/Megasu_Bang_lenh_261221.md` (mã lệnh, tab, cần chọn gì của đủ 637 lệnh), `Megasu/Megasu_Cap_nhat_261221.md`.
- `SketchUp/SketchUp_Cong_cu_261221.md` (SketchUp 2027), `SketchUp/SketchUp_Cap_nhat_261221.md`.
- `ZSU/ZSU_Cong_cu_261221.md`, `ZSU/ZSU_Cap_nhat_261221.md` (tủ gỗ công nghiệp, bộ XSU).
- `KSU/KSU_Cong_cu_261221.md`, `KSU/KSU_Cap_nhat_261221.md` (nesting, xuất CNC, bộ XSU). Không gửi file sang máy CNC, không chạy máy.
- `LayOut/LayOut_Cong_cu_261221.md` (thao tác chuột trong LayOut 2027), `LayOut/LayOut_API_261221.md` (Ruby API, C API, khi nào dùng API), `LayOut/LayOut_Cap_nhat_261221.md`.
