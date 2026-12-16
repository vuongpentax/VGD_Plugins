# Bàn giao VGD Render 0.20.0-beta.47 (cuộn chuột như D5), 15/12/2026

Nhánh `claude/vgd-render-dev` (chưa gộp main, không phát hành). Đóng gói từ `a286bc3`, CI run 49526052109 đạt.
Theo lời anh: "Bỏ Alt + cuộn".

## 1. Commit

1. `8932f95` test cuộn chuột như D5 (viết trước, lúc đó chạy sẽ hỏng).
2. `14c9442` code: bỏ Alt + cuộn; đang giữ W A S D / Q / E mà cuộn thì đổi tốc độ.
3. `b5381a5` số bản 0.20.0-beta.47, README, ghi chú CLAUDE.md.
4. `46b0d62` đồ thị mã (graphify).
5. `a286bc3` test: chuột phải + cuộn chờ dấu Tốc độ lần trước tự ẩn rồi mới đo.

## 2. Từng việc

1. **Bỏ Alt + cuộn** (D5 không có): giữ Alt mà cuộn thì vẫn tiến / lùi như cuộn thường, góc mở không đổi.
   Góc mở chỉnh ở ô Camera như trước.
2. **Đang đi mà cuộn thì đổi tốc độ**: đang giữ W, A, S, D, Q hoặc E mà lăn chuột thì đổi tốc độ (như giữ chuột phải
   mà lăn), có dấu "Tốc độ" giữa khung.
3. Bảng "Phím và chuột", chú thích khung render và thanh Tốc độ ghi lại theo cách mới.
4. Lỗi CI lần đầu: test chuột phải + cuộn đọc dấu Tốc độ còn sót từ test trước (lỗi của test, không phải code). Đã sửa
   test: chờ dấu cũ tự ẩn. Lần chạy kế, 2 test đo tốc độ khác trượt vì máy CI hôm đó chậm gần gấp đôi (dịch shader 79 giây
   thay vì 50); chạy lại cùng mã thì đạt hết.

## 3. Test

- Ruby: 21 bộ đạt hết. Node không giao diện: 11 bộ đạt hết.
- `tests/check_graphs.rb`, `tests/test_vgd_conventions.rb`: đạt.
- CI giao diện (Playwright, card đồ họa giả bằng CPU): `test_render_ui.cjs` 369 đạt, 0 lỗi.
- Test mới: Alt + cuộn không đổi góc mở và vẫn tiến / lùi; giữ W + cuộn lên tăng tốc độ, có dấu Tốc độ, góc mở không
  đổi; giữ Q + cuộn xuống giảm tốc độ.

## 4. Gói

- `VGD_Render_v0.20.0-beta.47_261215.rbz` (gửi kèm dạng `_rbz.zip`; giải nén ra .rbz rồi cài)
- SHA-256 `cca5a6813c31e8f2c7c56d1dca97422b1befb1af5831659f7621105a207f5499`, 3.088.140 byte, đóng từ `a286bc3`.
- Mã nguồn: `VGD_Render_src_0.20.0-beta.47_261215.zip`.

## 5. Đã xác minh

- Tự động: các test trên.
- Thủ công: không.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới 47). Cần thử nhất: giữ W rồi lăn chuột trong HtmlDialog trên
  Windows (bàn phím và chuột cùng lúc), chuột không có con lăn rời.

## 6. Thấy nhưng chưa làm

1. Phím còn lại của đợt A (Shift gấp 4, Alt đổi kiểu điều hướng, Z, L, I, F9 / F2 / F12): chưa làm, theo kế hoạch.
2. Đang làm tiếp beta.48: thanh tiến trình + Hủy cho mọi kiểu xuất, tăng tốc path tracing (theo lời anh).
