# Dựng hình nhiều món (tủ, nội thất, công trình)
> Dùng khi: dựng tủ, nội thất, công trình nhiều món

## Trước khi dựng
1. Xem hết ghi chú, ảnh, comment và phần đang có trong model rồi mới hỏi. Còn thiếu thì hỏi gọn một lần:
   - Tủ, kệ: rộng, sâu, cao; số khoang, cánh, ngăn kéo; ván dày bao nhiêu; cánh trùm hay lọt.
   - Nhà: cao từng tầng (mỗi công trình mỗi khác, không tự lấy số mẫu), kích thước lô, loại nhà.
2. Việc lớn thì viết phương án ngắn, có số, chờ người dùng đồng ý.
3. Đo lại bằng mặt thật trong model. Cột nhô ra làm đo nhầm mặt tường.
4. Đang mở sửa nhóm thì thoát ra trước khi dựng món ở ngoài: `Sketchup.active_model.active_path = nil`.

## Dựng
1. Tấm ván, tường, sàn, khối hộp: dùng `build`, gom cả món vào một lần, đặt `nhom` là tên món (Tủ áo). Tính hết toạ độ trước, theo mép ngoài, rồi mới gọi.
2. Món giống nhau (đợt, chân, cánh): một `ten`, nhiều điểm `o`.
3. Hình khác hộp (vát, bo, khoét, sweep) thì dùng `run_ruby`:
   - Vẽ mặt, kiểm chiều (`face.reverse! if face.normal.z < 0`) rồi mới `pushpull`, để không đùn ngược.
   - Khoét hốc: vẽ mặt đúng trên mặt tấm rồi đùn vào. Xong phải nhìn thấy hốc trong ảnh; khối kín không có nghĩa là đã khoét.
   - Sau khi hợp, trừ khối: xoá cạnh thừa giữa hai mặt đồng phẳng, kiểm khối còn kín.
   - "Bán kính R, 1 segment" là vát cạnh R, không phải bo cong.
   - Người dùng đặt sẵn khối làm dao: cắt đúng vị trí, đúng cỡ, cho mọi khối cùng tên.
4. Mã cộng dồn (dời thêm vài mm) phải có chốt để chạy lần hai không dời tiếp. Lọc không ra món nào thì `raise`, đừng im lặng.
5. Phụ kiện liên kết nằm âm trong ván, không lộ ra mặt ngoài.

## Sửa
1. Sửa trên vật đang có. Không xoá rồi vẽ lại, không explode.
2. Dời một món thì sửa hết phần gắn với nó: lỗ, rãnh, phụ kiện, bản thể hiện khác.
3. Component có nhiều bản: sửa bên trong là đổi mọi bản. Chỉ đổi một bản thì `make_unique` trước.
4. Xoá phần tử cuối cùng trong nhóm thì nhóm cũng mất theo.
5. Đối tượng tham số của plugin khác (có từ điển thuộc tính riêng, ví dụ Megasu có `PBFence`, ván của plugin tủ): không push pull, scale, explode hay sửa bằng Ruby, vì mất thông số. Nhờ người dùng sửa bằng chính plugin đó. Ctrl+Z có thể không bỏ được đối tượng Megasu.

## Kiểm trước khi báo xong
1. `measure` với `chong`: các tấm chạm mặt nhau, không hở, không lấn. Được chồng: hậu tủ với hông, nóc, đáy; khối khác tag để thể hiện phương án.
2. `measure` đúng số đo đã hứa, khối kín.
3. Một ảnh `screenshot` là đủ, trừ khi có khoét, cắt.
4. Nhiều món giống nhau: làm xong và kiểm một món rồi mới làm tiếp.
5. Nói rõ số nào là tự chọn, phần nào chưa kiểm.
