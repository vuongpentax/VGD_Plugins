# Bàn giao VGD Render 0.20.0-beta.46 (chuột như D5), 15/12/2026

Nhánh `claude/vgd-render-dev` (chưa gộp main, không phát hành). Đầu nhánh `32fe5fb`, CI run 49496984492 đạt.
Theo lời anh: "Theo D5"; "thêm cái là dupclick chuột trái là zoom lại đối tượng nhé"; "phím Q em giữ như cũ".

## 1. Commit

1. `298dcbd` test chuột như D5 (viết trước, lúc đó chạy sẽ hỏng).
2. `6f0d94d` code chuột như D5 và bấm đúp phóng tới vật.
3. `aa5ba37` số bản 0.20.0-beta.46, README, ghi chú CLAUDE.md.
4. `d3d8314` đồ thị mã (graphify).
5. `c1ba255` test: Alt + cuộn không hiện dấu Tốc độ; Vừa khung lại sau test bấm đúp.
6. `32fe5fb` sửa: dấu Tốc độ chỉ hiện khi tốc độ thật sự đổi.

## 2. Từng việc

1. **Kéo chuột trái**: xoay quanh điểm dưới con trỏ. Bấm không kéo (nhích dưới 5 điểm ảnh) vẫn là chọn vật liệu /
   đối tượng như cũ.
2. **Giữ con lăn kéo**: dời camera, giữ hướng nhìn (chuột giữa không còn xoay).
3. **Alt + cuộn**: phóng to / thu nhỏ bằng góc mở (mỗi nấc 1,1 lần, 15-120°), camera đứng yên.
4. **Bấm đúp chuột trái lên vật**: camera giữ hướng nhìn, tới vừa đủ để cả group / component ngoài cùng nằm gọn giữa
   khung (mặt rời: phần bấm trúng; vùng rải: cả vùng). Bấm chỗ trống không làm gì; tắt khi Đi bộ, đặt đèn, đặt mô hình.
5. Giữ nguyên: chuột phải nhìn quanh, chuột phải + cuộn đổi tốc độ, W A S D, Q xuống / E lên, Shift, Space, F8 / P.
6. Lỗi CI lần 1 tìm ra: đổi góc mở (Alt + cuộn, ô FOV, phơi sáng...) cũng hiện dấu "Tốc độ" giữa khung. Đã sửa:
   dấu chỉ hiện khi tốc độ đổi.
7. Bảng "Phím và chuột" và chú thích khung render ghi lại theo cách mới.
8. Kế hoạch: gạch địa hình theo quy tắc mới của anh, ghi quy tắc ở đầu file; thêm mục 6b từ file tham khảo D5 3.1.

## 3. Test

- Ruby: 21 bộ đạt hết (test_render_* , test_reload 39, test_scene 40...). Node không giao diện: 11 bộ đạt hết.
- `tests/check_graphs.rb`, `tests/test_vgd_conventions.rb`: đạt.
- CI giao diện (Playwright, card đồ họa giả bằng CPU): `test_render_ui.cjs` 369 đạt, 0 lỗi (beta.45 là 362); các bộ
  khác đạt hết.
- Test mới: kéo trái xoay; nhích nhẹ không xoay; con lăn dời giữ hướng; Alt + cuộn đổi góc mở lên và xuống;
  Alt + cuộn không hiện dấu Tốc độ; bấm đúp vừa khung đối tượng (tâm, khoảng cách theo góc mở, giữ hướng);
  bấm đúp chỗ trống đứng yên.

## 4. Gói

- `VGD_Render_v0.20.0-beta.46_261215.rbz` (gửi kèm dạng `_rbz.zip`; giải nén ra .rbz rồi cài)
- SHA-256 `99a6d702c086cc9418514a0a02f3ca251b5aac043969ed9430252aa248ef02e1`, 3.088.102 byte, đóng từ `32fe5fb`.
- Mã nguồn: `VGD_Render_src_0.20.0-beta.46_261215.zip`.

## 5. Đã xác minh

- Tự động: các test trên.
- Thủ công: không.
- Chưa xác minh: chưa thử trong SketchUp thật (beta.28 tới 46). Cần thử nhất: Alt + cuộn trong HtmlDialog trên
  Windows (Alt có thể gọi menu SketchUp), bấm đúp trên model lớn, chuột giữa dời trên chuột không có nút giữa rời.

## 6. Thấy nhưng chưa làm

1. Chế độ Sơ đồ lắp ráp vẫn dùng chuột kiểu SketchUp (ngoài phạm vi).
2. Phần phím còn lại của đợt A (Shift gấp 4, Alt đổi kiểu điều hướng, Z, L, I, lăn chuột khi đang đi đổi tốc độ,
   F9 / F2 / F12...): chưa làm, ghi trong kế hoạch mục 6 và 6b.
3. Bấm đúp ở chế độ Đi bộ không phóng (để khỏi bay khỏi mặt sàn); D5 làm gì ở chế độ này chưa rõ.
