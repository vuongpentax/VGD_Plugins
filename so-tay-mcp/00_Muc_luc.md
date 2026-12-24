---
ten: Muc luc so tay MCP
cap_nhat: 2026-12-23
doc_khi: LUON doc dau tien
file_lien_quan: [CLAUDE.md, 01_Quy_tac_chung_261221.md, 02_Cach_ve_261221.md, 03_Bai_hoc.md, ZSU/ZSU_Cong_cu_261221.md, KSU/KSU_Cong_cu_261221.md, LayOut/LayOut_Cong_cu_261221.md, LayOut/LayOut_API_261221.md]
---

# Mục lục bộ sổ tay vẽ SketchUp bằng MCP

## 1. Đọc gì trước

1. Luôn đọc: file ni, `01_Quy_tac_chung_261221.md` và `05_Rut_kinh_nghiem_261222.md` (anh dặn đọc trước mỗi việc vẽ, sửa model). Phiên mới chưa nối được SketchUp thì đọc `04_Ket_noi_MCP_261221.md` trước.
2. Rồi chỉ mở file cần cho việc đang làm (bảng mục 2). Không cần đọc hết bộ.

## 2. Việc gì đọc file nào

| Việc | File cần đọc |
|---|---|
| Bắt đầu một công trình mới | `01_Quy_tac_chung_261221.md` mục 2, `02_Cach_ve_261221.md` mục 20, 21, 31 hoặc 32 |
| Biết việc này dùng lệnh nào | `02_Cach_ve_261221.md` mục 2 |
| Dựng lưới, cột, dầm, móng | `02_Cach_ve_261221.md` mục 6, 23; `Megasu/Megasu_Cong_cu_261221.md` D1, D2 |
| Dựng tường, cửa | `02_Cach_ve_261221.md` mục 7, 24, 25; `Megasu/Megasu_Cong_cu_261221.md` D3, D4 |
| Dựng sàn, cầu thang | `02_Cach_ve_261221.md` mục 8, 22, 26; `Megasu/Megasu_Cong_cu_261221.md` D5, D6 |
| Dựng WC, phòng, nội thất | `02_Cach_ve_261221.md` mục 27, 28 |
| Dựng mái | `02_Cach_ve_261221.md` mục 9, 29; `Megasu/Megasu_Cong_cu_261221.md` D7 |
| Ốp hoàn thiện, mặt dựng, vật liệu | `02_Cach_ve_261221.md` mục 10; `Megasu/Megasu_Cong_cu_261221.md` C7, C10, D8 |
| Phào, dập, cấu kiện; mặt cong; rải, mảng | `02_Cach_ve_261221.md` mục 11, 12, 13; cụm theo mẫu riêng: `Megasu/Megasu_Cong_cu_261221.md` D12 |
| Nhập model nặng, CAD | `02_Cach_ve_261221.md` mục 14; `SketchUp/SketchUp_Cong_cu_261221.md` D3 |
| Mặt cắt, camera, cảnh, nắng, LayOut | `02_Cach_ve_261221.md` mục 15, 30 |
| Dọn file, kiểm trước khi giao | `02_Cach_ve_261221.md` mục 16, 17 |
| Tra cách bấm một lệnh Megasu | `Megasu/Megasu_Cong_cu_261221.md` |
| Tìm mã lệnh Megasu, lệnh nằm tab nào, lệnh chưa có trong file Công cụ | `Megasu/Megasu_Bang_lenh_261221.md` |
| Ghi chữ, nhãn chữ lên vật (chữ nét đơn) | `Megasu/Megasu_Cong_cu_261221.md` D15 |
| Tên lệnh lạ, không thấy nút | `Megasu/Megasu_Cap_nhat_261221.md` Phần A |
| Lệnh, phím tắt gốc SketchUp | `SketchUp/SketchUp_Cong_cu_261221.md` |
| SketchUp chạy khác tài liệu cũ, lỗi Ruby sau khi lên 2027 | `SketchUp/SketchUp_Cap_nhat_261221.md` |
| Gán phím tắt cho lệnh Megasu | `Megasu/Megasu_Cong_cu_261221.md` Phần E mục 5 |
| Dựng tủ, kệ, đồ gỗ công nghiệp | `02_Cach_ve_261221.md` mục 40, 41, 42; `ZSU/ZSU_Cong_cu_261221.md` |
| Gắn nhãn, nesting, sơ đồ cắt, thống kê, in tem | `02_Cach_ve_261221.md` mục 43; `KSU/KSU_Cong_cu_261221.md` |
| Xuất DXF, NC cho máy CNC | `02_Cach_ve_261221.md` mục 44, 45; `KSU/KSU_Cong_cu_261221.md` D6 |
| Nút ZSU, KSU lạ hoặc không thấy | `ZSU/ZSU_Cap_nhat_261221.md`, `KSU/KSU_Cap_nhat_261221.md` Phần A, B |
| Gọi lệnh Megasu bằng Ruby | `Megasu/Megasu_Cong_cu_261221.md` Phần E mục 3, D13, D14 |
| Thanh, dầm, Assembly chạy theo đường | `02_Cach_ve_261221.md` mục 11; `Megasu/Megasu_Cong_cu_261221.md` D13, D14 |
| Hatch mặt cắt theo vật liệu | `SketchUp/SketchUp_Cong_cu_261221.md` D7 |
| Cài MCP cho SketchUp, không nối được, lỗi token, uvx, `eval_ruby` | `04_Ket_noi_MCP_261221.md` |
| Chạy mã Ruby trong SketchUp qua MCP (đơn vị inch, một lần Ctrl+Z) | `04_Ket_noi_MCP_261221.md` mục 5, 6 |
| Đọc kết quả `eval_ruby`, bắt lỗi, quá hạn, chia việc lớn thành nhiều lượt | `04_Ket_noi_MCP_261221.md` mục 9 |
| Thao tác chuột, phím trong cửa sổ LayOut (viewport, kích thước, layer, trang, xuất) | `LayOut/LayOut_Cong_cu_261221.md` (vòng thao tác chuẩn ở Phần E) |
| Dựng, sửa, xuất file .layout bằng Ruby; chọn làm bằng API hay bằng chuột | `LayOut/LayOut_API_261221.md` |
| LayOut chạy khác tài liệu cũ, hàm Ruby LayOut chưa có | `LayOut/LayOut_Cap_nhat_261221.md` |
| Lỗi đã từng gặp | `05_Rut_kinh_nghiem_261222.md` (bài học chung), `03_Bai_hoc.md` (lỗi theo từng lệnh) |
| Map vân, hướng vân, chồng khối, sửa thiết bị và dây điện | `05_Rut_kinh_nghiem_261222.md` |

