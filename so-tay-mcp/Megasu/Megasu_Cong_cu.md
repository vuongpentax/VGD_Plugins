---
ten: Megasu - cong cu
cong_cu: Megasu
phien_ban_tham_chieu: 2.0.6 (28/12/2026)
doc_khi: can goi mot lenh Megasu; can biet lenh lam gi, chon gi truoc, go so ra sao
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 02_Cach_ve.md, Megasu/Megasu_Bang_lenh.md, Megasu/Megasu_Cap_nhat.md, SketchUp/SketchUp_Cong_cu.md]
---

# Megasu: công cụ và cách dùng (cập nhật 29/12/2026)

1. **File ni để làm chi:** tra tên lệnh Megasu đúng ở bản hiện hành, lệnh làm gì, cần chọn gì trước, gõ số dạng nào, kiểm kết quả ra sao.
2. **Mã lệnh, tab của từng nút, lệnh chưa ghi ở đây:** xem `Megasu/Megasu_Bang_lenh.md` (đủ 637 lệnh theo 13 tab, kèm mã để gọi bằng Ruby).
3. **Không có ở đây:** quy trình dựng cả công trình (xem `02_Cach_ve.md`), quy tắc kích thước (xem `01_Quy_tac_chung.md` và `02_Cach_ve.md`), lịch sử từng bản (xem `Megasu/Megasu_Cap_nhat.md`), lệnh gốc SketchUp (xem `SketchUp/SketchUp_Cong_cu.md`).
4. **Tên lệnh:** đã đổi theo bản 2.0.6. Tên cũ ghi trong ngoặc "(cũ: ...)" để nhận ra khi đọc tài liệu cũ. Megasu ra bản mới mà đổi tên thì sửa file ni cùng lúc với file Cập nhật.
5. **Nhãn xác minh** (dùng ở mọi file công cụ trong bộ sổ tay):
   1. **[CT]** đã chạy thử trên máy thật (theo bài học anh gửi). Đã có: gọi lệnh bằng Ruby, Beam Along Path, Build Along Path, Bars from Edges, Smooth (Megasu 1.6.8, 18/12/2026); Build Finish ốp gạch (21/12/2026). Các lệnh khác chưa chạy thử.
   2. **[TL]** theo tài liệu: trang chủ megasu.vn, ribbon minh họa, nhật ký cập nhật. Có ghi bản nhắc tới.
   3. **[SL]** suy luận của Claude, chưa kiểm. Làm theo được nhưng phải chụp màn hình kiểm.
   4. **(chưa rõ)** không có nguồn; không đoán, thử trên file nháp rồi ghi vào `03_Bai_hoc.md`.
   5. **[BL]** theo bảng lệnh Megasu đang cài trên máy anh (21/12/2026): đúng tên, tab, công dụng, mã lệnh; thứ tự bấm vẫn chưa chạy thử.
6. **Khi chạy thử xong một lệnh:** đổi nhãn sang [CT], ghi thứ tự bấm thật vào khối chi tiết (Phần D) hoặc vào `03_Bai_hoc.md`.

---

## Phần A. Thông tin chung về Megasu

1. **Là gì:** phần mở rộng SketchUp gom hơn 500 tính năng vào một thanh ribbon chia tab. [TL]
2. **Yêu cầu:** SketchUp 2023 tới 2027, chỉ Windows 10, 11; cần Internet khi kích hoạt, cập nhật; giờ máy phải đúng. Giấy phép tính theo máy; máy ảo hoặc cài lại Windows tính là máy mới. [TL]
3. **Cập nhật:** không tự cập nhật. Tab Settings > Cập nhật; bản mới chạy từ lần mở SketchUp sau. [TL] Từ 2.0.0 Settings là một cửa sổ, mở bằng nút bánh răng cạnh Search [TL 2.0.0]; mục Cập nhật nằm ở đâu trong cửa sổ mới, tab Settings cũ còn không: chưa xác minh.
4. **Không có API Ruby công khai.** Điều khoản cấm dịch ngược, can thiệp mã: không mở, không giải mã, không sửa mã Megasu. [TL] MCP dùng Megasu qua giao diện (bấm nút, gõ phím, gõ số) hoặc gọi lệnh có sẵn như bấm nút: `Megasu::Commands.run(:ten_lenh)` (anh đúc kết 21/12/2026) [CT]. Đây là gọi nội bộ, không phải API chính thức: bản mới có thể đổi tên lệnh hoặc bỏ cách gọi; lỗi thì quay về bấm nút. Cách gọi chi tiết: Phần E mục 3.
5. **Các tab ribbon:** File, Edit, View, Camera, Select, Draw, Tools, Geometry, Component, Material, Architecture, Annotate, Settings. [TL]
6. **Tab đã biết nút:** tab File (21 nút, Phần C1). Anh chỉ 21/12/2026: tab Tools nhóm Profile có Sweep Along Path; tab Architecture nhóm Assembly có Build Along Path. Biết thêm: tab View có nhóm Interface (Split View, Toolbars, Scene Tabs, View Cube); nhóm Curves (Arc đầu, Helix trên Bezier); nhóm Visibility. Cột "Nhóm" trong bảng Phần C là cách gom theo chủ đề của sổ tay, KHÔNG phải tên tab thật. Tab thật của mọi lệnh (637): `Megasu/Megasu_Bang_lenh.md` [BL]. Nhóm trong tab: tìm bằng ô Search trên ribbon hoặc chụp màn hình từng tab.
7. **Ngôn ngữ:** đặt **Mixed** (tên nút tiếng Anh, giải thích tiếng Việt) để tên nút khớp sổ tay. [TL 1.2.1]
8. **Nhãn nút** trên ribbon là tên rút gọn; tên đầy đủ hiện khi rê chuột. [TL 1.2.0] Khung chú thích có hình hoặc clip minh họa cho hơn 500 lệnh (1.8.8) và dòng Hint chỉ cách gõ, phím, cách bấm cho mọi lệnh (1.8.9): chưa biết cách bấm thì rê chuột, chụp màn hình mà đọc. [TL 1.8.8, 1.8.9]
9. **Nút xám:** lệnh không có ở bản SketchUp đang dùng. [TL 1.3.1]

## Phần B. Phím và cách nhập số chung cho lệnh Megasu

1. **Enter** chốt, **Esc** hủy. Đổi sang công cụ khác giữa chừng thì kết quả được giữ như Enter. [TL 1.3.4] Smooth giữ kết quả cả khi bấm Space. [TL 1.7.0]
2. **Chọn trước, Enter xem trước, Enter chốt:** Roof (1.5.2), Build Finish (1.5.1), Loft (1.5.5). [TL]
3. **Tab:** đổi chế độ hoặc kiểu của lệnh đang chạy (kiểu Stair, kiểu cắt Miter/Butt, kiểu Doodle, hình ô cửa, chế độ Grid của Scatter). [TL]
4. **Alt:** đổi chế độ công cụ (1.0.3); ở từng lệnh: bật tắt Group (1.1.9), Keep Vertical (1.1.5), Shuffle của Scatter (1.3.6), tắt bắt điểm khi Move (1.3.9), đặt gốc texture trong Adjust Texture (1.3.8), đi xuyên tường trong First-Person View (1.4.6), đường chia mềm trong Quick Split (1.9.5), đặt mặt phẳng bằng 3 điểm rồi chọn phía trong Symmetry (1.9.6), đặt hướng đẩy bằng hai điểm trong Push Pull (2.0.4; trước đó Alt là bật New Object). [TL]
5. **Ctrl:** tạo bản sao (Move, Mirror, Scale); Keep Corners; xóa khi rải bằng cọ; đổi hình ô cửa vòm; Roof giữ mặt nền; Round Corner (cũ: Round Edges) chọn nhiều cạnh; Rotate xoay theo góc nhìn (2.0.4); Insert Loop nối riêng các cạnh đã chọn (2.0.1). [TL]
6. **Shift:** khóa trục đối xứng (1.1.0); bật tắt Group khi Depth âm (1.1.9); Round Corner (cũ: Round Edges) chọn mặt (1.6.6); Trim cắt theo mặt, đường bao kín hoặc khoảng trống (1.9.1); Optimize Model chọn thêm vật (1.9.3); Push Pull bật New Object (2.0.4); Loft, Patch giữ lưới ô ở chỗ phẳng (2.0.4). [TL]
7. **Phím mũi tên:** đối xứng nhanh theo X, Y, Z (1.0.8); nâng, thả vật lên/xuống mặt khác (1.1.3, 1.1.5); đặt hướng nắng theo camera (1.2.1); chọn trục chiếu của Planar Mapping (1.8.8); phím Down tách bậc khỏi bản thang ở Stair, Stair from Faces (1.9.3); chọn trục khi đang kéo Push Pull (2.0.4). [TL]
8. **Chuột phải:** sửa điểm trước khi dựng ở Bezier, Pipe, Solids (1.5.6); chọn cỡ khối Small, Medium, Large (1.2.2); chuột phải lên nút ribbon có Assign Shortcut (1.7.0); Purge và Delete Guide, Dimension, Text nằm trong menu chuột phải (1.9.5). [TL]
9. **Bấm đúp:** mặt để đẩy lại khoảng vừa dùng (Push Pull 1.0.9); Offset lặp khoảng vừa dùng (1.6.4). [TL]
10. **Ô Measurements** (góc dưới phải SketchUp), các dạng đã biết: [TL]
    1. `1000mm, 1, 1`: kích thước xen hệ số theo trục (Scale, 1.0.9).
    2. `0.5` hoặc `500mm`: chỉnh lại trục vừa co (1.0.9).
    3. `4x3`: số cột x số hàng; Gap hoặc Spacing (Scatter, 1.3.5, 1.3.6).
    4. `*5`, `/5`: sau đối xứng có Keep Original (1.1.2).
    5. `1200x1400` hoặc khoảng cách tới đầu tường: ô cửa (1.1.6).
    6. `45` hoặc `45deg`: góc (1.3.4).
    7. `0.8,1.2`: khoảng ngẫu nhiên, dùng dấu phẩy (1.2.3).
