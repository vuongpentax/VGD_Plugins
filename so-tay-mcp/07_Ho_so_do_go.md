---
ten: Ho so do go (HSDG)
ap_dung_cho: ho so do go, shop drawing tu ke, tu model SketchUp tung mon sang trang LayOut
nguon: so kinh nghiem HSDG anh gui ngay 2026-12-24, rut tu mot bo ho so da lam xong va duoc duyet
doc_khi: lam trang LayOut cho mot mon do go; sua cau tao mon; doi mat bang bo tri vat dung; xuat PDF bo ho so do go
file_lien_quan: [00_Muc_luc.md, 02_Cach_ve.md, 04_Ket_noi_MCP.md, 05_Rut_kinh_nghiem.md, 06_Cach_lam_viec_va_chay_code.md, LayOut/LayOut_API.md, SketchUp/SketchUp_Cong_cu.md]
---

# Hồ sơ đồ gỗ (HSDG): kinh nghiệm triển khai (cập nhật 24/12/2026)

Sổ ni chỉ ghi phần **riêng của hồ sơ đồ gỗ**. Quy tắc chung khi dựng, dàn trang: `05_Rut_kinh_nghiem.md`. Cách chạy mã, mã mẫu: `06_Cach_lam_viec_va_chay_code.md`. Dựng tủ bằng ZSU: `02_Cach_ve.md` mục 40 tới 42.

Nhãn: **[CT]** đã chạy trên máy anh. **[Chưa thử]** là suy ra, cần thử trước khi tin. Dòng không có nhãn là sổ gốc không ghi nhãn.

Các mã `tao_scene_mon.rb`, `hatch_xam.rb`, `dung_trang_mon.rb` nhắc ở dưới **không nằm trong bộ sổ tay**; chúng nằm trong skill `trien-khai-hsdg` của anh.

## 1. Người dùng đã sửa chi, lần sau làm đúng ngay

| Lần đầu làm | Người dùng muốn |
|---|---|
| Hai phối cảnh nhìn cùng một hướng | Phối cảnh bỏ cánh nhìn từ phía còn lại, để thấy bên kia |
| Mặt cắt tô đen hoặc theo màu của style | Xám, làm bằng hatch của SketchUp 2027 gán cho đối tượng (mục 5) |
| Giữ nguyên đợt tủ như model | Chia đợt đều nhau, khoang trong mức người dùng cho |
| Để hậu tủ hở một bên | Sửa giống bên đã đúng |
| Khung bao là khối đặc | Xương ván bên trong, ván ốp ngoài, mặt ngoài giữ như thiết kế |
| Xương tô màu khác để phân biệt | Xương cùng màu với ván ốp |
| Nệm, gối đâm vào trụ | Dời ra cho khỏi cấn |
| Mặt bằng tổng để ảnh cũ sau khi món đã đổi | Thay ảnh mới, đúng tỉ lệ khung cũ, nhãn không lệch (mục 7) |

## 2. Thứ tự đỡ làm lại

Thứ tự chung của một bộ bản vẽ: `06_Cach_lam_viec_va_chay_code.md` mục A2. Riêng hồ sơ đồ gỗ:

1. Soát cấu tạo và chốt với người dùng **trước** khi đo kích thước lên trang. Đổi cấu tạo sau là phải sửa cả scene, mặt cắt, kích thước và cập nhật LayOut.
2. Làm xong hết scene rồi mới nhờ lưu model một lần.
3. Trang món xong thì xem lại mặt bằng tổng: ảnh, chấm, mã món.
4. PDF làm sau cùng.

## 3. Model

1. Nhân bản tủ bằng lệnh kéo giãn của plugin có thể dựng lại tủ với chi tiết sai. So kết quả với tủ gốc; sai thì chép tủ gốc và dời đúng nhóm điểm cần đổi. [CT]
2. Đổi khối đặc thành xương và ván: giữ khối cũ trên tag ẩn để so mặt ngoài. Mỗi tấm một group có tên, kiểm khối kín và kiểm chồng lấn từng cặp. [CT]
3. Mối ghép giữa các tấm hiện thành nét thừa trên mặt đứng: đưa các cạnh đó vào tag nét ẩn (`05_Rut_kinh_nghiem.md` mục 6.1). [CT]
4. Vật liệu tạm tự thêm để phân biệt thì xoá khi xong.
5. Model tổng của người dùng đang có sửa chưa lưu: chỉ đọc và xuất ảnh, không lưu hộ.

