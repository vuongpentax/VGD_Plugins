---
ten: Megasu - lich su cap nhat
cong_cu: Megasu
phien_ban_moi_nhat: 2.0.6 (28/12/2026)
doc_khi: truoc khi goi mot lenh Megasu ma khong tim thay nut, hoac khi Megasu vua ra ban moi
file_lien_quan: [00_Muc_luc.md, Megasu/Megasu_Cong_cu.md, 02_Cach_ve.md]
---

# Megasu: lịch sử cập nhật công cụ, bản 1.0.0 tới 2.0.6 (cập nhật 29/12/2026)

1. **File liên quan (đường dẫn tính từ gốc bộ sổ tay):**
   1. `CLAUDE.md` và `00_Muc_luc.md`: đọc trước tiên.
   2. `Megasu/Megasu_Cong_cu.md`: công cụ Megasu làm gì, cách dùng. Tên lệnh trong đó đã theo bản 2.0.6.
   3. `02_Cach_ve.md`: quy trình dựng; gọi lệnh theo tên ở file công cụ.
   4. `SketchUp/SketchUp_Cong_cu.md`: công cụ gốc SketchUp.
2. **Dùng file ni để làm chi:** trước khi gọi một lệnh Megasu, tra mục "Tên lệnh đã đổi" ở đầu file. Megasu đổi tên, gộp lệnh rất nhanh; gọi tên cũ thì không tìm thấy nút.
3. **Thứ tự:** bản MỚI NHẤT ĐỨNG ĐẦU, đi dần về bản 1.0.0.
4. **Bản mới nhất đã ghi:** 2.0.6 (28/12/2026). Tổng cộng 107 bản, từ 27/11/2026 tới 28/12/2026.
5. **Nguồn:** trang cập nhật https://megasu.vn/cap-nhat/ và bản tiếng Anh https://megasu.vn/en/changelog/. Bản 1.0.0 tới 1.4.9 đọc ngày 13/12/2026; bản 1.5.0 tới 1.7.0 do routine theo dõi hằng ngày ghi lại (14/12 tới 19/12/2026); bản 1.6.9 tới 1.7.2 đọc lại trên trang tiếng Anh và tiếng Việt ngày 21/12/2026; bản 1.7.3 tới 1.7.6 đọc trên trang tiếng Anh ngày 22/12/2026; bản 1.7.7 tới 1.8.2 đọc trên trang tiếng Anh ngày 23/12/2026; bản 1.8.3 tới 1.8.7 đọc trên trang tiếng Việt ngày 24/12/2026 (trang tiếng Anh lúc đó trả bản lưu cũ, mới tới 1.8.2: nên đọc trang tiếng Việt trước); bản 1.8.8 tới 1.9.2 đọc trên trang tiếng Việt ngày 25/12/2026; bản 1.9.3 tới 1.9.5 đọc trên trang tiếng Việt ngày 26/12/2026; bản 1.9.6 tới 2.0.6 đọc trên trang tiếng Việt, đối chiếu trang tiếng Anh ngày 29/12/2026.
6. **Cách ghi:** diễn giải bằng lời mình, không chép nguyên văn (nội dung trang thuộc bản quyền Megasu). Tên lệnh giữ đúng tiếng Anh như trang ghi.
7. **Ký hiệu:** [Mới] tính năng mới; [Cải tiến]; [Đổi] đổi cách dùng hoặc đổi tên; [Sửa] sửa lỗi. Dòng "Ý nghĩa" là nhận xét của mình cho người dựng hình.
8. **Cập nhật tiếp:** bản mới thêm lên ĐẦU mục C, cùng mẫu; tên đổi thì thêm lên đầu mục A, VÀ sửa luôn tên lệnh trong `Megasu/Megasu_Cong_cu.md` cùng lúc để hai file khớp nhau. `02_Cach_ve.md` gọi lệnh theo tên ở file công cụ nên thường không phải sửa; nếu có nhắc tên cũ thì sửa luôn.

---

## A. Tên lệnh đã đổi (tên mới nhất đứng đầu, dùng TÊN MỚI khi gọi)

Bản 1.9.6 tới 2.0.6:

1. **Place on Face → Place on Surface** (2.0.0), nay đặt được vật lên mặt cong.
2. **Cloth Gravity → Cloth** (2.0.1), đứng riêng ở đầu nhóm Deform của tab Tools.
3. **Add Vertex → Insert Vertices** (lệnh mới ở 2.0.1, đổi tên ở 2.0.3).
4. **Delete Vertex** gộp vào **Edit Vertices**: chọn đỉnh rồi nhấn Delete (2.0.1).
5. **Ribbon Accent, Ribbon Icon** gộp thành **Accent Color** (2.0.0).
6. **Push Pull** thay **Vector** bằng cách giữ Alt rồi bấm hai điểm (2.0.4). Có lẽ Vector là lệnh Vector Push Pull (mã `vector_push_pull`) [SL]; nút đó còn hay mất: chưa xác minh.
7. Đổi cách dùng mà giữ tên: **Symmetry** (1.9.6), **Settings**, **Quick Access** (2.0.0), **Section Box** (2.0.2), **Rotate**, **Push Pull** (2.0.4). Chi tiết ở mục C.
8. Lệnh mới **Save Selection** (1.9.6); **Uninstall Plugin**, **Silver Mode**, **Gizmo Size** (2.0.0); **Trim Edges**, **Trim Boundary** (2.0.1); **Tangent Lines**, **Face Cross Line**, **Helix Ramp**, **Smooth Wheel Zoom**, **Smooth Pan**, **Smooth Orbit** (2.0.3); **Wave Push Pull** (2.0.4); **Joystick View** (2.0.5).
9. Mã Ruby của các lệnh mới, lệnh đổi tên ở trên: chưa xác minh. Mã cũ là `place_on_face`, `delete_vertex`, `ribbon_accent`, `ribbon_icon`; Cloth Gravity, Add Vertex chưa từng biết mã.

Bản 1.9.3 tới 1.9.5:

1. **Upload → Share Temporary Link** (1.9.5). Lệnh đưa model lên mạng: MCP KHÔNG tự bấm, chỉ khi anh bảo, dù máy còn hiện tên cũ hay đã hiện tên mới.
2. **Intersection Point → Cross Point** (1.9.5).
3. **Screenshot → Copy Viewport to Clipboard**, nằm trong nút xổ **Copy** (1.9.5).
4. **Purge** và **Delete Guide, Dimension, Text** chuyển vào menu chuột phải (1.9.5). Trang không nói Purge là nút nào trong các lệnh Purge (Quick Purge, Purge Coplanar Edges...): chưa xác minh. Tìm trên ribbon không thấy thì xem menu chuột phải.
5. Lệnh mới **Cloth Gravity** (nay là Cloth, xem trên), **Copy Selection to Clipboard**, **Heal Faces**, **Heal Holes**, **Heal Corners** (1.9.5).
6. Mã Ruby của các lệnh trên: chưa xác minh. Mã cũ là `intersection_point`, `screenshot`, `delete_guide`, `delete_dimension`, `delete_text`; Upload chưa từng biết mã.

Bản 1.8.8 tới 1.9.2:

1. **Align Texture → Along Longest Edges** (1.8.8). Trang không nói Align Texture Along Width, Along Height có đổi nhãn theo hay không: chưa xác minh.
2. **Round Edges → Round Corner** (1.9.1). Đừng lẫn với **Fillet Corner** (bo góc giữa hai cạnh, nét phẳng).
3. **Create Boundary Face** gộp vào lệnh mới **Fill Gap** (1.9.2).
4. Lệnh mới **Unwrap**, **Camera Mapping**, **Follow Mapping** (1.8.8).
5. Mã Ruby của các lệnh trên: chưa xác minh. Mã cũ là `align_texture`, `round_edges`, `create_boundary_face` (xem đầu `Megasu/Megasu_Bang_lenh.md`).
6. Máy còn bản cũ hơn thì nút vẫn mang tên cũ: xem số bản Megasu trên máy trước khi tìm nút.

Bản 1.8.3 tới 1.8.7:

1. **Reduce Model → Optimize Model** (1.8.6). Mã Ruby `reduce_model` còn chạy hay đổi: chưa xác minh.
2. Lệnh mới **Retopology** (1.8.6). Mã Ruby: chưa xác minh.

Bản 1.7.7 tới 1.8.2:

1. **Model Purge → Quick Purge** (1.7.7). Tên gốc hơn nữa là Purge Unused (đổi thành Model Purge ở 1.6.6). Mã Ruby `model_purge` còn chạy hay đổi: chưa xác minh.
2. **2 Point Guide → Guide Line** (1.8.0); cùng bản có thêm **Guide Rectangle**, **Guide Box**. Mã Ruby `guide_2_point` còn chạy hay đổi, mã của hai lệnh mới: chưa xác minh.

Bản 1.7.3 tới 1.7.5:

1. **Center Point** gộp Box Center, Arc Center, Face Center; **Convert** thay From Edges, To Edges (1.7.3).
2. **Quadrangulate** gộp Purge Triangle, Smooth Quads; **Match Axes** thay Copy Axes, Paste Axes; **Match Origin** thay Copy Origin, Paste Origin (1.7.4).
3. **Live Measure** gộp Quick Measure (1.7.5).
4. Mã lệnh Ruby của các lệnh mới ở các dòng trên: chưa xác minh (xem đầu `Megasu/Megasu_Bang_lenh.md`).

Bản 1.6.9 tới 1.7.2 không ghi đổi tên lệnh nào.

Từ đây trở xuống là đổi tên tới bản 1.6.6:
 Riêng tên cụm lắp ráp: nhật ký 1.6.9, 1.7.2 gọi **Create Assembly**, **Edit Assembly**, còn sổ tay ghi **Build Assembly**, **Assembly Edit** (từ bản 1.3.5 tới 1.5.2). Trang không có dòng đổi tên nên chưa xác minh là đổi tên hay hai cách gọi; tìm bằng ô Search cả hai tên.

1. **Purge Unused → Model Purge**; **Polygram → Spinner** (1.6.6).
2. **Curtain Wall → Glazing**; **Floor** bỏ các tùy chọn Start, Grout, Tones (1.6.5). Lệnh **Curtain Wall from Faces** (1.4.3): trang không nói rõ, nhưng bảng lệnh trên máy anh (21/12/2026) có mã `glazing_from_faces`, công dụng khớp, nên tên mới là **Glazing from Faces** [SL].
3. Các lệnh 3D đổi tên theo nhóm **Surfaces**; **Sweep 2 Rails → Sweep Rails** (1.6.3). Trang không liệt kê tên mới từng lệnh; nhật ký 1.8.4, 1.8.5 có nhắc Surfaces Offset, Circle, Ellipse, Rectangle, Pie, Arc, khớp với mã `surfaces_offset`, `surfaces_circle`... trong `Megasu/Megasu_Bang_lenh.md`. Suy ra 3D Offset → Surfaces Offset, 3D Circle → Surfaces Circle, 3D Rectangle → Surfaces Rectangle, 3D Arc → Surfaces Arc [SL].
4. **Fillet Line → Polyline**; **Hanging Shell → Tufted Inflate** (1.6.2).
5. **Flip Faces → Reverse Faces** (1.5.8). Lưu ý: SketchUp gốc cũng có lệnh Reverse Faces trong menu chuột phải; muốn bản Megasu thì bấm trên ribbon.
6. **Clear → Unpaint** (1.5.7).
7. **Hose** nhập vào **Pipe** thành một chế độ (1.5.6).
8. **Box → Cube** (kèm 3 Point Cube, Diagonal Cube); **Edit Curve → Modify Curve** (1.5.5). Sổ tay phối hợp còn ghi **3D Edit → 3D Modify** cùng bản này.
9. **Beam Grid → Beam from Grid** (1.5.2).
10. **Roof** gộp Hip, Gable, Shed, Custom thành chế độ **Normal**; **Roof Framing → Roof Frame**; **Clad Faces → Build Finish** (1.5.1).
11. **Run → First-Person View** (1.4.6).
12. Chế độ Path của Edit Profile tách thành lệnh riêng **Edit Path** (1.4.2).
13. **Keep Only Text → Keep Only Text Labels** (1.4.0).
14. **Reset Texture → Reset UV** (1.3.9); cỡ ribbon Compact, Balanced, Spacious → Small, Medium, Large, thêm Tiny, Huge (1.3.9).
15. **Set Texture Origin** gộp vào **Adjust Texture**, giữ Alt (1.3.8); **Align Texture X, Y → Align Texture Along Width, Along Height** (1.3.8).
16. **Face Scatter → Scatter**; **Face Array** thành chế độ Grid của Scatter (1.3.5).
17. **Rotate Sun → Edit Sun**; **Shadows** thành dấu tích trước ô New Shadow (1.3.2).
18. **Straighten** vào nút xổ của Square, **Doodle** thế chỗ; **Ribbon Color → Ribbon Icon** (1.2.7).
19. **Single Point, Multi Point** gộp thành chế độ **Point** (1.2.6).
20. **Classic Bezier → Bezier**; **Cubic Bezier** thành chế độ Cubic; **Remove** vào nút xổ **Purge** (1.2.5).
21. **Regroup → Group from Nested** (1.2.1).
22. **Spiral Stair** thành một kiểu của **Stair**, đổi bằng Tab (1.1.5).

