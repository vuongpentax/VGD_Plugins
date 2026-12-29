---
ten: Cach ve - quy trinh dung va quy cach cac kieu nha
ap_dung_cho: moi cong cu (lenh ghi kem nguon (MS) Megasu, (SU) SketchUp, (ZSU), (KSU))
megasu_doi_chieu: 2.0.6 (ten lenh), quy trinh viet tu ban 1.5.6, bo sung lenh moi 1.6.9 toi 2.0.6
doc_khi: bat dau dung mot cong trinh hoac mot phan (luoi cot, tuong, cua, san, thang, mai, op, don file); can kich thuoc, quy cach nha o, nha xuong; dung tu go cong nghiep (ZSU), nesting va xuat CNC (KSU)
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 03_Bai_hoc.md, Megasu/Megasu_Cong_cu.md, SketchUp/SketchUp_Cong_cu.md, ZSU/ZSU_Cong_cu.md, KSU/KSU_Cong_cu.md]
---

# Cách vẽ: quy trình dựng và quy cách các kiểu nhà (cập nhật 29/12/2026)

1. **File ni có:**
   1. Phần A: bảng tra 36 việc (mục 2), 11 quy trình dựng (mục 6 tới 16), danh sách kiểm sau khi dựng (mục 17).
   2. Phần B: quy tắc, kích thước dựng theo bộ VTBIM của anh (mục 20 tới 33), mẫu nhà ở, mẫu nhà xưởng.
   3. Phần C: tủ, đồ gỗ công nghiệp bằng ZSU, nesting và xuất CNC bằng KSU (mục 40 tới 45).
2. **File ni không có:** cách bấm từng lệnh (tra `Megasu/Megasu_Cong_cu.md` hoặc `SketchUp/SketchUp_Cong_cu.md`), quy tắc chung và vòng dựng chuẩn (xem `01_Quy_tac_chung.md`), tên lệnh đã đổi (xem `Megasu/Megasu_Cap_nhat.md`).
3. **Ký hiệu:** (MS) lệnh Megasu; (SU) lệnh SketchUp; (ZSU), (KSU) nút của bộ XSU; [TL] theo tài liệu (nhật ký Megasu, sổ tay cũ, trang chủ); [SL] suy luận, chưa chạy thử; [CT] đã chạy thử. Thứ tự lệnh trong các quy trình phần lớn là [SL].
4. **Số mục:** giữ đánh số của sổ tay phối hợp cũ (mục 2, 6 tới 17, 20 tới 33) để các chỗ dẫn chéo không lệch; Phần C đánh từ 40. Mục 1, 3, 4, 5, 18, 19 cũ đã chuyển sang file khác.
5. **Tên lệnh:** đã đổi sang tên Megasu 2.0.6. Gặp tên lạ thì tra Phần A của `Megasu/Megasu_Cap_nhat.md`.
6. **Nguồn Phần B:** bộ quy tắc VTBIM anh gửi ngày 15/12/2026 (gốc ở thư mục kênh `megasu/nguon-quy-tac-vtbim/`). Sổ tay vẽ anh đưa lên GitHub là file `docs/reference/vtbim/ai_bridge.zip` trong repo VGD_Plugins; các file quy tắc .md trong đó GIỐNG HỆT bản gốc ni (đã so từng file ngày 18/12/2026), nên Phần B đã gồm đủ.

---

# PHẦN A. QUY TRÌNH DỰNG

## 2. Bảng tra nhanh: việc này dùng lệnh nào

| STT | Việc | Lệnh ưu tiên | Dự phòng / phụ trợ |
|---|---|---|---|
| 1 | Vẽ nét, nhiều nét song song, nét lệch một bên | (MS) Polyline, Multi Line, Offset Line; Normal Line chỉ để vẽ nét vuông góc tới cạnh, mặt | (SU) Line |
| 2 | Vẽ hình chữ nhật, tròn, đa giác | (MS) Rounded Rectangle, 3D Rectangle, 3 Point Circle, 3D Circle, Polygon by Side | (SU) Rectangle, Circle, Polygon |
| 3 | Cung, đường cong, nét tiếp tuyến | (MS) Arc, 3D Arc, Bezier, Helix, Convert to Bezier; Tangent Lines (nét tiếp tuyến với đường tròn, đường tròn tiếp xúc cạnh) | (SU) Arc, Freehand |
| 4 | Làm mượt, đơn giản, xén nét | (MS) Smooth Curves, Simplify Curves, Rebuild Curves, Modify Curve, Weld to Arcs; xén nét thừa: Trim Edges, Trim Boundary | (SU) không có tương đương |
| 5 | Đường gióng, đo | (MS) Guide Line (cũ: 2 Point Guide), Guide Rectangle, Guide Box, Offset Point, Measure Length, Area by Points | (SU) Tape Measure, Protractor |
| 6 | Đẩy kéo khối | (MS) Push Pull, Step Push Pull, Extrude to Face; Wave Push Pull (mặt phẳng thành mặt lượn sóng) | (SU) Push/Pull |
| 7 | Offset | (MS) Offset, Offset Loop, 3D Offset | (SU) Offset |
| 8 | Dời, chép, mảng | (MS) Move, Copy Multiple, Grid Array, Path Array, Scatter | (SU) Move (Ctrl để chép, gõ `*5`) |
| 9 | Xoay | (MS) Rotate: gõ góc, nhấn phím mũi tên, xoay theo trục của vật (từ 2.0.4); Random Rotate xoay ngẫu nhiên nhiều vật | (SU) Rotate khi cần xoay quanh một điểm tự chọn |
| 10 | Co giãn | (MS) Random Scale, Shear | (SU) Scale |
| 11 | Đối xứng | (MS) Mirror, Mirror 3 Points, Symmetry | (SU) Flip |
| 12 | Quét tiết diện dọc đường | (MS) Len chân tường, phào một profile: Sweep Along Path (tab Tools, nhóm Profile); nhiều profile: Build Along Path (tab Architecture, nhóm Assembly); dầm kết cấu nhà: Beam Along Path, Bars from Edges | (SU) Follow Me |
| 13 | Mặt nối tiết diện, màng, phồng, vải; lấp khoảng trống | (MS) Loft, Membrane, Inflate, Multi Inflate; Cloth (cũ: Cloth Gravity; vải rơi, phồng, gối); Fill Gap (gộp Create Boundary Face) | (SU) không có |
| 14 | Cắt giao, cộng trừ khối | (MS) Boolean: Union, Subtract, Trim, Intersect, Split Solids | (SU) Intersect Faces, Solid Tools, Outer Shell |
| 15 | Gom nhóm | (MS) Group from Edges, Group from Faces, Group from Nested, Auto Group | (SU) Make Group, Make Component |
| 16 | Trục của group | (MS) Auto Axes, Reset Axes, các lệnh Origin | (SU) Change Axes |
| 17 | Tường, cửa | (MS) Wall, Edges to Walls, Door, Window, Opening, Place in Wall; Door from Face, Window from Face cho ô khoét sẵn | (SU) không có |
| 18 | Cầu thang, sàn | (MS) Stair, Stair L/U, Stair From Faces, Floor | (SU) không có |
| 19 | Cột, dầm, móng | (MS) Column from Grid, Beam from Grid, Footing, Strip Footing (móng băng) | (SU) không có |
| 20 | Mái, khung, ngói | (MS) Roof, Roof Frame, Roof Tiles | (SU) không có |
| 21 | Ốp hoàn thiện, mặt dựng | (MS) Build Finish, Build Finish from Points, Facade Tiles, Glazing from Faces (cũ: Curtain Wall from Faces) | (SU) không có |
| 22 | Vật liệu, texture | (MS) Planar, Camera, Box, Cylinder, Sphere, Object, Quad, Follow, Path Mapping; Unwrap; Along Longest Edges (cũ: Align Texture) | (SU) Paint Bucket, Materials panel |
| 23 | Kích thước | (MS) Continuous, Baseline, Angular, Automatic Dimension | (SU) Dimension, Text |
| 24 | Mặt cắt | (MS) Section Box (bấm lại là sửa hộp đang có, từ 2.0.2) | (SU) Section Plane |
| 25 | Camera, cảnh | (MS) Create Camera, Camera Manager, Convert to Scene, Update Camera | (SU) Scenes panel |
| 26 | Nắng, sương | (MS) Edit Sun, Edit Fog, New Fog | (SU) Shadows panel |
| 27 | Ẩn hiện, quản lý lớp | (SU) Tags, Outliner | (MS) Color by Height để xem nhanh |
| 28 | Sửa tham số | (SU) Entity Info (bảng tham số Megasu nằm trong đó) | |
| 29 | Lật mặt | (MS) Reverse Faces (cũ: Flip Faces), Fix Flipped | (SU) Reverse Faces, Orient Faces |
| 30 | Dọn mô hình | (MS) Quick Purge (cũ: Model Purge, Purge Unused), Purge Coplanar Edges; bỏ góc bo, vát, lỗ, gờ cho nhẹ: Heal Faces, Heal Holes, Heal Corners (mục 14) | (SU) Eraser, Soften Edges, Model Info > Purge |
| 31 | Ván, cánh, ngăn kéo tủ gỗ công nghiệp | (ZSU) Tạo ván, Tạo cánh, Đục khung, Ngăn kéo | (MS) Cube để phác khối bao |
| 32 | Bản lề, liên kết, mộng, rãnh trên ván | (ZSU) Bản lề, Liên kết, Mộng gỗ, Bào rãnh, Âm dương, Khấu ván, Tiết diện | (MS) không có |
| 33 | Co kéo, bo góc, uốn cong ván | (ZSU) Co kéo, Bo góc, Uốn cong | (MS) Stretch, Round Corner (cũ: Round Edges), Bend to Arc cho khối không phải ván |
| 34 | Dán cạnh, khử dao | (ZSU) Dán cạnh, Khử dao | (MS) không có |
| 35 | Gắn nhãn, đổi tên, nesting, sơ đồ cắt | (KSU) Gắn nhãn, Đổi tên, Nesting, Tối ưu ván, Xếp tấm, Chọn tấm, Thêm tấm, Xếp hàng, Nét cắt cuối, Chống bay, Đánh số ván | (MS), (SU) không có |
| 36 | Thống kê, in tem, xuất DXF, NC | (KSU) Thống kê, In tem, Gia công | (SU) Generate Report, Export (chỉ bản Pro) |

