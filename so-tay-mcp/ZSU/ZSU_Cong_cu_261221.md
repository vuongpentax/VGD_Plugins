---
ten: ZSU - cong cu
cong_cu: ZSU (bo XSU, xsu.vn)
phien_ban_tham_chieu: 4.9.9 (30/10/2026)
cap_nhat: 2026-12-21
doc_khi: dung tu, ke, do go cong nghiep (van, canh, ngan keo, ban le, lien ket, dan canh, khu dao); can biet lenh ZSU lam gi, chon gi truoc, phim nao
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, 02_Cach_ve_261221.md, ZSU/ZSU_Cap_nhat_261221.md, KSU/KSU_Cong_cu_261221.md, Megasu/Megasu_Cong_cu_261221.md]
---

# ZSU: công cụ và cách dùng

1. **File ni để làm chi:** tra tên đúng của 20 nút ZSU, nút làm gì, cần chọn gì trước, chế độ và phím đã biết, chỗ trùng việc với Megasu.
2. **Không có ở đây:** quy trình dựng cả cái tủ và đưa sang cắt CNC (xem `02_Cach_ve_261221.md` Phần C, mục 40 tới 45), lịch sử từng bản (xem `ZSU/ZSU_Cap_nhat_261221.md`), nesting, in tem, xuất file máy (xem `KSU/KSU_Cong_cu_261221.md`).
3. **Nguồn:** trang chủ https://xsu.vn/ (danh sách 20 nút, bản, máy hỗ trợ), trang Hướng dẫn https://xsu.vn/huong-dan/ (CHỈ có mục cài đặt, kích hoạt chung; KHÔNG có hướng dẫn từng nút), trang Cập nhật https://xsu.vn/cap-nhat/ (nhật ký ZSU 4.0.0 tới 4.9.9 và danh sách yêu cầu). Đọc bằng trình duyệt ngày 21/12/2026. Mọi chức năng, phím trong file ni suy ra từ nhật ký cập nhật, diễn giải bằng lời mình.
4. **Nhãn xác minh** (cùng nghĩa với file Megasu):
   1. **[CT]** đã chạy thử trên máy thật. Hiện CHƯA có lệnh ZSU nào được chạy thử.
   2. **[TL x.y.z]** theo nhật ký bản x.y.z trên xsu.vn.
   3. **[SL]** suy luận của Claude, chưa kiểm; chụp màn hình kiểm khi làm.
   4. **(chưa rõ)** trang không nói; không đoán, thử trên file nháp rồi ghi `03_Bai_hoc.md`.
5. **Vì trang không có hướng dẫn từng nút:** thứ tự bấm trong Phần D đều là [SL]. Mỗi khi chạy thử được một nút, đổi nhãn sang [CT] và ghi thứ tự bấm thật.

---

## Phần A. Thông tin chung về ZSU

