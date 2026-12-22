---
ten: SketchUp - cap nhat
cong_cu: SketchUp desktop (Windows)
phien_ban_moi_nhat: 2027.0 (build 27.0.264, 21/10/2026)
cap_nhat: 2026-12-18
doc_khi: tai lieu cu noi khac voi may anh; lenh khong thay hoac chay khac; cau MCP/Ruby loi sau khi len 2027
file_lien_quan: [00_Muc_luc_261221.md, SketchUp/SketchUp_Cong_cu_261221.md, Megasu/Megasu_Cap_nhat_261221.md]
---

# SketchUp: những gì mới và thay đổi, 2024 tới 2027

1. **Máy anh dùng SketchUp 2027.** Bản mới nhất tìm thấy trên trang chính thức ngày 18/12/2026 là **2027.0** (build 27.0.264, phát hành 21/10/2026). Chưa thấy bản vá 2027.0.x hay 2027.1.
2. **Nguồn:** ghi chú phát hành chính thức tại help.sketchup.com, đọc ngày 18/12/2026:
   1. 2027.0: https://help.sketchup.com/en/release-notes/sketchup-desktop-20270
   2. 2026.1.2: https://help.sketchup.com/zh-hant-tw/release-notes/sketchup-desktop-202612 (bản tiếng Trung, đọc qua bản dịch)
   3. 2026.1: https://help.sketchup.com/fr/sketchup-desktop-20261 (bản tiếng Pháp, đọc qua bản dịch)
   4. 2026.0: https://help.sketchup.com/en/release-notes/sketchup-desktop-20260
   5. 2025.0: https://help.sketchup.com/en/release-notes/sketchup-desktop-20250
   6. 2024.0: https://help.sketchup.com/en/release-notes/sketchup-desktop-20240
3. **Nhãn:** mọi dòng là [TL] (theo ghi chú phát hành), trừ dòng có ghi "(chưa rõ)" hoặc [SL]. Các bản vá nhỏ (2024.0.x, 2025.0.x, 2026.0.x) chưa đọc, chỉ đọc bản chính và 2026.1.2.
4. **Đổi tên, bỏ lệnh:** SketchUp ít đổi tên lệnh hơn Megasu nhiều. Ghi chú các bản không liệt kê đổi tên lệnh dựng hình nào. Những chỗ đổi, bỏ có ghi ở Phần A.
5. Cách dùng từng lệnh: xem `SketchUp/SketchUp_Cong_cu_261221.md`.

---

## Phần A. Thay đổi ảnh hưởng trực tiếp tới cách MCP dựng hình

### A1. Đổi tên, bỏ, dời chỗ
| Bản | Cái gì | Trước | Sau |
|---|---|---|---|
| 2026.1 | Chuột phải chỗ trống trong model | Invert Selection | Select All |
| 2026.0 | Purge Unused | Chỉ trong Model Info > Statistics | Có thêm ở menu Edit, gán phím tắt được; nhắc dọn khi lưu tắt mặc định |
| 2026.0 | Xuất IFC | Hai loại IFC 2x3, IFC 4 | Một loại "IFC File", chọn bản trong Export Options |
| 2025.0 | Style Builder | Có | Bỏ |
| 2025.0 | Save As | Có | Ghi chú nói thay bằng "Save Out" trong menu File, cùng nhóm lệnh Trimble Connect. Có thể chỉ là lệnh Trimble Connect: (chưa rõ), kiểm menu File trên máy |
| 2024.0 | Menu chuột phải Snap | Lệnh xoay hướng cũ | Reorient Snap, thêm Reverse Snap |
| 2024.0 | Trimble Connect | Extension riêng | Có sẵn trong SketchUp |
| 2027.0 | Mac Intel | Chạy được | Bỏ (không ảnh hưởng máy Windows của anh) |