11. **Thanh trượt ở đáy khung nhìn:** Count, Gap, North Angle, Divisions U V, Offset, Threshold... Dấu tích trước thanh trượt tắt chiều đó. Chế độ Min, Exact, Max. MCP phải chụp màn hình để kéo. [TL]
12. **Đối tượng tham số** (Wall, Stair, Roof, Column, Profile, Stamp, Assembly, Finish, Floor): dựng trước, sửa sau trong Entity Info (bảng Megasu nằm trong Entity Info của SketchUp). Sửa hình bằng lệnh khác (Push Pull, Move đỉnh, Ruby) thì mất tham số. [TL 1.1.1]
13. **Component dùng chung:** sửa hoặc kéo giãn một bản là đổi mọi bản, không hỏi make unique. [TL 1.1.7]
14. **Bảng thư viện:** nút dựng mang tên lệnh, danh sách xổ chọn lệnh dựng khác; chuột phải mẫu đã lưu để xóa; khi bảng đang mở, nút khác vẫn chạy bằng một cú bấm. [TL 1.1.6, 1.2.7]

---

## Phần C. Bảng công cụ theo nhóm

Cột: **Lệnh** (tên hiện hành, tên cũ trong ngoặc) | **Làm gì** | **Chọn trước / đầu vào** | **Thông số, phím** | **Xác minh**. Ô "(chưa rõ)" là chưa có nguồn.

### C1. Tab File (đã biết vị trí nút)
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| New | Model mới từ template mặc định | Không | | [TL] nhóm File |
| Open | Mở file model | Không | Hộp thoại Windows | [TL] nhóm File |
| Save | Lưu file hiện tại | Không | | [TL] nhóm File |
| Recent | Mở model gần nhất | Không | | [TL] nhóm File |
| Backup | Lưu bản sao kèm thời điểm vào thư mục con Snapshots, file đang mở giữ nguyên | Không | Bấm trước mỗi bước lớn | [TL] nhóm File |
| Revert | Về bản lưu gần nhất, bỏ hết thay đổi chưa lưu | Không | KHÔNG hoàn tác được; chỉ dùng khi anh bảo | [TL] nhóm File |
| Import 3D | Nhập MAX, FBX, RVT, IFC..., nhiều file, cả file nén | Không | Kéo thả; thanh Texture, Threshold; Cancel; Center Origin; đọc MAX nén (1.5.9); file có cả bản V-Ray lẫn Corona thì chỉ lấy bản V-Ray (1.9.3); RVT không kéo theo group ẩn, CAD riêng của view (sửa 1.9.6); vật Boolean trong file MAX ra đúng hình, hết khối cắt thừa (sửa 2.0.6) | [TL] nhóm Import; 1.9.3, 1.9.6, 2.0.6 |
| Import 2D | Nhập DWG, DXF, PNG, JPG, nhiều file | Không | Kéo thả lên thanh công cụ cũng được (1.5.0) | [TL] nhóm Import |
| Import from Clipboard | Nhập từ bảng tạm | Không | (chưa rõ) | [TL 1.5.7] |
| Create Cutout | Cắt ảnh theo viền thành component 2D quay về camera | Ảnh PNG hoặc ảnh đang chọn | Xóa nền ô caro; Pieces; cỡ riêng từng ảnh | [TL] nhóm Import |
| Export 3D | Xuất DWG, FBX, OBJ, STL | | | [TL] nhóm Export |
| Export 2D | Xuất khung nhìn ra ảnh, vector | | | [TL] nhóm Export |
| To LayOut | Gửi model đã lưu sang LayOut | File đã lưu | | [TL] nhóm Export |
| Send Selected to LayOut | Chỉ gửi phần đang chọn | Vùng chọn | | [TL 1.4.4] |
| Print | In khung nhìn | | | [TL] nhóm Share |
| Copy Viewport to Clipboard (cũ: Screenshot) | Chụp khung nhìn vào bảng tạm, không lưu file | | Nằm trong nút xổ Copy (1.9.5); mã cũ `screenshot`, mã sau 1.9.5 chưa xác minh | [TL; tên mới 1.9.5] |
| Copy Selection to Clipboard | Chép riêng vật đang chọn vào bảng tạm thành tệp SketchUp | Vật [SL] | Khác Clipboard (chép cả model); vị trí nút, mã Ruby: chưa xác minh | [TL 1.9.5] |
| Save Selection | Lưu riêng vật đang chọn ra một file SketchUp mới | Vật | Hỏi anh tên và chỗ lưu trước [SL]. Vị trí nút, mã Ruby: chưa xác minh | [TL 1.9.6] |
| Clipboard | Chép cả file model vào bảng tạm | | | [TL] nhóm Share |
| Trimble PreDesign | Nghiên cứu nắng, gió, khí hậu | | Cần mạng | [TL] nhóm Online |
| Trimble Connect | Quản lý file dự án | | Cần mạng | [TL] nhóm Online |
| Share Model | Đăng model lên 3D Warehouse (CÔNG KHAI) | | MCP KHÔNG tự bấm | [TL] nhóm Online |
| Share Temporary Link (cũ: Upload) | Đưa model lên một chỗ lưu miễn phí trên mạng, chép sẵn liên kết, có mật khẩu | | MCP KHÔNG tự bấm, chỉ khi anh bảo (model ra khỏi máy), dù nút mang tên cũ hay tên mới. Liên kết sống bao lâu: chưa rõ. Đừng lẫn với `sk_share_link` (chia sẻ qua Trimble Connect). Ghi cạnh Share Model vì cùng việc đưa model lên mạng; tab, nhóm thật: chưa rõ; mã Ruby: chưa xác minh | [TL 1.7.7; tên mới 1.9.5] |
| Quick Purge (cũ: Model Purge, Purge Unused) | Dọn component, tag, vật liệu, style không dùng, rồi chạy Fix Problems | Không | Nút xổ chứa Remove; Unpaint (cũ: Clear) là nút nhỏ; mã cũ `model_purge`, mã sau 1.7.7 chưa xác minh. Bản 1.9.5 chuyển "Purge" vào menu chuột phải, không rõ có phải nút ni: không thấy nút thì xem menu chuột phải | [TL] nhóm Model, tên Model Purge 1.6.6, Quick Purge 1.7.7 |
| Model Info | Mở Model Info (đơn vị, kích thước, chữ, vị trí) | | | [TL] nhóm Model |
| Analytics | Bảng cho biết thứ gì làm model nặng | | | [TL] nhóm Model |
| Optimize Model (cũ: Reduce Model) | Giảm số mặt, cửa sổ riêng | Vật cần giảm | Dùng song song Import 3D; ẩn được vật, giữ Shift chọn thêm vật (1.9.3); mã cũ `reduce_model`, mã sau 1.8.6 chưa xác minh | [TL 1.4.7, 1.9.3; tên mới 1.8.6] |

### C2. Ribbon, giao diện
| Lệnh | Làm gì | Thông số, phím | Xác minh |
|---|---|---|---|
| Search | Tìm công cụ theo tên | Gõ tên rồi Enter có chạy lệnh không: (chưa rõ). Gọi bằng phím tắt thì Search Commands mở ngay tại con trỏ (1.9.3) | [TL; 1.9.3] |
| Ribbon collapse | Thu gọn ribbon | | [TL] |
| Customize, Adjust Group Layout, Move to Tab | Nhóm nút tùy biến, sắp nút, chuyển nhóm sang tab khác | Không dùng khi huấn luyện MCP để vị trí nút cố định | [TL 1.4.7, 1.4.9] |
| 2 Toolbars | Ribbon hai hàng (suy từ tên) | | [TL 1.4.7] [SL] |
| Dark Mode, Light Mode, Silver Mode, Accent Color (gộp Ribbon Accent, Ribbon Icon, cũ hơn: Ribbon Color), Preview Color | Màu giao diện; Silver Mode là xám vừa | Accent Color có ba màu: nút đang bật, nét icon, nền icon (2.0.0) | [TL 1.2.7, 1.3.7, 2.0.0] |
| Gizmo Size | Cỡ gizmo của mọi công cụ | 0.5x tới 3x. Để cố định khi chạy MCP [SL] | [TL 2.0.0] |
| Smooth Wheel Zoom, Smooth Pan, Smooth Orbit | Khung nhìn thu phóng, trượt, xoay mượt | Trong Settings. Bật thì khung nhìn còn chạy sau khi nhả chuột: chờ dừng rồi mới chụp màn hình, bấm điểm [SL] | [TL 2.0.3] |
| Cỡ ribbon Tiny, Small, Medium, Large, Huge | | Để cố định Medium khi chạy MCP | [TL 1.3.9] |
| Toolbar cài RBZ | Cài plugin .rbz | Chỉ cài khi anh bảo | [TL 1.5.0] |
| Interface (nhóm tab View) | Nút giao diện gốc SketchUp | | [TL 1.3.0] |
| Settings (trước 2.0.0 là tab) | Cài đặt, cập nhật; chuột phải mở nhanh Window, Extensions, Help | Từ 2.0.0 là cửa sổ, mở bằng nút bánh răng cạnh Search | [TL 1.0.6, 2.0.0] |
| Quick Access | Ba icon Preferences, Ruby Console, Extension Manager | Các icon khác đã bỏ từ 2.0.0 | [TL 2.0.0] |
| Uninstall Plugin | Gỡ Megasu khỏi SketchUp, giữ hoặc xóa thư viện, cài đặt | AI KHÔNG tự bấm, không gọi bằng Ruby [SL, Claude đề xuất]. Gỡ chính Megasu, không phải plugin khác. Vị trí nút: chưa rõ | [TL 2.0.0] |
| Assign Shortcut (chuột phải lên nút) | Tìm đúng lệnh của nút trong danh sách Shortcuts để gán phím | Dùng gán phím cho lệnh hay dùng (Phần E mục 5) | [TL 1.7.0] |
| Toolbar plugin trong nhóm tùy biến | Kéo toolbar plugin vào nhóm của ribbon | Ẩn đúng, nút chạy được, giữ sau khi mở lại SketchUp | [TL 1.7.0, 1.7.2] |

