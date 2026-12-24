---
ten: KSU - cong cu
cong_cu: KSU (bo XSU, xsu.vn)
phien_ban_tham_chieu: 2.9.9 (12/12/2026)
cap_nhat: 2026-12-21
doc_khi: dua tu ZSU sang cat CNC - gan nhan, doi ten, nesting, sua so do cat, chong bay, thong ke, in tem, xuat DXF hoac NC
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, 02_Cach_ve_261221.md, KSU/KSU_Cap_nhat_261221.md, ZSU/ZSU_Cong_cu_261221.md]
---

# KSU: công cụ và cách dùng

1. **File ni để làm chi:** tra tên đúng của 15 nút KSU, nút làm gì, đầu vào, chế độ và phím đã biết.
2. **Không có ở đây:** dựng tủ (xem `ZSU/ZSU_Cong_cu_261221.md`), quy trình từ tủ tới file máy (xem `02_Cach_ve_261221.md` mục 43, 44), lịch sử từng bản (xem `KSU/KSU_Cap_nhat_261221.md`).
3. **Nguồn:** trang chủ https://xsu.vn/ (thẻ KSU: 15 nút, bản 2.9.9), trang Hướng dẫn (chỉ có cài đặt, kích hoạt chung), trang Cập nhật https://xsu.vn/cap-nhat/ thẻ KSU (nhật ký 1.0.0 tới 2.9.9 và danh sách yêu cầu). Đọc bằng trình duyệt ngày 21/12/2026. Diễn giải bằng lời mình.
4. **Nhãn xác minh:** [CT] chạy thử (hiện CHƯA có); [TL x.y.z] theo nhật ký bản x.y.z; [SL] suy luận; (chưa rõ) trang không nói.
5. **Trang không có hướng dẫn từng nút;** thứ tự bấm trong Phần D đều là [SL].

---

## Phần A. Thông tin chung về KSU

1. **Là gì:** công cụ SketchUp để gắn nhãn tấm, nesting (xếp tấm lên khổ ván), sửa và tối ưu sơ đồ cắt sau nesting, thống kê, in tem nhãn và xuất file cho máy CNC (DXF, NC/G-code). Anh nói 21/12/2026: KSU để nesting CNC. [TL trang chủ]
2. **Bản mới nhất trên trang:** 2.9.9 (12/12/2026). Bản đầu 1.0.0 (01/06/2026); 2.0.0 (02/09/2026) là bản 2 viết lại mã. [TL]
3. **Máy hỗ trợ:** Windows 7 tới 11, SketchUp 2021 tới 2027 (2026, 2027 từ 2.5.6). [TL]
4. **Cài, kích hoạt, cập nhật:** giống ZSU (xem `ZSU/ZSU_Cong_cu_261221.md` Phần A mục 4 tới 6): Extensions Manager, mã kích hoạt theo máy, Gỡ kích hoạt, Kiểm tra cập nhật. [TL]
5. **Đi cùng ZSU:** KSU đọc dữ liệu ZSU (dán cạnh, cạnh chập đôi, liên kết, khoan ngang, bản lề, rãnh LED, bản lề viên thuốc) để thống kê, in tem, gia công; ZSU 4.7.0 chỉnh thống kê cho tương thích KSU 2. Cũng đọc được model, sơ đồ của ABF. [TL 1.7.1, 2.0.8, ZSU 4.7.0]
6. **Giao diện hợp nhất:** từ 2.2.6, 2.2.7 Nesting, In tem, Thống kê, Gia công gộp vào một cửa sổ; phím F1, F2, F3, F4 chuyển qua lại (2.4.0); xếp tấm, chọn tấm, tối ưu ván, dồn góc, thêm tấm, vẽ cắt cuối cũng có trong giao diện này (2.3.3 tới 2.3.5). Phím nào ứng với chế độ nào: (chưa rõ). [TL]
7. **Chưa xác minh:** máy anh đã cài, kích hoạt KSU chưa; khổ ván, máy CNC, post processor xưởng dùng; dao trên máy. Phải hỏi anh trước khi xuất file máy.

## Phần B. Khái niệm và phím chung

