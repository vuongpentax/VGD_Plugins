---
ten: Bai hoc khi dung
ap_dung_cho: moi cong cu
cap_nhat: 2026-12-21
doc_khi: truoc khi dung mot phan da tung loi; sau moi lan dung xong thi ghi them
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, 02_Cach_ve_261221.md]
---

# Bài học khi dựng (ghi dần)

1. **Mục đích:** mỗi lần dựng gặp lỗi và sửa được thì ghi một dòng, để lần sau không lặp lại. Khi một bài học chạy thử thành công nhiều lần, chuyển nó vào file công cụ hoặc `02_Cach_ve_261221.md` (đổi nhãn sang [CT]) rồi đánh dấu "đã chuyển".
2. **Cách ghi:** một dòng một bài học, mới nhất ở trên, theo khuôn:
   `- yyyy-mm-dd | Công cụ, bản | Việc đang làm | Lỗi gặp | Cách sửa | Trạng thái (mới / đã kiểm lại / đã chuyển vào file X)`
3. **Ai ghi:** luồng MCP sau mỗi lần dựng; anh sửa hoặc xóa dòng nào thấy sai.
4. **Không ghi:** mật khẩu, mã kích hoạt, thông tin khách hàng.

## Nhật ký

- 2026-12-21 | Megasu stroke_text | Ghi chữ HDMI HUB lên thiết bị trong group lồng | Chữ lệch theo z và x, rộng hơn dự kiến | Đọc bounds rồi dời lại; co bằng transform | luồng MCP gửi; đã chuyển vào Megasu D15
- 2026-12-21 | Megasu | Dựng vật ở ngoài nhóm | Vật rơi vào nhóm đang mở, lệch tọa độ | Thoát hết nhóm (`model.active_path = nil`) trước khi dựng | anh đúc kết; đã chuyển vào 01 mục 4
- 2026-12-21 | Megasu | Hoàn tác lệnh vừa chạy | Ctrl+Z không xóa được đối tượng Megasu | Xóa tay | anh đúc kết; đã chuyển vào 01 mục 4
- 2026-12-21 | Megasu | Dời đối tượng Megasu bằng cách tạo bản sao mới | Bản sao mất thông số (từ điển PBFence) | Để nguyên chỗ hoặc chép thông số bằng tay | anh đúc kết; đã chuyển vào 01 mục 3
- 2026-12-21 | Megasu Build Finish | Ốp gạch sàn | Xoay góc bắt đầu làm số viên cắt nhiều hơn | Dời điểm bắt đầu (origin), xem số viên, chọn chỗ ít nhất (sàn 1000x1000 dời 650 mm bớt 4 viên) | anh đúc kết; đã chuyển vào Megasu D8
- 2026-12-21 | SketchUp | Xóa phần tử trong group | Xóa phần tử cuối thì mất luôn group | Kiểm còn phần tử khác trước khi xóa | anh đúc kết; đã chuyển vào 01 mục 5
- 2026-12-21 | MCP | SketchUp khởi động lại | Kết nối MCP đứt, mất việc chưa lưu | Ctrl+S thường xuyên; nối lại MCP | anh đúc kết; đã chuyển vào 01 mục 4
- 2026-12-18 | Megasu 1.6.8, SU 2027 | Chọn Assembly để chạy theo đường | Chọn bằng group giả làm Assembly thì tụt về "Railing" | Dùng khóa `model:<persistent_id>` của group có từ điển PBFence | đã kiểm lại; đã chuyển vào Megasu D13
- 2026-12-18 | Megasu 1.6.8 | Smooth nhiều group | Chạy lệnh mà không thấy đổi | Phải Enter, gõ 30, Enter | đã kiểm lại; đã chuyển vào Megasu C6
- 2026-12-18 | Megasu 1.6.8 | Beam Along Path | Mặt cắt treo dưới đường dẫn, không cân giữa theo chiều cao | Đặt đường dẫn ở mặt TRÊN của thanh | đã kiểm lại; đã chuyển vào Megasu D14
- 2026-12-18 | Ruby | Mô hình tường căn hộ | Đo nhầm mặt tường (14018) vì cột nhô ra | Đo lại mặt tường bằng mặt thật (13998) trước khi dựng | đã kiểm lại; đã chuyển vào 01 mục 5
- 2026-12-18 | SketchUp 2027 | Làm hatch mặt cắt | Tạo vật liệu riêng làm "hatch" là sai | Hatch gắn vào vật liệu chuẩn bằng `material.hatch_pattern=` | đã kiểm lại; đã chuyển vào SketchUp D7
- 2026-12-18 | Quy trình | Việc nhiều bước trên file đang mở | SketchUp ngắt kết nối giữa chừng, không biết bản lưu có phần mới | Lưu file (Ctrl+S hoặc Backup) trước mỗi việc lớn, báo anh lưu | mới; đã chuyển vào 01 mục 4
