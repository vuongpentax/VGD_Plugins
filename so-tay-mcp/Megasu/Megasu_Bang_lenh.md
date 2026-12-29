---
ten: Megasu - bang lenh theo tab
cong_cu: Megasu
nguon: bang lenh Megasu dang cai tren may anh (Megasu::Commands::ENTRIES trong SketchUp 2027, du 637 lenh), luong MCP liet ke ngay 2026-12-21
doc_khi: can ma lenh de goi bang Ruby; can biet mot lenh nam o tab nao, can chon gi truoc; tim lenh cho mot viec ma Megasu_Cong_cu chua ghi
file_lien_quan: [00_Muc_luc.md, Megasu/Megasu_Cong_cu.md, Megasu/Megasu_Cap_nhat.md, 03_Bai_hoc.md]
---

# Megasu: bảng đủ 637 lệnh theo tab (cập nhật 29/12/2026)

1. **File ni để làm chi:** tra **mã lệnh** (để gọi `Megasu::Commands.run(:ma_lenh)`), **tab** chứa nút, **cần chọn gì trước**, **kiểu nút** và công dụng của đủ 637 lệnh Megasu.
2. **Nguồn [BL]:** bảng lệnh `Megasu::Commands::ENTRIES` của Megasu đang cài trên máy anh (SketchUp 2027), luồng MCP liệt kê ngày 21/12/2026. Tên tiếng Việt và công dụng là chữ hiện trên máy.
3. **Cột Cần chọn:** loại đối tượng phải chọn trước khi chạy: `any` vật bất kỳ, `instance` group hoặc component, `face` mặt, `edge` cạnh, `two` hai vật, `section` mặt cắt; `photo_scene`, `photo_any`, `split_ok` là giá trị máy ghi, nghĩa (chưa rõ). Để trống: không cần chọn.
4. **Cột Kiểu:** `tool` là công cụ tương tác (rê chuột, bấm điểm, gõ số): sau khi chạy lấy `t = Megasu::Tool.current`, xong thì `Sketchup.active_model.select_tool(nil)`. Các giá trị khác (`native`, `state`, `render`, `theme`, `slider`, `language`, `snapshots`, `history`, `fintile`, `views`, `tags`) là kiểu nút máy ghi; đoán: `native` là nút gọi lệnh SketchUp, `state` là nút bật tắt [SL]. Để trống: chạy xong ngay.
5. **Cột Ghi chú:** "lệnh gốc SketchUp" là mã bắt đầu `sk_`, Megasu đặt lệnh có sẵn của SketchUp lên ribbon. "có trong Công cụ": tên suy từ mã (vd `door_from_face` → Door from Face) có trong `Megasu/Megasu_Cong_cu.md`, cách dùng chi tiết xem bên đó.
6. **Gọi bằng Ruby:** theo `Megasu/Megasu_Cong_cu.md` Phần E mục 3 (thoát nhóm, chọn đầu vào, `Megasu::Commands.run`, `Megasu::Tool.current`, `select_tool(nil)`). Mã lệnh là tên nội bộ, có thể đổi theo bản Megasu: lỗi thì liệt kê lại bảng lệnh trên máy hoặc bấm nút.
7. **Cách dùng đã chạy thử** của một lệnh: ghi vào khối Phần D của `Megasu/Megasu_Cong_cu.md` (như D15 Chữ nét đơn), không ghi vào file ni.

## Đổi sau ngày liệt kê (Megasu 1.7.3 tới 2.0.6, 21/12 tới 28/12/2026)

Bảng dưới liệt kê trên máy ngày 21/12/2026, trước các bản ni. Megasu gộp, thay, đổi tên một số lệnh; mã Ruby của lệnh mới **chưa xác minh**: đừng đoán mã, cho luồng MCP liệt kê lại `Megasu::Commands::ENTRIES` sau khi cập nhật Megasu rồi sửa bảng.

| Lệnh mới | Thay hoặc gộp mã cũ | Bản | Mã mới |
|---|---|---|---|
| Center Point | `box_center_point`, `arc_center_point`, `face_center_point` | 1.7.3 | chưa xác minh |
| Convert | From Edges, To Edges; có lẽ là `edges_to_guides`, `guides_to_edges` [SL] | 1.7.3 | chưa xác minh |
| Quadrangulate | `purge_triangle`, `smooth_quads` | 1.7.4 | chưa xác minh |
| Draw Grid | lệnh mới | 1.7.4 | chưa xác minh |
| Match Axes | `copy_axes`, `paste_axes` | 1.7.4 | chưa xác minh |
| Match Origin | `copy_origin`, `paste_origin` | 1.7.4 | chưa xác minh |
| Live Measure | gộp `quick_measure`; mã `live_measure` giữ nguyên hay đổi: chưa xác minh | 1.7.5 | `live_measure` (bảng cũ) |
| Share Temporary Link (cũ: Upload) | lệnh mới ở 1.7.7 tên Upload, đổi tên ở 1.9.5. Đưa model lên mạng: MCP KHÔNG tự bấm, không tự gọi bằng Ruby, chỉ khi anh bảo, dù nút mang tên nào | 1.7.7, 1.9.5 | chưa xác minh |
| Quick Purge | đổi tên từ Model Purge, mã cũ `model_purge` | 1.7.7 | chưa xác minh |
| Guide Line | đổi tên từ 2 Point Guide, mã cũ `guide_2_point` | 1.8.0 | chưa xác minh |
| Guide Rectangle | lệnh mới | 1.8.0 | chưa xác minh |
| Guide Box | lệnh mới | 1.8.0 | chưa xác minh |
| Optimize Model | đổi tên từ Reduce Model, mã cũ `reduce_model` | 1.8.6 | chưa xác minh |
| Retopology | lệnh mới | 1.8.6 | chưa xác minh |
| Along Longest Edges | đổi tên từ Align Texture, mã cũ `align_texture` | 1.8.8 | chưa xác minh |
| Unwrap | lệnh mới | 1.8.8 | chưa xác minh |
| Camera Mapping | lệnh mới | 1.8.8 | chưa xác minh |
| Follow Mapping | lệnh mới | 1.8.8 | chưa xác minh |
| Round Corner | đổi tên từ Round Edges, mã cũ `round_edges` | 1.9.1 | chưa xác minh |
| Fill Gap | lệnh mới, gộp `create_boundary_face` | 1.9.2 | chưa xác minh |
| Cross Point | đổi tên từ Intersection Point, mã cũ `intersection_point` | 1.9.5 | chưa xác minh |
| Copy Viewport to Clipboard | đổi tên từ Screenshot, mã cũ `screenshot` | 1.9.5 | chưa xác minh |
| Copy Selection to Clipboard | lệnh mới | 1.9.5 | chưa xác minh |
| Cloth (cũ: Cloth Gravity) | lệnh mới ở 1.9.5 tên Cloth Gravity, đổi tên ở 2.0.1; khác `gravity`, `geometry_gravity` (thả vật, thả hình xuống mặt) | 1.9.5, 2.0.1 | chưa xác minh |
| Heal Faces, Heal Holes, Heal Corners | ba lệnh mới | 1.9.5 | chưa xác minh |
| Save Selection | lệnh mới | 1.9.6 | chưa xác minh |
| Place on Surface | đổi tên từ Place on Face, mã cũ `place_on_face` | 2.0.0 | chưa xác minh |
| Uninstall Plugin | lệnh mới, gỡ Megasu khỏi SketchUp. AI KHÔNG tự bấm, không tự gọi bằng Ruby [SL, Claude đề xuất] | 2.0.0 | chưa xác minh |
| Silver Mode, Gizmo Size | lệnh mới (giao diện) | 2.0.0 | chưa xác minh |
| Accent Color | gộp `ribbon_accent`, `ribbon_icon` | 2.0.0 | chưa xác minh |
| Insert Vertices | lệnh mới ở 2.0.1 tên Add Vertex, đổi tên ở 2.0.3 | 2.0.1, 2.0.3 | chưa xác minh |
| Trim Edges, Trim Boundary | lệnh mới; khác `trim` (xén khối) | 2.0.1 | chưa xác minh |
| Edit Vertices | gộp `delete_vertex`; mã `edit_vertices` giữ nguyên hay đổi: chưa xác minh | 2.0.1 | `edit_vertices` (bảng cũ) |
| Tangent Lines, Face Cross Line, Helix Ramp | ba lệnh mới | 2.0.3 | chưa xác minh |
| Smooth Wheel Zoom, Smooth Pan, Smooth Orbit | cài đặt mới trong Settings | 2.0.3 | chưa xác minh |
| Wave Push Pull | lệnh mới | 2.0.4 | chưa xác minh |
| Push Pull | thay Vector (có lẽ là `vector_push_pull` [SL]) bằng giữ Alt bấm hai điểm | 2.0.4 | `push_pull` (bảng cũ) |
| Joystick View | lệnh mới | 2.0.5 | chưa xác minh |

Các mã cũ trong cột giữa có thể không còn chạy từ bản đó. Trong bảng dưới, dòng của chúng có ghi chú "đã gộp hoặc thay" hay "đã đổi tên". Lệnh đổi tên có thể vẫn giữ mã cũ (Megasu đổi nhãn nút, chưa chắc đổi mã): thử mã cũ trước, lỗi thì liệt kê lại bảng lệnh.

| Tab | Số lệnh |
|---|---|
| File | 49 |
| Edit | 47 |
| View | 28 |
| Camera | 38 |
| Select | 55 |
| Draw | 75 |
| Tools | 64 |
| Geometry | 74 |
| Component | 53 |
| Material | 48 |
| Architecture | 45 |
| Annotate | 37 |
| Settings | 24 |
| **Tổng** | **637** |

---

## Tab File (49 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `sk_new` | Mới |  |  | Tạo model mới từ template mặc định. | lệnh gốc SketchUp; có trong Công cụ |
| 2 | `sk_new_from_template` | Mới từ template |  |  | Tạo model mới từ template chọn trong danh sách. | lệnh gốc SketchUp |
| 3 | `new_from_current` | Mới từ tệp hiện tại |  |  | Tạo model mới chưa đặt tên từ model đang mở, giữ đơn vị, style, tag và cài đặt, bỏ hình học, component, vật liệu và scene. Tệp đang mở giữ nguyên. |  |
| 4 | `new_from_selection` | Mới từ vùng chọn |  |  | Tạo model mới chưa đặt tên từ model đang mở, chỉ chứa vùng chọn ở đúng vị trí cũ, cùng đơn vị, style, tag và cài đặt. Chưa chọn gì thì tạo model trống như Mới từ tệp hiện tại. Tệp đang mở giữ nguyên. |  |
| 5 | `sk_open` | Mở |  |  | Mở tệp model có sẵn. | lệnh gốc SketchUp; có trong Công cụ |
| 6 | `open_plugins_folder` | Mở thư mục Plugins |  |  | Mở thư mục Plugins của phiên bản SketchUp đang chạy. |  |
| 7 | `open_current_folder` | Mở thư mục hiện tại |  |  | Mở thư mục chứa tệp model hiện tại. |  |
| 8 | `sk_save` | Lưu |  |  | Lưu model đang mở vào tệp hiện tại. | lệnh gốc SketchUp; có trong Công cụ |
| 9 | `save_incremental` | Lưu bản kế tiếp |  |  | Lưu model thành tệp mới mang số phiên bản kế tiếp trong cùng thư mục và làm việc tiếp trên tệp đó. |  |
| 10 | `sk_template` | Template |  |  | Lưu model thành template để tạo model mới. | lệnh gốc SketchUp; có trong Công cụ |
| 11 | `save_as_older` | Lưu thành bản cũ |  |  | Lưu bản sao model ở định dạng SketchUp cũ hơn, cũ nhất là SketchUp 3. Lệnh nhớ phiên bản và thư mục cho lần sau. |  |
| 12 | `sk_save_as_new` | Lưu thành tệp mới |  |  | Lưu model với tên tệp mới và làm việc tiếp trên tệp mới. | lệnh gốc SketchUp |
| 13 | `sk_save_a_copy` | Lưu bản sao |  |  | Lưu bản sao model ra tệp mới, tệp hiện tại vẫn mở. | lệnh gốc SketchUp |
| 14 | `sk_recent_file` | Tệp gần đây |  |  | Mở model gần đây nhất, trừ model đang mở. Mũi tên liệt kê các model gần đây. | lệnh gốc SketchUp |
| 15 | `save_snapshot` | Lưu snapshot |  | snapshots | Lưu bản sao model kèm thời điểm vào thư mục con Snapshots, tệp hiện tại vẫn mở. Mũi tên liệt kê các snapshot gần nhất: chọn một bản thì bản đó thành tệp chính, tệp chính cũ lưu lại thành snapshot mới. |  |
| 16 | `sk_revert` | Hoàn nguyên |  | snapshots | Hoàn nguyên model về bản lưu gần nhất, bỏ mọi thay đổi chưa lưu. Mũi tên liệt kê các bản sao lưu, bản tự lưu của model: chọn một bản thì bản đó thành tệp chính, tệp chính cũ lưu lại thành snapshot. | lệnh gốc SketchUp; có trong Công cụ |
| 17 | `import_3d` | Nhập 3D |  |  | Nhập model 3D ở nhiều định dạng như MAX, FBX, RVT, IFC, nhập được nhiều tệp một lúc và từ tệp nén. | có trong Công cụ |
| 18 | `import_3d_from_clipboard` | Nhập 3D từ bảng tạm |  |  | Nhập model 3D và tệp nén đã chép vào bảng tạm, như khi thả các tệp đó lên thanh công cụ. |  |
| 19 | `sk_legacy_import` | Nhập kiểu cũ |  |  | Nhập tệp bằng bộ nhập có sẵn của SketchUp, như bản vẽ CAD, model 3D hay ảnh. | lệnh gốc SketchUp |
| 20 | `import_2d` | Nhập 2D |  |  | Nhập bản vẽ 2D và ảnh như DWG, DXF, PNG, JPG, nhập được nhiều tệp một lúc. | có trong Công cụ |
| 21 | `import_2d_from_clipboard` | Nhập 2D từ bảng tạm |  |  | Nhập tệp 2D đã chép vào bảng tạm, hay ảnh đã chép, như ảnh trên trang web, dưới dạng JPG. |  |
| 22 | `import_survey_points` | Nhập điểm khảo sát |  |  | Nhập bảng tọa độ khảo sát thành điểm dựng đánh số, đường ranh kèm diện tích, hay cả hai. |  |
| 23 | `create_cutout` | Tạo Cutout |  |  | Cắt ảnh PNG hay ảnh đang chọn theo viền thành cạnh, mặt hay component 2D quay về camera. | có trong Công cụ |
| 24 | `sk_export_3d` | Xuất 3D |  |  | Xuất model ra định dạng 3D như DWG, FBX, OBJ hay STL. | lệnh gốc SketchUp; có trong Công cụ |
| 25 | `export_selection` | Xuất vùng chọn |  |  | Xuất vùng chọn ra tệp SketchUp riêng, giữ đúng vị trí trong model. Chưa chọn gì thì lưu bản sạch của model hay group đang mở, bỏ scene, style khác, thứ không dùng và dữ liệu plugin. |  |
| 26 | `export_components` | Xuất component | instance |  | Xuất từng group hoặc component đang chọn thành một tệp SketchUp riêng, lưu vào thư mục chỉ định. |  |
| 27 | `sk_export_2d` | Xuất 2D |  |  | Xuất khung nhìn ra ảnh hay tệp vector 2D. | lệnh gốc SketchUp; có trong Công cụ |
| 28 | `sk_export_section_slice` | Xuất lát cắt | section |  | Xuất lát cắt tại mặt cắt đang bật thành bản vẽ 2D DWG hay DXF. | lệnh gốc SketchUp |
| 29 | `export_camera_images` | Xuất ảnh camera |  |  | Xuất ảnh PNG của mọi camera hay camera đang chọn vào thư mục chỉ định, mỗi ảnh theo cỡ ảnh và tên của camera đó. Ảnh không có hình camera. |  |
| 30 | `sk_send_to_layout` | Gửi sang LayOut |  |  | Gửi model đã lưu sang LayOut để tạo tài liệu mới. | lệnh gốc SketchUp |
| 31 | `send_selected_to_layout` | Gửi vùng chọn sang LayOut | any |  | Chỉ gửi vật đang chọn sang LayOut để tạo tài liệu mới, không cần lưu model. | có trong Công cụ |
| 32 | `sk_print` | In |  |  | In model như đang hiện trong khung nhìn. | lệnh gốc SketchUp; có trong Công cụ |
| 33 | `set_print_scale` | Đặt tỉ lệ in |  |  | Hỏi tỉ lệ như 1:50, khổ giấy và hướng giấy, rồi thu phóng góc nhìn chiếu song song để in đúng tỉ lệ đó. |  |
| 34 | `screenshot` | Chụp khung nhìn |  |  | Chụp góc nhìn hiện tại vào bảng tạm. | có trong Công cụ; đã đổi tên thành Copy Viewport to Clipboard (1.9.5) |
| 35 | `copy_file_to_clipboard` | Chép tệp vào bảng tạm |  |  | Chép tệp model vào bảng tạm để dán vào khung chat hay thư mục, kể cả thay đổi chưa lưu. |  |
| 36 | `sk_trimble_predesign` | Trimble PreDesign |  |  | Mở PreDesign để nghiên cứu nắng, gió và khí hậu tại vị trí model. | lệnh gốc SketchUp; có trong Công cụ |
| 37 | `sk_trimble_connect` | Trimble Connect |  |  | Mở Trimble Connect để quản lý tệp dự án. | lệnh gốc SketchUp; có trong Công cụ |
| 38 | `sk_open_online` | Mở trực tuyến |  |  | Mở model lưu trong một dự án Trimble Connect. | lệnh gốc SketchUp |
| 39 | `sk_save_online` | Lưu trực tuyến |  |  | Lưu model vào một dự án Trimble Connect. | lệnh gốc SketchUp |
| 40 | `sk_save_a_copy_online` | Lưu bản sao trực tuyến |  |  | Chép model vào một dự án Trimble Connect, tệp hiện tại vẫn mở. | lệnh gốc SketchUp |
| 41 | `sk_import_online` | Nhập trực tuyến |  |  | Nhập tệp từ một dự án Trimble Connect vào model. | lệnh gốc SketchUp |
| 42 | `sk_warehouse_3d` | 3D Warehouse |  |  | Mở 3D Warehouse để tìm model và tải vào model này. | lệnh gốc SketchUp |
| 43 | `sk_share_model` | Chia sẻ model |  |  | Chia sẻ model lên 3D Warehouse. | lệnh gốc SketchUp; có trong Công cụ |
| 44 | `sk_share_component` | Chia sẻ component |  |  | Chia sẻ component đang chọn lên 3D Warehouse. | lệnh gốc SketchUp |
| 45 | `sk_share_link` | Chia sẻ liên kết |  |  | Chia sẻ liên kết tới model qua Trimble Connect. | lệnh gốc SketchUp |
| 46 | `model_purge` | Dọn model |  |  | Dọn mọi component, tag, vật liệu, style và môi trường không dùng, rồi chạy Fix Problems để kiểm và sửa lỗi model. | có trong Công cụ; đã đổi tên thành Quick Purge (1.7.7) |
| 47 | `sk_model_info` | Model Info |  |  | Mở Model Info với các thiết lập lưu trong model này, như đơn vị, kích thước, chữ và vị trí địa lý. | lệnh gốc SketchUp; có trong Công cụ |
| 48 | `analytics` | Phân tích |  |  | Mở bảng xem thứ gì làm model nặng: vật không phải solid, component nặng, thống kê vật liệu và tag. Làm sạch một lượt gồm dọn thứ không dùng, xóa cạnh rời, gộp mặt đồng phẳng và vật liệu giống hệt. | có trong Công cụ |
| 49 | `statistics` | Statistics |  |  | Mở trang Statistics của Model Info, gồm số lượng thực thể của model, Purge Unused và Fix Problems. |  |

