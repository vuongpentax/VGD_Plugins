GridCraft làm bảng tính (grid_)
- Bảng khối lượng: lấy số bằng công cụ của phần mềm đang có hình, ghi vào ô bằng grid_write, cộng bằng công thức =SUM(...) để người dùng sửa tiếp được, rồi đọc lại bằng grid_read trước khi báo.
- grid_write trả về converted: xem có mã nào bị hiểu thành số hay ngày không (01.02, 1/2), có thì ghi lại với chu.