1. **Tấm:** một chi tiết ván (group). **Ván:** một tấm ván nguyên khổ trên sơ đồ (sheet). **Vật liệu:** nhóm ván cùng vật liệu và độ dày; nesting tách theo vật liệu. [TL] [SL]
2. **Nhãn, ID:** mỗi tấm có nhãn và số ID dùng xuyên suốt nesting, tem, file máy. [TL]
3. **Ván hai mặt:** tấm có gia công ở cả hai mặt; sơ đồ có mặt trước, mặt sau, nét cắt góc để lật ván; Lề hai mặt. [TL]
4. **Tấm cách nhau, Tấm cách lề:** khe giữa các tấm, lề quanh ván; cài trong cài đặt chung, dùng chung cho mọi nút (1.8.9); lề từng phía khác nhau; tới 1000 mm (2.5.4). [TL]
5. **Chống bay:** vùng, thứ tự cắt để tấm nhỏ không văng khỏi bàn máy; gán thành layer có số thứ tự. [TL] [SL]
6. **Phủ màu tấm bị lấn:** tấm chồng lấn, tràn lề tô màu cảnh báo ở mọi nút. [TL 1.6.5]
7. **Phím trên sơ đồ Nesting:** Tab xoay tấm 90°, Shift+Tab 45°, Ctrl+Tab 15°, Ctrl+Shift+Tab 5° (2.8.2); giữ Alt lăn chuột xoay 15° mỗi nấc (2.9.3); phím mũi tên dời ván, nhiều ván cùng lúc (2.4.8); Enter xếp lại ván (chỉ hậu kỳ khi bật Tự động hậu kỳ, 2.7.5); Shift+Enter chỉ hậu kỳ (1.4.9); bấm đúp ô tên tấm để đổi tên; giữ Shift khi kéo tấm để trượt theo trục. Phím Del xóa tấm trên sơ đồ: mới là yêu cầu #2072 (16/12), chưa phát hành, đừng dùng. [TL]
8. **Bấm tọa độ trong thông báo** để nhảy tới đúng chỗ lỗi trên ván (2.2.5). [TL]

---

## Phần C. Bảng 15 nút KSU

Cột: **Nút** | **Làm gì** | **Đầu vào** | **Chế độ, thông số, phím** | **Xác minh**.

### C1. Chuẩn bị tấm
| Nút | Làm gì | Đầu vào | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Gắn nhãn | Gắn nhãn, ID cho từng tấm trên model 3D; kiểm nhãn | Model hoặc vùng chọn | Hàng nút Gắn, Sửa, Kiểm nhãn (2.5.3); chuẩn hóa vật liệu (mặc định bật, đồng bộ ZSU); Mặt ưu tiên trong hoặc ngoài; Đảo mặt gắn nhãn; xoay, đảo nhiều nhãn; Liên kết nhãn (nhóm tấm để nesting thành một khối), Xóa liên kết nhãn; Xóa nhãn (không chọn gì là xóa cả model); chỉ cập nhật nhãn đã gắn; tấm chưa tên lấy tên Dynamic Component; tên mặc định cho tấm chưa tên; giữ Ctrl để chọn thêm | [TL 1.4.5 tới 2.9.9] |
| Đổi tên | Đổi tên hàng loạt tấm, tủ, khối; gợi ý theo tấm tương tự | Tấm đang chọn | Bốn cột Tiền tố, Tên mới, Hậu tố, Ghi chú N1 N2 N3, mỗi cột lưu mẫu (Enter trong ô); bấm nhiều mẫu để ghép, Enter = Áp dụng; nút AA viết hoa, 123 đánh số, KT nối Dài x Rộng (2.9.8); Ctrl+C, Ctrl+V nhiều dòng; Ctrl+Z hoàn tác; chuột phải: Cô lập tấm đang chọn, Chọn tấm cùng tiền tố; Tự động ẩn tấm vừa đổi; rê ô ID để xóa ID hoặc gắn nhãn (Shift cho mọi dòng chọn); bấm tiêu đề cột để sắp xếp; đổi tên tự gắn lại nhãn và đổi cả bản sao trong sơ đồ | [TL 2.6.2 tới 2.9.8] |