## Tab Edit (47 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `sk_undo` | Hoàn tác |  | history | Hoàn tác thao tác vừa làm trong model. Mũi tên mở danh sách bước gần đây, mới nhất ở trên. Chọn một bước để hoàn tác tới hết bước đó. | lệnh gốc SketchUp; có trong Công cụ |
| 2 | `sk_redo` | Làm lại |  | history | Làm lại thao tác vừa hoàn tác. Mũi tên mở danh sách bước đã hoàn tác, bước kế tiếp ở trên. Chọn một bước để làm lại tới hết bước đó. | lệnh gốc SketchUp |
| 3 | `repeat` | Lặp lại |  |  | Lặp lại lệnh vừa dùng, kể cả công cụ gốc của SketchUp. | có trong Công cụ |
| 4 | `sk_cut` | Cắt |  |  | Cắt vùng chọn vào bảng tạm để dán ở chỗ khác. | lệnh gốc SketchUp |
| 5 | `cut_with_base_point` | Cắt kèm điểm mốc | any | tool | Cắt vùng chọn sau khi bấm một điểm mốc, để lệnh Dán đặt vật theo đúng điểm đó. |  |
| 6 | `sk_copy` | Chép |  |  | Chép vùng chọn vào bảng tạm. | lệnh gốc SketchUp; có trong Công cụ |
| 7 | `copy_with_base_point` | Chép kèm điểm mốc | any | tool | Chép vùng chọn sau khi bấm một điểm mốc, để lệnh Dán đặt vật theo đúng điểm đó. |  |
| 8 | `paste` | Dán |  | tool | Dán bảng tạm. Sau Chép hay Cắt kèm điểm mốc, vật bám chuột theo điểm mốc tới khi bấm để đặt. | có trong Công cụ |
| 9 | `sk_paste_in_place` | Dán tại chỗ |  |  | Dán nội dung bảng tạm vào đúng vị trí lúc cắt hay chép. | lệnh gốc SketchUp; có trong Công cụ |
| 10 | `paste_as_group` | Dán thành group |  | tool | Dán bảng tạm thành một group, đặt theo điểm mốc nếu vừa Chép hay Cắt kèm điểm mốc. | có trong Công cụ |
| 11 | `paste_as_component` | Dán thành component |  | tool | Dán bảng tạm thành một component, đặt theo điểm mốc nếu vừa Chép hay Cắt kèm điểm mốc. | có trong Công cụ |
| 12 | `isolate` | Cô lập |  | state | Bật tắt cô lập vùng chọn, ẩn mọi thứ khác ở mọi cấp lồng. | có trong Công cụ |
| 13 | `ghost_objects` | Ghost |  | state | Tô vật đang chọn bằng bản trong suốt của vật liệu gốc, chạy lần nữa để trả lại. Chưa chọn gì thì bấm từng vật để Ghost hay trả lại. |  |
| 14 | `invert_visibility` | Đảo ẩn hiện |  |  | Đảo ẩn hiện trong ngữ cảnh đang mở, hiện vật đang ẩn và ẩn vật đang hiện. |  |
| 15 | `sk_hide` | Ẩn |  |  | Ẩn các vật đang chọn. | lệnh gốc SketchUp; có trong Công cụ |
| 16 | `hide_overlap` | Ẩn chỗ giáp |  |  | Ẩn cạnh và mặt ở chỗ group hoặc component chạm hay chồng lên nhau, để trông như một khối liền mà vẫn là vật riêng. Chưa chọn gì thì bấm một vật để ẩn chỗ giáp giữa vật đó với mọi vật đang chạm vào. |  |
| 17 | `hide_edges_deep` | Ẩn cạnh sâu |  |  | Ẩn mọi cạnh trong vùng chọn ở mọi cấp lồng, giữ cạnh viền tới khi chạy lệnh lần nữa. Chưa chọn gì thì bấm một vật để ẩn cạnh của vật đó. | có trong Công cụ |
| 18 | `hide_faces_deep` | Ẩn mặt sâu |  |  | Ẩn mọi mặt trong vùng chọn ở mọi cấp lồng, cạnh vẫn hiện. Chưa chọn gì thì bấm một vật để ẩn mặt của vật đó. | có trong Công cụ |
| 19 | `sk_unhide` | Hiện lại |  |  | Hiện lại các vật của lần ẩn gần nhất. | lệnh gốc SketchUp |
| 20 | `sk_unhide_all` | Hiện lại tất cả |  |  | Hiện lại mọi vật đang ẩn trong ngữ cảnh đang mở. | lệnh gốc SketchUp |
| 21 | `unhide_deep` | Hiện lại sâu |  |  | Hiện lại mọi vật đang ẩn trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 22 | `sk_lock` | Khóa |  |  | Khóa group và component đang chọn để không sửa được. | lệnh gốc SketchUp; có trong Công cụ |
| 23 | `lock_all` | Khóa tất cả |  |  | Khóa mọi group và component trong ngữ cảnh đang mở. |  |
| 24 | `lock_deep` | Khóa sâu |  |  | Khóa mọi group và component trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 25 | `sk_unlock` | Mở khóa |  |  | Mở khóa group và component đang khóa trong vùng chọn. | lệnh gốc SketchUp |
| 26 | `sk_unlock_all` | Mở khóa tất cả |  |  | Mở khóa mọi group và component đang khóa trong ngữ cảnh đang mở. | lệnh gốc SketchUp |
| 27 | `unlock_deep` | Mở khóa sâu |  |  | Mở khóa mọi group và component đang khóa trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 28 | `freeze_selection` | Đóng băng |  |  | Đóng băng vật đang chọn: vật vẫn hiện nhưng không chọn được, lệnh chạy trên cả model hay bên trong group cũng bỏ qua. Chưa chọn gì thì bấm từng vật để đóng băng. | có trong Công cụ |
| 29 | `freeze_all` | Đóng băng tất cả |  |  | Đóng băng mọi vật trong ngữ cảnh đang mở để vật vẫn hiện mà không chọn được. |  |
| 30 | `freeze_deep` | Đóng băng sâu |  |  | Đóng băng mọi vật trong vùng chọn hay cả model ở mọi cấp lồng, cả bên trong group và component. Group, component đang khóa giữ nguyên. |  |
| 31 | `unfreeze` | Bỏ đóng băng |  |  | Tô sáng mọi vật đang đóng băng ở mọi cấp lồng, bấm một vật để bỏ đóng băng. |  |
| 32 | `unfreeze_all` | Bỏ đóng băng tất cả |  |  | Bỏ đóng băng mọi vật đang đóng băng trong cả model. |  |
| 33 | `active_tag` | Tag hiện hành |  | tags | Thêm tag mới tên lần lượt Tag 1, Tag 2 rồi đặt làm tag hiện hành. Chọn tag trong danh sách để đặt làm hiện hành, bấm dấu X để xóa, bấm hồng tâm để cô lập tag đó. |  |
| 34 | `isolate_tag` | Cô lập tag |  | state | Ẩn mọi tag trừ tag hiện hành và Untagged, tắt thì trả lại ẩn hiện tag như cũ. |  |
| 35 | `tag` | Gán tag | any |  | Gán tag hiện hành cho vật đang chọn. Vật bên trong group và component giữ nguyên tag. | có trong Công cụ |
| 36 | `tag_deep` | Gán tag sâu | any |  | Gán tag hiện hành cho mọi thứ trong vùng chọn ở mọi cấp lồng, kể cả mặt và cạnh. Lệnh tách riêng group dùng chung để bản sao ngoài vùng chọn giữ nguyên tag. |  |
| 37 | `untag` | Bỏ tag | any |  | Bỏ tag vật đang chọn, chuyển về Untagged. Vật bên trong group và component giữ nguyên tag. |  |
| 38 | `untag_deep` | Bỏ tag sâu | any |  | Bỏ tag vùng chọn ở mọi cấp lồng, chuyển mọi thứ về Untagged. Lệnh tách riêng group dùng chung để bản sao ngoài vùng chọn giữ nguyên tag. |  |
| 39 | `export_tags` | Xuất tag |  |  | Xuất danh sách tag kèm màu, kiểu nét và thư mục ra tệp. |  |
| 40 | `export_to_clipboard` | Xuất ra bảng tạm |  |  | Xuất danh sách tag kèm màu, kiểu nét và thư mục ra bảng tạm để đưa sang model khác bằng lệnh Nhập từ bảng tạm. |  |
| 41 | `import_tags` | Nhập tag |  |  | Nhập danh sách tag đã lưu vào model, tạo tag và thư mục còn thiếu. |  |
| 42 | `import_from_clipboard` | Nhập từ bảng tạm |  |  | Nhập danh sách tag đã xuất bằng lệnh Xuất ra bảng tạm vào model này, tạo tag và thư mục còn thiếu. | có trong Công cụ |
| 43 | `saved_axes` | Trục đã lưu |  | axes | Lưu trục vẽ hiện tại vào model, đặt tên lần lượt Trục 1, Trục 2. Chọn trục đã lưu trong danh sách để chuyển sang. |  |
| 44 | `sk_move_axes` | Dời trục |  | native | Dời trục vẽ bằng cách bấm gốc tọa độ và 2 hướng, hay dời trục của group đang mở. | lệnh gốc SketchUp |
| 45 | `reset_axes` | Đặt lại trục |  |  | Đặt lại trục vẽ về gốc tọa độ model và hướng mặc định. | có trong Công cụ |
| 46 | `previous_axes` | Trục trước |  |  | Lùi trục vẽ về trục dùng trước lần đổi gần nhất, mỗi lần bấm lùi một lần đổi. |  |
| 47 | `next_axes` | Trục tiếp |  |  | Tiến trục vẽ tới lần đổi kế tiếp sau khi đã dùng lệnh Trục trước, mỗi lần bấm tiến một lần đổi. |  |

## Tab View (28 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `split_view` | Chia đôi khung nhìn | split_ok | state | Chia khung nhìn thành hai nửa, mỗi nửa một camera riêng. Nửa mới bắt đầu nhìn từ trên xuống. Bấm vào một nửa để làm việc trên nửa đó: công cụ, vùng chọn và Undo dùng được ở cả hai. Kéo thanh giữa hai nửa để đổi cỡ. | có trong Công cụ |
| 2 | `floating_viewport` | Khung nhìn nổi | split_ok | state | Mở khung nhìn thứ hai trong một cửa sổ riêng, kéo sang màn hình khác và đổi cỡ được. Khung mới bắt đầu nhìn từ trên xuống. Bấm vào một khung để làm việc trên khung đó: công cụ, vùng chọn và Undo dùng được ở cả hai. Cửa sổ mở lại ở chỗ đóng lần trước. | có trong Công cụ |
| 3 | `toolbars` | Thanh công cụ |  | state | Bật tắt mọi toolbar SketchUp trên màn hình, bật lại thì hiện đúng các toolbar cũ. | có trong Công cụ |
| 4 | `sk_scene_tabs` | Tab scene |  | native | Bật tắt hàng tab scene phía trên khung nhìn. | lệnh gốc SketchUp; có trong Công cụ |
| 5 | `view_cube` | View Cube |  | state | Bật tắt khối lập phương ở góc trên bên phải khung nhìn, xoay theo camera. Bấm mặt, cạnh hay góc để nhìn từ phía đó, kéo khối để xoay góc nhìn, nhấn đúp vòng tròn để về góc nhìn mặc định. Bấm chuột phải vào khối để đổi cỡ. | có trong Công cụ |
| 6 | `dimensions` | Kích thước |  | render | Hiện hay ẩn mọi kích thước trong model. | có trong Công cụ |
| 7 | `hidden_tags` | Tag ẩn |  | state | Bật tắt nét đứt bao mọi vật nằm trên tag ẩn, không cần bật lại tag. | có trong Công cụ |
| 8 | `sections` | Mặt cắt |  | render | Hiện hay ẩn mặt cắt, hộp cắt và cặp mặt cắt, vết cắt giữ nguyên. |  |
| 9 | `model_axes` | Trục model |  | render | Hiện hay ẩn trục model. |  |
| 10 | `group_axes` | Trục group |  | render | Hiện hay ẩn trục của mọi group và component. |  |
| 11 | `text_labels` | Nhãn chữ |  | render | Hiện hay ẩn mọi chữ và nhãn trong model. | có trong Công cụ |
| 12 | `sk_hide_rest` | Ẩn phần còn lại |  | native | Bật tắt ẩn phần còn lại của model khi đang mở một group hay component để sửa. | lệnh gốc SketchUp |
| 13 | `sk_hide_other_instances` | Ẩn bản sao khác |  | native | Bật tắt ẩn các bản sao khác của component khi đang mở một bản sao để sửa. | lệnh gốc SketchUp |
| 14 | `hide_fade` | Bỏ làm mờ |  | render | Thôi làm mờ phần còn lại của model khi đang mở group hay component để sửa, phần đó giữ đủ màu. |  |
| 15 | `sk_section_plane` | Mặt phẳng cắt |  | sections | Đặt mặt cắt lên mặt được bấm. Danh sách gồm mọi mặt cắt, hộp cắt và cặp mặt cắt: chọn dòng để bật, gõ vào ô để đổi tên mặt cắt đang bật, bấm X để xóa. | lệnh gốc SketchUp |
| 16 | `section_box` | Hộp cắt |  |  | Tạo hộp cắt quanh vùng chọn hay cả model, có 6 mặt để kéo hay gõ số. Các hộp cắt và cặp mặt cắt khác thôi cắt. | có trong Công cụ; từ 2.0.2 đang có hộp thì bấm lại là sửa hộp đó |
| 17 | `section_pair` | Cặp mặt cắt |  |  | Tạo cặp mặt cắt gồm hai mặt cắt ngược chiều, chỉ giữ phần model nằm giữa hai mặt. Bấm một mặt để đặt hai mặt cắt song song với mặt đó, hay một cạnh để đặt vuông góc với cạnh. Các hộp cắt và cặp mặt cắt khác thôi cắt. |  |
| 18 | `edit_section` | Sửa mặt cắt |  |  | Sửa mặt cắt, hộp cắt hay cặp mặt cắt: kéo hay gõ khoảng cách để dời mặt cắt, kéo các mặt của hộp hay cặp mặt cắt. Lệnh lấy mặt cắt đang chọn hay duy nhất của model, không có thì bấm mặt cắt cần sửa. |  |
| 19 | `align_section` | Căn mặt cắt |  |  | Xoay mặt cắt hay cặp mặt cắt sang hướng mới, giữ tên và trạng thái trong các scene. Bấm một mặt để mặt cắt song song với mặt đó, hay một cạnh để mặt cắt vuông góc với cạnh. Lệnh lấy mặt cắt đang chọn, đang bật hay duy nhất của model, không có thì bấm mặt cắt trước. |  |
| 20 | `sk_shadows` | Bóng đổ |  | native | Bật tắt bóng đổ của mặt trời trong khung nhìn hiện tại. | lệnh gốc SketchUp |
| 21 | `saved_shadows` | Bóng đổ đã lưu |  | shadows | Lưu thiết lập bóng đổ hiện tại như giờ, ngày, độ sáng, độ tối, đặt tên lần lượt Bóng 1, Bóng 2. Chọn bóng đổ đã lưu trong danh sách để áp dụng. Bóng đổ đã lưu dùng chung cho mọi model. |  |
| 22 | `sk_fog` | Sương mù |  | native | Bật tắt sương mù trong khung nhìn hiện tại. | lệnh gốc SketchUp; có trong Công cụ |
| 23 | `saved_fog` | Sương mù đã lưu |  | fogs | Lưu thiết lập sương mù hiện tại như khoảng cách, màu, đặt tên lần lượt Sương 1, Sương 2. Chọn sương mù đã lưu trong danh sách để áp dụng. Sương mù đã lưu dùng chung cho mọi model. |  |
| 24 | `edit_sun` | Sửa nắng |  |  | Bấm một điểm để đặt la bàn, rồi bấm hoặc kéo quanh nó, gõ góc hay kéo thanh trượt Góc hướng bắc để xoay mặt trời. Phím mũi tên đặt nắng sau lưng camera lệch trái, lệch phải, thẳng sau, thẳng trước. | có trong Công cụ |
| 25 | `edit_fog` | Sửa sương mù |  |  | Đặt chỗ sương mù bắt đầu và chỗ sương mù dày hẳn: bấm một điểm nơi sương bắt đầu, rồi một điểm nơi sương dày hẳn, hoặc kéo thanh trượt Khoảng cách. Tab bật tắt sương mù. | có trong Công cụ |
| 26 | `color_by_slope` | Màu theo độ dốc |  |  | Tô màu mặt trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì, theo khoảng độ dốc kèm chú giải. Nhấn Enter để áp màu thành vật liệu. | có trong Công cụ |
| 27 | `color_by_height` | Màu theo cao độ |  |  | Tô màu mặt trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì, theo dải cao độ kèm chú giải. Nhấn Enter để áp màu thành vật liệu. | có trong Công cụ |
| 28 | `attractor_color` | Màu theo điểm hút | instance |  | Tô màu group, component đang chọn bằng dải màu chuyển theo khoảng cách tới điểm bấm. Nhấn Enter để giữ màu. | có trong Công cụ |

