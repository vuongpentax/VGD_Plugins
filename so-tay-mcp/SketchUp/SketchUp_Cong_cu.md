---
ten: SketchUp - cong cu
cong_cu: SketchUp desktop (ban goc, khong plugin)
phien_ban_tham_chieu: SketchUp 2027.0 (27.0.264), Windows - may anh dung 2027
nguon: help.sketchup.com (toolbars, default-keyboard-shortcuts cap nhat 21/10/2026; procedural-tools; sketchup-copy-along; ghi chu phat hanh 2024-2027); the tra cuu nhanh chinh thuc QRC2026 Windows
doc_khi: Megasu khong co lenh cho viec can lam; can chuan bi dau vao hoac don, kiem file; can phim tat, phim bo tro, menu, lenh Ruby goc
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 02_Cach_ve.md, 07_Ho_so_do_go.md, SketchUp/SketchUp_Cap_nhat.md, Megasu/Megasu_Cong_cu.md]
---

# SketchUp 2027: công cụ và cách dùng (cập nhật 25/12/2026)

1. **Khi nào dùng file ni:** anh dặn "Ưu tiên Megasu". Lệnh SketchUp chỉ dùng khi:
   1. Megasu không có lệnh cho việc đó (bảng tra 36 việc ở `02_Cach_ve.md` mục 2).
   2. Chuẩn bị đầu vào cho Megasu: chọn vật, lưới trục, khép mặt, nhập bản vẽ nền.
   3. Dọn và kiểm: Entity Info, Outliner, Tags, Model Info, Undo.
   4. Camera, cảnh, mặt cắt, hatch mặt cắt, khi Megasu không có nút tương ứng.
2. **Nhãn xác minh** (giống `00_Muc_luc.md` mục 5): [CT] đã chạy thử; [TL] theo tài liệu chính thức; [SL] suy luận; (chưa rõ). Dấu **[Mới 2025]**, **[Mới 2026]**, **[Mới 2027]**, **[Đổi 2026]**... là công cụ mới hoặc đổi ở bản đó; chi tiết ở `SketchUp/SketchUp_Cap_nhat.md`.
3. **Nguồn phím:**
   1. Phím tắt đơn: trang Default Keyboard Shortcuts (cập nhật 21/10/2026, không ghi bản).
   2. Phím bổ trợ (Ctrl, Shift, Alt trong lúc dùng lệnh): thẻ tra cứu nhanh chính thức **bản 2026 Windows** (bản 2027 chưa thấy). Chỗ nào 2026.1 hay 2027 đổi thì đã sửa theo ghi chú phát hành.
   3. Phím tắt máy anh có thể đã đổi: trước khi chạy, MCP đọc Window > Preferences > Shortcuts hoặc gọi lệnh qua menu.
4. **Cách gọi lệnh từ MCP, theo thứ tự tin cậy:**
   1. Menu (Draw, Tools, Camera, Edit, View, Window, Procedures): tên menu ít đổi nhất.
   2. Phím tắt ở Phần B.
   3. Ô Search (Shift+S): gõ tên lệnh tiếng Anh, tìm trong danh sách lệnh SketchUp.
   4. Ruby `Sketchup.send_action` (Phần G, [SL]) chỉ để chọn công cụ.
   5. API Ruby dựng thẳng hình học khi cần số chắc tuyệt đối. Không sửa bằng Ruby đối tượng do Megasu tạo.
5. **Chú ý riêng bản 2027:** mở được nhiều model cùng lúc bằng tab. Trước mỗi lệnh kiểm đúng tab model đang dùng; đổi tab giữa chừng thì thao tác dở bị dừng [TL 2027.0].

---

## Phần A. Khuôn mô tả mỗi công cụ

**Tên lệnh** (thanh công cụ, menu) · **Phím** · **Chọn trước** · **Các bước** · **Phím bổ trợ, gõ số** · **Kiểm kết quả** · **Lỗi hay gặp** · **Xác minh**. Bảng ở Phần C viết gọn theo khuôn ni; lệnh hay dùng có khối chi tiết ở Phần D.

