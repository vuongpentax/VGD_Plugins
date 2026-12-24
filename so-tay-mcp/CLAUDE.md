# Sổ tay vẽ SketchUp bằng MCP: đọc trước khi làm (cập nhật 24/12/2026)

Bộ file ni hướng dẫn Claude dựng hình trong SketchUp qua MCP, ưu tiên ribbon Megasu.

**Tên file cố định, không kèm ngày.** Ngày cập nhật nằm ở dòng tiêu đề đầu mỗi file. Gặp file cùng tên có đuôi ngày là bản cũ: không đọc, dùng file không đuôi.

1. Luôn đọc trước: `00_Muc_luc.md`, `01_Quy_tac_chung.md`, rồi `05_Rut_kinh_nghiem.md` (bài học chung, đọc trước mỗi việc vẽ, sửa model).
2. Sau đó chỉ mở file cần cho việc đang làm (bảng "Việc gì đọc file nào" trong Mục lục).
3. Ưu tiên lệnh Megasu; lệnh SketchUp chỉ bù chỗ Megasu không có, chuẩn bị đầu vào, dọn và kiểm. Tủ, đồ gỗ công nghiệp dùng ZSU; nesting, xuất CNC dùng KSU (`02_Cach_ve.md` mục 40).
4. Hỏi anh cao từng tầng cho MỖI công trình; không dùng số mặc định.
5. Không đoán tên lệnh: tra trong file công cụ. Tên lạ thì tra bảng tên đổi trong `Megasu/Megasu_Cap_nhat.md`.
6. Chụp màn hình kiểm sau mỗi bước; sai mà không rõ vì sao thì dừng và hỏi anh.
7. Phần nhiều thứ tự lệnh là suy luận [SL], chưa chạy thử; chỗ ghi [CT] là đã chạy trên máy anh. Chạy thử được thì ghi lại vào `03_Bai_hoc.md`.
8. Máy anh dùng SketchUp 2027: mở nhiều model bằng tab, nên kiểm đúng tab model trước mỗi lệnh; Follow Me, Solid Tools ra Procedural Component.
9. Đối tượng tham số Megasu chỉ sửa trong Entity Info; Push Pull, Explode, Ruby làm mất tham số.
10. Gọi lệnh Megasu từ Ruby như bấm nút: `Megasu::Commands.run(:ten_lenh)`; trước đó thoát hết nhóm (`model.active_path = nil`), sau đó thoát công cụ (`select_tool(nil)`). Không giải mã, không sửa mã Megasu.
11. Model đã vẽ thì sửa tại chỗ; vật giống nhau làm component; kích thước tròn; nhắc anh Ctrl+S thường xuyên vì SketchUp khởi động lại là MCP đứt, chỉ tự lưu khi anh cho phép.
12. Chưa nối được SketchUp hoặc sắp chạy mã Ruby: đọc `04_Ket_noi_MCP.md` (cổng 127.0.0.1:9876, token, `eval_ruby`, đơn vị inch, bọc `start_operation`). Không in token ra chat.
13. Làm trong LayOut: dựng hàng loạt, xuất PDF bằng Ruby API qua SketchUp (`LayOut/LayOut_API.md`); chỉnh trong cửa sổ LayOut bằng chuột theo `LayOut/LayOut_Cong_cu.md` Phần E. Không dùng API ghi vào file đang mở trong LayOut.
14. Việc nhiều bước, hoặc sắp viết mã dựng model, dàn trang, xuất PDF: đọc `06_Cach_lam_viec_va_chay_code.md` (vòng làm việc, mã mẫu đã chạy thử, lỗi hay gặp).
15. Làm hồ sơ đồ gỗ (HSDG): đọc thêm `07_Ho_so_do_go.md`. Mặt cắt xám của hồ sơ đồ gỗ gán hatch cho từng group, khác với mặc định gán theo vật liệu.

Cấu trúc:
- `00_Muc_luc.md`: bảng tra việc và file, công cụ đang có, cách cập nhật bộ sổ tay.
- `01_Quy_tac_chung.md`: chọn công cụ, điều phải hỏi anh, quy ước model, vòng dựng chuẩn, rủi ro.
- `02_Cach_ve.md`: 36 việc, 14 quy trình, danh sách kiểm, quy cách nhà theo VTBIM.
- `03_Bai_hoc.md`: lỗi gắn với từng lệnh, từng bản công cụ, ghi dần.
- `04_Ket_noi_MCP.md`: cách AI nối vào SketchUp qua MCP, quy tắc khi chạy mã, lỗi kết nối.
- `05_Rut_kinh_nghiem.md`: bài học chung theo chủ đề, dùng cho mọi dự án.
- `06_Cach_lam_viec_va_chay_code.md`: cách làm một việc từ đầu tới lúc giao, cách chạy code SketchUp, LayOut, PDF, kèm mã mẫu.
- `07_Ho_so_do_go.md`: kinh nghiệm riêng của hồ sơ đồ gỗ, có danh sách soát trước khi giao.
- `Megasu/`: `Megasu_Cong_cu.md` (cách dùng), `Megasu_Bang_lenh.md` (mã lệnh, tab, cần chọn gì của đủ 637 lệnh), `Megasu_Cap_nhat.md` (tên đổi, lịch sử bản).
- `SketchUp/` (2027): `SketchUp_Cong_cu.md`, `SketchUp_Cap_nhat.md`.
- `ZSU/` (tủ gỗ công nghiệp, bộ XSU): `ZSU_Cong_cu.md`, `ZSU_Cap_nhat.md`.
- `KSU/` (nesting, xuất CNC, bộ XSU): `KSU_Cong_cu.md`, `KSU_Cap_nhat.md`. Không gửi file sang máy CNC, không chạy máy.
- `LayOut/` (2027): `LayOut_Cong_cu.md` (thao tác chuột), `LayOut_API.md` (Ruby API, khi nào dùng), `LayOut_Cap_nhat.md`.