### C2. Nesting và sửa sơ đồ
| Nút | Làm gì | Đầu vào | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Nesting | Xếp các tấm đã gắn nhãn lên khổ ván, tách theo vật liệu; ra Sơ đồ Nesting | Model (hoặc tấm đang chọn) | Khổ ván (số lẻ được); Tấm cách nhau, Tấm cách lề, Lề hai mặt; cột Xoay tấm (Tất cả; Bao gồm, Loại trừ, Không theo từ khóa); nesting cả đối tượng ẩn (tùy chọn); Tự động hậu kỳ; **Hậu kỳ sâu** (dồn tấm về ít ván, tận dụng chỗ trống trong tấm khuyết, chữ U; Số luồng CPU; giới hạn phút, mặc định 5; Ưu tiên Gia công: tấm lớn ra mép, nhỏ vào giữa; Tiết kiệm); giãn sơ đồ; chấm màu vật liệu, đổi tên vật liệu trên sơ đồ; công tắc Tên tấm; Chuyển ván (bấm ván đích, Enter); Đồng bộ từ 3D; cảnh báo tấm vượt khổ, tấm ẩn bị bỏ, lỗ khoan lòi viền, tấm thiếu mặt | [TL 1.5.0 tới 2.9.9] |
| Tối ưu ván | Tối ưu lại các ván đã xếp, dồn góc | Ván trên sơ đồ | Góc dồn ván; tự xóa ván thừa (mặc định bật); Tách nhóm hai mặt; Tự động sửa vị trí tấm hai mặt; Ngoại trừ tên tấm (xoay mọi tấm trừ tên trong danh sách); thứ tự dồn ván theo tên; cảnh báo tấm vượt khổ trước khi tối ưu; Shift+Enter chỉ hậu kỳ | [TL 1.0.2 tới 2.7.4] |
| Xếp tấm | Kéo thả, xoay tấm trên sơ đồ bằng tay | Tấm trên sơ đồ | Tự hút đúng khe khi kéo gần tấm khác hoặc lề (2.6.2); Shift khi kéo trượt theo trục; kéo tấm từ nhiều ván, mỗi tấm vào đúng ván dưới (2.8.2); Tab xoay (góc mỗi lần nhấn chỉnh được); nút dồn góc, dồn cạnh; Ctrl nhóm các tấm; bấm mặt sau để lật tấm hai mặt; ô VCB nhận `x,y` = Tấm cách nhau, Tấm cách lề (2.9.3); nút + thêm ván | [TL 1.0.5 tới 2.9.9] |
| Chọn tấm | Chọn tấm trên sơ đồ hoặc 3D, cập nhật, thay thế tấm | Sơ đồ, nhãn | Nhập ID để chọn (1.4.1); bấm vào nhãn để cập nhật tấm; thay thế tấm (cả ván hai mặt, dị hình); quét chọn; chọn xuyên group lồng; tấm đang chọn tô màu rõ | [TL 1.2.0 tới 2.9.9] |
| Thêm tấm | Đưa thêm tấm vào sơ đồ đã có | Tấm 3D mới | Ghi đè tấm cũ (1.1.4); Thêm tem nhãn (1.0.5); nhận tấm có dán cạnh, cam chốt, hai mặt | [TL 1.0.5 tới 1.6.7] |
| Xếp hàng | Xếp các ván thành hàng trên sơ đồ | Ván | Hiển thị số lượng ván (1.4.1); dời hàng lên, xuống bằng mũi tên (1.2.0) | [TL 1.3.8, 1.4.1] |
| Nét cắt cuối | Vẽ đường cắt cuối trên ván (cắt phần dư, tấm lưu kho) | Ván | Chế độ Thủ công (mặc định, có bắt điểm) và Tự động; chiều rộng tối thiểu; giữ Shift thêm hoặc xóa hàng loạt; Tấm cách lề riêng, đặt 0 để cắt sát mép (2.9.7) | [TL 1.1.1 tới 2.9.7] |

### C3. Thứ tự cắt, đánh số
| Nút | Làm gì | Đầu vào | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Chống bay | Đánh thứ tự cắt, gán vùng chống bay thành layer có số | Tấm trên sơ đồ | Chế độ Tự động, thủ công (chọn nét, tự do); Chế độ chọn Chạm hoặc Cắt (phải quét qua tấm, 1.2.5); Giới hạn kích thước tấm; nhập thứ tự cắt bằng tay; tắt số thứ tự khi gán layer; nút + hay X (giữ Shift: mọi ván cùng loại; giữ Ctrl: mọi ván mọi vật liệu); mũi tên chọn layer; mỗi vùng một dòng trong Cấu hình layer, dao, chiều chạy, góc hạ dao riêng (2.9.5) | [TL 1.1.1 tới 2.9.5] |
| Đánh số ván | Đánh số tấm, số ván | Sơ đồ | Tính năng Đánh số tấm (1.2.6); ván thêm bằng nút + được đánh lại số (2.9.9) | [TL 1.2.6, 2.9.1, 2.9.9] |

