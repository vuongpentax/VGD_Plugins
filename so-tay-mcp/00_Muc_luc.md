---
ten: Muc luc so tay MCP
doc_khi: LUON doc dau tien
file_lien_quan: [CLAUDE.md, 01_Quy_tac_chung.md, 02_Cach_ve.md, 03_Bai_hoc.md, 04_Ket_noi_MCP.md, 05_Rut_kinh_nghiem.md, 06_Cach_lam_viec_va_chay_code.md, 07_Ho_so_do_go.md, ZSU/ZSU_Cong_cu.md, KSU/KSU_Cong_cu.md, LayOut/LayOut_Cong_cu.md, LayOut/LayOut_API.md]
---

# Mục lục bộ sổ tay vẽ SketchUp bằng MCP (cập nhật 29/12/2026)

## 1. Đọc gì trước

1. Luôn đọc: file ni, `01_Quy_tac_chung.md` và `05_Rut_kinh_nghiem.md` (anh dặn đọc trước mỗi việc vẽ, sửa model). Phiên mới chưa nối được SketchUp thì đọc `04_Ket_noi_MCP.md` trước.
2. Rồi chỉ mở file cần cho việc đang làm (bảng mục 2). Không cần đọc hết bộ.

## 2. Việc gì đọc file nào

| Việc | File cần đọc |
|---|---|
| Bắt đầu một công trình mới | `01_Quy_tac_chung.md` mục 2, `02_Cach_ve.md` mục 20, 21, 31 hoặc 32 |
| Biết việc này dùng lệnh nào | `02_Cach_ve.md` mục 2 |
| Dựng lưới, cột, dầm, móng | `02_Cach_ve.md` mục 6, 23; `Megasu/Megasu_Cong_cu.md` D1, D2 |
| Dựng tường, cửa | `02_Cach_ve.md` mục 7, 24, 25; `Megasu/Megasu_Cong_cu.md` D3, D4 |
| Dựng sàn, cầu thang | `02_Cach_ve.md` mục 8, 22, 26; `Megasu/Megasu_Cong_cu.md` D5, D6 |
| Dựng WC, phòng, nội thất | `02_Cach_ve.md` mục 27, 28 |
| Dựng mái | `02_Cach_ve.md` mục 9, 29; `Megasu/Megasu_Cong_cu.md` D7 |
| Ốp hoàn thiện, mặt dựng, vật liệu | `02_Cach_ve.md` mục 10; `Megasu/Megasu_Cong_cu.md` C7, C10, D8 |
| Phào, dập, cấu kiện; mặt cong; rải, mảng | `02_Cach_ve.md` mục 11, 12, 13; cụm theo mẫu riêng: `Megasu/Megasu_Cong_cu.md` D12 |
| Nhập model nặng, CAD | `02_Cach_ve.md` mục 14; `SketchUp/SketchUp_Cong_cu.md` D3 |
| Mặt cắt, camera, cảnh, nắng, LayOut | `02_Cach_ve.md` mục 15, 30 |
| Dọn file, kiểm trước khi giao | `02_Cach_ve.md` mục 16, 17 |
| Tra cách bấm một lệnh Megasu | `Megasu/Megasu_Cong_cu.md` |
| Tìm mã lệnh Megasu, lệnh nằm tab nào, lệnh chưa có trong file Công cụ | `Megasu/Megasu_Bang_lenh.md` |
| Ghi chữ, nhãn chữ lên vật (chữ nét đơn) | `Megasu/Megasu_Cong_cu.md` D15 |
| Tên lệnh lạ, không thấy nút | `Megasu/Megasu_Cap_nhat.md` Phần A |
| Lệnh, phím tắt gốc SketchUp | `SketchUp/SketchUp_Cong_cu.md` |
| SketchUp chạy khác tài liệu cũ, lỗi Ruby sau khi lên 2027 | `SketchUp/SketchUp_Cap_nhat.md` |
| Gán phím tắt cho lệnh Megasu | `Megasu/Megasu_Cong_cu.md` Phần E mục 5 |
| Dựng tủ, kệ, đồ gỗ công nghiệp | `02_Cach_ve.md` mục 40, 41, 42; `ZSU/ZSU_Cong_cu.md` |
| Gắn nhãn, nesting, sơ đồ cắt, thống kê, in tem | `02_Cach_ve.md` mục 43; `KSU/KSU_Cong_cu.md` |
| Xuất DXF, NC cho máy CNC | `02_Cach_ve.md` mục 44, 45; `KSU/KSU_Cong_cu.md` D6 |
| Nút ZSU, KSU lạ hoặc không thấy | `ZSU/ZSU_Cap_nhat.md`, `KSU/KSU_Cap_nhat.md` Phần A, B |
| Gọi lệnh Megasu bằng Ruby | `Megasu/Megasu_Cong_cu.md` Phần E mục 3, D13, D14 |
| Thanh, dầm, Assembly chạy theo đường | `02_Cach_ve.md` mục 11; `Megasu/Megasu_Cong_cu.md` D13, D14 |
| Hatch mặt cắt theo vật liệu; một màu xám cho hồ sơ đồ gỗ | `SketchUp/SketchUp_Cong_cu.md` D7; `07_Ho_so_do_go.md` mục 5 |
| Cài MCP cho SketchUp, không nối được, lỗi token, uvx, `eval_ruby` | `04_Ket_noi_MCP.md` |
| Chạy mã Ruby trong SketchUp qua MCP (đơn vị inch, một lần Ctrl+Z) | `04_Ket_noi_MCP.md` mục 5, 6 |
| Đọc kết quả `eval_ruby`, bắt lỗi, quá hạn, chia việc lớn thành nhiều lượt | `04_Ket_noi_MCP.md` mục 9 |
| Thao tác chuột, phím trong cửa sổ LayOut (viewport, kích thước, layer, trang, xuất) | `LayOut/LayOut_Cong_cu.md` (vòng thao tác chuẩn ở Phần E) |
| Dựng, sửa, xuất file .layout bằng Ruby; chọn làm bằng API hay bằng chuột | `LayOut/LayOut_API.md` |
| LayOut chạy khác tài liệu cũ, hàm Ruby LayOut chưa có | `LayOut/LayOut_Cap_nhat.md` |
| Nhận việc nhiều bước, làm bộ bản vẽ, diagram lắp ráp | `06_Cach_lam_viec_va_chay_code.md` Phần A; `05_Rut_kinh_nghiem.md` mục 3, 9 |
| Hồ sơ đồ gỗ (HSDG): trang LayOut từng món, mặt cắt xám, mặt bằng bố trí vật dụng, xuất bộ | `07_Ho_so_do_go.md` |
| Sửa tiếp file LayOut anh đã chỉnh tay, file giữ model nhúng cũ | `05_Rut_kinh_nghiem.md` mục 10; `06_Cach_lam_viec_va_chay_code.md` mục B5 |
| Mã mẫu đã chạy thử: sửa model, dựng trang LayOut, xuất PDF nét, kiểm PDF, chép file an toàn | `06_Cach_lam_viec_va_chay_code.md` Phần B |
| Lỗi đã từng gặp | `05_Rut_kinh_nghiem.md` (bài học chung), `03_Bai_hoc.md` (lỗi theo từng lệnh) |
| Map vân, hướng vân, chồng khối, sửa thiết bị và dây điện | `05_Rut_kinh_nghiem.md` mục 4, 5, 8 |