Ghi chú bảng:
1. Lệnh nào có trong Megasu là **[TL]** theo nhật ký hoặc sổ tay cũ, trừ Auto Group, Color by Height chỉ thấy trên trang chủ (chưa biết tab).
2. Cột "Lệnh ưu tiên" là theo luật ở `01_Quy_tac_chung.md` mục 1 **[SL]**.
3. Dòng 27: không thấy lệnh Megasu nào trong nhật ký cho việc ni; có thể Megasu có mà nhật ký không nhắc **[SL]**. Dòng 14: đủ 5 lệnh trong bảng lệnh trên máy anh **[BL]**, nhật ký 1.9.1, 1.9.2 có nhắc Boolean, Trim, Intersect **[TL]**, chưa chạy thử; các bước (SU) Solid Tools ở mục dưới là cách dự phòng.
4. Dòng 31 tới 36 (thêm 21/12/2026): theo mảng đồ gỗ, xem Phần C mục 40. Tên nút ZSU, KSU là **[TL]** theo xsu.vn; cách dùng **[SL]**.


## 6. Quy trình 1: Lưới trục, cột, dầm, móng

1. Mục đích: dựng khung kết cấu từ lưới trục.
2. Các bước:
   1. (MS) Guide Line (cũ: 2 Point Guide) hoặc Multi Line vẽ lưới trục. Dự phòng (SU) Tape Measure kéo đường gióng.
   2. (MS) Column from Grid: chọn lưới, mỗi giao điểm một cột (1.5.2) **[TL]**.
   3. (MS) Beam from Grid: chọn lưới, dầm theo đường lưới, nhận cả guide line (1.5.2) **[TL]**; dựng khối kín cả khi dầm khép vòng giữa nhịp (1.5.2) **[TL]**.
   4. (MS) Footing ở chân cột (sổ tay cũ; cách chọn đầu vào chưa rõ). Móng băng dưới tường: (MS) Strip Footing chọn cạnh trục móng **[BL]**.
   5. (SU) Tags: gán cột, dầm, móng vào tag Kết cấu.
3. Lỗi hay gặp **[SL]**: lưới lệch vài mm thì không ra cột ở giao điểm đó. Dùng guide line để không để lại cạnh thừa.
4. Ghi chú MCP **[SL]**: cả hai lệnh cần chọn lưới trước; cỡ cột, dầm chỉnh bằng Entity Info.

## 7. Quy trình 2: Tường từ bản vẽ CAD, cửa đi, cửa sổ, lỗ mở

1. Mục đích: từ mặt bằng 2D ra tường có cửa.
2. Các bước:
   1. (MS) Import 2D đưa DWG/DXF vào (sổ tay cũ), hoặc kéo thả file lên thanh công cụ (1.5.0) **[TL]**.
   2. (SU) Tags: tắt các lớp CAD không cần (kích thước, ký hiệu); (SU) Eraser xóa nét rác.
   3. (MS) Weld to Arcs hoặc Simplify Curves nối các nét CAD vụn **[SL]** (lệnh có trong nhật ký, cách dùng cho CAD là suy luận).
   4. (MS) Edges to Walls trên cạnh trục tường; hoặc (MS) Wall vẽ tay.
   5. (MS) Door, Window, Opening, Place in Wall; bắt điểm trung điểm cạnh đáy tường (1.5.4), bắt điểm dưới chuột kể cả nét CAD trên sàn (1.8.6) **[TL]**.
   6. (MS) Wall Opening cho lỗ tự do: Tab đổi hình, gõ `1200x1400` **[TL]** (sổ tay cũ).
   7. (MS) Window from Face, Door from Face khi đã vẽ sẵn mặt ô cửa hoặc đã khoét ô ở bước 6: bấm vào ô, cửa dựng vừa khít ô (1.7.0) **[TL]**; thứ tự bấm **[SL]**. (MS) Move Opening dời cửa (1.5.4) **[TL]**; (MS) Open Leaf mở cánh.
   8. (SU) Tags: tắt lớp CAD gốc khi xong.
3. Mẹo **[SL]**: chỉnh độ dày tường bằng Entity Info, không Push Pull.
4. Lỗi hay gặp **[SL]**: cạnh CAD chồng nét làm tường đứt; dọn ở bước 2 và 3.
5. Ghi chú MCP **[SL]**: Edges to Walls cần chọn cạnh trước; Door, Window có thể mở bảng thư viện, cần chụp màn hình để chọn mẫu.

## 8. Quy trình 3: Sàn và cầu thang