1. **Là gì:** bộ công cụ SketchUp để thiết kế và sản xuất nội thất gỗ công nghiệp (tủ, kệ, cánh, ngăn kéo), thuộc bộ XSU cùng RSU (đồ nhựa rỗng) và KSU (nesting, CNC). Anh nói 21/12/2026: ZSU dùng vẽ nội thất đồ gỗ công nghiệp. [TL trang chủ]
2. **Bản mới nhất trên trang:** 4.9.9 (30/10/2026). Nhật ký trên trang đi từ 4.0.0 (27/04/2026). [TL]
3. **Máy hỗ trợ:** Windows 7 tới 11 (Win 7, 8 không khuyến nghị, 4.3.3), SketchUp 2021 tới 2027 (2026, 2027 từ 4.9.9). Máy anh dùng SketchUp 2027 nên cần ZSU 4.9.9 trở lên. [TL]
4. **Cài, kích hoạt:** cài bằng Extensions Manager của SketchUp; cài xong hiện một thanh công cụ mới. Mở một nút bất kỳ thì hiện bảng Kích hoạt phần mềm để nhập mã. Mã theo máy, dùng được cho mọi bản SketchUp trên máy đó; chuyển máy bằng nút Gỡ kích hoạt trong cài đặt hoặc trang tài khoản XSU. Gỡ phần mềm thì gỡ luôn kích hoạt (4.1.2). [TL trang Hướng dẫn]
5. **Mạng:** cần mạng khi kích hoạt và cập nhật; bản 4.3.0 sửa lỗi sai hình khi mất mạng giữa phiên, nên giữ mạng ổn định khi dùng. [TL 4.3.0] [SL]
6. **Cập nhật:** nút Kiểm tra cập nhật trong cài đặt chung, hoặc tải bộ cài mới ở trang chủ; cài tay thì nên gỡ hẳn bản cũ trước. [TL trang Hướng dẫn]
7. **Không có API công khai:** trang không nói gì về API Ruby. MCP chỉ dùng ZSU qua giao diện (bấm nút, gõ số, phím), không mở hay sửa mã ZSU. [SL]
8. **Chưa xác minh:** máy anh đã cài, kích hoạt ZSU chưa; bản đang cài; vị trí và thứ tự 20 nút trên thanh công cụ (cài đặt cho sắp xếp thứ tự nút, 4.6.0). Hỏi anh hoặc chụp màn hình trước khi làm.
9. **Dùng cùng plugin khác:** nhật ký nhiều lần nhắc ABF (một plugin tủ khác) và Dynamic Component: ZSU sửa nhiều lỗi xung đột với ABF (4.5.5), có lệnh rã Dynamic Component (4.7.3). [TL]

## Phần B. Giao diện và phím chung

1. **Bảng thông số trên màn hình:** khi chạy một nút, các chế độ, thông số, cài đặt mẫu hiện ngay trong vùng vẽ; có nút mở, sửa cài đặt mẫu trên khung nhìn; tắt bớt được Cài đặt mẫu, Chế độ, Thông số (4.0.0). Hướng dẫn ngắn hiện ở phía dưới khi chạy (4.8.6). [TL]
2. **Bảng cài đặt riêng:** giao diện sáng hoặc tối (tối chính thức từ 4.3.7); co giãn theo tỷ lệ màn hình Windows (4.6.5). Phím **Tab** thay nút thu gọn danh mục trong bảng cài đặt (4.7.1). [TL]
3. **Cài đặt mẫu:** mỗi nút có danh sách cài đặt mẫu (preset) để chọn nhanh bộ thông số; đồng bộ, tải lên cài đặt (4.9.9 sửa lỗi đồng bộ làm mất cài đặt: sao lưu trước khi đồng bộ [SL]). [TL]
4. **Ghi nhớ:** nhớ chế độ cuối khi thoát nút (4.0.0). [TL]
5. **Phím chung đã thấy trong nhật ký** (nghĩa khác nhau theo từng nút, xem Phần C): Tab đổi chế độ hoặc phương pháp; Ctrl áp đối xứng, xuyên, hoặc chế độ phụ; Shift ép kiểu hoặc khóa trục; Alt chế độ phụ hoặc xóa; Enter xác nhận trên vùng chọn sẵn; phím mũi tên khóa trục (Co kéo). [TL]
6. **Nhập số:** ô số trên bảng thông số; nút cộng trừ cạnh ô; chuột phải nút cộng trừ đưa về mặc định (4.9.9 sửa lỗi nhầm ô). Gõ chữ vào ô số từng gây lỗi (sửa 4.9.9), luôn gõ số. [TL] Cách gõ số vào ô Measurements của SketchUp: (chưa rõ).
7. **Layer, instance:** nhiều nút cho đặt tên instance và layer (tag) cho phần tạo ra (chặn, hèm đáy, chốt, tiết diện tùy chỉnh); KSU dùng các tên này khi nesting và xuất CNC. Đặt tên layer dạng số từng gây lỗi (sửa 4.3.5, 4.4.6). [TL] [SL]
8. **Tô màu cạnh bị chặn dán cạnh:** mặc định bật, mọi nút dùng chung màu ở Dán cạnh (4.7.5). [TL]