## 3. Thứ tự ưu tiên công cụ

1. Megasu trước.
2. SketchUp gốc bù chỗ Megasu không có, chuẩn bị đầu vào, dọn và kiểm.
3. API Ruby của SketchUp cho khối thô cần số chắc và để đọc lại kết quả. Lệnh Megasu gọi được từ Ruby như bấm nút: `Megasu::Commands.run(:ten_lenh)` (`Megasu/Megasu_Cong_cu_261221.md` Phần E mục 3).
4. Mảng đồ gỗ công nghiệp (anh nói 21/12/2026): ZSU để vẽ tủ, đồ gỗ; KSU để nesting, xuất CNC. Megasu dùng cho phần không phải ván. Chi tiết, chỗ trùng: `02_Cach_ve_261221.md` mục 40 (anh chốt 21/12/2026).

## 4. Công cụ đang có

| Công cụ | Bản mới nhất sổ tay ghi | Thư mục | File |
|---|---|---|---|
| Megasu | 1.8.2 (23/12/2026) | `Megasu/` | `Megasu_Cong_cu_261221.md`, `Megasu_Bang_lenh_261221.md`, `Megasu_Cap_nhat_261221.md` |
| SketchUp gốc | 2027.0 (21/10/2026); máy anh dùng 2027 | `SketchUp/` | `SketchUp_Cong_cu_261221.md`, `SketchUp_Cap_nhat_261221.md` |
| ZSU (bộ XSU, tủ gỗ công nghiệp) | 4.9.9 (30/10/2026) | `ZSU/` | `ZSU_Cong_cu_261221.md`, `ZSU_Cap_nhat_261221.md` |
| KSU (bộ XSU, nesting, CNC) | 2.9.9 (12/12/2026) | `KSU/` | `KSU_Cong_cu_261221.md`, `KSU_Cap_nhat_261221.md` |
| LayOut (đi kèm SketchUp) | 2027.0 (21/10/2026); máy anh dùng 2027 | `LayOut/` | `LayOut_Cong_cu_261221.md`, `LayOut_API_261221.md`, `LayOut_Cap_nhat_261221.md` |