1. Các bước:
   1. (MS) Rounded Rectangle hoặc 3D Rectangle vẽ vùng sàn nếu chưa có mặt; dự phòng (SU) Rectangle. Đã có viền kín (chân tường, nét CAD) thì thử (MS) Fill Gap lấp mặt trong viền (1.9.2) **[SL]**.
   2. (MS) Floor dựng sàn.
   3. (MS) Offset hoặc Offset Loop tạo viền, lỗ thông tầng **[SL]**.
   4. (MS) Stair, Stair L/U, Stair From Faces. Cần bậc rời khỏi bản thang (ốp bậc khác vật liệu, gán tag riêng **[SL]**) thì nhấn phím Down khi chạy Stair, Stair From Faces (1.9.3) **[TL]**. Ram dốc xoắn nhiều vòng: Helix Ramp, theo số vòng hoặc độ dốc (2.0.3) **[TL]**; ram thẳng, ram cong đơn giản: Ramp **[BL]**.
   5. (SU) Intersect Faces hoặc Solid Tools > Subtract khi cần khoét sàn theo khối cầu thang, chỉ làm sau khi đã chốt tham số **[SL]**.
2. Mẹo: bản trước 1.4.9 có lỗi góc Slab cầu thang **[TL]** (sổ tay cũ).
3. Ghi chú MCP **[SL]**: Stair cần bấm điểm trong khung nhìn; nên gõ số vào Measurements thay vì kéo.

## 9. Quy trình 4: Mái, khung mái, ngói, máng xối

1. Chuẩn bị:
   1. (MS) Offset Loop đỉnh tường ra ngoài một đoạn bằng chiều dài vươn mái **[SL]**; dự phòng (SU) Offset.
   2. Mặt nền mái phải là một mặt phẳng kín; nếu bị chia, (MS) Purge Coplanar Edges hoặc (SU) Eraser xóa nét chia **[SL]**.
2. Các bước (tính năng từng lệnh **[TL]**, thứ tự **[SL]**):
   1. (MS) Roof: chọn mặt nền, Enter xem trước, chốt (1.5.2). Roof thay chỗ mặt; Ctrl giữ mặt và dựng vật mới. Mặc định có Gable Walls. Thickness 0 chỉ dựng mặt mái. Chế độ Normal gộp Hip, Gable, Shed, Custom (1.5.1).
   2. (MS) Roof Frame: lớp Hips & Ridges, các thanh khác cắt theo (1.5.0); thanh thẳng hàng qua hai mặt đối nhau, chia đều (1.5.1); mỗi lớp một thanh trượt (1.5.3).
   3. (MS) Roof Tiles: mỗi viên một vật; Ribbed, Ridge Caps (Angular, Round, Thai), Verge Caps (1.5.0); xếp từ giữa, thẳng hàng hai mặt (1.5.3); cỡ chỉnh bằng Tile Width (1.5.1). Mái cong kiểu Asian: Finish rải được ngói và úp nóc theo mặt cong (1.9.8).
   4. (MS) Assembly, thư mục Roof, 7 kiểu máng xối (1.5.2).
   5. (SU) Tags: tách Mái, Khung mái, Ngói thành tag riêng; tắt Ngói khi dựng tiếp vì nặng **[SL]**.
   6. (SU) Solid Tools > Trim hoặc Intersect Faces cho chỗ mái giao tường lệch, chỉ khi Megasu không tự cắt **[SL]**.
3. Mẹo **[SL]**: dựng mái một lần trên cả mặt nền để khung và ngói thẳng hàng giữa các mặt. Muốn nhẹ để render: Thickness 0, bỏ Roof Frame.
4. Lỗi đã sửa: mái bằng thừa cạnh chia đôi mặt (1.5.1) **[TL]**.
5. Ghi chú MCP **[SL]**: Roof cần chọn mặt trước rồi gửi Enter hai lần. Roof Frame chỉnh bằng thanh trượt, cần chụp màn hình để kéo.

## 10. Quy trình 5: Ốp hoàn thiện bề mặt và mặt dựng

1. Các bước (thứ tự **[SL]**):
   1. (MS) Group from Faces tách mặt cần ốp thành group riêng nếu muốn ốp độc lập (1.2.1) **[TL]**.
   2. (MS) Build Finish: chọn nhiều mặt, kể cả mặt trong group, Enter xem trước (1.5.1) **[TL]**; kết quả gom vào một group (1.5.3) **[TL]**. Ốp gạch: chọn vật liệu gạch trước, chọn mặt, chạy, đổi cỡ viên và kiểu xếp, dời điểm bắt đầu để bớt viên cắt, Enter 1 lần chốt; ra nhóm "Hoàn thiện sàn", chừa mảng ngạch cửa **[CT 21/12]** (`Megasu/Megasu_Cong_cu.md` D8).
   3. (MS) Build Finish from Points khi không có mặt, bấm các góc (1.5.2) **[TL]**.
   4. (MS) Facade Tiles, Facade Curtain, Glazing from Faces (cũ: Curtain Wall from Faces) cho mặt dựng (sổ tay cũ); lưới Glazing xoay được theo góc bất kỳ (1.9.2) **[TL]**.
   4a. Ốp mặt cong hai chiều, mặt tự do: Finish phủ được từ 1.9.8 **[TL]**; máy còn bản trước thì chỉ ốp được mặt cong một hướng **[BL]**.
   5. (MS) Replace All Finishes đổi kiểu ốp hàng loạt (sổ tay cũ).
   6. (MS) Planar, Box, Cylinder, Sphere, Object, Quad Mapping, Along Longest Edges (cũ: Align Texture) gán và chỉnh texture (1.2.1 đến 1.3.8, tên mới 1.8.8) **[TL]**. Dự phòng (SU) Paint Bucket chỉ để gán màu trơn.
   6a. Chọn lệnh trải texture **[SL]**: mặt phẳng dùng Planar Mapping (phím mũi tên chọn trục); mặt cong, vật nhiều mặt cần liền vân dùng Unwrap; lưới tứ giác đã có một mặt đúng vân thì Follow Mapping trải tiếp; ảnh chụp ghép theo góc nhìn dùng Camera Mapping. Tính năng **[TL 1.8.8]**, chưa chạy thử.
   7. (SU) Tags: tag Hoàn thiện.
2. Mẹo **[TL]**: Box, Cylinder, Sphere Mapping bỏ qua vật bị khóa (1.3.8); (SU) Lock những gì không muốn đổi texture.
3. Lỗi hay gặp: chia đố vách kính trên mặt cong chưa làm được, đang chờ ở phiếu hỗ trợ #69 của anh **[TL]**.
4. Ghi chú MCP: Build Finish cần chọn mặt trước **[CT]**; gọi được bằng `Megasu::Commands.run(:build_finish)` **[CT]**; chọn mẫu ốp trong bảng thư viện nên cần chụp màn hình **[SL]**.

## 11. Quy trình 6: Phào chỉ, dập hình, cụm lắp ráp

