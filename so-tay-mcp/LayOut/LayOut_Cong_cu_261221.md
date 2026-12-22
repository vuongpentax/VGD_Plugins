---
ten: LayOut - cong cu va cach thao tac chuot
cong_cu: LayOut (di kem SketchUp Pro/Studio), Windows
phien_ban_tham_chieu: LayOut 2027.0 (cung ban SketchUp 2027.0, build 27.0.264) - may anh dung 2027
nguon: help.sketchup.com muc LayOut (giao dien, LayOut Tools, phim tat, zoom va pan, chon, nhan doi, xoa, sap xep, layer, trang, kich thuoc, model SketchUp, render, references, Document Setup, Scaled Drawing) va ghi chu phat hanh 2024.0 toi 2027.0; doc ngay 21/12/2026
cap_nhat: 2026-12-21
doc_khi: Claude dieu khien chuot, ban phim trong cua so LayOut (dan trang, viewport, kich thuoc, chu, trang, layer, xuat)
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, LayOut/LayOut_API_261221.md, LayOut/LayOut_Cap_nhat_261221.md, SketchUp/SketchUp_Cong_cu_261221.md]
---

# LayOut 2027: công cụ và cách Claude thao tác chuột

1. **Khi nào đọc file ni:** Claude điều khiển chuột, bàn phím (computer use) trong cửa sổ LayOut. Việc dựng hàng loạt (nhiều trang, nhiều viewport, xuất PDF) thì đọc `LayOut/LayOut_API_261221.md` trước: làm bằng API nhanh và chắc hơn bấm chuột.
2. **Nhãn xác minh** (giống các file công cụ khác): [CT] đã chạy thử trên máy anh; [TL] theo trang chính thức; [SL] suy luận, chưa chạy thử; (chưa rõ) không có nguồn. **[Mới 2025]**, **[Mới 2026]**, **[Mới 2027]**: công cụ mới ở bản đó (chi tiết `LayOut/LayOut_Cap_nhat_261221.md`).
3. **Tình trạng:** chưa có bước nào trong file ni chạy thử trên máy anh; phím Ctrl (chép khi Move) và Alt (hút, đổ mẫu) là anh chốt 22/12/2026. Mọi chỗ không ghi [TL] là [SL]. Chạy thử được thì sửa nhãn thành [CT] và ghi bài học vào `03_Bai_hoc.md`.
4. **Tên menu, nút để tiếng Anh** như trên máy; trang chính thức không có bản tiếng Việt.

---

## Phần A. Giao diện LayOut 2027 trên Windows

1. **Thanh menu [TL]:** File (mở, lưu, xuất, in, chèn model SketchUp, CAD), Edit (Undo, Redo, Copy, Paste, Clipping Mask, Group, Preferences), View (thanh công cụ, zoom, trình chiếu), Text, Arrange (thứ tự lớp, căn, Object Snap, Grid Snap), Tools (đủ bộ công cụ), Pages, Window (các bảng, khay, Document Setup), Help.
2. **Thanh công cụ mặc định [TL]:** các công cụ hay dùng (bảng Phần C). Bản 2027 giao diện Windows và Mac giống nhau, thanh công cụ và khay kéo gắn được như SketchUp [Mới 2027].
3. **Thanh trạng thái (đáy cửa sổ) [TL]:**
   1. Trái: ô **Measurements** (gõ số khi vẽ, dời, xoay, co giãn).
   2. Giữa: tên công cụ đang dùng, gợi ý cách dùng, chế độ của công cụ.
   3. Phải: danh sách zoom.
