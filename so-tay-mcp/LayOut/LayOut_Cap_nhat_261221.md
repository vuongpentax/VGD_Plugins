---
ten: LayOut - cap nhat
cong_cu: LayOut (Windows)
phien_ban_moi_nhat: 2027.0 (cung SketchUp 2027.0, build 27.0.264, 21/10/2026)
nguon: help.sketchup.com ghi chu phat hanh SketchUp Desktop 2024.0, 2025.0, 2026.0, 2027.0 (phan LayOut va API LayOut); doc ngay 21/12/2026
cap_nhat: 2026-12-21
doc_khi: tai lieu cu noi khac voi LayOut tren may anh; nut, phim khong thay hoac chay khac; ma Ruby LayOut loi vi ham chua co o ban cu
file_lien_quan: [00_Muc_luc_261221.md, LayOut/LayOut_Cong_cu_261221.md, LayOut/LayOut_API_261221.md, SketchUp/SketchUp_Cap_nhat_261221.md]
---

# LayOut: những gì mới và thay đổi, 2024 tới 2027

1. LayOut ra bản cùng SketchUp; số bản giống nhau. Máy anh dùng **2027.0**.
2. File ni chỉ ghi phần LayOut; phần SketchUp ở `SketchUp/SketchUp_Cap_nhat_261221.md`.
3. Nhãn: [TL] theo ghi chú phát hành chính thức (viết lại bằng lời mình).

## Phần A. Đổi cách làm cần nhớ

| Từ bản | Trước đó | Bây giờ |
|---|---|---|
| 2024.0 | File .layout gắn năm | File không gắn năm, mở được ở bản cũ còn hỗ trợ |
| 2024.0 | Kích thước bắt được vào mép khung viewport | Không bắt vào mép viewport nữa |
| 2024.0 | Nhãn có tay nắm co giãn | Bỏ tay nắm; nhãn vẫn co theo vật được gắn |
| 2025.0 | Move, Rotate, Scale phải chọn vật trước | Dùng được khi chưa chọn; bấm kiểu SketchUp; Move có Copy, Stamp |
| 2025.0 | Zoom Window, Zoom to Page không phím | Z, P |
| 2025.0 | Split, Join chọn sau | Chọn vật trước, bật công cụ là tự tách, nối |
| 2026.0 | Không có Trim, Extend, Fillet, Chamfer | Có, phím Shift+T, Shift+E, Shift+F, Shift+C |
| 2027.0 | Giao diện Windows, Mac khác nhau; một tài liệu một cửa sổ | Giao diện chung; nhiều tài liệu bằng tab |

## Phần B. Lịch sử theo bản (mới nhất ở trên)

### 2027.0 (21/10/2026)
1. Giao diện Windows và Mac giống nhau; thanh công cụ, khay gắn kéo được.
2. Nhiều tài liệu trong một cửa sổ (tab, cửa sổ nổi); đóng hết tab vẫn giữ LayOut; Ctrl+Tab đổi tab.
3. Engine vẽ nét ẩn mới (Hidden Line Rendering, Public Labs) bật mặc định ở Preferences > Performance; về engine cũ được nếu lỗi.
4. Bảng **Image Adjustments** cho viewport raster, hybrid và ảnh: Opacity, Brightness & Contrast, Hue & Saturation, Reset All.
5. **Draw Mode** trong bảng Scaled Drawing: vẽ 1:1 tọa độ thật, trục đỏ xanh tại 0,0; thoát ra gom thành nhóm 1:50 (hệ mét); chọn viewport trước thì lấy tỉ lệ viewport; Hide, Fade.
6. API: Ruby `Layout::Table#size_to_fit`; C `LOTableSizeToFit()`.
7. Sửa lỗi đáng chú ý: kích thước tự dời khi đổi cỡ viewport; LayOut không giữ tỉ lệ; nhãn không theo tag ẩn ở Hybrid; bảng liên kết bảng tính bị hỏng khi cập nhật; PDF xuất thiếu phần tử (Windows); tag LayOut không thành layer khi xuất DWG; văng khi dùng 2pt Arc.
8. Chỉ chạy trên Mac Apple silicon (không ảnh hưởng Windows).