### C3. Vẽ nét và đường cong
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Normal Line (mã `normal_line`) | Đường pháp tuyến: vẽ cạnh từ điểm bấm tới cạnh hay mặt dưới con trỏ, vuông góc với cạnh hay mặt đó. KHÔNG phải lệnh vẽ nét thường (sổ tay cũ ghi sai) | Không | Vẽ nét thường dùng Polyline hoặc (SU) Line | [BL] |
| Multi Line (nút xổ Line) | Nhiều đường song song, tự nối chỗ giao | Không | | [TL 1.3.4] |
| Polyline (cũ: Fillet Line) | Nét gãy có bo góc | Không | | [TL 1.6.2] |
| Smooth Freehand | Vẽ tay có làm mượt | Không | | [TL 1.6.2] |
| Offset Line | Vẽ đường lệch đều về một bên của đường đi qua các điểm bấm | Không | Bấm các điểm; cách nhập khoảng lệch (chưa rõ) | [TL 1.6.9] |
| Rounded Rectangle, 3D Rectangle, 3 Point Circle, 3D Circle, Polygon by Side | Hình cơ bản | Không | | [TL] |
| Woven Star, Spinner (cũ: Polygram) | Hình sao, hoa văn | Không | | [TL 1.6.2, 1.6.6] |
| Arc, 3D Arc | Cung | Không | Arc đứng đầu nhóm Curves | [TL 1.2.5] |
| Tangent Lines | Nét tiếp tuyến với đường tròn; đường tròn tiếp xúc cạnh | (chưa rõ) | Cách bấm, mã Ruby: chưa xác minh | [TL 2.0.3] |
| Trim Edges | Xén nét | Không [SL] | Bấm xén một đoạn cạnh; kéo một nét xén cả loạt. Khác Trim (xén khối, C6). Mã Ruby: chưa xác minh | [TL 2.0.1] |
| Trim Boundary | Xén các cạnh đã chọn thành đường bao kín, giữ lỗ, xóa nét thừa | Cạnh | Xóa nét thật: làm trên bản sao nếu là nét CAD gốc [SL]. Mã Ruby: chưa xác minh | [TL 2.0.1] |
| Bezier | Đường Bezier, chế độ Cubic | Không | Chuột phải sửa điểm; thanh số đoạn | [TL 1.2.5, 1.5.6] |
| Convert to Bezier | Biến chuỗi cạnh có sẵn thành Bezier | Chuỗi cạnh | | [TL 1.5.5] |
| Helix | Lò xo, xoắn | Không | | [TL 1.2.5] |
| Modify Curve (cũ: Edit Curve) | Sửa đường cong | Đường cong | Delete xóa cả đường; Soft Radius | [TL 1.5.5] |
| Smooth Curves, Simplify Curves, Rebuild Curves, Weld to Arcs | Làm mượt, giảm đỉnh, dựng lại cùng số đoạn, nối nét vụn thành cung | Nét | | [TL] tên; cách dùng (chưa rõ) |
| Smoothness | Làm mượt nét vẽ tay giữ hai đầu, diện tích | Nét | Ctrl = Keep Corners; bấm đỉnh thêm điểm neo | [TL 1.2.6] |
| Square (nút xổ chứa Straighten) | Vuông góc hóa nét | Nét | | [TL 1.2.7] |
| Doodle Edges, Revert Doodle | Biến nét thành viền mây, bụi, zigzag...; trả về nét gốc | Nét, mặt | Tab đổi 7 kiểu | [TL 1.2.7] |
| Divide Points | Chia cạnh thành đoạn bằng nhau | Cạnh | Segments và Length liên động | [TL 1.1.9] |
| Guide Line (cũ: 2 Point Guide), Offset Point | Đường gióng, điểm gióng | Không | Dùng làm lưới trục; mã cũ `guide_2_point`, mã sau 1.8.0 chưa xác minh | [TL; tên mới 1.8.0] |
| Guide Rectangle, Guide Box | Vẽ hình chữ nhật, hình hộp bằng đường dựng | Không | Thứ tự bấm, mã Ruby: chưa xác minh | [TL 1.8.0] |
| Center Point (gộp Box Center, Arc Center, Face Center) | Đặt điểm dựng ở tâm khung bao, tâm cung, tâm mặt | Vật, cung, mặt | Chế độ chọn trong lệnh (chưa rõ cách đổi) | [TL 1.7.3] |
| Cross Point (cũ: Intersection Point) | Đặt điểm dựng ở chỗ các cạnh cắt nhau hay gặp nhau khi kéo dài, chỗ cạnh xuyên mặt | Cạnh | Cạnh chưa chạm điểm giao thì có thêm đường dựng nối tới; mã cũ `intersection_point`, mã sau 1.9.5 chưa xác minh | [BL] [TL; tên mới 1.9.5] |
| Face Cross Line | Đặt đường dựng ở chỗ các mặt cắt nhau, kể cả khi phải kéo dài mặt mới gặp | Mặt [SL] | Cách bấm, mã Ruby: chưa xác minh. Cross Point làm việc tương tự với cạnh | [TL 2.0.3] |
| Convert (thay From Edges, To Edges) | Đổi cạnh thành đường dựng và ngược lại; hai chế độ, có xem trước | Cạnh hoặc đường dựng | Hai lệnh cũ là Edges to Guides, Guides to Edges [SL] | [TL 1.7.3] |
| Face Normal Guide | Điểm và đường dựng pháp tuyến ở trọng tâm mặt | Mặt | Giữ Shift: một đường dựng trung bình cho mặt cong (1.7.3) | [BL] [TL 1.7.3] |
| Gateway Arch | Dây xích võng giữa hai điểm | Không | | [TL] |

### C4. Dời, xoay, co giãn, đối xứng
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Move | Dời có gizmo | Vật | Bấm trục để xoay, Alt xoay ngược; Ctrl + mũi tên xoay bản sao; đúp núm giữa về gốc; Alt khi kéo tắt bắt điểm; bấm 2 điểm như Move gốc SketchUp, có bắt điểm và khóa trục (1.7.4); bắt vào góc khung bao của vật đang chọn (1.9.2) | [TL 1.0.8, 1.0.9, 1.3.9, 1.7.4, 1.9.2] |
| Rotate (mã `rotate`) | Xoay vùng chọn bằng phím mũi tên, mỗi lần nhấn đúng góc gõ trong Measurements | Vật | Trái, Phải quanh trục đứng; Lên, Xuống ngả ra xa hoặc về phía người nhìn [BL 21/12]. Từ 2.0.4 xoay theo trục của vật, giữ Ctrl để xoay theo góc nhìn; bảng lệnh cũ ghi Ctrl là xoay bản chép, còn đúng không: chưa xác minh. Vật có trục lệch thì hướng xoay lệch theo: xoay thử một lần, chụp màn hình [SL] | [BL] [TL 2.0.4] |
| Place on Surface (cũ: Place on Face) | Đặt vật lên mặt được bấm, trục Z theo pháp tuyến mặt | Vật, hoặc bấm vật rồi bấm mặt | Đặt được lên mặt cong (2.0.0). Mã cũ `place_on_face`, mã sau 2.0.0 chưa xác minh | [BL] [TL; tên mới 2.0.0] |
| Copy Multiple, Paste, Paste in Place, Paste as Group, Paste as Component | Chép, dán | Vật | | [TL] |
| Scale | Co giãn nhiều vật | Vật | Each/Together; kéo điểm neo; Ctrl co bản sao; gõ `1000mm, 1, 1`; nút xổ đặt lại tỉ lệ | [TL 1.0.9, 1.4.8] |
| Mirror, Mirror 3 Points | Đối xứng | Vật | Shift khóa trục; mũi tên X Y Z; Ctrl bản sao; Keep Original rồi `*5`, `/5`; mặt phẳng luôn hiện tại mặt, cạnh dưới con trỏ (1.8.9) | [TL 1.0.8 tới 1.1.2, 1.8.9] |
| Symmetry | Đối xứng có hàn nối, cả group lồng | Vật | Mỗi lần chọn một mặt phẳng, giống Mirror (1.8.6); nhiều vật dùng chung một mặt phẳng, Tab đảo chiều, Esc hủy (1.8.3); mặt phẳng hiện theo con trỏ (1.8.9); giữ Alt thì đặt mặt phẳng bằng 3 điểm rồi chọn phía, trước là 2 điểm (1.9.6); mũi tên giữ yên chiều khi rê dọc cạnh (1.9.6). Phía được chọn là phía giữ lại hay phía bị thay: trang không nói, thử trên bản sao | [TL 1.3.2, 1.8.3, 1.8.6, 1.8.9, 1.9.6] |
| Shear | Xô nghiêng | Vật | | [TL] tên |
| Stretch | Kéo giãn theo khung chọn | Khung chọn | Giữ lỗ cửa trên tường (1.6.8); component dùng chung đổi mọi bản; Profile, Assembly, Stroke Text giữ dáng sau khi Stretch (sửa 1.8.3); kéo xong vẫn giữ vùng chọn (1.9.3) | [TL 1.1.7, 1.6.8, 1.8.3, 1.9.3] |
| Edit Vertices | Dời, xoay, co đỉnh có vùng ảnh hưởng | Vật | Quét khung chỉ trong vật đã chọn; giữ Shift kéo gizmo để đùn nét, mặt mới; co về 0 để đưa đỉnh về cùng mặt phẳng (1.7.9); xóa đỉnh: chọn đỉnh rồi nhấn Delete (2.0.1, thay lệnh Delete Vertex) | [TL 1.4.7, 1.7.9, 2.0.1] |
| Insert Vertices (cũ: Add Vertex) | Thêm một đỉnh trên mặt được bấm, nối tới các đỉnh quanh mặt | Bấm lên mặt | Mặt bị chia thành nhiều mặt nhỏ, đừng dùng trên mặt cần giữ nguyên để ốp, đùn [SL]. Mã Ruby: chưa xác minh | [TL 2.0.1; tên mới 2.0.3] |
| Insert Loop (mã `insert_loop`) | Chèn, xóa vòng cạnh ngang qua lưới tứ giác | Cạnh dưới con trỏ | Giữ Ctrl nối riêng các cạnh đã chọn; có tùy chọn Pinch (2.0.1) | [BL] [TL 2.0.1] |
| Attractor Transform, Rotate, Scale, Move | Biến đổi theo điểm hút, đường dẫn | Vật + điểm hút | | [TL 1.2.6] |
| Lattice, Twist, Bend to Arc, Bend to Surface | Bẻ cong theo lồng lưới, vặn, uốn cung, ôm mặt cong | Vật | Lattice Deform (mã `lattice_deform`): khoanh nhiều điểm lưới rồi dời, xoay, co giãn bằng gizmo (1.7.6). Bend to Surface đặt đúng phía, đúng chiều hình chữ nhật tham chiếu (sửa 1.8.9) | [TL; Bend to Surface 1.6.1, 1.8.9; 1.7.6] |
| Exploded View | Bung chi tiết 3 trục | Vật | | [TL] |