4. **Tab tài liệu [Mới 2027]:** mở nhiều file .layout trong một cửa sổ (tab hoặc cửa sổ nổi); Ctrl+Tab đổi tab. Đóng hết tab LayOut vẫn mở. **Trước mỗi thao tác kiểm đúng tab tài liệu** (giống quy tắc tab model của SketchUp 2027).
5. **Bảng (panel) trong khay [TL]:** Colors, Pattern Fill, Shape Style, SketchUp Model, Scaled Drawing, Dimension Style, Text Style, Pages, Layers, Scrapbook; thêm **Image Adjustments [Mới 2027]**. Bảng nào không thấy thì mở ở menu Window. Window > New Tray tạo khay mới; kéo tab khay ra để tách khay [TL].
6. **Document Setup [TL]:** trang chính thức ghi mở ở **Window > Document Setup** (trang giao diện lại nói File có mục chỉnh Document Setup: kiểm trên máy, chưa rõ). Các mục: Auto Text, Grid, Groups, Paper, References, Rendering, Units.
   1. **Units** quyết định đơn vị hiện ở ô Measurements. Đặt **mm** trước khi gõ số.
   2. **Paper:** khổ, hướng giấy, lề, màu nền.
   3. **Rendering:** Display Resolution (mặc định Medium), Output Resolution (mặc định High), Output Override (xuất viewport thành Vector hoặc Hybrid; tắt nếu muốn xuất raster).
   4. **References:** danh sách file nguồn; file cũ hoặc mất hiện chữ đỏ; nút Update, Relink, Unlink.

## Phần B. Phím tắt mặc định [TL]

Nguồn: trang "Adding and Editing Keyboard Shortcuts" (không tách Windows, Mac) và các trang zoom, sửa. Phím trên máy anh có thể đã đổi: lần đầu mở **Preferences > Shortcuts** (Edit > Preferences) đối chiếu, có ô Filter để lọc tên lệnh.

| Lệnh | Phím |
|---|---|
| Select | Space |
| Erase | E |
| Move | M |
| Rotate | Q |
| Scale | S |
| Style (hút và áp kiểu nét, tô) | B; giữ **Alt** để hút mẫu rồi đổ mẫu (anh chốt 22/12/2026) |
| Line | L |
| 2-Point Arc | A |
| Rectangle | R |
| Circle | C |
| Offset | F |
| Text | T |
| Linear Dimension | D |
| Fillet | Shift+F [Mới 2026] |
| Chamfer | Shift+C [Mới 2026] |
| Trim | Shift+T [Mới 2026] |
| Extend | Shift+E [Mới 2026] |
| Pan | H; giữ bánh chuột kéo |
| Zoom Window | Z [Mới 2025] |
| Zoom to Page | P [Mới 2025] |
| Zoom Selection | Alt+Z |
| Zoom Extents (vừa mọi thứ trên trang) | Alt+Shift+Z |
| Zoom | lăn chuột |
| Bring Forward / Send Backward | + / - |
| Draft Mode (hiện giản lược khi xem) | V |
| Copy, Cut, Paste | Ctrl+C, Ctrl+X, Ctrl+V |
| Duplicate | Ctrl+D |
| Undo, Redo | Ctrl+Z, Ctrl+Y |
| Find and Replace (chữ) | Ctrl+F |
| Xóa vùng chọn | Delete |
| Sửa chữ, sửa kích thước đang chọn | Enter |

1. **Không có phím mặc định** [TL, trang không ghi]: Label, Angular Dimension, Polygon, Ellipse, Freehand, Split, Join, Add Page, Next Page, Previous Page. Gọi qua menu Tools hoặc Pages, hoặc nút trên thanh công cụ.
2. **Draft Mode (V):** hiện nét giản lược (không độ dày, không nét đứt, không tô mẫu) cho nhẹ; xuất vẫn đủ [TL 2024.0]. **Tắt Draft Mode trước khi chụp màn hình để kiểm nét** [SL].

## Phần C. Công cụ trên thanh mặc định [TL trang LayOut Tools]