## 5. Nhãn dùng chung

1. Độ tin cậy: [CT] đã chạy thử; [BL] theo bảng lệnh Megasu trên máy anh; [TL] theo tài liệu; [SL] suy luận; (chưa rõ) không có nguồn.
2. Quy tắc VTBIM: [DUYỆT] bắt buộc; [ĐỀ XUẤT] dùng khi không có yêu cầu khác; (chưa có) hỏi anh.
3. Nguồn lệnh trong Cách vẽ: (MS) Megasu, (SU) SketchUp, (ZSU), (KSU).

## 6. Thêm công cụ mới (ngoài Megasu)

1. Tạo thư mục `<Ten_cong_cu>/`.
2. Trong đó tạo `<Ten_cong_cu>_Cong_cu_yymmdd.md` theo cùng khuôn với file Megasu: khối YAML đầu file, nhãn xác minh, mỗi lệnh có tên chính xác (kèm tên cũ), nhóm, chọn trước, các bước, kiểm kết quả, lỗi hay gặp, trạng thái xác minh.
3. Nếu công cụ ra bản thường xuyên: thêm `<Ten_cong_cu>_Cap_nhat_yymmdd.md` (bảng tên đổi ở đầu, lịch sử bản mới nhất ở trên).
4. Thêm một dòng vào bảng mục 4 và các dòng việc liên quan ở mục 2 của file ni.
5. Quy trình trong `02_Cach_ve_261221.md` gọi lệnh theo tên và trỏ về file công cụ; không chép cách bấm vào Cách vẽ.

## 7. Cập nhật bộ sổ tay

1. Tên file kèm ngày ở cuối dạng `_yymmdd`. Khi làm lại bản mới thì đổi ngày ở tên file và trong bảng ni.
2. Megasu hay SketchUp ra bản đổi tên lệnh: sửa file Cập nhật và file Công cụ của công cụ đó cùng lúc; Cách vẽ chỉ sửa khi quy trình đổi.
3. Không chép cùng một nội dung vào hai file; dẫn chéo bằng tên file và số mục.

## 8. Đổi ở bản 261221 (21/12/2026)