### A2. Lệnh, công cụ chạy khác trước
1. **2027.0 Nhiều model một lúc (MDI):** mở nhiều model trong cùng một cửa sổ SketchUp bằng tab và cửa sổ nổi. Đổi tab khi đang dùng công cụ thì công cụ ở lại với model cũ và thao tác dở bị dừng. **MCP:** trước mỗi lệnh kiểm đúng model đang hoạt động (tiêu đề tab, `Sketchup.active_model.path`) [SL].
2. **2027.0 Procedures:** Copy Along, Follow Me, Solid Tools tạo **Procedural Component** không phá hủy: sửa hình gốc hoặc đường dẫn thì kết quả tự cập nhật; thông số nằm ở Entity Info. Chuột phải > **Explode to Inputs** bỏ procedural, giữ hình. Follow Me nâng cấp: nhiều tiết diện trong group, component. Solid Tools hỗ trợ Solid Collections. Follow Me ở thanh Edit cũ có tạo procedural hay chỉ khi gọi từ thanh Procedure: (chưa rõ).
3. **2027.0 Section Fill Hatches:** mặt cắt tô được mẫu hatch (.skh, ảnh, .PAT); bảng Hatch Patterns mới; gán ở Entity Info, Materials hoặc Styles; Styles có "Override Section Fill by Style".
4. **2027.0 AutoFit Live Components:** thả Live Component lên mặt phẳng thì tự co giãn vừa mặt.
5. **2027.0 Outliner Sort By:** Hierarchy (mặc định) hoặc Tags.
6. **2027.0 Scene tabs:** nút "Create a new Scene", danh sách xổ ẩn hiện tab cảnh.
7. **2027.0 Add Location:** định vị bằng hệ tọa độ (file CRS, Easting/Northing điểm gốc dự án).
8. **2027.0 Hidden Line Rendering engine mới:** bật mặc định (Preferences > Graphics), engine cũ vẫn chọn được.
9. **2026.1 Tape Measure:** 3 chế độ đổi bằng chạm **Ctrl**: Measure, Create Guide Lines, Create Guide Point; bấm đúp tạo một điểm gióng. (Trước 2026.1: Ctrl chỉ bật tắt tạo đường gióng.)
10. **2026.1 Live Components:** tay nắm kích thước chỉ nhận số dương.
11. **2026.1 PDF Import:** nhập PDF một trang dưới dạng ảnh (chưa nhận nét vector).
12. **2026.1 File > Migrate Preferences:** chuyển cài đặt Preferences sau khi lên bản; chạy Migrate Extensions trước rồi khởi động lại.
13. **2026.1.2 Scale đều:** gõ chiều dài thì co theo tay nắm trục đang chọn (trước chỉ theo trục đỏ).
14. **2026.0 Rotate:** không hiện tay nắm xoay khi đã khóa mặt phẳng xoay. **Scale:** tay nắm hiện xuyên qua hình khác.
15. **2026.0 Cảnh (scene) hoàn tác được:** tạo, đổi tên, xóa cảnh có Undo.
16. **2026.0 Đặt group, component theo cạnh biên dạng;** vật trong suốt khi đặt.
17. **2026.0 Nhập DWG:** thêm **Import Layers as Groups** và **Import Linework Flattened** (đưa mọi nét về Z = 0). Rất hợp cho bản vẽ nền tường [SL].
18. **2026.0 Paint Bucket:** tô được Live Component kể cả khi đang chọn.
19. **2025.0 Rotate:** tay nắm xoay trên hộp bao group, component; thước đo góc bám hộp bao.
20. **2025.0 Arc:** cung tiếp tuyến hiện ở giao điểm cạnh khác, bấm đúp để lặp; bấm phía lồi của cung để bỏ bo góc.
21. **2025.0 Snaps:** mũi tên xuống khóa song song; Select > **Connected by Snaps**.
22. **2025.0 Chuột phải một vật:** có Make Group, Make Component.
23. **2025.0 Entity Info:** hiện tổng thể tích khi mọi vật đang chọn là khối kín. Dùng để kiểm khối kín trước Solid Tools [SL].
24. **2025.0 Text:** số đo cập nhật động, "<>" trong ô chữ là giá trị động.
25. **2025.0 Vật liệu Photoreal (PBR), bảng Environments, Generate Textures (AI, cần mạng).**
26. **2024.0 Engine đồ họa mới** (Preferences > Graphics); **Undo giữa chừng** chỉ hủy thao tác đang làm; **đường gióng dùng làm điểm bắt** được; Move có tay nắm xoay (bật tắt ở Preferences > Drawing).