## Tab Camera (38 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `first_person_view` | Góc nhìn thứ nhất |  |  | Di chuyển trong model như game góc nhìn thứ nhất với trường nhìn kiểu game. Đi bộ bám theo sàn và dừng ở tường, Tự do bay khắp nơi. W, A, S, D hay mũi tên để di chuyển, rê chuột để nhìn quanh, lăn chuột để phóng to hai cấp như ống ngắm, giữ chuột trái để bắn tia laser đo khoảng cách tới tường, bấm chuột phải để nhảy, Ctrl để ngồi, Alt để đi xuyên tường, + hoặc - để đổi tốc độ. |  |
| 2 | `sk_walk` | Đi bộ |  | native | Đi bộ trong model bằng cách kéo về hướng cần đi. | lệnh gốc SketchUp; có trong Công cụ |
| 3 | `walk_along_path` | Đi theo đường |  |  | Đưa camera đi dọc một đường đã chọn ở cao mắt, đi hết thì trở về góc nhìn ban đầu. Bấm cạnh hoặc đường cong làm đường đi, chỉnh tốc độ, tốc độ xoay và cao mắt trên thẻ thanh trượt rồi nhấn Enter. | có trong Công cụ |
| 4 | `sk_look_around` | Nhìn quanh |  | native | Nhìn quanh từ một vị trí mắt cố định bằng cách kéo. | lệnh gốc SketchUp |
| 5 | `look_at_axis` | Nhìn theo trục |  |  | Nhìn theo hướng gần nhất trong 6 hướng trục, giữ nguyên tâm nhìn. |  |
| 6 | `look_at_face` | Nhìn vào mặt |  |  | Nhìn thẳng vào một mặt, vuông góc với mặt phẳng của nó. Bấm một mặt, hoặc chọn mặt trước. |  |
| 7 | `look_at_edge` | Nhìn theo cạnh |  |  | Nhìn vuông góc vào mặt chứa cạnh và nghiêng góc nhìn để cạnh nằm ngang. Bấm một cạnh, hoặc chọn cạnh trước. |  |
| 8 | `sk_field_of_view` | Trường nhìn |  | native | Đổi trường nhìn của camera bằng cách kéo, gõ góc hoặc tiêu cự. | lệnh gốc SketchUp |
| 9 | `roll_view` | Nghiêng góc nhìn |  |  | Nghiêng camera quanh hướng nhìn: kéo vòng xoay, bắt vào các vạch 15° của vòng, hoặc gõ góc. |  |
| 10 | `level_view` | Cân ngang góc nhìn |  |  | Cân ngang hướng nhìn, giữ nguyên vị trí mắt. |  |
| 11 | `sk_place_camera` | Đặt camera |  | native | Đặt camera tại điểm bấm ở chiều cao mắt, hoặc theo hướng nhìn kéo ra. | lệnh gốc SketchUp |
| 12 | `place_on_plan` | Đặt trên mặt bằng |  |  | Đặt camera phối cảnh bằng cách bấm và kéo trên mặt bằng cắt tạm ở chiều cao mắt. |  |
| 13 | `zoom_selected` | Phóng tới vùng chọn |  |  | Phóng khung nhìn vừa vùng chọn, giữ nguyên hướng nhìn. Chưa chọn gì thì phóng vừa cả model. |  |
| 14 | `enter_room` | Vào phòng |  |  | Vào không gian sau tường đã bấm, dời camera xuyên qua tường ở chiều cao mắt. | có trong Công cụ |
| 15 | `add_camera` | Thêm camera |  | views | Lưu góc nhìn hiện tại thành camera mới, tên lần lượt Camera 1, Camera 2, trừ khi đã có camera đúng góc nhìn này. Chọn một camera trong danh sách để nhìn qua camera đó. |  |
| 16 | `create_camera` | Tạo camera |  |  | Tạo camera kèm điểm nhìn: bấm chỗ camera đứng, rồi bấm chỗ cần nhìn; bấm một đỉnh hay cạnh để nhìn thẳng vào đó. Dời camera hoặc điểm nhìn bằng công cụ Move để đổi góc nhìn; sửa phép chiếu, trường nhìn, khung hình và lưới trong Entity Info. | có trong Công cụ |
| 17 | `create_from_scene` | Tạo từ scene |  |  | Tạo camera mang tên của mỗi scene có lưu camera; camera đã có tên đó thì lấy góc nhìn của scene. Bỏ qua camera bị khóa. | có trong Công cụ |
| 18 | `camera_manager` | Quản lý camera |  | state | Mở bảng liệt kê mọi camera trong model: bấm đúp dòng để nhìn qua camera, bấm tên để đổi tên, bấm chuột phải để có thêm thao tác. Con mắt và các dấu tích trên mỗi dòng ẩn hiện camera, điểm nhìn, chóp nhìn và đường chân trời; Shift+bấm dấu tích để đặt cho mọi camera đang chọn. | có trong Công cụ |
| 19 | `update_camera` | Cập nhật camera |  |  | Đặt camera đang chọn, hay camera vừa nhìn qua, theo góc nhìn hiện tại, giữ cỡ ảnh. | có trong Công cụ |
| 20 | `update_from_scene` | Cập nhật từ scene |  |  | Đặt camera đang chọn, hay mọi camera khi không chọn camera nào, theo góc nhìn đã lưu trong scene cùng tên, giữ cỡ ảnh. Bỏ qua camera bị khóa. | có trong Công cụ |
| 21 | `convert_to_scene` | Chuyển thành scene |  |  | Chuyển camera đang chọn, hay mọi camera khi không chọn camera nào, thành scene cùng tên; scene đã có tên đó thì lấy góc nhìn của camera. | có trong Công cụ |
| 22 | `show_frame` | Hiện khung hình |  | state | Hiện hoặc ẩn lớp che xám bên ngoài khung hình theo tỉ lệ đã chọn, để bố cục ảnh trước khi xuất. Đang nhìn qua một camera thì camera đó lưu khung hình. |  |
| 23 | `frame_ratio` | Tỉ lệ khung hình |  | ratio | Đặt tỉ lệ và bật khung hình. Chọn tỉ lệ trong danh sách, nút + thêm tỉ lệ đang gõ vào danh sách. Đang nhìn qua một camera thì camera đó lưu tỉ lệ. | có trong Công cụ |
| 24 | `show_grid` | Hiện lưới |  | state | Hiện hoặc ẩn lưới bố cục chính chọn trong danh sách bên cạnh, trên khung hình, hoặc trên cả khung nhìn khi khung hình tắt. Chọn kiểu lưới thì lưới hiện luôn. Đang nhìn qua một camera thì camera đó lưu lưới. |  |
| 25 | `rule_of_thirds` | Quy tắc một phần ba |  | state | Hiện lưới 3 x 3 trên khung hình. |  |
| 26 | `golden_ratio` | Tỉ lệ vàng |  | state | Hiện lưới tỉ lệ vàng trên khung hình, đường chia ở 38,2% và 61,8%. |  |
| 27 | `show_sub_grid` | Hiện lưới phụ |  | state | Hiện hoặc ẩn lưới phụ nét đứt chọn trong danh sách bên cạnh, trên khung hình, hoặc trên cả khung nhìn khi khung hình tắt. Chọn kiểu lưới phụ thì lưới phụ hiện luôn. Đang nhìn qua một camera thì camera đó lưu lưới phụ. |  |
| 28 | `diagonals` | Đường chéo |  | state | Dùng hai đường chéo của khung hình làm lưới phụ, vẽ nét đứt chồng lên lưới chính. Chọn thì lưới phụ hiện luôn. |  |
| 29 | `center` | Đường tâm |  | state | Dùng đường tâm của khung hình làm lưới phụ, vẽ nét đứt chồng lên lưới chính. Chọn thì lưới phụ hiện luôn. | có trong Công cụ |
| 30 | `sk_create_scene` | Tạo scene |  | scenes | Tạo scene từ góc nhìn và thiết lập hiện tại. Shift+bấm dấu + để tạo scene chỉ hiện và phóng vừa vùng chọn. Chọn scene trong danh sách để chuyển tới, gõ tên mới để tạo scene, hoặc bấm dấu X của scene để xóa. | lệnh gốc SketchUp |
| 31 | `sk_update_scene` | Cập nhật scene |  |  | Cập nhật scene hiện tại theo góc nhìn và thiết lập trên màn hình. | lệnh gốc SketchUp |
| 32 | `scene_manager` | Quản lý scene |  |  | Cập nhật thuộc tính đã chọn của nhiều scene cùng lúc, lấy từ góc nhìn hiện tại hoặc từ một scene khác. |  |
| 33 | `export_scenes` | Xuất scene |  |  | Xuất scene của model kèm camera ra tệp để dùng lại ở model khác. |  |
| 34 | `import_scenes` | Nhập scene |  |  | Nhập tệp đã lưu bằng Xuất scene, tạo scene mới và cập nhật camera của scene cùng tên. |  |
| 35 | `sk_image_igloo` | Image Igloo | photo_scene | native | Nhìn quanh từ vị trí của ảnh đã khớp, các ảnh hiện trên một vòm bao quanh. | lệnh gốc SketchUp |
| 36 | `sk_match_photo` | Match Photo |  | native | Khớp một ảnh mới với model bằng cách căn các thanh phối cảnh theo đường tụ của ảnh. | lệnh gốc SketchUp |
| 37 | `sk_edit_matched_photo` | Sửa ảnh đã khớp | photo_any |  | Sửa ảnh đã khớp của scene hiện tại, hoặc ảnh đã khớp đầu tiên trong model. | lệnh gốc SketchUp |
| 38 | `sk_zoom_to_photo` | Phóng vừa ảnh | photo_scene |  | Phóng khung nhìn vừa ảnh đã khớp của scene hiện tại. | lệnh gốc SketchUp |

## Tab Select (55 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `brush` | Cọ chọn |  |  | Chọn mọi thứ con trỏ quét qua khi kéo, có thể lọc theo loại vật. | có trong Công cụ |
| 2 | `nested` | Vật lồng |  |  | Chọn mặt hoặc cạnh bấm trúng ở cấp lồng bất kỳ và mở ngữ cảnh chứa mặt hay cạnh đó. Bấm chỗ trống để đóng mọi group, nhấn Esc để lùi ra một cấp. | có trong Công cụ |
| 3 | `random` | Ngẫu nhiên | two |  | Chọn ngẫu nhiên một tỉ lệ phần trăm của vùng chọn, xem trước rồi nhấn Enter. Nhận mặt, cạnh, group và mọi vật khác. Mặt giữ cạnh của nó, mỗi đường cong tính là một. | có trong Công cụ |
| 4 | `alternate` | Xen kẽ | two |  | Chọn xen kẽ vật trong vùng chọn dọc theo phương dài nhất, xem trước rồi nhấn Enter. | có trong Công cụ |
| 5 | `grow` | Mở rộng | any |  | Mở rộng vùng chọn thêm mặt và cạnh kề bên, giữ trọn tứ giác. | có trong Công cụ |
| 6 | `shrink` | Thu hẹp | any |  | Thu hẹp vùng chọn bằng cách bỏ mặt và cạnh ở viền, giữ trọn tứ giác. |  |
| 7 | `edge_loop` | Vòng cạnh |  |  | Chọn vòng cạnh trên lưới tứ giác đi qua cạnh bấm trúng. Có cạnh chọn sẵn thì lệnh mở rộng từ các cạnh đó rồi kết thúc. |  |
| 8 | `edge_ring` | Dải cạnh |  |  | Chọn dải cạnh trên lưới tứ giác ngang qua cạnh bấm trúng. Có cạnh chọn sẵn thì lệnh mở rộng từ các cạnh đó rồi kết thúc. |  |
| 9 | `edge_chain` | Chuỗi cạnh |  |  | Chọn chuỗi cạnh liền nhau từ cạnh bấm trúng tới chỗ rẽ nhánh hay chỗ gãy gắt kế tiếp. Có cạnh chọn sẵn thì lệnh mở rộng từ các cạnh đó rồi kết thúc. |  |
| 10 | `get_border` | Lấy viền |  |  | Chọn viền của các mặt đang chọn, tức cạnh chỉ chạm một trong các mặt đó. Chưa chọn gì thì lấy viền mọi mặt trong ngữ cảnh đang mở. |  |
| 11 | `get_inner` | Lấy cạnh trong |  |  | Chỉ chọn cạnh chung của từ 2 mặt đang chọn trở lên. |  |
| 12 | `get_faces` | Lấy mặt |  |  | Chọn mặt dính vào cạnh đang chọn. |  |
| 13 | `coplanar_faces` | Mặt đồng phẳng |  |  | Chọn mặt cùng mặt phẳng với mặt đang chọn và nối liền qua cạnh chung. |  |
| 14 | `parallel_faces` | Mặt song song |  |  | Chọn mọi mặt trong ngữ cảnh đang mở quay cùng hướng với mặt đang chọn. |  |
| 15 | `opposite_faces` | Mặt ngược hướng |  |  | Chọn mọi mặt trong ngữ cảnh đang mở quay ngược hướng với mặt đang chọn. |  |
| 16 | `select_horizontal_edges` | Cạnh ngang |  |  | Chọn cạnh ngang trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 17 | `select_vertical_edges` | Cạnh đứng |  |  | Chọn cạnh đứng trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 18 | `select_sloped_edges` | Cạnh nghiêng |  |  | Chọn cạnh nghiêng, kể cả cạnh chỉ hơi nghiêng, trong vùng chọn hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 19 | `select_horizontal_faces` | Mặt ngang |  |  | Chọn mặt ngang như sàn và trần trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 20 | `select_vertical_faces` | Mặt đứng |  |  | Chọn mặt đứng như tường trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 21 | `select_sloped_faces` | Mặt nghiêng |  |  | Chọn mặt nghiêng như mái trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 22 | `selection_sets` | Bộ chọn |  | sets | Lưu vùng chọn vào model, tên lần lượt Bộ 1, Bộ 2. Chọn một bộ trong danh sách để chọn lại. |  |
| 23 | `previous_selection` | Trước |  |  | Khôi phục vùng chọn trước đó trong lịch sử vùng chọn. |  |
| 24 | `next_selection` | Tiếp |  |  | Khôi phục vùng chọn kế tiếp trong lịch sử vùng chọn sau khi đã lùi lại. |  |
| 25 | `sk_invert_selection` | Đảo vùng chọn |  |  | Đảo vùng chọn trong ngữ cảnh đang mở, chọn mọi thứ chưa chọn. | lệnh gốc SketchUp |
| 26 | `sk_select_none` | Bỏ chọn |  |  | Bỏ chọn mọi thứ trong model. | lệnh gốc SketchUp |
| 27 | `keep_only_edges` | Chỉ giữ cạnh |  |  | Chỉ giữ cạnh trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 28 | `keep_only_soft_edges` | Chỉ giữ cạnh mềm |  |  | Chỉ giữ cạnh mềm trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 29 | `keep_only_smooth_edges` | Chỉ giữ cạnh mịn |  |  | Chỉ giữ cạnh mịn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 30 | `keep_only_curves` | Chỉ giữ đường cong |  |  | Chỉ giữ cạnh thuộc đường cong như cung, đường tròn, nét vẽ tay, đường cong đã hàn. Không giữ đa giác. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 31 | `keep_only_polygons` | Chỉ giữ đa giác |  |  | Chỉ giữ cạnh của đa giác vẽ bằng lệnh Đa giác, kín hay hở. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 32 | `keep_only_faces` | Chỉ giữ mặt |  |  | Chỉ giữ mặt trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 33 | `keep_only_soft_faces` | Chỉ giữ mặt mềm |  |  | Chỉ giữ mặt có ít nhất một cạnh mềm. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 34 | `keep_only_smooth_faces` | Chỉ giữ mặt mịn |  |  | Chỉ giữ mặt có ít nhất một cạnh mịn. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 35 | `keep_only_guides` | Chỉ giữ đường dựng |  |  | Chỉ giữ đường dựng và điểm dựng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 36 | `keep_only_guide_lines` | Chỉ giữ đường dựng thẳng |  |  | Chỉ giữ đường dựng thẳng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 37 | `keep_only_guide_points` | Chỉ giữ điểm dựng |  |  | Chỉ giữ điểm dựng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 38 | `keep_only_containers` | Chỉ giữ vật chứa |  |  | Chỉ giữ group và component trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 39 | `keep_only_groups` | Chỉ giữ group |  |  | Chỉ giữ group trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 40 | `keep_only_components` | Chỉ giữ component |  |  | Chỉ giữ bản sao component trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 41 | `keep_only_dimensions` | Chỉ giữ kích thước |  |  | Chỉ giữ kích thước trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 42 | `keep_only_linear_dimensions` | Chỉ giữ kích thước thẳng |  |  | Chỉ giữ kích thước thẳng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 43 | `keep_only_radial_dimensions` | Chỉ giữ kích thước bán kính |  |  | Chỉ giữ kích thước bán kính và đường kính trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 44 | `keep_only_text_labels` | Chỉ giữ nhãn chữ |  |  | Chỉ giữ nhãn chữ trong vùng chọn hiện tại, cả chữ có dẫn lẫn chữ trên màn hình. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. | có trong Công cụ |
| 45 | `keep_only_single_text` | Chỉ giữ chữ đơn |  |  | Chỉ giữ chữ không có nét dẫn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 46 | `keep_only_leader_text` | Chỉ giữ chữ có dẫn |  |  | Chỉ giữ chữ có nét dẫn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 47 | `keep_only_images` | Chỉ giữ ảnh |  |  | Chỉ giữ ảnh trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 48 | `keep_only_section_planes` | Chỉ giữ mặt cắt |  |  | Chỉ giữ mặt cắt trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 49 | `keep_only_hidden` | Chỉ giữ vật ẩn |  |  | Chỉ giữ vật ẩn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 50 | `same_material` | Cùng vật liệu |  |  | Chọn mọi mặt và vật dùng một trong các vật liệu của vùng chọn, tính cả hai phía của mặt. Chưa chọn gì thì bấm một vật để lấy thuộc tính làm mẫu. |  |
| 51 | `select_by_length` | Chọn theo chiều dài |  |  | Chọn cạnh theo chiều dài ngay khi gõ giá trị, trong các cạnh đang chọn, hay trong ngữ cảnh đang mở khi chưa chọn cạnh nào. |  |
| 52 | `same_shape` | Cùng hình |  |  | Chọn mọi group và component có cùng hình học với vùng chọn, kể cả khi khác định nghĩa, đã xoay hay đã lật, bỏ qua vật liệu, tag và cạnh mềm. Chưa chọn gì thì bấm một vật để lấy thuộc tính làm mẫu. | có trong Công cụ |
| 53 | `same_name` | Cùng tên |  |  | Chọn mọi group và component cùng tên với vật đang chọn hay với định nghĩa của vật đó, bỏ qua số đuôi. Chưa chọn gì thì bấm một vật để lấy thuộc tính làm mẫu. |  |
| 54 | `same_size` | Cùng kích thước |  |  | Chọn mọi group và component có cùng kích thước thật với vùng chọn, bất kể góc xoay. Chưa chọn gì thì bấm một vật để lấy thuộc tính làm mẫu. |  |
| 55 | `select_by_area` | Chọn theo diện tích |  |  | Chọn mặt theo diện tích ngay khi gõ giá trị, trong các mặt đang chọn, hay trong ngữ cảnh đang mở khi chưa chọn mặt nào. |  |

