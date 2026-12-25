---
ten: So rut kinh nghiem dung hinh
ap_dung_cho: moi cong cu, moi du an
nguon: so rut kinh nghiem anh gui ngay 2026-12-22, bo sung 2026-12-24; gop lai theo chu de 2026-12-24
doc_khi: LUON doc truoc moi viec ve hoac sua model; them bai hoc moi khi anh sua sai
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 03_Bai_hoc.md, 04_Ket_noi_MCP.md, 06_Cach_lam_viec_va_chay_code.md, 07_Ho_so_do_go.md]
---

# Sổ rút kinh nghiệm dựng hình SketchUp, dùng chung cho mọi dự án (cập nhật 25/12/2026)

Rút từ các lần anh sửa sai khi luồng MCP dựng hình. Đọc sổ ni **trước mỗi việc vẽ hoặc sửa model**. Sổ ni nói **phải tránh chi, phải giữ chi**; cách làm từng bước và mã mẫu nằm ở `06_Cach_lam_viec_va_chay_code.md`. Kinh nghiệm riêng của hồ sơ đồ gỗ nằm ở `07_Ho_so_do_go.md`.

## 1. Đúc kết nhanh (đọc phần này trước)

1. Lệnh Megasu trước, Ruby sau. Giữ đối tượng còn sửa được.
2. Không để khối chồng nhau. Dời một thứ thì sửa hết những thứ liên quan: lỗ, rãnh, phụ kiện, các bản thể hiện khác, bản vẽ.
3. Đúng vật liệu cho từng group thì vân, màu và hatch mới đúng.
4. Không đụng vào cài đặt và chỗ người dùng đã tự sửa.
5. Sao lưu trước, kiểm tra bằng số và bằng hình sau, rồi mới báo xong. Sai thì nói thật.

## 2. Quy tắc số 1: ưu tiên lệnh Megasu và giữ đặc tính đối tượng

1. Tra bảng lệnh Megasu và sổ tay trước. Chỉ viết Ruby khi không có lệnh phù hợp, và phải nói rõ.
2. Đối tượng tạo bằng lệnh phải **còn sửa được bằng lệnh** (đổi tiết diện, sửa đường dẫn, đổi thông số).
3. Không xoá rồi vẽ lại, không explode, không dựng lại bằng Ruby làm mất thuộc tính. Sửa trực tiếp trên đối tượng.
4. Sau khi tạo hoặc chuyển nhóm, kiểm tra thuộc tính (attribute) còn không. Mất thì báo ngay.
5. Lệnh làm mất đặc tính (boolean, explode, gộp) thì nói trước và hỏi.

## 3. Nhận việc và đọc tài liệu

1. Hỏi rõ bản vẽ gửi cho ai, dùng làm gì (hướng dẫn lắp hay gia công), và xem mẫu trình bày trước khi dựng. Đơn vị nhận quyết định khung tên, logo, cỡ chữ.
2. Xem hết ghi chú, ảnh, file tham khảo rồi mới hỏi; câu trả lời thường đã có trong đó. Text có mũi tên trong model chỉ vào đâu thì sửa đúng đối tượng đó.
3. Trước khi viết ghi chú, đọc cả các trang chung (mặt bằng, điện, mặt đứng, bảng vật liệu), không chỉ trang chi tiết.
4. Số nào tài liệu không ghi thì đo theo tỉ lệ và báo là số đo hoặc số giả định. Không để số tự đặt đứng như số thật trong bản gửi khách.
5. Tài liệu mâu thuẫn nhau hoặc khác model: lập danh sách ngắn cho người dùng chốt, chốt rồi dùng thống nhất ở mọi nơi.

## 4. Dựng và sửa hình

