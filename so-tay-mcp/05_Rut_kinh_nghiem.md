---
ten: So rut kinh nghiem dung hinh
ap_dung_cho: moi cong cu, moi du an
nguon: so rut kinh nghiem anh gui ngay 2026-12-22
cap_nhat: 2026-12-22
doc_khi: LUON doc truoc moi viec ve hoac sua model; them bai hoc moi khi anh sua sai
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, 03_Bai_hoc.md, 04_Ket_noi_MCP_261221.md, SketchUp/SketchUp_Cong_cu_261221.md, LayOut/LayOut_Cong_cu_261221.md, Megasu/Megasu_Bang_lenh_261221.md]
---

# Sổ rút kinh nghiệm dựng hình SketchUp (dùng chung cho mọi dự án)

Anh gửi ngày 22/12/2026, rút từ các lần anh sửa sai khi luồng MCP dựng hình. Đọc sổ này **trước mỗi việc vẽ hoặc sửa model**. Mỗi lần người dùng sửa sai, thêm một bài học **viết theo cách chung**: không ghi tên món đồ, tên file hay số riêng của một dự án.

## Đúc kết nhanh (đọc phần này trước)

1. Lệnh Megasu trước, Ruby sau. Giữ đối tượng còn sửa được.
2. Không để khối chồng nhau. Dời một thứ thì sửa hết những thứ liên quan: lỗ, rãnh, phụ kiện, các bản thể hiện khác, bản vẽ.
3. Đúng vật liệu cho từng group thì vân, màu và hatch mới đúng.
4. Không đụng vào cài đặt và chỗ người dùng đã tự sửa.
5. Sao lưu trước, kiểm tra bằng số và bằng hình sau, rồi mới báo xong. Sai thì nói thật.

## Quy tắc số 1: ưu tiên lệnh Megasu và giữ đặc tính đối tượng

1. Tra bảng lệnh Megasu và sổ tay trước. Chỉ viết Ruby khi không có lệnh phù hợp, và phải nói rõ.
2. Đối tượng tạo bằng lệnh phải **còn sửa được bằng lệnh** (đổi tiết diện, sửa đường dẫn, đổi thông số).
3. Không xoá rồi vẽ lại, không explode, không dựng lại bằng Ruby làm mất thuộc tính. Sửa trực tiếp trên đối tượng.
4. Sau khi tạo hoặc chuyển nhóm, kiểm tra thuộc tính (attribute) còn không. Mất thì báo ngay.
5. Lệnh làm mất đặc tính (boolean, explode, gộp) thì nói trước và hỏi.

## Dựng và sửa hình

1. **Sweep tiết diện:** người dùng đã pick tiết diện thì dùng luôn, không pick lại và không chép tay toạ độ.
2. **Đục, cắt:** khi người dùng đặt sẵn khối làm dao, cắt đúng vị trí và kích thước khối, cho **tất cả** khối cùng tên.
3. **Vát và bo:** "bán kính R, 1 segment" nghĩa là vát cạnh R, không phải bo cong.
4. **Kích thước AxB:** xác định rõ chiều nào chạy dọc mép. Không chắc thì nói cách hiểu đã chọn.
5. **Đùn (push/pull):** kiểm tra cao độ trước và sau để không đùn ngược hướng.
6. **Toạ độ:** đang mở sửa nhóm thì toạ độ khác bình thường. Thoát ra trước khi đo.
7. **Ghi chú yêu cầu:** đọc Text có mũi tên trong model, chỉ vào đâu thì sửa đúng đối tượng đó.

## Vật liệu và map vân (đã được khen)

1. Sau mỗi lần sửa hoặc dựng lại hình, **căn map ngay**.
2. Xem ảnh vật liệu để biết vân chạy dọc hay ngang trên ảnh.
3. Mặc định vân chạy theo **cạnh dài** của mặt (lệnh Megasu "Align texture along height" hoặc "along width" tuỳ ảnh).
4. Các tấm cùng một dải viền hoặc cùng một bộ phải **đồng nhất một hướng**. Mặt đứng của dải viền để vân ngang.
5. Cần xoay thì dùng "Rotate texture 90" trên đúng các mặt chọn.
6. Đo lại hướng vân bằng số, làm đủ cho cả các bản sao của model.