### C5. Nhân bản, mảng, rải, ngẫu nhiên
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Scatter (cũ: Face Scatter; Face Array thành chế độ Grid) | Rải hoặc xếp lưới vật lên mặt | Vật mẫu, mặt | Tab đổi chế độ; Fit xếp khít; `4x3`, Gap/Spacing; Alt xáo; cọ rải, Ctrl xóa | [TL 1.1.3, 1.3.5, 1.3.6] |
| Grid Array | Mảng lưới | Vật | `4x3`, Count, Gap | [TL 1.3.5] |
| Path Array | Dàn vật dọc đường | Vật + đường | Chế độ Path; Offset Start/End; Count | [TL 1.2.2 tới 1.2.6] |
| Polar Array | Xếp quanh tâm | Vật | | [TL] |
| Smart Array | Lặp tiếp từ hai bản đầu | Hai bản đầu | | [TL] |
| Copy to Instances | Chép một vật lên mọi bản sao | | | [TL] |
| Flow on Surface | Dán hoa văn phẳng ôm mặt cong | | | [TL] |
| Random Rotate, Random Scale, Random Move, Random Transform | Biến đổi ngẫu nhiên | Vật | Angle, Scale, Move, Step; X Y Z riêng; World/Local; `0.8,1.2` | [TL 1.2.3, 1.2.4] |
| Random Paint, Random Shade | Tô vật liệu, sắc độ ngẫu nhiên | Vật | | [TL 1.5.8, 1.6.2] |

### C6. Khối, mặt, tạo hình
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Push Pull | Đẩy kéo mặt | Mặt (cả trong group đóng) | Đúp lặp khoảng; xuyên khối khoét lỗ; Ctrl giữ mặt gốc, Ctrl lần nữa bỏ; mặt kề giữ phẳng, không thêm nét thừa (sửa 1.7.0). Từ 2.0.4: giữ Alt bấm hai điểm để đặt hướng đẩy (thay Vector); đang kéo nhấn mũi tên chọn trục; đẩy xong gõ số; New Object bật bằng Shift, không còn bằng Alt | [TL 1.0.9, 1.2.2, 1.4.7, 1.7.0, 2.0.4] |
| Wave Push Pull | Biến mặt phẳng thành mặt lượn sóng đều hoặc gợn tự nhiên | Mặt phẳng | Thông số, cách bấm, mã Ruby: chưa xác minh | [TL 2.0.4] |
| Make Faces | Dựng mặt từ cạnh đang chọn | Cạnh | Dựng được từ cạnh đỉnh, chân tường (sửa 1.7.1); đủ mọi mặt của khung dây, kể cả mặt ngăn giữa các ô (sửa 1.8.8) | [TL 1.7.1, 1.8.8] |
| Fill Gap (gộp Create Boundary Face) | Dựng mặt lấp khoảng trống giữa các khối rời nhau | (chưa rõ) | Lệnh cũ Create Boundary Face: bấm một điểm, ra mặt từ viền kín nhỏ nhất quanh điểm đó; đã chọn cạnh hay group thì chỉ vùng chọn làm viền [BL]. Fill Gap còn giữ cách bấm đó không, mã Ruby: chưa xác minh (mã cũ `create_boundary_face`) | [TL 1.9.2] |
| Smooth (id `smooth`, nhóm Geometry Mesh) | Làm mềm hoặc làm cứng cạnh, mặt; làm mượt cạnh gãy của group | Bấm thẳng vào cạnh, mặt; hoặc chọn group trước | Bấm một cạnh, mặt để làm ngay chỗ đó (1.7.1); kết quả giữ khi bấm Space hay đổi lệnh (1.7.0). Với group chọn sẵn: chạy lệnh rồi Enter, gõ góc (30), Enter mới áp dụng; chạy mà không gõ thì không thấy đổi. Khác Smooth Mesh, Smooth Curves | [TL 1.7.0, 1.7.1]; [CT 1.6.8] cách dùng với group |
| Step Push Pull, Random Push Pull, Extrude to Face | Đẩy bậc, đẩy ngẫu nhiên, đùn tới mặt | Mặt | Extrude to Face đùn tới cả mặt cong (1.7.8) | [TL; 1.7.8] |
| Offset, Offset Loop, Offset Single Edge | Offset nét, vòng | Mặt, cạnh | Chế độ Miter; đúp lặp khoảng (1.6.4) | [TL] |
| 3D Offset | Offset khối, nới mặt cong | Khối | | [TL 1.4.8] |
| Thicken | Thêm độ dày mặt, khoét rỗng | Mặt | | [TL] |
| Cube (cũ: Box), 3 Point Cube, Diagonal Cube | Khối hộp | Không | Chuột phải chọn cỡ; gõ chiều cao trên mặt nghiêng ra đúng phía (Cube, sửa 1.9.0) | [TL 1.5.5, 1.9.0] |
| Solids: Teapot, Polygon Prism, Cylinder, Sphere, Cone, Tetra Polyhedron, Torus Knot, Torus | Khối cơ bản | Không | Chuột phải sửa điểm; Cylinder, Cone gõ chiều cao trên mặt nghiêng ra đúng phía (sửa 1.9.0) | [TL 1.5.6, 1.9.0] |
| Loft | Mặt nối các tiết diện | Các tiết diện | Thanh trượt xem trước, Enter dựng; nối đỉnh với đỉnh (1.6.7), giữ nét nối cả ở vùng phẳng (1.8.0); giữ Shift lúc dựng để giữ lưới ô ở chỗ phẳng (2.0.4) | [TL 1.5.5, 1.8.0, 2.0.4] |
| Patch | Vá mặt trong khung | Khung cạnh | Divisions U V; nối đỉnh với đỉnh; giữ Shift lúc dựng để giữ lưới ô ở chỗ phẳng (2.0.4) | [TL 1.1.5, 1.6.7, 2.0.4] |
| Sweep Rails (cũ: Sweep 2 Rails, Sweep Two Rails) | Kéo tiết diện theo hai ray | Tiết diện + 2 ray | Tự lấy ray từ khung bốn đường (1.6.8) | [TL 1.6.3] |
| Revolve, Rail Revolve | Tiện tròn xoay; tiện theo ray | Tiết diện | | [TL; Rail Revolve 1.6.3] |
| Membrane, Inflate, Multi Inflate, Tufted Inflate (cũ: Hanging Shell) | Màng căng, gối phồng, gợn sóng, vỏ treo | Vòng cạnh, lưới | Lưới Triangles/Quads; Rise 0; Inflate kiểu Round (1.6.8); Inflate có Edge Bulge làm mép tròn hay lõm (1.7.7); Tufted Inflate có Density, Edge Bulge (1.7.8) | [TL 1.5.5, 1.5.6, 1.6.2, 1.7.7, 1.7.8] |
| Cloth (cũ: Cloth Gravity; đầu nhóm Deform, tab Tools) | Mô phỏng vải rơi, phồng, bay, dáng gối; chạy trong cửa sổ riêng | Vật đỡ vải; vải chỉ nằm lên vật đang chọn, không có mặt đất ẩn (2.0.1) | Chọn mặt làm vải ngay trong cửa sổ; Pin Edge giữ nguyên một cạnh; Blow phồng; bấm Play mới chạy (2.0.0). Khác Gravity (mã `gravity`: thả vật xuống mặt). Thứ tự bấm, mã Ruby: chưa xác minh | [TL 1.9.5, 2.0.0; tên mới 2.0.1] |
| Pipe (gộp Hose), Pipe Along Path (mã `pipe_along_path`) | Ống qua các điểm bấm; ống dọc theo cạnh, đường cong có sẵn. Tiết diện Round, Rectangle, Hose | Pipe: không; Pipe Along Path: đường dẫn | Tab đổi tiết diện [BL]; chuột phải sửa điểm (1.5.6); Pipe Along Path trơn ở đoạn cong (1.8.8). Trước 1.9.2 đường lò xo, đường tự cắt có thể làm văng SketchUp | [TL 1.5.6, 1.8.8, 1.9.2] [BL] |
| Shell | Nâng tấm thành vòm | Mặt | | [TL] |
| Boolean: Union, Subtract, Trim, Intersect, Split Solids (mã `union`, `subtract`, `trim`, `intersect`, `split_solids`; tên tiếng Anh suy từ mã) | Hợp; trừ (khối cắt mất đi); xén (giữ khối cắt); giữ phần giao; tách hai khối chồng thành ba phần | Khối kín (solid) | Subtract, Trim: bấm khối cần cắt (Ctrl bấm nhiều khối) rồi bấm khối cắt [BL]. Trim giữ Shift để cắt theo mặt, đường bao kín, khoảng trống (1.9.1). Trim, Intersect nhận nhiều mặt, Enter để cắt; Intersect giữ phần trong mặt, đường bao kín, khoảng trống (1.9.2). Hai khối cong nhiều mặt cắt nhau ra được khối (sửa 1.9.2) | [BL] [TL 1.9.1, 1.9.2] |
| Round Corner (cũ: Round Edges) | Bo, vát, soi cạnh khối. Khác Fillet Corner (bo góc giữa hai cạnh) | Cạnh | Chỉ bắt cạnh; Shift chọn mặt; Ctrl nhiều cạnh; bo cả cạnh nối mặt cong; Radius quá nhỏ thì lệnh báo Segments chạy được (1.8.2); bo được góc ô cửa sổ (1.8.6), từng cạnh ô cửa, miệng hốc, chân khối trên sàn (1.8.7); bo, vát, soi riêng góc vừa bấm (1.9.5), muốn bo cả khối thì chọn group trước [BL]. Mã cũ `round_edges`, mã sau 1.9.1 chưa xác minh | [TL 1.6.6, 1.8.2 tới 1.8.7, 1.9.5; tên mới 1.9.1] [BL] |
| Heal Faces | Gỡ góc bo, góc vát, lỗ, hốc, gờ rồi lấp kín | Mặt [SL] | Cách bấm, mã Ruby: chưa xác minh | [TL 1.9.5] |
| Heal Holes, Heal Corners | Lấp mọi lỗ; đưa mọi góc bo, góc vát về góc sắc | (chưa rõ) | Áp cho vật chọn hay cả model: chưa rõ, thử trên bản sao trước. Không dùng cho ván có lỗ khoan, tường có ô cửa [SL]. Mã Ruby: chưa xác minh | [TL 1.9.5] |
| Chamfer Corner | Vát góc | Góc | | [TL] tên |
| Sculpt Mesh, Smooth Mesh, Relax Mesh, Subdivide Mesh, Roughen Faces | Nặn, làm mượt, làm đều, làm mịn, làm gồ lưới | Lưới | Subdivide Mesh: giữ viền, Sharp Border tô đỏ viền (1.7.8); chia được mặt đang chọn, không chỉ group (1.7.9); dựng lâu hiện tiến độ, Esc hủy (1.8.0); Base Edges trong Entity Info hiện nét lưới gốc (1.8.6). Smooth Mesh, Relax Mesh nhận lưới tới 100.000 đỉnh (1.8.5). Bản đang khóa được giữ nguyên (1.9.5) | [TL; Smooth Mesh 1.4.8; Subdivide Mesh 1.7.8 tới 1.8.6; 1.8.5; 1.9.5] |
| Retopology | Dựng lại mặt cong lộn xộn thành lưới tứ giác đều | Mặt cong, lưới [SL] | Thứ tự bấm, thông số, mã Ruby: chưa xác minh. Khác Quadrangulate (chỉ nối cặp tam giác có sẵn) [SL]. Chọn nhiều bản của một component vẫn dựng được; bỏ qua bản khóa (1.9.5) | [TL 1.8.6, 1.9.5] |
| Slice (mã `slice`), Slice Evenly | Cắt bằng một mặt phẳng; cắt lát đều, chế độ Sheets thành tấm | Khối | Slice Evenly: hướng theo mặt bấm; giữ mặt cắt đã chọn (1.5.9). Trước 1.8.5 cắt qua mặt đang ẩn làm treo SketchUp | [BL] [TL 1.4.8, 1.8.5] |
| Unroll Faces | Trải phẳng mặt cong thành hình để cắt; muốn liền vân thì dùng Unwrap (C10) | Mặt | | [TL] |
| Divide Grid (mã `divide_grid`) | Chia mặt thành lưới theo cỡ ô hay số ô, cắt gọn theo viền mặt; hàng chạy ngang, cột chạy lên theo dốc | Mặt | | [BL] |
| Reverse Faces (cũ: Flip Faces), Fix Flipped | Lật mặt, kể cả trong group; sửa mặt ngược, bỏ qua vật khóa | Mặt, group | | [TL 1.2.5, 1.5.8] |
| Purge Coplanar Edges | Xóa cạnh thừa trên mặt phẳng | Vật | Dùng bản 1.5.5 trở lên; giữ mặt kề còn liền trên lưới cong dày (1.8.2) | [TL; 1.8.2] |
| Quadrangulate (gộp Purge Triangle, Smooth Quads) | Nối từng cặp tam giác thành lưới tứ giác, bỏ đường chéo phẳng | Lưới | | [TL 1.7.4] |
| Draw Grid | Vẽ mặt mới đã chia sẵn lưới theo cỡ ô hoặc số ô | Không | Khác Divide Grid (chia mặt có sẵn) | [TL 1.7.4] |