1. **Sweep tiết diện:** người dùng đã pick tiết diện thì dùng luôn, không pick lại. Không chép tay toạ độ vì dễ thiếu điểm, sweep ra lỗi hình; cần lấy thì dùng Pick Profile.
2. **Đục, cắt:** khi người dùng đặt sẵn khối làm dao, cắt đúng vị trí và kích thước khối, cho **tất cả** khối cùng tên. Khoét hốc thì vẽ mặt đúng trên mặt tấm rồi mới đùn vào, nếu không có khi chỉ ra cái viền, hốc vẫn bị bịt. Cắt xong phải thấy lỗ, hốc thật bằng hình cận cảnh rồi mới báo; phép thử khối kín không phát hiện được lỗi ni.
3. **Sau khi hợp, trừ khối:** xóa ngay cạnh thừa nằm giữa hai mặt đồng phẳng, rồi kiểm khối còn đặc.
4. **Vát và bo:** "bán kính R, 1 segment" nghĩa là vát cạnh R, không phải bo cong.
5. **Kích thước AxB, lỗ khoét:** xác định rõ chiều nào chạy dọc mép. Không chắc thì nói cách hiểu đã chọn.
6. **Đùn (push/pull):** kiểm tra cao độ trước và sau để không đùn ngược hướng, tấm không bị đẩy lệch.
7. **Toạ độ:** đang mở sửa nhóm thì toạ độ khác bình thường. Thoát ra trước khi đo, kể cả khi lấy toạ độ khối dao.
8. **Không chồng khối:** tuyệt đối không, trừ khi khác tag để thể hiện phương án hoặc để tính khối lượng. Sửa xong kiểm giao khối giữa các tấm; tấm đối đầu phải chạm mặt, không hở, không lẹm.
9. **Phụ kiện liên kết:** phay âm vào vật liệu, không để lộ ra mặt ngoài; kiểm bộ phận chuyển động không quẹt chi tiết xung quanh.
10. **Móc, khoá, thanh cài:** vẽ đúng trạng thái đã ăn vào nhau, không nằm cạnh nhau. Kiểm bằng mặt cắt phóng to; sửa một chỗ thì rà mọi chỗ dùng kiểu liên kết đó.

## 5. Vật liệu và map vân (đã được khen)

1. Sau mỗi lần sửa hoặc dựng lại hình, **căn map ngay**, không thì vân lộn xộn.
2. Xem ảnh vật liệu để biết vân chạy dọc hay ngang trên ảnh.
3. Mặc định vân chạy theo **cạnh dài** của mặt (lệnh Megasu "Align texture along height" hoặc "along width" tuỳ ảnh). Từ Megasu 1.8.8 nút Align Texture đổi tên thành **Along Longest Edges**; tìm không thấy tên cũ thì tra `Megasu/Megasu_Cong_cu.md` C10.
4. Các tấm cùng một dải viền hoặc cùng một bộ phải **đồng nhất một hướng**. Mặt đứng của dải viền để vân ngang.
5. Cần xoay thì dùng "Rotate texture 90" trên đúng các mặt chọn.
6. Đo lại hướng vân bằng số, làm đủ cho cả các bản sao của model.
7. Phụ kiện kim loại gán đúng vật liệu thật ngay khi dựng (ví dụ inox màu xám), không để mang vật liệu gỗ hay màu đen.

## 6. Tổ chức model, tag, scene

1. Cạnh của các đối tượng cần ẩn nét: đưa vào **tag edge có sẵn** trong file, chỉ đổi tag của cạnh.
2. Model có nhiều bản thể hiện cùng một đối tượng: sửa một bản thì đồng bộ các bản kia, rồi so lại số lượng và vị trí.
3. Tag mới tạo sẽ hiện ở mọi scene cũ: đặt ẩn hiện rõ cho từng scene, rồi chuyển qua từng scene để kiểm (`06_Cach_lam_viec_va_chay_code.md` mục B4).
4. Các scene cùng góc nhìn dùng chung một camera, tắt chuyển cảnh, để hình không giật.
5. Chi tiết cần chụp bị tấm khác che: đặt một bản sao trên tag riêng ở chỗ trống rồi chụp ở đó.
6. Vật ăn vào tường một chút làm mất nét phía sau: để tường lùi sau vật 1 mm. Giữa các tấm với nhau thì vẫn phải chạm mặt (mục 4.8).

## 7. Hatch mặt cắt (chức năng mới của SketchUp 2027)