---

## Phần C. Bảng 20 nút ZSU

Cột: **Nút** (tên tiếng Việt trên trang, tên cũ trong ngoặc) | **Làm gì** | **Chọn trước / đầu vào** | **Chế độ, thông số, phím** | **Xác minh**. Tên nút giữ đúng như trang ghi.

### C1. Tạo và sửa ván
| Nút | Làm gì | Chọn trước | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Tạo ván | Dựng tấm ván từ mặt hoặc vùng không gian (giữa các ván khác) | Rê chuột vào mặt, vùng; hoặc chọn mặt rồi Enter | Chọn mặt mở rộng: phím Alt (trước 4.1.1 là Shift); Tạo ván nhanh (4.1.7); Tạo component (4.0.0); sao chép tên từ ván gốc (4.7.9); tự xoay vân (mặc định bật 4.8.3); ô Khoảng cách; nhận mặt bo góc, vát, rẻ quạt, có lỗ khoét | [TL 4.0.0 tới 4.9.9] |
| Độ dày | Đổi độ dày ván | Bấm vào ván | Ô Độ dày; hộp Sửa độ dày; không nhập 0 hay số âm | [TL 4.0.0, 4.9.9] |
| Co kéo | Kéo dài, co ván mà giữ độ dày và chi tiết gia công | Ván, cạnh, chùm điểm | Co kéo chùm điểm (4.6.0), giữ Ctrl quét thêm điểm (4.6.7); khóa trục bằng phím mũi tên (4.6.1, 4.9.7); Ctrl sang chế độ co kéo mọi cạnh (4.8.6); co kéo chuỗi mặt cong, chỉ trong vùng chọn (4.6.1); scale không đổi độ dày (4.6.7); bắt điểm đường dóng (4.6.8) | [TL 4.6.0 tới 4.9.7] |
| Phục hồi (cũ: Khôi phục ván) | Đưa ván về trạng thái sạch | Ván | Phục hồi hoàn toàn; Xóa liên kết và tiết diện; Xóa mặt và nét thừa; ô Xóa cạnh ngắn hơn | [TL 4.0.0, 4.4.9] |
| Bo góc | Bo hoặc vát góc ván | Góc ván | Tab đổi kiểu bo (4.5.0); giữ Shift bo mọi góc hợp lệ (4.0.0); giữ Ctrl phục hồi góc đã bo (4.3.4); Cấp độ mịn 1 tới 10; phục hồi được góc lõm, góc khử dao (4.5.2) | [TL 4.0.0, 4.3.4, 4.5.0] |
| Nối ván | Nối hai đoạn ván bằng mộng (vd đuôi cá) | Chọn ván rồi Enter, hoặc bấm chuột khi chưa chọn | Tab đổi chiều nối; Enter tạo mộng; xử lý hàng loạt (4.5.1); Bào mỏng mặt trong hoặc ngoài, Mở rộng tiết diện (4.2.7); Chặn dán cạnh nối; mộng lệch căn một đầu; cảnh báo Bo góc lớn hơn nửa Chiều sâu | [TL 4.2.2 tới 4.9.4] |