### A2. Chuỗi đổi tên nhiều lần (để khỏi lẫn)
1. Hanging Shell (trang chủ) → Tufted Inflate (1.6.2).
2. Sweep Two Rails (trang chủ) → Sweep 2 Rails → Sweep Rails (1.6.3).
3. Fillet Line → Polyline (1.6.2).
4. Purge Unused → Model Purge (1.6.6) → Quick Purge (1.7.7).
5. Flip Faces (1.2.5) → Reverse Faces (1.5.8).
6. Align Texture X, Y → Align Texture Along Width, Along Height (1.3.8); riêng Align Texture → Along Longest Edges (1.8.8).
7. Ribbon Color → Ribbon Icon (1.2.7) → Accent Color (2.0.0).

---

## B. Mốc theo dõi

1. Lỗi đọc trang liên tiếp: 0.
2. Ngày có bản mới gần nhất: 28/12/2026.
3. Routine "Tóm tắt cập nhật Megasu hằng ngày" ở kênh sketchup ghi tiếp bản mới vào file `megasu/lich-su-cap-nhat-megasu-tiep.md`; file ni là bản gộp chốt ngày 29/12/2026 (tới bản 2.0.6).

---

## C. Các bản (mới nhất trước)

### 2.0.6 (28/12/2026)
1. [Sửa] Nhập file MAX: vật dạng Boolean ra đúng hình, không còn dư khối dùng để cắt. Đây là lỗi lúc nhập file (Import 3D [SL]), không phải lệnh Boolean của Megasu.
- **Ý nghĩa:** file MAX nhập bằng bản trước 2.0.6 mà thấy khối thừa chồng lên vật thì cập nhật Megasu rồi nhập lại [SL].

### 2.0.5 (28/12/2026)
1. [Mới] **Joystick View:** rê chuột như đẩy cần lái để xoay, di chuyển camera.
2. [Sửa] Chữ trong ô Measurements rõ nét ở Dark Mode, Silver Mode.
3. [Sửa] SketchUp không còn văng ngay sau khi mở.

### 2.0.4 (28/12/2026)
1. [Mới] **Wave Push Pull:** biến mặt phẳng thành mặt lượn sóng đều hoặc gợn tự nhiên.
2. [Cải tiến] **Loft, Patch:** giữ Shift lúc dựng để giữ lưới ô ở chỗ phẳng.
3. [Đổi] **Rotate:** xoay theo trục của vật; giữ Ctrl để xoay theo góc nhìn.
4. [Đổi] **Push Pull:** đặt hướng đẩy bằng cách giữ Alt rồi bấm hai điểm, thay cho Vector.
5. [Đổi] **Push Pull:** đang kéo thì nhận phím mũi tên chọn trục; đẩy xong gõ số được.
6. [Đổi] **Push Pull:** bật New Object bằng Shift, không còn bằng Alt.
- **Ý nghĩa:** Alt trong Push Pull đổi nghĩa, từ bật New Object sang đặt hướng. Bảng lệnh ngày 21/12/2026 ghi giữ Ctrl khi Rotate là xoay bản chép; nay Ctrl là xoay theo góc nhìn, nên đừng dùng Ctrl để chép khi chưa thử [SL].

### 2.0.3 (28/12/2026)
1. [Mới] **Tangent Lines:** vẽ nét tiếp tuyến với đường tròn, vẽ đường tròn tiếp xúc cạnh.
2. [Mới] **Face Cross Line:** đặt đường dựng ở chỗ các mặt cắt nhau, kể cả khi phải kéo dài mặt mới gặp.
3. [Mới] **Helix Ramp:** ram dốc xoắn nhiều vòng, theo số vòng hoặc độ dốc.
4. [Mới] **Smooth Wheel Zoom, Smooth Pan, Smooth Orbit** (trong Settings): khung nhìn thu phóng mượt, trượt hoặc xoay tiếp rồi mới dừng sau khi nhả chuột.
5. [Cải tiến] **Top Light:** một tấm kính liền, không chia theo Bars Up.
6. [Cải tiến] **Finish:** thêm 60 mẫu ở cả 14 nhóm.
7. [Đổi] **Add Vertex** đổi tên thành **Insert Vertices**.
8. [Sửa] Mặt phẳng nằm cạnh phần cong giữ nguyên một mặt, không sinh nét chéo. Trang không nói lệnh nào.
- **Ý nghĩa:** bật Smooth Pan, Smooth Orbit thì khung nhìn còn chạy sau khi nhả chuột: chờ dừng hẳn rồi mới chụp màn hình, bấm điểm [SL].

### 2.0.2 (27/12/2026)
1. [Đổi] **Section Box:** đang có hộp mà bấm lại thì sửa hộp đó, không tạo thêm hộp.

### 2.0.1 (27/12/2026)
1. [Mới] **Add Vertex:** bấm lên mặt để thêm một đỉnh, nối tới các đỉnh quanh mặt (nay là Insert Vertices).
2. [Mới] **Trim Edges:** bấm để xén một đoạn cạnh; kéo một nét để xén cả loạt.
3. [Mới] **Trim Boundary:** xén các cạnh đã chọn thành đường bao kín, giữ lỗ, xóa nét thừa.
4. [Cải tiến] **Insert Loop:** giữ Ctrl để nối riêng các cạnh đã chọn; thêm tùy chọn Pinch.
5. [Cải tiến] **Cloth:** vải chỉ nằm lên vật đang chọn, không còn mặt đất ẩn.
6. [Đổi] **Delete Vertex** gộp vào **Edit Vertices**: chọn đỉnh rồi nhấn Delete.
7. [Đổi] **Cloth Gravity** đổi tên thành **Cloth**, đứng riêng ở đầu nhóm Deform của tab Tools.
8. [Sửa] Xóa **Section Box** nằm trong nhiều hộp khác không còn treo SketchUp.
9. [Sửa] Cửa sổ Settings không bị cắt mép khi màn hình phóng to nội dung.
10. [Sửa] Nhóm tùy biến: nút cũ giữ nguyên chỗ khi thả thêm toolbar vào ô trống.

### 2.0.0 (27/12/2026)
1. [Mới] **Uninstall Plugin:** gỡ Megasu khỏi SketchUp, chọn giữ hoặc xóa thư viện, cài đặt. Vị trí nút: trang không nói.
2. [Mới] **Silver Mode:** giao diện xám vừa, chữ và nét vẫn đen.
3. [Mới] **Gizmo Size:** cỡ gizmo của mọi công cụ, từ 0.5x tới 3x.
4. [Cải tiến] **Cloth Gravity:** bấm Play mới chạy; chỉ tính với vật đang chọn; chọn mặt bất kỳ làm vải ngay trong cửa sổ; Blow phồng mượt từ góc ra giữa; ghim đặt sẵn chỉ ở đỉnh của mặt gốc; Pin Edge giữ nguyên một cạnh vải.
5. [Cải tiến] **Place on Surface:** đặt được vật lên mặt cong.
6. [Cải tiến] **Accent Color:** ba màu, gồm nút đang bật, nét icon, nền icon.
7. [Cải tiến] **Preview Color:** giữ màu khi đổi Light Mode, Dark Mode; ô mẫu hiện độ dày nét, độ đục mặt, cỡ núm.
8. [Cải tiến] Dark Mode, Silver Mode đổi màu cả cửa sổ Settings; đổi chế độ màu và khởi động nhanh hơn.
9. [Đổi] **Place on Face** đổi tên thành **Place on Surface**.
10. [Đổi] **Settings** thành một cửa sổ, mở bằng nút bánh răng cạnh Search. Chuột phải nút đó ra menu Window, Extensions, Help.
11. [Đổi] **Quick Access** còn ba icon: Preferences, Ruby Console, Extension Manager.
12. [Đổi] **Ribbon Accent, Ribbon Icon** gộp thành **Accent Color**.
13. [Sửa] **Section Box, Section Pair:** camera nằm ngoài hộp vẫn hiện đủ trong ô Cameras.
14. [Sửa] **Cloth Gravity:** vải rơi tới nền, không dừng lưng chừng.
15. [Sửa] **Offset:** dựng đủ hình khi các mặt đang chọn đè lệch lên nhau.
16. [Sửa] **Doodle, Revert Doodle** giữ đúng màu mặt bao quanh; bảng **Add Command** hiện đúng màu chữ.
- **Ý nghĩa:** Uninstall Plugin gỡ chính Megasu, không phải gỡ plugin khác. Claude đề xuất AI KHÔNG tự bấm (`01_Quy_tac_chung.md` mục 5.6) [SL]. Tìm cài đặt Megasu thì bấm bánh răng cạnh Search; tab Settings cũ còn hay không: chưa xác minh.

### 1.9.9 (26/12/2026)
1. [Cải tiến] Nhanh hơn khoảng 20% tới 90%: **Bend to Surface, Twist; Push Pull, Round Push Pull; Follow, Vector Push Pull; Extrude to Face, Random Push Pull; Flip Back Faces, Flip Faces Out; Subdivide Mesh, Slice Evenly** (lúc bật lệnh); **Unwrap; Stair from Faces; Build Finish**.
2. [Sửa] **Stair:** xem trước đúng khi bật Separate Steps trên thang có Winders (bậc rẻ quạt).

### 1.9.8 (26/12/2026)
1. [Cải tiến] **Finish:** phủ được mặt cong hai chiều, mặt tự do; rải ngói, úp nóc theo mái cong kiểu Asian.
2. [Cải tiến] **Inflate, Multi Inflate:** phồng, lõm đều theo chuột ở mọi góc nhìn.
3. [Cải tiến] Nhanh hơn khoảng 77% tới 95%: **Sweep Rails, Rail Revolve, Smooth Curves, Rebuild Curves, Roof** (chế độ Asian), **Roof Frame**.

### 1.9.7 (26/12/2026)
1. [Cải tiến] **Finish:** thêm 10 mẫu Framed Panels có khung và tấm lót; Frame Width bằng 0 thì không ra khung; Thickness bằng 0 thì chỉ ra một lớp mặt phẳng.
2. [Cải tiến] **Create Finish:** tạo mẫu trong cửa sổ từ hình vẽ hoặc ảnh; tự tìm hoa văn lặp trong tấm đang chọn; trải component lên mặt, thẳng hàng hoặc so le.
3. [Cải tiến] Nhanh hơn khoảng 40% tới 80%: **Offset** (ra ngoài), **Fillet Corner, Chamfer Corner, Rebuild Curves, Bake Transform**.