## Phần B. Phím tắt mặc định [TL]

| Lệnh | Phím | Thanh công cụ |
|---|---|---|
| Select | Space | Principal |
| Lasso Select | Shift+Space | |
| Paint Bucket | B | Principal |
| Eraser | E | Principal |
| Line | L | Drawing |
| Rectangle | R | Drawing |
| Circle | C | Drawing |
| 2 Point Arc | A | Drawing |
| Move | M | Edit |
| Push/Pull | P | Edit |
| Rotate | Q | Edit |
| Scale | S | Edit |
| Offset | F | Edit |
| Tape Measure | T | Construction |
| Orbit | O; chuột giữa kéo | Camera |
| Pan | H; Shift + chuột giữa kéo | Camera |
| Zoom | Z; lăn chuột | Camera |
| Zoom Extents | Shift+Z | Camera |
| Make Component | G | Principal |
| Back Edges | K | Styles |
| Search | Shift+S | Getting Started |
| Image Igloo | I | (công dụng chưa rõ) |

1. **Chuột [TL QRC2026]:** lăn để phóng; nhấn giữ bánh chuột kéo để xoay; thêm Shift để kéo; bấm đúp bánh chuột để đặt tâm nhìn.
2. **Touchpad trên Windows [Mới 2027]:** Orbit Ctrl+Alt, Pan Shift+Ctrl+Alt.
3. **Phím Edit chung [SL]** (trang chính thức không ghi): Ctrl+Z hoàn tác, Ctrl+Y làm lại, Ctrl+X/C/V, Ctrl+A chọn hết, Ctrl+T bỏ chọn, Ctrl+Shift+I đảo vùng chọn, Ctrl+N/O/S, Delete.
4. **Enter** chốt số gõ ở ô Measurements (VCB); **Esc** hủy thao tác đang làm. Undo giữa chừng chỉ hủy thao tác đang dở [TL 2024.0].

---

## Phần C. Bảng công cụ theo thanh công cụ (danh sách theo trang Toolbars, cập nhật 21/10/2026) [TL]

Bật thanh công cụ: View > Toolbars (tab Toolbars bật tắt, tab Options cỡ biểu tượng). Large Tool Set chỉ gắn được bên trái.

### C1. Principal, chọn
| Lệnh | Làm gì | Phím bổ trợ, gõ số [TL QRC2026] | Ghi chú |
|---|---|---|---|
| Select | Chọn | Ctrl thêm; Shift thêm/bớt; Ctrl+Shift bớt. Quét trái sang phải: vật nằm trọn trong khung; phải sang trái: vật chạm khung [SL]. Bấm 2 lần: mặt kèm cạnh, 3 lần: cả phần dính liền [SL] | Chuột phải chỗ trống có Select All [Đổi 2026.1] |
| Lasso Select | Chọn bằng vòng tự do | Shift thêm/bớt; Alt thêm; Shift+Alt bớt | |
| Select > Connected by Snaps | Chọn các vật nối bằng snap | | [Mới 2025] |
| Make Component | Gom thành component | | Make Group, Make Component có trong menu chuột phải một vật [Đổi 2025] |
| Paint Bucket | Tô vật liệu | Ctrl tô mọi mặt liền kề cùng vật liệu; Shift thay vật liệu khớp trên cả model; Ctrl+Shift thay trong cùng vật; Alt hút vật liệu | Tô được Live Component [Đổi 2026] |
| Eraser | Xóa cạnh | Ctrl làm mềm, làm mượt; Shift ẩn; Alt bỏ làm mềm | Xóa cạnh bao thì mặt mất theo [SL] |