### C2. Cánh, khung, ngăn kéo, bản lề
| Nút | Làm gì | Chọn trước | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Tạo cánh | Dựng cánh tủ vào ô; chia một ô thành nhiều cánh | Ô (mặt) của thùng tủ | Phương pháp vẽ Tự do, 2 điểm, 3 điểm; Tab chuyển chế độ tổng thể và nội bộ, đổi mặt trong ngoài; Ctrl đổi hướng chia; Alt đổi vị trí chia (4.0.0); Chia cánh, Hở giữa các cánh (số âm cho cánh lùa, 4.0.4), Hở biên ngoài, căn khoảng hở; Cánh cách mặt gốc; Mô phỏng kính; không thoát lệnh sau khi tạo (4.5.9) | [TL 4.0.0 tới 4.9.9] |
| Đục khung | Khoét lòng ván thành khung (cánh khung kính) | Ván, hoặc chọn nhiều ván trước để làm hàng loạt (4.2.1) | Chiều rộng khung; Chiều rộng tối thiểu; Bo góc trong; offset kính; Mô phỏng kính; Khử dao cho hèm kính, Đường kính dao (4.2.3, 4.5.1); Sử dụng tiết diện; kiểu chia khung, chia khung có sẵn (4.8.5) | [TL 4.0.0 tới 4.9.9] |
| Ngăn kéo | Dựng hộc ngăn kéo trong thùng tủ | Ô thùng tủ (cả thùng Dynamic Component) | Tab chuyển hai phương pháp vẽ (4.8.7); tạo nhanh (4.7.3); chia số ngăn theo chiều ngang, chặn trên, chặn giữa (4.8.6), chiều cao, instance, layer của chặn (4.9.0); chiều cao cố định của hộc; kiểu đáy âm, đáy ngậm hồi, đáy lùa âm 3 hoặc 4 thành, rãnh lùa đáy (kéo dài, mở rộng), hèm đáy; hạ thành trước; đánh dấu ray (hông, thành riêng, kiểu rãnh), chiều dài ray, giới hạn độ dài ray; cách hai đầu số âm; nhận chiều ngăn theo góc nhìn | [TL 4.7.3 tới 4.9.9] |
| Bản lề | Đánh bản lề, chén, khoan mồi, dấu hướng mở lên cánh và hồi | Mặt cánh (trước hoặc sau đều được, 4.1.4) | Tab đổi loại bản lề (trước 4.1.1 là Ctrl); loại Tự động, thủ công (4.6.3); Số lượng; Số lượng = 0 chỉ đánh dấu hướng mở; Kiểu đánh dấu bản lề; Chén viên thuốc; khoan mồi hông tủ, Đường kính; tránh đợt, khoảng cách tránh đợt, hướng tránh, tránh xà ngang; cách hai đầu trên, dưới riêng (4.6.8) | [TL 4.0.0 tới 4.9.9] |