### 1.9.6 (26/12/2026)
1. [Mới] **Save Selection:** lưu riêng vật đang chọn ra một file SketchUp mới.
2. [Đổi] **Symmetry:** khi giữ Alt, đặt mặt phẳng bằng 3 điểm rồi chọn phía; trước là 2 điểm.
3. [Cải tiến] **Symmetry:** mũi tên giữ yên một chiều khi rê dọc cạnh.
4. [Cải tiến] **Finish:** thêm 30 mẫu Pattern, 12 mẫu Roof, Sheets, 6 mẫu Glazing. **Build Finish** đổi cỡ ngói nhanh hơn khoảng 80%.
5. [Sửa] Tạo, cập nhật scene giữ đúng kiểu hiển thị đang thấy, có hỏi lưu style trước.
6. [Sửa] **Import 3D:** file RVT không còn kéo theo group ẩn, con tiện thừa, CAD riêng của từng view.
- **Ý nghĩa:** tạo hay cập nhật scene có thể hiện hộp hỏi lưu style, MCP phải chụp màn hình và trả lời trước khi làm tiếp [SL].

### 1.9.5 (25/12/2026)
1. [Mới] **Cloth Gravity:** mô phỏng vải rơi, phồng, bay hoặc thành dáng gối, trong cửa sổ riêng.
2. [Mới] **Copy Selection to Clipboard:** chép riêng vật đang chọn vào bảng tạm thành tệp SketchUp.
3. [Mới] **Heal Faces:** gỡ góc bo, góc vát, lỗ, hốc, gờ rồi lấp kín chỗ đó.
4. [Mới] **Heal Holes, Heal Corners:** lấp mọi lỗ; đưa mọi góc bo, góc vát về góc sắc.
5. [Đổi] **Upload** đổi tên thành **Share Temporary Link**.
6. [Đổi] **Intersection Point** đổi tên thành **Cross Point**.
7. [Đổi] **Screenshot** đổi tên thành **Copy Viewport to Clipboard**, nằm trong nút xổ Copy.
8. [Đổi] **Purge** và **Delete Guide, Dimension, Text** chuyển vào menu chuột phải.
9. [Cải tiến] **Round Corner:** bo, vát hoặc soi riêng góc vừa bấm.
10. [Cải tiến] **Quick Split:** giữ Alt để đường chia là cạnh mềm.
11. [Cải tiến] **Retopology, Subdivide, Relax, Smooth:** không đụng tới bản đang khóa.
12. [Sửa] **Retopology:** dựng được khi chọn nhiều bản của cùng một component.
- **Ý nghĩa:** Share Temporary Link là Upload mang tên mới, vẫn đưa model ra ngoài máy: MCP KHÔNG tự bấm, chỉ khi anh bảo. Heal Holes lấp MỌI lỗ, nên đừng chạy trên ván có lỗ khoan hay tường có ô cửa [SL].

### 1.9.4 (25/12/2026)
1. [Cải tiến] **Door, Window, Opening:** nhanh hơn khoảng 40% khi rê chuột.
2. [Sửa] Hai khối có mặt gần trùng nhau không còn sinh mặt thừa. Trang không nói lệnh nào; có lẽ là Boolean [SL].
3. [Sửa] Chữ trong **Check for Updates** hiện rõ ở Dark Mode.

### 1.9.3 (25/12/2026)
1. [Cải tiến] **Import 3D:** model có cả bản V-Ray lẫn bản Corona thì chỉ lấy bản V-Ray.
2. [Cải tiến] **Stretch:** kéo xong vẫn giữ vùng chọn, cạnh đang chọn hiện màu xanh.
3. [Cải tiến] **Optimize Model:** ẩn được vật; giữ Shift để chọn thêm vật.
4. [Cải tiến] **Stair, Stair from Faces:** phím Down tách bậc khỏi bản thang.
5. [Cải tiến] **Search Commands:** gọi bằng phím tắt thì cửa sổ mở ngay tại con trỏ.
6. [Sửa] **Import 3D:** giữ đủ mặt ở vật đã phóng to nhiều lần.
- **Ý nghĩa:** Stretch xong vùng chọn còn nguyên: bỏ chọn trước khi chạy lệnh kế, kẻo lệnh áp nhầm lên vùng cũ [SL]. Ô Search mở tại con trỏ nên vị trí thay đổi theo chuột: chụp màn hình rồi mới bấm [SL].

### 1.9.2 (25/12/2026)
1. [Mới] **Fill Gap:** dựng mặt lấp khoảng trống giữa các khối rời nhau.
2. [Đổi] **Create Boundary Face** gộp vào **Fill Gap**.
3. [Cải tiến] **Trim, Intersect:** nhận nhiều mặt một lần, Enter để cắt. **Intersect** giữ được phần nằm trong mặt, trong đường bao kín hoặc trong khoảng trống.
4. [Cải tiến] **Boolean:** nhanh hơn khoảng 65% khi chỉ cắt một phần nhỏ của khối nhiều mặt.
5. [Cải tiến] **Move:** bắt vào góc khung bao của group, component đang chọn.
6. [Cải tiến] **Glazing:** xoay lưới ô theo góc bất kỳ.
7. [Cải tiến] Nhóm lệnh **Group from...** chạy xong thì chọn sẵn các group vừa tạo.
8. [Cải tiến] Bốn bảng thư viện giữ số vừa gõ khi bấm ra chỗ khác.
9. [Cải tiến] Viền xem trước ẩn phần bị vật khác che.
10. [Sửa] Dựng ống theo đường lò xo hoặc đường tự cắt không còn làm văng SketchUp.
11. [Sửa] **Boolean** ra được khối khi hai khối cong nhiều mặt cắt nhau.
- **Ý nghĩa:** máy còn bản trước 1.9.2 thì đừng chạy Pipe theo đường lò xo hay đường tự cắt [SL]. Group from... xong là đọc `model.selection` được ngay các group mới [SL].

### 1.9.1 (25/12/2026)
1. [Đổi] **Round Edges** đổi tên thành **Round Corner**.
2. [Cải tiến] **Trim:** giữ Shift để cắt theo mặt, đường bao kín hoặc khoảng trống.
3. [Cải tiến] Nhanh hơn khoảng 40% tới 80%: **Sweep Rails, Rail Revolve** (lưới nhiều mặt); **Pipe, Pipe Along Path** (đường nhiều đoạn); **Replace, Face Camera, Automatic Dimension** (nhiều vật); **Reverse Faces** (nhiều mặt có texture); **Object, Cylinder, Sphere, Path Mapping**; **Roof Frame, Stair from Faces** (khi kéo thanh trượt); **Replace All Finishes**.

### 1.9.0 (25/12/2026)
1. [Cải tiến] Nhanh hơn khoảng 25% tới 90%: **Copy, Cut with Base Point; Hide Overlap; Parallel Faces, Opposite Faces; Same Size; Gravity, Geometry Gravity; Attractor Transform; Scatter** (trên địa hình nhiều mặt); **Stamp Array; Revolve, Profile Along Path, Edit Path**.
2. [Sửa] **Cube, Cylinder, Cone:** gõ chiều cao trên mặt nghiêng thì khối dựng đúng phía.
- **Ý nghĩa:** máy còn bản trước 1.9.0 mà dựng khối trên mặt dốc thì kiểm lại phía khối vừa ra [SL].

### 1.8.9 (25/12/2026)
1. [Cải tiến] Mọi lệnh có thêm dòng **Hint** trong khung chú thích (rê chuột lên nút): cách gõ số, phím, cách bấm.
2. [Cải tiến] **Mirror, Symmetry:** luôn hiện mặt phẳng đối xứng tại mặt hoặc cạnh dưới con trỏ.
3. [Cải tiến] **Twist, Bend, Spline Lattice** nhanh hơn khoảng 60% với vật nhiều mặt.
4. [Sửa] **Bend to Surface:** vật nằm đúng phía, đúng chiều như hình chữ nhật tham chiếu.
5. [Sửa] Camera, scene giữ đúng khung khi khung nhìn 2 Point đã Pan, kể cả lúc bật tắt Frame hay đổi tỉ lệ.
6. [Sửa] Nút plugin trong nhóm tùy biến chạy đúng sau Import Settings, không còn trống khi mở lại SketchUp.
7. [Sửa] Khay giữ đúng bề rộng khi mở Materials, Styles ở Dark Mode.
- **Ý nghĩa:** chưa biết cách bấm một lệnh thì rê chuột lên nút, chụp màn hình đọc dòng Hint, khỏi đoán.

### 1.8.8 (25/12/2026)
1. [Mới] **Unwrap:** trải phẳng mặt cong, vật nhiều mặt để áp texture liền vân.
2. [Mới] **Camera Mapping:** chiếu texture lên mặt đang chọn theo góc nhìn camera, áp ngay.
3. [Mới] **Follow Mapping:** lấy texture của một mặt trải tiếp ra cả lưới tứ giác.
4. [Đổi] **Align Texture** đổi tên thành **Along Longest Edges**.
5. [Đổi] **Planar Mapping:** chiếu theo mặt vừa bấm, hoặc theo trục chọn bằng phím mũi tên.
6. [Cải tiến] **Pipe Along Path:** ống trơn, không gãy khúc ở đoạn cong.
7. [Cải tiến] Khung chú thích của hơn 500 lệnh có hình hoặc clip minh họa.
8. [Sửa] Hình vẽ bằng nhóm lệnh **Surfaces** trên mặt cong ra đúng cỡ lúc xem trước.
9. [Sửa] **Make Faces** tạo đủ mặt của khung dây, kể cả mặt ngăn giữa các ô.
10. [Sửa] **Make Group** luôn chạy khi bấm trong menu chuột phải hoặc Ctrl+G.
- **Ý nghĩa:** chiếu texture theo camera nay có lệnh riêng; Planar Mapping theo mô tả mới chỉ còn theo mặt và theo trục [SL].

### 1.8.7 (23/12/2026)
1. [Sửa] **Round Edges:** bo được từng cạnh ô cửa, miệng hốc và chân khối đứng trên sàn.
2. [Sửa] Icon trong bảng Tags, Outliner hiện rõ ở Dark Mode.
3. [Sửa] Nhóm tùy biến giữ đủ nút khi SketchUp đóng đột ngột hoặc khi mở nhiều cửa sổ.
4. [Sửa] Cài đặt không mất khi máy tắt ngang lúc đang lưu.

### 1.8.6 (23/12/2026)
1. [Mới] **Retopology:** dựng lại mặt cong lộn xộn thành lưới tứ giác đều.
2. [Cải tiến] Nhanh hơn: **Surfaces Offset** (khi kéo ra ngoài mép lưới), các lệnh **Round Push Pull**, **Push Pull** và **Thicken** trên mặt cong.
3. [Cải tiến] **Subdivide Mesh:** hiện nét lưới gốc qua Base Edges trong Entity Info.
4. [Cải tiến] **Door, Window, Opening** (4 lệnh): bắt vào điểm dưới chuột, kể cả nét CAD trên sàn.
5. [Cải tiến] **Window:** chỉnh Sill (cao bậu) của từng cửa trong Entity Info.
6. [Đổi] **Symmetry:** mỗi lần chọn một mặt phẳng, giống Mirror.
7. [Đổi] **Reduce Model** đổi tên thành **Optimize Model**.
8. [Sửa] **Round Push Pull** không còn báo lỗi khi các cạnh liền nhau có góc khác nhau.
9. [Sửa] **Round Edges** bo được góc ô cửa sổ và góc có nét chia mặt chạy tới đỉnh.
- **Ý nghĩa:** giảm mặt gọi Optimize Model. Đặt cửa bắt thẳng vào nét CAD trên sàn, chỉnh bậu cửa sổ bằng Sill, khỏi dời tay.