1. Chọn lệnh theo tiết diện (anh chốt 18/12, sửa 21/12/2026): len chân tường, phào chỉ một đối tượng dùng Sweep Along Path (đường nhiều cong, góc thì vẽ path trước); nhiều profile dùng Assembly; Beam chỉ dùng khi vẽ kết cấu nhà. Vật giống nhau làm component (`01_Quy_tac_chung.md` mục 3).
2. Các bước (thứ tự **[SL]**, trừ chỗ ghi **[CT]**):
   1. Vẽ đường dẫn: (MS) Polyline hoặc chọn cạnh có sẵn (Normal Line là nét vuông góc, không dùng vẽ đường dẫn).
   1a. Len chân tường, phào một profile: (MS) Sweep Along Path, nút ở tab Tools, nhóm Profile (anh chốt 21/12/2026).
   1b. Chỉ khi vẽ kết cấu nhà (dầm), thanh chữ nhật, tròn theo đường: (MS) Beam Along Path; đặt đường dẫn ở cao độ MẶT TRÊN thanh vì mặt cắt treo dưới đường **[CT 1.6.8]**. Mỗi cạnh một thanh: (MS) Bars from Edges **[CT 1.6.8]**. Cách gọi: `Megasu/Megasu_Cong_cu.md` D14.
   1c. Nhiều profile theo đường: (MS) Build Along Path, nút ở tab Architecture, nhóm Assembly (id Ruby `assembly_along_path`), profile nằm bên trái chiều đi **[CT 1.6.8]** (D13).
   2. (MS) Profile, Sweep Profile hoặc Profile Along Path chạy tiết diện. Dùng thay cho (SU) Follow Me, vì sửa lại được bằng Edit Profile, Edit Path, Replace All Profiles (sổ tay cũ). Góc gấp giữ nét vát (1.3.5) **[TL]**.
   3. (MS) Pick Profile lấy tiết diện có sẵn (chỉ biết tên từ nhật ký).
   4. (SU) Follow Me chỉ dùng khi tiết diện là hình tự vẽ mà Megasu không nhận **[SL]**.
   5. (MS) Stamp Shape, Stamp Array dập hình; Shift hay Alt bật Group, dùng được cả Depth âm (1.1.9) **[TL]**.
   6. (MS) Assembly đặt cụm từ thư viện (1.3.5) **[TL]**; cụm tự đặt ở hai đầu, các góc, bỏ cụm chồng (1.6.9) **[TL]**.
   6a. Cụm theo mẫu riêng (lan can, hàng rào): (MS) Create Assembly, Import vật mẫu đang chọn, chỉnh trong cửa sổ 3 tab (1.6.9) **[TL]**; dùng thay bước 7 **[SL]**. Cách bấm: `Megasu/Megasu_Cong_cu.md` khối D12.
   7. (SU) Make Component khi cụm tự vẽ cần lặp nhiều chỗ **[SL]**. Cụm Megasu: bọc một cấp group trước rồi mới Make Component, kẻo mất tùy chỉnh (anh chốt 18/12/2026).
3. Ghi chú MCP **[SL]**: khi bảng thư viện mở, nút khác chạy bằng một cú bấm (1.2.7) **[TL]**; chọn đường dẫn trước rồi chọn mẫu.

## 12. Quy trình 7: Mặt cong, khối tự do

1. Các bước (tính năng **[TL]**, thứ tự **[SL]**):
   1. Đường cong: (MS) Bezier, chuột phải sửa điểm, thanh trượt số đoạn (1.5.6); (MS) Convert to Bezier biến chuỗi cạnh có sẵn thành Bezier (1.5.5).
   2. (MS) Rebuild Curves cho các tiết diện cùng số đoạn trước khi Loft.
   3. Dựng mặt: (MS) Loft, xem trước bằng thanh trượt, Enter mới dựng (1.5.5), giữ Shift lúc dựng để giữ lưới ô ở chỗ phẳng (2.0.4); (MS) Membrane, Inflate (lưới Triangles hay Quads, Inflate nhận Rise 0) (1.5.6); (MS) Multi Inflate gợn sóng (1.5.5).
   4. Ống: (MS) Pipe chế độ Round, Rectangle, Hose; chuột phải sửa điểm (1.5.6); theo đường có sẵn dùng Pipe Along Path. Trước 1.9.2 không chạy theo đường lò xo hay đường tự cắt, SketchUp có thể văng **[TL]**.
   5. Khối cơ bản: (MS) Cube, 3 Point Cube, Diagonal Cube và nhóm Solids (1.5.5, 1.5.6).
   6. (MS) Slice Evenly cắt lát có khe hở (1.5.5).
   7. Cắt khối cong với khối khác: (MS) Boolean, dùng bản 1.9.2 trở lên (bản trước có lúc không ra khối khi hai khối cong cắt nhau **[TL]**); dự phòng (SU) Intersect Faces, Solid Tools, Outer Shell **[SL]**.
   8. (MS) Smooth: bấm cạnh, mặt để làm mềm hoặc làm cứng chỗ đó (1.7.1) **[TL]**; dùng sau khi cắt **[SL]**. Dự phòng (SU) Soften/Smooth Edges.
   9. (MS) Fill Gap lấp mặt vào khoảng trống giữa các khối rời nhau (1.9.2) **[TL]**; cách bấm chưa rõ, đọc dòng Hint khi rê chuột lên nút.
   9a. Mặt phẳng thành mặt lượn sóng, gợn tự nhiên (vách trang trí, mặt nước): (MS) Wave Push Pull (2.0.4) **[TL]**; cách bấm chưa rõ. Ván gỗ cần xuất CNC thì không dùng **[SL]**.
   10. Vải phủ, rèm, cờ, gối: (MS) Cloth (cũ: Cloth Gravity) mô phỏng vải trong cửa sổ riêng (1.9.5) **[TL]**: chọn sẵn vật đỡ, vì vải chỉ nằm lên vật đang chọn, không có mặt đất ẩn (2.0.1); chọn mặt làm vải ngay trong cửa sổ, ghim cạnh bằng Pin Edge, bấm Play mới chạy (2.0.0) **[TL]**. Chưa chạy thử. Dáng phồng đơn giản thì Inflate, Membrane đủ và dễ điều khiển hơn **[SL]**.
2. Lỗi đã sửa: Purge Coplanar Edges đục lỗ mặt cong có cạnh mềm (1.5.5) **[TL]**.
3. Ghi chú MCP **[SL]**: lệnh nhóm ni dựa nhiều vào thanh trượt và chuột phải; dáng đơn giản thì dựng bằng API Ruby rồi dùng Megasu chỉnh.

## 13. Quy trình 8: Rải, mảng, ngẫu nhiên

1. Các bước:
   1. (SU) Make Component cho vật mẫu (cây, viên gạch) **[SL]**.
   2. (MS) Scatter: chế độ Grid và Fit, Tab đổi chế độ (1.3.5, 1.3.6) **[TL]**.
   3. (MS) Grid Array: gõ `4x3`, thanh trượt Count, Gap (1.3.5) **[TL]**.
   4. (MS) Path Array dọc đường dẫn, Offset hai đầu (1.2.2, 1.2.4) **[TL]**.
   5. (MS) Random Rotate, Random Scale, Random Move, Random Transform; gõ `0.8,1.2`; World, Local (1.2.3) **[TL]**.
   6. (MS) Attractor Transform, Rotate, Scale, Move theo điểm hút hay đường dẫn (1.2.6) **[TL]**.
   7. (SU) Move với Ctrl rồi gõ `*5` chỉ khi chép ít bản theo một hướng đơn giản **[SL]**.
2. Ghi chú MCP **[TL]**: Scatter chỉ nhận Spacing hay Gap trong Measurements; thông số khác phải kéo thanh trượt (1.3.6).

## 14. Quy trình 9: Nhập mô hình nặng, làm nhẹ

