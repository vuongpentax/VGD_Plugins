---
ten: KSU - lich su cap nhat
cong_cu: KSU (bo XSU, xsu.vn)
phien_ban_moi_nhat: 2.9.9 (12/12/2026)
cap_nhat: 2026-12-21
doc_khi: khong thay nut, che do KSU nhu so tay ghi; KSU vua ra ban moi; can biet tinh nang co tu ban nao
file_lien_quan: [00_Muc_luc_261221.md, KSU/KSU_Cong_cu_261221.md, ZSU/ZSU_Cap_nhat_261221.md]
---

# KSU: lịch sử cập nhật (1.0.0 tới 2.9.9)

1. **Nguồn:** trang https://xsu.vn/cap-nhat/ (thẻ KSU), đọc bằng trình duyệt ngày 21/12/2026. Trang ghi từ 1.0.0 (01/06/2026) tới 2.9.9 (12/12/2026), khoảng 170 bản.
2. **Cách ghi:** diễn giải bằng lời mình. Bản 2.8.0 tới 2.9.9 ghi từng bản (Phần D); bản cũ hơn gom theo mốc (Phần C). Chi tiết theo nút đã đưa vào `KSU/KSU_Cong_cu_261221.md`.
3. **Ký hiệu:** [Mới], [Cải tiến], [Đổi], [Sửa]; "Ý nghĩa" là nhận xét của mình.
4. **Cập nhật tiếp:** bản mới thêm lên ĐẦU Phần D; tên đổi thêm lên đầu Phần A và sửa `KSU/KSU_Cong_cu_261221.md`. Chưa có routine theo dõi.

---

## A. Tên, chế độ, phím đã đổi (mới nhất trước)

1. **Gia công, Xuất DXF:** công tắc File tổng (2.9.7) → **Bản vẽ tổng hợp** (2.9.8); bỏ bố cục tem Một cột, tem luôn xếp lưới (2.9.8).
2. **Tối ưu ván:** bỏ công tắc Dồn về đầu hàng (2.7.4).
3. **Nesting:** Enter trên sơ đồ chỉ hậu kỳ khi bật Tự động hậu kỳ (2.7.5); bấm đúp (không phải bấm một lần) ô tên tấm để đổi tên (2.8.2).
4. **Đổi tên:** bỏ nút Hoàn tác, dùng Ctrl+Z (2.6.3).
5. **Gắn nhãn:** ba chế độ Gắn, Sửa, Kiểm nhãn thành hàng nút biểu tượng (2.5.3).
6. **Gia công:** Gốc cao độ "Đáy ván" → **Mặt bàn** (2.4.9); xuất DXF và xuất NC gộp thành xuất file gia công (2.2.6); "Xuất bản vẽ" → **Xuất DXF** (2.1.5, cài đặt cũ về mặc định).
7. **Gắn nhãn:** đảo nhãn đổi từ Ctrl sang bấm chuột trái (1.9.0).
8. **Chống bay:** phải quét qua tấm mới nhận, không chỉ chạm (1.2.5).

---

## B. Yêu cầu đang làm (chưa phát hành, theo danh sách yêu cầu ngày 20/12/2026)

Thẻ KSU: 689 yêu cầu (6 ưu tiên, 78 mở, 0 chờ, 444 xong, 161 đóng). Mục mới nhất:
1. Cân nhắc cho Nesting nhận group nét gia công không cần tên bắt đầu ABF_ (20/12).
2. Cân nhắc cho Gia công tự nhận hạ nền theo khối 3D của tấm (20/12).
3. Tự căn giữa tấm trên ván gần kín khổ khi nesting (19/12).
4. Sửa tấm tách từ Dynamic Component tự sinh bản chồng khít làm tăng số tấm (19/12).
5. Sửa tấm tam giác nhỏ không gắn được nhãn mà Kiểm nhãn vẫn báo đủ (19/12).
6. Tùy chọn hiện số lẻ cho Mốc khoan ngang trên tem (19/12).
7. Sửa Gia công chặn rãnh rộng bằng dao có hai đầu xéo (17/12).
8. Phím Del xóa tấm trên Sơ đồ Nesting (16/12).
9. Sửa Thống kê sót bản lề của cánh không đưa vào nesting (16/12).
10. Tùy chọn Bào từ ngoài vào trong (16/12).
- **Ý nghĩa:** với bản 2.9.9, đếm lại số tấm khi model có Dynamic Component, kiểm tấm tam giác nhỏ có nhãn, đếm bản lề ở model 3D [SL].