### A3. Thay đổi Ruby API cần biết khi MCP chạy lệnh Ruby
1. **2027.0 Ruby lên 3.4.9** (từ 3.2.2). Plugin có phần mở rộng C phải biên dịch lại cho Ruby 3.4. **Cầu nối MCP hay plugin nào báo lỗi sau khi lên 2027 thì kiểm chỗ ni trước** [SL].
2. **2027.0 thêm:** `Sketchup::Entities#add_copy`, `Entities#bounds`; tùy chọn lọc khi `Model#import` IFC (`ifc_types_filter`, `entity_names_filter`, `guids_filter`, `filter_mode`); gán tag khi nhập file; API Procedures (`Sketchup::Procedure`, `attach_procedure`, `procedural?`, `control_entities`, `get_procedure_parameters`, `set_procedure_parameters`, `run_procedures`, `make_non_procedural`); API Hatch (`Model#hatch_patterns`...); API CRS (`Model#crs_location`); `AppObserver#onCloseModel`.
3. **2027.0 bỏ dần:** `UI.refresh_toolbars`, `ModelObserver#onDeleteModel`, `ModelObserver#onEraseAll`.
4. **2027.0 sửa lỗi đáng chú ý:** `add_circle`, `add_arc` bán kính 0 trả mảng rỗng; gọi `add_face` trùng không còn hủy operation đang mở.
5. **2026.1:** phép biến đổi không nghịch đảo được (co về 0 một trục) báo `ArgumentError` ở `transform!`, `transformation=`, `transform_entities`, `add_instance`. **MCP: không bao giờ scale về 0.** `UI::HtmlDialog#hide` mới.
6. **2026.0:** thao tác cảnh qua API phải bọc trong `model.start_operation` ... `model.commit_operation`. Xuất IFC qua API đổi tùy chọn (`:ifc_version`, `:standard_ifc_hierarchy`...). Thêm `Model#active_section_planes`, `Pages#unique_name`.
7. **2025.0:** tọa độ màn hình tính bằng pixel logic (ảnh hưởng `View#screen_coords`, `pickray`, `inputpoint`); thêm `Entities#add_snap`, `Face#coplanar_with?`, API Environments và vật liệu PBR.
8. **2024.0:** Ruby 3.2.2; `View#graphics_engine`.
9. **Gợi ý chung [SL]:** mọi thao tác Ruby sửa model bọc trong `start_operation`/`commit_operation` để Ctrl+Z một lần là hoàn tác cả bước.

---

## Phần B. Lịch sử theo bản (mới nhất ở trên)

### 2027.0 (21/10/2026, build 27.0.264)
1. Giao diện Windows và Mac thống nhất; Ruby Console gắn được vào khay.
2. Nhiều model trong một cửa sổ (tab, cửa sổ nổi); đóng hết tab vẫn giữ ứng dụng.
3. Hidden Line Rendering engine mới (Public Labs, bật mặc định).
4. Procedures: thanh Procedure (Copy Along, Follow Me, Solid Tools), Procedural Component, Explode to Inputs.
5. Section Fill Hatches, bảng Hatch Patterns.
6. AutoFit Live Components; Outliner Sort By; touchpad trên Windows (Orbit Ctrl+Alt, Pan Shift+Ctrl+Alt); Add Location theo CRS.
7. Nhập DWG/DXF: Tessellation Quality (Angular Deviation, Chordal Tolerance, Max Edge Length), Annotation (Text, Dimensions, Hatch), Import Metadata. Xuất DWG/DXF: chọn lưới Smooth (SubD) hoặc Flat-faceted (Polyface).
8. IFC/TrimBIM: nhập SweptDiskSolid, xuất IfcLamp, IfcOutlet, chọn cách tạo tag khi nhập, xuất CRS. USD: USDZ, USDA, USDC.
9. LayOut: Image Adjustments, Draw Mode trong Scaled Drawing.
10. Sửa lỗi đáng chú ý: Move chế độ Copy bị lật; lỗi khi Scale tới một kích thước; Push/Pull trên cạnh trùng làm văng; Rectangle "Square" theo suy luận không tạo mặt; sửa ô chiều dài trong Entity Info; xóa cạnh, Undo, xóa lại bị lỗi.
11. Ruby 3.4.9, OpenSSL 3.5.6, CEF 149. Chỉ chạy trên Mac Apple silicon.

### 2026.1.2 (10/3/2026, build 26.1.252)
1. Scale đều gõ chiều dài theo tay nắm trục đang chọn; sửa lỗi tay nắm kéo vượt con trỏ.
2. Sửa lỗi văng khi chép Live Component lúc Scale còn bật; Ctrl+ / Ctrl- chỉnh số đoạn không còn hiện ký tự lạ ở VCB (Windows).
3. Tags: tắt được "Show New Tags".
4. Thông báo trong ứng dụng; Preferences > General > "Show urgent messages only".
5. Nhập DWG/DXF giữ màu MText.