### 1.8.5 (23/12/2026)
1. [Cải tiến] **Relax Mesh, Smooth Mesh:** nhận lưới tới 100.000 đỉnh, chạy nhanh hơn với lưới tam giác lớn.
2. [Cải tiến] Nhanh hơn: **Surfaces Circle, Ellipse, Rectangle, Pie, Arc, Offset** khi rê; **Purge Coplanar, Purge Edges** khi gộp nhiều mặt; **Slice Evenly** với vật nhiều mặt.
3. [Sửa] Đường đã Weld giữ liền một nét sau khi dời đỉnh hoặc dùng Joint Push Pull.
4. [Sửa] **Sculpt Mesh, Square to Axes, Relax Mesh, Smooth Mesh** không còn làm méo hình có đường cong đã Weld.
5. [Sửa] **Slice, Slice Evenly** không còn treo SketchUp khi cắt qua mặt đang ẩn.
- **Ý nghĩa:** máy còn bản trước 1.8.5 thì hiện hết mặt ẩn rồi mới Slice [SL].

### 1.8.4 (23/12/2026)
1. [Cải tiến] Chỉ tăng tốc khi chọn nhiều mặt, nhiều cạnh hoặc vật nhiều mặt: **Offset, Project, Surfaces Offset, Slice, Fillet Corner, Chamfer Corner, Simplify Curves, Rebuild Curves, Random Push Pull, Vector Push Pull, Quadrangulate, Roughen Faces, Extrude to Face, Split by Material, Make Faces, Round Edges, Unroll Faces**.

### 1.8.3 (23/12/2026)
1. [Cải tiến] **Symmetry:** nhiều vật dùng chung một mặt phẳng; chỉ hiện mặt phẳng kèm mũi tên, Tab đảo chiều; dựng nhanh hơn, Esc hủy được.
2. [Cải tiến] **Slice**, nét kéo, mặt xem trước đổi sang màu trục khi bắt vào trục.
3. [Cải tiến] Công cụ không còn hiện thông báo khi thao tác không ra kết quả.
4. [Cải tiến] **Round Coordinates, Connect Edges** nhanh hơn với khối nhiều mặt.
5. [Sửa] **Profile, Assembly, Stroke Text** đã Stretch không còn bị dựng về hình cũ; **Subdivide Mesh** bật lại được sau khi Stretch lúc đang tắt.
6. [Sửa] Vật đặt mới luôn đúng thông số, kể cả khi vật cũ đã Stretch.
- **Ý nghĩa:** lệnh không ra gì thì máy cũng im: MCP phải đếm vật trước và sau, đừng coi im lặng là xong.

### 1.8.2 (23/12/2026)
1. [Cải tiến] 7 công cụ bắt cạnh bắt được cạnh từ xa hơn khi rê chuột.
2. [Cải tiến] **Casings:** profile nẹp cửa đặt cạnh dày ra phía ngoài ô cửa.
3. [Cải tiến] **Purge Coplanar Edges:** giữ các mặt kề nhau còn liền trên lưới cong dày.
4. [Cải tiến] **Round Edges:** khi Radius quá nhỏ thì báo một giá trị Segments chạy được.
5. [Sửa] SketchUp 2023 không còn văng khi File > New hay Open lúc đang bật **Split View**.
6. [Sửa] **Glazing**, sàn, mái, khối đặc, cửa giữ đúng cỡ Stretch trong Entity Info.

### 1.8.1 (23/12/2026)
1. [Cải tiến] **Hide Overlap:** cùng kết quả dù chọn vật theo thứ tự nào.
2. [Cải tiến] **Quick Split:** nhanh hơn khi chọn nhiều mặt nối nhau.
3. [Sửa] 6 lệnh **Offset**, 5 lệnh **Surfaces**, 5 lệnh **Guides** giữ đúng chiều dài đường dựng sau khi đóng group đã co giãn.
4. [Sửa] 5 lệnh **Surfaces** không còn để hở hay thủng khi vẽ sát góc.
5. [Sửa] **Doodle Edges** giữ đủ mặt khi các mặt chọn chung cạnh; **Extend to Face** cho mỗi thanh chiều dài riêng khi các thanh dùng chung component; **Explode Dynamic Components** dọn cả group không có component động.
6. [Sửa] Redo chạy được khi cửa sổ **Create Assembly** đang mở; phím Tab đổi chế độ công cụ liên tục được trên SketchUp 2026.
- **Ý nghĩa:** vẽ đường dựng hay Offset trong group đã co giãn thì nên dùng 1.8.1 trở lên.

### 1.8.0 (22/12/2026)
1. [Mới] **Guide Rectangle:** vẽ hình chữ nhật bằng đường dựng.
2. [Mới] **Guide Box:** vẽ hình hộp bằng đường dựng.
3. [Cải tiến] **Loft:** giữ nét nối giữa từng cặp đỉnh, kể cả ở vùng phẳng.
4. [Cải tiến] **Subdivide Mesh:** dựng nhanh gấp đôi trên model nhiều mặt; dựng lâu thì hiện tiến độ, Esc để hủy.
5. [Đổi] **2 Point Guide** đổi tên thành **Guide Line**.
6. [Sửa] **Planar Mapping** cập nhật lưới xem trước khi bấm phím mũi tên mà không cần rê chuột.
- **Ý nghĩa:** kẻ lưới trục bằng Guide Line (tên cũ 2 Point Guide); khung chữ nhật, khung hộp bằng đường dựng có lệnh riêng.

### 1.7.9 (22/12/2026)
1. [Cải tiến] **Edit Vertices:** giữ Shift rồi kéo gizmo để đùn ra nét, mặt mới; co về 0 để đưa các đỉnh đang chọn về cùng một mặt phẳng.
2. [Cải tiến] **Subdivide Mesh:** chia được các mặt đang chọn, không chỉ group.
3. [Cải tiến] **Paint Deep:** tô nhanh group nhiều mặt bằng vật liệu thư viện.
4. [Sửa] **Vector Push Pull** bỏ mặt gốc ở cạnh hở, trừ khi giữ Ctrl.
5. [Sửa] **Subdivide Mesh** không còn để lỗ trên vật có mặt rất nhỏ.

### 1.7.8 (22/12/2026)
1. [Cải tiến] **Tufted Inflate:** thêm thanh trượt Density và Edge Bulge như Inflate.
2. [Cải tiến] **Connect Edges:** thêm Pinch, kéo các cạnh mới lại gần hay ra xa nhau.
3. [Cải tiến] **Extrude to Face:** đùn tới cả mặt cong.
4. [Cải tiến] **Subdivide Mesh:** giữ viền tại chỗ, tô đỏ viền bằng Sharp Border.
5. [Cải tiến] **Rotate Texture:** xoay được hatch theo tag trên mặt chưa gán vật liệu.
6. [Cải tiến] **Create Assembly:** Import giữ góc xoay, lật và tỉ lệ của mẫu; sửa chiều dài tấm khi Import mẫu đặt chéo.
7. [Cải tiến] **Automatic Dimension:** thêm chế độ Clearance, ghi kích thước khe hở giữa các vật.
8. [Cải tiến] **Measure Clearance:** giữ Ctrl để ghim nhiều ô cửa một lần.
9. [Cải tiến] 5 lệnh Size đổi cỡ chữ cả trên thanh công cụ và trong khung nhìn.

### 1.7.7 (22/12/2026)
1. [Mới] **Upload:** đưa model lên một chỗ lưu miễn phí trên mạng, chép sẵn liên kết, có mật khẩu.
2. [Cải tiến] **Inflate:** thêm Edge Bulge làm mép tròn hơn hay lõm hơn; khi phồng tròn thì lưới dày dần về phía mép.
3. [Đổi] **Model Purge** đổi tên thành **Quick Purge**.
- **Ý nghĩa:** dọn model gọi Quick Purge. Upload đưa model ra ngoài máy: MCP KHÔNG tự bấm, chỉ khi anh bảo.

### 1.7.6 (21/12/2026)
1. [Cải tiến] **Lattice Deform:** khoanh chọn nhiều điểm lưới rồi dời, xoay, co giãn bằng gizmo.
2. [Sửa] **Make Group** chạy đúng mỗi lần tạo group, dời hay chép group.

### 1.7.5 (21/12/2026)
1. [Cải tiến] **Stair from Faces:** mặt dưới bản Slab mượt hơn ở chỗ bậc rẻ quạt nối nhau.
2. [Đổi] **Live Measure** gộp luôn **Quick Measure**; đo thêm hình, mảng, khe hở, ô cửa.
3. [Sửa] Song lan can ở góc của Assembly lan can nằm đúng góc tay vịn; toolbar plugin trong nhóm tùy biến ẩn đúng, nút chạy được sau khi mở lại SketchUp.
- **Ý nghĩa:** đo vật dưới con trỏ dùng Live Measure; nút Quick Measure không còn.

### 1.7.4 (21/12/2026)
1. [Mới] **Quadrangulate:** nối từng cặp tam giác thành lưới tứ giác, bỏ đường chéo phẳng.
2. [Mới] **Draw Grid:** vẽ mặt mới đã chia sẵn lưới, theo cỡ ô hoặc số ô.
3. [Cải tiến] **Move:** bấm 2 điểm như Move gốc SketchUp, có bắt điểm và khóa trục.
4. [Cải tiến] **Profile:** khi có Offset thì hiện điểm đường dẫn tách khỏi điểm neo.
5. [Cải tiến] Nhóm tùy biến sắp lại trong tab bằng Move to Left, Move to Right.
6. [Đổi] **Purge Triangle**, **Smooth Quads** gộp vào **Quadrangulate**.
7. [Đổi] **Copy Axes**, **Paste Axes** thay bằng **Match Axes**; **Copy Origin**, **Paste Origin** thay bằng **Match Origin**. Hai lệnh mới lấy theo vật được bấm.
- **Ý nghĩa:** chép trục, gốc từ vật này sang vật khác giờ là một lệnh, bấm vật mẫu.

### 1.7.3 (21/12/2026)
1. [Cải tiến] **Face Normal Guide:** giữ Shift để đặt một đường dựng trung bình cho mặt cong.
2. [Đổi] **Center Point** gộp **Box Center**, **Arc Center**, **Face Center**.
3. [Đổi] **Convert** thay **From Edges**, **To Edges**: một lệnh hai chế độ, có xem trước.
- **Ý nghĩa:** đặt điểm tâm dùng một lệnh Center Point; đổi cạnh và đường dựng dùng Convert.

### 1.7.2 (20/12/2026)
1. [Cải tiến] **First-Person View:** đi bằng W, A, S, D, ngoài phím mũi tên.
2. [Cải tiến] **Create Assembly, Edit Assembly:** xem trước nhanh hơn khi dùng component nặng.
3. [Sửa] Toolbar plugin kéo vào nhóm tùy biến vẫn ẩn và chạy đúng sau khi mở lại SketchUp.

### 1.7.1 (19/12/2026)
1. [Cải tiến] **Smooth:** bấm vào một cạnh hoặc mặt để làm mềm hay làm cứng ngay chỗ đó.
2. [Sửa] **Make Faces** dựng được mặt từ cạnh đang chọn ở đỉnh hoặc chân tường.
- **Ý nghĩa:** làm mềm cạnh mặt cong bằng Smooth của Megasu, khỏi mở Soften Edges của SketchUp.

### 1.7.0 (18/12/2026)
1. [Cải tiến] **Smooth:** giữ kết quả khi bấm Space hoặc đổi sang công cụ khác.
2. [Cải tiến] **Door from Face, Window from Face:** bấm vào ô đã khoét sẵn thì dựng cửa vừa khít ô đó.
3. [Mới] Chuột phải lên nút ribbon có **Assign Shortcut**: tìm đúng lệnh của nút trong danh sách Shortcuts để gán phím.
4. [Sửa] **Push Pull:** mặt kề giữ phẳng, không thêm nét thừa.
5. [Sửa] Toolbar plugin kéo vào nhóm tùy biến ẩn đúng và nút vẫn chạy.
6. [Sửa] SketchUp 2023 không còn văng khi vẽ tiếp sau khi Undo một lệnh tab Architecture.
- **Ý nghĩa:** cửa cho ô có sẵn (ô khoét bằng Wall Opening, ô từ mặt dựng) dùng Door/Window from Face; MCP gán phím cho lệnh hay dùng bằng Assign Shortcut.

