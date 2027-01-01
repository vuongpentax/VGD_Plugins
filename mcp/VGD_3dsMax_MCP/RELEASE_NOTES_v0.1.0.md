# VGD 3dsMax MCP 0.1.0

Bản đầu: cho Claude Code và app Claude trên cùng máy xem, dựng, sửa cảnh 3ds Max 2022 trở lên.

beta.3:
- Sửa: `screenshot` với `goc` báo lỗi `zoomext`; giờ phóng đúng khung nhìn đang mở, không đụng ba khung kia.
- Sửa: id trong `scene_info` là loại số khác với số `modify` tra, nên báo "không có món id". Giờ hai bên cùng một loại.
- Lỗi MAXScript kèm số dòng và đoạn mã quanh chỗ sai. Chữ in bằng `print`, `format` về tới Claude.
- `run_maxscript`: chạy tệp `.ms` có sẵn (`tep`, `tham_so`); tự dừng khi quá 120 giây, máy gần hết RAM, thêm hơn 5 triệu mặt, hoặc người dùng bấm Dừng trong bong bóng.
- `scene_info`: số mặt, số đỉnh, món nặng nhất, RAM, chồng modifier của từng món.
- `screenshot`: phóng tới món, tô bóng kèm cạnh lưới, khung dây, render thử, lấy ảnh render gần nhất.
- `build`: dựng lưới từ danh sách đỉnh và mặt. `modify`: thêm, sửa, bỏ modifier.
- `macro`: tìm và chạy macroscript đã cài.
- Chưa thử trên 3ds Max thật.

beta.2:
- Có khung VGD AI Chat áp mép vùng nhìn, mở ở menu VGD (cài bằng gói VGD AI Chat).
- `undo_last` đếm đúng nhiều lần sửa liền nhau, để khung chat lùi được cả lượt.

beta.1:
- Xem cảnh, dựng khối hộp, sửa món, chạy MAXScript, chụp khung nhìn, hoàn tác lần sửa của chính Claude.
- Ba mức quyền, mặc định hỏi trước mỗi lần sửa. Lưu, xoá, ghi file luôn hỏi trong 3ds Max.
- Sao lưu cảnh trước mỗi đợt sửa.
- Chưa thử trên 3ds Max thật.