| Công cụ | Làm gì | Phím |
|---|---|---|
| Select | Chọn | Space |
| Line | Nét thẳng | L |
| Freehand | Nét vẽ tay | |
| Arc | Cung theo góc | |
| 2 Point Arc | Cung qua 2 đầu, kéo độ võng | A |
| 3 Point Arc | Cung từ tâm xoay | |
| Pie | Cung kín hình rẻ quạt | |
| Rectangle | Chữ nhật | R |
| Rounded Rectangle | Chữ nhật bo góc | |
| Lozenge | Chữ nhật bo tròn hai đầu | |
| Bulged Rectangle | Chữ nhật hai cạnh phình | |
| Circle | Tròn | C |
| Ellipse | Elip | |
| Polygon | Đa giác đều | |
| Offset | Dời song song nét, hình | F |
| Fillet | Bo góc giữa hai đối tượng | Shift+F |
| Chamfer | Vát 45° giữa hai nét | Shift+C |
| Trim | Cắt phần thừa | Shift+T |
| Extend | Kéo dài nét | Shift+E |
| Text | Ô chữ (có khung hoặc không) | T |
| Label | Chú thích có đường dẫn mũi tên | |
| Linear Dimension | Kích thước thẳng | D |
| Angular Dimension | Kích thước góc | |
| Group | Nhóm đối tượng | |
| Erase | Xóa | E |
| Style | Hút kiểu nét, tô rồi áp cho đối tượng khác | B |
| Split | Tách nét, hình | |
| Join | Nối hình chồng nhau | |
| Start Presentation | Trình chiếu toàn màn hình | |
| Add Page | Thêm trang | |
| Next Page, Previous Page | Sang trang sau, trước | |

1. Trim và Extend chung một ô trên thanh công cụ (mũi tên chọn); Fillet và Chamfer chung một biểu tượng [TL 2026.0].
2. Move, Rotate, Scale không nằm trong bảng của trang LayOut Tools nhưng có phím M, Q, S [TL] và có trong menu Tools [SL].

---

## Phần D. Cách dùng từng việc

### D1. Chèn model SketchUp và chỉnh viewport
1. **Chèn [TL]:** sang đúng trang, File > Insert, chọn file .skp, Open. Model hiện thành một viewport (khung xanh khi chọn).
2. **Từ SketchUp [TL]:** File > Send to LayOut của SketchUp, hoặc Megasu To LayOut, Send Selected to LayOut (`Megasu/Megasu_Cong_cu_261221.md`).
3. **Bảng SketchUp Model** (chọn viewport trước):
   1. **Scene:** chọn scene trong danh sách Scene ở mục Viewport, hoặc chuột phải viewport > Scenes [TL].
   2. **Render mode [TL]:** Vector (nét sắc, phóng không vỡ, có thể không hiện texture, model nặng render lâu), Raster (giống màn hình SketchUp, nặng máy), Hybrid (kết hợp, cập nhật chậm hơn).
   3. **Auto [TL]:** bật thì LayOut render mỗi khi đổi. Tắt thì có nút **Render**; render xong hiện **Rendered**. Model nặng: tắt Auto, chỉnh xong mới bấm Render [SL].
   4. **Tags [TL]:** bật tắt tag bằng con mắt ở mục Tags; Ctrl+bấm chọn nhiều tag, Shift+bấm chọn một dãy.
   5. **Link [TL]:** đổi viewport sang file .skp khác.
   6. **Ambient Occlusion, Environment** [Mới 2025 TL]; **Image Adjustments** (Opacity, Brightness & Contrast, Hue & Saturation, Reset All) cho viewport raster, hybrid [Mới 2027 TL].
   7. Tỉ lệ, phối cảnh hay song song, hình chiếu chuẩn: có trong bảng nhưng trang chính thức đã đọc không ghi tên ô (chưa rõ). Chụp màn hình bảng rồi bấm theo chữ thấy được.