1. Mặc định gán hatch vào **vật liệu**: gỗ dùng vân gỗ, kim loại dùng gạch chéo, dây và thiết bị dùng màu đặc theo vật liệu. Cách làm bằng Ruby: `SketchUp/SketchUp_Cong_cu.md` D7.
2. Hatch ăn theo vật liệu tô cho **cả group hoặc component**, không ăn theo màu tô từng mặt bên trong. Rà vật liệu từng đối tượng trước khi gán, nhất là chi tiết nhỏ đang ăn theo vật liệu của nhóm cha.
3. Đối tượng bị kéo giãn (scale khác 1) có thể mất nét hatch: đưa tỉ lệ về 1, giữ nguyên kích thước.
4. Kiểm tra bằng mặt cắt thật ở nhiều hướng, chỉnh độ dày nét cho hợp chi tiết mỏng.
5. Hatch không ra khi xuất PDF bằng API: trang có hatch thì xuất từ cửa sổ LayOut.
6. Hồ sơ đồ gỗ cần mặt cắt **một màu xám** thì khác: gán hatch xám cho từng group, component, không qua vật liệu (`07_Ho_so_do_go.md` mục 5).

## 8. Thiết bị và dây điện

1. Dây tiếp địa (TE) **không đi qua CB**, CB chỉ cắt dây L và N.
2. Thiết bị có sẵn trên thị trường: tìm đúng mẫu, dựng đúng kích thước thật, xác định lắp âm hay nổi, vẽ đủ phụ kiện đi kèm rồi mới kiểm tra cấn.
3. Đổi hoặc dời thiết bị thì đi lại dây luôn: dây không xuyên khối, các mạch không cắt nhau; rồi khoét lại lỗ, rãnh theo dây mới và sửa lại bản vẽ.
4. Rãnh đi dây là rãnh chữ U vuông, kích thước chẵn, không khoét kiểu vòm. Dây đi gần nhau thì gộp thành một rãnh lớn, không để nhiều rãnh nhỏ sát nhau.

## 9. Diagram lắp ráp

1. Chia lớp theo thứ tự lắp thật. Mỗi chi tiết có hai trạng thái, đã lắp và tách rời, bật tắt bằng tag và scene.
2. Mỗi bước gồm: một câu lệnh ngắn, hình, mũi tên hướng lắp, hình phóng to chỗ liên kết, ký hiệu khớp với danh sách tấm và vít.
3. Số lượng vít đếm từ model. Loại và cỡ không có nguồn thì để trống và báo.
4. Lấy logo, hình từ file mẫu gốc, không chụp màn hình (pptx, docx giải nén ra được ảnh). Kiểm tra ý nghĩa hình trước khi dùng, ví dụ chiều siết hay tháo.
5. **Phụ kiện liên kết phải có trang hoặc hình riêng, đủ lớn**, vì vài hình nhỏ chung trang dễ bị người duyệt bỏ sót. Có toàn cảnh, vị trí, cận cảnh hai nửa, lúc đẩy vào và lúc đã khớp. Nhìn hình phải trả lời được: nằm ở đâu, mấy cái, cách nhau bao nhiêu, nửa nào bắt vào đâu.
6. Phụ kiện nhỏ tô một màu nổi, giống nhau ở mọi trang.
7. Thử đường lắp theo đúng hướng mũi tên. Mép của chi tiết khác chắn đường thì báo ngay kèm cách sửa, dù hình lúc đã lắp trông vẫn đúng.
8. Bản dịch cho người dùng đọc: giữ nguyên số và ký hiệu, thêm bảng giải thích ký hiệu.
9. Cách trình bày trang, mũi tên, nhãn: `06_Cach_lam_viec_va_chay_code.md` mục A3.

## 10. LayOut và xuất PDF

1. Sửa file đang mở: hỏi hoặc báo người dùng tạm dừng sửa, sao lưu, đóng tab file đó, sửa bằng API rồi mở lại. **Nói trước tên file và việc tab sẽ đóng tạm** để người dùng không tưởng sửa nhầm file.
2. Nhiều trang giống nhau: lấy trang người dùng đã sửa làm gốc, **nhân đôi trang** rồi thay trang cũ, không sửa tay từng trang.
3. Thay khung nhìn thì chuyển nguyên khung nhìn cũ sang, vì nó giữ tag đã bật tắt riêng. Đổi scene không thôi sẽ mất phần này.
4. Model lưu sau thì LayOut báo Out of Date: cập nhật view trước khi xuất. Sửa model xong phải sửa theo cả chữ, ô đánh dấu, hình chi tiết trên trang. Ẩn hay dời một chi tiết thì rà lại mọi nhãn chỉ vào nó, kẻo nhãn chỉ vào chỗ trống.
5. Ghi chú bằng lệnh Label, không dùng chữ rời. Mũi tên luôn chỉ vào đối tượng, chấm nằm ở phía chữ; đường dẫn không cắt nhau; chữ không đè lên hình, đường khác hay khung tên. Thiếu chỗ thì ngắt dòng hoặc giảm cỡ chữ.
6. Dựng LayOut trước, người dùng duyệt rồi mới xuất PDF. PDF làm sau cùng để khỏi xuất lại nhiều lần.
7. Xuất PDF mức High, không nén ảnh, `render` từng khung trước khi xuất. Cách chạy và mã mẫu: `06_Cach_lam_viec_va_chay_code.md` mục A4, B6.
8. Đặt tên và chia trang PDF đúng như lần trước, chỉ đổi ngày. Mở lại chính file PDF soát hết mọi trang, không chỉ trang vừa sửa: đủ trang, tên bản vẽ không tràn khung tên.