### C2. Drawing
| Lệnh | Làm gì | Phím bổ trợ, gõ số [TL QRC2026] |
|---|---|---|
| Line | Nét; khép vòng thành mặt | Alt khóa hướng đang bắt; mũi tên khóa trục (phải đỏ, trái xanh lá, lên xanh dương [SL]); mũi tên xuống khóa song song [Mới 2025]; gõ chiều dài Enter. Tọa độ tuyệt đối `[x,y,z]`, tương đối `<x,y,z>` [SL] |
| Freehand | Vẽ tay | |
| Rectangle | Chữ nhật | Alt vẽ từ tâm; gõ `4000,3000` Enter |
| Rotated Rectangle | Chữ nhật xoay | Shift khóa hướng, mặt phẳng; Alt khóa mặt phẳng sau cạnh đầu; bấm 2 góc rồi gõ `rộng,góc` |
| Circle | Tròn | Shift khóa suy luận; gõ bán kính Enter; gõ số + `s` để đặt số đoạn |
| Polygon | Đa giác | Gõ số cạnh + `s` [SL] |
| Arc, 2-Point Arc, 3-Point Arc, Pie | Cung | 2-Point: gõ độ võng; `r` bán kính, `s` số đoạn. Cung tiếp tuyến ở giao điểm, bấm đúp lặp; bấm phía lồi để bỏ bo [Mới 2025] |

### C3. Edit
| Lệnh | Làm gì | Chọn trước | Phím bổ trợ, gõ số [TL QRC2026] | Ghi chú |
|---|---|---|---|---|
| Move | Dời, chép | Vật | Ctrl bật chế độ chép (chép liên tiếp); Shift khóa hướng; Alt bẻ gập (thêm cạnh, mặt); mũi tên khóa trục; gõ khoảng Enter. Mảng ngoài: chép bản đầu, gõ `5x` Enter; mảng trong: `/5` | Tay nắm xoay bật tắt ở Preferences > Drawing [2024] |
| Push/Pull | Đùn mặt | Mặt | Ctrl đùn bản sao, giữ mặt gốc; bấm đúp lặp khoảng vừa dùng; gõ khoảng Enter | KHÔNG dùng lên đối tượng Megasu (mất tham số) |
| Rotate | Xoay | Vật | Ctrl xoay bản sao; gõ góc hoặc độ dốc `3:12` | Tay nắm xoay trên hộp bao [2025]; không hiện tay nắm khi đã khóa mặt phẳng [2026] |
| Follow Me | Kéo tiết diện theo đường | Đường dẫn trước, rồi bấm mặt tiết diện | Alt lấy chu vi mặt làm đường dẫn | Tạo Procedural Component [Đổi 2027]; nhiều tiết diện [Mới 2027]. Phào nên dùng Profile của Megasu |
| Scale | Co giãn | Vật | Ctrl co quanh tâm; Shift co đều; gõ hệ số (`1.5`) hoặc chiều dài có đơn vị (`4000mm`) | Gõ chiều dài theo tay nắm trục đang chọn [Đổi 2026.1.2] |
| Flip | Lật đối xứng | Vật | Bấm mặt phẳng để chọn hướng lật; Ctrl đổi lật / lật bản sao | Megasu có Mirror, Symmetry |
| Offset | Offset nét, mặt | Mặt hoặc cạnh | Alt cho phép kết quả chồng nhau; gõ khoảng Enter; bấm đúp lặp [SL] | |

### C4. Procedures [Mới 2027]
| Lệnh | Làm gì | Ghi chú |
|---|---|---|
| Copy Along | Chép group, component dọc đường; chế độ Entire Path, Each Segment, On Corners | Khối chi tiết D5 |
| Follow Me (procedural) | Đùn theo đường, giữ vật liệu, thuộc tính | Sửa hình gốc, kết quả tự cập nhật |
| Solid Tools (procedural) | Cộng trừ khối, giữ thuộc tính khối đích; hỗ trợ Solid Collections | |
| Explode to Inputs (chuột phải) | Bỏ procedural, giữ hình | Dùng khi đã chốt, trước khi sửa tay |