### C3. Gia công trên ván (rãnh, mộng, liên kết, khử dao)
| Nút | Làm gì | Chọn trước | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Bào rãnh | Đánh rãnh, soi rãnh trên ván (rãnh hậu, rãnh LED, rãnh luồn dây) | Cạnh, đường trên ván | Giữ Shift ép rãnh thẳng (4.0.0); giữ Alt xóa rãnh đã tạo (4.6.2); rãnh cong theo ván bo góc, rãnh lệch cố định một đầu, cạnh cong dạng khuyên; nhiều rãnh trên đường cong kín; khe LED nổi, mô phỏng LED; rãnh luồn dây điện, đánh mặt đối diện, Rãnh cách mép (số âm được); Lỗ cắt xuyên hồi, Mở rộng lỗ (số âm thu nhỏ, 4.9.8); khấu hồi giữa theo các chiều; Undo theo từng cú bấm (4.2.9) | [TL 4.0.0 tới 4.9.9] |
| Mộng gỗ (cũ: Mộng liên kết) | Đánh mộng âm dương giữa các ván chạm nhau | Cạnh ván | Chế độ Tạo mộng, Xóa mộng (4.0.0); Shift tạo mộng âm (tác động vùng chọn); Ctrl đánh đối xứng cạnh đối diện; số lượng mộng (không nhập 0); lỗ khoan mồi, đặt phía trên (4.2.2); Hướng khoan có Giữa; Cạnh dài tối thiểu; Chặn dán cạnh mộng (4.2.8); Cô lập đối tượng; Ctrl+Z xóa mộng vừa đánh (4.1.3) | [TL 4.0.0 tới 4.9.9] |
| Liên kết (cũ: Liên kết ngang) | Đánh liên kết tháo lắp (cam, chốt, ốc khóa, khoan ngang) giữa các ván | Cạnh ván tiếp giáp | Chế độ Tạo, Sửa (Đảo mặt), Xóa liên kết; giữ Alt đảo mặt liên kết, tạo mặt đánh liên kết (4.0.3); Ctrl đánh đối xứng cạnh đối diện; Shift bắt điểm; số liên kết; Cạnh dài tối thiểu; chốt chính, chốt phụ (xoay đối xứng hai đầu cạnh, 4.9.8); chốt đợt; mô phỏng khoan ngang (dữ liệu khoan ngang luôn ghi cho KSU in tem, 4.5.6); tiết diện tùy chỉnh có instance, layer (4.9.2); tự xóa liên kết cũ trùng chỗ (4.7.5); Cô lập đối tượng | [TL 4.0.0 tới 4.9.9] |
| Tiết diện | Gắn tiết diện gia công (vector 2D) lên ván để CNC đọc | Mặt ván | Giữ Ctrl đánh xuyên ván (4.8.6); đánh theo lưới (4.7.9); Shift khóa trục đang dóng; bắt điểm vuông góc cạnh, vào nét dựng, hiện khoảng cách; tiết diện tùy chỉnh, gắn vector tùy chỉnh (4.7.6, 4.7.7); di chuyển tiết diện đã đánh, Delete xóa | [TL 4.7.6 tới 4.9.6] |
| Âm dương (cũ: Ngàm âm dương) | Khấu ngàm âm dương giữa các ván, kèm khử dao | Ván (chọn sau khi chạy lệnh được, 4.0.0) | Hở cạnh thêm; Sử dụng tiết diện; Sửa lỗi và dọn rác, Xóa mặt phía trong (mặc định bật); Chặn dán cạnh phía trong (4.2.0); ván chập đôi, chập ba (4.5.8) | [TL 4.0.0 tới 4.9.7] |
| Khử dao | Khoét tai ở góc trong để dao tròn CNC cắt lọt (tròn, vuông, giữa góc) | Góc trong, tiết diện 2D (4.7.2) | Vị trí khử dao (nhớ theo cài đặt mẫu); Khấu sâu thêm; Chặn dán cạnh góc khử (4.2.7); khử dao hàng loạt; xuất DXF cho máy CNC (sửa đoạn thừa 4.9.8) | [TL 4.0.0 tới 4.9.9] |
| Khấu ván | Dùng một thanh (dao khấu) cắt khấu vào ván khác | Dao khấu và ván bị khấu | Tab khi bắt đầu để đổi dao khấu và vật bị khấu (4.6.5); Khấu thêm theo chiều dày và theo chiều tiết diện, hai số riêng (4.5.0); Sử dụng tiết diện, Khấu ván tự động, Cô lập đối tượng (4.6.8); Khử dao sau khấu; tự tách khối khi ván đứt rời (mặc định bật 4.7.2); khấu hàng loạt; màu tiết diện khấu | [TL 4.0.0 tới 4.9.9] |