1. Các bước:
   1. (MS) Import 3D hoặc kéo thả file lên thanh công cụ (1.5.0) **[TL]**; giữ đúng chỗ group khi bật Center Origin (1.5.3) **[TL]**.
   2. (MS) Optimize Model (cũ: Reduce Model) giảm mặt; (MS) Retopology dựng lại mặt cong lộn xộn thành lưới tứ giác đều (1.8.6) **[TL]**; (MS) Make Proxy thay vật nặng; (MS) Save Selection lưu riêng vật đang chọn ra file SketchUp mới (1.9.6) **[TL]**, hỏi anh tên và chỗ lưu trước **[SL]**; (MS) Create Cutout cho cây, người dạng ảnh (sổ tay cũ).
   2a. Khối cứng nhiều chi tiết nhỏ (thiết bị, phụ kiện): (MS) Heal Faces gỡ góc bo, vát, lỗ, hốc, gờ rồi lấp kín; Heal Holes lấp mọi lỗ; Heal Corners đưa mọi góc bo, vát về góc sắc (1.9.5) **[TL]**. Chỉ dùng cho vật bối cảnh, làm trên bản sao. KHÔNG dùng cho vật cần làm thật: ván ZSU, KSU có lỗ khoan, tường có ô cửa, chi tiết diagram, vì lỗ mất theo **[SL]**.
   3. (SU) Outliner kiểm tra cấu trúc group sau khi nhập **[SL]**.
   4. (SU) Tags gán vật nhập vào tag riêng để tắt khi dựng **[SL]**.
2. Ghi chú MCP **[SL]**: Import mở hộp thoại chọn file của Windows; kéo thả hoặc API Ruby `model.import` có thể dễ điều khiển hơn.

## 15. Quy trình 10: Mặt cắt, camera, cảnh, nắng, xuất LayOut

1. Các bước:
   1. (MS) Section Box cắt hộp; đang có hộp mà bấm lại thì sửa hộp đó, không ra hộp mới (2.0.2) **[TL]**; dự phòng (SU) Section Plane cho một mặt cắt đơn **[SL]**.
   2. (MS) Create Camera, Camera Manager; Orbit, Pan, Zoom hay đổi scene thì thoát nhìn qua camera **[TL]**.
   3. (MS) Edit Sun: bấm đặt la bàn, phím mũi tên đặt nắng trái, phải, sau, trước camera (1.2.1) **[TL]**; thanh trượt North Angle (1.3.2) **[TL]**. (MS) Edit Fog, New Fog (1.3.2) **[TL]**.
   4. (MS) Convert to Scene, Update Camera, Frame Ratio (sổ tay cũ); (SU) Scenes panel chỉnh thuộc tính lưu của scene (tag nào hiện, mặt cắt nào bật) **[SL]**. Tạo, cập nhật scene có thể hiện câu hỏi lưu style (1.9.6) **[TL]**: chụp màn hình, trả lời rồi mới làm tiếp **[SL]**.
   5. (MS) Continuous, Baseline, Automatic Dimension đo kích thước (1.3.4 **[TL]** có tên lệnh).
   6. (MS) Send Selected to LayOut (sổ tay cũ); hoặc script VGD_Scenes_To_Layout của anh. Dàn trang, kích thước, xuất trong LayOut: `LayOut/LayOut_API.md` (Ruby) và `LayOut/LayOut_Cong_cu.md` (chuột).
2. Ghi chú MCP **[SL]**: phím mũi tên của Edit Sun hợp với MCP vì không cần bấm tọa độ.

## 16. Quy trình 11: Dọn mô hình trước khi giao

1. Các bước (thứ tự **[SL]**):
   1. (MS) Fix Flipped, Reverse Faces (cũ: Flip Faces) sửa mặt lật (1.2.5) **[TL]**; dự phòng (SU) Orient Faces.
   2. (MS) Purge Coplanar Edges xóa cạnh thừa trên mặt phẳng (dùng bản 1.5.5 trở lên).
   3. (SU) Soften Edges cho mặt cong còn lộ nét.
   4. (MS) Quick Purge (cũ: Model Purge, Purge Unused); rồi (SU) Model Info > Statistics > Purge Unused để kiểm lại.
   5. (SU) Outliner, Tags kiểm tên group, tag lần cuối.
2. Rủi ro **[SL]**: dọn cạnh trên đối tượng tham số có thể làm mất tham số; lưu file trước khi dọn.

## 17. Kiểm sau khi dựng (checklist)

1. **Sau mỗi bước lệnh:**
   1. (SU) Zoom Extents, chụp màn hình góc Iso; với mặt bằng thì Top + Parallel Projection.
   2. Đọc (SU) Entity Info của vật vừa dựng: đúng loại đối tượng, đúng kích thước, đúng tag.
   3. Sai mà chưa làm bước khác: Ctrl+Z rồi làm lại. Sai mà không hiểu vì sao: DỪNG, chụp màn hình, hỏi anh. Không đoán tiếp.
2. **Sau mỗi tầng:**
   1. Cột thẳng hàng từ móng lên (L2); đếm cột bằng số giao điểm lưới.
   2. Tường khép góc, bao 220, ngăn 110 (T1); khối trắng (T8).
   3. Cửa đúng mã, đúng chiều mở, không đặt cột giữa cửa (C1, C2, L2).
   4. Sàn đúng cao độ anh cho, dày 120 (F3); sàn WC, ban công hạ 50 (F4).
   5. Mỗi cấu kiện nằm đúng tag tầng (FL1, FL2...).
3. **Trước khi giao file:**
   1. Chạy quy trình 11 (mục 16): mặt lật, nét thừa, Quick Purge.
   2. Tắt tag Lưới, xóa đường gióng thừa.
   3. Chụp 4 hình: mặt bằng từng tầng, Iso trước, Iso sau, mặt cắt nếu có.
   4. Ghi lỗi gặp và cách sửa vào `03_Bai_hoc.md`.

---

# PHẦN B. QUY TẮC VÀ KINH NGHIỆM DỰNG HÌNH

Gộp từ bộ quy tắc VTBIM anh gửi ngày 15/12/2026 (thư mục kinh_nghiem_ve và quy_tac, bản gốc ở megasu/nguon-quy-tac-vtbim/). Phần A nói dùng lệnh nào; Phần B nói dựng ra cái chi, kích thước bao nhiêu. Đơn vị mm.

## 20. Cách áp dụng

1. Nhãn:
   1. **[DUYỆT]** = bắt buộc.
   2. **[ĐỀ XUẤT]** = dùng khi không có yêu cầu khác; báo anh để duyệt.
   3. **(chưa có)** = hỏi anh, không tự đoán.
2. Thứ tự ưu tiên: yêu cầu của lần giao việc (kể cả ảnh, DWG mẫu) > [DUYỆT] > [ĐỀ XUẤT] > mẫu theo loại nhà (mục 31, 32).
3. Mã quy tắc giữ nguyên mã gốc (ví dụ C1, W1) để tra chéo với bộ VTBIM. Riêng nhánh F đã đổi mã (F1 tới F4, mã gốc ghi trong ngoặc; mục 33). Mã mới thêm theo tiền tố nhánh + số tiếp theo.
4. Phạm vi: Phần B chỉ ghi quy tắc DỰNG mô hình. Kích thước, chữ, cốt, ký hiệu, tờ bản vẽ là việc lập hồ sơ, ghi riêng (mục 30).
5. Góp ý mới cùng chủ đề thì sửa thẳng quy tắc cũ, không thêm dòng trùng.
6. Chỗ hai nguồn lệch nhau: em ghi ở mục 33, chờ anh chốt. Trong lúc chờ, dùng bản có nhãn [DUYỆT].

