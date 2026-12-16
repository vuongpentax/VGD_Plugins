# Bàn giao VGD Render 0.20.0-beta.53 (15/12/2026)

Việc: đợt A mục 3, bảng Hiệu ứng theo D5 2.9 (phần 1). Phần 2 (tự phơi sáng, lóa ống kính, lệch màu viền) để beta.54.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `72be27e` test viết trước: `dev/test_render_env.cjs` (cân bằng trắng, đổi nhiệt độ cũ, giới hạn mới), `dev/test_render_env.rb` (41 mức đổi khớp JS, mặc định mới), `dev/test_render_ui.cjs` (ô Phơi sáng ở tab Hiệu ứng, các ô chỉnh màu mới).
2. `88b49ef` code: `anim/render_env.js`, `core/render_env.rb`, `ui/render.js`, `dev/render_env_cases.json` (sinh lại), `CLAUDE.md`.
3. `0212b86` phiên bản 0.20.0-beta.53 (version.rb, README).
4. `6226986` đồ thị mã nguồn.
5. `9f3caef` sửa test giao diện: so số thực có sai số (code không đổi, xem mục 3).

## 2. Từng mục

1. **Phơi sáng ở tab Hiệu ứng** như D5: thẻ Phơi sáng nằm đầu tab. Ô ở bảng Camera giữ làm lối tắt; hai ô là một giá trị, đổi chỗ này chỗ kia đổi theo. Vẫn lưu theo Scene như beta.51.
2. **Vùng sáng** (-1 đến 1): âm kéo lại chi tiết chỗ cháy sáng, dương làm chỗ sáng sáng hơn. Chỉ tác động phần có độ sáng trên 0,4.
3. **Vùng tối** (-1 đến 1), đúng chiều D5: dương làm chỗ tối tối sâu hơn, âm làm thấy chi tiết chỗ tối nhưng ngả xám.
4. **Cân bằng trắng** theo độ K (2000 đến 12.000 K, bước 50, mặc định 6500 K là giữ nguyên) và **Tint** (-1 đến 1, dương ngả hồng tím, âm ngả xanh lá), thay ô Nhiệt độ màu -1 đến 1. Chiều như máy ảnh: K cao hơn 6500 thì ảnh ấm hơn, thấp hơn thì lạnh hơn. Độ sáng chung giữ nguyên.
5. **Model cũ:** model và Scene đã lưu "Nhiệt độ màu" cũ tự đổi sang độ K có tỉ lệ đỏ / xanh dương gần như cũ (lệch dưới 2%): -1 thành 4750 K, -0,5 thành 5500 K, 0,5 thành 7450 K, 1 thành 9650 K. Ruby và JS tính giống hệt (test so đủ 41 mức).
6. Nút **Về mặc định** đưa về 6500 K, còn lại 0. Hậu kỳ chỉ chạy khi có ô khác mặc định (như trước).

## 3. Test và số đo

- CI run 49582837355 (9f3caef): đạt cả hai job. Giao diện `test_render_ui.cjs` 420 đạt 0 lỗi (beta.52: 416).
- CI lần đầu (88b49ef, 6226986) lỗi 1 test: test so Vùng tối với đúng 0,3 nhưng giá trị làm tròn theo bước là 0.30000000000000004 (cách làm tròn có từ trước, Ruby cũng ra vậy). Em sửa test cho so có sai số, không đổi code.
- Trên máy làm việc: mọi test Ruby (`test_render_env.rb` 69 đạt), test Node (`test_render_env.cjs` 79 đạt), `test_compat.cjs`, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
- Không có số đo tốc độ: lượt chỉnh màu thêm vài phép tính mỗi điểm ảnh, không đáng kể.

## 4. File cài

- `VGD_Render_v0.20.0-beta.53_261215.rbz` (đóng từ 9f3caef), SHA-256 `2d1c12d79a23760e45fd38801164d3612284643c72d298fb973c96e696919f93`, 3.110.294 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.53_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.53_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test ở mục 3 (SketchUp giả lập, Chromium trên CI).
- Thủ công: chưa.
- Chưa xác minh: màu ra trên SketchUp thật có vừa mắt không (độ mạnh của Vùng sáng / Vùng tối em tự chọn, D5 không công bố công thức); beta.28 đến 53 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Kế tiếp (beta.54): Tự phơi sáng (khi xuất từng mảnh phải dùng chung một mức), lóa ống kính, lệch màu viền; lóa cầu vồng quanh mặt trời nếu còn sức.
2. Sau đó: phím còn lại của đợt A, tiêu cự mm, tầm mắt.
3. Test "quay view khi đồng bộ (chất lượng Cao, có AO)" vẫn phụ thuộc tốc độ máy CI, chưa sửa.