## Tab Draw (75 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `sk_line` | Đường thẳng |  | native | Vẽ cạnh thẳng giữa các điểm bấm và tạo mặt khi các cạnh khép thành vòng kín. | lệnh gốc SketchUp; có trong Công cụ |
| 2 | `normal_line` | Đường pháp tuyến |  | tool | Vẽ cạnh từ điểm bấm tới cạnh hay mặt dưới con trỏ, vuông góc với cạnh hay mặt đó. | có trong Công cụ |
| 3 | `surfaces_line` | Đường trên mặt |  |  | Vẽ đường bám theo mặt cong giữa 2 điểm bấm, chia các mặt bên dưới. |  |
| 4 | `sk_freehand` | Vẽ tay |  | native | Vẽ đường cong tự do bám theo con trỏ khi kéo chuột. | lệnh gốc SketchUp; có trong Công cụ |
| 5 | `smooth_freehand` | Vẽ tay mượt |  | tool | Vẽ tay một đường cong được làm mượt trong lúc kéo chuột, không còn răng cưa theo tay. Kết thúc ở điểm đầu thì đường khép lại thành mặt. Ngay sau khi vẽ, thanh trượt Độ mượt và Số đoạn chỉnh lại đường vừa vẽ. | có trong Công cụ |
| 6 | `surfaces_freehand` | Vẽ tay trên mặt |  |  | Vẽ tay một nét bám theo mặt cong bằng cách kéo chuột. |  |
| 7 | `multiline` | Đường song song |  | tool | Vẽ cùng lúc nhiều đường song song qua các điểm bấm, nằm giữa đường bấm hay lệch về một bên. Chỗ cắt hay chạm các đường song song khác thì nét tự nối thông nhau. |  |
| 8 | `offset_line` | Đường lệch |  | tool | Vẽ một đường lệch đều vào trong hay ra ngoài đường đi qua các điểm bấm. Đường khép kín thì tạo luôn mặt. | có trong Công cụ |
| 9 | `polyline` | Polyline |  |  | Vẽ polyline qua các điểm bấm theo mọi hướng trong không gian, bo hay vát mọi góc ngay khi đặt điểm, hàn thành một đường cong. | có trong Công cụ |
| 10 | `surfaces_polyline` | Polyline trên mặt |  |  | Vẽ polyline bám theo mặt cong, bấm từng điểm. |  |
| 11 | `sk_circle` | Đường tròn |  | native | Vẽ đường tròn kèm mặt từ tâm và bán kính. | lệnh gốc SketchUp; có trong Công cụ |
| 12 | `circle_3_point` | Đường tròn 3 điểm |  | tool | Vẽ đường tròn kèm mặt qua 3 điểm bấm. |  |
| 13 | `ellipse` | Elip |  |  | Vẽ elip kèm mặt từ tâm và 2 bán kính, hay nội tiếp một chữ nhật. |  |
| 14 | `sk_pie` | Hình quạt |  | native | Vẽ mặt hình quạt từ tâm, điểm bán kính và điểm cuối. | lệnh gốc SketchUp |
| 15 | `surfaces_circle` | Đường tròn trên mặt |  |  | Vẽ đường tròn bám theo mặt cong từ tâm và bán kính, hay qua 3 điểm. |  |
| 16 | `surfaces_ellipse` | Elip trên mặt |  |  | Vẽ elip bám theo mặt cong, nội tiếp khung kéo trên mặt đó. |  |
| 17 | `surfaces_pie` | Hình quạt trên mặt |  |  | Vẽ hình quạt trên mặt cong từ tâm, bán kính và góc quét đo dọc theo mặt, chia các mặt bên dưới. |  |
| 18 | `sk_rectangle` | Chữ nhật |  | native | Vẽ mặt chữ nhật hay hình vuông từ 2 góc đối diện. | lệnh gốc SketchUp; có trong Công cụ |
| 19 | `sk_rotated_rectangle` | Chữ nhật xoay |  | native | Vẽ chữ nhật xoay góc bất kỳ, đặt một cạnh trước rồi đặt chiều rộng. | lệnh gốc SketchUp |
| 20 | `rounded_rectangle` | Chữ nhật bo góc |  |  | Vẽ chữ nhật bo góc kèm mặt từ 2 góc hay từ tâm. | có trong Công cụ |
| 21 | `surfaces_rectangle` | Chữ nhật trên mặt |  |  | Vẽ chữ nhật quấn lên mặt cong, chia các mặt bên dưới. |  |
| 22 | `sk_polygon` | Đa giác |  | native | Vẽ đa giác đều kèm mặt từ tâm, bán kính và số cạnh. | lệnh gốc SketchUp; có trong Công cụ |
| 23 | `polygon_by_side` | Đa giác theo cạnh |  |  | Vẽ đa giác đều từ một cạnh hay từ tâm. | có trong Công cụ |
| 24 | `polygon_on_3_points` | Đa giác 3 điểm |  |  | Vẽ đa giác trên mặt phẳng đi qua 3 điểm bấm, không cần có mặt sẵn. |  |
| 25 | `polygon_on_plane` | Đa giác trên mặt phẳng |  |  | Vẽ đa giác, mọi điểm bấm luôn nằm trên mặt phẳng đặt theo một mặt hay 3 điểm. |  |
| 26 | `surfaces_polygon` | Đa giác trên mặt |  |  | Vẽ đa giác đều bám theo mặt cong từ tâm và bán kính. |  |
| 27 | `spinner` | Con quay |  | tool | Vẽ con quay, hình sao, sao la bàn, hoa hay sao cong kèm mặt từ tâm và một đỉnh. Tab đổi hình; thanh trượt chỉnh hình và chỉnh lại cả hình vừa vẽ. | có trong Công cụ |
| 28 | `woven_star` | Sao đan |  | tool | Vẽ sao từ các nét thẳng cắt nhau qua lòng sao, mỗi ô giữa các nét là một mặt, như sao năm cánh, sao sáu cánh. | có trong Công cụ |
| 29 | `sk_arc` | Cung |  | native | Vẽ cung từ tâm, điểm bán kính và điểm cuối. | lệnh gốc SketchUp; có trong Công cụ |
| 30 | `sk_arc_2_point` | Cung 2 điểm |  | native | Vẽ cung từ 2 điểm đầu mút và độ phồng. | lệnh gốc SketchUp |
| 31 | `sk_arc_3_point` | Cung 3 điểm |  | native | Vẽ cung đi qua 3 điểm bấm. | lệnh gốc SketchUp |
| 32 | `catenary` | Dây võng |  | tool | Vẽ dây võng từ 2 điểm bấm và độ võng. |  |
| 33 | `surfaces_arc` | Cung trên mặt |  |  | Vẽ cung bám theo mặt cong từ 2 điểm đầu mút và độ phồng, như Cung 2 điểm. |  |
| 34 | `helix` | Xoắn ốc |  |  | Vẽ group xoắn ốc trụ hay côn từ tâm, bán kính đầu và chiều cao. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 35 | `helix_on_path` | Xoắn ốc theo đường | edge |  | Vẽ xoắn ốc quanh mỗi đường dẫn, gom thành một group. Chọn cạnh đường dẫn trước hay bấm sau khi bật lệnh. Thông số vẫn sửa được trong Entity Info. |  |
| 36 | `bezier` | Bezier |  |  | Vẽ đường cong 3D mượt từ các điểm điều khiển: Bezier hút về phía các điểm, Spline đi qua mọi điểm, Bậc ba cho kéo tay nắm tiếp tuyến. Sửa lại sau bằng lệnh Chỉnh đường cong. | có trong Công cụ |
| 37 | `convert_to_bezier` | Đổi thành Bezier | edge |  | Đổi mỗi chuỗi cạnh nối liền, hở hay kín, thành một đường cong Bezier có tay nắm tiếp tuyến, bám theo hình cũ và giữ các góc nhọn. Sửa lại sau bằng lệnh Chỉnh đường cong. | có trong Công cụ |
| 38 | `modify_curve` | Chỉnh đường cong |  |  | Chỉnh đường cong vẽ bằng Bezier: bấm đường cong rồi dời, thêm hay xóa điểm, hoặc nhấn Delete để xóa cả đường. Với đường bậc ba, giữ Alt khi kéo tay nắm để dời riêng tay nắm đó. | có trong Công cụ |
| 39 | `surfaces_modify` | Chỉnh trên mặt |  |  | Chỉnh đường vẽ trên mặt cong: rê chuột lên đường rồi kéo, thêm hay bớt điểm. |  |
| 40 | `patch` | Vá mặt | edge |  | Vá mặt bên trong 3 hay 4 đường cong nối nhau, trong mọi ô của mạng đường cong, hay kín một lỗ hở. Rê chuột vào lỗ để thấy viền hở rồi bấm để vá. Mặt vá nối vào hình có sẵn; nhấn Ctrl để dựng thành vật mới. Chọn đường cong trước hay bấm sau khi bật lệnh; Alt+Enter chỉ dựng đường cong chạy ngang mặt vá. | có trong Công cụ |
| 41 | `loft` | Loft |  |  | Dựng mặt loft qua các tiết diện, kể cả khi số đỉnh khác nhau. Chọn tiết diện trước hay bấm lần lượt từng tiết diện; Alt+Enter chỉ dựng đường cong nối. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 42 | `loft_along_path` | Loft theo đường | two |  | Dựng loft giữa các tiết diện đặt dọc đường dẫn, chuyển dần từ tiết diện này sang tiết diện kế. Chọn đường dẫn và tiết diện trước hay bấm sau khi bật lệnh; Alt+Enter chỉ dựng đường cong nối. Thông số vẫn sửa được trong Entity Info. |  |
| 43 | `sweep_rails` | Quét theo ray | edge | tool | Quét một hay nhiều tiết diện giữa 2 đường ray, tiết diện giãn theo khoảng cách hai ray. Chọn 2 đường ray trước hay bấm sau khi bật lệnh. | có trong Công cụ |
| 44 | `rail_revolve` | Xoay theo ray | edge | tool | Xoay một tiết diện quanh tâm của đường ray, tiết diện co giãn để đầu của nó chạy theo ray, dựng các hình như chụp đèn, bình. Chọn ray trước hay bấm sau khi bật lệnh. | có trong Công cụ |
| 45 | `inflate` | Thổi phồng |  | tool | Thổi phồng lưới hở hay các vòng cạnh kín như gối hơi; độ phồng âm thì hút lõm vào, độ phồng 0 cho màng mượt như màng xà phòng. Nhấn Alt để phồng tròn, căng đầy tới cả phần hẹp. Mặt dựng trên vòng cạnh vẫn sửa được trong Entity Info. | có trong Công cụ |
| 46 | `tufted_inflate` | Thổi phồng chần nút |  | tool | Thổi phồng mặt phẳng giữa viền và các điểm ghim, như đệm chần nút hay vỏ mái trên cột. Bấm một mặt phẳng làm mặt bằng để bắt đầu. | có trong Công cụ |
| 47 | `multi_inflate` | Thổi phồng gợn sóng |  | tool | Thổi phồng lưới hở hay vòng cạnh kín thành sóng: mỗi lần bấm thêm một độ phồng ở tâm và đẩy các lần trước ra ngoài, xen dương âm thì thành gợn sóng. Mặt dựng trên vòng cạnh vẫn sửa được trong Entity Info. | có trong Công cụ |
| 48 | `hedra_star` | Đa diện sao |  | tool | Vẽ group đa diện sao: sao nhỏ dựng trên khối mười hai mặt hay sao lớn dựng trên khối hai mươi mặt. Thông số vẫn sửa được trong Entity Info. |  |
| 49 | `teapot` | Ấm trà |  | tool | Vẽ ấm trà kinh điển thành group gồm thân, nắp, quai và vòi, từ chỗ đặt và bán kính. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 50 | `shader` | Shader |  | tool | Vẽ quả cầu thử gồm vỏ khoét, lõi và đế thành các group riêng, để kiểm vật liệu, ánh sáng và tỉ lệ. Thông số vẫn sửa được trong Entity Info. |  |
| 51 | `cube` | Hình lập phương |  | tool | Vẽ group hình lập phương từ 2 góc và chiều cao. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 52 | `cube_3_point` | Lập phương 3 điểm |  | tool | Vẽ group hình lập phương từ 3 điểm đặt cạnh đáy và chiều sâu, rồi chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 53 | `diagonal_cube` | Lập phương đường chéo |  | tool | Vẽ group hình lập phương từ 2 góc đối diện bấm trong không gian 3D; góc nằm trên mặt phẳng đáy thì bước sau hỏi chiều cao. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 54 | `hedra_cube_octa` | Lập phương bát diện |  | tool | Vẽ group khối lập phương từ chỗ đặt hay tâm và bán kính. Biến dần sang khối bát diện, khối lập phương bát diện hay các dạng cụt trong Entity Info. |  |
| 55 | `cylinder` | Hình trụ |  | tool | Vẽ group hình trụ từ tâm đáy, bán kính và chiều cao. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 56 | `tube` | Trụ rỗng |  | tool | Vẽ group trụ rỗng từ tâm đáy, bán kính ngoài, bán kính trong và chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 57 | `capsule` | Viên nang |  | tool | Vẽ group viên nang hai đầu bán cầu từ tâm đáy, bán kính và chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 58 | `tank` | Bồn |  | tool | Vẽ group bồn hình trụ có nắp vòm từ tâm đáy, bán kính, chiều cao và chiều cao nắp. Thông số vẫn sửa được trong Entity Info. |  |
| 59 | `spindle` | Con suốt |  | tool | Vẽ group con suốt hình trụ có nắp hình nón từ tâm đáy, bán kính, chiều cao và chiều cao nắp. Thông số vẫn sửa được trong Entity Info. |  |
| 60 | `polygon_prism` | Lăng trụ đa giác |  | tool | Vẽ group lăng trụ đa giác đều từ tâm đáy, bán kính và chiều cao, có thể bo cạnh bên. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 61 | `triangular_prism` | Lăng trụ tam giác |  | tool | Vẽ group lăng trụ tam giác từ 3 điểm đáy hay 3 chiều dài cạnh gõ vào, rồi chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 62 | `sphere` | Hình cầu |  | tool | Vẽ group hình cầu từ chỗ đặt hay tâm và bán kính. Đổi sang geosphere Icosa hay Octa và sửa thông số khác trong Entity Info. | có trong Công cụ |
| 63 | `dome` | Vòm |  | tool | Vẽ group nửa cầu đáy phẳng từ tâm đáy và bán kính. Đổi sang vòm Icosa hay Octa và sửa thông số khác trong Entity Info. |  |
| 64 | `hedra_dodec_icos` | Dodeca Icosa |  | tool | Vẽ group khối mười hai mặt từ chỗ đặt hay tâm và bán kính. Biến dần sang khối hai mươi mặt hay các dạng cụt trong Entity Info. |  |
| 65 | `torus` | Hình xuyến |  | tool | Vẽ group hình xuyến từ tâm, bán kính vòng và bán kính ống. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 66 | `torus_knot` | Nút xuyến |  | tool | Vẽ group nút xuyến từ tâm, bán kính và bán kính ống. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 67 | `cone` | Hình nón |  | tool | Vẽ group hình nón từ tâm đáy, bán kính và chiều cao. Đặt bán kính đỉnh trong Entity Info để có nón cụt. | có trong Công cụ |
| 68 | `pyramid` | Hình chóp |  | tool | Vẽ group hình chóp từ đáy chữ nhật đặt bằng 2 góc hay 3 điểm, rồi chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 69 | `hedra_tetra` | Tứ diện |  | tool | Vẽ group tứ diện từ chỗ đặt hay tâm và bán kính. Biến dần sang khối đối ngẫu, khối bát diện hay các dạng cụt trong Entity Info. |  |
| 70 | `hedra_rhombic` | Đa diện thoi |  | tool | Vẽ group đa diện 12 hay 30 mặt hình thoi từ chỗ đặt hay tâm và bán kính. Thông số vẫn sửa được trong Entity Info. |  |
| 71 | `pipe` | Ống |  |  | Vẽ ống tròn, chữ nhật hay ruột gà. Ống thẳng đi qua các điểm bấm, uốn cong ở góc; ống mềm cong giữa 2 điểm bấm, đầu ống vuông góc với mặt được bấm. Tab đổi tiết diện, Alt chuyển giữa ống thẳng và ống mềm. Thông số vẫn sửa được trong Entity Info. | có trong Công cụ |
| 72 | `pipe_along_path` | Ống theo đường |  |  | Dựng ống tròn, chữ nhật hay ruột gà dọc theo cạnh hay đường cong được bấm, hoặc dọc các cạnh đang chọn. Tab đổi tiết diện. Thông số vẫn sửa được trong Entity Info. |  |
| 73 | `panels` | Tấm |  |  | Biến mặt được bấm thành group tấm dựng từ phía mặt trước, hoặc dựng tấm cho mọi mặt đang chọn ở mọi cấp lồng. Sửa chiều dày và khoảng lệch trong Entity Info. |  |
| 74 | `frames` | Khung |  |  | Dựng khung bên trong viền mặt được bấm, hoặc của mọi mặt đang chọn ở mọi cấp lồng. Thông số vẫn sửa được trong Entity Info. |  |
| 75 | `bars_from_edges` | Thanh từ cạnh |  |  | Dựng một thanh trên mỗi cạnh được bấm hay đang chọn, ghép xéo hay xén ở chỗ nối. Sửa kiểu, kích thước, góc xoay và vị trí trong Entity Info. | có trong Công cụ |