---

## C. Mốc các bản cũ (gom theo nhóm)

| Bản, thời gian | Thay đổi chính |
|---|---|
| 1.0.0 tới 1.1.9 (01/06 tới 15/06/2026) | Bản đầu; Tối ưu ván: góc dồn, xóa ván thừa, Tách nhóm hai mặt, phương pháp, số vòng; gia công hai mặt; Xếp tấm: mũi tên căn lề, Shift + mũi tên đưa ván về đầu, cuối, bấm mặt sau để lật tấm; Thêm tấm: Thêm tem nhãn, Ghi đè tấm cũ; Chống bay: bảng màu, số thứ tự; Nét cắt cuối: bắt điểm, tem tấm lưu kho; xoay tấm theo từ khóa. |
| 1.2.0 tới 1.4.9 (15/06 tới 02/07) | Engine nesting mới (chế độ nâng cao); phủ màu tấm chồng lấn; Đánh số tấm (1.2.6); Chống bay chế độ Tự động, Chạm/Cắt; **Xếp hàng** (1.3.8); Tự động hậu kỳ; Chọn tấm nhập ID; **Gắn nhãn mới** (1.4.5); Shift+Enter chỉ hậu kỳ. |
| 1.5.0 tới 1.6.9 (03/07 tới 11/07) | **Nesting mới** (1.5.0), thuật toán mới (1.5.5); xoay tấm theo tên vật liệu; bỏ qua vật liệu mỏng hơn 1 mm, dày hơn 50 mm; bỏ qua đối tượng ẩn; giao diện cài đặt nesting mới. |
| 1.7.0 tới 1.9.9 (11/07 tới 01/09) | **In tem mới** (1.7.0), hiện rãnh LED, bản lề viên thuốc của ZSU; **Xuất bản vẽ mới** (1.7.7); nhận dạng tấm ghép âm dương; Ctrl nhóm tấm khi xếp; xoay nhãn, đảo mặt gắn nhãn; ghi chú 1, 2, QR, cỡ chữ tem; **Thống kê** (1.9.4); tem tấm lưu kho. |
| 2.0.0 tới 2.1.9 (02/09 tới 25/09) | **Bản 2** viết lại mã (2.0.0); đọc dán cạnh, cạnh chập đôi của ZSU; chuẩn hóa vật liệu đồng bộ ZSU; tự gắn nhãn khi nesting nếu chưa có; **Xuất G-code** (2.1.6), mở cho mọi người dùng (2.1.7); Xuất bản vẽ đổi tên Xuất DXF. |
| 2.2.0 tới 2.3.9 (26/09 tới 07/10) | Mô phỏng đường dao 2D, 3D; cấu hình layer; cấu hình dao trong plugin; **gộp Nesting, In tem, Thống kê, Gia công thành giao diện hợp nhất** (2.2.6, 2.2.7); xếp, chọn tấm, tối ưu, dồn góc, thêm tấm, cắt cuối vào giao diện hợp nhất (2.3.3 tới 2.3.5); phát hiện tấm vượt khổ trước nesting; trang bìa tem; độ sâu theo công thức Z; giới hạn 9999 dao. |
| 2.4.0 tới 2.5.9 (07/10 tới 28/10) | Phím F1 tới F4 chuyển chế độ (2.4.0); mô phỏng in tem theo sơ đồ cắt; xuất riêng từng ván, bỏ qua ván; Gốc cao độ Mặt bàn; đổi tên vật liệu trên sơ đồ; chấm màu vật liệu; **Liên kết nhãn** (2.5.3); hỗ trợ **SketchUp 2026, 2027** (2.5.6); đặt tên thư mục xuất. |
| 2.6.0 tới 2.7.9 (28/10 tới 11/11) | Sơ đồ hiện ID và tên tấm, bấm để đổi tên; **Đổi tên** (2.6.2); tự hút khe khi kéo tấm; post ArtCAM; **Hậu kỳ sâu** (2.7.5) chạy nhiều luồng, giới hạn phút, Ưu tiên Gia công (2.7.8); nhớ đơn giá trong Thống kê. |