4. **Nhiều hình của cùng model:** chép viewport (Ctrl+C, Ctrl+V hoặc Ctrl+D) rồi đổi scene từng bản; LayOut dùng chung một file .skp [TL].
5. **Sửa model:** chuột phải viewport > **Open with SketchUp**, sửa, File > Save trong SketchUp; LayOut cập nhật theo bản đã lưu [TL]. Nếu References báo cũ: Document Setup > References > Update [TL].
6. **Không bấm đúp vào viewport** khi chỉ muốn chọn nó: bấm đúp là vào chỉnh camera trong viewport, làm scene lệch khỏi bản gốc [SL]. Lỡ vào thì Esc hoặc bấm ra ngoài, rồi chọn lại scene ở danh sách Scene [SL]. Ruby đọc được camera đã đổi chưa và đặt lại (`camera_modified?`, `reset_camera`, `LayOut/LayOut_API_261221.md` mục 3).
7. Viewport SketchUp không nằm được trong Scaled Drawing; muốn vẽ đè lên viewport thì để viewport ở layer riêng khóa lại [TL].

### D2. Kích thước thẳng, kích thước góc [TL trang Marking Dimensions]
1. **Linear Dimension (D):** bấm điểm đầu, bấm điểm cuối, kéo ra ngoài để đặt khoảng cách đường kích thước, bấm lần ba. Đường kích thước tự khóa ngang, đứng hoặc vuông góc với hai điểm.
   1. Alt (Windows): kích thước kiểu isometric; trang cũng ghi Alt hoặc Alt+Shift để bỏ ràng buộc (chưa rõ, kiểm trên máy).
   2. Ctrl: đổi bên hiện số.
   3. Kích thước nối tiếp: bấm đúp vào đầu mút của kích thước kề bên.
2. **Angular Dimension (Tools > Dimensions > Angular):** bấm một nét hoặc điểm của cạnh thứ nhất (thấy On Line hoặc On Point), rê về phía đỉnh và bấm; bấm cạnh thứ hai; rê về đỉnh, khi thấy chấm rỗng ở giao điểm thì bấm; rê ra hướng muốn đo và bấm đặt.
3. **Đo trên viewport:** hình song song (ortho) cho số đo chiếu; hình phối cảnh cho khoảng cách thật. Từ 2024 kích thước không bắt vào mép khung viewport [TL 2024.0]: bấm đúng điểm trên hình model.
4. **Bảng Dimension Style (Window > Dimension Styles):** vị trí chữ (Above, Center, Below), hướng chữ, Display Units, **Scale** (Auto Scale hoặc chọn tay), kiểu chiều dài (Decimal...), đơn vị, độ chính xác, đường gióng (Gap, Length). Bản vẽ VTBIM: Decimal, mm, 0 số lẻ [SL theo `01_Quy_tac_chung_261221.md` mục 3].
5. **Sửa chữ kích thước:** chọn kích thước, Enter (hoặc bấm đúp), chọn ô chữ, Enter, sửa; giữ phần trong dấu `< >` để số còn tự cập nhật; bấm đúp chỗ trống hai lần để thoát.
6. Kích thước gắn với đối tượng LayOut chỉ tự cập nhật khi **Object Snap** bật (mặc định bật, kiểm ở menu Arrange).

### D3. Vẽ chữ nhật, nét bằng số [TL trang Making Rectangles]
1. Rectangle (R): bấm điểm đầu, gõ `kích thước ngang,kích thước dọc` (ví dụ `100mm,50mm`) rồi Enter.
2. Điểm đầu theo tọa độ tuyệt đối: gõ `[x,y]` trong ngoặc vuông, tính từ **góc trên trái** của trang, trục Y hướng xuống.
3. Shift giữ trong lúc kéo: hình vuông. Ctrl giữ trước khi bấm điểm đầu: vẽ từ tâm.
4. Rounded Rectangle: vẽ xong gõ bán kính kèm `r` (ví dụ `5mm r`) rồi Enter.
5. Line (L), Circle (C), Offset (F): gõ số rồi Enter như SketchUp [SL]; trang đã đọc không ghi cú pháp riêng.
6. **Luôn ghi đơn vị** khi gõ (`mm`) để không phụ thuộc Units của tài liệu [SL].