### C4. Uốn cong, dán cạnh, cài đặt
| Nút | Làm gì | Chọn trước | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Uốn cong (cũ: Đường xẻ rãnh) | Làm ván uốn cong để sản xuất: xẻ rãnh hoặc bào nền mặt sau, tấm lót, xương dưỡng | Ván cong, cạnh cong; tấm trải phẳng đã có rãnh khấu (4.9.8) | Chế độ Xẻ rãnh (tự động, thủ công hai nét kể cả không song song), Bào nền + Đường bảo vệ; tấm lót (Alt đảo chiều; chừa khoảng 15 mm hai đầu); xương dưỡng (hiện ở xem trước; bán kính dưới 60 mm sửa 4.6.6); Cách mép; mở rộng biên; thịt thừa hai đầu; độ nhạy 1 tới 10; tự nhận chiều uốn xuôi, ngược; Xóa khối tham chiếu, Nhóm khối kết quả; instance, layer ván chính; chặn dán cạnh; xẻ tự động hình chóp cụt, bồn tắm (4.3.0) | [TL 4.0.0 tới 4.9.9] |
| Dán cạnh | Gán chỉ dán cạnh cho từng cạnh ván, đánh dấu, thống kê | Ván, nhóm tủ | Alt bật tắt chế độ xóa dán cạnh (4.6.9); chế độ Chặn cạnh, chọn nhiều tấm rồi Enter để chặn hàng loạt (4.9.8); Enter cập nhật hiển thị; dán bổ sung cạnh sót; độ dày cạnh số âm để bù cạnh vát (4.9.8); loại tay vát, chập đôi; kiểu đánh dấu dán cạnh; tên hiển thị, tên thống kê tùy chỉnh; Ván dày tối thiểu (không để 0); ẩn mặt ván; ghi đè, cạnh đổ | [TL 4.4.4 tới 4.9.9] |
| Cài đặt | Cài đặt chung của cả bộ | Không | Cô lập đối tượng (4.8.6), Chế độ scale đơn giản (4.6.4), cả hai riêng cho từng model đang mở (4.9.9); chuẩn hóa vật liệu (nhận chiều dọc, ngang của vân, 4.9.1); lọc tấm trùng nhau (4.8.3); rã Dynamic Component (4.7.3); sắp thứ tự nút (4.6.0); màu cảnh báo; giao diện tối; Kiểm tra cập nhật; Gỡ kích hoạt; phục hồi bản cũ | [TL 4.0.0 tới 4.9.9] |

---

## Phần D. Khối chi tiết cho nút hay dùng

Khuôn: **Đầu vào** · **Các bước [SL]** · **Kiểm** · **Lỗi hay gặp** · **Xác minh**. Trang không có hướng dẫn từng nút, nên thứ tự bấm đều là [SL] tới khi chạy thử.

### D1. Tạo ván
1. **Đầu vào:** khối thùng tủ phác bằng mặt (Megasu hoặc SketchUp), hoặc các ván đã có để Tạo ván chèn vào khoảng trống giữa chúng.
2. **Các bước [SL]:** bấm Tạo ván → chọn cài đặt mẫu, đặt độ dày → rê chuột lên mặt hoặc vùng (Alt để chọn mặt mở rộng) → bấm để dựng. Có sẵn mặt đang chọn thì Enter để dựng từ các mặt đó (4.0.0).
3. **Kiểm:** ván đúng độ dày, đúng vị trí, vân xoay đúng chiều; mỗi ván là một group riêng [SL].
4. **Lỗi hay gặp:** vùng chọn lệch khi rê giữa các tủ là bản sao của nhau, hoặc trên ván bị scale (đã sửa 4.9.9, nhưng tránh scale tủ bằng Scale của SketchUp, dùng Chế độ scale đơn giản hoặc Co kéo [SL]).
5. **Xác minh:** [TL] tính năng; thứ tự [SL].

### D2. Tạo cánh và chia cánh
1. **Đầu vào:** ô cửa của thùng tủ (mặt trước).
2. **Các bước [SL]:** Tạo cánh → chọn phương pháp vẽ (Tự do, 2 điểm, 3 điểm) → Tab chọn tổng thể hay nội bộ → đặt Hở giữa các cánh, Hở biên ngoài → Ctrl đổi hướng chia, Alt đổi vị trí chia → bấm để dựng. Nút không tự thoát sau khi tạo (4.5.9), Esc để thoát.
3. **Kiểm:** khe hở đều; cánh không chồng nhau; cánh lùa thì Hở giữa các cánh là số âm (4.0.4).
4. **Lỗi hay gặp:** đổi phương pháp vẽ giữa chừng từng làm kẹt (sửa 4.9.9); làm xong một cánh rồi mới đổi chế độ [SL].
5. **Xác minh:** [TL]; thứ tự [SL].