1. Mở: menu **Procedures** hoặc View > Toolbars > Procedural Tools.
2. Thông số sửa trong Entity Info; bấm đúp vào procedural component để sửa hình gốc.
3. Procedural component lồng, dùng lại như component thường.

### C5. Construction, đo, ghi chú
| Lệnh | Làm gì | Phím bổ trợ, gõ số | Ghi chú |
|---|---|---|---|
| Tape Measure | Đo; kẻ đường gióng; điểm gióng | Chạm Ctrl đổi vòng 3 chế độ: Measure, Create Guide Lines, Create Guide Point [Đổi 2026.1]; bấm đúp tạo một điểm gióng; mũi tên khóa hướng; đo một đoạn rồi gõ kích thước mới để co cả model (Resize) [TL] | Lưới trục khi cần (Megasu có 2 Point Guide) |
| Protractor | Gióng theo góc | Ctrl bật tắt tạo đường gióng; mũi tên khóa mặt phẳng xoay [TL QRC2026] | |
| Dimensions, Text, 3D Text | Kích thước, chữ | Text: "<>" là số đo động [Mới 2025] | Lập hồ sơ, không làm lúc dựng |
| Axes | Đặt trục | | |
| Comment | Bình luận 3D, bảng Comments | | [Mới 2026] |

### C6. Camera, Views, Styles
| Lệnh | Làm gì | Ghi chú |
|---|---|---|
| Orbit, Pan, Zoom, Zoom Window, Zoom Extents, Undo Previous Camera View | Điều khiển nhìn | Orbit: Alt tắt xoay theo trọng lực, Shift tạm sang Pan; Zoom: Shift kéo đổi góc nhìn [TL QRC2026]. Zoom Extents trước mỗi lần chụp kiểm |
| Position Camera, Look Around, Walk | Mắt người | Look Around: gõ cao mắt Enter |
| Views: Iso, Top, Front, Right, Left, Back, Bottom | Hướng nhìn chuẩn | Top để kiểm mặt bằng |
| Camera > Parallel Projection / Perspective | Phép chiếu | Bật Parallel khi kiểm kích thước [SL] |
| Styles: X-Ray, Edges, Ambient Occlusion, Wireframe, Hidden Line, Same Shaded, Shaded, Shaded Textures, PBR Materials | Kiểu hiển thị | X-Ray kiểm vật chồng; Ambient Occlusion [2024]; PBR Materials [2025] |
| Back Edges (K) | Hiện cạnh khuất nét đứt | |

### C7. Section, Shadows, Location
| Lệnh | Làm gì | Ghi chú |
|---|---|---|
| Section Plane; Display Section Plane, Display Section Cut, Display Section Fill | Mặt cắt | Megasu có Section Box |
| Hatch Patterns (bảng) + Override Section Fill by Style (Styles) | Tô mẫu hatch cho mặt cắt (.skh, ảnh, .PAT); gán ở Entity Info, Materials, Styles | [Mới 2027]; làm bằng Ruby: D7 [CT] |
| Shadows, Date, Time | Bóng | Megasu có Edit Sun |
| Add Location | Định vị; ghim, Bắc thật [2024]; theo CRS [Mới 2027] | |

### C8. Solid Tools [TL]
1. **Outer Shell, Intersect, Union, Subtract, Trim, Split.**
2. Điều kiện: group, component kín (Entity Info ghi Solid; từ 2025 hiện tổng thể tích khi mọi vật chọn đều kín).
3. Từ 2027 kết quả là Procedural Component (sửa được), hỗ trợ Solid Collections. Megasu có đủ Boolean (Union, Subtract, Trim, Intersect, Split Solids; `Megasu/Megasu_Cong_cu.md` C6) nên dùng trước theo luật ưu tiên Megasu, nhưng chưa chạy thử: ra sai, hoặc cần kết quả sửa lại được kiểu Procedural, thì dùng Solid Tools [SL].