### 1.6.9 (18/12/2026)
1. [Mới] **Offset Line:** vẽ đường lệch đều về một bên của đường đi qua các điểm bấm.
2. [Cải tiến] **Assembly:** đặt cụm ở hai đầu và các góc, tự bỏ cụm chồng lên nhau.
3. [Cải tiến] **Create Assembly:** mở cửa sổ 3 tab Profile, Component, Span; nút Import lấy vật đang chọn trong model; đọc được mẫu đặt dọc đường gãy và mẫu lật đối xứng; chỉnh được Corner Setback, Sag, Tag, Material, Pattern, Scale, Glue to Post, Follow Curve.
4. [Cải tiến] **Finish:** thêm nhóm Pattern gồm 15 mẫu vách CNC (vd Key Fret, Voronoi).
- **Ý nghĩa:** lan can, hàng rào, máng theo mẫu riêng của mình làm được bằng Create Assembly thay vì chép tay; vách CNC trang trí có sẵn trong Finish.

### 1.6.8 (17/12/2026)
1. [Cải tiến] **Inflate:** thêm kiểu Round.
2. [Cải tiến] **Sweep Rails:** tự lấy ray từ khung bốn đường.
3. [Cải tiến] **Stretch:** giữ lỗ cửa trên tường khi kéo giãn.

### 1.6.7 (17/12/2026)
1. [Cải tiến] **Patch, Loft:** nối đỉnh với đỉnh.
2. [Cải tiến] **Dark Mode:** tối luôn các khay.
3. [Sửa] Hết văng khi tắt **Split View**.

### 1.6.6 (17/12/2026)
1. [Cải tiến] **Round Edges:** chỉ bắt cạnh (giữ Shift để chọn mặt); giữ Ctrl để chọn nhiều cạnh bo một lần; bo được cạnh nối mặt cong.
2. [Mới] **Wall, Roof, Stair...** gán được loại IFC.
3. [Đổi] **Purge Unused → Model Purge**; **Polygram → Spinner**.
- **Ý nghĩa:** mô hình xuất IFC mang đúng loại cấu kiện; tìm nút dọn mô hình bằng tên Model Purge.

### 1.6.5 (16/12/2026)
1. [Đổi] **Curtain Wall → Glazing**.
2. [Đổi] **Floor** bỏ các tùy chọn Start, Grout, Tones.
3. [Cải tiến] **Wall:** lùi lại được đoạn vừa vẽ.

### 1.6.4 (16/12/2026)
1. [Cải tiến] **Offset:** nhấn đúp để lặp lại khoảng vừa dùng.
2. [Mới] **Finish:** thêm mẫu gạch sàn, tấm ốp.

### 1.6.3 (16/12/2026)
1. [Mới] **Rail Revolve.**
2. [Đổi] Các lệnh 3D đổi tên theo nhóm **Surfaces**; **Sweep 2 Rails → Sweep Rails**.

### 1.6.2 (16/12/2026)
1. [Mới] **Smooth Freehand, Woven Star, Polygram, Random Shade.**
2. [Đổi] **Fillet Line → Polyline**; **Hanging Shell → Tufted Inflate**.

### 1.6.1 (16/12/2026)
1. [Cải tiến] **Bend to Surface:** ôm mặt cong mượt hơn.
2. [Mới] **Paint Deep:** thêm chế độ Face.

### 1.6.0 (15/12/2026)
1. [Cải tiến] **Make Unique Deep:** tách hết group lồng nhau.

### 1.5.9 (15/12/2026)
1. [Cải tiến] **Slice Evenly:** giữ mặt cắt đã chọn.
2. [Cải tiến] **Import 3D:** đọc được tệp MAX nén.

### 1.5.8 (15/12/2026)
1. [Mới] **Unbake Paint, Random Paint.**
2. [Đổi] **Flip Faces → Reverse Faces**.

### 1.5.7 (15/12/2026)
1. [Mới] **Import from Clipboard, Create Material.**
2. [Đổi] **Clear → Unpaint**.

### 1.5.6 (15/12/2026)
1. [Đổi] **Hose** nhập vào **Pipe** (Pipe có các chế độ Round, Rectangle, Hose).
2. [Cải tiến] **Bezier, Pipe:** sửa điểm bằng chuột phải trước khi dựng (Solids cũng vậy).
3. [Mới] Nhóm **Solids:** Teapot, Polygon Prism, Cylinder, Sphere, Cone, Tetra Polyhedron, Torus Knot, Torus (ghi theo sổ tay phối hợp).
4. [Cải tiến] **Membrane, Inflate:** lưới Triangles hoặc Quads; Inflate nhận Rise 0 (ghi theo sổ tay phối hợp).

### 1.5.5 (15/12/2026)
1. [Mới] **Convert to Bezier** (biến chuỗi cạnh có sẵn thành Bezier), **Multi Inflate** (gợn sóng).
2. [Đổi] **Box → Cube** (kèm 3 Point Cube, Diagonal Cube); **Edit Curve → Modify Curve**.
3. [Cải tiến] **Loft:** xem trước bằng thanh trượt, Enter mới dựng (ghi theo sổ tay phối hợp).
4. [Sửa] **Purge Coplanar Edges:** hết đục lỗ mặt cong có cạnh mềm (ghi theo sổ tay phối hợp).

### 1.5.4 (14/12/2026)
1. [Cải tiến] **Door, Window, Opening:** bắt được trung điểm cạnh đáy tường.

### 1.5.3 (14/12/2026)
1. [Cải tiến] **Build Finish:** gom hết kết quả vào một group.
2. [Cải tiến] **Roof Tiles:** chia ngói từ giữa mái, thẳng hàng hai mặt.
3. [Cải tiến] **Import 3D:** giữ đúng chỗ group khi bật Center Origin (ghi theo sổ tay phối hợp).

### 1.5.2 (14/12/2026)
1. [Mới] **Build Finish from Points:** dựng lớp ốp bằng cách bấm các góc, không cần mặt.
2. [Mới] **Column from Grid:** mỗi giao điểm lưới một cột.
3. [Đổi] **Beam Grid → Beam from Grid** (nhận cả guide line; dựng khối kín khi dầm khép vòng).
4. [Cải tiến] **Roof:** chọn mặt nền, Enter xem trước, Enter chốt (ghi theo sổ tay phối hợp).

### 1.5.1 (14/12/2026)
1. [Đổi] **Roof:** gộp các kiểu mái thành chế độ **Normal**.
2. [Đổi] **Roof Framing → Roof Frame**; **Clad Faces → Build Finish**.

### 1.5.0 (14/12/2026)
1. [Cải tiến] **Roof Tiles:** dựng từng viên ngói riêng, thêm nắp nóc (Ridge Caps) và nắp diềm (Verge Caps).
2. [Mới] **Toolbar:** cài được tệp RBZ; kéo thả file lên thanh công cụ để nhập.

### 1.4.9 (13/12/2026)
1. [Cải tiến] **First-Person View:** phóng to được 2 mức bằng con lăn chuột; giữ chuột thì bắn tia đo khoảng cách tới tường, hiện vật liệu và chọn đối tượng tia chạm tới.
2. [Cải tiến] **Move to Tab:** chuyển được nhóm tự tạo sang tab khác.
3. [Sửa] **Stair from Faces (kiểu Slab):** hết làm đơ SketchUp khi bậc ở góc lòi ra ngoài mép bậc.

### 1.4.8 (13/12/2026)
1. [Mới] **Smooth Mesh:** làm mượt chỗ lưới gồ ghề, giữ nguyên đường viền.
2. [Cải tiến] **Import 3D:** từng phần model hiện lên khung nhìn ngay khi nhập xong phần đó.
3. [Cải tiến] **Import 3D:** có nút Cancel để dừng giữa chừng khi nhập hoặc xuất.
4. [Cải tiến] **3D Offset:** mặt cong được nới ra khi offset vượt mép.
5. [Cải tiến] **Scale:** núm và điểm neo bắt được điểm, cạnh, mặt khi kéo.
6. [Cải tiến] **Slice Evenly:** thêm chế độ Sheets, cắt khối đặc thành các tấm dày bằng nhau.
7. [Cải tiến] **Slice Evenly:** hướng cắt lấy theo mặt được bấm.
- **Ý nghĩa:** làm mượt địa hình, khối điêu khắc nhanh hơn; cắt tấm hợp cho mô hình lắp ghép, cắt CNC; nhập model nặng dễ kiểm soát hơn.

### 1.4.7 (13/12/2026)
1. [Cải tiến] **Import 3D:** nhận ảnh xem trước, tự tìm model hoặc file nén cùng tên.
2. [Cải tiến] **Import 3D:** thanh trượt Texture giới hạn cỡ ảnh vật liệu khi nhập.
3. [Cải tiến] **Import 3D:** file nặng được nhập theo từng phần, cỡ phần chỉnh bằng thanh Threshold.
4. [Cải tiến] **2 Toolbars** và **Hidden Tags:** nhớ trạng thái khi mở lại SketchUp hoặc mở file.
5. [Cải tiến] **Edit Vertices:** chỉ quét khung trong các vật đã chọn trước khi bật lệnh.
6. [Cải tiến] **Push Pull:** bắt được điểm trên mặt và trên cạnh khi kéo khoảng đẩy.
7. [Cải tiến] Toolbar kéo vào nhóm tùy biến vẫn ẩn sau khi mở lại SketchUp.
8. [Đổi] **Reduce Model:** mở cửa sổ riêng, dùng song song với Import 3D.
9. [Sửa] **Import 3D:** nhận đúng file kéo thả vào cửa sổ.
10. [Sửa] **Adjust Group Layout:** giữ vị trí nút, bấm Apply không làm nút nhảy hàng.
- **Ý nghĩa:** nhập model thư viện nặng (đồ nội thất, cây) nhẹ máy hơn; Reduce Model giảm mặt ngay sau khi nhập.

### 1.4.6 (12/12/2026)
1. [Mới] **Walk Along Path:** camera đi dọc đường đã chọn rồi trở về góc nhìn ban đầu.
2. [Cải tiến] **First-Person View:** trường nhìn rộng, bấm chuột để phóng to.
3. [Cải tiến] **First-Person View:** nhảy, ngồi; giữ Alt để đi xuyên tường.
4. [Đổi] **Run → First-Person View**, thêm chế độ Free để bay tự do.
- **Ý nghĩa:** dạo quanh công trình, kiểm tra không gian, quay video đi bộ theo lộ trình.

### 1.4.5 (12/12/2026)
1. [Mới] **Import 2D:** nhập DWG, DXF và ảnh, chọn nhiều file một lần.
2. [Cải tiến] **Create Cutout:** tách vật thể khỏi nền ảnh chụp.
3. [Cải tiến] **Create Cutout:** xóa nền ô caro (giả trong suốt) in sẵn trong ảnh.
4. [Cải tiến] **Create Cutout:** làm mượt viền, giữ góc nhọn và cạnh thẳng.
5. [Cải tiến] **Create Cutout:** ô Pieces; bỏ tích thì chỉ giữ hình lớn nhất.
6. [Sửa] Các lệnh **Paste** dán được model chép từ cửa sổ SketchUp khác.
7. [Sửa] Bảng Materials, Components, Styles hiện chữ đúng màu ở Dark Mode.
- **Ý nghĩa:** đưa bản vẽ CAD vào dựng nhanh; Create Cutout làm người, cây 2D từ ảnh để dàn cảnh render.

### 1.4.4 (12/12/2026)
1. [Mới] **Send Selected to LayOut:** chỉ gửi phần đang chọn sang LayOut.
2. [Cải tiến] **Create Cutout:** đặt kích thước riêng cho từng ảnh.
3. [Đổi] **Floor** và **Wall** dựng khối trắng, không tự tạo vật liệu.
4. [Sửa] SketchUp không văng khi thả ảnh vào **Split View**.
5. [Sửa] Tiết diện giữ đúng một phía khi đường dẫn nằm trong mặt đứng.
6. [Sửa] Hộp thoại SketchUp hiện đủ nút ở Dark Mode.
- **Ý nghĩa:** dàn trang LayOut theo từng cụm chi tiết; Floor, Wall không làm rối bảng vật liệu.

