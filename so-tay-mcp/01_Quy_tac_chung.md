---
ten: Quy tac chung
ap_dung_cho: moi cong cu, moi cong trinh
doc_khi: LUON doc truoc khi dung, sau 00_Muc_luc
file_lien_quan: [00_Muc_luc.md, 02_Cach_ve.md, 03_Bai_hoc.md, 05_Rut_kinh_nghiem.md, 06_Cach_lam_viec_va_chay_code.md, 07_Ho_so_do_go.md]
---

# Quy tắc chung, không phụ thuộc công cụ (cập nhật 29/12/2026)

## 1. Chọn công cụ

1. **Ưu tiên Megasu** (anh dặn 15/12/2026). Việc nào Megasu có lệnh thì dùng Megasu: có xem trước, có thanh trượt, nhiều lệnh dựng ra đối tượng tham số sửa lại được.
2. **Lệnh SketchUp chỉ dùng ở ba chỗ:**
   1. Megasu không có lệnh cho việc đó (Intersect Faces, Tags, Outliner, Entity Info, Eraser, Soften Edges...).
   2. Chuẩn bị đầu vào cho lệnh Megasu (lưới trục, mặt nền mái, mặt cần ốp, đường dẫn phào).
   3. Dọn và kiểm sau khi dựng.
3. **Bảng tra "việc nào dùng lệnh nào":** `02_Cach_ve.md` mục 2.
4. **Không đoán tên lệnh.** Tra tên đúng trong file công cụ (`Megasu/Megasu_Cong_cu.md`, `SketchUp/SketchUp_Cong_cu.md`). Tài liệu nhắc tên lạ thì tra bảng tên đổi ở `Megasu/Megasu_Cap_nhat.md`.
5. **Đối tượng tham số Megasu** (Wall, Stair, Roof, Column, Profile, Stamp, Assembly, Finish, Floor) chỉ sửa trong Entity Info. Push Pull (của Megasu lẫn SketchUp), Move đỉnh, Intersect, Solid Tools, Explode hay Ruby đều làm mất tham số.
6. **Ruby:** chỉ dùng API Ruby của SketchUp để dựng khối thô, mặt nền, lưới khi cần số chắc, và để đọc lại kết quả. Không mở, không giải mã, không sửa mã Megasu (điều khoản cấm).
   1. **Gọi lệnh Megasu từ Ruby** như bấm nút trên ribbon: `Megasu::Commands.run(:ten_lenh)` (anh đúc kết 21/12/2026) **[CT]**. Chỉ gọi lệnh có sẵn. Tên lệnh hay đổi sau mỗi bản Megasu: kiểm tên trước khi gọi. Chạy xong thoát công cụ bằng `Sketchup.active_model.select_tool(nil)` rồi mới làm bước khác.
   2. Cách gọi ni là gọi nội bộ, Megasu không công bố làm API chính thức; bản mới có thể đổi hoặc bỏ. Gọi lỗi thì quay về bấm nút trên ribbon.
7. **Đồ gỗ công nghiệp, CNC** (anh nói 21/12/2026: ZSU vẽ nội thất đồ gỗ công nghiệp, KSU nesting CNC): tủ, kệ, ván dùng ZSU; từ model tủ tới file máy dùng KSU; Megasu cho phần không phải ván. Ván ZSU không sửa bằng lệnh Megasu, SketchUp hay Ruby. Chi tiết và chỗ trùng: `02_Cach_ve.md` mục 40 (anh chốt 21/12/2026).

## 2. Hỏi anh trước khi dựng

1. **Cao độ tầng: hỏi anh cao từng tầng cho MỖI công trình** (anh chốt 18/12/2026). Không dùng số mặc định; số 3900, 3300 trong tài liệu chỉ là ví dụ.
2. Loại nhà (nhà ở, nhà xưởng), số tầng, kích thước lô, yêu cầu riêng.
3. Tóm tắt phương án (lưới cột, tường bao, phòng, cửa, cao độ) gửi anh duyệt trước khi dựng lớn.
4. Quy tắc ghi "(chưa có)" trong `02_Cach_ve.md`: hỏi anh, không tự đoán (mái dốc, sân vườn, móng, trần).
5. Thứ tự ưu tiên khi hai nguồn khác nhau: yêu cầu của lần giao việc (kể cả ảnh, DWG mẫu) > quy tắc [DUYỆT] > [ĐỀ XUẤT] > mẫu theo loại nhà.
6. **Việc chưa rõ thì hỏi lại anh, không đoán** (anh đúc kết 21/12/2026).