### C9. Sandbox [TL]
From Contours, From Scratch, Smoove, Stamp, Drape, Add Detail, Flip Edge. Có thể phải bật ở Window > Extension Manager [SL].

### C10. Standard, Tags, Warehouse, khác
| Lệnh | Làm gì | Ghi chú |
|---|---|---|
| Standard: New, Open, Save, Cut, Copy, Paste, Erase, Undo, Redo, Print, Info | | Mở nhiều model bằng tab [Mới 2027] |
| Tags (thanh xổ tag) | Đặt tag hiện hành | Tắt được "Show New Tags" [2026.1.2] |
| Warehouse: 3D Warehouse, Upload to 3D Warehouse, Share Component, Extension Warehouse, Extension Manager | | MCP KHÔNG tự tải lên hay cài extension |
| Dynamic Components: Interact, Component Options, Component Attributes | Component động | |
| Classifier | Gán loại IFC | |
| Trimble Connect: File Status, Collaboration; Collaboration Bar | Chia sẻ, cộng tác | Không tự bấm chia sẻ [Mới 2026] |
| SketchUp AI: AI Render, AI Assistant (Extensions > AI Assistant) | Render AI, hỏi đáp, sinh vật thể | Tốn tín dụng AI theo gói; MCP không dùng khi anh không bảo [Mới 2026.1] |

### C11. Bảng (Window > Default Tray)
| Bảng | Dùng làm gì |
|---|---|
| Entity Info | Đọc, sửa thuộc tính; bảng tham số Megasu nằm ở đây; điều khiển procedural [2027]; gán hatch [2027]; thể tích khối kín [2025] |
| Materials | Vật liệu; Photoreal (PBR), Generate Textures [2025] |
| Components | Thư viện component trong model |
| Styles | Kiểu hiển thị; Override Section Fill by Style [2027] |
| Tags | Lớp; Apply Tags to Scenes (chuột phải) [2025] |
| Scenes | Cảnh; hoàn tác được [2026]; nút tạo cảnh mới trên tab cảnh [2027] |
| Outliner | Cây group, component; Sort By Hierarchy hoặc Tags [2027] |
| Environments | Nền HDRI, phản chiếu [2025] |
| Hatch Patterns | Mẫu hatch mặt cắt [2027] |
| Shadows, Fog, Soften Edges, Comments | |

Từ 2026 trên Windows: chuột phải đầu bảng để ẩn hiện; kéo bảng sang khay khác; Make Tray.

### C12. Dọn, kiểm, nhập xuất
| Lệnh | Làm gì | Ghi chú |
|---|---|---|
| Edit > Purge Unused (và Model Info > Statistics > Purge Unused) | Xóa thứ không dùng | Có ở menu Edit, gán phím được [Đổi 2026]. Megasu: Quick Purge (cũ: Model Purge) |
| Model Info > Statistics > Fix Problems | Sửa lỗi hình học | [SL] |
| Model Info > Units | Đơn vị | mm, độ chính xác 0mm (xem `01_Quy_tac_chung.md`) |
| Edit > Hide, Unhide, Lock, Unlock; chuột phải Make Unique, Explode, Reverse Faces, Orient Faces, Intersect Faces | | [SL] |
| File > Import DWG/DXF | Nhập bản vẽ | Import Layers as Groups, Import Linework Flattened [2026]; Tessellation Quality, Annotation, Import Metadata [2027] |
| File > Import PDF | PDF một trang thành ảnh | [Mới 2026.1] |
| File > Export (DWG/DXF, IFC, USD, glTF...) | Xuất | IFC gộp một loại [2026]; DWG chọn SubD hoặc Polyface [2027] |
| File > Migrate Preferences; Extensions > Migrate Extensions | Chuyển cài đặt, extension khi lên bản | [2025, 2026.1] |

---

## Phần D. Khối chi tiết cho việc hay làm