## Tổ chức model

1. Cạnh của các đối tượng cần ẩn nét: đưa vào **tag edge có sẵn** trong file, chỉ đổi tag của cạnh.

## Hatch mặt cắt (chức năng mới của SketchUp 2027)

1. Gán hatch vào **vật liệu**: gỗ dùng vân gỗ, kim loại dùng gạch chéo, dây và thiết bị dùng màu đặc theo vật liệu.
2. Hatch ăn theo vật liệu tô cho **cả group hoặc component**, không ăn theo màu tô từng mặt bên trong. Rà vật liệu từng đối tượng trước khi gán, nhất là chi tiết nhỏ đang ăn theo vật liệu của nhóm cha.
3. Đối tượng bị kéo giãn (scale khác 1) có thể mất nét hatch: đưa tỉ lệ về 1, giữ nguyên kích thước.
4. Kiểm tra bằng mặt cắt thật ở nhiều hướng, chỉnh độ dày nét cho hợp chi tiết mỏng.

## Thiết bị và dây điện

1. Dây tiếp địa (TE) **không đi qua CB**, CB chỉ cắt dây L và N.
2. Thiết bị có sẵn trên thị trường: tìm đúng mẫu, dựng đúng kích thước thật, xác định lắp âm hay nổi, vẽ đủ phụ kiện đi kèm rồi mới kiểm tra cấn.
3. Đổi thiết bị thì đi lại dây, khoét lại lỗ và sửa lại bản vẽ.

## LayOut và xuất PDF

1. Hỏi hoặc báo người dùng tạm dừng sửa, sao lưu, đóng tab file đó, sửa bằng API rồi mở lại. **Báo trước là tab sẽ đóng tạm** để người dùng không tưởng sửa nhầm file.
2. Nhiều trang giống nhau: lấy trang người dùng đã sửa làm gốc, **nhân đôi trang** rồi thay trang cũ, không sửa tay từng trang.
3. Thay khung nhìn thì chuyển nguyên khung nhìn cũ sang, vì nó giữ tag đã bật tắt riêng. Đổi scene không thôi sẽ mất phần này.
4. Model lưu sau thì LayOut báo Out of Date: cập nhật view trước khi xuất.
5. Xuất PDF theo đúng cách đặt tên và chia trang của lần trước, chỉ đổi ngày. Mở lại PDF soát đủ trang, tên bản vẽ không tràn khung tên.

## Trước khi báo xong

1. Đúng hướng, đúng cao độ, đúng vị trí.
2. Khối phải kín, tiết diện đủ điểm.
3. Chụp hình kiểm tra, rồi lưu file.
4. Báo thật những gì chưa kiểm tra hoặc đã mất.

## Nhật ký bài học