## Tab Tools (64 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `move` | Dời |  |  | Dời, xoay và co giãn vùng chọn bằng một gizmo: kéo trục, ô vuông ở góc hoặc tâm để dời, kéo chấm ở đầu trục để co giãn, giữ Alt rồi kéo cung để xoay. Kéo một vật để dời từ điểm nắm, giữ Alt khi đang dời để bỏ bắt điểm. | có trong Công cụ |
| 2 | `move_to_origin` | Dời về gốc tọa độ | any |  | Dời vùng chọn để tâm khung bao nằm đúng gốc tọa độ của trục vẽ. |  |
| 3 | `nudge` | Nhích |  |  | Nhích vùng chọn từng bước cố định theo trục vẽ bằng phím mũi tên. Bước bằng 0 thì nhích một điểm ảnh. |  |
| 4 | `arrange` | Sắp xếp | two |  | Sắp xếp group và component đã chọn thành hàng và cột với khe hở đều. Chế độ Trải phẳng xoay từng tấm cho chiều mỏng nhất theo trục đã chọn và gom tấm cùng vật liệu, chiều dày, như trải chi tiết để cắt; chế độ Giữ hướng không xoay vật. |  |
| 5 | `distribute` | Dàn đều | two |  | Dàn đều group và component dọc một trục, theo tổng chiều dài từ tâm vật đầu tới tâm vật cuối hoặc theo khe hở giữa hai vật kề nhau. Vật đầu tiên đứng yên, các vật khác dời ngay khi gõ. |  |
| 6 | `exploded_view` | Bung rời | any |  | Bung các phần bên trong một group theo X, Y và Z bằng thanh trượt, các phần dời ngay trên model. Thanh trượt vẫn nằm trong Entity Info của group. Kéo cả ba về 0 để lắp lại. | có trong Công cụ |
| 7 | `place_on_face` | Đặt lên mặt |  |  | Đặt vùng chọn, hoặc group hay component vừa bấm, lên mặt được bấm sau đó, xoay cho trục Z trùng pháp tuyến mặt. | đã đổi tên thành Place on Surface, đặt được lên mặt cong (2.0.0) |
| 8 | `place_by_brush` | Đặt bằng cọ |  |  | Đặt các bản sao ngẫu nhiên của vùng chọn theo nét cọ kéo trên mặt, mỗi bản đứng trên bề mặt. |  |
| 9 | `gravity` | Trọng lực |  |  | Thả group và component thẳng xuống mặt bên dưới, hoặc nâng lên tới khi chạm mặt bên trên, theo hình học thật. Có vùng chọn thì mỗi lần nhấn phím mũi tên xuống, lên đưa vật sang mặt kế tiếp bên dưới hoặc bên trên; không chọn gì thì bấm vật để thả, hoặc nhấn phím lên trước để nâng. |  |
| 10 | `geometry_gravity` | Trọng lực hình học |  |  | Thả đỉnh, cạnh và mặt trong ngữ cảnh đang mở thẳng xuống mặt bên dưới, hoặc nâng lên tới khi chạm mặt bên trên. Bấm đỉnh, cạnh hoặc mặt để chọn như với công cụ Select, hoặc chọn sẵn mặt, cạnh trước khi bật lệnh, rồi nhấn phím mũi tên xuống hoặc lên; mỗi lần nhấn đưa chúng sang mặt kế tiếp bên dưới hoặc bên trên. Mặt và cạnh liền nhau dời cùng nhau như một khối. |  |
| 11 | `mate_faces` | Áp mặt |  |  | Áp mặt vừa bấm của một vật sát vào mặt của vật khác, tự xoay khi cần. |  |
| 12 | `lattice_deform` | Biến dạng lưới |  | tool | Biến dạng group, component hoặc hình học bằng cách dời điểm của lưới 2 tới 4 điểm bao quanh vật, xem trước rồi nhấn Enter. |  |
| 13 | `spline_lattice` | Lưới spline |  | tool | Biến dạng group, component hoặc hình học bằng lưới tới 16 điểm mỗi trục, mỗi điểm chỉ uốn phần gần nó, để uốn cục bộ dọc vật dài. Dời các điểm rồi nhấn Enter để áp dụng. |  |
| 14 | `attractor_transform` | Biến đổi theo điểm hút | instance |  | Xoay, co giãn và dời từng vật cùng lúc theo mức thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong: đầu gần không đổi, đầu xa đổi đủ mức. Vật xoay quanh trục Z riêng, co giãn đều và dời theo trục Z của trục vẽ. | có trong Công cụ |
| 15 | `attractor_rotate` | Xoay theo điểm hút | instance |  | Xoay từng vật một góc thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 16 | `attractor_scale` | Co giãn theo điểm hút | instance |  | Co giãn từng vật theo hệ số thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 17 | `attractor_move` | Dời theo điểm hút | instance |  | Dời từng vật một khoảng thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 18 | `random_transform` | Biến đổi ngẫu nhiên | any |  | Xoay, co giãn và dời cùng lúc từng vật đã chọn theo lượng ngẫu nhiên, xoay và dời theo trục toàn cục hoặc trục cục bộ của từng vật. Mặt và cạnh liền nhau tính là một vật. Kết quả hiện ngay trên model, nhấn Enter để áp dụng. | có trong Công cụ |
| 19 | `random_rotate` | Xoay ngẫu nhiên | any |  | Xoay từng vật đã chọn các góc ngẫu nhiên quanh trục X, Y, Z riêng của vật, mỗi trục một khoảng góc riêng. Mặt và cạnh liền nhau tính là một vật, xoay theo trục model. Kết quả hiện ngay trên model, nhấn Enter để áp dụng. | có trong Công cụ |
| 20 | `random_scale` | Co giãn ngẫu nhiên | any |  | Co giãn từng vật đã chọn theo hệ số ngẫu nhiên trong giới hạn đã đặt, mỗi trục một khoảng riêng hoặc đều cả ba trục. Mặt và cạnh liền nhau tính là một vật. Kết quả hiện ngay trên model, nhấn Enter để áp dụng. | có trong Công cụ |
| 21 | `random_move` | Dời ngẫu nhiên | any |  | Dời từng vật đã chọn một khoảng ngẫu nhiên theo trục toàn cục hoặc trục cục bộ của từng vật. Mặt và cạnh liền nhau tính là một vật. Kết quả hiện ngay trên model, nhấn Enter để áp dụng. | có trong Công cụ |
| 22 | `align` | Căn |  |  | Căn vùng chọn bằng phím mũi tên: trái, phải, lên hoặc xuống theo màn hình, vật luôn dời dọc trục vẽ. | có trong Công cụ |
| 23 | `align_by_points` | Căn theo điểm | any |  | Căn vùng chọn bằng cách khớp 1 tới 3 điểm nguồn với điểm đích, có thể kèm co giãn. |  |
| 24 | `mirror` | Đối xứng |  |  | Đối xứng vùng chọn qua một mặt, qua mặt phẳng vuông góc với một cạnh, hoặc qua mặt phẳng đi qua một điểm: nhấn ở đó rồi kéo để đặt pháp tuyến. | có trong Công cụ |
| 25 | `mirror_3_points` | Đối xứng 3 điểm |  |  | Đối xứng vùng chọn qua mặt phẳng đi qua 3 điểm bấm, giữ hoặc thay bản gốc. | có trong Công cụ |
| 26 | `rotate` | Xoay |  |  | Xoay vùng chọn bằng phím mũi tên, mỗi lần nhấn đúng góc trong ô Measurements: Trái và Phải xoay quanh trục đứng, Lên và Xuống ngả ra xa hoặc về phía người nhìn. Giữ Ctrl để xoay bản chép. | có trong Công cụ; từ 2.0.4 xoay theo trục của vật, giữ Ctrl để xoay theo góc nhìn; Ctrl còn chép bản sao không: chưa xác minh |
| 27 | `reset_rotation` | Đặt lại góc xoay | instance |  | Đặt lại góc xoay của group và component theo trục của ngữ cảnh đang mở, giữ vị trí và tỉ lệ. |  |
| 28 | `scale` | Co giãn | instance |  | Co giãn group và component bằng gizmo, từng vật quanh tâm đáy riêng hoặc cả khối, hoặc kéo điểm neo trên hộp bao vùng chọn để giữ yên mặt đối diện. Giữ Ctrl để co giãn bản chép. | có trong Công cụ |
| 29 | `reset_scale` | Đặt lại tỉ lệ | instance |  | Đặt lại tỉ lệ của group và component về 1, giữ vị trí và góc xoay. |  |
| 30 | `stretch` | Kéo giãn |  |  | Kéo giãn hình bằng cách chỉ dời các đỉnh nằm trong khung quét, kể cả trong group ở mọi cấp lồng. Vật nằm trọn trong khung dời nguyên khối. Ngay sau khi kéo giãn, gõ khoảng cách mới để sửa. | có trong Công cụ |
| 31 | `taper` | Vuốt côn |  |  | Vuốt côn vật bằng cách kéo một núm trên khung bao để đổi cỡ riêng phía đó, mọi đỉnh ở giữa dời theo tỉ lệ. |  |
| 32 | `twist` | Xoắn |  |  | Xoắn vật quanh một trục, góc xoắn rải đều dọc chiều dài vật. | có trong Công cụ |
| 33 | `shear` | Xiên | any |  | Xiên vật để mặt trên trượt song song với đáy theo một góc hoặc một khoảng cách. | có trong Công cụ |
| 34 | `bend_to_arc` | Uốn cung |  |  | Uốn vật thẳng quanh một trục thành cung theo góc hoặc bán kính. Lệch con trỏ sang một bên để chọn chiều uốn. | có trong Công cụ |
| 35 | `bend_on_path` | Uốn theo đường |  |  | Uốn group hoặc component thẳng theo đường dẫn gồm các cạnh, giữ vật thẳng đứng trên đường dốc. Bấm một đường thẳng trước đường dẫn để chọn phần vật nằm lên đường dẫn. |  |
| 36 | `bend_to_surface` | Uốn theo mặt | any | tool | Uốn vật đã chọn từ một chữ nhật tham chiếu phẳng lên mặt cong lưới tứ giác để vật bám theo mặt: bấm chữ nhật rồi bấm mặt cong. | có trong Công cụ |
| 37 | `repeat_step` | Lặp bước |  |  | Lặp lại phần dời, xoay và co giãn giữa 2 bản sao vừa bấm của một group hoặc component N lần, hoặc chia thành N bước. |  |
| 38 | `copy_multiple` | Chép nhiều |  |  | Chép vùng chọn từ một điểm gốc tới nhiều điểm bấm. Không chọn gì thì chép group hoặc component vừa bấm, giữ nguyên định nghĩa, tag và vật liệu. | có trong Công cụ |
| 39 | `scatter` | Rải | face |  | Chép một group hoặc component lên các mặt đã chọn thành group sửa được sau trong Entity Info. Ngẫu nhiên rải bản sao cách nhau ít nhất một bước. Lưới xếp tới 3 vật mẫu xen kẽ thành các ô theo hàng có khe hở, xén theo viền mặt; Khít xếp sát theo đường bao thật của vật như lục giác hay gạch so le, với khe đều; Tùy chỉnh trong Entity Info cho đặt tay hai bước lặp. Chọn vật mẫu cùng các mặt, hoặc bấm vào vật mẫu sau. Ở Lưới và Khít, bấm góc, trung điểm hoặc tâm mặt để bắt đầu các ô từ đó, hoặc bấm gần một cạnh để căn theo cạnh đó. | có trong Công cụ |
| 40 | `grid_array` | Mảng lưới | any |  | Chép vùng chọn thành lưới 2D trên mặt phẳng XY của trục vẽ hoặc trên mặt vừa bấm, xem trước rồi nhấn Enter. Sau khi dựng, chọn mảng để đổi thông số trong Entity Info. | có trong Công cụ |
| 41 | `polar_array` | Mảng tròn | any |  | Chép vùng chọn quanh tâm vừa bấm, theo trọn vòng hoặc theo cung. Sau khi dựng, chọn mảng để đổi thông số trong Entity Info. | có trong Công cụ |
| 42 | `path_array` | Mảng theo đường | any |  | Chép một group hoặc component dọc từng chuỗi cạnh hay viền mặt đã chọn, theo bước cố định hoặc bước tối đa. Bấm vật cần chép, rồi bấm đầu hay góc của đường dẫn để bắt đầu từ đó. Sau khi dựng, chọn mảng để đổi thông số trong Entity Info. | có trong Công cụ |
| 43 | `copy_relative` | Chép tương đối |  |  | Chép một vật nguồn lên từng đích đã chọn, giữ vị trí tương đối với một vật tham chiếu. |  |
| 44 | `copy_to_instances` | Chép lên bản sao |  |  | Chép một vật nguồn lên mọi bản sao của component tham chiếu, giữ vị trí tương đối. | có trong Công cụ |
| 45 | `pattern_tile` | Ô lặp | face |  | Tạo ô lặp nhỏ nhất của một mặt đục lỗ thành component có chiều dày. |  |
| 46 | `pattern_guides` | Đường dựng ô lặp | face |  | Tạo đường dựng quanh ô lặp nhỏ nhất giữa các lỗ của một mặt. |  |
| 47 | `stamp_profile` | Hình dập |  | pbstamp | Hiện hình mẫu của Dập hình. Bấm để mở thư viện hình dập, chọn một hình kín rồi chỉnh kích thước, góc xoay, đối xứng; bấm đúp một hình để bắt đầu Dập hình. Hình lấy từ model cũng hiện ở đây. |  |
| 48 | `pick_stamp_profile` | Lấy hình dập |  |  | Lấy một mặt phẳng, hoặc đường viền phẳng lớn nhất của một group hay component, làm hình mẫu cho Dập hình và Dập mảng, đúng kích thước thật. Dùng vùng chọn, không thì bấm vào một mặt hay vật. |  |
| 49 | `stamp_shape` | Dập hình |  |  | Dập hình mẫu ở Hình dập lên mặt phẳng hoặc mặt cong theo một chiều sâu: số dương làm nổi, số âm làm chìm hoặc khoét thủng, 0 chỉ in viền. Bật Gom group thì hình dập nằm trong group riêng, mặt không bị cắt. Kích thước và góc xoay đặt trong thư viện Hình dập. | có trong Công cụ |
| 50 | `stamp_array` | Dập mảng |  |  | Dập lặp hình mẫu ở Hình dập lên mặt theo lưới thẳng hoặc so le, làm nổi, làm chìm hoặc chỉ in viền như Dập hình, bám theo mặt cong. Bật Gom group thì các hình nằm trong group mới, sửa kiểu xếp được trong Entity Info; tắt thì hình cắt vào mặt và sửa bằng Sửa dập. Bấm một mặt, hoặc chọn mặt rồi nhấn Enter. | có trong Công cụ |
| 51 | `create_stamp_profile` | Tạo hình dập |  |  | Lưu một mặt phẳng, hoặc đường viền phẳng lớn nhất của một group hay component, đúng kích thước thật thành hình dập mới trong thư mục Saved, hỏi tên rồi đặt làm hình mẫu cho Dập hình và Dập mảng. Dùng vùng chọn, không thì bấm vào một mặt hay vật. |  |
| 52 | `edit_stamp` | Sửa dập |  |  | Sửa lỗ, núm hoặc dấu in do Dập hình tạo, hoặc hình của Dập mảng. Bấm một dấu dập để gỡ ra rồi dập lại với cùng hình, giá trị và vị trí; bấm một Dập mảng để sửa hình hoặc đổi kiểu xếp trong Entity Info. Dấu dập có thêm nét vẽ bên trong thì không sửa được. |  |
| 53 | `replace_stamp` | Thay hình dập |  | tool | Thay hình của từng dấu dập bấm vào, kể cả trong group, bằng hình dập đang dùng, giữ nguyên vị trí, độ sâu và các thiết lập. Bấm một Dập mảng thì mảng được xếp lại bằng hình mới, giữ khe hở, lề và kiểu xếp. |  |
| 54 | `replace_all_stamps` | Thay hình dập hàng loạt |  | tool | Bấm một dấu dập hoặc Dập mảng: mọi dấu dập và Dập mảng cùng hình, cùng cỡ, kể cả trong group, nhận hình dập đang dùng, giữ nguyên vị trí, độ sâu và các thiết lập. Chọn vật trước thì chỉ dấu trong vùng chọn đổi. Dấu bị khóa hay đóng băng được bỏ qua. | có trong Công cụ |
| 55 | `profile` | Tiết diện |  | pbprofile | Hiện tiết diện đang dùng cùng điểm neo. Bấm để mở thư viện, chọn tiết diện rồi đặt kích thước, điểm neo và các thông số khác; bấm đúp một tiết diện để bắt đầu dựng. Đang chọn thanh tiết diện thì thay đổi áp cho các thanh đó. | có trong Công cụ |
| 56 | `pick_profile` | Lấy tiết diện |  |  | Lấy tiết diện của một thanh tiết diện, hoặc một mặt phẳng theo đúng kích thước thật, làm tiết diện đang dùng, kèm các thông số. Điểm bấm trên mặt thành điểm neo. Dùng thanh hay mặt đang chọn, không thì bấm vào một thanh hay mặt. | có trong Công cụ |
| 57 | `sweep_profile` | Quét tiết diện |  |  | Quét tiết diện đang dùng theo các điểm bấm của đường dẫn thành thanh, có xem trước trực tiếp. Sau khi quét, chọn thanh để sửa trong Entity Info hoặc bằng nút Tiết diện. | có trong Công cụ |
| 58 | `profile_along_path` | Tiết diện theo đường |  |  | Dựng ngay tiết diện đang dùng dọc các cạnh chọn sẵn, chưa chọn gì thì dọc chuỗi cạnh vừa bấm. | có trong Công cụ |
| 59 | `revolve` | Tiện |  |  | Tiện tiết diện đang dùng thành khối tròn xoay quanh trục qua điểm neo, rồi bấm để đặt khối. | có trong Công cụ |
| 60 | `create_profile` | Tạo tiết diện |  |  | Lưu một mặt phẳng, có thể có lỗ, hoặc tiết diện của một thanh thành tiết diện mới trong thư mục Saved, hỏi tên rồi đặt làm tiết diện đang dùng. Điểm bấm trên mặt thành điểm neo. Dùng mặt hay thanh đang chọn, không thì bấm vào một mặt hay thanh. |  |
| 61 | `edit_profile` | Sửa tiết diện |  |  | Mở tiết diện của thanh thành group phẳng ở đầu thanh rồi bật công cụ Line để sửa bằng công cụ vẽ của SketchUp; đóng group thì thanh và các thanh dựng cùng lúc với nó dựng lại theo hình mới. Tiết diện phải là một mặt phẳng, có thể có lỗ, hoặc một chuỗi cạnh hở. Dùng thanh đang chọn, không thì bấm vào một thanh. | có trong Công cụ |
| 62 | `edit_path` | Sửa đường dẫn |  |  | Mở đường dẫn của thanh, gồm cả các thanh cùng tiết diện nối đầu đuôi với nó, thành group gồm các cạnh rồi bật công cụ Line; đóng group thì các thanh dựng lại theo đường mới, giữ vật liệu, tag và tên. Đường dẫn phải là một chuỗi cạnh nối liền. Thanh có lỗ không đổi được đường dẫn. Dùng thanh đang chọn, không thì bấm vào một thanh. | có trong Công cụ |
| 63 | `replace_profile` | Thay tiết diện |  | tool | Thay tiết diện của từng thanh bấm vào, kể cả trong group, bằng tiết diện đang dùng cùng mọi thông số, giữ nguyên đường dẫn của thanh. |  |
| 64 | `replace_all_profiles` | Thay tiết diện hàng loạt |  | tool | Bấm một thanh: mọi thanh cùng tiết diện trong model, ở mọi cấp lồng, nhận tiết diện đang dùng cùng mọi thông số, giữ nguyên đường dẫn. Chọn vật trước thì chỉ thanh trong vùng chọn đổi. Thanh bị khóa hay đóng băng được bỏ qua. | có trong Công cụ |