### C7. Phào, dập, cấu kiện, hoàn thiện (thư viện hơn 4000 mẫu)
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Sweep Along Path (tab Tools, nhóm Profile); sổ tay cũ ghi Profile, Sweep Profile, Profile Along Path | Chạy phào theo đường, góc tự vát; dùng cho len chân tường, phào chỉ một đối tượng (anh chốt 21/12/2026) | Đường dẫn | Sau khi bấm thanh chuyển sang Line | [TL 1.4.2] |
| Pick Profile | Lấy tiết diện từ mặt có sẵn | Mặt | | [TL] tên |
| Edit Profile, Edit Path, Replace All Profiles | Đổi tiết diện; sửa đường dẫn; thay hàng loạt | Thanh | | [TL 1.4.1, 1.4.2] |
| Stamp Shape, Stamp Edit, Stamp Array, Replace All Stamps | Dập nổi, chìm, khoét; sửa; mảng; thay hàng loạt | Mặt | Depth, Gap, Margin; Shift/Alt bật Group | [TL 1.1.6, 1.1.9, 1.4.1] |
| Assembly, Build Assembly hoặc Create Assembly, Assembly Edit hoặc Edit Assembly, Replace All Assemblies | Cấu kiện từ mẫu (lan can, hàng cột, máng xối); Create Assembly tạo mẫu cụm của mình | Đường, điểm; vật mẫu cho Create Assembly | Thư mục Roof có 7 kiểu máng xối; đặt cụm ở đầu, góc, tự bỏ cụm chồng (1.6.9); Create Assembly mở cửa sổ 3 tab, xem khối D12; xem trước nhanh hơn với component nặng (1.7.2). Tên Build/Create, Edit: xem `Megasu/Megasu_Cap_nhat.md` Phần A | [TL 1.3.5, 1.4.3, 1.5.2, 1.6.9, 1.7.2] |
| Finish, Finish Edit, Replace All Finishes | Lớp hoàn thiện (lam, ốp, gạch sàn, tấm ốp, vách CNC) | Mặt | Nhóm Pattern 15 mẫu vách CNC (vd Key Fret, Voronoi) (1.6.9), thêm nhiều mẫu ở 1.9.6, 1.9.7, 2.0.3; phủ được mặt cong hai chiều, mặt tự do, rải ngói theo mái cong Asian (1.9.8); Thickness 0 chỉ ra một lớp mặt, Frame Width 0 không ra khung (1.9.7) | [TL 1.4.3, 1.6.4, 1.6.9, 1.9.6 tới 1.9.8, 2.0.3] |
| Create Finish (mã `create_finish`) | Tạo mẫu hoàn thiện của mình | Hình đang chọn | Tạo trong cửa sổ từ hình vẽ hoặc ảnh; tự tìm hoa văn lặp; trải component thẳng hàng hoặc so le (1.9.7) | [BL] [TL 1.9.7] |
| Build Along Path (tab Architecture, nhóm Assembly; id `assembly_along_path`) | Chạy Assembly (nhiều profile, lan can) theo đường | Cạnh đường dẫn + Assembly đang chọn | Profile nằm bên TRÁI chiều đi; thứ tự tạo cạnh quyết định chiều. Chi tiết D13 | [CT 1.6.8] |
| Build Finish (cũ: Clad Faces; id `build_finish`) | Ốp nhiều mặt, gom vào một group | Mặt (cả trong group) | Enter xem trước, Enter chốt [TL]; ốp gạch chạy bằng Ruby với mặt chọn sẵn: Enter 1 lần là chốt [CT]. Chi tiết D8 | [TL 1.5.1, 1.5.3]; [CT 21/12] |
| Build Finish from Points | Ốp bằng cách bấm các góc | Không | | [TL 1.5.2] |