## 4. Scene và mặt cắt

1. Pháp tuyến mặt cắt phải **cùng hướng nhìn**. Ngược lại thì hình cắt mất nhầm nửa. [CT]
2. Đặt ẩn hiện tag cho từng scene, không đặt thì scene lấy theo trạng thái của scene trước (`06_Cach_lam_viec_va_chay_code.md` mục B4). [CT]
3. Đồ rời (nệm, gối) ẩn ở mặt cắt dọc, mặt cắt ngang và phối cảnh bỏ cánh; hiện ở mặt đứng, mặt bằng và phối cảnh chính. Skill `trien-khai-hsdg` đang ẩn ở A-A, C-C và phối cảnh bỏ cánh; B-B vẫn để hiện.
4. Chọn vị trí mặt cắt sao cho ký hiệu cắt không đè chữ kích thước nằm giữa hình.
5. Mặt đứng, mặt bên, mặt bằng, mặt cắt đều chiếu song song.

## 5. Hatch xám cho mặt cắt

Có ba chỗ gán hatch, đừng lẫn:

| Gán cho | Ra chi trong LayOut | Dùng khi |
|---|---|---|
| **Mặt cắt** (section plane) | Vẫn ra màu tối [CT] | Không dùng |
| **Vật liệu** | Mỗi vật liệu một mẫu hatch, theo vật liệu của cả group [CT] | Mặc định cho bản vẽ cần phân biệt vật liệu (`05_Rut_kinh_nghiem.md` mục 7, `SketchUp/SketchUp_Cong_cu.md` D7) |
| **Từng group, component** | Đúng một màu xám [CT] | Hồ sơ đồ gỗ |

1. Màu tô mặt cắt trong style không lưu được bằng API. [CT]
2. Ảnh xem trước và file xuất bằng API **không có hatch**. Muốn biết màu thật thì nhìn trong cửa sổ LayOut hoặc xuất từ cửa sổ đó. [CT]
3. Thêm tấm mới thì chạy lại hatch, vì tấm mới chưa có.

## 6. LayOut bằng API

Đơn vị inch, gốc trên trái, `model_to_paper_point`, `start_page` đếm từ 0: xem `LayOut/LayOut_API.md` mục 2. Thêm cho hồ sơ đồ gỗ:

1. Kiểu chữ, kích thước, ký hiệu cắt: gán `style` lấy từ đối tượng trên trang đã duyệt. [CT]
2. Các trang có thể dùng cỡ nhãn khác nhau. Chỉ rõ nhãn mẫu, đừng lấy nhãn đầu tiên trong file. [CT]
3. Kích thước: tắt `auto_scale`, đặt `scale` theo tỉ lệ hình, đường gióng hở 1 mm. Điểm đo lấy bằng `model_to_paper_point`. [CT]
4. Mã món trên mặt bằng có thể là chữ tự động: tìm bằng `display_text(trang)`; tìm bằng `plain_text` sẽ không thấy. [CT]
5. Mã món thêm bằng API không có nền trắng sẵn: đặt `solid_filled` và màu trắng. [CT]
6. Tên file hiện trong khung tên ở mục tên công trình, nên ảnh xem trước của file nháp ghi tên nháp. Không phải lỗi; chép về đúng tên là hết. [CT]
7. Sau mỗi lần sửa, so tên và số đối tượng của **mọi trang khác** với bản trước. Phải y nguyên. [CT]

## 7. Thay ảnh mặt bằng

1. Ảnh mới cùng scene, cùng camera, cùng tỉ lệ ngang trên dọc với ảnh cũ. [CT]
2. Đo khung vẽ gốc của ảnh cũ (`drawing_bounds`) và khung cắt, rồi đặt ảnh mới vào đúng hai khung đó, đúng thứ tự lớp. [CT]
3. Chồng ảnh mới lên ảnh cũ so góc tường. Lệch thì sửa ảnh, không dời nhãn.
4. Món đổi chỗ thì chấm của nó có thể trỏ vào chỗ trống. Soát từng chấm.

## 8. Cửa sổ, lưu, chép đè