## Tab Geometry (74 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `edit_vertices` | Sửa đỉnh |  |  | Dời, xoay và co giãn đỉnh bằng gizmo có vùng ảnh hưởng mềm cho hình hữu cơ. Xóa đỉnh vẫn giữ nguyên hình. | có trong Công cụ |
| 2 | `merge_vertices` | Gộp đỉnh |  |  | Gộp hai đỉnh được bấm thành một, tại đỉnh thứ hai hay tại trung điểm của chúng. |  |
| 3 | `round_coordinates` | Làm tròn tọa độ | any |  | Làm tròn tọa độ đỉnh về bội số gần nhất của một bước như 1 mm, xem trước rồi nhấn Enter. |  |
| 4 | `delete_vertex` | Xóa đỉnh |  |  | Xóa đỉnh được bấm, kể cả trong group, rồi nối các đỉnh kề để cạnh và mặt vẫn khép kín, hay xóa đỉnh cùng các cạnh nối vào đỉnh đó. | đã gộp vào Edit Vertices: chọn đỉnh rồi nhấn Delete (2.0.1) |
| 5 | `offset` | Offset |  |  | Offset mặt và cạnh như công cụ Offset của SketchUp, có nhiều vòng, nối góc và gom mặt chạm nhau thành một cụm, hay offset ra hai phía thành cạnh hoặc dải trong group. Nhấn đúp vào mặt hoặc chuỗi cạnh để offset lại đúng khoảng vừa dùng. | có trong Công cụ |
| 6 | `offset_single_edge` | Offset một cạnh |  |  | Offset cạnh được bấm ngang qua mặt chứa cạnh đó theo khoảng cách gõ vào, cắt gọn theo viền mặt. | có trong Công cụ |
| 7 | `offset_loop` | Offset vòng |  |  | Offset bản sao của vòng cạnh dưới con trỏ dọc theo dải tứ giác, theo khoảng cách kéo hay gõ vào. | có trong Công cụ |
| 8 | `surfaces_offset` | Offset trên mặt |  |  | Offset viền một vùng trên mặt cong vào trong hay ra ngoài, dọc theo mặt. Bấm mặt để lấy vùng chứa nó; viền gần con trỏ nhất được offset. Chọn cạnh trước khi bật lệnh thì chỉ offset các cạnh đó dọc theo mặt chứa chúng, về phía con trỏ. |  |
| 9 | `fillet_corner` | Bo góc |  |  | Bo góc giữa 2 cạnh, kể cả khi hai cạnh không chạm nhau, hay mọi góc của các mặt, ván hoặc chuỗi cạnh đã chọn cùng lúc. |  |
| 10 | `chamfer_corner` | Vát góc |  |  | Vát góc giữa 2 cạnh, kể cả khi hai cạnh không chạm nhau, hay mọi góc của các mặt, ván hoặc chuỗi cạnh đã chọn cùng lúc, theo 2 khoảng cách hoặc 1 khoảng cách và 1 góc. | có trong Công cụ |
| 11 | `extend_and_trim` | Kéo dài và xén |  |  | Kéo dài cạnh tới viền kế tiếp, hay xén cạnh giữa 2 giao điểm. Bấm lại đúng đầu cạnh đó để kéo dài tới viền sau. |  |
| 12 | `connect_edges` | Nối cạnh |  |  | Nối các cạnh đã chọn hay đã bấm của lưới tứ giác bằng vòng cạnh mới chạy ngang qua các tứ giác, xem trước rồi nhấn Enter. |  |
| 13 | `insert_loop` | Chèn vòng |  |  | Chèn vòng cạnh ngang qua lưới tứ giác tại cạnh dưới con trỏ, hay xóa một vòng. | từ 2.0.1 giữ Ctrl nối riêng các cạnh đã chọn, có Pinch |
| 14 | `purge_edges` | Dọn cạnh |  |  | Dọn cạnh rời và mọi cạnh giữa hai mặt đồng phẳng trong một bước, kể cả đường chéo của tứ giác phẳng. Áp cho vùng chọn, chưa chọn gì thì áp cho cả ngữ cảnh đang mở. |  |
| 15 | `purge_stray` | Dọn cạnh rời |  |  | Dọn cạnh không giáp mặt nào. |  |
| 16 | `purge_coplanar` | Dọn cạnh đồng phẳng |  |  | Dọn mọi cạnh nằm giữa hai mặt đồng phẳng, bất kể vật liệu. | có trong Công cụ |
| 17 | `purge_triangle` | Dọn tam giác |  |  | Dọn cạnh chéo chia tứ giác phẳng thành hai tam giác, để mỗi tứ giác trở lại thành một mặt. Áp cho vùng chọn, chưa chọn gì thì áp cho cả ngữ cảnh đang mở. | đã gộp hoặc thay vào Quadrangulate (1.7.4) |
| 18 | `doodle_edges` | Vẽ nguệch ngoạc | edge |  | Vẽ nguệch ngoạc cạnh thành mây, bụi cây, sóng, răng cưa, gai, giấy xé hay lông, xem trước rồi nhấn Enter. | có trong Công cụ |
| 19 | `revert_doodle` | Hoàn nguyên nét gốc | edge |  | Hoàn nguyên nét nguệch ngoạc về nét gốc, giữ mặt và vật liệu. | có trong Công cụ |
| 20 | `square_to_axes` | Nắn theo trục | edge |  | Nắn các cạnh đã chọn hơi lệch trục về đúng hướng X, Y hay Z. |  |
| 21 | `straighten_edges` | Nắn thẳng cạnh | edge |  | Nắn chuỗi cạnh gần thẳng thành một đường thẳng nối hai đầu. |  |
| 22 | `weld_edges` | Hàn cạnh | any |  | Hàn từng chuỗi cạnh liền nhau trong vùng chọn thành một đường cong, giữ nguyên mặt kề và vật liệu. Chọn group hoặc component để hàn mọi cạnh bên trong. |  |
| 23 | `weld_to_arcs` | Hàn thành cung | any |  | Đổi chuỗi cạnh nằm trên đường tròn thành cung, đường tròn hay đa giác thật có bán kính sửa được, rồi hàn các cạnh còn lại thành đường cong. Chọn group hoặc component để áp cho mọi cạnh bên trong. | có trong Công cụ |
| 24 | `rebuild_curves` | Dựng lại đường cong | edge |  | Dựng lại đường cong và chuỗi cạnh thành các đoạn đều theo số đoạn hay chiều dài đoạn, xem trước rồi nhấn Enter. | có trong Công cụ |
| 25 | `simplify_curves` | Rút gọn đường cong | edge |  | Rút gọn đường cong và chuỗi cạnh dày đỉnh theo góc hay dung sai, xem trước rồi nhấn Enter. | có trong Công cụ |
| 26 | `smooth_curves` | Làm mượt đường cong | edge |  | Làm mượt từng chuỗi cạnh gãy khúc thành spline nằm trong đường gốc hay đi qua các đỉnh của đường gốc, xem trước rồi nhấn Enter. Độ mượt làm phẳng nét vẽ tay lổn nhổn mà vẫn giữ hai đầu và diện tích bao quanh. Bấm một đỉnh để neo đường cong đi qua đỉnh đó, giữ lại góc khi làm mượt mạnh. | có trong Công cụ |
| 27 | `push_pull` | Đẩy kéo |  |  | Đẩy hay kéo mặt ở mọi cấp lồng, tự chọn cách theo thứ dưới con trỏ: mặt đơn đẩy như công cụ gốc và khoét thủng khi đẩy xuyên khối, mặt cong giữ liền các mặt, mặt cong rời làm dày thành solid, cạnh đùn thành dải. Nhấn đúp vào mặt hoặc nhấn Enter để đẩy lại đúng khoảng vừa dùng. | có trong Công cụ; từ 2.0.4 giữ Alt bấm hai điểm đặt hướng, Shift bật New Object |
| 28 | `vector_push_pull` | Đẩy kéo theo vectơ |  |  | Đẩy hay kéo mặt theo hướng đặt bằng hai cú bấm, vẫn giữ mặt liền với các mặt xung quanh. | từ 2.0.4 trang ghi Push Pull thay Vector; còn lệnh ni không: chưa xác minh |
| 29 | `round_push_pull` | Đẩy kéo bo tròn |  |  | Đẩy hay kéo một mặt cong mà vẫn giữ các mặt liền nhau, lấp khe ở các cạnh sắc bằng dải bo tròn. Nhấn Enter để đẩy mặt dưới con trỏ đúng khoảng vừa dùng. |  |
| 30 | `follow_push_pull` | Đẩy kéo bám cạnh |  |  | Đẩy hay kéo mặt, các góc mặt trượt dọc cạnh kề để phần vuốt côn và độ dốc chạy tiếp. Nhấn Enter để đẩy mặt dưới con trỏ đúng khoảng vừa dùng. |  |
| 31 | `thicken` | Làm dày |  |  | Làm dày mặt, kể cả mặt cong, thành group solid kín dày đều, hay khoét rỗng solid đã chọn thành vỏ hở ở các mặt được bấm, xem trước rồi nhấn Enter. | có trong Công cụ |
| 32 | `random_push_pull` | Đẩy kéo ngẫu nhiên |  |  | Đẩy hay kéo mỗi mặt đã chọn hay được bấm một khoảng ngẫu nhiên trong giới hạn đặt sẵn, xem trước rồi nhấn Enter. | có trong Công cụ |
| 33 | `roughen_faces` | Làm nhám mặt | any |  | Làm nhám các mặt đã chọn bằng cách chia nhỏ rồi dời đỉnh ngẫu nhiên, xem trước rồi nhấn Enter. | có trong Công cụ |
| 34 | `extrude_to_face` | Đùn tới mặt |  |  | Đùn mặt tới khi gặp một mặt đích, kể cả mặt nghiêng. Chọn hay bấm các mặt, kể cả mặt trong group, rồi bấm mặt đích. | có trong Công cụ |
| 35 | `step_push_pull` | Đẩy kéo bậc |  |  | Đẩy kéo các mặt theo thứ tự con trỏ đi qua, mỗi mặt xa hơn mặt trước một bước. | có trong Công cụ |
| 36 | `divide_grid` | Chia lưới |  |  | Chia mặt thành lưới theo cỡ ô hay số ô, cắt gọn theo viền mặt, hàng chạy ngang và cột chạy lên theo dốc. Rê chuột lên một cạnh để căn lưới theo cạnh đó, lên một góc hay trung điểm cạnh để bắt đầu lưới từ đó. Nhấn Home để bắt đầu lưới tại gốc trục vẽ. | có trong Công cụ |
| 37 | `quick_split` | Tách nhanh |  |  | Tách mặt dạng vành và dạng dải thành các mảnh đều, xem trước ngay khi rê chuột. |  |
| 38 | `split_by_uv` | Tách theo UV |  |  | Tách mặt được bấm, hay mọi mặt đã chọn cùng lúc, theo đường biên các ô texture thành gạch, ván hay tấm. |  |
| 39 | `split_by_material` | Tách theo vật liệu |  |  | Tách group được bấm, hay mọi group đã chọn cùng lúc, thành các group riêng, mỗi vật liệu mặt một group. |  |
| 40 | `triangulate` | Chia tam giác | face |  | Chia tam giác các mặt đã chọn, giữ vật liệu và texture. Giữ Ctrl khi bấm để làm mềm đường chéo. |  |
| 41 | `make_faces` | Tạo mặt |  |  | Tạo mọi mặt có thể từ các cạnh đã chọn, bên trong group và component đã chọn ở mọi cấp lồng, hay trong ngữ cảnh đang mở khi chưa chọn gì. Vòng bốn cạnh bị vênh thành hai tam giác trông như một tứ giác. | có trong Công cụ |
| 42 | `create_boundary_face` | Tạo mặt viền |  |  | Tạo mặt từ viền kín nhỏ nhất bao quanh điểm được bấm, kể cả chỗ các cạnh chồng nhau. Đã chọn cạnh hay group thì chỉ vùng chọn được tính làm viền. | đã gộp hoặc thay vào Fill Gap (1.9.2) |
| 43 | `flip_faces_out` | Lật mặt ra ngoài |  |  | Lật mặt để mọi solid quay mặt trước ra ngoài, ở mọi cấp lồng. |  |
| 44 | `flip_back_faces` | Lật mặt sau |  |  | Lật mọi mặt đang quay mặt sau về phía camera. |  |
| 45 | `purge_faces` | Dọn mặt |  |  | Dọn mặt kẹt bên trong solid, mặt có viền hở và mặt rời trong một bước, cùng các cạnh chỉ thuộc các mặt đó. Áp cho vùng chọn, chưa chọn gì thì áp cho cả ngữ cảnh đang mở. |  |
| 46 | `delete_inner_faces` | Xóa mặt trong |  |  | Xóa mặt kẹt bên trong solid, cùng các cạnh chỉ thuộc các mặt đó. |  |
| 47 | `delete_open_faces` | Xóa mặt hở |  |  | Xóa mặt có viền hở, lặp lại tới khi chỉ còn các vỏ kín, cùng các cạnh chỉ thuộc các mặt đó. |  |
| 48 | `delete_stray_faces` | Xóa mặt rời |  |  | Xóa mặt rời không chạm mặt nào khác, kèm cạnh của mặt đó. |  |
| 49 | `delete_all_faces` | Xóa mọi mặt |  |  | Xóa mọi mặt trong vùng chọn hay ngữ cảnh đang mở, giữ lại cạnh. |  |
| 50 | `smooth` | Làm mềm | any | tool | Làm mềm cạnh có hai mặt gập không quá góc đã đặt và làm cứng cạnh gắt hơn, ở mọi cấp lồng, hiện ngay trên model khi kéo thanh trượt Góc. Bấm một cạnh hay mặt để đổi giữa mềm và cứng. | có trong Công cụ |
| 51 | `smooth_quads` | Làm mềm tứ giác | any | tool | Làm mềm đường chéo của các cặp tam giác phẳng để lưới tam giác trông như tứ giác, xem trước rồi nhấn Enter. | đã gộp hoặc thay vào Quadrangulate (1.7.4) |
| 52 | `soften_coplanar` | Làm mềm đồng phẳng | any |  | Làm mềm mọi cạnh cứng giữa hai mặt đồng phẳng ở mọi cấp lồng, để nguyên các cạnh khác. |  |
| 53 | `harden_borders` | Làm cứng viền | any |  | Làm cứng mọi cạnh mềm giữa hai vật liệu khác nhau ở mọi cấp lồng, để nguyên các cạnh khác. |  |
| 54 | `project` | Chiếu | any |  | Chiếu vùng chọn theo ba chế độ: Lên mặt phẳng chép vùng chọn lên mặt phẳng của mặt được bấm hay của 3 điểm, Lên bề mặt in cạnh lên mặt hay group được bấm, Thành 2D vẽ nét phẳng nhìn từ một hướng nhìn chuẩn. |  |
| 55 | `flatten` | Ép phẳng | any |  | Ép phẳng vùng chọn về giá trị X, Y hay Z của điểm được bấm hay số gõ vào, rồi dựng lại mặt. |  |
| 56 | `reduce_model` | Giảm lưới model |  |  | Giảm lưới các vật đã chọn trong khung xem trước 3D, mỗi vật một mức giảm. | có trong Công cụ; đã đổi tên thành Optimize Model (1.8.6) |
| 57 | `subdivide_mesh` | Chia nhỏ lưới | instance |  | Chia nhỏ lưới tứ giác của các group đã chọn thành mặt cong mịn có nếp gấp sắc, xem trước rồi nhấn Enter. Cấp vẫn sửa được trong Entity Info, đặt Làm mịn là Tắt để hiện lồng điều khiển rồi sửa. | có trong Công cụ |
| 58 | `symmetry` | Đối xứng lưới | instance | tool | Giữ một nửa group hay component đã chọn rồi lật gương qua mặt phẳng X, Y hay Z, hàn đường nối. Kéo mặt phẳng hay gõ độ lệch để dời; trục, độ lệch, cắt và hàn vẫn sửa được trong Entity Info, đặt Đối xứng là Tắt để hiện nửa gốc rồi sửa. | có trong Công cụ; từ 1.9.6 giữ Alt thì đặt mặt phẳng bằng 3 điểm rồi chọn phía |
| 59 | `check_solid` | Kiểm tra solid |  |  | Kiểm tra vì sao các group đã chọn không phải solid, đánh số từng lỗi trên khung nhìn theo màu của loại lỗi. Bấm một số để sửa lỗi đó, hay để phóng tới chỗ lỗi khi không tự sửa được. Nhấn Enter để sửa tất cả. |  |
| 60 | `relax_mesh` | Làm đều lưới | any | tool | Làm đều lưới đã chọn bằng cách dàn đều khoảng cách giữa các đỉnh, giữ nguyên viền, xem trước rồi nhấn Enter. |  |
| 61 | `smooth_mesh` | Làm mượt lưới | any | tool | Làm mượt chỗ gồ ghề, nhấp nhô của lưới đã chọn, giữ nguyên viền, xem trước rồi nhấn Enter. | có trong Công cụ |
| 62 | `joint` | Mối nối |  |  | Nối thanh bằng mối ghép xéo hay ghép đối đầu tại góc, hoặc kéo dài hay xén đầu gần của thanh tới mặt được bấm. Chọn thanh trước để nối cùng lúc mọi góc giữa các thanh. |  |
| 63 | `split_into_bars` | Tách thành thanh |  |  | Tách khung kín hay thanh gấp thành các thanh thẳng rời tại các góc, cắt xéo hay cắt đối đầu cho thanh dài hoặc thanh ngắn chạy suốt. Chọn nhiều vật trước rồi nhấn Enter để tách tất cả cùng lúc. |  |
| 64 | `slice` | Cắt lớp |  |  | Kẻ giao tuyến của một mặt phẳng lên các mặt, group và component, tách vật thành hai phần, hay tạo group mặt cắt. Đặt mặt phẳng bằng 2 điểm, 3 điểm hay một mặt, cạnh, đường dựng, trục hoặc mặt cắt. Chưa chọn gì thì lệnh áp cho vật dưới chuột. | có trong Công cụ |
| 65 | `slice_evenly` | Cắt lớp đều | any |  | Cắt lớp các vật đã chọn thành các phần bằng nhau hay theo bước cố định. Chế độ Tấm dựng lại solid thành các tấm cùng độ dày có vách đứng; phần dư chia đều vào các khe, giảm Số tấm để khe rộng hơn, đặt Khe thì phần dư chia đều hai đầu. Bấm một mặt để cắt theo pháp tuyến của nó, hoặc dùng phím mũi tên để chọn trục; giữ Alt để chọn mặt khác. | có trong Công cụ |
| 66 | `sculpt_mesh` | Nặn lưới |  | tool | Nặn lưới bằng cách kéo cọ trên mặt để đẩy, kéo, làm mượt, ép phẳng hay nắm kéo đỉnh. | có trong Công cụ |
| 67 | `round_edges` | Bo cạnh |  |  | Bo hay vát cạnh solid, lấp góc giao 3 cạnh bằng mảng cong trơn khi bo, hoặc soi cạnh bằng mũi Chỉ lõm, Bo tròn, Ogee hay Bậc. Bấm cạnh, giữ Shift để bấm mặt, hoặc chọn group hay component trước để áp cho mọi cạnh sắc. | có trong Công cụ; đã đổi tên thành Round Corner (1.9.1) |
| 68 | `unroll_faces` | Trải phẳng mặt | face |  | Trải phẳng các mặt liền nhau, giữ đúng chiều dài cạnh. Giữ Ctrl khi bấm để chỉ giữ đường viền cho cắt laser hay CNC. | có trong Công cụ |
| 69 | `union` | Hợp khối | instance | tool | Hợp các solid thành một, gộp phần chồng nhau và dọn đường nối đồng phẳng, giữ vật liệu, texture và cạnh mềm. Áp được cả cho solid lồng trong một vật. Chưa chọn gì thì bấm các solid rồi nhấn Enter. |  |
| 70 | `subtract` | Trừ khối |  | tool | Trừ solid bằng một solid khác, solid cắt bị xóa và mặt ở vết cắt nhận vật liệu của nó. Bấm solid cần cắt, hay Ctrl+bấm nhiều solid, rồi bấm solid cắt. |  |
| 71 | `intersect` | Giao khối | two | tool | Giao các solid đã chọn, chỉ giữ phần thể tích chung của mọi solid. Chưa chọn gì thì bấm các solid rồi nhấn Enter. | có trong Công cụ |
| 72 | `trim` | Xén khối |  | tool | Xén như lệnh Trừ khối nhưng giữ lại solid cắt. Bấm solid cần xén, hay Ctrl+bấm nhiều solid, rồi bấm solid dùng để xén. |  |
| 73 | `split_solids` | Tách khối |  | tool | Tách hai solid chồng nhau thành ba phần gồm solid đầu trừ solid sau, solid sau trừ solid đầu và phần chồng nhau thành group mới. Bấm solid thứ nhất rồi bấm solid thứ hai. |  |
| 74 | `outer_shell` | Vỏ ngoài | instance | tool | Hợp các solid đã chọn, hay các solid lồng trong một vật, thành một vỏ và xóa mọi thứ nằm kín bên trong như hốc rỗng và phần khuất. Chưa chọn gì thì bấm các solid rồi nhấn Enter. |  |

## Tab Component (53 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `sk_make_group` | Tạo group |  |  | Tạo group từ vùng chọn. | lệnh gốc SketchUp |
| 2 | `group_from_edges` | Group từ cạnh | edge |  | Biến mỗi cạnh đã chọn thành một group riêng tại chỗ, cả curve thành một group. Cạnh còn làm biên của mặt được chép để mặt vẫn còn. | có trong Công cụ |
| 3 | `group_from_faces` | Group từ mặt | face |  | Biến mỗi mặt đã chọn thành một group riêng tại chỗ. Tag và vật liệu của mặt chuyển lên group, cạnh chỉ thuộc các mặt đã chọn bị xóa. | có trong Công cụ |
| 4 | `group_from_cluster` | Group từ cụm |  |  | Gom từng cụm cạnh và mặt liền nhau trong vùng chọn hoặc ngữ cảnh đang mở thành group. |  |
| 5 | `group_from_component` | Group từ component |  |  | Đổi component đã chọn thành group, giữ vị trí, vật liệu, tag và tên. Chưa chọn component thì bấm từng component. |  |
| 6 | `group_from_nested` | Group từ vật lồng |  |  | Phá vùng chọn ở mọi cấp lồng rồi gom lại từng cụm hình liền thành group. | có trong Công cụ |
| 7 | `explode` | Phá | instance |  | Phá group, component và ảnh đã chọn một cấp, giống lệnh Explode của SketchUp, rồi chọn sẵn phần bên trong vừa phá ra. | có trong Công cụ |
| 8 | `explode_inside` | Phá bên trong | instance |  | Phá mọi group và component lồng bên trong vùng chọn, giữ lại vỏ ngoài. |  |
| 9 | `explode_deep` | Phá sâu | instance |  | Phá group và component đã chọn ở mọi cấp lồng. |  |
| 10 | `make_unique` | Tách riêng |  |  | Tách riêng từng bản sao đã chọn thành định nghĩa riêng. | có trong Công cụ |
| 11 | `make_unique_deep` | Tách riêng sâu |  |  | Tách riêng các bản sao đã chọn ở mọi cấp lồng. | có trong Công cụ |
| 12 | `sk_make_component` | Tạo component |  |  | Tạo component từ vùng chọn sau khi đặt tên và tùy chọn trong bảng. | lệnh gốc SketchUp |
| 13 | `component_from_points` | Component từ điểm | any |  | Đặt bản sao của group hoặc component đã chọn lên mỗi điểm dựng đã chọn, theo tâm đáy khung bao. Group làm mẫu thành component. |  |
| 14 | `component_from_edges` | Component từ cạnh | any |  | Đặt bản sao của group hoặc component đã chọn dọc theo mỗi cạnh đã chọn, kéo giãn theo chiều dài nhất của nó cho bằng chiều dài cạnh. Mặt kề cạnh trong vùng chọn quyết định hướng bản sao, group làm mẫu thành component. |  |
| 15 | `component_from_faces` | Component từ mặt | any |  | Biến mỗi mặt đã chọn thành một component, mặt giống nhau dùng chung định nghĩa. Chọn thêm một group hoặc component thì mỗi mặt nhận một bản sao của nó kéo giãn phủ kín mặt. Mặt gốc bị xóa, group làm mẫu thành component. |  |
| 16 | `component_from_group` | Component từ group |  |  | Đổi group đã chọn thành component. Chưa chọn group thì bấm từng group. |  |
| 17 | `component_from_similar` | Component từ vật giống |  |  | Gộp các vật giống hệt nhau thành một định nghĩa dùng chung, kể cả bản đã xoay hoặc lấy đối xứng. Chưa chọn gì thì làm trên ngữ cảnh đang mở. |  |
| 18 | `replace_component` | Thay |  |  | Thay vùng chọn bằng bản sao của vật nguồn đã bấm, giữ vị trí, góc xoay, tag và vật liệu. Group khớp theo tâm đáy khung bao, component khớp theo gốc tọa độ. | có trong Công cụ |
| 19 | `replace_all_instances` | Thay mọi bản sao |  |  | Thay mọi bản sao của định nghĩa đích bằng định nghĩa của vật mẫu đã bấm. |  |
| 20 | `clean` | Làm sạch | instance |  | Làm sạch group và component đã chọn trong một bước: dọn các group vỏ chứa không có hình học riêng, rồi chốt tỉ lệ và phần lật vào định nghĩa. |  |
| 21 | `purge_containers` | Dọn vỏ chứa | instance |  | Phá các group vỏ chứa không có hình học riêng, giữ lại mọi group và component bên trong. |  |
| 22 | `bake_transform` | Chốt biến đổi | instance |  | Chốt tỉ lệ và phần lật của group và component đã chọn vào định nghĩa, giữ nguyên kích thước và hình dạng, để danh sách cắt và tệp xuất CNC đọc đúng. |  |
| 23 | `move_to_group` | Dời vào group | any |  | Dời vùng chọn vào group hoặc component đã bấm ở bất kỳ cấp lồng nào, giữ nguyên vị trí. Đích có thể là một vật trong vùng chọn. |  |
| 24 | `move_out` | Dời ra | any |  | Dời vùng chọn ra khỏi group đang mở sang ngữ cảnh cha, giữ nguyên vị trí. |  |
| 25 | `copy_out` | Chép ra | any |  | Chép vùng chọn từ group đang mở ra ngữ cảnh cha, giữ nguyên vị trí. |  |
| 26 | `merge_groups` | Gộp group |  |  | Gộp group và component đã chọn vào vật lớn nhất, giữ tên, trục và thuộc tính của vật đó. Chưa chọn gì thì bấm các vật cần gộp. |  |
| 27 | `move_to_root` | Dời ra ngoài cùng | any |  | Dời vùng chọn ra khỏi mọi group đang mở về cấp ngoài cùng, giữ nguyên vị trí. |  |
| 28 | `detach_to_group` | Tách thành group | any |  | Tách vùng chọn khỏi group đang mở ra ngữ cảnh cha thành một group mới. |  |
| 29 | `set_axes` | Đặt trục |  |  | Đặt trục cho group và component đã chọn như công cụ Axes của SketchUp. Bấm gốc tọa độ, trục X rồi trục Y. Hình học giữ nguyên chỗ. | có trong Công cụ |
| 30 | `auto_axes` | Tự đặt trục | instance |  | Tự đặt trục cho từng group hoặc component đã chọn theo mặt lớn nhất của nó. Z theo pháp tuyến mặt, X theo cạnh dài nhất của mặt. | có trong Công cụ |
| 31 | `set_origin` | Đặt gốc |  |  | Đặt gốc tọa độ của group và component đã chọn tại điểm bấm mà không dời hình học. |  |
| 32 | `middle_center_origin` | Gốc ở tâm giữa | instance |  | Đặt gốc tọa độ của từng group hoặc component đã chọn tại tâm khung bao. |  |
| 33 | `bottom_center_origin` | Gốc ở tâm đáy | instance |  | Đặt gốc tọa độ của từng group hoặc component đã chọn tại tâm đáy. |  |
| 34 | `current_model_origin` | Gốc ở gốc model | instance |  | Dời gốc tọa độ của group và component đã chọn về gốc tọa độ model mà không dời hình học. |  |
| 35 | `reset_all` | Đặt lại tất cả | instance |  | Đặt lại trục của group và component đã chọn theo trục model và dời gốc tọa độ về góc dưới bên trái, không dời hình học. |  |
| 36 | `copy_axes` | Chép trục | instance |  | Chép trục của group hoặc component đã chọn để dán lên vật khác. | đã gộp hoặc thay vào Match Axes (1.7.4) |
| 37 | `paste_axes` | Dán trục | instance |  | Dán trục đã chép lên group và component đã chọn mà không dời hình học. | đã gộp hoặc thay vào Match Axes (1.7.4) |
| 38 | `reset_component_axes` | Đặt lại trục | instance |  | Đặt lại trục của group và component đã chọn theo trục model, giữ gốc tọa độ và hình học. |  |
| 39 | `copy_origin` | Chép gốc | instance |  | Chép gốc tọa độ của group hoặc component đã chọn để dán lên vật khác. | đã gộp hoặc thay vào Match Origin (1.7.4) |
| 40 | `paste_origin` | Dán gốc | instance |  | Dán gốc tọa độ đã chép lên group và component đã chọn mà không dời hình học. | đã gộp hoặc thay vào Match Origin (1.7.4) |
| 41 | `reset_origin` | Đặt lại gốc | instance |  | Đặt lại gốc tọa độ của group và component đã chọn về góc dưới bên trái khung bao, giữ hướng trục và hình học. |  |
| 42 | `sk_interact` | Tương tác |  |  | Tương tác với component động, bấm để chạy hành vi như mở cửa hay đổi màu. | lệnh gốc SketchUp |
| 43 | `sk_component_options` | Tùy chọn component |  |  | Mở tùy chọn của component động đã chọn để đổi thiết lập. | lệnh gốc SketchUp |
| 44 | `sk_component_attributes` | Thuộc tính component |  |  | Mở thuộc tính của component động đã chọn để khai báo hành vi và công thức. | lệnh gốc SketchUp |
| 45 | `explode_dynamic_components` | Phá component động |  |  | Phá mọi component trong vùng chọn thành group thường, chưa chọn gì thì phá trong ngữ cảnh đang mở. Xóa phần ẩn, chốt tỉ lệ và đặt lại trục. |  |
| 46 | `create_bounding_box` | Tạo khung bao |  |  | Tạo khối hộp solid trùng khung bao của từng vật đã chọn, theo trục riêng của vật. |  |
| 47 | `create_bounding_edges` | Tạo cạnh khung bao | any |  | Tạo 12 cạnh khung bao của từng vật đã chọn. |  |
| 48 | `proxy` | Proxy |  | state | Đổi component đã chọn thành hộp nhẹ, hoặc trả về hình thật khi component đã là hộp. | có trong Công cụ |
| 49 | `show_all_proxies` | Hiện mọi proxy |  |  | Đổi mọi component có proxy sang hộp nhẹ. |  |
| 50 | `restore_all_proxies` | Khôi phục mọi proxy |  |  | Khôi phục mọi proxy về hình thật. |  |
| 51 | `face_camera` | Quay về camera | any | state | Bật tắt Always Face Camera cho component đã chọn, đổi group và hình học rời thành component trước. | có trong Công cụ |
| 52 | `scale_handles` | Núm co giãn |  |  | Hiện mọi núm co giãn trên group và component đã chọn hoặc đã bấm. Bấm một núm để hiện hoặc ẩn mọi núm cùng loại, núm ẩn thì khóa co giãn theo hướng đó. |  |
| 53 | `simple_handles` | Núm đơn giản | instance |  | Ẩn núm co giãn chéo và núm góc của component đã chọn, chỉ giữ núm X, Y và Z. |  |

