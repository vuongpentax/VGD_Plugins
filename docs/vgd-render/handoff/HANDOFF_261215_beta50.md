# Bàn giao VGD Render 0.20.0-beta.50 (15/12/2026)

Việc: anh hỏi bật Render có quét cả file không, rồi muốn có **màn hình chờ logo VGD, thanh tiến trình và nút Hủy** khi đọc model. Làm sau beta.49, trước đợt A.

## 1. Commit (nhánh `claude/vgd-render-dev`, chưa gộp main)

1. `97fb346` test viết trước: `dev/test_render_progress.rb` (23 kiểm tra) + 7 kiểm tra giao diện trong `dev/test_render_ui.cjs`, thêm test mới vào CI.
2. `fd277df` Ruby: `ModelExport::Job` đọc từng lượt, `Dialog` hẹn giờ từng lượt, báo tiến trình, `render_cancel`.
3. `f652e70` giao diện: màn chờ logo VGD, thanh tiến trình, thời gian, nút Hủy, nút Đọc lại.
4. `ed64264` phiên bản 0.20.0-beta.50 (version.rb, README, CLAUDE.md).
5. `d5add2a` đồ thị mã nguồn.

## 2. Từng mục

1. **Đọc từng lượt:** trước đây bật Render đọc cả model một mạch trên luồng chính, file nặng thì SketchUp đứng hình tới khi xong. Nay mỗi lượt đọc 0,05 giây rồi nhường SketchUp (`UI.start_timer`), giữa các lượt hộp thoại vẽ màn chờ và nhận nút Hủy. Đọc theo ngăn xếp thay cho đệ quy, đúng thứ tự cũ nên GLB ra giống từng byte. Không dùng Fiber (mã gốc SketchUp chạy trên ngăn xếp nhỏ của Fiber dễ làm SketchUp thoát).
2. **Tiến trình:** trước khi đọc, đếm số mặt cần đọc (mỗi định nghĩa một phần việc, bỏ phần khung render đã có khi cập nhật LiveSync) để tính phần trăm. Thanh tiến trình: đọc 0 đến 85%, nhận 90%, dựng khung 97%. Có "Đã chạy X giây · còn khoảng Y giây".
3. **Màn chờ:** logo VGD của plugin (tự đổi theo giao diện sáng / tối), chữ, thanh tiến trình, thời gian, nút Hủy. Đọc đủ (bật Render, Nhập model, đổi file) hiện ngay; cập nhật LiveSync nhỏ vẫn chỉ hiện chữ "Đang cập nhật", đọc lâu hơn 0,5 giây mới hiện màn chờ.
4. **Hủy:** dừng đọc, bỏ hết phần đã đọc, model SketchUp không đổi. Có model rồi thì khung giữ model đang xem và báo bấm Nhập model / Đồng bộ để đọc lại; lần đầu chưa có model thì hiện nút **Đọc lại model**. Hủy lúc đã gửi xong (khung đang nhận / dựng) thì khung bỏ model mới. Sau Hủy, LiveSync không tự đọc lại cả file khi sửa model.
5. Đóng cửa sổ giữa lúc đọc: dừng hẳn. Lỗi giữa chừng (vd. xóa đối tượng lúc đang đọc): báo lỗi, lần sau đọc đủ. Đang đọc thì "Tải lại code" vẫn bị chặn như trước.

## 3. Test và số đo

- CI run 49559438739 (commit ed64264): đạt cả hai job. Ruby: mọi test đạt, có `test_render_progress.rb` 23/23. Giao diện: `test_render_ui.cjs` 390 đạt 0 lỗi, `test_ui.cjs` 862 đạt. CI trên f652e70 (run 49556767604) cũng đạt.
- Đo trên máy ảo, model giả lập 156 nghìn tam giác (60 nghìn mặt rời + 3000 component × 2 bản), chạy bản cũ và mới **trong cùng một lần chạy**, 7-9 lần, lấy trung vị:
  - Chỉ đọc, một mạch: cũ 1394 / mới 1378 ms (mặt rời); 645 / 658 ms (component); 2216 / 2165 ms (cả hai). Ngang nhau, GLB giống từng byte.
  - Đọc + ghi GLB: cũ đọc một mạch 2547 ms, mới đọc từng lượt 2690 ms (+6%, gồm cả lượt đếm mặt). 41 lượt, 95% lượt ≤ 55 ms, lượt dài nhất 100 ms (lúc đó SketchUp đứng tối đa ~0,1 giây thay vì ~2,5 giây).
- Máy ảo đo dao động ±10%, chỉ để so tương đối.

## 4. File cài

- `VGD_Render_v0.20.0-beta.50_261215.rbz` (đóng từ ed64264), SHA-256 `50ca587995e8913a9732d4ed94bee4f483ca763a14cdf221b55d36ce73e15504`, 3.099.218 byte. Bản bọc zip: `VGD_Render_v0.20.0-beta.50_261215_rbz.zip`. Mã nguồn: `VGD_Render_src_0.20.0-beta.50_261215.zip`.

## 5. Đã xác minh / chưa

- Tự động: các test Ruby (SketchUp giả lập) và giao diện (Chromium trên CI) ở trên.
- Thủ công: chưa.
- Chưa xác minh: chạy trong SketchUp thật. Thời gian chờ giữa các lượt hẹn giờ của SketchUp (mỗi lượt có thể thêm vài ms đến ~16 ms, 41 lượt có thể thêm khoảng 0,1 đến 0,7 giây) và việc hộp thoại vẽ kịp màn chờ giữa các lượt chỉ đo được trên máy thật. beta.28 đến 50 đều chưa thử SketchUp thật.

## 6. Thấy nhưng chưa làm

1. Đổi sang file khác lúc đang bật Render vẫn tự đọc file mới (giờ có màn chờ và Hủy được). Nếu anh muốn đổi file thì không tự đọc, chờ bấm Nhập model, em làm thêm được.
2. Đọc lại sau khi Hủy luôn là đọc đủ (vì phần đã đọc bị bỏ).
3. Kế tiếp theo kế hoạch: đợt A (Scene lưu môi trường + hậu kỳ, bảng hậu kỳ theo D5 2.9, phím còn lại).