### D3. Ngăn kéo
1. **Đầu vào:** ô thùng tủ dành cho ngăn kéo.
2. **Các bước [SL]:** Ngăn kéo → Tab chọn phương pháp vẽ → chọn kiểu đáy, ray, số ngăn (chia ngang được) → bấm vào ô.
3. **Kiểm:** chiều dài ray hiện ở xem trước (4.7.5) khớp ray định dùng; hướng ngăn kéo đúng mặt trước (nhận theo góc nhìn, 4.8.1): quay camera nhìn thẳng mặt trước trước khi bấm [SL].
4. **Lỗi hay gặp:** ngăn kéo ngược chiều (sửa 4.7.4); thùng Dynamic Component không co giãn sau khi dựng (sửa 4.9.8).
5. **Xác minh:** [TL]; thứ tự [SL].

### D4. Bản lề
1. **Đầu vào:** cánh đã dựng nằm trong thùng.
2. **Các bước [SL]:** Bản lề → Tab chọn loại (Tự động để tự nhận cánh trùm, lọt) → Số lượng → bấm lên mặt cánh. Chỉ cần dấu hướng mở thì Số lượng = 0.
3. **Kiểm:** chén bản lề tránh đợt, tránh xà ngang; khoan mồi hông tủ nằm đúng hồi (module xếp chồng từng đánh nhầm hồi dưới, sửa 4.9.6).
4. **Xác minh:** [TL]; thứ tự [SL].

### D5. Liên kết và Mộng gỗ
1. **Đầu vào:** các ván đã chạm nhau đúng (không hở, không chồng).
2. **Các bước [SL]:** Liên kết → chế độ Tạo → đặt số liên kết, Cạnh dài tối thiểu → bấm cạnh; giữ Ctrl để đánh luôn cạnh đối diện; Alt để đảo mặt. Mộng gỗ tương tự, Shift cho mộng âm.
3. **Kiểm:** không có liên kết trùng chồng ở cạnh chạm hai tấm (lỗi cũ sửa 4.9.9); đếm cam, chốt ở bảng Thống kê của KSU [SL].
4. **Lỗi hay gặp:** lưu cài đặt khi đang Cô lập làm ván khác bị ẩn sau khi thoát (sửa 4.9.9); bấm ra ngoài Cô lập trước khi lưu cài đặt [SL].
5. **Xác minh:** [TL]; thứ tự [SL].

### D6. Dán cạnh
1. **Đầu vào:** tủ đã dựng xong ván, gia công.
2. **Các bước [SL]:** chọn cả tủ → Dán cạnh → chọn loại chỉ (tên, độ dày) → dán; Chặn cạnh cho cạnh không dán (chọn nhiều tấm rồi Enter); Alt để xóa.
3. **Kiểm:** màu cạnh dán hiện đúng; cạnh bị chặn tô màu chặn; mở nhóm thì chỉ thấy màu của tấm trong nhóm (4.9.3).
4. **Xác minh:** [TL]; thứ tự [SL].

### D7. Khử dao (trước khi đưa sang KSU)
1. **Đầu vào:** ván có góc trong (khoét, khấu, mộng).
2. **Các bước [SL]:** Khử dao → chọn kiểu (tròn, vuông, giữa góc) → bấm góc hoặc chạy hàng loạt.
3. **Kiểm:** tai khử dao không làm tấm mất solid (lỗi cũ sửa 4.9.9); khử dao giữ đúng tiết diện vuông hay tròn như cài đặt.
4. **Xác minh:** [TL]; thứ tự [SL].

---

## Phần E. Trùng việc với Megasu và cách MCP dùng ZSU