---

## D. Các bản 2.8.x, 2.9.x (mới nhất trước)

### 2.9.9 (12/12/2026)
1. [Sửa] Ván thêm bằng nút + và ván đánh lại số không còn ghi dạng sheet-N; bấm nhãn tấm mặt sau không còn làm rãnh sang sai mặt; Kiểm nhãn không sót tấm chữ U, chữ L mất một mặt lớn; cảnh báo khối thiếu mặt có tên khi khối không đặt tên.

### 2.9.8 (11/12/2026)
1. [Mới] Đổi tên: nút KT nối Dài x Rộng vào cuối tên; In tem: tem chia theo từng ván, ô tích và nút gập để chỉ in ván cần; Gia công: Xuất DXF có công tắc Viết hoa tên layer và Thông tin tấm; thư mục NC đánh số 001 theo thứ tự vật liệu; hậu tố tên file NC cho mặt sau, mặt trước, ván một mặt.
2. [Cải tiến] Tem: Shift bấm tên hay ô tích để gập mở, bật tắt tất cả; nút thu, phóng tem ở thanh Thông báo; đánh thứ tự cắt chữ Z nhanh hơn.
3. [Đổi] Bỏ bố cục tem Một cột; File tổng đổi tên Bản vẽ tổng hợp.
4. [Sửa] Không báo nhầm lỗ khoan lòi ngoài tấm ở dấu khoan ngang có dán cạnh.

### 2.9.7 (09/12/2026)
1. [Mới] Cắt cuối có Tấm cách lề riêng (0 là cắt sát mép); Thống kê có ô Dư mỗi đầu, Ctrl+C chép bảng sang Excel; tem mẫu 01 có ô Cỡ sơ đồ; Xuất DXF có File tổng; ô Mã đẩy ván (ván hai mặt tự bỏ lệnh đẩy ở file mặt sau).
- **Ý nghĩa:** kiểm cả bộ ván bằng một file DXF tổng trước khi chạy máy.

### 2.9.6 (09/12/2026)
1. [Cải tiến, Sửa] Tem: tăng cỡ ký hiệu không làm nhỏ hình tấm; số dán cạnh nằm giữa cạnh; kiểu ký hiệu Hình đủ hình.

### 2.9.5 (07/12/2026)
1. [Mới] Tấm ở layer cắt riêng (vd CEM6) có thứ tự cắt, chữ Z, Chống bay riêng.
2. [Cải tiến] Mỗi vùng Chống bay một dòng trong Cấu hình layer, gán dao, chiều chạy, góc hạ dao riêng; lỗ khoan cả ván khoan theo đường ngắn nhất; lỗ khoét, hoa văn cắt đường ngắn.

### 2.9.4 (06/12/2026)
1. [Mới] Tem: kiểu ký hiệu Tên (tên chỉ dọc cạnh dán); Xuất DXF ghi số tấm, tên tấm giữa tấm trên layer riêng.
2. [Cải tiến] Tấm copy trùng số trên ván tự ẩn tem.

### 2.9.3 (05/12/2026)
1. [Cải tiến] Ô VCB nhận `x,y` = Tấm cách nhau, Tấm cách lề; Chống bay giữ Ctrl khi bấm + hay X để áp mọi ván mọi vật liệu; giữ Alt lăn chuột xoay tấm 15°; dao End Mill lớn hơn lỗ cắm thẳng tâm có cảnh báo.
2. [Đổi] Xuất DXF giữ nguyên hoa thường tên layer.

### 2.9.2 (07/12/2026, trang ghi ngày này dù số bản nhỏ hơn 2.9.3)
1. [Sửa] Nhãn lệch trên thanh xéo; Nesting bỏ qua tấm cong có viền gập ngược; tem mẫu 02 chữ đè số dán cạnh; Gốc sơ đồ lật gương; tem máy in nhiệt đứt nét; Xuất NC báo dao quá lớn khi tai khử dao chờm rãnh khấu.