## Tab Material (48 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `create_material` | Tạo vật liệu |  |  | Tạo vật liệu mới theo màu đã chọn, đặt làm vật liệu hiện hành rồi bật Paint Deep. | có trong Công cụ |
| 2 | `create_material_from_clipboard` | Tạo vật liệu từ bảng tạm |  |  | Tạo vật liệu từ ảnh hay tệp ảnh đã chép vào bảng tạm rồi bật Paint Deep với vật liệu đầu tiên. |  |
| 3 | `replace_material` | Thay |  |  | Thay một vật liệu bằng vật liệu khác trong vùng chọn hoặc cả model, ở mọi cấp lồng. Bấm mặt có vật liệu cần thay, rồi bấm mặt có vật liệu mới. | có trong Công cụ |
| 4 | `isolate_material` | Cô lập vật liệu | any | state | Chỉ hiện vật và mặt dùng vật liệu của vùng chọn. Chế độ Một mặt cô lập vật liệu của mặt đã bấm, kể cả mặt trong group đang đóng. Chạy lại khi đang chọn vật bất kỳ để hiện lại mọi thứ. | có trong Công cụ |
| 5 | `purge_material` | Dọn vật liệu |  |  | Dọn vật liệu không còn dùng trong model. |  |
| 6 | `remove_material` | Gỡ vật liệu |  |  | Gỡ vật liệu của mặt đã bấm khỏi model. Mọi thứ tô vật liệu này trở về vật liệu mặc định. |  |
| 7 | `merge` | Gộp |  |  | Gộp vật liệu giống hệt nhau thành một, xem lại trong danh sách trước khi gộp. | có trong Công cụ |
| 8 | `sk_paint_bucket` | Tô |  | native | Tô vật liệu đang dùng lên mặt và vật được bấm, giữ Alt để lấy mẫu vật liệu. | lệnh gốc SketchUp |
| 9 | `paint_deep` | Tô sâu |  |  | Tô mọi mặt bên trong group hoặc component đã bấm ở mọi cấp lồng, hoặc tô mặt, cạnh đã bấm. Chế độ Một mặt chỉ tô đúng mặt đã bấm, kể cả mặt trong group đang đóng. Dùng cùng phím như Paint Bucket. | có trong Công cụ |
| 10 | `bake_paint` | Chốt vật liệu | instance |  | Chốt vật liệu của group và component đã chọn vào mặt chưa tô bên trong. |  |
| 11 | `unbake_paint` | Bỏ chốt vật liệu | instance |  | Trả vật liệu đã chốt vào mặt về group và component đã chọn, các mặt đó trở lại không tô. | có trong Công cụ |
| 12 | `unpaint` | Bỏ vật liệu | any |  | Bỏ vật liệu riêng của vật đã chọn, giữ nguyên mọi thứ bên trong. | có trong Công cụ |
| 13 | `unpaint_deep` | Bỏ sâu | any |  | Bỏ vật liệu khỏi mặt, cạnh, group và component trong vùng chọn ở mọi cấp lồng. |  |
| 14 | `unpaint_faces` | Bỏ ở mặt | any |  | Bỏ vật liệu của mặt và cạnh trong vùng chọn ở mọi cấp lồng, giữ vật liệu của group. |  |
| 15 | `unpaint_groups` | Bỏ ở group | instance |  | Bỏ vật liệu của group và component trong vùng chọn ở mọi cấp lồng, giữ vật liệu của mặt. |  |
| 16 | `unpaint_back_faces` | Bỏ ở mặt sau | any |  | Bỏ vật liệu mặt sau trong vùng chọn ở mọi cấp lồng, giữ vật liệu mặt trước. |  |
| 17 | `reverse_faces` | Đảo mặt | any |  | Đảo mặt trước ra sau, kể cả mặt bên trong group và component đã chọn ở mọi cấp lồng. | có trong Công cụ |
| 18 | `fix_reversed_faces` | Sửa mặt bị đảo | any |  | Sửa mặt chỉ tô ở mặt sau, đưa vật liệu sang mặt trước mà vẻ ngoài không đổi. |  |
| 19 | `random_paint` | Tô ngẫu nhiên | any |  | Tô từng mặt, group và component đã chọn bằng một vật liệu chọn ngẫu nhiên trong các vật liệu dùng gần nhất, từ 2 tới 6 vật liệu chỉnh bằng thanh trượt. Kết quả hiện ngay trên model, nhấn Enter để áp dụng. | có trong Công cụ |
| 20 | `random_shade` | Tô sắc ngẫu nhiên | any |  | Tô từng mặt, group và component đã chọn bằng một sắc độ ngẫu nhiên của chính vật liệu đó, giữ texture gốc, chỉ lệch nhẹ tông màu, độ bão hòa và độ sáng, xem trước rồi nhấn Enter. | có trong Công cụ |
| 21 | `edit_texture` | Sửa texture |  |  | Sửa texture của mặt đã bấm trong một bảng: độ sáng, tương phản, màu, độ nét, làm liền mạch và xóa vết. Ảnh gốc được giữ nên về sau vẫn sửa lại hoặc đặt lại được. |  |
| 22 | `edit_texture_with` | Sửa texture bằng ứng dụng khác |  |  | Mở texture của mặt đã bấm thành tệp ảnh trong ứng dụng được chọn. Mỗi lần lưu ảnh ở đó, texture trong model tự cập nhật. |  |
| 23 | `resize_textures` | Đổi cỡ texture |  |  | Giảm cỡ ảnh texture quá lớn mà không đổi kích thước texture trong model, có giữ bản sao lưu để khôi phục. |  |
| 24 | `export_textures` | Xuất texture |  |  | Xuất mọi ảnh texture của model ra một thư mục để chỉnh sửa. |  |
| 25 | `import_textures` | Nhập texture |  |  | Nhập ảnh texture đã sửa từ thư mục xuất, giữ kích thước texture trong model. |  |
| 26 | `checker_map` | Ô bàn cờ | any | state | Tạm thay vật liệu của vật đã chọn bằng ô bàn cờ để kiểm tra cách chiếu texture, bấm lần nữa để trả lại. Tệp đã lưu vẫn giữ vật liệu gốc. |  |
| 27 | `adjust_texture` | Chỉnh texture |  |  | Dời, xoay và co giãn texture của mặt dưới con trỏ hoặc của vùng chọn bằng núm trên khung nhìn. Giữ Alt rồi bấm một điểm để đặt gốc texture, hoặc bấm một cạnh để căn texture theo cạnh đó. | có trong Công cụ |
| 28 | `fit_texture` | Đặt vừa texture |  |  | Kéo giãn một ô ảnh texture cho khít từng mặt đã chọn, hoặc mặt đã bấm khi chưa chọn mặt nào. | có trong Công cụ |
| 29 | `reset_uv` | Đặt lại UV | any |  | Đặt lại UV của texture trên mặt đã chọn về mặc định, ở mọi cấp lồng. | có trong Công cụ |
| 30 | `shuffle_texture` | Xáo texture | any |  | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo cả hai hướng. | có trong Công cụ |
| 31 | `shuffle_texture_u` | Xáo texture U | any |  | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo chiều rộng ảnh. |  |
| 32 | `shuffle_texture_v` | Xáo texture V | any |  | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo chiều cao ảnh. |  |
| 33 | `rotate_texture` | Xoay texture | any |  | Xoay texture trên mặt đã chọn bằng cách kéo vòng tròn quanh tâm vùng chọn. |  |
| 34 | `rotate_texture_45` | Xoay texture 45 | any |  | Xoay texture 45 độ ngược chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 35 | `rotate_texture_n45` | Xoay texture -45 | any |  | Xoay texture 45 độ theo chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 36 | `rotate_texture_90` | Xoay texture 90 | any |  | Xoay texture 90 độ ngược chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 37 | `rotate_texture_n90` | Xoay texture -90 | any |  | Xoay texture 90 độ theo chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 38 | `align_texture` | Căn texture | any |  | Căn cạnh dài của texture theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. | có trong Công cụ; đã đổi tên thành Along Longest Edges (1.8.8) |
| 39 | `align_texture_along_width` | Căn texture theo chiều rộng | any |  | Căn texture để chiều rộng chạy theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. |  |
| 40 | `align_texture_along_height` | Căn texture theo chiều cao | any |  | Căn texture để chiều cao chạy theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. |  |
| 41 | `object_mapping` | Texture theo vật | any |  | Chiếu texture kiểu hộp, trụ hay cầu lên từng vật đã chọn, tự chọn theo hình dáng của vật, đúng kích thước thật. | có trong Công cụ |
| 42 | `box_mapping` | Texture hộp | any |  | Chiếu texture theo kiểu hộp lên mọi mặt của vật đã chọn, đúng kích thước thật, theo hướng xoay của từng vật. |  |
| 43 | `cylinder_mapping` | Texture trụ | any |  | Chiếu texture theo kiểu trụ quanh trục của từng vật đã chọn, tự tìm trục, đúng kích thước thật và không lộ đường nối quanh vật kín. |  |
| 44 | `sphere_mapping` | Texture cầu | any |  | Chiếu texture theo kiểu cầu quanh vật đã chọn. | có trong Công cụ |
| 45 | `planar_mapping` | Texture phẳng |  |  | Chiếu texture lên mặt đã chọn từ mặt phẳng đã bấm, từ camera hoặc theo một trục. Chưa chọn gì thì bấm thẳng vào mặt cần chiếu. Đặt vừa kéo giãn một ô ảnh phủ trọn cả vùng. |  |
| 46 | `surface_mapping` | Texture mặt cong |  |  | Trải texture lên mặt cong từ mặt đã bấm, liền mạch và không bị kéo giãn. Chọn mặt trước để giới hạn vùng trải. |  |
| 47 | `quad_mapping` | Texture lưới |  |  | Trải texture theo hàng và cột của lưới tứ giác như vòm hay loft. Bấm gần một cạnh để texture bắt đầu dọc theo cạnh đó, từ đầu cạnh gần con trỏ; lưới khép vòng thì đường nối nằm trên đường lưới qua đầu cạnh đó. Ctrl đổi giữa lặp theo cỡ thật, một ảnh phủ cả lưới và mỗi ô một ảnh. Chọn mặt trước để giới hạn vùng trải. | có trong Công cụ |
| 48 | `path_mapping` | Texture theo đường |  |  | Trải texture dọc theo đường dẫn trên mặt bất kỳ, như đường đi, lòng suối hay viền bồn hoa trên địa hình. Bấm đường dẫn gần đầu muốn bắt đầu rồi bấm một mặt; chọn sẵn mặt và đường dẫn thì trải ngay. Ctrl đặt vừa một ảnh theo bề ngang. | có trong Công cụ |

## Tab Architecture (45 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `wall` | Tường |  |  | Vẽ tường có chiều dày theo các điểm bấm như công cụ Line, nối góc chữ L và chữ T. | có trong Công cụ |
| 2 | `walls_from_edges` | Tường từ cạnh | any |  | Dựng tường solid từ các cạnh chọn sẵn hay dọc viền các mặt sàn chọn sẵn, nối góc chữ L, T và X. |  |
| 3 | `door` | Cửa đi |  | tool | Đặt cửa đi tham số: rê chuột lên tường rồi bấm để khoét ô cửa. Mọi tùy chọn sửa được trong Entity Info. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. | có trong Công cụ |
| 4 | `door_from_face` | Cửa đi từ mặt |  |  | Dựng cửa đi không thanh dưới, lấp kín mặt ô cửa chọn sẵn hay bấm vào, kể cả mặt trong group đang đóng. Rê vào ô đã khoét xuyên tường thì bấm một lần là có cửa đi vừa ô. Cửa chữ nhật sửa được trong Entity Info như Cửa đi. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. | có trong Công cụ |
| 5 | `window` | Cửa sổ |  | tool | Đặt cửa sổ tham số: rê chuột lên tường rồi bấm để khoét ô cửa. Mọi tùy chọn sửa được trong Entity Info. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. | có trong Công cụ |
| 6 | `window_from_face` | Cửa sổ từ mặt |  |  | Dựng khung, cánh và kính cửa sổ lấp kín mặt ô cửa chọn sẵn hay bấm vào, kể cả mặt trong group đang đóng. Rê vào ô đã khoét xuyên tường thì bấm một lần là có cửa sổ vừa ô. Cửa sổ chữ nhật sửa được trong Entity Info như Cửa sổ. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. | có trong Công cụ |
| 7 | `glazing_from_faces` | Vách kính từ mặt | face |  | Biến các mặt đang chọn thành vách kính: mỗi cạnh thành một thanh đố, mỗi mặt thành một tấm kính, trên mặt phẳng, mặt gấp hay mặt cong, kể cả mặt trong group. Mặt gốc được thay bằng vách kính. Thông số sửa được trong Entity Info. |  |
| 8 | `opening` | Ô cửa |  |  | Khoét ô cửa trống hình chữ nhật, vòm, tròn hay tùy chỉnh trên tường: rê chuột lên tường rồi bấm để khoét. Nhấn Tab để đổi hình. | có trong Công cụ |
| 9 | `opening_from_face` | Ô cửa từ mặt |  |  | Khoét ô cửa xuyên tường đúng hình từng mặt chọn sẵn, không kèm cửa đi hay cửa sổ, rồi xóa mặt đó. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. |  |
| 10 | `recut_opening` | Khoét lại ô cửa |  |  | Khoét hay khoét lại ô cửa của cửa đi, cửa sổ hay tường chọn sẵn và lấp lỗ do cửa đã xóa để lại. Chưa chọn gì thì cập nhật mọi ô cửa trong model. |  |
| 11 | `open_leaf` | Mở cánh |  |  | Mở cánh cửa hay cánh tủ quanh cạnh bản lề gần con trỏ nhất và nhớ vị trí lúc đóng. | có trong Công cụ |
| 12 | `close_leaves` | Đóng cánh |  |  | Đóng cánh chọn sẵn và cánh của cửa chọn sẵn về vị trí đóng đã nhớ. Chưa chọn gì thì đóng mọi cánh trong model. |  |
| 13 | `place_in_wall` | Đặt vào tường |  |  | Đặt component cửa đi hay cửa sổ lên mặt tường và khoét xuyên tường phía sau. Chọn component trước, hoặc bật lệnh rồi bấm vào component. Tường nằm trong component dùng nhiều lần thì phải mở component đó trước. | có trong Công cụ |
| 14 | `move_opening` | Dời ô cửa |  |  | Dời cửa đi, cửa sổ hay ô cửa trống dọc tường, lấp lỗ cũ và khoét lỗ mới ở chỗ đặt. Cửa đi trượt dọc sàn. | có trong Công cụ |
| 15 | `delete_opening` | Xóa ô cửa |  |  | Xóa cửa đi, cửa sổ hay ô cửa trống và lấp tường ở chỗ cũ. Cửa chọn sẵn xóa ngay, chưa chọn gì thì bấm từng cửa hay ô cửa. |  |
| 16 | `roof` | Mái |  |  | Dựng mái thường, Mansard hay châu Á trên một mặt nằm ngang. Bấm cạnh của mái thường để thành đầu hồi. Kiểu, độ dốc, phần vươn và chiều dày sửa được trong Entity Info. | có trong Công cụ |
| 17 | `roof_frame` | Khung mái | face |  | Dựng xà gồ, kèo chéo và sống nóc, cầu phong, li tô trên mặt mái chọn sẵn, cắt gọn ở nóc và khe mái. Bật tắt từng lớp và chỉnh cỡ trên thẻ thanh trượt rồi nhấn Enter. Từng lớp sửa được trong Entity Info. | có trong Công cụ |
| 18 | `ceiling` | Trần |  |  | Tạo trần phẳng, giật cấp hay trần thả ở chiều cao đặt sẵn, bên trong tường bao quanh điểm bấm. Kiểu và kích thước sửa được trong Entity Info. |  |
| 19 | `floor` | Sàn |  |  | Tạo sàn bên trong tường bao quanh điểm bấm. Vị trí, chiều dày, lùi mép và khoảng lệch sửa được trong Entity Info. | có trong Công cụ |
| 20 | `stair` | Cầu thang |  | tool | Dựng cầu thang thẳng, chữ L, chữ U hay xoắn bằng cách bấm điểm đầu, hướng, phía rẽ và chiều cao tầng, hay tâm, bán kính và chiều cao tầng với cầu thang xoắn. Thông số sửa được trong Entity Info. | có trong Công cụ |
| 21 | `stair_from_faces` | Cầu thang từ mặt |  |  | Dựng vế thang và chiếu nghỉ từ các mặt nằm ngang chọn sẵn hay bấm vào. Bấm một cạnh đầu mút để cầu thang bắt đầu ở đó, bấm lại mặt đã thêm để đổi giữa vế thang và chiếu nghỉ. | có trong Công cụ |
| 22 | `ramp` | Ram dốc |  |  | Dựng ram dốc thẳng hay cong, dạng mặt hay khối nêm đặc, từ một mặt nằm ngang. Bấm cạnh viền của mặt để đặt phía thấp, hay cạnh nằm trong mặt để đặt đường tâm. |  |
| 23 | `column` | Cột |  | tool | Vẽ cột như Hình lập phương, bằng cách bấm tâm đáy, chiều rộng đáy vuông và chiều cao. Chọn cột vuông, tròn, thép H hay thức cổ điển ở hàng Kiểu trong Entity Info, kích thước cũng sửa ở đó. | có trong Công cụ |
| 24 | `column_from_grid` | Cột từ lưới | any | tool | Đặt cột vuông tại mỗi giao điểm của đường dựng hay cạnh trên cùng một mặt phẳng, chọn sẵn hay bấm vào. Bấm một cột để bỏ hay thêm lại, chỉnh kích thước trên thẻ thanh trượt rồi nhấn Enter. Các cột dùng chung một component và sửa được trong Entity Info. | có trong Công cụ |
| 25 | `beam` | Dầm |  | tool | Vẽ dầm giữa 2 điểm bấm, treo dưới đường nối, tiết diện chữ nhật hay chữ I. Tiết diện và kích thước sửa được trong Entity Info. | có trong Công cụ |
| 26 | `beam_along_path` | Dầm theo đường |  | tool | Dựng một dầm liền treo dưới các cạnh hay đường cong chọn sẵn, hoặc dưới cả chuỗi cạnh liền với cạnh bấm vào, kể cả trong group. Dầm luôn đứng thẳng trên đoạn dốc và đoạn cong, tiết diện và kích thước sửa được trong Entity Info. | có trong Công cụ |
| 27 | `beam_from_grid` | Dầm từ lưới |  | tool | Dựng lưới dầm từ các cạnh hay đường dựng cắt nhau rồi gộp thành một khối solid, cạnh bị chia ở chỗ giao nối lại thành dầm nguyên, đường dựng chạy giữa hai giao điểm ngoài cùng. Chọn các đường trước, hoặc bấm từng đường rồi nhấn Enter. Tiết diện và kích thước sửa được trong Entity Info. | có trong Công cụ |
| 28 | `footing` | Móng |  | tool | Đặt móng dưới cột, xoay theo cột và lấy cỡ theo chân cột: rê chuột lên cột, group hay component cột, hoặc hình rời có dáng cột rồi bấm. Chọn cột trước để đặt móng dưới mọi cột cùng lúc. Kiểu móng, đáy, phần chìa và cọc sửa được trong Entity Info. | có trong Công cụ |
| 29 | `strip_footing` | Móng băng |  | tool | Dựng một móng băng liền, mặt trên nằm trên các cạnh hay đường cong chọn sẵn, hoặc trên cả chuỗi cạnh liền với cạnh bấm vào, kể cả trong group. Tiết diện chữ nhật, giật cấp hay vát và kích thước sửa được trong Entity Info. | có trong Công cụ |
| 30 | `assembly` | Assembly |  | fintile | Hiện assembly đang dùng. Bấm để mở thư viện có ảnh xem trước và đặt chiều cao, khoảng lệch, bước; bấm đúp một assembly để bắt đầu Dựng assembly. Đang chọn assembly thì chọn mẫu khác sẽ dựng lại chúng theo cùng đường dẫn, thông số cũng áp cho chúng. | có trong Công cụ |
| 31 | `pick_assembly` | Lấy assembly |  |  | Lấy một assembly đã dựng trong model làm assembly đang dùng, kèm chiều cao, khoảng lệch và bước. Dùng assembly đang chọn, không thì bấm vào một assembly. |  |
| 32 | `build_assembly` | Dựng assembly |  |  | Dựng assembly đang dùng theo các điểm bấm, với chiều cao, khoảng lệch và bước đặt trong thư viện: thanh ngang chạy theo đường dẫn, trụ rải dọc đường, phần chèn lấp khoảng giữa hai trụ. Sau khi dựng, chọn assembly để sửa trong Entity Info. | có trong Công cụ |
| 33 | `assembly_along_path` | Assembly theo đường |  |  | Dựng assembly đang dùng dọc các cạnh hoặc đường cong chọn sẵn, mỗi đường liền một assembly. Chưa chọn gì thì bấm một cạnh hay đường cong, lệnh dùng cả chuỗi cạnh liền. |  |
| 34 | `create_assembly` | Tạo assembly |  |  | Dựng assembly mới từ một khoang mẫu trong cửa sổ có ba tab Tiết diện, Component, Phần chèn: thêm các phần từ model hay tiết diện đang dùng rồi chỉnh, khung xem 3D trong cửa sổ hiện kết quả theo từng lần chỉnh. Đang chọn sẵn một đoạn mẫu thì đoạn đó thành khoang mẫu ngay. Lưu đặt vào thư mục Saved và làm assembly đang dùng. | có trong Công cụ |
| 35 | `edit_assembly` | Sửa assembly |  |  | Sửa assembly ngay tại chỗ trong cùng cửa sổ với Tạo assembly: khoang đầu thành khoang mẫu, phần còn lại chạy theo đường dẫn của nó. Áp dụng dựng lại trong một bước hoàn tác. Dùng assembly đang chọn, không thì bấm vào một assembly. | có trong Công cụ |
| 36 | `replace_assembly` | Thay assembly |  | tool | Thay từng assembly bấm vào, kể cả trong group, bằng assembly đang dùng, dựng lại theo cùng đường dẫn với chiều cao, khoảng lệch và bước đặt trong thư viện. |  |
| 37 | `replace_all_assemblies` | Thay assembly hàng loạt |  | tool | Bấm một assembly: mọi assembly dựng giống hệt trong model, ở mọi cấp lồng, được dựng lại bằng assembly đang dùng theo đường dẫn của chính nó, với chiều cao, khoảng lệch và bước đặt trong thư viện. Chọn vật trước thì chỉ assembly trong vùng chọn đổi. Assembly bị khóa hay đóng băng được bỏ qua. | có trong Công cụ |
| 38 | `finish` | Hoàn thiện |  | fintile | Hiện lớp hoàn thiện đang dùng, bấm để mở thư viện mặt dựng, mẫu lát sàn, ngói và tôn. Bấm đúp một mẫu để dựng, hay bấm một mẫu để áp cho các lớp cùng loại đang chọn. | có trong Công cụ |
| 39 | `pick_finish` | Lấy hoàn thiện |  |  | Lấy mặt dựng đã dựng hay lớp đã lát làm lớp hoàn thiện đang dùng, kèm loại và thông số. Lấy ngay lớp đang chọn, không thì bấm vào lớp cần lấy. |  |
| 40 | `build_finish` | Dựng hoàn thiện |  |  | Dựng lớp hoàn thiện đang dùng trên mặt chọn sẵn hay bấm vào: mặt dựng, mẫu lát sàn có mạch thật, ngói hay tôn sóng. Shift chọn cả bề mặt; trên bề mặt cong theo một hướng như tường cong, mặt dựng và lớp lát uốn theo mặt cong. Thông số sửa được trong Entity Info hay bằng Sửa hoàn thiện. | có trong Công cụ |
| 41 | `build_finish_from_points` | Dựng hoàn thiện từ điểm |  | tool | Dựng lớp hoàn thiện đang dùng trên đường bao bấm từng góc thay cho mặt: các góc nằm trên một mặt phẳng, không thêm mặt nào vào model. Thông số sửa được trong Entity Info hay bằng Sửa hoàn thiện. | có trong Công cụ |
| 42 | `create_finish` | Tạo hoàn thiện |  |  | Lưu hình đang chọn thành lớp hoàn thiện mới cùng loại với lớp đang dùng, vào Mặt dựng riêng hay Hoàn thiện riêng: một mặt phẳng thành tiết diện thanh hay hình lỗ, các mặt vẽ thành một ô lặp thành mẫu lát sàn, một bước sóng vẽ bằng cạnh thành biên dạng ngói hay tôn. Lớp mới thành lớp hoàn thiện đang dùng. |  |
| 43 | `edit_finish` | Sửa hoàn thiện |  | tool | Sửa mặt dựng đã dựng bằng chính công cụ của nó: bỏ hay trả đố vách kính, gộp ô, lật phía, đổi chiều lam, dầm hay đổi kích thước. Lớp sàn, ngói hay tôn thì mở thông số trong Entity Info. Dùng lớp đang chọn, không thì bấm vào lớp cần sửa. |  |
| 44 | `replace_finish` | Thay hoàn thiện |  | tool | Thay từng mặt dựng hay lớp lát bấm vào, kể cả trong group, bằng lớp hoàn thiện đang dùng, giữ nguyên mặt đỡ. Lớp sàn, ngói hay tôn chỉ đổi sang lớp cùng loại. |  |
| 45 | `replace_all_finishes` | Thay hoàn thiện hàng loạt |  | tool | Bấm một mặt dựng hay lớp lát: mọi mặt dựng, lớp lát cùng mẫu và cùng thông số trong model, ở mọi cấp lồng, nhận lớp hoàn thiện đang dùng, giữ nguyên mặt đỡ. Lớp sàn, ngói hay tôn chỉ đổi sang lớp cùng loại. Chọn vật trước thì chỉ vật trong vùng chọn đổi. Vật bị khóa hay đóng băng được bỏ qua. | có trong Công cụ |

