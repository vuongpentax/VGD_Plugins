# Bàn giao VGD Render 0.20.0-beta.52 (15/12/2026)

Việc: anh trả lời câu hỏi mở file .skp khác khi đang ở Render: **"Chờ anh bấm Nhập"**. Bản ni không tự đọc file mới nữa.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `4d081ba` test viết trước: `dev/test_render_queue.rb` (thay 3 kiểm tra cũ "đọc lại cả model mới" bằng 8 kiểm tra mới), 5 kiểm tra giao diện trong `dev/test_render_ui.cjs`.
2. `75e6773` Ruby (`Dialog#check_model_switch`) và giao diện (`render.js` `waitForImport`).
3. `7903ad0` phiên bản 0.20.0-beta.52 (version.rb, README, CLAUDE.md).
4. `ff5c19e` đồ thị mã nguồn.

## 2. Từng mục

1. **Không tự đọc file mới:** khung render đã có model của file cũ mà mở file khác (hay tạo file mới) thì Ruby thôi theo dõi file cũ, không đọc file mới. Lần đọc sau là đọc đủ.
2. **Màn chờ:** khung bỏ model, đèn, vùng rải, đối tượng đang chọn của file cũ (sửa tiếp sẽ ghi nhầm vào file mới), hiện "SketchUp vừa mở file khác. Bấm Nhập model để đọc file này." kèm nút **Nhập model**. Nút Nhập model trên thanh trên và nút Đồng bộ trên toolbar SketchUp cũng đọc được.
3. **Bảng chuyển sang file mới ngay:** Góc nhìn, Môi trường, Vật liệu gửi của file mới, nên sửa môi trường hay vật liệu trong lúc chờ không ghi thiết lập của file cũ vào file mới. Hàng chờ đổi theo file như từ beta.43.
4. Trong lúc chờ, LiveSync không tự đọc.
5. **Đang ở Sơ đồ lắp ráp** mà mở file khác: khung cũng bỏ model cũ; bật lại Render thì tự đọc file mới như lần mở đầu (giống trước, vì bật Render là anh muốn xem).

## 3. Test và số đo

- CI run 49574436161 (7903ad0) và 49574491281 (ff5c19e): đạt cả hai job. Ruby: mọi test đạt, `test_render_queue.rb` 36/36. Giao diện: `test_render_ui.cjs` 416 đạt 0 lỗi (beta.51: 411), `test_ui.cjs` đạt.
- Trên máy làm việc: mọi test Ruby, test Node không cần trình duyệt, `test_compat.cjs`, `tests/test_vgd_conventions.rb`, `tests/check_graphs.rb` đều đạt.
- Không có số đo tốc độ (việc này không đổi tốc độ đọc).

## 4. File cài

- `VGD_Render_v0.20.0-beta.52_261215.rbz` (đóng từ ff5c19e), SHA-256 `a82c95205054fd3ed3fbf71dd1ab369b7bc8e12077385af9d74000529cead98a`, 3.107.931 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.52_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.52_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test ở mục 3 (SketchUp giả lập, Chromium trên CI).
- Thủ công: chưa.
- Chưa xác minh: chạy trong SketchUp thật (SketchUp trên Windows báo mở file qua AppObserver đúng như giả lập hay không). beta.28 đến 52 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Trong lúc chờ, vài thao tác trên khung tự đọc file mới vì chính thao tác đó cần model mới: Ghi vào vật liệu SketchUp, thêm / xóa đèn, vùng rải, mô hình thư viện. Đây là việc anh chủ động bấm nên em để nguyên.
2. Test "quay view khi đồng bộ (chất lượng Cao, có AO): vẽ nhẹ trong lúc quay" phụ thuộc tốc độ máy CI (một lần lỗi ở beta.50), chưa sửa.
3. Kế tiếp đợt A: bảng hậu kỳ theo D5 2.9 (phơi sáng sang Hậu kỳ, tự phơi sáng, Vùng sáng / Vùng tối, cân bằng trắng K + Tint, lóa ống kính, quang sai màu), phím còn lại, tiêu cự mm, nghiêng, tầm mắt.