### D4. Dời, xoay, co giãn [TL trang Arranging; ghi chú 2025.0]
1. Từ 2025 ba công cụ dùng được khi chưa chọn gì và bấm kiểu SketchUp [Mới 2025].
2. **Move (M):** bấm vật, rê, bấm lần hai. Đang Move nhấn **Ctrl** để chép, giống SketchUp (anh chốt 22/12/2026); chế độ Copy, Stamp chép nhiều bản. Alt không dùng để chép (trang Copying ghi Alt là sai so với máy anh).
3. **Select + kéo:** giữ Ctrl trước khi kéo để chép [TL].
4. **Rotate (Q):** bấm điểm gốc, bấm điểm xoay, bấm lần ba để chốt.
5. **Scale (S):** một điểm (chọn vật, rê, bấm) hoặc hai điểm (chọn vật, bấm gốc, bấm điểm thứ hai).
6. Gõ khoảng, góc, tỉ lệ vào ô Measurements được với cả ba công cụ; trang không ghi cú pháp [TL]. Mảng kiểu `5x`, `/5` (chưa rõ, trang không nhắc).
7. **Thứ tự lớp:** Arrange > Bring to Front, Bring Forward (+), Send Backward (-), Send to Back; **căn:** Arrange > Align (Left, Right, Top, Bottom, Center...), Space, Flip (chọn từ hai vật) [TL].

### D5. Chọn [TL trang Selecting Things]
1. Bấm bằng Select. Shift+bấm: thêm, bấm lại để bớt.
2. Quét **trái sang phải**: chỉ vật nằm trọn trong khung. Quét **phải sang trái**: cả vật chạm khung.
3. Esc thoát lệnh, thoát nhóm đang sửa [SL]. Ctrl+A chọn hết (chưa rõ, trang không ghi).
4. Vật trên layer khóa không chọn được [SL theo quy tắc layer khóa].

### D6. Layer [TL trang Using Layers]
1. Bảng **Layers** (Window > Layers): nút **+** thêm, **-** xóa; bấm đúp tên để đổi tên.
2. **Layer đang vẽ:** bấm vào layer, bút chì đỏ đánh dấu layer nhận đối tượng mới.
3. **Khóa:** biểu tượng ổ khóa; khóa áp cho mọi trang.
4. **Ẩn:** con mắt; chỉ áp cho **trang đang mở**, kể cả layer dùng chung.
5. **Layer dùng chung (shared):** biểu tượng bốn trang ở cột phải (khung tên, logo nằm đây); layer thường: một trang. Bấm biểu tượng để đổi loại.
6. **Đưa vật sang layer khác:** bấm layer đích, chọn vật bằng Select, chuột phải > **Move to Layer** > Current hoặc tên layer.
7. **Quy ước cho Claude [SL]:** khung tên trên layer dùng chung và khóa; viewport một layer riêng, khóa khi vẽ ghi chú; ghi chú, kích thước một layer riêng. Mỗi trang phải luôn còn ít nhất một layer mở khóa và đang hiện (giới hạn của API, `LayOut/LayOut_API_261221.md` mục 2).

### D7. Trang [TL trang Managing and Navigating Pages]
1. Bảng **Pages:** Add, Duplicate, Delete, Rename, Move Up, Move Down, Show In Presentation.
2. Chuyển trang: nút Next Page, Previous Page trên thanh công cụ, menu Pages > Next / Previous, hoặc bấm trang trong bảng Pages.
3. Chọn một hoặc một dãy trang, chuột phải > **Export** hoặc **Print** [Mới 2025].
4. Phím chuyển trang mặc định: trang không ghi (chưa rõ); xem Preferences > Shortcuts.