### C8. Kiến trúc
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Wall | Vẽ tường | Không | Thickness, Height; kéo đầu tường dời trục; lùi đoạn vừa vẽ (1.6.5); khối trắng | [TL 1.1.1, 1.4.4, 1.6.5] |
| Edges to Walls | Tường từ cạnh, bản vẽ 2D | Cạnh | | [TL] |
| Door, Window, Opening, Place in Wall | Cửa đi, cửa sổ, lỗ mở trong tường | Tường | Bắt trung điểm cạnh đáy tường; bắt điểm dưới chuột, kể cả nét CAD trên sàn (1.8.6); Window chỉnh Sill (cao bậu) từng cửa trong Entity Info (1.8.6) | [TL 1.5.4, 1.8.6] |
| Wall Opening | Khoét lỗ (cả vòm), lắp khuôn | Tường | Tab đổi hình; Ctrl vòm; gõ khoảng cách hoặc `1200x1400` | [TL 1.0.3, 1.1.6] |
| Window from Face, Door from Face | Biến ô trên mặt thành cửa sổ, cửa đi | Mặt ô; hoặc bấm thẳng vào ô đã khoét sẵn | Bấm vào ô đã khoét thì cửa dựng vừa khít ô (1.7.0) | [TL 1.7.0] |
| Move Opening | Dời ô cửa dọc tường, chỗ cũ liền lại | Cửa | Điểm bấm đầu là gốc dời | [TL 1.0.3, 1.1.8] |
| Open Leaf | Mở cánh quanh bản lề gần nhất | Cánh | | [TL] |
| Column, Column from Grid | Cột; mỗi giao điểm lưới một cột | Lưới | Cột tròn, đa giác đùn lên mặt dốc | [TL 1.1.4, 1.5.2] |
| Beam from Grid (cũ: Beam Grid) | Dầm theo lưới, nhận guide line | Lưới | Khối kín khi dầm khép vòng | [TL 1.5.2] |
| Beam Along Path (id `beam_along_path`) | Quét thanh chữ nhật, tròn theo đường; góc tự vát. Chỉ dùng khi vẽ kết cấu nhà; len, phào dùng Sweep Along Path (anh chốt 21/12/2026) | Cạnh đường dẫn | Mặt cắt cân giữa theo chiều ngang, treo DƯỚI đường (cao độ đường = mặt trên thanh). Ra group "Dầm" liền mạch. Chi tiết D14 | [CT 1.6.8] |
| Bars from Edges (id `bars_from_edges`) | Mỗi cạnh một thanh, tiết diện cho trước | Cạnh | Chế độ 0 (chữ nhật), rect_w, rect_h. Chi tiết D14 | [CT 1.6.8] |
| Footing | Móng tự dò chân cột | Cột | | [TL] |
| Strip Footing (mã `strip_footing`) | Móng băng liền, mặt trên nằm trên các cạnh, đường cong chọn sẵn hoặc cả chuỗi cạnh liền với cạnh bấm | Cạnh, đường cong | | [BL] |
| Floor | Sàn, lát từ mẫu (Versailles...) | Mặt sàn | Bàn cờ; bỏ Start, Grout, Tones (1.6.5); khối trắng | [TL 1.4.3, 1.4.4, 1.6.5] |
| Stair | Cầu thang, Tab đổi kiểu (Spiral, Zigzag...) | Không | Sửa số bậc, góc sau khi dựng; phím Down tách bậc khỏi bản thang (1.9.3) | [TL 1.1.5, 1.9.3] |
| Stair L/U | Thang gấp L, U | Không | | [TL] |
| Stair From Faces | Bậc từ các mặt vẽ sẵn; kiểu Slab | Các mặt bậc, chiếu nghỉ | Mặt dưới Slab mượt ở chỗ bậc rẻ quạt (1.7.5); phím Down tách bậc khỏi bản thang (1.9.3) | [TL 1.1.5, 1.4.9, 1.7.5, 1.9.3] |
| Ramp (mã `ramp`), Helix Ramp | Ram dốc thẳng hay cong từ một mặt nằm ngang; ram dốc xoắn nhiều vòng | Ramp: mặt nằm ngang; Helix Ramp: (chưa rõ) | Ramp: bấm cạnh viền đặt phía thấp, hoặc cạnh trong mặt làm đường tâm [BL]. Helix Ramp: theo số vòng hoặc độ dốc; cách bấm, mã Ruby: chưa xác minh | [BL] [TL 2.0.3] |
| Roof | Mái: chế độ Normal (gộp Hip, Gable, Shed, Custom), Asian | Mặt nền mái | Enter xem trước, Enter chốt; Ctrl giữ mặt; Gable Walls; Thickness 0 | [TL 1.4.3, 1.5.1, 1.5.2] |
| Roof Frame (cũ: Roof Framing) | Xà gồ, cầu phong, li tô | Mái | Mỗi lớp một thanh trượt | [TL 1.5.0 tới 1.5.3] |
| Roof Tiles | Ngói từng viên, Ridge Caps, Verge Caps | Mái | Tile Width; xếp từ giữa | [TL 1.5.0 tới 1.5.3] |
| Facade Tiles, Facade Curtain | Lát gạch có mạch; phủ vách kính | Mặt | | [TL] |
| Glazing (cũ: Curtain Wall), Glazing from Faces (cũ: Curtain Wall from Faces [SL]; mã `glazing_from_faces`) | Vách kính; biến mặt đang chọn thành vách kính, mỗi cạnh một thanh đố, mỗi mặt một tấm kính | Mặt | Xoay lưới ô theo góc bất kỳ (1.9.2) | [TL 1.4.3, 1.6.5, 1.9.2] [BL] |
| Gán loại IFC | Wall, Roof, Stair... mang loại IFC | | | [TL 1.6.6] |

### C9. Group, component, trục
| Lệnh | Làm gì | Chọn trước | Xác minh |
|---|---|---|---|
| Group from Edges, Group from Faces | Mỗi cạnh, mỗi mặt thành một group; chạy xong các group mới được chọn sẵn (1.9.2) | Cạnh, mặt | [TL 1.2.1, 1.9.2] |
| Group from Nested (cũ: Regroup), Explode To Groups, Auto Group | Gom lại, dỡ cấp lồng, tách phần rời | Group | [TL 1.2.1] |
| Make Unique Deep | Tách hết group lồng nhau | Group | [TL 1.6.0] |
| Replace Component, Replace Definition, Merge Identical, Move Into | Đổi, thay, gom, thêm vào component | Vật | [TL] |
| Auto Axes, Reset Axes, Set Axes, Axes Auto | Trục group | Group | [TL 1.1.4] |
| Match Axes (thay Copy Axes, Paste Axes), Match Origin (thay Copy Origin, Paste Origin) | Lấy trục, gốc tọa độ theo vật được bấm cho group, component đang chọn | Group, component | [TL 1.7.4] |
| Face Camera, Make Proxy, Image To Shape | Quay về người xem; hộp nhẹ; ảnh thành cây 2D | Vật | [TL] |

### C10. Vật liệu, texture
| Lệnh | Làm gì | Chọn trước | Thông số, phím | Xác minh |
|---|---|---|---|---|
| Planar, Box, Cylinder, Sphere Mapping | Chiếu texture | Mặt, vật (bấm thẳng mặt khi chưa chọn) | Fit, Whole Grid, Each Cell; bỏ qua vật khóa. Planar chiếu theo mặt vừa bấm, hoặc theo trục chọn bằng phím mũi tên (1.8.8) | [TL 1.2.2, 1.3.8, 1.8.8] |
| Camera Mapping | Chiếu texture theo góc nhìn camera, áp ngay | Mặt | Đặt góc nhìn xong mới chạy [SL]; mã Ruby: chưa xác minh | [TL 1.8.8] |
| Unwrap | Trải phẳng mặt cong, vật nhiều mặt để áp texture liền vân | (chưa rõ) | Chỉ trải texture hay ra hình phẳng riêng, cách bấm, mã Ruby: chưa xác minh | [TL 1.8.8] |
| Surface Mapping (mã `surface_mapping`) | Trải texture lên mặt cong từ mặt được bấm, liền mạch, không kéo giãn | Không; chọn mặt trước để giới hạn vùng | | [BL] |
| Follow Mapping | Lấy texture của một mặt trải tiếp ra cả lưới tứ giác | (chưa rõ) | Khác Quad Mapping (trải mới theo hàng, cột) [SL]; cách bấm, mã Ruby: chưa xác minh | [TL 1.8.8] |
| Object Mapping | Chọn Box/Cylinder/Sphere theo dáng từng vật | Vật | | [TL 1.3.8] |
| Quad Mapping, Path Mapping | Theo cạnh, theo đường dẫn (cả địa hình) | Mặt | | [TL 1.3.7, 1.3.9] |
| Adjust Texture | Kéo, xoay, phóng vân tại chỗ | Mặt | Alt đặt gốc texture | [TL 1.3.8] |
| Along Longest Edges (cũ: Align Texture); Align Texture Along Width, Along Height (mã trên máy 21/12/2026: `align_texture`, `align_texture_along_width`, `align_texture_along_height`) | Căn cạnh dài (hoặc chiều rộng, chiều cao) của texture theo cạnh dài nhất của từng mặt, đúng kích thước thật, ở mọi cấp lồng; vân từng đoạn phào chạy theo đoạn đó | Mặt | Mã của Along Longest Edges sau 1.8.8, và Along Width, Along Height có đổi nhãn không: chưa xác minh | [TL 1.3.7, 1.3.8; tên mới 1.8.8] [BL] |
| Fit Texture, Reset UV (cũ: Reset Texture), Shuffle Texture | Vừa khít; trả UV; xáo vân | Mặt | | [TL 1.3.9] |
| Paint Deep | Tô cho phần lồng sâu; chế độ Face | Group | Tô nhanh group nhiều mặt bằng vật liệu thư viện (1.7.9) | [TL 1.6.1, 1.7.9] |
| Unpaint (cũ: Clear), Unbake Paint | Bỏ vật liệu; gỡ sơn đã nung | Vật | | [TL 1.5.7, 1.5.8] |
| Replace Material, Isolate Material, Create Material | Thay hàng loạt; cô lập; tạo vật liệu | | | [TL; Create Material 1.5.7] |

### C11. Chọn
| Lệnh | Làm gì | Xác minh |
|---|---|---|
| Brush Select, Deep Select | Chọn bằng cọ; bấm thẳng chi tiết lồng sâu | [TL] |
| Select Loop, Select Chain | Vòng cạnh; chuỗi cạnh tới chỗ gấp | [TL] |
| Filter Components, Select Small Faces, Select Same Shape | Lọc component; mặt nhỏ; cùng hình | [TL] |
| Grow Selection, Select Random, Select Alternate | Nới; ngẫu nhiên %; xen kẽ | [TL] |

### C12. Đo, kích thước (việc lập hồ sơ, không làm lúc dựng)
| Lệnh | Làm gì | Xác minh |
|---|---|---|
| Measure Length, Measure Distance, Area by Points, Live Measure (gộp Quick Measure từ 1.7.5), Measure Clearance | Đo dài, tổng dài, diện tích; Live Measure đo vật dưới con trỏ (kích thước, hình, mảng, khe hở, ô cửa, diện tích, độ dốc...); thông thủy | [TL; 1.7.5] |
| Continuous, Baseline, Angular, Automatic Dimension; Box Dimension; Space Dimensions | Ghi kích thước; Automatic Dimension có chế độ Clearance ghi khe hở giữa các vật (1.7.8); Measure Clearance giữ Ctrl ghim nhiều ô cửa (1.7.8) | [TL 1.3.4, 1.7.8] |
| Readable Text, Keep Only Text Labels (cũ: Keep Only Text) | Xoay chữ dễ đọc; Keep Only Text Labels (mã `keep_only_text_labels`) chỉ giữ nhãn chữ (chữ có dẫn, chữ màn hình) trong vùng chọn, chưa chọn gì thì lọc cả ngữ cảnh | [TL 1.4.0] [BL] |
| Stroke Text (mã `stroke_text`, tab Annotate) | Chữ nét đơn (chỉ cạnh, không mặt) dạng group, sửa chữ, chiều cao, kiểu chữ sau. Chi tiết D15 | [CT 21/12/2026] |