1. LayOut đang mở giữ bản riêng trong bộ nhớ, sửa file trên đĩa lúc đó sẽ bị lưu đè mất. Luôn báo trước rồi đóng tab (`05_Rut_kinh_nghiem.md` mục 10.1). [CT]
2. Mở lại sau khi sửa: model hay bị báo Out of Date. Vào Document Setup > References, Update đúng dòng `.skp` vừa đổi, rồi lưu. [CT] Lưu theo quy tắc chung: nhắc anh, chỉ tự lưu khi được phép (`04_Ket_noi_MCP.md` mục 6.4).
3. Nhiều cửa sổ SketchUp cùng mở: chọn cửa sổ theo số tiến trình, và script nào cũng kiểm tên file ở dòng đầu.
4. Hộp thoại Export giữ thư mục của lần xuất trước, có thể là công trình khác. Gõ lại **đường dẫn đầy đủ**: bấm ô tên, Ctrl+A, rồi gõ. [CT]
5. Thoát cửa sổ SketchUp tự mở: lưu là lệnh cuối cùng. Đổi scene sau khi lưu là model lại bị coi là đã sửa, cửa sổ kẹt ở hộp hỏi lưu. [CT]
6. **Tên file:** bộ hồ sơ giữ nguyên tên file LayOut vì tên đó hiện trong khung tên (mục 6.6): sao lưu, kiểm bản thật chưa bị sửa, rồi chép đè (`06_Cach_lam_viec_va_chay_code.md` mục B9). File khác mà người dùng đã chỉnh tay thì lưu thành phiên bản kế tiếp (`05_Rut_kinh_nghiem.md` mục 10).

## 9. Xuất và gửi

1. Trang có hatch: xuất từ cửa sổ LayOut (mục 5). PNG có nền trong suốt, đổ nền trắng trước khi gửi (`06_Cach_lam_viec_va_chay_code.md` mục B8). [CT]
2. PDF chừng 45 trang xuất từ cửa sổ mất hơn một phút. File hiện 0 byte trong lúc xuất: chờ tới khi có dung lượng rồi mới kiểm. [CT]
3. Đếm trang bằng bộ đọc PDF của Windows (`pdf_ra_anh.ps1`, `06_Cach_lam_viec_va_chay_code.md` mục B7). Tìm chữ `/Type /Page` trong file sẽ ra 0 vì nội dung bị nén. [CT]
4. Trình duyệt tích hợp chỉ tải lên file tới 10 MB. Nặng hơn thì gửi link Drive. [CT]
5. Người dùng đọc bằng giọng nói nên tên có thể bị ghi sai. Đối chiếu với tên thật trong danh sách; chỉ một nhóm khớp thì làm và nói rõ đã gửi nhóm nào.

## 10. Chưa kiểm

1. `tao_scene_mon.rb` với món quay mặt về -Y (`huong: -1`): mới viết theo suy ra, chưa chạy. [Chưa thử]
2. Khổ giấy khác A3 và khung tên khác bộ mẫu: phải đặt lại `cx`, `cy` (tâm từng hình trên giấy) và kiểm lại `mau_net` (số thứ tự các nét mẫu của ký hiệu cắt) trong dữ liệu của `dung_trang_mon.rb`. [Chưa thử]
3. Nhân cả loạt nhiều món một lượt: chưa làm. Chạy một món trước. [Chưa thử]

## 11. Danh sách soát trước khi báo xong

- [ ] Đúng file, đúng món, đã sao lưu
- [ ] Đợt đều, hậu kín, tấm không chồng, đồ rời không cấn
- [ ] Bảy hình đủ (mặt đứng, ba mặt cắt A-A, B-B, C-C, mặt bằng, hai phối cảnh), hai phối cảnh hai phía
- [ ] Mặt cắt xám, nhìn trong cửa sổ LayOut
- [ ] Tổng chuỗi kích thước bằng kích thước tổng, khớp model
- [ ] Chữ không đè, đường cắt không xuyên số
- [ ] Các trang khác không đổi
- [ ] Mặt bằng tổng: ảnh mới, chấm đúng món, có mã món mới
- [ ] Model và layout đã lưu
- [ ] PDF chỉ xuất sau khi duyệt, đủ trang, tên đúng kiểu cũ và ngày mới

Bài học mới của hồ sơ đồ gỗ: thêm một dòng vào đúng mục ở trên, viết chung, không ghi tên công trình.