### D1. Vẽ lưới trục cho Column from Grid, Beam from Grid (Megasu)
1. **Các bước [SL]:** Tape Measure (T), đưa về chế độ Create Guide Lines (chạm Ctrl tới khi đúng chế độ), bấm cạnh hoặc trục gốc, kéo theo hướng, gõ khoảng trục, Enter; lặp từng trục. Điểm gióng tại giao trục: chế độ Create Guide Point.
2. **Kiểm:** Views > Top, Parallel Projection, Zoom Extents, chụp; đo lại bằng Tape Measure ở chế độ Measure.
3. **Lỗi hay gặp [SL]:** Tape Measure đang ở chế độ sai nên không tạo gióng; sau 2026.1 có 3 chế độ, nhìn con trỏ để biết.

### D2. Khép mặt nền sàn, nền mái
1. **Các bước [SL]:** Line nối kín vòng; không thành mặt thì kiểm điểm đầu cuối trùng nhau, cùng mặt phẳng. Nền mái: chọn mặt đỉnh tường, Offset ra bằng độ vươn mái.
2. **Kiểm:** bấm trong vòng, Entity Info ghi Face.

### D3. Nhập bản vẽ CAD làm nền tường
1. **Các bước:** File > Import > DWG. Trong Options: đơn vị mm; bật **Import Linework Flattened** để mọi nét về Z = 0 [TL 2026]; **Import Layers as Groups** nếu muốn mỗi layer một group [TL 2026]; tắt Annotation (Text, Dimensions, Hatch) nếu chỉ cần nét [TL 2027]. Gom bản vẽ vô một group, gán tag riêng, khóa.
2. **Kiểm:** đo một kích thước đã biết.
3. **Lỗi hay gặp:** sai đơn vị gấp 10 hay 1000 lần; nét chồng; nét không cùng cao độ (bật Flattened).

### D4. Kiểm sau mỗi bước dựng
1. Zoom Extents, chụp Iso và Top.
2. Entity Info đọc thông số; vật kín thì Entity Info hiện thể tích.
3. Outliner kiểm tên, cấp group (Sort By Tags để kiểm tag) [2027].
4. Sai thì Ctrl+Z trước khi làm bước khác.

### D5. Copy Along [Mới 2027] [TL]
1. **Chọn trước:** một group hoặc component (cần có sẵn đường dẫn là cạnh).
2. **Các bước:** bật Copy Along ở chế độ cần (Entire Path, Each Segment, On Corners) → nếu chưa chọn vật thì chọn group, component → rê con trỏ dọc cạnh muốn chép → bấm để đặt; ra Procedural Component.
3. **Sửa sau:** bấm đúp vào procedural component để sửa vật gốc hay đường dẫn; Entity Info: Placement Mode; Distribution (By Count, By Distance, By Gap; chỉ Entire Path và Each Segment); Orientation (Stairlike: Yaw Only, Roadlike: Yaw & Pitch); Margin Mode (Absolute, Relative; chỉ Each Segment).
4. **Lỗi hay gặp:** By Distance có thể làm các bản chồng nhau [TL].
5. **Khi nào dùng thay Megasu [SL]:** Megasu có Path Array; dùng Copy Along khi muốn sửa đường dẫn sau mà các bản tự chạy theo (lan can, cột đèn dọc đường).

### D6. Solid Tools
1. **Chọn trước:** hai khối kín.
2. **Các bước [SL]:** chọn lệnh (Subtract, Trim...), bấm khối thứ nhất, bấm khối thứ hai.
3. **Kiểm:** kết quả là Procedural Component [2027]; muốn hình thường thì chuột phải > Explode to Inputs.

