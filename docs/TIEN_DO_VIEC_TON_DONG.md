# Việc tồn đọng: đã xong và còn mở

Ghi để phiên sau không làm trùng. Việc xong thì ghi ngày, commit hoặc cách kiểm; việc còn mở ghi lý do. Danh sách tác vụ trong phiên Claude không lưu qua phiên, nên bản này là nơi giữ.

## Đã xong (không làm lại)

| Việc | Ngày | Bằng chứng |
|---|---|---|
| Công cụ vẽ móng tự do của VGD Structure (móng đơn, móng băng) | đã vào `main` (PR #38, commit 6177ce2) | `ruby dev/run_tests.rb` đạt (đặt `LC_ALL=C.UTF-8`), `node dev/test_ui.cjs` đạt |
| Theme chung và chuẩn điều khiển cho 13 plugin | 04/12/2026 | commit 8eaffe0 đến b720e18; `shared/HUONG_DAN_THEME.md` mục 4, 5, 9 |
| Cabinet: màu riêng theo theme, khóa chuột phải | 04/12/2026 | 3 dòng màu là token theo theme (chấp nhận); khóa chuột phải kiểm ở `plugins/VGD_Cabinet/dev/test_theme.cjs` (Cabinet dựng HTML bằng Ruby nên không nằm trong `tests/test_theme_locks.cjs`) |
| Test Ruby của Structure / BIM "lỗi" | 04/12/2026 | Không phải lỗi mã: do môi trường không đặt UTF-8. Chạy với `LC_ALL=C.UTF-8` thì đạt hết |
| Ghi chú phát hành BIM thiếu dòng beta.3 | 04/12/2026 | `plugins/VGD_BIM/RELEASE_NOTES_v1.1.2.md` |
| Chép việc còn lại từ 3 nhánh `claude/vgd-{cabinet-draw,library,package}-standards` sang nhánh làm việc | 04/12/2026 | Test mới `plugins/VGD_Library/dev/test_pixels.rb`, `plugins/VGD_Package/test/test_scan.rb`, sửa nhỏ giữ hành vi (`pixels.rb`, `asset.rb`, `compatibility.rb`), README Cabinet Draw (ghi lệch `native_smoke.rb`). Bỏ commit ghi tiến độ HANDOFF của Library (xung đột, chỉ là ghi chú). Chủ dự án đã xóa ba nhánh đó (04/12/2026) |
| Rà thứ tự vẽ mặt bằng Structure | 04/12/2026 | Vách kính từng bị dầm che, nay vẽ phủ lên dầm (0.30.0-beta.13); test thứ tự vẽ trong `dev/test_ui.cjs` |

## Còn mở

- **Rà mặt bằng Structure so với model trong SketchUp thật:** chỉ đã rà bằng giả lập (Chromium). Lệch giữa hình mặt bằng và hình dựng thật chỉ thấy được trong SketchUp.
- **Library, biến `--vgd-tile` chưa được định nghĩa** (có từ trước): một số nền đang trong suốt. Chưa sửa vì sẽ đổi giao diện; chờ chủ dự án quyết định có định nghĩa hay không.
- **BIM, mục menu chuột phải (sao chép, loại trừ tag):** chưa rõ yêu cầu cụ thể, chờ chủ dự án nói rõ.
- **Transform:** nhắc đồ thị cũ (2 file sửa nội dung, không đổi tên hàm hay lớp); chỉ cập nhật khi đổi cấu trúc.
- **Mọi beta chưa phát hành:** gửi RBZ và làm theo quy trình phát hành khi chủ dự án báo.
- **Chưa xác minh trong SketchUp thật:** độ mượt nút gạt, hiển thị trong `UI::HtmlDialog`, `dev/test_deploy.py` của Dim (cần Windows).