1. Megasu lên 1.7.2: thêm 4 bản 1.6.9 tới 1.7.2 vào `Megasu/Megasu_Cap_nhat_261221.md`. Không có lệnh đổi tên.
2. `Megasu/Megasu_Cong_cu_261221.md`: thêm Offset Line, Smooth, Make Faces, Assign Shortcut, Door from Face; sửa Push Pull, Assembly, Finish, First-Person View; thêm khối D12 Create Assembly.
3. `02_Cach_ve_261221.md`: dùng Door/Window from Face cho ô khoét sẵn (mục 7, 25), Create Assembly cho cụm mẫu riêng (mục 11), Smooth của Megasu thay Soften Edges (mục 12). Thứ tự bấm là [SL], chưa chạy thử.
4. Thêm hai thư mục `ZSU/`, `KSU/` (bộ XSU, đọc ở xsu.vn ngày 21/12/2026): mỗi thư mục có file Công cụ và Cập nhật. Trang không có hướng dẫn từng nút, nên cách dùng suy từ nhật ký cập nhật; thứ tự bấm là [SL].
5. `02_Cach_ve_261221.md`: thêm dòng 31 tới 36 ở bảng mục 2 và Phần C (mục 40 tới 45): dựng tủ bằng ZSU, nesting và xuất CNC bằng KSU, checklist trước khi xuất CNC.
6. `01_Quy_tac_chung_261221.md` mục 1: thêm chỗ dùng ZSU, KSU.
7. Bài học anh gửi (đề xuất 18/12 và đúc kết 21/12/2026), đã chọn lọc:
   1. `01_Quy_tac_chung_261221.md`: gọi lệnh Megasu bằng Ruby (mục 1.6); quy ước model mục 3.6 tới 3.12 (số tròn, component, bọc group cho đối tượng Megasu, tên ngắn, Sweep hay Assembly, sửa tại chỗ, hatch theo vật liệu); vòng dựng mục 4 (thoát nhóm, lưu thường xuyên, đọc bounds, Ctrl+Z không xóa đối tượng Megasu); rủi ro mục 5.7, 5.8.
   2. `Megasu/Megasu_Cong_cu_261221.md`: thêm Beam Along Path, Bars from Edges, Build Along Path (Assembly theo đường); Smooth, Build Finish có cách dùng đã chạy thử [CT]; thêm khối D13, D14; Phần E mục 3 gọi lệnh bằng Ruby.
   3. `SketchUp/SketchUp_Cong_cu_261221.md`: thêm khối D7 hatch mặt cắt bằng Ruby.
   4. `02_Cach_ve_261221.md`: mục 10 ốp gạch [CT], mục 11 chọn lệnh theo tiết diện, dòng 12 bảng lệnh.
   5. `03_Bai_hoc.md`: 12 dòng bài học thật, bỏ 2 dòng mẫu.
8. Bảng lệnh Megasu đầy đủ hơn (anh gửi, luồng MCP đối chiếu bảng lệnh trên máy ngày 21/12/2026):
   1. Thêm `Megasu/Megasu_Bang_lenh_261221.md`: đủ 637 lệnh Megasu theo 13 tab, kèm mã lệnh để gọi bằng Ruby, tên tiếng Việt, cần chọn gì trước, kiểu nút, công dụng. Nhãn mới [BL].
   2. `Megasu/Megasu_Cong_cu_261221.md`: thêm khối D15 Chữ nét đơn (`stroke_text`) [CT]; thêm Strip Footing, Stroke Text; sửa sai Normal Line (là nét vuông góc, không phải vẽ nét thường), Divide Grid, Align Texture, Keep Only Text Labels theo bảng lệnh.
   3. `02_Cach_ve_261221.md`: bỏ Normal Line khỏi việc vẽ đường dẫn (mục 2 dòng 1, mục 11); thêm Strip Footing (mục 2 dòng 19, mục 6).
   4. Còn thiếu: tên nhóm trong từng tab; thứ tự bấm của phần lớn lệnh vẫn chưa chạy thử.