## 3. Quy ước model

1. **Đơn vị:** mm. Window > Model Info > Units: Decimal, Millimeters, độ chính xác 0mm.
2. **Tag:** mỗi tầng một tag (FL1, FL2...); thêm tag Lưới cho đường gióng trục; gán tag ngay sau mỗi quy trình để tắt bớt khi dựng tiếp.
3. **Tên tầng:** ±0.000 là FL1, rồi FL2, FL3...; cốt sân là GROUND FLOOR (F1, gốc T7).
4. **Mã quy tắc:** giữ mã gốc VTBIM (T1, L4, C1, W1, R1, M1...) khi ghi chú, báo cáo, để tra chéo. Riêng tầng, sàn dùng mã F1 tới F4 (anh chốt 23/12/2026, `02_Cach_ve.md` mục 33).
5. **Màu:** khối tường, sàn trắng (T8); vật liệu chỉ gán khi anh bảo hoặc khi làm phần hoàn thiện.
6. **Kích thước tròn, không số lẻ** (anh đúc kết 21/12/2026).
7. **Vật giống nhau vẽ bằng component:** tạo một lần, đặt nhiều chỗ (anh chốt 18/12/2026).
8. **Đối tượng Megasu và group** (anh chốt 18/12, đúc kết lại 21/12/2026):
   1. Vật làm một lần: để group trần, không bọc thêm cấp.
   2. Vật Megasu cần làm component cho nhiều chỗ: bọc đúng một cấp group trước, rồi tạo component từ group đó. Tạo component thẳng từ đối tượng Megasu thì mất tùy chỉnh.
   3. Thông số đối tượng Megasu (Assembly, Beam...) nằm trong từ điển thuộc tính `PBFence` của group. Tạo bản sao mới để dời thì mất thông số: để nguyên chỗ, hoặc chép thông số bằng tay.
9. **Tên instance ngắn, không đánh số thứ tự** (anh chốt 18/12/2026): "KS đứng", không phải "KS đứng giữa tấm 14".
10. **Chọn lệnh theo tiết diện** (anh chốt 18/12/2026):
   1. Một profile (len chân tường, phào chỉ một đối tượng): Sweep Along Path; đường nhiều cong, góc thì vẽ đường path trước. Beam (Beam from Grid, Beam Along Path) chỉ dùng khi vẽ kết cấu nhà (anh chốt 21/12/2026).
   2. Nhiều profile: Assembly. Assembly chạy liền qua các góc, chỉ ngắt ở chỗ ghép tấm; mối nối silicon dùng lại chính Assembly đó, chỉ bật tắt các rail.
11. **Model đã vẽ thì sửa tại chỗ**, chỉ vẽ lại khi không sửa được (anh chốt 18/12/2026). Vẽ lại toàn bộ dễ hỏng file, để lại component rác. Buộc phải thay thì xóa bản cũ rồi dọn (Megasu Quick Purge, cũ: Model Purge) ngay.
12. **Hatch mặt cắt gắn vào vật liệu chuẩn**, không tạo vật liệu mới chỉ để làm hatch; tên hatch đặt theo vật liệu (anh chốt 18/12/2026). Cách làm: `SketchUp/SketchUp_Cong_cu.md` D7. Riêng hồ sơ đồ gỗ cần mặt cắt một màu xám thì gán hatch xám cho từng group, component (`07_Ho_so_do_go.md` mục 5).

## 4. Vòng dựng chuẩn cho MCP [SL]