### 2026.1 (9/12/2025, build 26.1.185)
1. SketchUp AI (theo gói thuê bao): AI Render, AI Assistant (Help, Generate Object), tín dụng AI theo tháng.
2. File > Migrate Preferences.
3. Tape Measure có chế độ Create Guide Point; Ctrl đổi vòng 3 chế độ.
4. Nhập PDF một trang thành ảnh (Windows).
5. Chuột phải chỗ trống: Select All thay Invert Selection.
6. Xuất OBJ giữ đơn vị; Live Components chỉ nhận số dương; bỏ nút trên thanh công cụ phải chuột phải trong menu Toolbars (Windows).
7. Revit Importer 1.2026.1.0 (đọc .rvt 2015 tới 2026, lọc theo Phase, Category).

### 2026.0 (7/10/2025, build 26.0.429)
1. Collaboration Bar (chia sẻ model, mời xem, bình luận); công cụ Comment, bảng Comments.
2. Ambient Occlusion thêm Distance Multiplier và màu; Invert Roughness cho vật liệu Photoreal; ảnh thu nhỏ vật liệu kiểu phẳng, khối, tự động (Windows).
3. Scale có tay nắm cho Live Components; hoàn tác được thao tác cảnh; đặt vật theo cạnh biên dạng.
4. Khay, bảng trên Windows: chuột phải đầu bảng để ẩn hiện; kéo bảng sang khay khác; Make Tray.
5. Purge Unused vào menu Edit (gán phím được); nhắc dọn khi lưu tắt mặc định.
6. Rotate, Scale đổi cách hiện tay nắm; Paint Bucket tô Live Component.
7. Nhập DWG: Import Layers as Groups, Import Linework Flattened. Xuất IFC gộp một loại, có Standard IFC Spatial Hierarchy.
8. Nhanh hơn: chuyển cảnh khoảng 86%, Zoom Extents khoảng 90% (theo ghi chú).
9. LayOut: Trim (Shift+T), Extend (Shift+E), Fillet (Shift+F), Chamfer (Shift+C); Scrapbook kiến trúc.

### 2025.0 (25/2/2025, build 25.0.571)
1. Bảng Environments (HDRI, EXR; Set Sun Location, Use Environment as Skydome, for Reflections).
2. Kiểu mặt Photoreal Materials (PBR: Metalness, Roughness, Normal, Ambient Occlusion); thư viện mặc định đổi sang Photoreal; Generate Textures (AI).
3. Trimble Connect: Import, Reload, Save Out. Apply Tags to Scenes (chuột phải trong Tags, Scenes). Extension Migrator (Labs). Nhắc Purge Unused khi lưu.
4. Rotate có tay nắm trên hộp bao; Arc tiếp tuyến bấm đúp lặp; mũi tên xuống khóa song song; Select > Connected by Snaps; Text động; Make Group, Make Component trong menu chuột phải một vật; Entity Info hiện thể tích khối kín.
5. Bỏ Style Builder.
6. LayOut: Zoom Window (Z), Zoom to Page (P); Move có Copy, Stamp; Rotate, Scale kiểu SketchUp.

### 2024.0 (4/4/2024, build 24.0.484)
1. Engine đồ họa mới (Preferences > Graphics), nhanh khoảng 2,4 lần (theo ghi chú).
2. Kiểu mặt Ambient Occlusion (View > Face Style).
3. Trimble Connect có sẵn; Add Location có ghim, mũi tên Bắc thật, thanh mật độ lưới.
4. Move có tay nắm xoay (bật tắt ở Preferences > Drawing); Undo giữa chừng chỉ hủy thao tác dở; đường gióng làm điểm bắt; Rectangle trên mặt bắt cạnh cùng mặt phẳng.
5. Menu Snap: Reorient Snap, Reverse Snap. Dấu * trên thanh tiêu đề khi có thay đổi chưa lưu (Windows).
6. Nhập, xuất USDZ và glTF; IFC cải thiện; Ruby 3.2.2.

---

## Phần C. Chưa tìm được, cần kiểm trên máy
1. Phím tắt mặc định của bản 2027: trang phím tắt (cập nhật 21/10/2026) không ghi bản và không ghi phím bổ trợ; thẻ tra cứu nhanh chính thức mới nhất tìm thấy là bản 2026. Kiểm ở Window > Preferences > Shortcuts.
2. Công cụ "Image Igloo" (phím I) có trong trang phím tắt nhưng không thấy trong ghi chú phát hành đã đọc: công dụng (chưa rõ).
3. Ghi chú các bản vá nhỏ 2024.0.x, 2025.0.x, 2026.0.x chưa đọc.
4. Megasu 1.7.6 có chạy ổn với Ruby 3.4 của SketchUp 2027 không: trang Megasu ghi hỗ trợ 2023 tới 2027; chưa có ai kiểm trong sổ tay ni.