### 1.4.3 (12/12/2026)
1. [Mới] **Roof:** chế độ Asian dựng mái cong có đầu đao, một hoặc hai tầng.
2. [Mới] Thư viện **Wall:** thêm 9 mẫu ốp tường (Random Stack, Random Ashlar, Kit-Kat...).
3. [Mới] Thư viện **Floor:** thêm 20 mẫu lát sàn (Versailles, Breton Cross, Opus Romanum...).
4. [Mới] Thư viện **Roof:** thêm 5 mẫu ngói (Fish Scale Tiles, Canal Tiles...).
5. [Mới] **Curtain Wall from Faces:** dựng vách kính có khung từ các mặt đang chọn.
6. [Mới] **Replace All Assemblies:** thay mọi assembly cùng mẫu bằng mẫu đang chọn.
7. [Mới] **Replace All Finishes:** thay mọi lớp hoàn thiện cùng mẫu bằng mẫu đang chọn.
8. [Cải tiến] **Floor:** lát gạch kiểu bàn cờ hoặc trộn ba tông màu (tùy chọn Tones bỏ ở 1.6.5).
- **Ý nghĩa:** dựng mái đình chùa, sàn gạch hoa văn, vách kính mặt dựng nhanh; đổi mẫu hàng loạt.

### 1.4.2 (11/12/2026)
1. [Cải tiến] Sau khi bấm vào thanh (profile), tự chuyển sang công cụ Line.
2. [Đổi] **Edit Path** tách khỏi Edit Profile thành lệnh riêng, không đổi bằng Tab nữa.
3. [Sửa] Offset về 0 0 sau khi Pick tiết diện từ mặt.
4. [Sửa] Thanh giữ vật liệu, tag, tên sau khi sửa đường dẫn.
5. [Sửa] Vòng kín giữ đúng góc nối đầu cuối sau khi sửa đường dẫn.
- **Ý nghĩa:** sửa đường chạy của phào, chỉ, thanh mà không phải vẽ lại.

### 1.4.1 (11/12/2026)
1. [Mới] **Replace All Profiles:** thay mọi thanh cùng tiết diện trong model bằng một cú bấm.
2. [Mới] **Replace All Stamps:** thay mọi hình dập và Stamp Array cùng hình bằng một cú bấm.
3. [Cải tiến] **Edit Profile:** thêm chế độ Path để sửa đường dẫn (đổi bằng Tab; đến 1.4.2 tách thành Edit Path).
4. [Sửa] **Split View** không làm SketchUp 2026.2 văng khi tắt.
5. [Sửa] Texture trên mặt giữ vị trí, tỉ lệ, hướng khi thay nét viền.
- **Ý nghĩa:** đổi kiểu phào, kiểu ô dập toàn công trình trong một bước.

### 1.4.0 (10/12/2026)
1. [Cải tiến] **Frame Ratio:** nút Lock Ratio giữ tỉ lệ khung khi gõ số.
2. [Cải tiến] **Floating Viewport:** mở khung nhìn thứ hai trong cửa sổ nổi.
3. [Cải tiến] **Update Camera:** đặt camera đang chọn theo góc nhìn hiện tại.
4. [Cải tiến] **Convert to Scene** và **Create from Scene:** đổi qua lại giữa camera và scene.
5. [Cải tiến] **Update from Scene:** đặt camera theo góc nhìn của scene cùng tên.
6. [Đổi] **Keep Only Text → Keep Only Text Labels**.
- **Ý nghĩa:** quản lý góc máy render bằng camera thật, đồng bộ với scene.

### 1.3.9 (10/12/2026)
1. [Cải tiến] Khi nhìn qua camera, tên camera hiện ở góc trên trái khung nhìn.
2. [Cải tiến] Khung nhìn qua camera đi theo khi dời camera hoặc target.
3. [Cải tiến] Orbit, Pan, Zoom hoặc đổi scene thì thoát chế độ nhìn qua camera.
4. [Cải tiến] **Move:** giữ Alt khi kéo để tắt bắt điểm.
5. [Cải tiến] Thêm hai cỡ thanh công cụ Tiny và Huge.
6. [Cải tiến] **Path Mapping:** trải texture dọc đường dẫn trên mặt bất kỳ, kể cả địa hình.
7. [Đổi] Cỡ Compact, Balanced, Spacious đổi thành Small, Medium, Large.
8. [Đổi] **Reset Texture → Reset UV**.
- **Ý nghĩa:** dán vật liệu đường đi, lối dạo trên địa hình; ribbon chỉnh cỡ theo màn hình.

### 1.3.8 (10/12/2026)
1. [Mới] **Object Mapping:** chọn Box, Cylinder hoặc Sphere Mapping theo dáng từng vật.
2. [Cải tiến] **Box Mapping:** chiếu texture theo hướng riêng của từng vật.
3. [Cải tiến] Box, Cylinder, Sphere Mapping bỏ qua vật bị khóa.
4. [Cải tiến] **Cylinder Mapping:** chiếu theo trục từng vật, khép kín đường nối.
5. [Cải tiến] **Planar Mapping:** thêm Fit, kéo giãn một ô texture phủ kín vùng chọn.
6. [Cải tiến] Hàng Fit mới: Whole Grid (một ảnh phủ cả lưới) và Each Cell (mỗi ô một ảnh).
7. [Cải tiến] Đường nối trên lưới khép vòng, đi qua gốc cạnh bắt đầu đã chọn.
8. [Đổi] **Set Texture Origin** gộp vào **Adjust Texture**; giữ Alt để đặt gốc texture.
9. [Đổi] **Align Texture X → Align Texture Along Width**.
10. [Đổi] **Align Texture Y → Align Texture Along Height**.
- **Ý nghĩa:** dán gỗ, đá cho đồ nội thất xoay nhiều hướng mà vân vẫn đúng.

### 1.3.7 (10/12/2026)
1. [Cải tiến] **Quad Mapping:** texture chạy dọc theo cạnh gần chỗ bấm.
2. [Cải tiến] **Quad Mapping:** trải theo chiều dài thật, liền qua cạnh cứng của ống uốn.
3. [Cải tiến] **Preview Color** và **Ribbon Icon** đổi màu theo Dark Mode.
4. [Cải tiến] Ribbon ổn định hơn khi nhóm tùy biến chứa nút của toolbar plugin khác.
5. [Cải tiến] Thêm **Ribbon Accent** để đổi màu chữ, màu nhấn, nền ribbon.
6. [Sửa] Không văng khi bật tắt **Split View** bằng phím tắt.
7. [Sửa] **Scene Tabs** hiện đúng khi thêm scene lúc mở Split View.
8. [Sửa] **Align Texture:** vân từng đoạn phào chạy theo đoạn đó, rẽ ở cạnh cứng.
- **Ý nghĩa:** vân vật liệu trên ống, tay vịn uốn cong liền mạch.

### 1.3.6 (10/12/2026)
1. [Cải tiến] **Scatter:** chế độ Fit xếp khít theo đường bao thật (lục giác, gạch so le).
2. [Cải tiến] **Entity Info:** Layout Custom để đặt tay Repeat X, Repeat Y.
3. [Cải tiến] Ô Measurements chỉ nhận Spacing hoặc Gap; thông số khác chỉnh bằng thanh trượt.
4. [Đổi] **Scatter:** phím Shuffle đổi sang Alt.
5. [Đổi] **Scatter:** bỏ dòng đếm số ô ở đầu khung nhìn.
- **Ý nghĩa:** lát gạch, ốp lục giác khít mép.

### 1.3.5 (10/12/2026)
1. [Cải tiến] Ô Measurements nhận Gap giữa các bản; gõ 4x3 để đổi số cột, số hàng.
2. [Cải tiến] Thanh trượt Count và Gap ở đáy khung nhìn.
3. [Cải tiến] Sửa được mảng vừa dựng qua Measurements cho tới khi thoát lệnh.
4. [Đổi] **Face Scatter → Scatter**.
5. [Đổi] **Face Array** gộp vào Scatter thành chế độ Grid, đổi bằng Tab.
6. [Sửa] Góc gấp giữ nét vát trên mặt phẳng của tiết diện.
7. [Sửa] **Build Assembly** hiện đủ hình xem trước khi mẫu có trụ.
- **Ý nghĩa:** một lệnh Scatter vừa rải ngẫu nhiên vừa xếp lưới đều.

### 1.3.4 (10/12/2026)
1. [Mới] **Multi Line** (trong nút xổ Line): vẽ nhiều đường song song, tự nối chỗ giao.
2. [Cải tiến] Con trỏ giống công cụ tương ứng của SketchUp, đổi theo bước và phím Ctrl.
3. [Cải tiến] Ô Measurements hiện góc dạng 45°, gõ 45 hoặc 45deg đều nhận.
4. [Cải tiến] Đổi công cụ giữa chừng thì kết quả đang dựng được giữ như khi nhấn Enter; chỉ Esc mới hủy.
- **Ý nghĩa:** vẽ tường đôi, đường hai làn nhanh; nhớ quy tắc Enter/Esc khi tự động hóa.

### 1.3.3 (09/12/2026)
1. [Cải tiến] Dark Mode làm tối hàng tab model (SketchUp 2027) và tiêu đề cột bảng Tags.
2. [Cải tiến] Measurements giữ đúng cỡ chữ khi tắt Dark Mode.
3. [Cải tiến] Dark Mode làm tối hàng tab ở đáy khay khi gộp nhiều khay.
4. [Cải tiến] Dark Mode làm tối dải Sky của Style; file vẫn lưu màu gốc.
5. [Cải tiến] Chữ Measurements ở Dark Mode đậm như Light Mode.
6. [Cải tiến] Khung nhìn không bị hẹp lại khi bật Dark Mode trên SketchUp 2023.
7. [Sửa] **Scale:** khung và núm mở theo trục mới của group, component.
8. [Sửa] Nút toolbar plugin trong nhóm tùy biến không chạy nhầm lệnh plugin khác.
- **Ý nghĩa:** chủ yếu giao diện; Scale đúng trục cho vật xoay nghiêng.

### 1.3.2 (09/12/2026)
1. [Cải tiến] **Split View** chạy trên mọi bản SketchUp 2023.1 đến 2027.
2. [Cải tiến] **New Fog:** lưu và áp lại mẫu sương mù.
3. [Cải tiến] Thanh trượt **North Angle** ở đáy khung nhìn.
4. [Cải tiến] **Edit Fog:** đặt khoảng sương bằng hai cú bấm hoặc thanh trượt.
5. [Cải tiến] **Symmetry:** đối xứng cả group, component lồng bên trong.
6. [Cải tiến] Dark Mode làm tối tiêu đề khay, toolbar nổi, toolbar Measurements.
7. [Cải tiến] Ribbon giống nhau trên mọi máy, kể cả khi SketchUp để icon nhỏ.
8. [Đổi] **Shadows** thành dấu tích trước ô **New Shadow**.
9. [Đổi] Dấu tích trước ô **New Fog** dùng để bật tắt Fog.
10. [Đổi] **Rotate Sun → Edit Sun**, đặt cạnh Edit Fog.
11. [Đổi] Bỏ nút **Comments** khỏi nhóm Visibility.
- **Ý nghĩa:** chỉnh nắng, hướng Bắc, sương ngay trên khung nhìn để dựng không khí render.

### 1.3.1 (09/12/2026)
1. [Cải tiến] **Split View** chạy trên SketchUp 2027 và bản cuối của 2024, 2025; ribbon giống nhau trên mọi bản, lệnh không có ở bản đó hiện xám.
2. [Đổi] **Comments** chuyển xuống cuối nhóm Visibility.
- **Ý nghĩa:** nút xám nghĩa là bản SketchUp đang dùng không hỗ trợ lệnh đó.