### Sửa tiếp một file người dùng đã chỉnh tay

1. Lấy file mới nhất trên đĩa làm gốc, so ngày giờ trước khi làm. Không chạy lại script dựng từ đầu, vì sẽ mất nhãn và mũi tên người dùng đã dời.
2. Lưu thành phiên bản kế tiếp. Kiểm cả tên file LayOut lẫn PDF, vì người dùng có thể đã tự xuất một bản trùng số.
3. Sửa xong thì so từng trang với bản gốc: vị trí, chữ, scene, tỉ lệ. Chỉ chỗ định sửa mới được khác.
4. Ghi chú người dùng để trên layer riêng: đọc hết, sửa xong thì ẩn layer, không xoá.
5. Line scale của mọi khung phải bằng nhau trong cả bộ. Thêm khung mới thì theo số đang dùng.
6. File LayOut giữ một bản model nhúng. Model đổi mà file vẫn hiện bản cũ, hoặc không thấy scene mới: `06_Cach_lam_viec_va_chay_code.md` mục B5 ý 7.
7. Chèn trang giữa bộ thì đánh lại số trang và rà các câu dẫn "xem hình n".

## 11. File, cửa sổ, cài đặt

1. Kiểm tra tên file đang ở trước mỗi lần chạy lệnh. Không mở lại file đang mở (SketchUp 2027 mở thành hai bản, sau đó không lưu được), không ghi vào file đang mở.
2. Trước khi ghi đè file do mình tạo, kiểm tra nó không mở và chưa bị sửa. Đã bị sửa thì lưu bản mới bên cạnh.
3. Bộ nhiều món giống nhau: làm thử một món, sửa mẫu, rồi mới chạy các món còn lại.
4. Không động vào cài đặt phần mềm, không sửa lại chỗ người dùng đã tự sửa; chỉ làm khi được yêu cầu.
5. **Lưu file:** nhắc anh lưu, chỉ tự lưu khi anh cho phép (`04_Ket_noi_MCP.md` mục 6.4).

## 12. Trước khi báo xong

1. Đúng hướng, đúng cao độ, đúng vị trí.
2. Khối phải kín, tiết diện đủ điểm.
3. Chụp hình tự kiểm. Độ nét phải xem ở trang phóng to; tấm ghép nhiều trang chỉ để soát bố cục.
4. Đếm thấy thiếu thì kiểm lại bộ lọc trước khi kết luận; lỡ báo sai thì đính chính ngay.
5. Chỉ gửi hình khi được yêu cầu hoặc khi cần anh duyệt.
6. Báo thật những gì chưa kiểm tra hoặc đã mất.
7. Có bản dùng được thì đưa vào dự án và báo ngay, nói rõ còn chờ gì. Để trong thư mục tạm chờ cho xong hết thì người dùng tưởng chưa làm.

## 13. Thêm bài học mới

1. Mỗi lần người dùng sửa sai thì thêm một bài học vào **đúng mục theo chủ đề** ở trên, **viết theo cách chung**: không ghi tên món đồ, tên file hay số riêng của một dự án.
2. Đã có ý đó rồi thì bổ sung vào câu cũ, không thêm dòng trùng.
3. Lỗi gắn với một lệnh hay một bản công cụ thì ghi vào `03_Bai_hoc.md`. Cách làm, mã mẫu thì ghi vào `06_Cach_lam_viec_va_chay_code.md`. Kinh nghiệm chỉ đúng cho hồ sơ đồ gỗ thì ghi vào `07_Ho_so_do_go.md`.