### C13. Camera, xem, nắng
| Lệnh | Làm gì | Thông số, phím | Xác minh |
|---|---|---|---|
| Create Camera, Camera Manager | Camera có target | Orbit, Pan, Zoom hay đổi scene thì thoát nhìn qua camera | [TL 1.2.1, 1.3.9] |
| Update Camera, Update from Scene, Convert to Scene, Create from Scene | Đồng bộ camera và scene | | [TL 1.4.0] |
| Frame Ratio | Tỉ lệ khung | Lock Ratio | [TL 1.4.0] |
| Split View, Floating Viewport | Chia đôi khung nhìn; khung nổi | Trên SketchUp 2023: dùng Megasu 1.8.2 trở lên, bản cũ văng khi File > New hay Open lúc đang bật Split View | [TL 1.3.0, 1.4.0, 1.8.2] |
| First-Person View (cũ: Run), Walk Along Path, Plan Camera, Enter Room, Spin View | Đi trong model | Alt xuyên tường; Free bay; đi bằng W A S D hoặc mũi tên (1.7.2) | [TL 1.4.6, 1.4.9, 1.7.2] |
| Joystick View | Rê chuột như đẩy cần lái để xoay, dời camera | MCP không cần dùng; đặt góc nhìn bằng scene, camera chắc hơn [SL] | [TL 2.0.5] |
| Section Box, Section Slice | Cắt hộp sáu mặt; lát mỏng | Section Box: đang có hộp mà bấm lại thì sửa hộp đó, không tạo thêm (2.0.2). Trước 2.0.1 xóa hộp nằm trong nhiều hộp khác có thể treo SketchUp | [TL] trang chủ; 2.0.1, 2.0.2 |
| Edit Sun (cũ: Rotate Sun), New Shadow | Nắng | Bấm đặt la bàn; mũi tên đặt nắng theo camera | [TL 1.2.1, 1.3.2] |
| New Fog, Edit Fog, North Angle | Sương; hướng Bắc | Thanh trượt | [TL 1.3.2] |
| Color by Height, Color by Slope, Attractor Color | Tô màu kiểm tra | | [TL] |

### C14. Ẩn hiện, mô hình lớn
| Lệnh | Làm gì | Xác minh |
|---|---|---|
| Ghost Selection, Freeze Selection, Isolate Selection, Isolate Tags, Swap Hidden | Trong suốt; không bấm trúng; cô lập; đảo ẩn hiện | [TL] |
| Hide Faces Deep, Hide Edges Deep, Hidden Tags | Ẩn mặt, cạnh lồng sâu; nhớ tag ẩn | [TL 1.4.7] |
| Entity Info (bảng Megasu) | Thông số đối tượng Megasu; Layout Custom, Repeat X Y | [TL 1.3.6] |

---

## Phần D. Khối chi tiết cho lệnh dựng hay dùng

Khuôn: **Tên** · **Đầu vào** · **Các bước** · **Kiểm kết quả** · **Lỗi hay gặp** · **Xác minh**. Thứ tự bấm là [SL] cho tới khi có người chạy thử.

### D1. Column from Grid
1. **Đầu vào:** lưới trục bằng Guide Line (cũ: 2 Point Guide) hoặc nét. Lưới phải giao đúng điểm.
2. **Các bước [SL]:** chọn lưới → bấm Column from Grid → Enter → chọn cột, sửa cỡ trong Entity Info.
3. **Kiểm:** đếm số cột bằng số giao điểm; chụp mặt bằng.
4. **Lỗi hay gặp [SL]:** lưới lệch vài mm thì thiếu cột ở giao điểm đó.
5. **Xác minh:** [TL 1.5.2] tính năng; thứ tự [SL].

### D2. Beam from Grid
1. **Đầu vào:** cùng lưới với cột; nhận cả guide line.
2. **Các bước [SL]:** chọn lưới → Beam from Grid → Enter → sửa tiết diện trong Entity Info; đặt cao độ đáy dầm theo sàn.
3. **Kiểm:** dầm chạy đủ các trục; dầm khép vòng là khối kín.
4. **Xác minh:** [TL 1.5.2].

### D3. Wall, Edges to Walls
1. **Đầu vào:** Wall vẽ tay; Edges to Walls cần chọn cạnh trục trước.
2. **Các bước [SL]:** chọn cạnh → Edges to Walls → đặt Thickness, Height trong Entity Info. Tìm trong Entity Info ô đường chuẩn (ngoài, tim, trong): (chưa rõ) có hay không.
3. **Kiểm:** tường khép góc; khối trắng; chiều cao đúng.
4. **Lỗi hay gặp:** sửa bằng Push Pull thì mất tham số [TL 1.1.1]; nét CAD chồng làm tường đứt [SL].
5. **Xác minh:** [TL].

### D4. Door, Window, Opening, Wall Opening, Move Opening
1. **Đầu vào:** tường Megasu đã dựng.
2. **Các bước [SL]:** bấm lệnh → chọn mẫu trong bảng thư viện (chụp màn hình) → bắt trung điểm cạnh đáy tường → gõ khoảng cách tới đầu tường hoặc `1200x1400` → Enter → Move Opening dời cho đúng quy tắc vị trí cửa.
3. **Ô đã khoét sẵn** (bằng Wall Opening, hoặc ô có sẵn trên mặt dựng): bấm Door from Face hoặc Window from Face rồi bấm vào ô, cửa dựng vừa khít ô [TL 1.7.0]. Thứ tự bấm, có cần chọn mẫu trước không: [SL], chụp màn hình kiểm.
4. **Kiểm:** cao bậu cửa sổ chỉnh bằng Sill trong Entity Info [TL 1.8.6]; cửa nằm trong tường, chiều mở, phía bản lề đúng (chụp mặt bằng).
5. **Xác minh:** [TL 1.1.6, 1.5.4, 1.7.0, 1.8.6].

### D5. Floor
1. **Đầu vào:** mặt sàn khép kín.
2. **Các bước [SL]:** chọn mặt → Floor → chọn mẫu → Enter; độ dày trong Entity Info.
3. **Kiểm:** sàn trắng, đúng cao độ, đúng độ dày.
4. **Xác minh:** [TL 1.4.3, 1.6.5].

### D6. Stair From Faces, Stair, Stair L/U
1. **Đầu vào:** Stair From Faces cần mỗi bậc, mỗi chiếu nghỉ là một mặt khép kín.
2. **Các bước [SL]:** chọn các mặt → Stair From Faces → Tab chọn kiểu (Slab...) → Enter; Stair gõ số vào Measurements thay vì kéo.
3. **Kiểm:** số bậc, chiều cao bậc đúng (tính theo `02_Cach_ve.md`).
4. **Xác minh:** [TL 1.1.5, 1.4.9].

### D7. Roof, Roof Frame, Roof Tiles
1. **Đầu vào:** một mặt nền mái phẳng kín (Offset Loop đỉnh tường ra bằng độ vươn mái; xóa nét chia bằng Purge Coplanar Edges).
2. **Các bước:** chọn mặt → Roof → chế độ Normal → Enter xem trước → Enter chốt [TL 1.5.2]; Roof Frame chỉnh từng lớp bằng thanh trượt; Roof Tiles chọn kiểu nắp.
3. **Kiểm:** mái phủ đủ; ngói thẳng hàng hai mặt; dựng một lần trên cả mặt nền.
4. **Lỗi hay gặp:** Roof thay chỗ mặt nền; muốn giữ mặt thì Ctrl [TL]. Ngói rất nặng, gán tag riêng để tắt [SL].
5. **Xác minh:** [TL 1.5.0 tới 1.5.3].

### D8. Build Finish
1. **Đầu vào:** các mặt cần ốp (cả mặt trong group).
2. **Các bước:** chọn mặt → Build Finish → chọn mẫu → Enter xem trước → Enter chốt [TL 1.5.1]; kết quả gom một group [TL 1.5.3].
3. **Ốp gạch sàn, tường [CT 21/12/2026]:**
   1. Chọn vật liệu gạch trước, chọn 1 mặt, chạy `Megasu::Commands.run(:build_finish)`: gạch tự lấy vật liệu đang chọn.
   2. Đổi kích thước viên và kiểu xếp: thẳng, so le 1/2, so le 1/3.
   3. Hướng gạch và góc bắt đầu do Megasu tự chọn theo góc tường. Xoay góc thường làm số viên xấu hơn.
   4. Muốn bớt viên cắt: dời điểm bắt đầu (origin), xem số viên, chọn chỗ ít nhất. Ví dụ sàn 1000x1000 dời 650 mm bớt 4 viên.
   5. Enter 1 lần là chốt. Kết quả là nhóm "Hoàn thiện sàn". Mảng ngạch cửa để trống cho anh đặt miếng riêng.
4. **Xác minh:** [TL] tính năng; [CT] mục 3.

### D9. Profile
1. **Đầu vào:** đường dẫn (nét hoặc cạnh có sẵn).
2. **Các bước [SL]:** chọn đường → Profile → chọn tiết diện → Enter. Đổi kiểu bằng Edit Profile, sửa đường bằng Edit Path.
3. **Lỗi hay gặp:** dùng Follow Me của SketchUp thì không sửa lại được [SL].
4. **Xác minh:** [TL 1.4.1, 1.4.2].

### D10. Scatter
1. **Đầu vào:** vật mẫu là component; mặt để rải.
2. **Các bước:** Scatter → Tab sang Grid hoặc Fit → gõ `4x3` hoặc Gap/Spacing → Alt xáo → Enter [TL 1.3.5, 1.3.6].
3. **Lỗi hay gặp:** Measurements chỉ nhận Spacing hay Gap; thông số khác phải kéo thanh trượt [TL 1.3.6].

### D11. Quick Purge (cũ: Model Purge), Fix Flipped, Purge Coplanar Edges (dọn trước khi giao)
1. **Các bước [SL]:** lưu file (Backup) → Fix Flipped → Purge Coplanar Edges → Quick Purge.
2. **Lỗi hay gặp [SL]:** dọn cạnh trên đối tượng tham số có thể làm mất tham số.

### D12. Create Assembly (tạo cụm lắp ráp từ mẫu của mình)
1. **Đầu vào:** vật mẫu (component lan can, thanh, trụ...) đã dựng; đường dẫn (nét, đường gãy hoặc cong).
2. **Cửa sổ** [TL 1.6.9]: 3 tab Profile, Component, Span; nút Import lấy vật đang chọn trong model; chỉnh Corner Setback, Sag, Tag, Material, Pattern, Scale, Glue to Post, Follow Curve. Đọc được mẫu đặt dọc đường gãy và mẫu lật đối xứng.
3. **Các bước [SL]:** chọn vật mẫu → Create Assembly → Import → chỉnh từng tab → lưu mẫu → dùng Assembly đặt lên đường dẫn. Thứ tự và nút lưu: chưa rõ, chụp màn hình từng tab.
4. **Kiểm:** cụm ở hai đầu, các góc đúng chỗ, không có cụm chồng (1.6.9); sửa sau bằng Edit Assembly hoặc Assembly Edit.
5. **Xác minh:** [TL 1.6.9, 1.7.2] tính năng; thứ tự [SL].