1. Đọc `00_Muc_luc.md`, file ni, `05_Rut_kinh_nghiem.md`, rồi đúng file cần cho việc (xem bảng ở Mục lục). Việc nhiều bước hoặc sắp viết mã: thêm `06_Cach_lam_viec_va_chay_code.md`.
2. Hỏi anh những điều ở mục 2; tóm tắt phương án, chờ anh duyệt.
3. Nhắc anh lưu file (Ctrl+S) trước mỗi quy trình lớn và thường xuyên giữa chừng. Chỉ tự lưu (`model.save`, Megasu Backup) khi anh cho phép (`04_Ket_noi_MCP.md` mục 6.4). SketchUp khởi động lại thì kết nối MCP đứt, mất phần chưa lưu.
   0. Trước khi làm: gọi `get_model_info`, kiểm đúng file, đúng tab; mọi thay đổi bằng Ruby bọc `start_operation` ... `commit_operation` để anh Ctrl+Z một lần (`04_Ket_noi_MCP.md` mục 6).
   1. Trước khi dựng ở ngoài: thoát hết group, component đang mở (`model.active_path = nil`). Megasu vẽ vào nhóm đang mở; quên thoát thì vật nằm trong nhóm và lệch tọa độ **[CT]**.
   2. Chọn đúng mặt, cạnh trước khi chạy lệnh cần chọn.
4. Chuẩn bị đầu vào (lưới, mặt, cạnh) bằng lệnh vẽ Megasu, lệnh SketchUp hoặc API Ruby.
5. Chọn đầu vào, gọi lệnh Megasu: `Megasu::Commands.run(:ten_lenh)` khi biết id lệnh, hoặc ô Search, bấm nút trên ribbon (chụp màn hình để thấy nút). Xong thì thoát công cụ (`select_tool(nil)`).
6. Tab đổi chế độ; gõ số vào ô Measurements nếu được; Enter xem trước khi lệnh có xem trước.
7. Chụp màn hình kiểm và đọc kích thước (bounds) của vật ngay sau khi tạo; đúng thì Enter, sai thì Esc hoặc Ctrl+Z. Ctrl+Z không xóa được đối tượng Megasu: phải xóa tay **[CT]**.
8. Chỉnh tham số trong Entity Info.
9. Gán tag, dọn bằng Tags, Outliner.
10. Kiểm theo danh sách ở `02_Cach_ve.md` mục 17.
11. **Sai mà không rõ vì sao: dừng, chụp màn hình, hỏi anh.** Không thử bừa trên công trình thật.
12. Không xóa, không ghi đè thứ anh đã vẽ nếu anh không bảo.
13. Gặp lỗi mới và đã sửa được: ghi một dòng vào `03_Bai_hoc.md`.

## 5. Rủi ro cần nhớ

1. Thứ tự lệnh trong các quy trình phần lớn là suy luận; chạy thử trên file nháp trước khi dùng cho công trình thật.
2. Megasu đổi tên, gộp lệnh rất dày (107 bản trong 32 ngày). Gọi tên cũ thì không thấy nút: đối chiếu bản Megasu trên máy với `Megasu/Megasu_Cap_nhat.md`; SketchUp thì xem `SketchUp/SketchUp_Cap_nhat.md`.
3. Boolean của Megasu và Solid Tools chỉ chạy trên khối kín; đối tượng Megasu có thể không kín, kiểm Entity Info trước.
4. Megasu chỉ chạy trên Windows, SketchUp 2023 tới 2027. Máy anh dùng SketchUp 2027: kiểm đúng tab model trước mỗi lệnh; Ruby 3.4 có thể làm plugin cũ lỗi (xem `SketchUp/SketchUp_Cap_nhat.md` Phần A3).
5. Thanh trượt và chuột phải là chỗ MCP dễ sai nhất; chụp màn hình sau mỗi lần kéo.
6. Không bấm các nút đưa model lên mạng hay cài plugin nếu anh không bảo: Share Model (đăng công khai lên 3D Warehouse), **Share Temporary Link** của Megasu (cũ: **Upload**, đổi tên từ 1.9.5; đưa model lên một chỗ lưu trên mạng rồi chép liên kết).
   1. Không tự bấm **Uninstall Plugin** của Megasu (có từ 2.0.0) **[SL, Claude đề xuất 29/12/2026]**: lệnh gỡ chính Megasu khỏi SketchUp, có chỗ chọn xóa luôn thư viện và cài đặt **[TL]**. Bấm nhầm là mất ribbon, có thể mất mẫu đã lưu.
7. Xóa phần tử cuối cùng trong một group thì group cũng mất theo **[CT]**.
8. Mặt có sẵn đo lại bằng mặt thật trước khi dựng: cột nhô ra làm đo nhầm mặt tường (bài học 18/12/2026).
9. KSU chỉ xuất file DXF, NC vào thư mục; không gửi sang máy CNC, không chạy máy. File máy sai có thể hỏng ván, dao, máy: anh duyệt mô phỏng trước.