### 1.3.0 (09/12/2026)
1. [Mới] **Split View:** chia đôi khung nhìn, mỗi nửa một camera riêng.
2. [Cải tiến] Khi tắt Dark Mode, hỏi trước nếu lần trước SketchUp bị đóng đột ngột.
3. [Đổi] Tab **View** có nhóm **Interface** chứa các nút giao diện của SketchUp.
4. [Sửa] SketchUp không còn đóng đột ngột khi bật Dark Mode.
- **Ý nghĩa:** so sánh hai góc nhìn (mặt bằng và phối cảnh) cùng lúc.

### 1.2.9 (08/12/2026)
1. [Mới] (trang không nêu tên lệnh; đoán thuộc nhóm Mirror/Symmetry) giữ một nửa group hoặc component, lật gương qua X, Y hoặc Z và hàn liền đường nối.
2. [Cải tiến] Ảnh xem trước thư viện rõ như nhau ở Dark Mode và Light Mode.
3. [Cải tiến] Viền khay theo Dark Mode, bỏ nét sáng phía trên.
4. [Cải tiến] Thẻ thanh trượt, nút chế độ và bảng trên khung nhìn chuyển tông tối.
5. [Cải tiến] Ô Measurements ở thanh trạng thái nền tối, chữ sáng.
- **Ý nghĩa:** dựng vật đối xứng bằng cách vẽ một nửa.

### 1.2.8 (08/12/2026)
1. [Cải tiến] Scene tab theo Dark Mode; icon khay và thanh trạng thái dễ đọc hơn.
2. [Cải tiến] Dark Mode làm tối nền sáng (Background) của Style; file giữ màu gốc.
3. [Cải tiến] Hàng tab và nhóm tùy biến tối ngay khi mở SketchUp ở Dark Mode.
- **Ý nghĩa:** chỉ giao diện.

### 1.2.7 (08/12/2026)
1. [Cải tiến] Khi bảng thư viện đang mở, các nút khác vẫn sáng khi rê và chạy bằng một cú bấm.
2. [Cải tiến] Con trỏ có dấu (+) khi bật Group.
3. [Mới] **Doodle Edges:** Tab đổi qua 7 kiểu nét Cloud, Bush, Wave, Zigzag, Spikes, Torn, Fringe.
4. [Cải tiến] Hoa văn Doodle mọc ra khỏi mặt, giữ mặt, vật liệu và vòng kín.
5. [Mới] **Revert Doodle:** đưa nét đã Doodle về nét gốc, giữ mặt và vật liệu.
6. [Mới] Dark Mode và Light Mode cho ribbon và cửa sổ SketchUp.
7. [Đổi] **Straighten** chuyển vào nút xổ của **Square**, **Doodle** thế chỗ.
8. [Đổi] **Ribbon Color → Ribbon Icon**.
- **Ý nghĩa:** tạo viền mây, bụi cây, viền xé giấy cho bản vẽ diễn họa.

### 1.2.6 (08/12/2026)
1. [Cải tiến] Chế độ **Path:** chọn cạnh, đường cong, polyline có sẵn làm đường dẫn.
2. [Cải tiến] Vật gốc ẩn khi lệnh chạy, chỉ hiện hình xem trước.
3. [Cải tiến] Thanh trượt khoảng dùng núm dạng vạch thẳng, hai đầu sát nhau vẫn bấm đúng.
4. [Cải tiến] Kéo đoạn giữa thanh trượt khoảng để dời cả khoảng, giữ bề rộng.
5. [Cải tiến] **Keep Corners:** giữ góc gãy khi làm mượt, bật tắt bằng Ctrl.
6. [Cải tiến] Bấm vào đỉnh để thêm điểm neo, giữ góc lõm khi Smoothness cao.
7. [Mới] **Smoothness:** làm mượt nét vẽ tay, giữ hai đầu và diện tích.
8. [Đổi] **Single Point** và **Multi Point** gộp thành chế độ **Point**.
- **Ý nghĩa:** các lệnh rải/dàn theo đường dùng lại nét có sẵn; làm mượt nét vẽ tay.

### 1.2.5 (08/12/2026)
1. [Cải tiến] Nhấn Delete khi đang sửa để xóa cả đường cong.
2. [Cải tiến] **Soft Radius:** vùng ảnh hưởng tô chuyển sắc thay vì vòng tròn.
3. [Mới] **Flip Faces:** lật mặt, kể cả mặt trong group, component (đổi tên Reverse Faces ở 1.5.8).
4. [Cải tiến] **Fix Flipped:** bỏ qua vật bị khóa, chỉ đổi group đã chọn.
5. [Đổi] **Arc** đứng đầu nhóm **Curves**, **Helix** nằm trên **Bezier**.
6. [Đổi] **Classic Bezier → Bezier**; **Cubic Bezier** thành chế độ Cubic của Bezier.
7. [Đổi] **Remove** vào nút xổ **Purge**; **Clear** thành nút nhỏ (Clear đổi tên Unpaint ở 1.5.7).
8. [Sửa] **Edit Curve:** thay mọi đoạn của đường cong đã bị cắt (Edit Curve đổi tên Modify Curve ở 1.5.5).
9. [Sửa] Bảng thông số **Entity Info** hiện ở mọi tab model của SketchUp 2027.
- **Ý nghĩa:** sửa mặt ngược (mặt xanh) trước khi render.

### 1.2.4 (07/12/2026)
1. [Cải tiến] Hàng **Scale** (trong các lệnh Random) chọn khoảng hệ số bằng hai núm, thay cho phần trăm.
2. [Cải tiến] Hàng **Move** chỉ nhận số dương, thanh trượt bắt đầu từ 0.
3. [Cải tiến] Hàng **Step** mới: làm tròn giá trị ngẫu nhiên theo bước.
4. [Cải tiến] Thanh trượt **Offset** mới: cách hai đầu đường dẫn; mũi tên xổ để đặt riêng Start, End.
5. [Cải tiến] Offset hai đầu được nhớ cho lần sau, tự giảm khi đường dẫn ngắn hơn.
- **Ý nghĩa:** rải vật ngẫu nhiên có kiểm soát (bước tròn, chừa hai đầu).

### 1.2.3 (07/12/2026)
1. [Cải tiến] Angle, Scale, Move có mũi tên xổ để chỉnh riêng X, Y, Z.
2. [Cải tiến] Chế độ **World** và **Local**: xoay, dời theo trục chung hoặc trục của vật.
3. [Cải tiến] Xoay ngẫu nhiên quanh X, Y, Z, mỗi trục một khoảng góc.
4. [Cải tiến] Gõ khoảng giá trị dạng 0.8,1.2 thay cho 0.8-1.2.
5. [Cải tiến] Một thanh trượt chung, mũi tên xổ mới hiện X, Y, Z.
6. [Cải tiến] Nhãn X, Y, Z thẳng hàng; dấu tích nhỏ hơn.
7. [Cải tiến] Thanh trượt mảnh hơn, núm nhỏ hơn.
8. [Cải tiến] Thanh trượt từng trục co lại thành một khi muốn co giãn đều.
9. [Cải tiến] (trang nêu lại) World, Local cho việc dời.
10. [Cải tiến] Dấu tích trước mỗi thanh trượt tắt chiều đó, có ở mọi lệnh Random.
- **Ý nghĩa:** áp dụng cho nhóm lệnh Random; khi gõ khoảng nhớ dùng dấu phẩy.

### 1.2.2 (07/12/2026)
1. [Cải tiến] Chuột phải vào khối (cube) để chọn cỡ Small, Medium, Large.
2. [Cải tiến] (đoán: Path Array hoặc lệnh dàn theo đường) chép theo nhiều đường dẫn một lần, tự bỏ vật không phải đường dẫn.
3. [Cải tiến] Thanh trượt **Count** ở đáy khung nhìn.
4. [Cải tiến] Chế độ **Miter:** thêm nét chia ở mọi đỉnh khi offset đường tròn, cung.
5. [Cải tiến] Đang đẩy mặt, nhấn Ctrl lần nữa để thôi giữ mặt gốc.
6. [Cải tiến] Chọn được mặt trong group, component đóng và đùn nhiều mặt một lần.
7. [Cải tiến] Bấm vào mặt khi chưa chọn gì để chiếu texture, kể cả mặt trong group.
8. [Sửa] Offset đa giác vẽ bằng Polygon dời cạnh đúng khoảng đã gõ.
9. [Sửa] Nút dùng chung hai toolbar không còn trống trong nhóm tùy biến.
- **Ý nghĩa:** đùn và dán vật liệu không cần mở group.

### 1.2.1 (07/12/2026)
1. [Cải tiến] Camera và target trong nhóm camera dời đúng theo trục X, Y, Z của model.
2. [Cải tiến] Dời target thì bắt vào camera và ngược lại.
3. [Cải tiến] (trang không nêu tên lệnh) mỗi cạnh đã chọn thành một group; cả đường cong thành một group.
4. [Cải tiến] (trang không nêu tên lệnh) mỗi mặt đã chọn thành một group ngay tại chỗ.
5. [Cải tiến] Xoay, dời, chỉnh texture trên mặt cong như trên một mặt duy nhất.
6. [Cải tiến] Texture liền mạch trên mặt cong ghép từ nhiều mặt nhỏ.
7. [Cải tiến] Bấm một điểm để đặt la bàn, rồi bấm hoặc kéo để chọn hướng nắng.
8. [Cải tiến] Phím mũi tên đặt nắng bên trái, phải, sau lưng, trước mặt camera và bật bóng.
9. [Cải tiến] Ngôn ngữ **Mixed:** tên nút tiếng Anh, giải thích tiếng Việt.
10. [Cải tiến] Lệnh không có gì để đổi thì kết thúc im lặng.
11. [Đổi] **Regroup → Group from Nested**.
- **Ý nghĩa:** chỉnh nắng nhanh theo góc camera cho render; nên để ngôn ngữ Mixed để tên lệnh khớp tài liệu.

### 1.2.0 (05/12/2026)
1. [Đổi] Nhãn nút ribbon ngắn hơn; tên đầy đủ hiện khi rê chuột.
2. [Sửa] Thẻ thanh trượt ghi đúng tên chế độ; Exact nằm giữa Min và Max.
- **Ý nghĩa:** khi tìm nút theo chữ trên ribbon, chữ có thể là tên rút gọn.

### 1.1.9 (05/12/2026)
1. [Cải tiến] Nhận mặt, cạnh và mọi loại vật đang chọn; mỗi mặt đi kèm cạnh của nó.
2. [Cải tiến] Nhận mặt, cạnh, đường guide, chữ; mỗi cụm liền nhau được ngẫu nhiên riêng.
3. [Cải tiến] Shift bật tắt Group cả khi Depth âm; hình chìm nằm trong group riêng.
4. [Cải tiến] Alt bật tắt Group, dùng cả với Depth âm.
5. [Cải tiến] Kéo Segments thì Length đổi theo và ngược lại, kể cả khi gõ số.
6. [Cải tiến] Bỏ các chế độ chia; mọi cạnh mới dài bằng nhau và đúng bằng Length.
7. [Cải tiến] Thanh chế độ vẫn hiện khi rê lên cạnh; Tab đổi chế độ ngay tại đó.
8. [Cải tiến] Rê lên mặt biên mỏng thì bắt đúng mặt, không bắt cạnh sát bên.
9. [Cải tiến] Cửa sổ cập nhật có link View Changelog theo ngôn ngữ trình duyệt.
10. [Sửa] Cửa sổ cập nhật không còn bị cắt nút trên một số máy.
- **Ý nghĩa:** các lệnh dập, chia cạnh nhận thông số Depth, Segments, Length rõ ràng.

### 1.1.8 (04/12/2026)
1. [Cải tiến] Chữ kích thước theo kiểu canh chữ chọn trong Model Info.
2. [Cải tiến] Nét trên sàn hết chập chờn khi file có vật ẩn ở rất xa.
3. [Sửa] Dời đỉnh chọn bằng khung trong group đang mở không còn báo mất hình.
4. [Sửa] Dời, xóa ô cửa không sinh mặt thừa ở chân tường, nhanh hơn ở file nặng.
5. [Sửa] Đáy thang cong dựng từ mặt vẽ sẵn từng bậc không còn gãy nếp.