### D13. Build Along Path (Assembly theo đường) và dữ liệu Assembly [CT 1.6.8, 18/12/2026]
1. **Nút:** tab Architecture, nhóm Assembly, Build Along Path (anh chỉ 21/12/2026). Gọi bằng Ruby: id `assembly_along_path`.
2. **Đầu vào:** cạnh đường dẫn đã chọn; một Assembly đang được chọn làm mẫu.
3. **Chọn Assembly làm mẫu:** `Megasu::PB::Assemblies.choose("model:#{group.persistent_id}")`, dùng `persistent_id` của group có từ điển `PBFence` (KHÔNG dùng entityID). Chọn bằng group không phải Assembly thì tụt về mẫu "Railing".
4. **Các bước:** chọn cạnh → chạy `Megasu::Commands.run(:assembly_along_path)` → dựng ngay theo Assembly đang chọn.
5. **Kiểm:** tên group ra có đúng mẫu không; profile nằm bên TRÁI chiều đi (thứ tự tạo cạnh quyết định chiều).
6. **Dữ liệu:** Assembly lưu ở từ điển `PBFence` của group (Rail0, Rail1...), mỗi Rail là một tiết diện. Mỗi Rail đặt theo góc dưới-trái của chính nó, nên Assembly nhiều tấm phải bù `xOffset = -u0`, `yOffset = v0` (đơn vị inch) để các tấm về đúng chỗ. Chạy xong mỗi tấm là một khối riêng.
7. **Quy tắc:** Assembly chạy liền qua các góc, chỉ ngắt ở chỗ ghép tấm; mối nối silicon dùng lại chính Assembly đó, chỉ bật tắt các rail (`01_Quy_tac_chung.md` mục 3).
8. **Rủi ro:** `PB::Assemblies.choose` và `PBFence` là phần nội bộ của Megasu, bản mới có thể đổi; kiểm lại sau mỗi lần cập nhật Megasu.

### D14. Beam Along Path, Bars from Edges [CT 1.6.8, 18/12/2026]
**Dùng khi nào:** chỉ khi vẽ kết cấu nhà (dầm). Len chân tường, phào chỉ một đối tượng dùng Sweep Along Path (anh chốt 21/12/2026).
1. **Beam Along Path:**
   1. Chạy `Megasu::Commands.run(:beam_along_path)` một lần khi KHÔNG chọn gì; lấy công cụ bằng `Megasu::Tool.current`, đặt `type: 0, width, depth` bằng `Tool#adopt`; thoát bằng `select_tool(nil)`.
   2. Chọn các cạnh đường dẫn, chạy lại: ra group "Dầm" liền mạch, góc tự vát.
   3. Mặt cắt cân giữa theo chiều ngang, treo DƯỚI đường: đặt đường dẫn ở cao độ MẶT TRÊN của thanh.
2. **Bars from Edges:** chọn cạnh → chạy `Megasu::Commands.run(:bars_from_edges)` → đặt chế độ 0, `rect_w`, `rect_h` → `rebuild` → `apply`. Mỗi cạnh ra một thanh.
3. **Chung:** `Megasu::Tool.current` trả nil nếu lệnh chạy xong ngay, không có công cụ chờ. `Tool#adopt`, `rebuild`, `apply` là gọi nội bộ, kiểm lại sau mỗi bản Megasu.

### D15. Chữ nét đơn (mã `stroke_text`, tab Annotate) [CT, 21/12/2026]
1. **Làm gì:** tạo chữ chỉ có cạnh, không có mặt, dạng group, đặt lên mặt (vd chữ HDMI HUB trên bàn TV). Chữ, chiều cao, kiểu chữ sửa được sau.
2. **Đặt vào đúng group:** muốn chữ nằm trong group thiết bị thì mở tới đó trước: `model.active_path = [group_cha, thiet_bi]`. Ngược lại thì thoát hết nhóm (Phần E mục 3.1).
3. **Các bước bằng Ruby:**
   1. `Megasu::Commands.run(:stroke_text)`, rồi `t = Megasu::Tool.current`.
   2. Đặt chữ trong bảng thông số của công cụ: `o = t.instance_variable_get(:@o)`; `o["text"] = "HDMI HUB"`; `o["height"] = 20` (mm); `o["fit"] = false`. Khóa khác: font, align, valign, frame, margin, spacing, tracking, width, italic.
   3. Bấm điểm đặt: `t.onMouseMove(0, x, y, view)`, `t.onLButtonDown(0, x, y, view)`, `t.onLButtonUp(0, x, y, view)`; rồi một điểm nữa để chọn hướng chữ.
   4. Thoát công cụ: `model.select_tool(nil)`.
4. **Kiểm:** đọc bounds của group chữ. Trong group lồng, chữ có thể lệch theo z và x: dời lại cho đúng chỗ. Chữ rộng hơn dự kiến: co lại bằng transform.
5. **Lưu ý:** đọc `@o` là đọc biến nội bộ của công cụ, không phải API chính thức; bản Megasu mới có thể đổi tên khóa. Lỗi thì đặt chữ bằng bảng thông số trên giao diện.

---

## Phần E. Cách MCP dùng Megasu (giao diện và Ruby)

1. **Chuẩn bị máy:** đặt ngôn ngữ Mixed; cỡ ribbon cố định (Medium); không Customize; từ 2.0.0 các cài đặt ni nằm trong cửa sổ Settings (bánh răng cạnh Search) [TL], vị trí từng mục chưa xác minh; mở Measurements và Entity Info; kiểm bản Megasu khớp `Megasu/Megasu_Cap_nhat.md`.
2. **Vòng gọi một lệnh:**
   1. Chọn đầu vào (Select của SketchUp hoặc Ruby `model.selection`).
   2. Gọi lệnh: ô Search trên ribbon, hoặc bấm tab rồi bấm nút; rê chuột để xác nhận tên đầy đủ và đọc dòng Hint (từ 1.8.9).
   3. Chụp màn hình, đọc gợi ý ở thanh trạng thái và thanh trượt.
   4. Tab chọn chế độ; Alt, Ctrl, Shift theo Phần B.
   5. Gõ số vào Measurements, Enter.
   6. Chụp màn hình kiểm, đọc Entity Info. Sai thì Ctrl+Z; đang dở thì Esc. Từ 1.8.3 lệnh không ra kết quả thì cũng không báo [TL]: đếm vật trước và sau, không coi im lặng là xong.
   7. Kết thúc lệnh trước khi chuyển việc.
3. **Gọi lệnh bằng Ruby [CT 1.6.8]** (thay cho bước gọi lệnh ở mục 2.2 khi biết id lệnh):
   1. Thoát hết nhóm đang mở: `model.active_path = nil`. Megasu vẽ vào nhóm đang mở; quên thoát thì vật nằm trong nhóm, lệch tọa độ.
   2. Chọn đầu vào bằng `model.selection`.
   3. `Megasu::Commands.run(:id_lenh)`. Lệnh có công cụ chờ thì lấy bằng `Megasu::Tool.current` (nil nếu lệnh chạy xong ngay).
   4. Đọc bounds của vật vừa tạo để kiểm kích thước.
   5. Thoát công cụ: `Sketchup.active_model.select_tool(nil)` trước khi làm bước khác.
   6. Id lệnh đã chạy thử: `smooth`, `build_finish`, `beam_along_path`, `assembly_along_path`, `bars_from_edges`, `stroke_text`. Mã của mọi lệnh: `Megasu/Megasu_Bang_lenh.md`. Id đổi theo bản: kiểm trước khi gọi.
4. **Kết hợp với Ruby [SL]:** dựng khối thô, mặt nền, lưới bằng API Ruby khi cần số chắc; rồi dùng Megasu. Không sửa hình bằng Ruby các đối tượng do Megasu tạo.
5. **Việc cần xác minh trên máy thật (thứ tự gợi ý):**
   1. Vị trí nút trong 12 tab (Edit tới Settings): đã biết tab của đủ 637 lệnh qua `Megasu/Megasu_Bang_lenh.md` [BL]; còn thiếu tên nhóm trong tab.
   2. Ô Search có chạy lệnh bằng gõ tên + Enter không.
   3. Phím Alt + chữ của từng tab.
   4. Gán phím cho lệnh hay dùng: từ 1.7.0 chuột phải lên nút > Assign Shortcut tìm đúng lệnh trong Shortcuts [TL 1.7.0]; gán xong ghi phím vào `03_Bai_hoc.md`.
   5. Thứ tự bấm thật của các lệnh ở Phần D.
   6. Thuộc tính đối tượng Megasu để lại trong model (đọc `entity.attribute_dictionaries`), để MCP nhận ra Wall, Stair... Đã biết: Assembly, Beam lưu ở từ điển `PBFence` (D13).
6. **Lỗi đã gặp [CT]:** Ctrl+Z không xóa được đối tượng Megasu, phải xóa tay; xóa phần tử cuối trong group thì group mất theo; SketchUp khởi động lại thì MCP đứt kết nối, mất phần chưa lưu (Ctrl+S thường xuyên).
7. **Rủi ro:** Megasu ra bản rất dày (107 bản trong 32 ngày, kèm đổi tên, gộp lệnh); thanh trượt và chuột phải là chỗ MCP dễ sai; một số lệnh từng làm SketchUp văng (1.7.0 mới sửa lỗi văng SketchUp 2023 sau khi Undo lệnh tab Architecture), nên Backup trước thao tác lớn; Share Model là đăng công khai, Share Temporary Link (cũ: Upload) đưa model lên mạng: không tự bấm cả hai; Uninstall Plugin gỡ luôn Megasu, cũng không tự bấm [SL, Claude đề xuất].