### D7. Hatch mặt cắt gắn vào vật liệu [CT 18/12/2026]
1. **Quy ước của anh:** hatch gắn vào VẬT LIỆU chuẩn, không tạo vật liệu mới chỉ để làm hatch; tên hatch đặt theo vật liệu.
2. **Mẫu có sẵn:** `C:/ProgramData/SketchUp/SketchUp 2027/SketchUp/HatchPatterns/Default Hatching/*.skh`.
3. **Ruby:**
   1. Thêm vào model: `pat = model.hatch_patterns.add("TEN", "duong_dan.skh")` (cần đủ 2 tham số).
   2. Đổi tên: `pat.name = "..."`.
   3. Gán cho vật liệu: `material.hatch_pattern = pat`. Group cũng có `hatch_pattern=`.
4. **Bật hiệu lực:** `model.rendering_options['DefaultSectionFillStyleEnabled']` là ô Override Section Fill by Style; tắt ô ni thì hatch của vật liệu mới hiện.
5. **Lỗi đã gặp:** tạo vật liệu riêng tên "hatch" là sai quy ước (xem `03_Bai_hoc.md`). Hatch không ra khi xuất PDF bằng API LayOut: xuất từ cửa sổ LayOut. Kinh nghiệm gán hatch: `05_Rut_kinh_nghiem.md` mục 7; mặt cắt một màu xám cho hồ sơ đồ gỗ: `07_Ho_so_do_go.md` mục 5.

---

## Phần E. Việc của SketchUp mà Megasu không thay
1. Phép chiếu Parallel/Perspective, hướng nhìn chuẩn.
2. Solid Tools, Copy Along, Follow Me procedural khi cần sửa lại về sau.
3. Hatch mặt cắt.
4. Sandbox cho địa hình.
5. Tags, Outliner, Entity Info gốc.
6. Model Info: đơn vị, vị trí địa lý; Save, Save As; mở nhiều model bằng tab.

## Phần F. Lưu ý MCP khi chạy trên SketchUp 2027 [SL]
1. Kiểm đúng tab model trước mỗi lệnh (MDI).
2. Cầu nối MCP hay plugin có phần C phải hợp Ruby 3.4.9; lỗi nạp extension ngay khi mở SketchUp là dấu hiệu.
3. Mọi sửa model bằng Ruby bọc trong `model.start_operation("Ten", true)` ... `model.commit_operation`; thao tác cảnh bắt buộc bọc từ 2026.
4. Không scale về 0 bằng Ruby (báo ArgumentError từ 2026.1).
5. Kết quả Follow Me, Solid Tools là Procedural Component: muốn sửa tay hay chạy lệnh Megasu lên thì Explode to Inputs trước.
6. Tọa độ màn hình trong Ruby là pixel logic từ 2025; tính lại khi máy có scale màn hình khác 100%.

## Phần G. Tên lệnh Ruby `Sketchup.send_action` [SL]
1. **Chọn công cụ:** `"selectSelectionTool:"`, `"selectLineTool:"`, `"selectRectangleTool:"`, `"selectCircleTool:"`, `"selectArcTool:"`, `"selectMoveTool:"`, `"selectPushPullTool:"`, `"selectRotateTool:"`, `"selectScaleTool:"`, `"selectOffsetTool:"`, `"selectExtrudeTool:"` (Follow Me), `"selectMeasureTool:"` (Tape Measure), `"selectPaintTool:"`, `"selectEraseTool:"`, `"selectOrbitTool:"`, `"selectDollyTool:"` (Pan), `"selectZoomTool:"`, `"selectTurnTool:"` (Look Around), `"selectSectionPlaneTool:"`.
2. **Xem:** `"viewZoomExtents:"`, `"viewTop:"`, `"viewFront:"`, `"viewRight:"`, `"viewIso:"`.
3. **Edit:** `"editUndo:"`, `"editRedo:"`, `"editHide:"`, `"editUnhide:"`.
4. Tên phải có dấu hai chấm cuối; gọi sai không báo lỗi rõ, nên chụp màn hình kiểm công cụ đang chọn. Công cụ mới 2025 tới 2027 (Flip, Copy Along...) chưa biết tên send_action: (chưa rõ), gọi qua menu.