### E1. Chọn công cụ trong mảng đồ gỗ công nghiệp
1. **Anh nói 21/12/2026:** ZSU để vẽ nội thất đồ gỗ công nghiệp, KSU để nesting CNC. Quy tắc 15/12/2026 "ưu tiên Megasu" vẫn giữ cho dựng hình kiến trúc.
2. **Quy tắc [DUYỆT], anh chốt 21/12/2026:** với tủ, kệ, ván gỗ công nghiệp thì dùng ZSU trước, vì ván ZSU mang dữ liệu gia công (độ dày, dán cạnh, liên kết, tiết diện) mà KSU đọc để nesting và xuất máy; sửa ván ZSU bằng lệnh Megasu hay SketchUp có thể làm mất dữ liệu đó (giống đối tượng tham số Megasu). Megasu dùng cho phần không phải ván (phòng, tường, trần, đồ trang trí) và chuẩn bị khối phác.
3. Bảng dưới là các việc trùng; cột "Nên dùng" theo quy tắc ở mục 2 (cách chia từng việc là [SL], chưa chạy thử).

| Việc | ZSU | Megasu | SketchUp | Nên dùng [SL] |
|---|---|---|---|---|
| Kéo dài, co tủ, ván | Co kéo (giữ độ dày, gia công) | Stretch, Scale | Scale, Move đỉnh | ZSU Co kéo cho ván; Megasu Stretch cho khối không phải ván |
| Bo, vát góc | Bo góc (bo góc ván trên mặt tấm, phục hồi được) | Round Edges, Chamfer Corner (bo cạnh khối 3D) | Không có | ZSU cho ván; Megasu cho đồ trang trí, khối |
| Uốn cong | Uốn cong (xẻ rãnh, xương dưỡng để làm thật) | Bend to Arc, Bend to Surface (chỉ đổi hình) | Không có | ZSU khi cần sản xuất; Megasu khi chỉ diễn họa |
| Làm dày mặt thành tấm | Tạo ván, Độ dày | Thicken, Push Pull | Push/Pull | ZSU cho ván sản xuất |
| Khoét, cắt khấu | Khấu ván, Bào rãnh, Âm dương | Boolean, Intersect | Solid Tools | ZSU, vì có khử dao và khấu thêm cho CNC |
| Dọn ván | Phục hồi | Quick Purge (cũ: Model Purge), Purge Coplanar Edges | Purge | ZSU Phục hồi cho ván; Megasu Quick Purge cho cả model |
| Cô lập để làm việc | Cài đặt > Cô lập đối tượng | Nhóm Visibility | Hide Rest of Model | Cái nào cũng được; nhớ thoát cô lập trước khi lưu cài đặt ZSU |
| Vách trang trí CNC | Không có | Finish, nhóm Pattern 15 mẫu vách CNC (1.6.9) | Không có | Megasu; muốn cắt CNC thì cần xem KSU có đọc được không (chưa rõ) |

### E2. Cách MCP gọi nút ZSU [SL]
1. Chụp màn hình thanh công cụ ZSU, rê chuột để đọc tên từng nút (20 nút, thứ tự có thể đã được anh sắp lại).
2. Chọn đầu vào nếu nút cần (Phần C cột Chọn trước).
3. Bấm nút; chụp màn hình bảng thông số trên vùng vẽ; chọn cài đặt mẫu trước khi gõ số.
4. Dùng Tab, Ctrl, Shift, Alt theo Phần C; gõ số vào ô của bảng (không gõ chữ).
5. Bấm hoặc Enter để dựng; chụp màn hình kiểm; sai thì Ctrl+Z.
6. Esc để thoát nút (một số nút không tự thoát).
7. Không chạy Ruby sửa ván ZSU; không bấm Gỡ kích hoạt, Kiểm tra cập nhật, đồng bộ cài đặt khi anh không bảo.

### E3. Rủi ro
1. Nhật ký là nguồn duy nhất; vị trí nút, bảng thông số thật có thể khác. Chạy thử trên file nháp trước.
2. ZSU ra bản dày (khoảng 100 bản từ 27/04 tới 30/10/2026); danh sách yêu cầu trên trang còn nhiều mục đang làm (xem `ZSU/ZSU_Cap_nhat_261221.md` Phần B).
3. Dữ liệu ZSU cần cho KSU: không explode, không đổi tên group ván bừa; đổi tên bằng Đổi tên của KSU [SL].
