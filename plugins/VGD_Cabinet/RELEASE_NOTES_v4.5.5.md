# VGD Cabinet 4.5.5

- **Giao diện theo bộ theme chung của VGD:** phông Manrope; lần đầu mở theo chế độ sáng / tối của Windows (trước đây luôn mở bằng giao diện tối); nút đổi giao diện là một ký hiệu ☾ / ☀. Lựa chọn đã lưu trước đây được giữ nguyên.
- **Nút gạt chuẩn:** các ô bật / tắt (ví dụ "Tự xem trước khi đổi thông số", "Tự động chia cánh") đổi từ ô tick sang nút gạt 40 × 22, có hiệu ứng gạt. Cách dùng và các thông số không đổi.
- **Ẩn thanh cuộn dọc:** vẫn cuộn bằng con lăn chuột. **Khóa chuột phải và bôi chữ** trên nền hộp thoại (ô nhập vẫn có Sao chép / Dán).
- Chữ trên nút màu nhấn (ví dụ "Xem trước cập nhật") theo màu chuẩn của theme: tối trên giao diện tối.
- Gói RBZ thêm thư mục `vgd_cabinet/vgd-theme/` (28 file thay vì 22). Tên thư mục cài, menu, toolbar, dữ liệu trong model, preset và thư viện giữ nguyên.
- Trong repository, thư mục mã chạy đổi từ `cabinet_work/` sang `runtime/` và test, đóng gói từ `cabinet_dev/` sang `dev/` (giống các plugin khác). Không ảnh hưởng người dùng.

Kiểm tra: tự động. Test Cabinet (Ruby WASM, DOM, payload, giao diện, preview, mô tả, danh sách file đóng gói) và test theme mới (`dev/test_theme.cjs`, chạy bộ dựng HTML Ruby thật trong Chromium) đạt; đã thử phá code để chắc test bắt được lỗi. `dev/test_deploy.py` cần PowerShell trên Windows nên chưa chạy được. Chưa thử trong SketchUp thật: cần xem hộp thoại ở cả hai giao diện, độ mượt của nút gạt và phông Manrope trong HtmlDialog.