9. Cách kết nối MCP với SketchUp (anh gửi 21/12/2026, luồng MCP đã chạy thật): thêm `04_Ket_noi_MCP_261221.md` (plugin MCP for SketchUp `sketchup-mcp2` 0.5.0, cổng 127.0.0.1:9876 có token, uvx, khai báo cho Claude, kiểm tra, công cụ MCP, quy tắc, lỗi hay gặp, an toàn). `01_Quy_tac_chung_261221.md` mục 4.3: đổi thành nhắc anh lưu, chỉ tự lưu khi anh cho phép; thêm kiểm đúng file, bọc `start_operation`.
10. Thêm thư mục `LayOut/` (anh nhờ 21/12/2026, đọc help.sketchup.com, ruby.sketchup.com, extensions.sketchup.com cùng ngày):
   1. `LayOut/LayOut_Cong_cu_261221.md`: giao diện LayOut 2027, phím tắt mặc định, 32 công cụ, cách dùng từng việc, vòng thao tác chuẩn khi Claude điều khiển chuột (Phần E), danh sách chỗ chưa xác minh. Chưa chạy thử trên máy anh.
   2. `LayOut/LayOut_API_261221.md`: Ruby API (module `Layout`, chạy trong SketchUp, gọi được qua MCP `eval_ruby`), C API, `Sketchup.send_to_layout`; mã mẫu [SL]; bảng khi nào dùng API, khi nào dùng chuột.
   3. `LayOut/LayOut_Cap_nhat_261221.md`: thay đổi LayOut 2024.0 tới 2027.0.
   4. `02_Cach_ve_261221.md` mục 15 bước 6: trỏ sang thư mục `LayOut/`.
11. Megasu lên 1.7.6 (22/12/2026, đọc trang cập nhật tiếng Anh):
   1. `Megasu/Megasu_Cap_nhat_261221.md`: thêm 4 bản 1.7.3 tới 1.7.6; Phần A thêm lệnh gộp, thay: Center Point, Convert, Quadrangulate, Match Axes, Match Origin, Live Measure.
   2. `Megasu/Megasu_Cong_cu_261221.md`: thêm Center Point, Convert, Face Normal Guide, Quadrangulate, Draw Grid, Match Axes, Match Origin; sửa Move (bấm 2 điểm), Lattice Deform, Stair From Faces, Live Measure.
   3. `Megasu/Megasu_Bang_lenh_261221.md`: thêm bảng đổi ở đầu file; 12 mã cũ ghi "đã gộp hoặc thay". Mã Ruby của lệnh mới chưa xác minh: cần luồng MCP liệt kê lại bảng lệnh trên máy.
   4. Tên file giữ đuôi `_261221` để các chỗ dẫn chéo không đổi.
12. Sổ rút kinh nghiệm dựng hình (anh gửi 22/12/2026): thêm `05_Rut_kinh_nghiem_261222.md`, giữ nguyên nội dung anh viết (đổi gạch đầu dòng sang đánh số), thêm phần liên hệ với các file khác. Thêm vào mục 1 (luôn đọc) và mục 2. Chỗ khác nhau về việc tự lưu file: làm theo chỗ chặt hơn, hỏi anh trước.
13. Megasu lên 1.8.2 (23/12/2026, đọc trang cập nhật tiếng Anh):
   1. `Megasu/Megasu_Cap_nhat_261221.md`: thêm 6 bản 1.7.7 tới 1.8.2; Phần A thêm đổi tên Model Purge thành Quick Purge (1.7.7), 2 Point Guide thành Guide Line (1.8.0).
   2. `Megasu/Megasu_Cong_cu_261221.md`: thêm Upload, Guide Rectangle, Guide Box; đổi tên Quick Purge, Guide Line (cả khối D1, D11); sửa Edit Vertices, Inflate, Tufted Inflate, Extrude to Face, Subdivide Mesh, Loft, Round Edges, Purge Coplanar Edges, Paint Deep, Automatic Dimension, Measure Clearance, Split View.
   3. `Megasu/Megasu_Bang_lenh_261221.md`: bảng đổi ở đầu file thêm 5 dòng; `model_purge`, `guide_2_point` ghi "đã đổi tên". Mã Ruby của lệnh mới và lệnh đổi tên chưa xác minh.
   4. Tên lệnh cũ ở `01_Quy_tac_chung_261221.md`, `02_Cach_ve_261221.md`, `ZSU/ZSU_Cong_cu_261221.md`, `SketchUp/SketchUp_Cong_cu_261221.md` đổi theo tên mới, kèm tên cũ trong ngoặc.