## 3. Thứ tự ưu tiên công cụ

1. Megasu trước.
2. SketchUp gốc bù chỗ Megasu không có, chuẩn bị đầu vào, dọn và kiểm.
3. API Ruby của SketchUp cho khối thô cần số chắc và để đọc lại kết quả. Lệnh Megasu gọi được từ Ruby như bấm nút: `Megasu::Commands.run(:ten_lenh)` (`Megasu/Megasu_Cong_cu.md` Phần E mục 3).
4. Mảng đồ gỗ công nghiệp (anh nói 21/12/2026): ZSU để vẽ tủ, đồ gỗ; KSU để nesting, xuất CNC. Megasu dùng cho phần không phải ván. Chi tiết, chỗ trùng: `02_Cach_ve.md` mục 40 (anh chốt 21/12/2026).

## 4. Công cụ đang có

| Công cụ | Bản mới nhất sổ tay ghi | Thư mục | File |
|---|---|---|---|
| Megasu | 2.0.6 (28/12/2026) | `Megasu/` | `Megasu_Cong_cu.md`, `Megasu_Bang_lenh.md`, `Megasu_Cap_nhat.md` |
| SketchUp gốc | 2027.0 (21/10/2026); máy anh dùng 2027 | `SketchUp/` | `SketchUp_Cong_cu.md`, `SketchUp_Cap_nhat.md` |
| ZSU (bộ XSU, tủ gỗ công nghiệp) | 4.9.9 (30/10/2026) | `ZSU/` | `ZSU_Cong_cu.md`, `ZSU_Cap_nhat.md` |
| KSU (bộ XSU, nesting, CNC) | 2.9.9 (12/12/2026) | `KSU/` | `KSU_Cong_cu.md`, `KSU_Cap_nhat.md` |
| LayOut (đi kèm SketchUp) | 2027.0 (21/10/2026); máy anh dùng 2027 | `LayOut/` | `LayOut_Cong_cu.md`, `LayOut_API.md`, `LayOut_Cap_nhat.md` |

## 5. Nhãn dùng chung

1. Độ tin cậy: [CT] đã chạy thử; [BL] theo bảng lệnh Megasu trên máy anh; [TL] theo tài liệu; [SL] suy luận; (chưa rõ) không có nguồn.
2. Quy tắc VTBIM: [DUYỆT] bắt buộc; [ĐỀ XUẤT] dùng khi không có yêu cầu khác; (chưa có) hỏi anh.
3. Nguồn lệnh trong Cách vẽ: (MS) Megasu, (SU) SketchUp, (ZSU), (KSU).

## 6. Thêm công cụ mới (ngoài Megasu)