### 1.1.7 (04/12/2026)
1. [Cải tiến] Kéo giãn component dùng chung luôn đổi mọi bản sao, không cần Ctrl.
2. [Cải tiến] Đẩy mặt vành quanh ô giữa xuyên qua khối thì đục thành lỗ thông.
3. [Cải tiến] Hình xem trước trên mặt rất hẹp không mất khi phóng gần.
4. [Cải tiến] Sửa component dùng chung không hỏi make unique, mọi bản đổi theo.
- **Ý nghĩa:** cần nhớ: sửa một component là đổi mọi bản sao.

### 1.1.6 (04/12/2026)
1. [Cải tiến] Nút dựng trong bảng thư viện mang tên lệnh, kèm danh sách xổ chọn lệnh dựng khác.
2. [Cải tiến] Chuột phải vào mẫu đã lưu để xóa khỏi thư viện.
3. [Cải tiến] Con trỏ có dấu (+) khi bật Group, giống Mirror.
4. [Cải tiến] Ô Measurements chỉ hiện Depth, vẫn gõ được Gap và Margin.
5. [Cải tiến] Đục thủng, dập lồi, khoét chìm nhanh hơn nhiều với tấm có hàng nghìn hình.
6. [Cải tiến] Đục thủng hình có lõi vẫn giữ mặt sau của lõi.
7. [Cải tiến] Đẩy mặt giữa khung xuyên ra phía sau thì đục thành lỗ thông.
8. [Cải tiến] Hình xem trước không bị che khi đẩy mặt vào trong khối.
9. [Cải tiến] Tách khung, thanh gấp thành thanh rời, cắt Miter hoặc Butt; Tab đổi kiểu cắt.
10. [Cải tiến] Khoét ô cửa bằng một cú bấm; Tab đổi hình ô cửa.
11. [Cải tiến] Đặt ô cửa bằng cách gõ khoảng cách tới đầu tường hoặc kích thước dạng 1200x1400.
12. [Cải tiến] Chạy lệnh từ danh sách xổ chỉ làm sáng phần xổ.
- **Ý nghĩa:** khoét cửa chính xác bằng số; tách khung thành thanh để bóc khối lượng.

### 1.1.5 (03/12/2026)
1. [Cải tiến] Thanh trượt **Divisions U, V**, xem trước mặt vá ngay khi kéo.
2. [Cải tiến] Phím mũi tên thả hoặc nâng đỉnh, cạnh, mặt xuống/lên mặt bên dưới hoặc bên trên.
3. [Cải tiến] **Keep Vertical:** giữ vật thẳng đứng khi uốn theo dốc, bật tắt bằng Alt.
4. [Cải tiến] Bấm một đường thẳng trước đường cong để chọn phần vật nằm lên đường.
5. [Cải tiến] Chia vật theo chiều dài thật của từng ô, ô lệch vẫn đều.
6. [Cải tiến] Nhãn khoảng cách đặt cạnh chỗ nối.
7. [Cải tiến] Thang cong dựng từ mặt vẽ sẵn thành bản liền, chiếu nghỉ đúng chỗ.
8. [Cải tiến] Kiểu **Zigzag** dựng khối kín cả ở góc bậc quạt hẹp.
9. [Đổi] **Spiral Stair** thành một kiểu của **Stair**, đổi bằng Tab.
10. [Sửa] Không còn đóng đột ngột khi chạy lệnh từ menu Edit hoặc khi tắt.
11. [Sửa] Nối cung được khi khoảng hở rất nhỏ.
- **Ý nghĩa:** cầu thang (thẳng, xoắn, cong) gom về một lệnh Stair.

### 1.1.4 (03/12/2026)
1. [Cải tiến] Nút toolbar plugin trong nhóm tùy biến tìm lệnh chắc chắn hơn.
2. [Sửa] Cột tròn, cột đa giác đùn được lên mặt dốc như mặt dưới tay vịn.
3. [Sửa] Lưới chia tam giác có đường chéo cùng chiều ở mọi ô.
4. [Sửa] Đưa gốc trục về góc dưới trái chạy đúng cả khi trục đã trùng trục model.
5. [Sửa] Nhóm tùy biến giữ bố cục sau khi mở lại, không thêm nhóm trống.
6. [Sửa] Nút có dấu & trong tên chạy được trong nhóm tùy biến.

### 1.1.3 (03/12/2026)
1. [Cải tiến] Quét cọ trên mặt để rải bản sao ngẫu nhiên; giữ Ctrl để xóa.
2. [Cải tiến] Thả nhiều bản cùng component nhanh hơn nhiều.
3. [Cải tiến] Khung xem trước xoay theo hướng vật, khớp với khung chọn.
4. [Đổi] Nâng, thả dùng phím mũi tên lên, xuống; bỏ chế độ và phím Enter.
- **Ý nghĩa:** rải cỏ, sỏi, cây bằng cọ.

### 1.1.2 (02/12/2026)
1. [Cải tiến] Sau khi đối xứng có Keep Original, gõ *5 để thêm bản sao, /5 để chia khoảng hở.
2. [Cải tiến] Quét khung không trúng đỉnh nào thì bỏ qua im lặng.
3. [Cải tiến] Component dùng chung được tách riêng; giữ Ctrl để kéo giãn mọi bản sao (đến 1.1.7 đổi lại: luôn đổi mọi bản).
4. [Cải tiến] Số gõ khi đang kéo hiện trong ô Measurements, không bị ghi đè.
5. [Cải tiến] Dời đỉnh trên cột, khối trụ có cung giữ đúng hình cung.
6. [Cải tiến] Chấm xem trước không đè lên dấu bắt điểm của SketchUp.

### 1.1.1 (02/12/2026)
1. [Cải tiến] Kéo đầu tường dựng bằng **Wall** thì dời trục tường và nối lại góc.
2. [Cải tiến] Tường đã sửa bằng lệnh khác được báo lại thay vì dựng lại hình cũ.
3. [Sửa] Mặt vẽ đè lên khối khác được chọn đúng, không đẩy nhầm mặt bên dưới.
4. [Sửa] Đổi Thickness, Height sau khi Stretch không đưa tường về chỗ cũ.
5. [Sửa] Con trỏ không kẹt dạng mũi tên hai đầu sau khi kéo trong ribbon.
- **Ý nghĩa:** tường Wall là đối tượng có thông số (Thickness, Height), sửa bằng lệnh khác thì mất liên kết.

### 1.1.0 (02/12/2026)
1. [Cải tiến] Mặt phẳng gương nhỏ gọn đi theo con trỏ; + hoặc - để đổi cỡ.
2. [Cải tiến] Giữ Shift để khóa trục đối xứng, mặt phẳng trượt theo điểm bắt.
3. [Cải tiến] Cạnh song song X, Y, Z hiện màu trục khi rê chuột.
4. [Cải tiến] Cửa sổ cập nhật hướng dẫn rõ hơn từng bước.
5. [Sửa] Ribbon không thu gọn khi SketchUp hỏi lưu lúc đóng.

### 1.0.9 (01/12/2026)
1. [Cải tiến] Vùng chọn giữ nguyên khi dời, xoay, co giãn, giống Move gốc.
2. [Cải tiến] Bấm đúp núm tròn giữa gizmo để đưa vùng chọn về gốc tọa độ.
3. [Cải tiến] Không vẽ viền đè lên vật đang kéo.
4. [Cải tiến] Giữ Ctrl khi nhấn phím mũi tên hoặc bấm trục gizmo để xoay một bản sao.
5. [Cải tiến] Chế độ **Each** và **Together:** co giãn từng vật hoặc cả khối quanh tâm đáy chung.
6. [Cải tiến] Kéo điểm neo trên khung bao để co giãn cả vùng chọn, mặt đối diện đứng yên.
7. [Cải tiến] Giữ Ctrl khi kéo để co giãn bản sao, giữ vật gốc.
8. [Cải tiến] Gõ kích thước xen hệ số cho từng trục, ví dụ 1000mm, 1, 1.
9. [Cải tiến] Measurements chỉ hiện trục đang co; gõ 0.5 hoặc 500mm để chỉnh lại trục đó.
10. [Cải tiến] Đặt lại tỉ lệ cả vùng chọn bằng một cú bấm trong nút xổ **Scale**.
11. [Cải tiến] Bấm đúp vào mặt để đẩy lại đúng khoảng vừa dùng.
12. [Cải tiến] Đẩy mặt xuyên qua khối thì khoét thành lỗ.
- **Ý nghĩa:** Move/Scale của Megasu nhận số gõ theo từng trục, rất hợp cho tự động hóa.

### 1.0.8 (01/12/2026)
1. [Cải tiến] Rê lên cạnh, điểm không còn chấm tròn thừa.
2. [Cải tiến] Phím mũi tên đối xứng ngay theo X, Y, Z; giữ Ctrl để tạo bản sao.
3. [Cải tiến] Bấm trục gizmo để xoay quanh trục đó; giữ Alt để xoay ngược chiều.
4. [Cải tiến] Thẻ thanh trượt gọn hơn; Distance gõ trực tiếp ở ô Measurements.
5. [Cải tiến] Mặt, cạnh đang chọn có viền xanh giống vùng chọn SketchUp.

### 1.0.7 (01/12/2026)
1. [Cải tiến] Cửa sổ cập nhật hiện tiến độ và phiên bản hiện tại.
2. [Sửa] Dời đỉnh nhiều vật trong group lồng nhiều cấp không còn báo mất hình.

### 1.0.6 (30/11/2026)
1. [Cải tiến] Cửa sổ cập nhật thông báo rõ hơn.
2. [Cải tiến] Chuột phải vào tab **Settings** để mở nhanh menu Window, Extensions, Help.
3. [Sửa] Nút ribbon sáng đúng khi rê chuột sau khi đóng danh sách xổ.
4. [Sửa] Toolbar SketchUp kéo qua ribbon không còn bị ẩn mất.

### 1.0.5 (30/11/2026)
1. [Cải tiến] Chạy nhanh hơn với file nặng.

### 1.0.4 (30/11/2026)
1. [Cải tiến] Tiến độ và kết quả cập nhật hiện trong một cửa sổ, giống lúc cài.
2. [Cải tiến] Phím Alt hoạt động như SketchUp gốc trong mọi công cụ.

### 1.0.3 (30/11/2026)
1. [Cải tiến] Ctrl đổi được cả các hình ô cửa dạng vòm.
2. [Cải tiến] Khi cửa đã chọn sẵn, điểm bắt đầu dời là chỗ bấm đầu tiên.
3. [Cải tiến] Phím Alt đổi chế độ của công cụ đang dùng.
4. [Cải tiến] Phím tắt Alt cộng chữ vẫn chạy đúng sau khi thêm, đổi tên, xóa tab.
5. [Sửa] Nút kéo từ toolbar khác vào nhóm tùy biến không còn trống sau khi mở lại.
- **Ý nghĩa:** ribbon có phím tắt dạng Alt + chữ (chữ nào ứng với tab nào chưa xác minh).

### 1.0.2 (29/11/2026)
1. [Cải tiến] Hộp hỏi cập nhật gọn còn một câu.
2. [Cải tiến] Cập nhật nhanh hơn.

### 1.0.1 (29/11/2026)
1. [Cải tiến] Hỗ trợ các bản SketchUp 2023 đời đầu.

### 1.0.0 (27/11/2026)
1. [Mới] Phát hành bản đầu tiên.

---

## D. Phần chưa lấy được
1. Một số mục ở bản 1.1.x, 1.2.x trang không ghi tên lệnh; đã đánh dấu "(trang không nêu tên lệnh)" hoặc "(đoán: ...)".
2. Bản 1.6.3: tên mới cụ thể của các lệnh 3D theo nhóm Surfaces trang không liệt kê; xem suy đoán ở Phần A.
3. Một vài dòng ở bản 1.5.2 tới 1.5.6 lấy theo sổ tay phối hợp (đọc nhật ký ngày 15/12/2026) vì file theo dõi hằng ngày ghi gọn; đã ghi "(ghi theo sổ tay phối hợp)".