### D8. Bản vẽ theo tỉ lệ, Draw Mode [TL trang Creating a Scaled Drawing; Mới 2027]
1. Bảng **Scaled Drawing** > **Enter Draw Mode:** khung vẽ 1:1 tọa độ thật, trục đỏ xanh tại 0,0; kéo thanh Hide, Fade để làm mờ phần ngoài.
2. Vẽ xong bấm **Exit Draw Mode** hoặc Esc: LayOut gom thành nhóm có tỉ lệ (viền chấm). Tỉ lệ mặc định 1:50 (hệ mét); chọn trước hoặc sau. Chọn viewport trước khi vào thì tỉ lệ lấy theo viewport.
3. Sửa: chọn nhóm tỉ lệ, bấm đúp hoặc Edit Drawing, sửa, Exit Draw Mode.
4. Nhóm có sẵn: chuột phải > Scale > chọn tỉ lệ; sai thì **Remove Scale** rồi chọn lại.

### D9. Chữ, nhãn, bảng
1. **Text (T):** bấm để gõ chữ không khung, kéo để tạo ô có khung [SL theo mô tả công cụ]. Kiểu chữ ở bảng Text Style.
2. **Label:** chú thích có đường dẫn; nhãn gắn vào model hiện được thông tin model (ví dụ diện tích mặt) [TL]. Thứ tự bấm (chưa rõ, trang đã đọc không ghi).
3. **Auto-Text:** chữ tự điền (tên trang, số trang, ngày...) đặt ở Document Setup > Auto Text [TL]; dùng cho khung tên [SL].
4. **Bảng (Table):** trang "Adding Tables to a Document" chưa đọc (chưa rõ). Bảng nhiều số liệu nên dựng bằng API (`Layout::Table`).

### D10. Xuất, in [TL trang Exporting or Printing]
1. Xuất được: PDF (một file nhiều trang), ảnh JPEG, PNG, DWG, DXF; in.
2. Trước khi xuất kiểm Document Setup > Paper (nền, đường lề) và Rendering (Output Resolution).
3. Đường menu chính xác (File > Export > ...) và các ô trong hộp thoại: trang con chưa đọc (chưa rõ). Chụp màn hình hộp thoại và đọc trước khi bấm.
4. **Không ghi đè file có sẵn** khi anh không bảo; hộp thoại hỏi ghi đè thì dừng và hỏi anh.

---

## Phần E. Vòng thao tác chuẩn khi Claude điều khiển chuột trong LayOut [SL]

Áp dụng cùng `01_Quy_tac_chung_261221.md` (hỏi anh trước, không thử bừa, nhắc lưu). Chưa chạy thử: chạy được thì ghi lại.

1. **Trước khi bắt đầu:**
   1. Hỏi anh: file .layout nào (hoặc tạo mới từ mẫu nào), khổ giấy, tỉ lệ, trang nào, việc cụ thể. Không tự đoán khổ giấy, tỉ lệ.
   2. Nhắc anh lưu file (Ctrl+S) trước khi làm. Chỉ tự lưu khi anh cho phép (`01_Quy_tac_chung_261221.md` mục 4.3).
   3. Kiểm đúng **tab tài liệu** (2027 mở nhiều file) và đúng trang (bảng Pages).
   4. Kiểm Document Setup > Units là mm.
   5. Lần đầu trên máy: mở Preferences > Shortcuts đối chiếu bảng Phần B; chỗ khác thì ghi vào `03_Bai_hoc.md`.
2. **Mỗi cú bấm:**
   1. Chụp màn hình **trước** khi bấm; xác định vị trí nút, ô từ chính ảnh vừa chụp, không dùng tọa độ cũ (bảng, khay có thể đã dời).
   2. Chọn công cụ bằng **phím tắt** (Phần B) thay vì dò biểu tượng; công cụ không có phím thì dùng menu Tools, Pages (tên menu ít đổi hơn biểu tượng).
   3. Bấm Space về Select trước khi đổi sang việc khác; Esc để hủy lệnh đang dở.
   4. Chụp màn hình **sau** mỗi bước; đọc thanh trạng thái (công cụ đang dùng, gợi ý) và ô Measurements.