### C4. Đầu ra
| Nút | Làm gì | Đầu vào | Chế độ, thông số, phím | Xác minh |
|---|---|---|---|---|
| Thống kê | Bảng vật tư: ván, dán cạnh (mét, từng cạnh, Dư mỗi đầu), liên kết, cấu kiện, chi phí | Sơ đồ đã nesting (không chọn gì thì chỉ tính phần đã nesting); hoặc vùng chọn | Ctrl+C chép bảng để dán Excel, cạnh vát ghi chữ Vát (2.9.7); Gộp theo loại chỉ; đơn giá, hệ số, thành tiền (nhớ lại); Chi phí khác; Chiều tem cho Cấu kiện | [TL 1.9.4 tới 2.9.7] |
| In tem | In tem nhãn dán lên tấm (QR, sơ đồ tấm, dán cạnh, mốc khoan ngang, ghi chú) | Sơ đồ đã nesting | Tem mẫu 01, 02; kiểu ký hiệu dán cạnh (ký tự, Tên, Hình); Mốc khoan ngang, Chung mốc đầu, Tính sau dán chỉ; Gốc sơ đồ; Ghi chú 1, 2 (lưu theo file); Bìa ghi chú, trang bìa; tem chia theo ván, ô tích để in ván cần (2.9.8); Shift khi bấm In tem in ngược thứ tự; giữ Shift xuất tem dạng ảnh; ẩn độ dày ván; tem tấm lưu kho; máy in nhiệt | [TL 1.7.0 tới 2.9.8] |
| Gia công | Xuất file máy CNC: Xuất DXF và Xuất NC (G-code) theo cấu hình layer, dao, post | Sơ đồ đã nesting | Cấu hình layer (đường dao cắt, bào, hèm, khoan, khắc; ghi chú; Nhập cấu hình); bảng Dao vật lý (End Mill, Drill, V-Bit có cột Góc; Lệnh gọi dao, biến [TOOL_NOTES], [S], [T]); post processor (nạp, chuột phải để xóa; Aspire, ArtCAM .con; mặc định mm); Mô phỏng đường dao 2D, 3D (Ẩn nét, Hiện nét); điểm xuống dao (tự tránh dải lề mỏng hơn 40 mm); Góc ngoài Vuông; Gốc cao độ Mặt bàn; độ sâu theo công thức Z; Mã đẩy ván, Mã gắp phôi; Xuất DXF: Viết hoa tên layer, Thông tin tấm, Bản vẽ tổng hợp; thư mục xuất đặt tên được (mặc định tên file kèm giờ), NC tách theo vật liệu và độ dày; xuất file riêng từng ván, bỏ qua ván | [TL 1.7.7 tới 2.9.8] |
| Cài đặt | Cài đặt chung | Không | Tấm cách nhau, Tấm cách lề, lề từng phía, lề hai mặt; phủ màu tấm; Ẩn nhãn và tiết diện; sắp thứ tự nút; giao diện tối; Đặt lại cài đặt gốc (đưa cả cấu hình Xuất NC về mặc định); Kiểm tra cập nhật; Gỡ kích hoạt | [TL 1.0.2 tới 2.8.3] |

---

## Phần D. Khối chi tiết

Thứ tự bấm đều [SL] tới khi chạy thử.