## 21. Thứ tự dựng một công trình

1. Hỏi và chốt: loại nhà (nhà ở, nhà xưởng), số tầng, kích thước lô, yêu cầu riêng.
2. Tóm tắt phương án gửi anh duyệt (lưới cột, tường bao, phòng, cửa, cao độ).
3. Dựng từ tầng dưới lên tầng trên. Mỗi cấu kiện thuộc một tầng; tường, cột mặc định cao tới sàn tầng kế trên.
4. Trong mỗi tầng: lưới → cột → dầm → tường bao → tường ngăn → sàn, sàn hạ → cửa → cầu thang → thiết bị WC → nội thất.
5. Mái sau cùng, rồi tổng thể sân vườn.
6. Sau mỗi nhóm việc: chụp màn hình kiểm (mục 17 của file ni và vòng dựng ở `01_Quy_tac_chung.md` mục 4).

## 22. Tầng, cao độ, sàn (nhánh F)

1. **F1 Tên tầng (gốc T7) [DUYỆT]:** tầng ±0.000 = FL1, rồi FL2, FL3… tới mái. Cốt sân = GROUND FLOOR.
2. **F2 Cao độ tầng nhà ở (gốc S4) [DUYỆT]:**
   1. ±0.000 = mặt sàn hoàn thiện FL1. Sân −450.
   2. **ĐÃ CHỐT 18/12/2026 (lời anh):** cao độ tầng mỗi công trình mỗi khác, nên TRƯỚC KHI DỰNG mỗi công trình phải hỏi anh cao từng tầng. Không tự lấy số mặc định. Con số 3900/3300 trong các ví dụ chỉ để minh họa cách tính.
3. **F3 Sàn dày (gốc T5) [DUYỆT]:** 120, trừ khi anh chỉ định khác.
4. **F4 Hạ sàn (gốc T6) [DUYỆT]:** WC, ban công, lô gia, hiên, sân phơi hạ 50 so với sàn tầng; sàn 3D hạ theo.
5. Cách dựng trong SketchUp **[SL]**:
   1. Mỗi tầng một tag (FL1, FL2…) hoặc group tầng, đặt đúng cao độ.
   2. Sàn: (MS) Floor, dày 120.
   3. Sàn hạ: dựng sàn riêng cho phòng đó, mặt trên thấp hơn 50, khoét lỗ tương ứng ở sàn chính.

## 23. Cột (nhánh L)

1. **L2 Bố trí cột [DUYỆT]:**
   1. Lưới đều, ít loại nhịp. Nhịp BTCT kinh tế 6000–9000; nhà ở, nhà phố 3300–5000.
   2. Cột thẳng hàng từ móng tới mái, không cột chuyển.
   3. Cột đặt trong tường hoặc góc phòng; không đặt giữa lối đi, chỗ đỗ xe, giữa cửa.
2. **L3 Cỡ cột nhà ở [ĐỀ XUẤT]:** 220 × 220 tại giao trục (từ mẫu nhà ở).
3. Lưới trục **[SL]**: vẽ lưới bằng (MS) Guide Line (cũ: 2 Point Guide; đường gióng), dùng làm đầu vào cho Column from Grid và Beam from Grid. Không giữ trục như nét vẽ; xong cột, dầm thì gom đường gióng vào tag Lưới để tắt.
4. **L4 Dầm [DUYỆT]** (anh chốt 15/12/2026: "Dựng dầm luôn"):
   1. Dựng dầm ngay lúc dựng mô hình, theo lưới cột, bằng (MS) Beam from Grid.
   2. Dầm nhà ở 220 × 300 [ĐỀ XUẤT] (từ mẫu nhà ở); dầm thang 220 × 450 theo R2.
   3. Đáy sàn trùng mặt trên dầm; dầm thuộc tầng của sàn nó đỡ **[SL]**.
   4. Màu trắng (T8); gán tag Kết cấu.

## 24. Tường (nhánh T)

1. **T1 Độ dày [ĐỀ XUẤT]:** tường bao 220; tường ngăn 110; tường WC 110; tường cạnh thang, bếp chịu lực 220.
2. **T3 Đường chuẩn [DUYỆT]:**
   1. Tường bao vẽ theo MẶT NGOÀI, đi chiều kim đồng hồ, dày vào trong.
   2. Tường ngăn vẽ theo TIM.
   3. Vẽ thành chuỗi điểm liền, vòng kín cho tường bao, để góc tự nối.
3. **T8 Màu [DUYỆT]:** tường, cột, dầm, sàn mặc định TRẮNG (3D và bản vẽ). Mặt anh tự sơn thì giữ màu.
4. **T2 Tường cũ, phá dỡ:** (chưa có), hỏi anh.
5. Cách dựng **[SL]**: (MS) Wall hoặc Edges to Walls; tìm trong Entity Info ô chọn đường chuẩn (ngoài, tim, trong). Chưa kiểm Megasu có ô ni chưa; nếu không có thì vẽ đường dẫn lệch nửa độ dày vào trong rồi dựng theo tim.

## 25. Cửa (nhánh C)

1. **C1 Hướng mở [DUYỆT]:**
   1. Cửa phòng mở VÀO phòng; cửa WC mở VÀO WC.
   2. Bản lề phía tường gần; mở 90° thì cánh áp SÁT tường.
   3. [ĐỀ XUẤT] Cửa chính mở vào nhà.
2. **C2 Kích thước [DUYỆT]:**
   1. Cửa chính rộng ≥ 2400, 2 cánh.
   2. Cửa phòng: gỗ 900 × 2200. Cửa WC: nhôm kính mờ 800 × 2200.
   3. Cửa sổ rộng 1200–1600.
   4. Cửa đi 1 cánh rộng tối đa 1200; rộng hơn thì 2 cánh.
3. **C3 Bậu cửa sổ [ĐỀ XUẤT]:** cửa sổ thường bậu cao 900; cửa sổ WC 600 × 600, bậu cao 1600 (từ mẫu nhà ở). Megasu 1.8.6 trở lên chỉnh Sill (cao bậu) từng cửa trong Entity Info **[TL]**.
4. **C12 Vị trí cửa phòng, WC [DUYỆT]:** mép ô cửa cách tường vuông góc gần nhất 100.
5. **C10 Không đè cột [DUYỆT]:** mép khuôn cửa cách mép cột ≥ 100. Cửa sát góc có cột thì dời ra.
6. Luật đặt **[DUYỆT]**: cửa luôn thuộc một tường, tâm cửa nằm trên trục tường; không đặt cửa trùm qua chỗ giao tường.
7. Cách dựng **[SL]**: (MS) Door, Window, Opening, Place in Wall; bắt trung điểm cạnh đáy tường (1.5.4) rồi (MS) Move Opening dời theo C12, C10; chỉnh chiều mở và phía bản lề trong Entity Info, kiểm bằng chụp màn hình mặt bằng. Ô đã khoét đúng vị trí, đúng cỡ từ trước thì dùng (MS) Door from Face, Window from Face bấm vào ô (1.7.0) **[TL]**, khỏi dời lại; vẫn kiểm C12, C10.

## 26. Cầu thang (nhánh R)

1. **R1 Bậc [DUYỆT]:**
   1. Chiều cao bậc = chiều cao tầng / (số mặt bậc + 1). Bậc khoảng 170, chấp nhận 150–190.
   2. Số bậc cao lẻ, tốt nhất 4n+1 (17, 21, 25; 19 được).
   3. Ví dụ: FL1 cao 3900, 23 bậc → 170 (muốn đúng 4n+1 thì 21 bậc → 186); FL2 cao 3300, 19 bậc → 174.