1. Tạo thư mục `<Ten_cong_cu>/`.
2. Trong đó tạo `<Ten_cong_cu>_Cong_cu.md` theo cùng khuôn với file Megasu: khối YAML đầu file, ngày cập nhật ở dòng tiêu đề, nhãn xác minh, mỗi lệnh có tên chính xác (kèm tên cũ), nhóm, chọn trước, các bước, kiểm kết quả, lỗi hay gặp, trạng thái xác minh.
3. Nếu công cụ ra bản thường xuyên: thêm `<Ten_cong_cu>_Cap_nhat.md` (bảng tên đổi ở đầu, lịch sử bản mới nhất ở trên).
4. Thêm một dòng vào bảng mục 4 và các dòng việc liên quan ở mục 2 của file ni.
5. Quy trình trong `02_Cach_ve.md` gọi lệnh theo tên và trỏ về file công cụ; không chép cách bấm vào Cách vẽ.

## 7. Cập nhật bộ sổ tay

1. **Tên file cố định, không kèm ngày** (anh chốt 24/12/2026), để agent luôn gọi đúng bản đang dùng. Ngày cập nhật ghi ở **dòng tiêu đề đầu file**, dạng `(cập nhật dd/mm/yyyy)`. Sửa nội dung file nào thì đổi ngày ở tiêu đề file đó.
2. Gặp file cùng tên mà có đuôi ngày là **bản cũ**: không đọc, không dẫn tới, dùng file không đuôi.
3. Bản gốc duy nhất là thư mục `so-tay-mcp/` trên GitHub. Sửa ở đó, không đẻ thêm bản sao tên khác.
4. Megasu hay SketchUp ra bản đổi tên lệnh: sửa file Cập nhật và file Công cụ của công cụ đó cùng lúc; Cách vẽ chỉ sửa khi quy trình đổi hoặc có nhắc tên cũ. Đổi luôn số bản ở bảng mục 4.
5. Không chép cùng một nội dung vào hai file; dẫn chéo bằng tên file và số mục.
6. Repo công khai: không ghi token, tên khách, đường dẫn riêng.

## 8. Lịch sử bộ sổ tay

Ghi mỗi lần một dòng; chi tiết từng chỗ sửa xem lịch sử commit trên GitHub.

| Ngày | Đổi chi |
|---|---|
| 29/12/2026 | Megasu 1.9.6 tới 2.0.6. Tên đổi: Place on Surface (cũ: Place on Face), Cloth (cũ: Cloth Gravity), Insert Vertices (cũ: Add Vertex), Delete Vertex gộp vào Edit Vertices. Cách dùng đổi: Rotate, Push Pull, Symmetry, Section Box, cửa sổ Settings. Lệnh mới: Save Selection, Trim Edges, Trim Boundary, Tangent Lines, Face Cross Line, Helix Ramp, Wave Push Pull, Joystick View. Thêm **Uninstall Plugin** vào danh sách AI không tự bấm (`01_Quy_tac_chung.md` mục 5.6) |
| 26/12/2026 | Megasu 1.9.3 tới 1.9.5: Share Temporary Link (cũ: Upload; vẫn cấm MCP tự bấm, ghi thêm vào `01_Quy_tac_chung.md` mục 5.6), Cross Point (cũ: Intersection Point), Copy Viewport to Clipboard (cũ: Screenshot), Cloth Gravity, Heal Faces, Heal Holes, Heal Corners |
| 25/12/2026 | Megasu 1.8.8 tới 1.9.2: Along Longest Edges, Round Corner, Fill Gap, Unwrap, Camera Mapping, Follow Mapping. Cắt giao khối dùng Boolean của Megasu trước (`02_Cach_ve.md` mục 2 dòng 14) |
| 24/12/2026 (lần 2) | Thêm `07_Ho_so_do_go.md`. `05_Rut_kinh_nghiem.md`: sửa tiếp file đã chỉnh tay, phụ kiện liên kết trong diagram, 8 lỗi mới. `06_Cach_lam_viec_va_chay_code.md` B5: thay chữ, model nhúng |
| 24/12/2026 | Bỏ ngày khỏi tên file, đưa ngày lên tiêu đề. Thêm `06_Cach_lam_viec_va_chay_code.md`. Gộp `05_Rut_kinh_nghiem.md` theo chủ đề, thêm bài học mới. Megasu 1.8.3 tới 1.8.7. Mã tầng sàn F1 tới F4, Zone thay bằng group phòng (`02_Cach_ve.md` mục 33) |
| 23/12/2026 | Megasu 1.7.7 tới 1.8.2. Chạy `eval_ruby` an toàn (`04_Ket_noi_MCP.md` mục 9) |
| 22/12/2026 | Megasu 1.7.3 tới 1.7.6. Thêm sổ rút kinh nghiệm anh viết |
| 21/12/2026 | Megasu 1.6.9 tới 1.7.2, bảng đủ 637 lệnh. Thêm ZSU, KSU (Cách vẽ Phần C), LayOut, cách kết nối MCP, 12 bài học đầu tiên |
| 18/12/2026 | Lập bộ sổ tay |