3. **Gõ số thay vì kéo chuột:**
   1. Bấm điểm đầu, rồi gõ số luôn (không cần bấm vào ô Measurements), Enter. Ghi đơn vị `mm`.
   2. Vị trí tuyệt đối dùng `[x,y]` tính từ góc trên trái trang (D3).
   3. Kéo chuột chỉ dùng khi không gõ số được; kéo xong chụp màn hình kiểm.
4. **Zoom trước khi bấm điểm nhỏ:** P (Zoom to Page) để thấy cả trang; Z (Zoom Window) hoặc lăn chuột để phóng chỗ cần bắt điểm; điểm bắt (inference) hiện chữ gợi ý (On Line, On Point...) thì mới bấm.
5. **Bảo vệ thứ đã có:**
   1. Khóa layer khung tên và layer viewport khi vẽ ghi chú (D6), mở khóa khi cần sửa rồi khóa lại.
   2. Không bấm đúp vào viewport nếu không định chỉnh camera (D1.6).
   3. Không xóa, không di chuyển đối tượng anh đã đặt nếu anh không bảo.
6. **Viewport:** model nặng tắt Auto, chỉnh xong mới Render; tắt Draft Mode (V) trước khi chụp kiểm nét.
7. **Hoàn tác:** Ctrl+Z hoàn tác lệnh gần nhất; bấm sai thì Ctrl+Z ngay rồi chụp màn hình kiểm lại.
8. **Sai mà không rõ vì sao:** dừng, chụp màn hình, hỏi anh. Không bấm thử liên tục.
9. **Không bấm** nút đăng, chia sẻ ra ngoài, hay cài gì nếu anh không bảo; không đóng tài liệu chưa lưu.
10. **Xong việc:** báo anh đã làm gì trên trang nào; nhắc anh Ctrl+S.

## Phần F. Chưa xác minh, cần kiểm trên máy anh

1. Đường mở Document Setup: Window hay File.
2. Tên các ô tỉ lệ, phối cảnh, hình chiếu chuẩn trong bảng SketchUp Model.
3. Thứ tự bấm Label; công cụ Table; hộp thoại xuất PDF, ảnh, DWG.
4. Phím chuyển trang; Ctrl+A; cú pháp mảng chép trong ô Measurements.
5. Danh sách bảng trong khay mặc định của bản 2027 (trang Panels and Trays chỉ liệt kê 10 bảng, chưa có Image Adjustments).
6. Hidden Line Rendering engine mới bật mặc định ở Preferences > Performance [TL 2027.0]: nét vector lạ thì thử về engine cũ.

## Nguồn (đọc ngày 21/12/2026)
- https://help.sketchup.com/en/layout/introducing-layout-interface
- https://help.sketchup.com/en/layout/layout-tools
- https://help.sketchup.com/en/layout/adding-and-editing-keyboard-shortcuts
- https://help.sketchup.com/en/layout/zooming-and-panning-view
- https://help.sketchup.com/en/layout/selecting-things
- https://help.sketchup.com/en/layout/copying-and-pasting-locking-erasing-and-other-editing-tasks
- https://help.sketchup.com/en/layout/arranging-moving-rotating-and-scaling-entities
- https://help.sketchup.com/en/layout/using-layers
- https://help.sketchup.com/en/layout/managing-and-navigating-pages
- https://help.sketchup.com/en/layout/marking-dimensions
- https://help.sketchup.com/en/layout/using-inferences
- https://prod-aws-help.sketchup.com/article/3000199 (Making Rectangles)
- https://help.sketchup.com/en/layout/importing-sketchup-model
- https://help.sketchup.com/en/layout/selecting-scenes
- https://help.sketchup.com/en/layout/rendering-models
- https://help.sketchup.com/en/layout/managing-changes-and-updates-sketchup-files-within-layout
- https://help.sketchup.com/en/layout/creating-panel-trays
- https://help.sketchup.com/en/layout/document-setup
- https://help.sketchup.com/en/layout/creating-scaled-drawing
- https://help.sketchup.com/en/layout/exporting-or-printing-your-layout-document