2. **R2 Cấu tạo thang BTCT [DUYỆT]:**
   1. Bản thang BTCT đổ liền dày 150, bậc xây gạch trên bản, mặt bậc, mũi bậc, cổ bậc ốp đá.
   2. Dầm chiếu nghỉ dưới mép chiếu nghỉ nối vế; dầm chiếu tới dưới mép sàn tầng trên, 220 × 450.
3. Cách dựng **[SL]**:
   1. Vẽ mặt bằng thang bằng nét 2D: mỗi bậc, mỗi chiếu nghỉ là một mặt khép kín.
   2. (MS) Stair From Faces trên các mặt đó (tương đương cách VTBIM dựng thang từ nét 2D). Dự phòng (MS) Stair, Stair L/U gõ số.
   3. Không tự dựng khối thang bằng Push Pull từng bậc.
   4. Khoét sàn tầng trên chỗ thang (mục 8).

## 27. WC (nhánh W)

1. **W5 Phạm vi lúc dựng [DUYỆT]:**
   1. Đặt: bệ xí, lavabo (kèm gương), sen tắm, tiểu nam, nữ, bồn tắm, máy giặt, vách kính.
   2. Không đặt: phễu thu, đèn, quạt hút, thăm trần, trần, lát ốp (việc lập hồ sơ).
2. **W1 Bố trí [DUYỆT]:**
   1. WC dọc cơ bản 1400 × 2700, cửa ở đầu ngắn.
   2. Dọc một tường dài, từ phía cửa vô: lavabo bàn đá 800 → bệ xí 900 → khu tắm khoảng 1000.
   3. Vách kính chừa lối vô 600 (tối thiểu 550) sát tường bên kia. Vòi sen ở tường cuối, áp sát tường.
   4. Thiết bị đặt sát MẶT TRONG tường, không ăn vào tường.
   5. Sàn hạ 50 (F4). Cửa theo C1, C12.
3. Cách dựng **[SL]**: thiết bị là component (thư viện hoặc (MS) Assembly nếu có mẫu WC); đặt bằng (MS) Move bắt mặt trong tường.

## 28. Phòng (group phòng, nhánh Z) và nội thất (nhánh I)

1. **Z1 Mỗi phòng một group, đúng tên [ĐỀ XUẤT]:**
   1. Mọi không gian có group phòng: phòng, WC, sảnh, hành lang, thang, ban công, lô gia, hiên, sân phơi.
   2. Đặt đúng tên và loại, vì hạ sàn (F4), lát, trần, rải đèn, triển khai WC đều dựa vào loại phòng.
   3. Không dùng Zone: Megasu tới 2.0.6 chưa thấy lệnh Zone, SketchUp cũng không có. Bộ VTBIM gốc gọi là Zone; trong sổ ni đọc là group phòng.
   4. Cách dựng **[SL]**: chọn mặt sàn phòng, (MS) Make Group; đặt tên group theo mẫu Loại_Tầng_Số (ví dụ "WC_FL2_01"); gán tag Phòng. Diện tích đọc bằng (MS) Area by Points hoặc Entity Info.
2. **I1 Phòng ngủ [DUYỆT]:**
   1. Phòng ngủ cơ bản 3000 × 4000.
   2. Giường 1600 × 2000 + 2 tab đầu giường 500 × 500.
   3. Bàn phấn 800 × 500. Tủ áo sâu 600, dài 2000 hoặc hết tường.

## 29. Mái (nhánh M) và tổng thể (nhánh Y)

1. **M1 Mái bằng [DUYỆT]:** dốc 2%.
2. Mái dốc nhà ở: (chưa có), hỏi anh độ dốc và vươn mái.
3. **Y2 Sân vườn, tổng thể:** (chưa có), hỏi anh.
4. Chưa có nhánh: móng, trần. Hỏi anh khi gặp.
5. Cách dựng mái: theo mục 9 (Quy trình 4).

## 30. Phần lập hồ sơ (không làm lúc dựng mô hình)

1. Không vẽ lúc dựng: trục (dạng nét bản vẽ), kích thước, chữ, cốt, tag ký hiệu, bảng, trần, lát ốp. Dầm thì DỰNG lúc dựng mô hình (L4).
2. Khi làm hồ sơ **[ĐỀ XUẤT]**:
   1. Mặt bằng mỗi tầng ghi 2 lớp kích thước: lớp trục và lớp tổng.
   2. Mỗi phòng ghi tên + diện tích.
   3. Mặt cắt, mặt đứng: đường cắt là một đoạn thẳng, hướng nhìn về phía cần thấy.
   4. Cốt cao độ dùng ký hiệu cốt, không gõ chữ tay.
   5. Nét chỉ phân bằng kiểu nét (Pen), không gán màu riêng.
3. Lệnh: (MS) Continuous, Baseline, Automatic Dimension; (MS) Section Box hoặc (SU) Section Plane; xuất LayOut theo mục 15.

## 31. Mẫu nhà ở [ĐỀ XUẤT]

1. Cao tầng: hỏi anh mỗi công trình (mục 22, F2).
2. Tường bao 220, tường ngăn 110, tường WC 110.
3. Lưới trục bước 3300–4500, nhịp 3600–5000; cột 220 × 220 tại giao trục; dầm 220 × 300 (L4).
4. Sàn 120 (nhà phố); sàn WC thấp hơn 50.
5. Cửa chính ≥ 2400 hai cánh mở vào; cửa phòng ngủ 900 mở vào phòng; cửa WC 800 mở vào WC.
6. Cửa sổ 1200–1600, bậu 900; cửa sổ WC 600 × 600, bậu 1600.
7. Mọi phòng có group phòng đặt tên (Z1).

## 32. Mẫu nhà công nghiệp, nhà xưởng [ĐỀ XUẤT]

1. Lưới cột bước 6000, nhịp 18000–24000 (khung thép tiền chế).
2. Cột thép tạm thể hiện bằng cột chữ nhật 400 × 600.
3. Tường bao gạch 220, xây cao 1200–2000, phía trên tôn.
4. Đỉnh cột cao 7000–9000.
5. Mái tôn dốc 10–15%, đầu hồi hai đầu theo phương nhịp (cạnh ngắn).
6. Cửa xe 4000 × 4500 trên trục biên; cửa thoát hiểm 1200 mở RA NGOÀI, cách nhau không quá 50 m (ngoại lệ của C1).
7. Sàn nền bê tông dày 200.
8. Khu văn phòng, WC trong xưởng dùng quy tắc nhà ở.

## 33. Chỗ lệch giữa các nguồn

1. **Cao tầng:** ĐÃ CHỐT 18/12/2026, không dùng số cố định; hỏi anh cao từng tầng trước khi dựng mỗi công trình (mục 22, F2).
2. **Dầm:** ĐÃ CHỐT 15/12/2026, dựng dầm luôn lúc dựng mô hình (L4, mục 23).
3. **Mã trùng:** ĐÃ ĐỔI 23/12/2026 (anh chốt). Tầng sàn sang nhánh F: F1 tên tầng (gốc T7), F2 cao độ (gốc S4), F3 sàn dày (gốc T5), F4 hạ sàn (gốc T6). Tiền tố T chỉ còn cho tường (T1, T2, T3, T8).
4. **Zone:** ĐÃ SỬA 23/12/2026, bỏ Zone, mỗi phòng là một group đặt tên, tag Phòng (mục 28, Z1).
5. **Lệnh VTBIM:** file mac_dinh.md gọi các lệnh MCP riêng của VTBIM (create_walls, place_opening, layout_wc, auto_grid, docset_build…). Em chỉ lấy phần quy tắc; cách làm trong SketchUp đổi sang lệnh Megasu như các mục trên, đánh dấu [SL] vì chưa chạy thử.