## Tab Annotate (37 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `guide_2_point` | Đường dựng 2 điểm |  |  | Vẽ đường dựng hữu hạn giữa 2 điểm bấm với kiểu nét đứt đã chọn. | có trong Công cụ; đã đổi tên thành Guide Line (1.8.0) |
| 2 | `intersection_point` | Điểm giao |  |  | Đặt điểm dựng tại chỗ cạnh đã chọn cắt nhau hay gặp nhau khi kéo dài, và tại chỗ cạnh xuyên mặt. Cạnh chưa chạm tới điểm giao có thêm đường dựng nối tới điểm đó. | có trong Công cụ; đã đổi tên thành Cross Point (1.9.5) |
| 3 | `vertex_points` | Điểm tại đỉnh |  |  | Đặt điểm dựng tại mọi đỉnh của cạnh, mặt và vật lồng đã chọn, đỉnh trùng chỉ đặt một điểm. |  |
| 4 | `origin_point` | Điểm gốc tọa độ |  |  | Đặt một điểm dựng tại gốc tọa độ của từng group hoặc component đã chọn. |  |
| 5 | `offset_point` | Điểm lệch |  | tool | Đặt điểm dựng cách điểm tham chiếu theo khoảng dọc và khoảng vuông góc đã gõ, trên một mặt hoặc mặt đất. Rê chuột lên một mặt trước cú bấm đầu để đặt điểm trong mặt phẳng của mặt đó. | có trong Công cụ |
| 6 | `divide_with_points` | Chia bằng điểm |  |  | Chia cạnh bằng điểm dựng mà không tách cạnh, theo số đoạn hoặc theo bước. |  |
| 7 | `edges_to_guides` | Cạnh thành đường dựng |  |  | Đổi cạnh đã chọn thành đường dựng, có thể giữ cạnh và thêm điểm dựng tại đỉnh. | đã gộp hoặc thay vào Convert (1.7.3) [SL] |
| 8 | `guides_to_edges` | Đường dựng thành cạnh |  |  | Đổi đường dựng đã chọn thành cạnh và nối điểm dựng đã chọn thành polyline. | đã gộp hoặc thay vào Convert (1.7.3) [SL] |
| 9 | `face_normal_guide` | Đường pháp tuyến mặt |  |  | Đặt một điểm dựng và một đường dựng pháp tuyến tại trọng tâm thật của từng mặt đã chọn. |  |
| 10 | `box_center_point` | Điểm tâm khung bao |  |  | Đặt một điểm dựng tại tâm khung bao của từng vật đã chọn. | đã gộp hoặc thay vào Center Point (1.7.3) |
| 11 | `arc_center_point` | Điểm tâm cung |  |  | Đặt điểm dựng tại tâm cung và đường tròn đã chọn, kể cả cung đã phá, và báo bán kính. | đã gộp hoặc thay vào Center Point (1.7.3) |
| 12 | `face_center_point` | Điểm tâm mặt |  |  | Đặt điểm dựng tại trọng tâm diện tích của từng mặt đã chọn. Chưa chọn gì thì bấm một mặt, kể cả mặt trong group đang đóng. | đã gộp hoặc thay vào Center Point (1.7.3) |
| 13 | `quick_measure` | Đo nhanh |  |  | Đo kích thước, cung, khe hở, bước mảng và ô cửa của vật dưới con trỏ mà không cần chọn. | có trong Công cụ; đã gộp hoặc thay vào Live Measure (1.7.5) |
| 14 | `measure_length` | Đo chiều dài |  |  | Đo tổng chiều dài qua các điểm bấm, kèm chiều dài 3D, chiều dài trên mặt bằng, độ dốc và phương vị của từng đoạn. | có trong Công cụ |
| 15 | `live_measure` | Đo trực tiếp |  |  | Đo thứ dưới con trỏ: kích thước, chiều dài cạnh, bán kính cung, diện tích, chu vi và vật liệu của mặt, độ dốc, cao độ và thông thủy. Bấm hay kéo khung để chọn như công cụ Select, vùng chọn được cộng tổng. |  |
| 16 | `sk_protractor` | Thước đo góc |  | native | Đo góc và tạo đường dựng theo góc. | lệnh gốc SketchUp |
| 17 | `angle_3_point` | Góc 3 điểm |  |  | Đo góc bằng ba cú bấm: một điểm trên cạnh thứ nhất, đỉnh góc, rồi một điểm trên cạnh thứ hai. |  |
| 18 | `area_by_points` | Diện tích theo điểm |  |  | Đo diện tích đa giác bấm từng điểm, hiện trực tiếp trên khung nhìn. | có trong Công cụ |
| 19 | `automatic_dimension` | Kích thước tự động | any |  | Ghi kích thước cho vùng chọn về phía con trỏ, kiểu chuỗi, theo chuẩn hoặc so le, kèm hàng tổng. | có trong Công cụ |
| 20 | `overall_dimension` | Kích thước tổng | instance |  | Ghi kích thước rộng, sâu, cao cho từng group hay component đã chọn, chạy lại thì gỡ các kích thước đó. |  |
| 21 | `measure_clearance` | Đo thông thủy |  |  | Đo thông thủy từ mặt dưới con trỏ tới mặt đối diện gần nhất, bấm để ghim thành kích thước. Phần bị mặt cắt che vẫn được tính. | có trong Công cụ |
| 22 | `continuous_dimension` | Kích thước chuỗi |  |  | Ghi chuỗi kích thước liên tiếp qua các điểm bấm, bắt điểm vào hình học trong group mà không cần mở group. Ctrl+Z xóa kích thước cuối của chuỗi. |  |
| 23 | `baseline_dimension` | Kích thước theo chuẩn |  |  | Ghi kích thước xếp chồng cùng bắt đầu từ một điểm chuẩn, bước hàng đều. Ctrl+Z xóa kích thước cuối của chuỗi. |  |
| 24 | `angular_dimension` | Kích thước góc |  |  | Ghi kích thước góc có cung, đường gióng và chữ số độ từ một đỉnh và 2 điểm hoặc 2 cạnh. |  |
| 25 | `orient_dimensions` | Xoay kích thước |  |  | Lật kích thước thẳng sang phía kia đường đo, hay xoay 90 độ quanh đường đo. Chọn trước, hoặc bấm vào kích thước trong công cụ. |  |
| 26 | `distribute_dimensions` | Dàn đều | two |  | Dàn đều hàng kích thước song song đã chọn theo bước đã gõ. |  |
| 27 | `sk_text_3d` | Chữ 3D |  | native | Tạo hình học chữ 3D từ chữ đã gõ, dạng mặt phẳng hoặc đùn khối, trong một component. | lệnh gốc SketchUp |
| 28 | `stroke_text` | Chữ nét đơn |  |  | Tạo chữ nét đơn dạng group, có khung, căn lề và chữ tự động lấy từ tên, kích thước hay thuộc tính. Chữ, chiều cao và kiểu chữ sửa được trong Entity Info. | có trong Công cụ |
| 29 | `sk_leader_text` | Chữ có dẫn |  | native | Đặt chữ có đường dẫn chỉ vào vật đã bấm, hoặc chữ màn hình khi bấm chỗ trống. | lệnh gốc SketchUp |
| 30 | `match_text` | Khớp chữ |  |  | Chép kiểu của một chữ sang chữ khác, nội dung giữ nguyên. Chọn chữ cần đổi, bật lệnh rồi bấm chữ mẫu, hoặc chưa chọn gì thì bấm chữ mẫu rồi bấm từng chữ cần đổi. |  |
| 31 | `readable_text` | Chữ dễ đọc |  |  | Xoay chữ nét đơn và chữ 3D đang đọc ngược hoặc lộn đầu so với góc nhìn hiện tại để đọc từ trái sang phải. Xoay chữ trong vùng chọn, chưa chọn gì thì xoay mọi chữ nét đơn trong ngữ cảnh đang mở. | có trong Công cụ |
| 32 | `delete_guide` | Xóa đường dựng | any |  | Xóa đường dựng và điểm dựng trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. | nút chuyển vào menu chuột phải (1.9.5) |
| 33 | `sk_delete_all_guides` | Xóa mọi đường dựng |  |  | Xóa mọi đường dựng và điểm dựng trong ngữ cảnh đang mở. | lệnh gốc SketchUp |
| 34 | `delete_dimension` | Xóa kích thước | any |  | Xóa kích thước và kích thước góc trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. | nút chuyển vào menu chuột phải (1.9.5) |
| 35 | `delete_all_dimensions` | Xóa mọi kích thước |  |  | Xóa mọi kích thước và kích thước góc trong ngữ cảnh đang mở ở mọi cấp lồng. |  |
| 36 | `delete_text` | Xóa chữ | any |  | Xóa chữ và chữ nét đơn trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. | nút chuyển vào menu chuột phải (1.9.5) |
| 37 | `delete_all_text` | Xóa mọi chữ |  |  | Xóa mọi chữ và chữ nét đơn trong ngữ cảnh đang mở ở mọi cấp lồng. |  |

## Tab Settings (24 lệnh)

| STT | Mã lệnh | Tên (trên máy) | Cần chọn | Kiểu | Công dụng | Ghi chú |
|---|---|---|---|---|---|---|
| 1 | `megasu_changelog` | Nhật ký thay đổi Megasu |  | about | Mở nhật ký thay đổi của các phiên bản. |  |
| 2 | `check_for_updates` | Kiểm tra cập nhật |  |  | Kiểm tra phiên bản mới hơn và cài để dùng từ lần khởi động SketchUp sau. Giữ Shift khi bấm để nhập mã kích hoạt khác. |  |
| 3 | `import_settings` | Nhập cài đặt |  |  | Thay cài đặt bằng tệp đã lưu qua lệnh Xuất cài đặt và áp dụng ngay. Mã kích hoạt của máy này giữ nguyên. |  |
| 4 | `download_settings` | Tải cài đặt xuống |  |  | Thay cài đặt bằng bản đã lưu qua lệnh Tải cài đặt lên, sau khi hỏi, và áp dụng ngay. Không gồm thư viện, mã kích hoạt của máy này giữ nguyên. |  |
| 5 | `export_settings` | Xuất cài đặt |  |  | Lưu cài đặt, như tab tự tạo, bộ màu và tùy chọn công cụ, ra tệp để sao lưu hay chuyển sang máy khác. Mã kích hoạt không nằm trong tệp. |  |
| 6 | `upload_settings` | Tải cài đặt lên |  |  | Lưu cài đặt, như tab tự tạo, bộ màu và tùy chọn công cụ, lên tài khoản của mã kích hoạt này để máy khác dùng cùng mã tải về. Chỉ giữ bản tải lên mới nhất, không gồm thư viện và mã kích hoạt. |  |
| 7 | `reset_settings` | Đặt lại cài đặt |  |  | Đặt lại mọi cài đặt về mặc định sau khi hỏi, kể cả tab tự tạo, bộ màu và tùy chọn công cụ. Mã kích hoạt của máy này giữ nguyên. |  |
| 8 | `preview_color` | Màu xem trước |  | theme | Đặt màu xem trước của công cụ trên khung nhìn. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có trong Công cụ |
| 9 | `ribbon_accent` | Màu nhấn thanh công cụ |  | theme | Đặt màu của thanh công cụ: màu nhấn, nền và chữ. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có trong Công cụ; đã gộp vào Accent Color (2.0.0) |
| 10 | `ribbon_icon` | Icon thanh công cụ |  | theme | Đặt màu icon trên thanh công cụ. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có trong Công cụ; đã gộp vào Accent Color (2.0.0) |
| 11 | `tiny_size` | Cỡ rất nhỏ |  | state | Hạ thanh công cụ xuống thấp nhất để khung nhìn model rộng nhất. Nút giữ nguyên chiều rộng, nút xếp chồng thấp hơn. |  |
| 12 | `small_size` | Cỡ nhỏ |  | state | Hạ thấp thanh công cụ để khung nhìn model rộng hơn. Nút giữ nguyên chiều rộng, nút xếp chồng thấp hơn. |  |
| 13 | `medium_size` | Cỡ vừa |  | state | Dùng chiều cao thanh công cụ chuẩn. |  |
| 14 | `large_size` | Cỡ lớn |  | state | Tăng chiều cao thanh công cụ để nút xếp chồng thoáng hơn và vùng icon của nút lớn thành hình vuông. |  |
| 15 | `huge_size` | Cỡ rất lớn |  | state | Nâng thanh công cụ lên cao nhất để nút xếp chồng thoáng nhất. Nút lớn rộng hơn để vùng icon vẫn vuông. |  |
| 16 | `language_en` | English |  | language | Chuyển Megasu sang English. |  |
| 17 | `language_vi` | Tiếng Việt |  | language | Chuyển Megasu sang Tiếng Việt. |  |
| 18 | `language_mixed` | Hỗn hợp |  | language | Giữ tên trên thanh công cụ bằng tiếng Anh, hiện tooltip, thông báo và hộp thoại bằng tiếng Việt. |  |
| 19 | `dark_mode` | Chế độ tối |  | state | Hiện thanh công cụ và cửa sổ SketchUp bằng màu tối: thanh tiêu đề, menu, toolbar SketchUp và khay. Khung nhìn model giữ nguyên kiểu. | có trong Công cụ |
| 20 | `light_mode` | Chế độ sáng |  | state | Hiện thanh công cụ và cửa sổ SketchUp bằng màu sáng. | có trong Công cụ |
| 21 | `line_weight` | Độ dày nét |  | slider | Đặt độ dày nét xem trước, từ 1 tới 5 điểm ảnh, nét phụ mảnh hơn theo cùng tỉ lệ. Kéo thanh trượt hay bấm vào số để gõ giá trị. |  |
| 22 | `face_opacity` | Độ đục mặt |  | slider | Đặt độ đục mặt xem trước theo nấc từ 0 tới 10, mỗi nấc 10%, mặt nổi bật đậm hơn theo cùng tỉ lệ. Kéo thanh trượt hay bấm vào số để gõ nấc. |  |
| 23 | `handle_size` | Cỡ núm |  | slider | Đặt cỡ núm tròn của lệnh Núm co giãn, từ 5 tới 21 điểm ảnh. Kéo thanh trượt hay bấm vào số để gõ giá trị. |  |
| 24 | `third_party_notices` | Giấy phép bên thứ ba |  |  | Hiện giấy phép và thông báo của các thành phần bên thứ ba, gồm Qt theo giấy phép GNU LGPL. |  |