### 2.9.1 (02/12/2026)
1. [Mới] Thống kê: cột dán cạnh từng cạnh, Chiều tem cho Cấu kiện, Chi phí khác; tem: Chung mốc đầu cho mốc khoan ngang, Gốc sơ đồ; Mô phỏng 2D: Ẩn nét, Hiện nét đang chọn.
2. [Cải tiến] Hậu kỳ sâu thử dồn tấm về ít ván hơn; lỗ cắt trong mà dao không lọt thì bỏ qua kèm cảnh báo.
3. [Đổi] Lỗ cắt phía trong chạy ngược Chiều chạy, cùng kiểu phay viền ngoài.

### 2.9.0 (01/12/2026)
1. [Mới, Cải tiến] Bìa ghi chú có bìa phụ, kéo chỉnh tỷ lệ; chọn được như tem, Delete để không in.

### 2.8.9 (01/12/2026)
1. [Mới] Shift khi bấm In tem để in ngược thứ tự; công tắc ẩn độ dày ván trên tem; mẫu ghi chú cho Bìa ghi chú; dao V-Bit có cột Góc, bù đường Khắc; ô Mã gắp phôi.
2. [Cải tiến] Cảnh báo tấm ẩn, tấm trên tag tắt bị bỏ khi nesting; cảnh báo lỗ khoan, cam, chén lòi viền tấm; tên vật liệu trong DXF kèm độ dày.

### 2.8.8 (28/11/2026)
1. [Cải tiến] Cảnh báo rãnh dao V, đường tim dao lấn tấm bên cạnh.
2. [Sửa] Gắn nhãn DC tấm có tai theo ABF; nhãn tấm đáy tủ cánh lùa kiểu ABF; In tem ABF ra trang trắng với sơ đồ KSU.

### 2.8.7 (27/11/2026)
1. [Cải tiến] Cảnh báo tấm ngoài khung ván đưa lên đầu khi Xuất DXF.
2. [Sửa] Chống bay dồn layer ở tấm Thêm tấm; Nesting bỏ qua tấm scale rất nhỏ, tấm thiếu mặt; tấm thả sang ván khác vẫn thuộc ván cũ; Hậu kỳ sâu lố mép ván hai mặt.

### 2.8.6 (23/11/2026)
1. [Sửa] Nhiều lỗi xếp tấm, nhãn, chống bay, thống kê phụ kiện trong group module, đường cắt, lỗ khoan bầu dục, post 2 chữ số thập phân.

### 2.8.5 (20/11/2026)
1. [Mới] Tem vẽ hốc chốt âm, vùng bào nền, đường xẻ rãnh lên hình tấm.
2. [Cải tiến] Kiểm nhãn cô lập và báo khối KSU không nhận là tấm; Đồng bộ từ 3D cập nhật tên tấm; ghi chú lưu theo file công trình; cảnh báo tấm mặt sau lệch trước khi xuất.

### 2.8.4 (16/11/2026)
1. [Mới] Công tắc Ghi chú trên tem; Lệnh gọi dao nhận biến [S], [T]; nạp post Aspire có khối SCRIPT.

### 2.8.3 (14/11/2026)
1. [Mới] Đổi tên: Ctrl+C, Ctrl+V nhiều dòng.
2. [Cải tiến] Nút 123, AA nhớ trạng thái; gắn nhãn nhanh hơn; cửa sổ mở lại đúng vị trí.

### 2.8.2 (13/11/2026)
1. [Mới] Kéo tấm từ nhiều ván, mỗi tấm vào đúng ván dưới; mục Chuyển ván (bấm ván đích, Enter); xoay tấm Tab 90°, Shift+Tab 45°, Ctrl+Tab 15°, Ctrl+Shift+Tab 5°.
2. [Đổi] Bấm đúp ô tên tấm mới đổi tên; bấm một lần vẫn kéo tấm.

### 2.8.1 (12/11/2026)
1. [Cải tiến] Hậu kỳ sâu ghi kết quả nhanh, ưu tiên ít ván hai mặt, xếp ván hai mặt đầy trước; thanh Hậu kỳ sâu hiện tên vật liệu, nút Xong chuyển vật liệu kế.

### 2.8.0 (11/11/2026)
1. [Cải tiến] Báo tấm khuyết mặt làm đường cắt ngắn hơn khối 3D; lỗi xuất NC nêu rõ ván và lý do; báo đường gần khép kín bị hở kèm tọa độ.
2. [Đổi] Vị trí Ngoài và Lật mặt cắt lỗ trong tấm như Tự động.