---

# PHẦN C. NỘI THẤT GỖ CÔNG NGHIỆP VÀ CẮT CNC (ZSU, KSU)

Thêm ngày 21/12/2026. Anh nói 21/12/2026: ZSU để vẽ nội thất đồ gỗ công nghiệp, KSU để nesting CNC. Ký hiệu nguồn lệnh thêm (ZSU), (KSU). Cách bấm từng nút: `ZSU/ZSU_Cong_cu.md`, `KSU/KSU_Cong_cu.md`. Trang xsu.vn không có hướng dẫn từng nút, nên MỌI thứ tự trong phần ni là [SL], chưa chạy thử.

## 40. Chọn công cụ trong mảng đồ gỗ [DUYỆT, anh chốt 21/12/2026]

1. Tủ, kệ, ván gỗ công nghiệp: (ZSU) trước. Megasu không có lệnh ván, cánh, ngăn kéo, bản lề, liên kết, dán cạnh, khử dao.
2. Phòng, tường, trần, khối phác bao ngoài tủ, đồ trang trí không phải ván: (MS) như Phần A.
3. Từ model tủ tới file máy CNC: chỉ (KSU).
4. Việc trùng (co kéo, bo góc, uốn cong, khoét): với ván ZSU thì dùng nút ZSU để giữ dữ liệu gia công; bảng đối chiếu ở `ZSU/ZSU_Cong_cu.md` Phần E1.
5. Không sửa ván ZSU bằng Push Pull, Scale, Explode, Solid Tools hay Ruby: dữ liệu gia công có thể mất (giống đối tượng tham số Megasu) [SL].

## 41. Hỏi anh trước khi dựng tủ

1. Kích thước tổng (rộng, sâu, cao), loại tủ, số khoang, số cánh, ngăn kéo.
2. Vật liệu và độ dày ván (thùng, hậu, cánh), loại chỉ dán cạnh.
3. Kiểu cánh (trùm, lọt, lùa), loại bản lề, ray ngăn kéo, liên kết (cam, chốt, ốc).
4. Có cài đặt mẫu (preset) ZSU nào của xưởng không; nếu có, dùng đúng preset đó.
5. Khổ ván, Tấm cách nhau, Tấm cách lề, máy CNC và post processor (chỉ khi sắp làm mục 43, 44).

## 42. Quy trình 12: Dựng tủ gỗ công nghiệp bằng ZSU [SL]

1. Phác khối bao tủ (mặt, khối hộp) đúng kích thước: (MS) Cube hoặc 3D Rectangle; hoặc (SU) Rectangle, Push/Pull.
2. (ZSU) Tạo ván: dựng hồi, nóc, đáy, hậu, đợt từ mặt khối phác; dựng đợt, vách bằng cách rê vào khoảng trống giữa các ván (D1).
3. (ZSU) Độ dày, Co kéo: chỉnh độ dày, kéo dài ván cho khớp; Bo góc nếu ván có góc bo.
4. (ZSU) Tạo cánh: dựng và chia cánh vào ô (D2); Đục khung nếu là cánh khung kính.
5. (ZSU) Ngăn kéo: dựng hộc (D3).
6. (ZSU) Bản lề: đánh bản lề, khoan mồi, dấu hướng mở (D4).
7. (ZSU) Liên kết, Mộng gỗ: đánh cam, chốt, mộng giữa các ván chạm nhau (D5).
8. (ZSU) Bào rãnh, Âm dương, Khấu ván, Tiết diện: rãnh hậu, rãnh LED, ngàm, chi tiết gia công.
9. (ZSU) Uốn cong: nếu có ván cong cần sản xuất (xẻ rãnh hoặc bào nền, xương dưỡng).
10. (ZSU) Khử dao: khử góc trong cho dao CNC (D7).
11. (ZSU) Dán cạnh: gán chỉ, chặn cạnh không dán (D6).
12. (ZSU) Phục hồi: dọn ván lỗi nếu có. Lưu file.
- **Kiểm:** mỗi ván một group, đúng độ dày; không ván chồng nhau; cánh, ngăn kéo không va; dán cạnh đủ; chụp màn hình gửi anh duyệt trước khi sang mục 43.

## 43. Quy trình 13: Từ model tủ tới sơ đồ cắt bằng KSU [SL]

1. (KSU) Gắn nhãn cả model; Kiểm nhãn tới khi không còn tấm thiếu (KSU D1).
2. (KSU) Đổi tên tấm theo quy ước của xưởng (tiền tố module, tên tấm, số thứ tự).
3. (KSU) Nesting: khổ ván, khe, lề, Xoay tấm theo vân; bật Hậu kỳ sâu nếu muốn ít ván hơn (KSU D2).
4. (KSU) Sửa sơ đồ: Xếp tấm, Chọn tấm, Thêm tấm, Xếp hàng, Tối ưu ván (KSU D3).
5. (KSU) Nét cắt cuối, Chống bay, Đánh số ván (KSU D4).
6. (KSU) Thống kê: đếm ván, mét dán cạnh, phụ kiện; Ctrl+C dán Excel (KSU D5).
7. (KSU) In tem: chọn mẫu, kiểm xem trước. In ra giấy là việc anh làm.
- **Kiểm:** số tấm sơ đồ bằng số tấm 3D; không tấm lấn, vượt khổ; mét dán cạnh hợp lý.

## 44. Quy trình 14: Xuất file cho máy CNC bằng KSU [SL]

1. (KSU) Gia công: kiểm Cấu hình layer, bảng dao, post processor đúng máy của xưởng (hỏi anh, không đoán).
2. Mô phỏng 2D, 3D; đọc hết cảnh báo (dao quá lớn, đường dao lấn tấm, độ sâu vượt độ dày, đường hở) và sửa.
3. Xuất DXF (bật Bản vẽ tổng hợp để kiểm) hoặc Xuất NC vào thư mục riêng.
4. Gửi anh: đường dẫn thư mục, ảnh mô phỏng, danh sách cảnh báo còn lại.
5. **Không** gửi file sang máy, không chạy máy. Anh duyệt mô phỏng rồi tự chạy.

## 45. Kiểm trước khi xuất CNC (checklist)

1. Mọi tấm có nhãn; Kiểm nhãn sạch (để ý tấm U, L, tam giác nhỏ).
2. Số tấm: model 3D = sơ đồ (để ý tấm tách từ Dynamic Component, yêu cầu #2080 chưa sửa ở 2.9.9).
3. Vật liệu, độ dày từng ván đúng; ván thiếu độ dày thì không xuất được (2.2.4).
4. Không tấm chồng lấn, vượt khổ, lấn vùng cắt cuối.
5. Bản lề, cam, chốt đủ (đếm ở 3D vì Thống kê có thể sót bản lề của cánh không nesting, yêu cầu #2071).
6. Khử dao đủ ở góc trong; mô phỏng không còn cảnh báo dao quá lớn.
7. Mặt trước, mặt sau ván hai mặt đúng; không cảnh báo mặt sau lệch.
8. Post processor, đơn vị mm, gốc cao độ (Mặt bàn) khớp máy.