### D1. Gắn nhãn và kiểm nhãn
1. **Đầu vào:** model tủ dựng bằng ZSU, ván là group, có vật liệu và độ dày.
2. **Các bước [SL]:** Gắn nhãn → chọn Mặt ưu tiên → gắn cả model (hoặc vùng chọn) → bấm nút Kiểm nhãn để tìm tấm thiếu nhãn.
3. **Kiểm:** Kiểm nhãn không báo thiếu; tấm U, L, tam giác nhỏ là chỗ hay sót (2.9.9 còn sửa; yêu cầu #2079 ngày 19/12 còn mở).
4. **Lỗi hay gặp:** tấm siêu nhỏ, tấm ép dẹt làm dừng gắn nhãn (đã sửa 2.5.6, 2.6.7); tấm trong component dùng chung từng thiếu, sai vật liệu (sửa 2.7.9).

### D2. Nesting và Hậu kỳ sâu
1. **Đầu vào:** model đã gắn nhãn đủ; khổ ván, khe, lề do anh cho.
2. **Các bước [SL]:** Nesting → đặt khổ ván, Tấm cách nhau, Tấm cách lề, Lề hai mặt, cột Xoay tấm → chạy → (nếu bật) Hậu kỳ sâu tự chạy, chờ hết giờ (mặc định 5 phút) → đọc cảnh báo cuối.
3. **Kiểm:** không có tấm tô màu lấn; số tấm trên sơ đồ bằng số tấm 3D; cảnh báo tấm vượt khổ, tấm ẩn bị bỏ, lỗ lòi viền được xử lý hết.
4. **Lỗi hay gặp:** đổi sang model khác khi đang nesting thì lượt bị hủy (2.5.6); trong lúc tối ưu, hậu kỳ thì chuột trên sơ đồ bị khóa (2.7.8); tấm tách từ Dynamic Component tự sinh bản chồng khít (yêu cầu #2080, 19/12, chưa sửa).

### D3. Sửa sơ đồ bằng tay
1. **Các bước [SL]:** Xếp tấm hoặc Chọn tấm → kéo tấm (tự hút khe), Tab xoay → Chuyển ván nếu cần → Enter xếp lại ván.
2. **Kiểm:** không tấm nào lấn lề hay lấn vùng Cắt cuối (có cảnh báo, 2.8.2).

### D4. Chống bay, Nét cắt cuối, Đánh số
1. **Các bước [SL]:** Nét cắt cuối (Thủ công hoặc Tự động) → Chống bay (Tự động, kiểm thứ tự) → Đánh số ván.
2. **Kiểm:** mỗi vùng chống bay có dòng riêng trong Cấu hình layer (2.9.5); số chống bay không mất sau Đồng bộ từ 3D (sửa 2.8.6).

### D5. Thống kê, In tem
1. **Các bước [SL]:** mở giao diện hợp nhất → Thống kê → kiểm mét dán cạnh, cam chốt, bản lề → Ctrl+C dán Excel; In tem → chọn mẫu tem → tích ván cần in → In (in ra máy in là việc anh làm).
2. **Lỗi hay gặp:** bản lề của cánh không đưa vào nesting bị sót trong Thống kê (yêu cầu #2071, 16/12, chưa sửa): đếm bản lề ở model 3D [SL].

### D6. Gia công: Xuất DXF, Xuất NC
1. **Đầu vào:** sơ đồ đã xong; cấu hình layer, bảng dao, post processor ĐÚNG máy của xưởng.
2. **Các bước [SL]:** Gia công → kiểm Cấu hình layer → chọn post → Mô phỏng 2D, 3D xem đường dao → đọc cảnh báo (dao quá lớn, đường dao lấn tấm bên cạnh, độ sâu vượt độ dày, đường hở) → Xuất DXF (bật Bản vẽ tổng hợp để kiểm) hoặc Xuất NC vào thư mục.
3. **Kiểm:** mở Bản vẽ tổng hợp kiểm từng ván; không còn cảnh báo đỏ; thư mục NC đánh số 001 theo thứ tự vật liệu.
4. **Bắt buộc:** MCP chỉ xuất file vào thư mục; KHÔNG gửi file sang máy CNC, không chạy máy. File NC sai có thể làm hỏng ván, dao hoặc máy: anh kiểm mô phỏng và duyệt trước khi chạy máy.

---

## Phần E. Trùng việc với Megasu, SketchUp

1. **Megasu không có** nesting, gắn nhãn tấm, in tem, xuất NC. Theo lời anh 21/12/2026, mảng nesting CNC dùng KSU. [TL]
2. **Trùng một phần:**
   1. Đổi tên tấm: KSU Đổi tên (gắn lại nhãn, đổi cả bản trong sơ đồ) thay cho Outliner, Entity Info của SketchUp; với tấm đã gắn nhãn, chỉ đổi tên bằng KSU [SL].
   2. Thống kê: KSU Thống kê thay cho Generate Report của SketchUp (chỉ bản Pro) [SL].
   3. Xuất DXF: KSU Xuất DXF có layer gia công cho máy; Export DWG/DXF của SketchUp Pro không có [SL].
   4. Megasu Finish có 15 mẫu vách CNC (1.6.9) và Slice Evenly chế độ Sheets (cắt tấm cho mô hình lắp ghép): KSU có nesting được các tấm này không, (chưa rõ).
3. **Nên dùng:** KSU cho mọi việc từ gắn nhãn tới xuất file máy; Megasu và SketchUp không làm thay được.