| Lỗi đã gặp | Cách tránh |
|---|---|
| Hiểu "bo R, 1 segment" thành bo cong | Một đoạn là vát cạnh |
| Đùn ngược, tấm bị đẩy lệch cao độ | So cao độ trước và sau |
| Lỗ khoét quay sai chiều | Chốt chiều dài chạy theo mép nào |
| Cắt lệch vị trí khối dao | Lấy toạ độ khi đã thoát sửa nhóm |
| Viết Ruby khi có lệnh sẵn | Tra lệnh Megasu trước |
| Sweep lỗi hình do chép tiết diện thiếu điểm | Lấy tiết diện bằng Pick profile |
| Đối tượng tạo xong không sửa lại được | Chọn lệnh có lưu thuộc tính và kiểm tra |
| Dựng lại hình làm vân lộn xộn | Căn map ngay sau khi sửa |
| Hai đối tượng chồng lấn vào nhau sau khi sửa (tấm dài quá, đâm vào tấm kia) | Tuyệt đối không để chồng khối, trừ khi khác tag để thể hiện phương án hoặc để tính khối lượng. Sửa xong phải kiểm tra giao khối giữa các tấm; tấm đối đầu phải chạm mặt, không hở, không lẹm |
| Khoét rãnh đi dây kiểu vòm, nhiều rãnh nhỏ sát nhau | Rãnh chữ U vuông, kích thước chẵn; dây đi gần nhau thì gộp thành một rãnh lớn |
| Báo đã khoét lỗ nhưng thật ra chưa thủng | Sau khi cắt phải kiểm tra mặt tấm có lỗ thật rồi mới báo |
| Đổi vị trí thiết bị mà không đi lại dây, dây xuyên qua thiết bị | Dời thiết bị thì đi lại dây luôn, kiểm tra dây không xuyên khối và các mạch không cắt nhau, rồi khoét rãnh theo dây mới |
| Hợp và trừ khối xong để lại nét thừa trên mặt tấm | Xóa cạnh nằm giữa hai mặt đồng phẳng ngay sau khi cắt, rồi kiểm tra khối còn đặc |
| Tự đổi cài đặt của phần mềm, ghi đè lựa chọn người dùng đã chỉnh | Không động vào setting, không sửa lại chỗ người dùng đã tự sửa, chỉ làm khi được yêu cầu |
| Phụ kiện liên kết lộ ra mặt ngoài | Phay âm vào vật liệu, và kiểm tra bộ phận chuyển động không quẹt chi tiết xung quanh |
| Ghi chú trên bản vẽ dàn trang dùng chữ rời, chữ đè lên hình; sửa model mà label, ô đánh dấu không sửa theo | Ghi chú bằng lệnh Label, đặt chữ ở chỗ trống. Cập nhật model xong phải sửa lại chữ, ô đánh dấu, hình chi tiết và xuất thử từng trang để soát |
| Mũi tên đường dẫn bị ngược, các đường dẫn cắt nhau, chữ đè lên hình hoặc khung tên | Mũi tên luôn chỉ vào đối tượng, chấm nằm ở phía chữ. Đường dẫn không cắt nhau, chữ không đè hình, đường khác hay khung tên; thiếu chỗ thì ngắt dòng hoặc giảm cỡ chữ. Soát hết mọi trang, không chỉ trang vừa sửa |
| Model có nhiều bản thể hiện cùng một đối tượng, sửa một bản mà quên bản kia | Sửa một bên thì đồng bộ bên kia, rồi so lại số lượng và vị trí |
| Báo thiếu chi tiết trong khi bộ lọc kiểm tra đã bỏ sót chúng | Kiểm tra lại bộ lọc trước khi kết luận, báo sai thì đính chính ngay |
| Phụ kiện kim loại mang vật liệu gỗ hoặc màu đen | Gán đúng vật liệu thật ngay khi dựng, ví dụ inox màu xám |
| Gửi hình khi không ai yêu cầu | Chỉ gửi hình khi được yêu cầu |
| Đóng tab file đang sửa mà không báo, người dùng tưởng sửa nhầm file | Nói trước tên file đang sửa và việc đóng tab tạm |

## Liên hệ với các file khác trong bộ sổ tay

1. **Khác với `03_Bai_hoc.md`:** sổ ni ghi bài học chung, viết cách chung cho mọi dự án; `03_Bai_hoc.md` ghi lỗi gắn với một lệnh, một bản công cụ. Bài học chung mới thì thêm vào Nhật ký ở trên, theo đúng cách sổ ni dặn.
2. **Tra lệnh Megasu:** `Megasu/Megasu_Bang_lenh_261221.md` (mã lệnh), `Megasu/Megasu_Cong_cu_261221.md` (cách dùng).
3. **Hatch:** cách làm bằng Ruby ở `SketchUp/SketchUp_Cong_cu_261221.md` D7.
4. **LayOut:** công cụ, API ở thư mục `LayOut/`.
5. **Lưu file:** sổ ni dặn sao lưu trước, lưu sau khi kiểm. Theo `04_Ket_noi_MCP_261221.md` mục 6.4, AI nhắc anh lưu, chỉ tự lưu khi anh cho phép. Hai chỗ khác nhau thì làm theo chỗ chặt hơn: hỏi anh trước khi tự lưu.