### 2026.0 (7/10/2025)
1. Công cụ **Trim** (Shift+T), **Extend** (Shift+E) chung một ô; **Fillet** (Shift+F), **Chamfer** (Shift+C) chung một biểu tượng.
2. Khay, bảng, thanh công cụ trên Windows sắp xếp giống SketchUp: kéo bảng ra, tạo khay mới.
3. Scrapbook kiến trúc (theo `SketchUp/SketchUp_Cap_nhat_261221.md`).
4. API Ruby: `LinearDimension.new` thêm tham số hướng; `LinearDimension#leader_line_visible?`; `Style#text_strikethrough`; thuộc tính riêng (`set_attribute`, `get_attribute`...) cho Document, Entity, Page; lớp `Layout::Dictionary`.
5. API C: tạo kích thước có hướng; đọc, đặt camera viewport (`LOSketchUpModelGetCamera`, `LOSketchUpModelSetCamera`); thuộc tính riêng.

### 2025.0 (25/2/2025)
1. Zoom Window (Z), Zoom to Page (P).
2. Move, Rotate, Scale kiểu SketchUp, bật khi chưa chọn; Move có Copy, Stamp; Scale hai điểm.
3. Split, Join làm trên vật đã chọn.
4. Bảng Pages: chọn một hoặc dãy trang, chuột phải Export hoặc Print.
5. Style (ống hút) chạy khác tùy công cụ trước đó: chỉ hút, áp ngay, hoặc hút rồi áp.
6. Bảng SketchUp Model: Ambient Occlusion (bật tắt, Distance, Intensity), Environment (góc xoay, skydome); viewport hiện Environment và vật liệu Photoreal.
7. Sửa: gõ tỉ lệ theo một trục ở ô Measurements không còn co cả hai trục; xoay khoảng 3° không còn nhảy về 0; Shift trong ô Measurements không còn khóa điểm bắt.
8. API C: tùy chọn xuất theo dãy trang (`LOExportOption_PageRangeType`).

### 2024.0 (4/4/2024)
1. File .layout không gắn năm (từ bản 23 hoặc 24, ghi chú tự mâu thuẫn).
2. Preferences > Performance: **Draft Mode** (phím V) hiện giản lược khi xem, xuất vẫn đủ; engine đồ họa thử nghiệm (tắt mặc định).
3. Viewport hiện kiểu mặt Ambient Occlusion.
4. Điểm bắt giống SketchUp: chỉ bắt vào vật gần lần bấm trước; dời, chép chỉ bắt theo điểm nhấc vật.
5. Nhãn bỏ tay nắm co giãn.
6. Xuất nhiều dãy trang một lần; tên ảnh xuất kèm tên trang.
7. Mẫu mặc định tắt Output Override; bỏ tick Background ở bảng SketchUp Model thì ẩn cả trời, đất.
8. Kích thước không bắt vào mép viewport.
9. API Ruby: `Document#export` nhận `:page_range`.

## Phần C. Chưa đọc, cần kiểm
1. Ghi chú các bản vá 2024.0.x, 2025.0.x, 2026.0.x, 2026.1, 2026.1.2 phần LayOut chưa đọc (trang 2026.1 trong sổ tay SketchUp không nhắc LayOut).
2. Phím tắt mặc định riêng của bản 2027: trang phím tắt LayOut không ghi bản.

## Nguồn (đọc ngày 21/12/2026)
- https://help.sketchup.com/en/release-notes/sketchup-desktop-20270
- https://help.sketchup.com/en/current-release-notes
- https://help.sketchup.com/release-notes/sketchup-desktop-20260
- https://help.sketchup.com/en/release-notes/sketchup-desktop-20250
- https://help.sketchup.com/en/release-notes/sketchup-desktop-20240
