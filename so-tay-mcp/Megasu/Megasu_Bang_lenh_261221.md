---
ten: Megasu - bang lenh theo tab
cong_cu: Megasu
nguon: bang lenh Megasu dang cai tren may anh (Megasu::Commands::ENTRIES, 637 lenh), luong MCP doi chieu ngay 2026-12-21
cap_nhat: 2026-12-21
doc_khi: can ma lenh de goi bang Ruby; can biet mot lenh nam o tab nao; tim lenh cho mot viec ma Megasu_Cong_cu chua ghi
file_lien_quan: [00_Muc_luc_261221.md, Megasu/Megasu_Cong_cu_261221.md, Megasu/Megasu_Cap_nhat_261221.md, 03_Bai_hoc.md]
---

# Megasu: bảng lệnh theo tab (474 lệnh bổ sung)

1. **File ni để làm chi:** tra **mã lệnh** (để gọi `Megasu::Commands.run(:ma_lenh)`), **tab** chứa nút và công dụng của 474 lệnh mà `Megasu/Megasu_Cong_cu_261221.md` chưa ghi hoặc ghi chưa có mã.
2. **Nguồn [BL]:** bảng lệnh của Megasu đang cài trên máy anh (637 lệnh), luồng MCP lấy ra và đối chiếu với sổ tay ngày 21/12/2026, anh gửi lại. Tên tiếng Việt và công dụng là chữ hiện trên máy; câu bị cắt dở thì bỏ phần dở (ghi … nếu cả câu đầu bị cắt).
3. **Chưa có ở đây:** 163 lệnh còn lại của 637. Phần lớn đã có trong `Megasu/Megasu_Cong_cu_261221.md` theo tên tiếng Anh nhưng chưa có mã lệnh. Cần mã thì cho luồng MCP liệt kê đủ `Megasu::Commands::ENTRIES` rồi bổ sung vào file ni.
4. **Cột Ghi chú:**
   1. "có thể đã có trong Công cụ dưới tên tiếng Anh": tên suy từ mã lệnh (vd `door_from_face` → Door from Face) có trong `Megasu/Megasu_Cong_cu_261221.md`. Cách dùng chi tiết xem bên đó; mã lệnh lấy ở đây.
   2. "lệnh gốc SketchUp gói lại": mã bắt đầu `sk_`, nút Megasu gọi lệnh có sẵn của SketchUp (Make Group, Section Plane, Match Photo...).
5. **Gọi bằng Ruby:** theo `Megasu/Megasu_Cong_cu_261221.md` Phần E mục 3 (thoát nhóm, chọn đầu vào, `Megasu::Commands.run`, `Megasu::Tool.current`, `select_tool(nil)`). Mã lệnh là tên nội bộ, có thể đổi theo bản Megasu: lỗi thì tra lại bảng lệnh trên máy hoặc bấm nút.
6. **Cách dùng đã chạy thử** của một lệnh: ghi vào khối Phần D của `Megasu/Megasu_Cong_cu_261221.md` (như D15 Chữ nét đơn), không ghi vào file ni.

| Tab | Số lệnh ở file ni |
|---|---|
| Annotate | 36 |
| Architecture | 25 |
| Camera | 33 |
| Component | 45 |
| Draw | 46 |
| Edit | 31 |
| File | 36 |
| Geometry | 55 |
| Material | 41 |
| Select | 43 |
| Settings | 22 |
| Tools | 42 |
| View | 19 |
| **Tổng** | **474** |

---

## Tab Annotate (36 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `guide_2_point` | Đường dựng 2 điểm | Vẽ đường dựng hữu hạn giữa 2 điểm bấm với kiểu nét đứt đã chọn. |  |
| 2 | `intersection_point` | Điểm giao | Đặt điểm dựng tại chỗ cạnh đã chọn cắt nhau hay gặp nhau khi kéo dài, và tại chỗ cạnh xuyên mặt. |  |
| 3 | `vertex_points` | Điểm tại đỉnh | Đặt điểm dựng tại mọi đỉnh của cạnh, mặt và vật lồng đã chọn, đỉnh trùng chỉ đặt một điểm. |  |
| 4 | `origin_point` | Điểm gốc tọa độ | Đặt một điểm dựng tại gốc tọa độ của từng group hoặc component đã chọn. |  |
| 5 | `offset_point` | Điểm lệch | Đặt điểm dựng cách điểm tham chiếu theo khoảng dọc và khoảng vuông góc đã gõ, trên một mặt hoặc mặt đất. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 6 | `divide_with_points` | Chia bằng điểm | Chia cạnh bằng điểm dựng mà không tách cạnh, theo số đoạn hoặc theo bước. |  |
| 7 | `edges_to_guides` | Cạnh thành đường dựng | Đổi cạnh đã chọn thành đường dựng, có thể giữ cạnh và thêm điểm dựng tại đỉnh. |  |
| 8 | `guides_to_edges` | Đường dựng thành cạnh | Đổi đường dựng đã chọn thành cạnh và nối điểm dựng đã chọn thành polyline. |  |
| 9 | `face_normal_guide` | Đường pháp tuyến mặt | Đặt một điểm dựng và một đường dựng pháp tuyến tại trọng tâm thật của từng mặt đã chọn. |  |
| 10 | `box_center_point` | Điểm tâm khung bao | Đặt một điểm dựng tại tâm khung bao của từng vật đã chọn. |  |
| 11 | `arc_center_point` | Điểm tâm cung | Đặt điểm dựng tại tâm cung và đường tròn đã chọn, kể cả cung đã phá, và báo bán kính. |  |
| 12 | `face_center_point` | Điểm tâm mặt | Đặt điểm dựng tại trọng tâm diện tích của từng mặt đã chọn. Chưa chọn gì thì bấm một mặt, kể cả mặt trong group đang đóng. |  |
| 13 | `quick_measure` | Đo nhanh | Đo kích thước, cung, khe hở, bước mảng và ô cửa của vật dưới con trỏ mà không cần chọn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 14 | `measure_length` | Đo chiều dài | Đo tổng chiều dài qua các điểm bấm, kèm chiều dài 3D, chiều dài trên mặt bằng, độ dốc và phương vị của từng đoạn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 15 | `live_measure` | Đo trực tiếp | Đo thứ dưới con trỏ: kích thước, chiều dài cạnh, bán kính cung, diện tích, chu vi và vật liệu của mặt, độ dốc, cao độ và thông thủy. |  |
| 16 | `sk_protractor` | Thước đo góc | Đo góc và tạo đường dựng theo góc. | lệnh gốc SketchUp gói lại |
| 17 | `angle_3_point` | Góc 3 điểm | Đo góc bằng ba cú bấm: một điểm trên cạnh thứ nhất, đỉnh góc, rồi một điểm trên cạnh thứ hai. |  |
| 18 | `area_by_points` | Diện tích theo điểm | Đo diện tích đa giác bấm từng điểm, hiện trực tiếp trên khung nhìn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `automatic_dimension` | Kích thước tự động | Ghi kích thước cho vùng chọn về phía con trỏ, kiểu chuỗi, theo chuẩn hoặc so le, kèm hàng tổng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 20 | `overall_dimension` | Kích thước tổng | Ghi kích thước rộng, sâu, cao cho từng group hay component đã chọn, chạy lại thì gỡ các kích thước đó. |  |
| 21 | `measure_clearance` | Đo thông thủy | Đo thông thủy từ mặt dưới con trỏ tới mặt đối diện gần nhất, bấm để ghim thành kích thước. Phần bị mặt cắt che vẫn được tính. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 22 | `continuous_dimension` | Kích thước chuỗi | Ghi chuỗi kích thước liên tiếp qua các điểm bấm, bắt điểm vào hình học trong group mà không cần mở group. |  |
| 23 | `baseline_dimension` | Kích thước theo chuẩn | Ghi kích thước xếp chồng cùng bắt đầu từ một điểm chuẩn, bước hàng đều. Ctrl+Z xóa kích thước cuối của chuỗi. |  |
| 24 | `angular_dimension` | Kích thước góc | Ghi kích thước góc có cung, đường gióng và chữ số độ từ một đỉnh và 2 điểm hoặc 2 cạnh. |  |
| 25 | `orient_dimensions` | Xoay kích thước | Lật kích thước thẳng sang phía kia đường đo, hay xoay 90 độ quanh đường đo. Chọn trước, hoặc bấm vào kích thước trong công cụ. |  |
| 26 | `distribute_dimensions` | Dàn đều | Dàn đều hàng kích thước song song đã chọn theo bước đã gõ. |  |
| 27 | `sk_text_3d` | Chữ 3D | Tạo hình học chữ 3D từ chữ đã gõ, dạng mặt phẳng hoặc đùn khối, trong một component. | lệnh gốc SketchUp gói lại |
| 28 | `stroke_text` | Chữ nét đơn | Tạo chữ nét đơn dạng group, có khung, căn lề và chữ tự động lấy từ tên, kích thước hay thuộc tính. |  |
| 29 | `sk_leader_text` | Chữ có dẫn | Đặt chữ có đường dẫn chỉ vào vật đã bấm, hoặc chữ màn hình khi bấm chỗ trống. | lệnh gốc SketchUp gói lại |
| 30 | `match_text` | Khớp chữ | Chép kiểu của một chữ sang chữ khác, nội dung giữ nguyên. |  |
| 31 | `delete_guide` | Xóa đường dựng | Xóa đường dựng và điểm dựng trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. |  |
| 32 | `sk_delete_all_guides` | Xóa mọi đường dựng | Xóa mọi đường dựng và điểm dựng trong ngữ cảnh đang mở. | lệnh gốc SketchUp gói lại |
| 33 | `delete_dimension` | Xóa kích thước | Xóa kích thước và kích thước góc trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. |  |
| 34 | `delete_all_dimensions` | Xóa mọi kích thước | Xóa mọi kích thước và kích thước góc trong ngữ cảnh đang mở ở mọi cấp lồng. |  |
| 35 | `delete_text` | Xóa chữ | Xóa chữ và chữ nét đơn trong vùng chọn, kể cả ở mọi cấp bên trong group và component đang chọn. |  |
| 36 | `delete_all_text` | Xóa mọi chữ | Xóa mọi chữ và chữ nét đơn trong ngữ cảnh đang mở ở mọi cấp lồng. |  |

## Tab Architecture (25 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `door_from_face` | Cửa đi từ mặt | Dựng cửa đi không thanh dưới, lấp kín mặt ô cửa chọn sẵn hay bấm vào, kể cả mặt trong group đang đóng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 2 | `window_from_face` | Cửa sổ từ mặt | Dựng khung, cánh và kính cửa sổ lấp kín mặt ô cửa chọn sẵn hay bấm vào, kể cả mặt trong group đang đóng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 3 | `glazing_from_faces` | Vách kính từ mặt | Biến các mặt đang chọn thành vách kính: mỗi cạnh thành một thanh đố, mỗi mặt thành một tấm kính, trên mặt phẳng, mặt gấp hay mặt cong, kể cả… |  |
| 4 | `opening_from_face` | Ô cửa từ mặt | Khoét ô cửa xuyên tường đúng hình từng mặt chọn sẵn, không kèm cửa đi hay cửa sổ, rồi xóa mặt đó. |  |
| 5 | `recut_opening` | Khoét lại ô cửa | Khoét hay khoét lại ô cửa của cửa đi, cửa sổ hay tường chọn sẵn và lấp lỗ do cửa đã xóa để lại. |  |
| 6 | `close_leaves` | Đóng cánh | Đóng cánh chọn sẵn và cánh của cửa chọn sẵn về vị trí đóng đã nhớ. Chưa chọn gì thì đóng mọi cánh trong model. |  |
| 7 | `place_in_wall` | Đặt vào tường | Đặt component cửa đi hay cửa sổ lên mặt tường và khoét xuyên tường phía sau. Chọn component trước, hoặc bật lệnh rồi bấm vào component. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 8 | `roof_frame` | Khung mái | Dựng xà gồ, kèo chéo và sống nóc, cầu phong, li tô trên mặt mái chọn sẵn, cắt gọn ở nóc và khe mái. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 9 | `stair_from_faces` | Cầu thang từ mặt | Dựng vế thang và chiếu nghỉ từ các mặt nằm ngang chọn sẵn hay bấm vào. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 10 | `ramp` | Ram dốc | Dựng ram dốc thẳng hay cong, dạng mặt hay khối nêm đặc, từ một mặt nằm ngang. |  |
| 11 | `column_from_grid` | Cột từ lưới | Đặt cột vuông tại mỗi giao điểm của đường dựng hay cạnh trên cùng một mặt phẳng, chọn sẵn hay bấm vào. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 12 | `beam_from_grid` | Dầm từ lưới | Dựng lưới dầm từ các cạnh hay đường dựng cắt nhau rồi gộp thành một khối solid, cạnh bị chia ở chỗ giao nối lại thành dầm nguyên, đường dựng… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 13 | `strip_footing` | Móng băng | Dựng một móng băng liền, mặt trên nằm trên các cạnh hay đường cong chọn sẵn, hoặc trên cả chuỗi cạnh liền với cạnh bấm vào, kể cả trong grou… |  |
| 14 | `pick_assembly` | Lấy assembly | Lấy một assembly đã dựng trong model làm assembly đang dùng, kèm chiều cao, khoảng lệch và bước. |  |
| 15 | `build_assembly` | Dựng assembly | Dựng assembly đang dùng theo các điểm bấm, với chiều cao, khoảng lệch và bước đặt trong thư viện: thanh ngang chạy theo đường dẫn, trụ rải d… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `create_assembly` | Tạo assembly | Dựng assembly mới từ một khoang mẫu trong cửa sổ có ba tab Tiết diện, Component, Phần chèn: thêm các phần từ model hay tiết diện đang dùng r… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 17 | `edit_assembly` | Sửa assembly | Sửa assembly ngay tại chỗ trong cùng cửa sổ với Tạo assembly: khoang đầu thành khoang mẫu, phần còn lại chạy theo đường dẫn của nó. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 18 | `replace_assembly` | Thay assembly | Thay từng assembly bấm vào, kể cả trong group, bằng assembly đang dùng, dựng lại theo cùng đường dẫn với chiều cao, khoảng lệch và bước đặt… |  |
| 19 | `replace_all_assemblies` | Thay assembly hàng loạt | Bấm một assembly: mọi assembly dựng giống hệt trong model, ở mọi cấp lồng, được dựng lại bằng assembly đang dùng theo đường dẫn của chính nó… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 20 | `pick_finish` | Lấy hoàn thiện | Lấy mặt dựng đã dựng hay lớp đã lát làm lớp hoàn thiện đang dùng, kèm loại và thông số. |  |
| 21 | `build_finish_from_points` | Dựng hoàn thiện từ điểm | Dựng lớp hoàn thiện đang dùng trên đường bao bấm từng góc thay cho mặt: các góc nằm trên một mặt phẳng, không thêm mặt nào vào model. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 22 | `create_finish` | Tạo hoàn thiện | Lưu hình đang chọn thành lớp hoàn thiện mới cùng loại với lớp đang dùng, vào Mặt dựng riêng hay Hoàn thiện riêng: một mặt phẳng thành tiết d… |  |
| 23 | `edit_finish` | Sửa hoàn thiện | Sửa mặt dựng đã dựng bằng chính công cụ của nó: bỏ hay trả đố vách kính, gộp ô, lật phía, đổi chiều lam, dầm hay đổi kích thước. |  |
| 24 | `replace_finish` | Thay hoàn thiện | Thay từng mặt dựng hay lớp lát bấm vào, kể cả trong group, bằng lớp hoàn thiện đang dùng, giữ nguyên mặt đỡ. |  |
| 25 | `replace_all_finishes` | Thay hoàn thiện hàng loạt | Bấm một mặt dựng hay lớp lát: mọi mặt dựng, lớp lát cùng mẫu và cùng thông số trong model, ở mọi cấp lồng, nhận lớp hoàn thiện đang dùng, gi… | có thể đã có trong Công cụ dưới tên tiếng Anh |

## Tab Camera (33 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `first_person_view` | Góc nhìn thứ nhất | Di chuyển trong model như game góc nhìn thứ nhất với trường nhìn kiểu game. Đi bộ bám theo sàn và dừng ở tường, Tự do bay khắp nơi. |  |
| 2 | `walk_along_path` | Đi theo đường | Đưa camera đi dọc một đường đã chọn ở cao mắt, đi hết thì trở về góc nhìn ban đầu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 3 | `sk_look_around` | Nhìn quanh | Nhìn quanh từ một vị trí mắt cố định bằng cách kéo. | lệnh gốc SketchUp gói lại |
| 4 | `look_at_axis` | Nhìn theo trục | Nhìn theo hướng gần nhất trong 6 hướng trục, giữ nguyên tâm nhìn. |  |
| 5 | `look_at_face` | Nhìn vào mặt | Nhìn thẳng vào một mặt, vuông góc với mặt phẳng của nó. Bấm một mặt, hoặc chọn mặt trước. |  |
| 6 | `look_at_edge` | Nhìn theo cạnh | Nhìn vuông góc vào mặt chứa cạnh và nghiêng góc nhìn để cạnh nằm ngang. Bấm một cạnh, hoặc chọn cạnh trước. |  |
| 7 | `roll_view` | Nghiêng góc nhìn | Nghiêng camera quanh hướng nhìn: kéo vòng xoay, bắt vào các vạch 15° của vòng, hoặc gõ góc. |  |
| 8 | `level_view` | Cân ngang góc nhìn | Cân ngang hướng nhìn, giữ nguyên vị trí mắt. |  |
| 9 | `place_on_plan` | Đặt trên mặt bằng | Đặt camera phối cảnh bằng cách bấm và kéo trên mặt bằng cắt tạm ở chiều cao mắt. |  |
| 10 | `zoom_selected` | Phóng tới vùng chọn | Phóng khung nhìn vừa vùng chọn, giữ nguyên hướng nhìn. Chưa chọn gì thì phóng vừa cả model. |  |
| 11 | `enter_room` | Vào phòng | Vào không gian sau tường đã bấm, dời camera xuyên qua tường ở chiều cao mắt. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 12 | `add_camera` | Thêm camera | Lưu góc nhìn hiện tại thành camera mới, tên lần lượt Camera 1, Camera 2, trừ khi đã có camera đúng góc nhìn này. |  |
| 13 | `create_camera` | Tạo camera | Tạo camera kèm điểm nhìn: bấm chỗ camera đứng, rồi bấm chỗ cần nhìn; bấm một đỉnh hay cạnh để nhìn thẳng vào đó. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 14 | `create_from_scene` | Tạo từ scene | Tạo camera mang tên của mỗi scene có lưu camera; camera đã có tên đó thì lấy góc nhìn của scene. Bỏ qua camera bị khóa. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 15 | `camera_manager` | Quản lý camera | Mở bảng liệt kê mọi camera trong model: bấm đúp dòng để nhìn qua camera, bấm tên để đổi tên, bấm chuột phải để có thêm thao tác. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `update_camera` | Cập nhật camera | Đặt camera đang chọn, hay camera vừa nhìn qua, theo góc nhìn hiện tại, giữ cỡ ảnh. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 17 | `update_from_scene` | Cập nhật từ scene | Đặt camera đang chọn, hay mọi camera khi không chọn camera nào, theo góc nhìn đã lưu trong scene cùng tên, giữ cỡ ảnh. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 18 | `convert_to_scene` | Chuyển thành scene | Chuyển camera đang chọn, hay mọi camera khi không chọn camera nào, thành scene cùng tên; scene đã có tên đó thì lấy góc nhìn của camera. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `show_frame` | Hiện khung hình | Hiện hoặc ẩn lớp che xám bên ngoài khung hình theo tỉ lệ đã chọn, để bố cục ảnh trước khi xuất. |  |
| 20 | `frame_ratio` | Tỉ lệ khung hình | Đặt tỉ lệ và bật khung hình. Chọn tỉ lệ trong danh sách, nút + thêm tỉ lệ đang gõ vào danh sách. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 21 | `show_grid` | Hiện lưới | Hiện hoặc ẩn lưới bố cục chính chọn trong danh sách bên cạnh, trên khung hình, hoặc trên cả khung nhìn khi khung hình tắt. |  |
| 22 | `rule_of_thirds` | Quy tắc một phần ba | Hiện lưới 3 x 3 trên khung hình. |  |
| 23 | `golden_ratio` | Tỉ lệ vàng | Hiện lưới tỉ lệ vàng trên khung hình, đường chia ở 38,2% và 61,8%. |  |
| 24 | `show_sub_grid` | Hiện lưới phụ | Hiện hoặc ẩn lưới phụ nét đứt chọn trong danh sách bên cạnh, trên khung hình, hoặc trên cả khung nhìn khi khung hình tắt. |  |
| 25 | `sk_create_scene` | Tạo scene | Tạo scene từ góc nhìn và thiết lập hiện tại. Shift+bấm dấu + để tạo scene chỉ hiện và phóng vừa vùng chọn. | lệnh gốc SketchUp gói lại |
| 26 | `sk_update_scene` | Cập nhật scene | Cập nhật scene hiện tại theo góc nhìn và thiết lập trên màn hình. | lệnh gốc SketchUp gói lại |
| 27 | `scene_manager` | Quản lý scene | Cập nhật thuộc tính đã chọn của nhiều scene cùng lúc, lấy từ góc nhìn hiện tại hoặc từ một scene khác. |  |
| 28 | `export_scenes` | Xuất scene | Xuất scene của model kèm camera ra tệp để dùng lại ở model khác. |  |
| 29 | `import_scenes` | Nhập scene | Nhập tệp đã lưu bằng Xuất scene, tạo scene mới và cập nhật camera của scene cùng tên. |  |
| 30 | `sk_image_igloo` | Image Igloo | Nhìn quanh từ vị trí của ảnh đã khớp, các ảnh hiện trên một vòm bao quanh. | lệnh gốc SketchUp gói lại |
| 31 | `sk_match_photo` | Match Photo | Khớp một ảnh mới với model bằng cách căn các thanh phối cảnh theo đường tụ của ảnh. | lệnh gốc SketchUp gói lại |
| 32 | `sk_edit_matched_photo` | Sửa ảnh đã khớp | Sửa ảnh đã khớp của scene hiện tại, hoặc ảnh đã khớp đầu tiên trong model. | lệnh gốc SketchUp gói lại |
| 33 | `sk_zoom_to_photo` | Phóng vừa ảnh | Phóng khung nhìn vừa ảnh đã khớp của scene hiện tại. | lệnh gốc SketchUp gói lại |

## Tab Component (45 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `sk_make_group` | Tạo group | Tạo group từ vùng chọn. | lệnh gốc SketchUp gói lại |
| 2 | `group_from_edges` | Group từ cạnh | Biến mỗi cạnh đã chọn thành một group riêng tại chỗ, cả curve thành một group. Cạnh còn làm biên của mặt được chép để mặt vẫn còn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 3 | `group_from_faces` | Group từ mặt | Biến mỗi mặt đã chọn thành một group riêng tại chỗ. Tag và vật liệu của mặt chuyển lên group, cạnh chỉ thuộc các mặt đã chọn bị xóa. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 4 | `group_from_cluster` | Group từ cụm | Gom từng cụm cạnh và mặt liền nhau trong vùng chọn hoặc ngữ cảnh đang mở thành group. |  |
| 5 | `group_from_component` | Group từ component | Đổi component đã chọn thành group, giữ vị trí, vật liệu, tag và tên. Chưa chọn component thì bấm từng component. |  |
| 6 | `group_from_nested` | Group từ vật lồng | Phá vùng chọn ở mọi cấp lồng rồi gom lại từng cụm hình liền thành group. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 7 | `explode_inside` | Phá bên trong | Phá mọi group và component lồng bên trong vùng chọn, giữ lại vỏ ngoài. |  |
| 8 | `explode_deep` | Phá sâu | Phá group và component đã chọn ở mọi cấp lồng. |  |
| 9 | `make_unique_deep` | Tách riêng sâu | Tách riêng các bản sao đã chọn ở mọi cấp lồng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 10 | `component_from_points` | Component từ điểm | Đặt bản sao của group hoặc component đã chọn lên mỗi điểm dựng đã chọn, theo tâm đáy khung bao. Group làm mẫu thành component. |  |
| 11 | `component_from_edges` | Component từ cạnh | Đặt bản sao của group hoặc component đã chọn dọc theo mỗi cạnh đã chọn, kéo giãn theo chiều dài nhất của nó cho bằng chiều dài cạnh. |  |
| 12 | `component_from_faces` | Component từ mặt | Biến mỗi mặt đã chọn thành một component, mặt giống nhau dùng chung định nghĩa. |  |
| 13 | `component_from_similar` | Component từ vật giống | Gộp các vật giống hệt nhau thành một định nghĩa dùng chung, kể cả bản đã xoay hoặc lấy đối xứng. Chưa chọn gì thì làm trên ngữ cảnh đang mở. |  |
| 14 | `replace_all_instances` | Thay mọi bản sao | Thay mọi bản sao của định nghĩa đích bằng định nghĩa của vật mẫu đã bấm. |  |
| 15 | `clean` | Làm sạch | Làm sạch group và component đã chọn trong một bước: dọn các group vỏ chứa không có hình học riêng, rồi chốt tỉ lệ và phần lật vào định nghĩa… |  |
| 16 | `purge_containers` | Dọn vỏ chứa | Phá các group vỏ chứa không có hình học riêng, giữ lại mọi group và component bên trong. |  |
| 17 | `bake_transform` | Chốt biến đổi | Chốt tỉ lệ và phần lật của group và component đã chọn vào định nghĩa, giữ nguyên kích thước và hình dạng, để danh sách cắt và tệp xuất CNC đ… |  |
| 18 | `move_to_group` | Dời vào group | Dời vùng chọn vào group hoặc component đã bấm ở bất kỳ cấp lồng nào, giữ nguyên vị trí. Đích có thể là một vật trong vùng chọn. |  |
| 19 | `move_out` | Dời ra | Dời vùng chọn ra khỏi group đang mở sang ngữ cảnh cha, giữ nguyên vị trí. |  |
| 20 | `copy_out` | Chép ra | Chép vùng chọn từ group đang mở ra ngữ cảnh cha, giữ nguyên vị trí. |  |
| 21 | `merge_groups` | Gộp group | Gộp group và component đã chọn vào vật lớn nhất, giữ tên, trục và thuộc tính của vật đó. Chưa chọn gì thì bấm các vật cần gộp. |  |
| 22 | `move_to_root` | Dời ra ngoài cùng | Dời vùng chọn ra khỏi mọi group đang mở về cấp ngoài cùng, giữ nguyên vị trí. |  |
| 23 | `detach_to_group` | Tách thành group | Tách vùng chọn khỏi group đang mở ra ngữ cảnh cha thành một group mới. |  |
| 24 | `set_axes` | Đặt trục | Đặt trục cho group và component đã chọn như công cụ Axes của SketchUp. Bấm gốc tọa độ, trục X rồi trục Y. Hình học giữ nguyên chỗ. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 25 | `auto_axes` | Tự đặt trục | Tự đặt trục cho từng group hoặc component đã chọn theo mặt lớn nhất của nó. Z theo pháp tuyến mặt, X theo cạnh dài nhất của mặt. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 26 | `middle_center_origin` | Gốc ở tâm giữa | Đặt gốc tọa độ của từng group hoặc component đã chọn tại tâm khung bao. |  |
| 27 | `bottom_center_origin` | Gốc ở tâm đáy | Đặt gốc tọa độ của từng group hoặc component đã chọn tại tâm đáy. |  |
| 28 | `current_model_origin` | Gốc ở gốc model | Dời gốc tọa độ của group và component đã chọn về gốc tọa độ model mà không dời hình học. |  |
| 29 | `reset_all` | Đặt lại tất cả | Đặt lại trục của group và component đã chọn theo trục model và dời gốc tọa độ về góc dưới bên trái, không dời hình học. |  |
| 30 | `copy_axes` | Chép trục | Chép trục của group hoặc component đã chọn để dán lên vật khác. |  |
| 31 | `paste_axes` | Dán trục | Dán trục đã chép lên group và component đã chọn mà không dời hình học. |  |
| 32 | `reset_component_axes` | Đặt lại trục | Đặt lại trục của group và component đã chọn theo trục model, giữ gốc tọa độ và hình học. |  |
| 33 | `copy_origin` | Chép gốc | Chép gốc tọa độ của group hoặc component đã chọn để dán lên vật khác. |  |
| 34 | `paste_origin` | Dán gốc | Dán gốc tọa độ đã chép lên group và component đã chọn mà không dời hình học. |  |
| 35 | `reset_origin` | Đặt lại gốc | Đặt lại gốc tọa độ của group và component đã chọn về góc dưới bên trái khung bao, giữ hướng trục và hình học. |  |
| 36 | `sk_interact` | Tương tác | Tương tác với component động, bấm để chạy hành vi như mở cửa hay đổi màu. | lệnh gốc SketchUp gói lại |
| 37 | `sk_component_options` | Tùy chọn component | Mở tùy chọn của component động đã chọn để đổi thiết lập. | lệnh gốc SketchUp gói lại |
| 38 | `sk_component_attributes` | Thuộc tính component | Mở thuộc tính của component động đã chọn để khai báo hành vi và công thức. | lệnh gốc SketchUp gói lại |
| 39 | `explode_dynamic_components` | Phá component động | Phá mọi component trong vùng chọn thành group thường, chưa chọn gì thì phá trong ngữ cảnh đang mở. Xóa phần ẩn, chốt tỉ lệ và đặt lại trục. |  |
| 40 | `create_bounding_box` | Tạo khung bao | Tạo khối hộp solid trùng khung bao của từng vật đã chọn, theo trục riêng của vật. |  |
| 41 | `create_bounding_edges` | Tạo cạnh khung bao | Tạo 12 cạnh khung bao của từng vật đã chọn. |  |
| 42 | `show_all_proxies` | Hiện mọi proxy | Đổi mọi component có proxy sang hộp nhẹ. |  |
| 43 | `restore_all_proxies` | Khôi phục mọi proxy | Khôi phục mọi proxy về hình thật. |  |
| 44 | `scale_handles` | Núm co giãn | Hiện mọi núm co giãn trên group và component đã chọn hoặc đã bấm. |  |
| 45 | `simple_handles` | Núm đơn giản | Ẩn núm co giãn chéo và núm góc của component đã chọn, chỉ giữ núm X, Y và Z. |  |

## Tab Draw (46 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `normal_line` | Đường pháp tuyến | Vẽ cạnh từ điểm bấm tới cạnh hay mặt dưới con trỏ, vuông góc với cạnh hay mặt đó. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 2 | `surfaces_line` | Đường trên mặt | Vẽ đường bám theo mặt cong giữa 2 điểm bấm, chia các mặt bên dưới. |  |
| 3 | `smooth_freehand` | Vẽ tay mượt | Vẽ tay một đường cong được làm mượt trong lúc kéo chuột, không còn răng cưa theo tay. Kết thúc ở điểm đầu thì đường khép lại thành mặt. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 4 | `surfaces_freehand` | Vẽ tay trên mặt | Vẽ tay một nét bám theo mặt cong bằng cách kéo chuột. |  |
| 5 | `surfaces_polyline` | Polyline trên mặt | Vẽ polyline bám theo mặt cong, bấm từng điểm. |  |
| 6 | `circle_3_point` | Đường tròn 3 điểm | Vẽ đường tròn kèm mặt qua 3 điểm bấm. |  |
| 7 | `ellipse` | Elip | Vẽ elip kèm mặt từ tâm và 2 bán kính, hay nội tiếp một chữ nhật. |  |
| 8 | `sk_pie` | Hình quạt | Vẽ mặt hình quạt từ tâm, điểm bán kính và điểm cuối. | lệnh gốc SketchUp gói lại |
| 9 | `surfaces_circle` | Đường tròn trên mặt | Vẽ đường tròn bám theo mặt cong từ tâm và bán kính, hay qua 3 điểm. |  |
| 10 | `surfaces_ellipse` | Elip trên mặt | Vẽ elip bám theo mặt cong, nội tiếp khung kéo trên mặt đó. |  |
| 11 | `surfaces_pie` | Hình quạt trên mặt | Vẽ hình quạt trên mặt cong từ tâm, bán kính và góc quét đo dọc theo mặt, chia các mặt bên dưới. |  |
| 12 | `sk_rotated_rectangle` | Chữ nhật xoay | Vẽ chữ nhật xoay góc bất kỳ, đặt một cạnh trước rồi đặt chiều rộng. | lệnh gốc SketchUp gói lại |
| 13 | `rounded_rectangle` | Chữ nhật bo góc | Vẽ chữ nhật bo góc kèm mặt từ 2 góc hay từ tâm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 14 | `surfaces_rectangle` | Chữ nhật trên mặt | Vẽ chữ nhật quấn lên mặt cong, chia các mặt bên dưới. |  |
| 15 | `polygon_by_side` | Đa giác theo cạnh | Vẽ đa giác đều từ một cạnh hay từ tâm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `polygon_on_3_points` | Đa giác 3 điểm | Vẽ đa giác trên mặt phẳng đi qua 3 điểm bấm, không cần có mặt sẵn. |  |
| 17 | `polygon_on_plane` | Đa giác trên mặt phẳng | Vẽ đa giác, mọi điểm bấm luôn nằm trên mặt phẳng đặt theo một mặt hay 3 điểm. |  |
| 18 | `surfaces_polygon` | Đa giác trên mặt | Vẽ đa giác đều bám theo mặt cong từ tâm và bán kính. |  |
| 19 | `woven_star` | Sao đan | Vẽ sao từ các nét thẳng cắt nhau qua lòng sao, mỗi ô giữa các nét là một mặt, như sao năm cánh, sao sáu cánh. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 20 | `sk_arc_2_point` | Cung 2 điểm | Vẽ cung từ 2 điểm đầu mút và độ phồng. | lệnh gốc SketchUp gói lại |
| 21 | `sk_arc_3_point` | Cung 3 điểm | Vẽ cung đi qua 3 điểm bấm. | lệnh gốc SketchUp gói lại |
| 22 | `catenary` | Dây võng | Vẽ dây võng từ 2 điểm bấm và độ võng. |  |
| 23 | `surfaces_arc` | Cung trên mặt | Vẽ cung bám theo mặt cong từ 2 điểm đầu mút và độ phồng, như Cung 2 điểm. |  |
| 24 | `helix_on_path` | Xoắn ốc theo đường | Vẽ xoắn ốc quanh mỗi đường dẫn, gom thành một group. Chọn cạnh đường dẫn trước hay bấm sau khi bật lệnh. |  |
| 25 | `convert_to_bezier` | Đổi thành Bezier | Đổi mỗi chuỗi cạnh nối liền, hở hay kín, thành một đường cong Bezier có tay nắm tiếp tuyến, bám theo hình cũ và giữ các góc nhọn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 26 | `modify_curve` | Chỉnh đường cong | Chỉnh đường cong vẽ bằng Bezier: bấm đường cong rồi dời, thêm hay xóa điểm, hoặc nhấn Delete để xóa cả đường. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 27 | `surfaces_modify` | Chỉnh trên mặt | Chỉnh đường vẽ trên mặt cong: rê chuột lên đường rồi kéo, thêm hay bớt điểm. |  |
| 28 | `loft_along_path` | Loft theo đường | Dựng loft giữa các tiết diện đặt dọc đường dẫn, chuyển dần từ tiết diện này sang tiết diện kế. |  |
| 29 | `sweep_rails` | Quét theo ray | Quét một hay nhiều tiết diện giữa 2 đường ray, tiết diện giãn theo khoảng cách hai ray. Chọn 2 đường ray trước hay bấm sau khi bật lệnh. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 30 | `rail_revolve` | Xoay theo ray | Xoay một tiết diện quanh tâm của đường ray, tiết diện co giãn để đầu của nó chạy theo ray, dựng các hình như chụp đèn, bình. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 31 | `tufted_inflate` | Thổi phồng chần nút | Thổi phồng mặt phẳng giữa viền và các điểm ghim, như đệm chần nút hay vỏ mái trên cột. Bấm một mặt phẳng làm mặt bằng để bắt đầu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 32 | `multi_inflate` | Thổi phồng gợn sóng | Thổi phồng lưới hở hay vòng cạnh kín thành sóng: mỗi lần bấm thêm một độ phồng ở tâm và đẩy các lần trước ra ngoài, xen dương âm thì thành g… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 33 | `hedra_star` | Đa diện sao | Vẽ group đa diện sao: sao nhỏ dựng trên khối mười hai mặt hay sao lớn dựng trên khối hai mươi mặt. Thông số vẫn sửa được trong Entity Info. |  |
| 34 | `shader` | Shader | Vẽ quả cầu thử gồm vỏ khoét, lõi và đế thành các group riêng, để kiểm vật liệu, ánh sáng và tỉ lệ. Thông số vẫn sửa được trong Entity Info. |  |
| 35 | `cube_3_point` | Lập phương 3 điểm | Vẽ group hình lập phương từ 3 điểm đặt cạnh đáy và chiều sâu, rồi chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 36 | `diagonal_cube` | Lập phương đường chéo | Vẽ group hình lập phương từ 2 góc đối diện bấm trong không gian 3D; góc nằm trên mặt phẳng đáy thì bước sau hỏi chiều cao. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 37 | `hedra_cube_octa` | Lập phương bát diện | Vẽ group khối lập phương từ chỗ đặt hay tâm và bán kính. |  |
| 38 | `tube` | Trụ rỗng | Vẽ group trụ rỗng từ tâm đáy, bán kính ngoài, bán kính trong và chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 39 | `capsule` | Viên nang | Vẽ group viên nang hai đầu bán cầu từ tâm đáy, bán kính và chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 40 | `spindle` | Con suốt | Vẽ group con suốt hình trụ có nắp hình nón từ tâm đáy, bán kính, chiều cao và chiều cao nắp. Thông số vẫn sửa được trong Entity Info. |  |
| 41 | `polygon_prism` | Lăng trụ đa giác | Vẽ group lăng trụ đa giác đều từ tâm đáy, bán kính và chiều cao, có thể bo cạnh bên. Thông số vẫn sửa được trong Entity Info. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 42 | `triangular_prism` | Lăng trụ tam giác | Vẽ group lăng trụ tam giác từ 3 điểm đáy hay 3 chiều dài cạnh gõ vào, rồi chiều cao. Thông số vẫn sửa được trong Entity Info. |  |
| 43 | `hedra_dodec_icos` | Dodeca Icosa | Vẽ group khối mười hai mặt từ chỗ đặt hay tâm và bán kính. Biến dần sang khối hai mươi mặt hay các dạng cụt trong Entity Info. |  |
| 44 | `torus_knot` | Nút xuyến | Vẽ group nút xuyến từ tâm, bán kính và bán kính ống. Thông số vẫn sửa được trong Entity Info. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 45 | `hedra_tetra` | Tứ diện | Vẽ group tứ diện từ chỗ đặt hay tâm và bán kính. Biến dần sang khối đối ngẫu, khối bát diện hay các dạng cụt trong Entity Info. |  |
| 46 | `hedra_rhombic` | Đa diện thoi | Vẽ group đa diện 12 hay 30 mặt hình thoi từ chỗ đặt hay tâm và bán kính. Thông số vẫn sửa được trong Entity Info. |  |

## Tab Edit (31 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `cut_with_base_point` | Cắt kèm điểm mốc | Cắt vùng chọn sau khi bấm một điểm mốc, để lệnh Dán đặt vật theo đúng điểm đó. |  |
| 2 | `copy_with_base_point` | Chép kèm điểm mốc | Chép vùng chọn sau khi bấm một điểm mốc, để lệnh Dán đặt vật theo đúng điểm đó. |  |
| 3 | `sk_paste_in_place` | Dán tại chỗ | Dán nội dung bảng tạm vào đúng vị trí lúc cắt hay chép. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 4 | `paste_as_group` | Dán thành group | Dán bảng tạm thành một group, đặt theo điểm mốc nếu vừa Chép hay Cắt kèm điểm mốc. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 5 | `paste_as_component` | Dán thành component | Dán bảng tạm thành một component, đặt theo điểm mốc nếu vừa Chép hay Cắt kèm điểm mốc. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 6 | `hide_overlap` | Ẩn chỗ giáp | Ẩn cạnh và mặt ở chỗ group hoặc component chạm hay chồng lên nhau, để trông như một khối liền mà vẫn là vật riêng. |  |
| 7 | `hide_edges_deep` | Ẩn cạnh sâu | Ẩn mọi cạnh trong vùng chọn ở mọi cấp lồng, giữ cạnh viền tới khi chạy lệnh lần nữa. Chưa chọn gì thì bấm một vật để ẩn cạnh của vật đó. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 8 | `hide_faces_deep` | Ẩn mặt sâu | Ẩn mọi mặt trong vùng chọn ở mọi cấp lồng, cạnh vẫn hiện. Chưa chọn gì thì bấm một vật để ẩn mặt của vật đó. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 9 | `sk_unhide_all` | Hiện lại tất cả | Hiện lại mọi vật đang ẩn trong ngữ cảnh đang mở. | lệnh gốc SketchUp gói lại |
| 10 | `unhide_deep` | Hiện lại sâu | Hiện lại mọi vật đang ẩn trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 11 | `lock_all` | Khóa tất cả | Khóa mọi group và component trong ngữ cảnh đang mở. |  |
| 12 | `lock_deep` | Khóa sâu | Khóa mọi group và component trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 13 | `sk_unlock` | Mở khóa | Mở khóa group và component đang khóa trong vùng chọn. | lệnh gốc SketchUp gói lại |
| 14 | `sk_unlock_all` | Mở khóa tất cả | Mở khóa mọi group và component đang khóa trong ngữ cảnh đang mở. | lệnh gốc SketchUp gói lại |
| 15 | `unlock_deep` | Mở khóa sâu | Mở khóa mọi group và component đang khóa trong vùng chọn hay cả model ở mọi cấp lồng. |  |
| 16 | `freeze_selection` | Đóng băng | Đóng băng vật đang chọn: vật vẫn hiện nhưng không chọn được, lệnh chạy trên cả model hay bên trong group cũng bỏ qua. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 17 | `freeze_all` | Đóng băng tất cả | Đóng băng mọi vật trong ngữ cảnh đang mở để vật vẫn hiện mà không chọn được. |  |
| 18 | `freeze_deep` | Đóng băng sâu | Đóng băng mọi vật trong vùng chọn hay cả model ở mọi cấp lồng, cả bên trong group và component. Group, component đang khóa giữ nguyên. |  |
| 19 | `unfreeze` | Bỏ đóng băng | Tô sáng mọi vật đang đóng băng ở mọi cấp lồng, bấm một vật để bỏ đóng băng. |  |
| 20 | `unfreeze_all` | Bỏ đóng băng tất cả | Bỏ đóng băng mọi vật đang đóng băng trong cả model. |  |
| 21 | `active_tag` | Tag hiện hành | Thêm tag mới tên lần lượt Tag 1, Tag 2 rồi đặt làm tag hiện hành. |  |
| 22 | `isolate_tag` | Cô lập tag | Ẩn mọi tag trừ tag hiện hành và Untagged, tắt thì trả lại ẩn hiện tag như cũ. |  |
| 23 | `tag_deep` | Gán tag sâu | Gán tag hiện hành cho mọi thứ trong vùng chọn ở mọi cấp lồng, kể cả mặt và cạnh. |  |
| 24 | `untag` | Bỏ tag | Bỏ tag vật đang chọn, chuyển về Untagged. Vật bên trong group và component giữ nguyên tag. |  |
| 25 | `untag_deep` | Bỏ tag sâu | Bỏ tag vùng chọn ở mọi cấp lồng, chuyển mọi thứ về Untagged. Lệnh tách riêng group dùng chung để bản sao ngoài vùng chọn giữ nguyên tag. |  |
| 26 | `export_tags` | Xuất tag | Xuất danh sách tag kèm màu, kiểu nét và thư mục ra tệp. |  |
| 27 | `export_to_clipboard` | Xuất ra bảng tạm | Xuất danh sách tag kèm màu, kiểu nét và thư mục ra bảng tạm để đưa sang model khác bằng lệnh Nhập từ bảng tạm. |  |
| 28 | `import_tags` | Nhập tag | Nhập danh sách tag đã lưu vào model, tạo tag và thư mục còn thiếu. |  |
| 29 | `saved_axes` | Trục đã lưu | Lưu trục vẽ hiện tại vào model, đặt tên lần lượt Trục 1, Trục 2. Chọn trục đã lưu trong danh sách để chuyển sang. |  |
| 30 | `reset_axes` | Đặt lại trục | Đặt lại trục vẽ về gốc tọa độ model và hướng mặc định. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 31 | `next_axes` | Trục tiếp | Tiến trục vẽ tới lần đổi kế tiếp sau khi đã dùng lệnh Trục trước, mỗi lần bấm tiến một lần đổi. |  |

## Tab File (36 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `new_from_current` | Mới từ tệp hiện tại | Tạo model mới chưa đặt tên từ model đang mở, giữ đơn vị, style, tag và cài đặt, bỏ hình học, component, vật liệu và scene. |  |
| 2 | `new_from_selection` | Mới từ vùng chọn | Tạo model mới chưa đặt tên từ model đang mở, chỉ chứa vùng chọn ở đúng vị trí cũ, cùng đơn vị, style, tag và cài đặt. |  |
| 3 | `open_plugins_folder` | Mở thư mục Plugins | Mở thư mục Plugins của phiên bản SketchUp đang chạy. |  |
| 4 | `open_current_folder` | Mở thư mục hiện tại | Mở thư mục chứa tệp model hiện tại. |  |
| 5 | `save_incremental` | Lưu bản kế tiếp | Lưu model thành tệp mới mang số phiên bản kế tiếp trong cùng thư mục và làm việc tiếp trên tệp đó. |  |
| 6 | `save_as_older` | Lưu thành bản cũ | Lưu bản sao model ở định dạng SketchUp cũ hơn, cũ nhất là SketchUp 3. Lệnh nhớ phiên bản và thư mục cho lần sau. |  |
| 7 | `sk_save_as_new` | Lưu thành tệp mới | Lưu model với tên tệp mới và làm việc tiếp trên tệp mới. | lệnh gốc SketchUp gói lại |
| 8 | `sk_recent_file` | Tệp gần đây | Mở model gần đây nhất, trừ model đang mở. Mũi tên liệt kê các model gần đây. | lệnh gốc SketchUp gói lại |
| 9 | `save_snapshot` | Lưu snapshot | Lưu bản sao model kèm thời điểm vào thư mục con Snapshots, tệp hiện tại vẫn mở. |  |
| 10 | `sk_revert` | Hoàn nguyên | Hoàn nguyên model về bản lưu gần nhất, bỏ mọi thay đổi chưa lưu. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 11 | `import_3d` | Nhập 3D | Nhập model 3D ở nhiều định dạng như MAX, FBX, RVT, IFC, nhập được nhiều tệp một lúc và từ tệp nén. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 12 | `import_3d_from_clipboard` | Nhập 3D từ bảng tạm | Nhập model 3D và tệp nén đã chép vào bảng tạm, như khi thả các tệp đó lên thanh công cụ. |  |
| 13 | `sk_legacy_import` | Nhập kiểu cũ | Nhập tệp bằng bộ nhập có sẵn của SketchUp, như bản vẽ CAD, model 3D hay ảnh. | lệnh gốc SketchUp gói lại |
| 14 | `import_2d` | Nhập 2D | Nhập bản vẽ 2D và ảnh như DWG, DXF, PNG, JPG, nhập được nhiều tệp một lúc. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 15 | `import_2d_from_clipboard` | Nhập 2D từ bảng tạm | Nhập tệp 2D đã chép vào bảng tạm, hay ảnh đã chép, như ảnh trên trang web, dưới dạng JPG. |  |
| 16 | `import_survey_points` | Nhập điểm khảo sát | Nhập bảng tọa độ khảo sát thành điểm dựng đánh số, đường ranh kèm diện tích, hay cả hai. |  |
| 17 | `create_cutout` | Tạo Cutout | Cắt ảnh PNG hay ảnh đang chọn theo viền thành cạnh, mặt hay component 2D quay về camera. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 18 | `sk_export_3d` | Xuất 3D | Xuất model ra định dạng 3D như DWG, FBX, OBJ hay STL. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `export_selection` | Xuất vùng chọn | Xuất vùng chọn ra tệp SketchUp riêng, giữ đúng vị trí trong model. |  |
| 20 | `export_components` | Xuất component | Xuất từng group hoặc component đang chọn thành một tệp SketchUp riêng, lưu vào thư mục chỉ định. |  |
| 21 | `sk_export_2d` | Xuất 2D | Xuất khung nhìn ra ảnh hay tệp vector 2D. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 22 | `sk_export_section_slice` | Xuất lát cắt | Xuất lát cắt tại mặt cắt đang bật thành bản vẽ 2D DWG hay DXF. | lệnh gốc SketchUp gói lại |
| 23 | `export_camera_images` | Xuất ảnh camera | Xuất ảnh PNG của mọi camera hay camera đang chọn vào thư mục chỉ định, mỗi ảnh theo cỡ ảnh và tên của camera đó. Ảnh không có hình camera. |  |
| 24 | `sk_send_to_layout` | Gửi sang LayOut | Gửi model đã lưu sang LayOut để tạo tài liệu mới. | lệnh gốc SketchUp gói lại |
| 25 | `send_selected_to_layout` | Gửi vùng chọn sang LayOut | Chỉ gửi vật đang chọn sang LayOut để tạo tài liệu mới, không cần lưu model. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 26 | `set_print_scale` | Đặt tỉ lệ in | Hỏi tỉ lệ như 1:50, khổ giấy và hướng giấy, rồi thu phóng góc nhìn chiếu song song để in đúng tỉ lệ đó. |  |
| 27 | `copy_file_to_clipboard` | Chép tệp vào bảng tạm | Chép tệp model vào bảng tạm để dán vào khung chat hay thư mục, kể cả thay đổi chưa lưu. |  |
| 28 | `sk_open_online` | Mở trực tuyến | Mở model lưu trong một dự án Trimble Connect. | lệnh gốc SketchUp gói lại |
| 29 | `sk_save_online` | Lưu trực tuyến | Lưu model vào một dự án Trimble Connect. | lệnh gốc SketchUp gói lại |
| 30 | `sk_save_a_copy_online` | Lưu bản sao trực tuyến | Chép model vào một dự án Trimble Connect, tệp hiện tại vẫn mở. | lệnh gốc SketchUp gói lại |
| 31 | `sk_import_online` | Nhập trực tuyến | Nhập tệp từ một dự án Trimble Connect vào model. | lệnh gốc SketchUp gói lại |
| 32 | `sk_share_model` | Chia sẻ model | Chia sẻ model lên 3D Warehouse. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 33 | `sk_share_component` | Chia sẻ component | Chia sẻ component đang chọn lên 3D Warehouse. | lệnh gốc SketchUp gói lại |
| 34 | `sk_share_link` | Chia sẻ liên kết | Chia sẻ liên kết tới model qua Trimble Connect. | lệnh gốc SketchUp gói lại |
| 35 | `model_purge` | Dọn model | Dọn mọi component, tag, vật liệu, style và môi trường không dùng, rồi chạy Fix Problems để kiểm và sửa lỗi model. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 36 | `statistics` | Statistics | Mở trang Statistics của Model Info, gồm số lượng thực thể của model, Purge Unused và Fix Problems. |  |

## Tab Geometry (55 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `edit_vertices` | Sửa đỉnh | Dời, xoay và co giãn đỉnh bằng gizmo có vùng ảnh hưởng mềm cho hình hữu cơ. Xóa đỉnh vẫn giữ nguyên hình. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 2 | `merge_vertices` | Gộp đỉnh | Gộp hai đỉnh được bấm thành một, tại đỉnh thứ hai hay tại trung điểm của chúng. |  |
| 3 | `round_coordinates` | Làm tròn tọa độ | Làm tròn tọa độ đỉnh về bội số gần nhất của một bước như 1 mm, xem trước rồi nhấn Enter. |  |
| 4 | `delete_vertex` | Xóa đỉnh | Xóa đỉnh được bấm, kể cả trong group, rồi nối các đỉnh kề để cạnh và mặt vẫn khép kín, hay xóa đỉnh cùng các cạnh nối vào đỉnh đó. |  |
| 5 | `offset_single_edge` | Offset một cạnh | Offset cạnh được bấm ngang qua mặt chứa cạnh đó theo khoảng cách gõ vào, cắt gọn theo viền mặt. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 6 | `offset_loop` | Offset vòng | Offset bản sao của vòng cạnh dưới con trỏ dọc theo dải tứ giác, theo khoảng cách kéo hay gõ vào. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 7 | `surfaces_offset` | Offset trên mặt | Offset viền một vùng trên mặt cong vào trong hay ra ngoài, dọc theo mặt. Bấm mặt để lấy vùng chứa nó; viền gần con trỏ nhất được offset. |  |
| 8 | `extend_and_trim` | Kéo dài và xén | Kéo dài cạnh tới viền kế tiếp, hay xén cạnh giữa 2 giao điểm. Bấm lại đúng đầu cạnh đó để kéo dài tới viền sau. |  |
| 9 | `connect_edges` | Nối cạnh | Nối các cạnh đã chọn hay đã bấm của lưới tứ giác bằng vòng cạnh mới chạy ngang qua các tứ giác, xem trước rồi nhấn Enter. |  |
| 10 | `insert_loop` | Chèn vòng | Chèn vòng cạnh ngang qua lưới tứ giác tại cạnh dưới con trỏ, hay xóa một vòng. |  |
| 11 | `purge_stray` | Dọn cạnh rời | Dọn cạnh không giáp mặt nào. |  |
| 12 | `purge_coplanar` | Dọn cạnh đồng phẳng | Dọn mọi cạnh nằm giữa hai mặt đồng phẳng, bất kể vật liệu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 13 | `purge_triangle` | Dọn tam giác | Dọn cạnh chéo chia tứ giác phẳng thành hai tam giác, để mỗi tứ giác trở lại thành một mặt. |  |
| 14 | `doodle_edges` | Vẽ nguệch ngoạc | Vẽ nguệch ngoạc cạnh thành mây, bụi cây, sóng, răng cưa, gai, giấy xé hay lông, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 15 | `revert_doodle` | Hoàn nguyên nét gốc | Hoàn nguyên nét nguệch ngoạc về nét gốc, giữ mặt và vật liệu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `square_to_axes` | Nắn theo trục | Nắn các cạnh đã chọn hơi lệch trục về đúng hướng X, Y hay Z. |  |
| 17 | `straighten_edges` | Nắn thẳng cạnh | Nắn chuỗi cạnh gần thẳng thành một đường thẳng nối hai đầu. |  |
| 18 | `weld_edges` | Hàn cạnh | Hàn từng chuỗi cạnh liền nhau trong vùng chọn thành một đường cong, giữ nguyên mặt kề và vật liệu. |  |
| 19 | `weld_to_arcs` | Hàn thành cung | Đổi chuỗi cạnh nằm trên đường tròn thành cung, đường tròn hay đa giác thật có bán kính sửa được, rồi hàn các cạnh còn lại thành đường cong.… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 20 | `rebuild_curves` | Dựng lại đường cong | Dựng lại đường cong và chuỗi cạnh thành các đoạn đều theo số đoạn hay chiều dài đoạn, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 21 | `simplify_curves` | Rút gọn đường cong | Rút gọn đường cong và chuỗi cạnh dày đỉnh theo góc hay dung sai, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 22 | `smooth_curves` | Làm mượt đường cong | Làm mượt từng chuỗi cạnh gãy khúc thành spline nằm trong đường gốc hay đi qua các đỉnh của đường gốc, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 23 | `vector_push_pull` | Đẩy kéo theo vectơ | Đẩy hay kéo mặt theo hướng đặt bằng hai cú bấm, vẫn giữ mặt liền với các mặt xung quanh. |  |
| 24 | `round_push_pull` | Đẩy kéo bo tròn | Đẩy hay kéo một mặt cong mà vẫn giữ các mặt liền nhau, lấp khe ở các cạnh sắc bằng dải bo tròn. |  |
| 25 | `follow_push_pull` | Đẩy kéo bám cạnh | Đẩy hay kéo mặt, các góc mặt trượt dọc cạnh kề để phần vuốt côn và độ dốc chạy tiếp. |  |
| 26 | `random_push_pull` | Đẩy kéo ngẫu nhiên | Đẩy hay kéo mỗi mặt đã chọn hay được bấm một khoảng ngẫu nhiên trong giới hạn đặt sẵn, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 27 | `roughen_faces` | Làm nhám mặt | Làm nhám các mặt đã chọn bằng cách chia nhỏ rồi dời đỉnh ngẫu nhiên, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 28 | `step_push_pull` | Đẩy kéo bậc | Đẩy kéo các mặt theo thứ tự con trỏ đi qua, mỗi mặt xa hơn mặt trước một bước. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 29 | `divide_grid` | Chia lưới | Chia mặt thành lưới theo cỡ ô hay số ô, cắt gọn theo viền mặt, hàng chạy ngang và cột chạy lên theo dốc. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 30 | `quick_split` | Tách nhanh | Tách mặt dạng vành và dạng dải thành các mảnh đều, xem trước ngay khi rê chuột. |  |
| 31 | `split_by_uv` | Tách theo UV | Tách mặt được bấm, hay mọi mặt đã chọn cùng lúc, theo đường biên các ô texture thành gạch, ván hay tấm. |  |
| 32 | `split_by_material` | Tách theo vật liệu | Tách group được bấm, hay mọi group đã chọn cùng lúc, thành các group riêng, mỗi vật liệu mặt một group. |  |
| 33 | `create_boundary_face` | Tạo mặt viền | Tạo mặt từ viền kín nhỏ nhất bao quanh điểm được bấm, kể cả chỗ các cạnh chồng nhau. |  |
| 34 | `flip_faces_out` | Lật mặt ra ngoài | Lật mặt để mọi solid quay mặt trước ra ngoài, ở mọi cấp lồng. |  |
| 35 | `flip_back_faces` | Lật mặt sau | Lật mọi mặt đang quay mặt sau về phía camera. |  |
| 36 | `purge_faces` | Dọn mặt | Dọn mặt kẹt bên trong solid, mặt có viền hở và mặt rời trong một bước, cùng các cạnh chỉ thuộc các mặt đó. |  |
| 37 | `delete_inner_faces` | Xóa mặt trong | Xóa mặt kẹt bên trong solid, cùng các cạnh chỉ thuộc các mặt đó. |  |
| 38 | `delete_open_faces` | Xóa mặt hở | Xóa mặt có viền hở, lặp lại tới khi chỉ còn các vỏ kín, cùng các cạnh chỉ thuộc các mặt đó. |  |
| 39 | `delete_stray_faces` | Xóa mặt rời | Xóa mặt rời không chạm mặt nào khác, kèm cạnh của mặt đó. |  |
| 40 | `delete_all_faces` | Xóa mọi mặt | Xóa mọi mặt trong vùng chọn hay ngữ cảnh đang mở, giữ lại cạnh. |  |
| 41 | `smooth_quads` | Làm mềm tứ giác | Làm mềm đường chéo của các cặp tam giác phẳng để lưới tam giác trông như tứ giác, xem trước rồi nhấn Enter. |  |
| 42 | `soften_coplanar` | Làm mềm đồng phẳng | Làm mềm mọi cạnh cứng giữa hai mặt đồng phẳng ở mọi cấp lồng, để nguyên các cạnh khác. |  |
| 43 | `harden_borders` | Làm cứng viền | Làm cứng mọi cạnh mềm giữa hai vật liệu khác nhau ở mọi cấp lồng, để nguyên các cạnh khác. |  |
| 44 | `flatten` | Ép phẳng | Ép phẳng vùng chọn về giá trị X, Y hay Z của điểm được bấm hay số gõ vào, rồi dựng lại mặt. |  |
| 45 | `reduce_model` | Giảm lưới model | Giảm lưới các vật đã chọn trong khung xem trước 3D, mỗi vật một mức giảm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 46 | `subdivide_mesh` | Chia nhỏ lưới | Chia nhỏ lưới tứ giác của các group đã chọn thành mặt cong mịn có nếp gấp sắc, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 47 | `check_solid` | Kiểm tra solid | Kiểm tra vì sao các group đã chọn không phải solid, đánh số từng lỗi trên khung nhìn theo màu của loại lỗi. |  |
| 48 | `relax_mesh` | Làm đều lưới | Làm đều lưới đã chọn bằng cách dàn đều khoảng cách giữa các đỉnh, giữ nguyên viền, xem trước rồi nhấn Enter. |  |
| 49 | `smooth_mesh` | Làm mượt lưới | Làm mượt chỗ gồ ghề, nhấp nhô của lưới đã chọn, giữ nguyên viền, xem trước rồi nhấn Enter. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 50 | `split_into_bars` | Tách thành thanh | Tách khung kín hay thanh gấp thành các thanh thẳng rời tại các góc, cắt xéo hay cắt đối đầu cho thanh dài hoặc thanh ngắn chạy suốt. |  |
| 51 | `slice_evenly` | Cắt lớp đều | Cắt lớp các vật đã chọn thành các phần bằng nhau hay theo bước cố định. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 52 | `sculpt_mesh` | Nặn lưới | Nặn lưới bằng cách kéo cọ trên mặt để đẩy, kéo, làm mượt, ép phẳng hay nắm kéo đỉnh. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 53 | `union` | Hợp khối | Hợp các solid thành một, gộp phần chồng nhau và dọn đường nối đồng phẳng, giữ vật liệu, texture và cạnh mềm. |  |
| 54 | `subtract` | Trừ khối | Trừ solid bằng một solid khác, solid cắt bị xóa và mặt ở vết cắt nhận vật liệu của nó. |  |
| 55 | `outer_shell` | Vỏ ngoài | Hợp các solid đã chọn, hay các solid lồng trong một vật, thành một vỏ và xóa mọi thứ nằm kín bên trong như hốc rỗng và phần khuất. |  |

## Tab Material (41 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `create_material_from_clipboard` | Tạo vật liệu từ bảng tạm | Tạo vật liệu từ ảnh hay tệp ảnh đã chép vào bảng tạm rồi bật Paint Deep với vật liệu đầu tiên. |  |
| 2 | `isolate_material` | Cô lập vật liệu | Chỉ hiện vật và mặt dùng vật liệu của vùng chọn. Chế độ Một mặt cô lập vật liệu của mặt đã bấm, kể cả mặt trong group đang đóng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 3 | `purge_material` | Dọn vật liệu | Dọn vật liệu không còn dùng trong model. |  |
| 4 | `remove_material` | Gỡ vật liệu | Gỡ vật liệu của mặt đã bấm khỏi model. Mọi thứ tô vật liệu này trở về vật liệu mặc định. |  |
| 5 | `paint_deep` | Tô sâu | Tô mọi mặt bên trong group hoặc component đã bấm ở mọi cấp lồng, hoặc tô mặt, cạnh đã bấm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 6 | `bake_paint` | Chốt vật liệu | Chốt vật liệu của group và component đã chọn vào mặt chưa tô bên trong. |  |
| 7 | `unbake_paint` | Bỏ chốt vật liệu | Trả vật liệu đã chốt vào mặt về group và component đã chọn, các mặt đó trở lại không tô. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 8 | `unpaint_deep` | Bỏ sâu | Bỏ vật liệu khỏi mặt, cạnh, group và component trong vùng chọn ở mọi cấp lồng. |  |
| 9 | `unpaint_faces` | Bỏ ở mặt | Bỏ vật liệu của mặt và cạnh trong vùng chọn ở mọi cấp lồng, giữ vật liệu của group. |  |
| 10 | `unpaint_groups` | Bỏ ở group | Bỏ vật liệu của group và component trong vùng chọn ở mọi cấp lồng, giữ vật liệu của mặt. |  |
| 11 | `unpaint_back_faces` | Bỏ ở mặt sau | Bỏ vật liệu mặt sau trong vùng chọn ở mọi cấp lồng, giữ vật liệu mặt trước. |  |
| 12 | `fix_reversed_faces` | Sửa mặt bị đảo | Sửa mặt chỉ tô ở mặt sau, đưa vật liệu sang mặt trước mà vẻ ngoài không đổi. |  |
| 13 | `random_paint` | Tô ngẫu nhiên | Tô từng mặt, group và component đã chọn bằng một vật liệu chọn ngẫu nhiên trong các vật liệu dùng gần nhất, từ 2 tới 6 vật liệu chỉnh bằng t… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 14 | `random_shade` | Tô sắc ngẫu nhiên | Tô từng mặt, group và component đã chọn bằng một sắc độ ngẫu nhiên của chính vật liệu đó, giữ texture gốc, chỉ lệch nhẹ tông màu, độ bão hòa… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 15 | `edit_texture` | Sửa texture | Sửa texture của mặt đã bấm trong một bảng: độ sáng, tương phản, màu, độ nét, làm liền mạch và xóa vết. |  |
| 16 | `edit_texture_with` | Sửa texture bằng ứng dụng khác | Mở texture của mặt đã bấm thành tệp ảnh trong ứng dụng được chọn. Mỗi lần lưu ảnh ở đó, texture trong model tự cập nhật. |  |
| 17 | `resize_textures` | Đổi cỡ texture | Giảm cỡ ảnh texture quá lớn mà không đổi kích thước texture trong model, có giữ bản sao lưu để khôi phục. |  |
| 18 | `export_textures` | Xuất texture | Xuất mọi ảnh texture của model ra một thư mục để chỉnh sửa. |  |
| 19 | `import_textures` | Nhập texture | Nhập ảnh texture đã sửa từ thư mục xuất, giữ kích thước texture trong model. |  |
| 20 | `checker_map` | Ô bàn cờ | Tạm thay vật liệu của vật đã chọn bằng ô bàn cờ để kiểm tra cách chiếu texture, bấm lần nữa để trả lại. Tệp đã lưu vẫn giữ vật liệu gốc. |  |
| 21 | `fit_texture` | Đặt vừa texture | Kéo giãn một ô ảnh texture cho khít từng mặt đã chọn, hoặc mặt đã bấm khi chưa chọn mặt nào. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 22 | `reset_uv` | Đặt lại UV | Đặt lại UV của texture trên mặt đã chọn về mặc định, ở mọi cấp lồng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 23 | `shuffle_texture` | Xáo texture | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo cả hai hướng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 24 | `shuffle_texture_u` | Xáo texture U | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo chiều rộng ảnh. |  |
| 25 | `shuffle_texture_v` | Xáo texture V | Xáo texture trên từng mặt đã chọn bằng khoảng lệch ngẫu nhiên theo chiều cao ảnh. |  |
| 26 | `rotate_texture` | Xoay texture | Xoay texture trên mặt đã chọn bằng cách kéo vòng tròn quanh tâm vùng chọn. |  |
| 27 | `rotate_texture_45` | Xoay texture 45 | Xoay texture 45 độ ngược chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 28 | `rotate_texture_n45` | Xoay texture -45 | Xoay texture 45 độ theo chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 29 | `rotate_texture_90` | Xoay texture 90 | Xoay texture 90 độ ngược chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 30 | `rotate_texture_n90` | Xoay texture -90 | Xoay texture 90 độ theo chiều kim đồng hồ trên mặt đã chọn, ở mọi cấp lồng. |  |
| 31 | `align_texture` | Căn texture | Căn cạnh dài của texture theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 32 | `align_texture_along_width` | Căn texture theo chiều rộng | Căn texture để chiều rộng chạy theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. |  |
| 33 | `align_texture_along_height` | Căn texture theo chiều cao | Căn texture để chiều cao chạy theo cạnh dài nhất của từng mặt đã chọn, đúng kích thước thật, ở mọi cấp lồng. |  |
| 34 | `object_mapping` | Texture theo vật | Chiếu texture kiểu hộp, trụ hay cầu lên từng vật đã chọn, tự chọn theo hình dáng của vật, đúng kích thước thật. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 35 | `box_mapping` | Texture hộp | Chiếu texture theo kiểu hộp lên mọi mặt của vật đã chọn, đúng kích thước thật, theo hướng xoay của từng vật. |  |
| 36 | `cylinder_mapping` | Texture trụ | Chiếu texture theo kiểu trụ quanh trục của từng vật đã chọn, tự tìm trục, đúng kích thước thật và không lộ đường nối quanh vật kín. |  |
| 37 | `sphere_mapping` | Texture cầu | Chiếu texture theo kiểu cầu quanh vật đã chọn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 38 | `planar_mapping` | Texture phẳng | Chiếu texture lên mặt đã chọn từ mặt phẳng đã bấm, từ camera hoặc theo một trục. Chưa chọn gì thì bấm thẳng vào mặt cần chiếu. |  |
| 39 | `surface_mapping` | Texture mặt cong | Trải texture lên mặt cong từ mặt đã bấm, liền mạch và không bị kéo giãn. Chọn mặt trước để giới hạn vùng trải. |  |
| 40 | `quad_mapping` | Texture lưới | Trải texture theo hàng và cột của lưới tứ giác như vòm hay loft. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 41 | `path_mapping` | Texture theo đường | Trải texture dọc theo đường dẫn trên mặt bất kỳ, như đường đi, lòng suối hay viền bồn hoa trên địa hình. | có thể đã có trong Công cụ dưới tên tiếng Anh |

## Tab Select (43 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `shrink` | Thu hẹp | Thu hẹp vùng chọn bằng cách bỏ mặt và cạnh ở viền, giữ trọn tứ giác. |  |
| 2 | `edge_ring` | Dải cạnh | Chọn dải cạnh trên lưới tứ giác ngang qua cạnh bấm trúng. Có cạnh chọn sẵn thì lệnh mở rộng từ các cạnh đó rồi kết thúc. |  |
| 3 | `get_border` | Lấy viền | Chọn viền của các mặt đang chọn, tức cạnh chỉ chạm một trong các mặt đó. Chưa chọn gì thì lấy viền mọi mặt trong ngữ cảnh đang mở. |  |
| 4 | `get_inner` | Lấy cạnh trong | Chỉ chọn cạnh chung của từ 2 mặt đang chọn trở lên. |  |
| 5 | `get_faces` | Lấy mặt | Chọn mặt dính vào cạnh đang chọn. |  |
| 6 | `coplanar_faces` | Mặt đồng phẳng | Chọn mặt cùng mặt phẳng với mặt đang chọn và nối liền qua cạnh chung. |  |
| 7 | `parallel_faces` | Mặt song song | Chọn mọi mặt trong ngữ cảnh đang mở quay cùng hướng với mặt đang chọn. |  |
| 8 | `opposite_faces` | Mặt ngược hướng | Chọn mọi mặt trong ngữ cảnh đang mở quay ngược hướng với mặt đang chọn. |  |
| 9 | `select_horizontal_edges` | Cạnh ngang | Chọn cạnh ngang trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 10 | `select_vertical_edges` | Cạnh đứng | Chọn cạnh đứng trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 11 | `select_sloped_edges` | Cạnh nghiêng | Chọn cạnh nghiêng, kể cả cạnh chỉ hơi nghiêng, trong vùng chọn hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 12 | `select_horizontal_faces` | Mặt ngang | Chọn mặt ngang như sàn và trần trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 13 | `select_sloped_faces` | Mặt nghiêng | Chọn mặt nghiêng như mái trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì. |  |
| 14 | `selection_sets` | Bộ chọn | Lưu vùng chọn vào model, tên lần lượt Bộ 1, Bộ 2. Chọn một bộ trong danh sách để chọn lại. |  |
| 15 | `sk_invert_selection` | Đảo vùng chọn | Đảo vùng chọn trong ngữ cảnh đang mở, chọn mọi thứ chưa chọn. | lệnh gốc SketchUp gói lại |
| 16 | `sk_select_none` | Bỏ chọn | Bỏ chọn mọi thứ trong model. | lệnh gốc SketchUp gói lại |
| 17 | `keep_only_edges` | Chỉ giữ cạnh | Chỉ giữ cạnh trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 18 | `keep_only_soft_edges` | Chỉ giữ cạnh mềm | Chỉ giữ cạnh mềm trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 19 | `keep_only_smooth_edges` | Chỉ giữ cạnh mịn | Chỉ giữ cạnh mịn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 20 | `keep_only_curves` | Chỉ giữ đường cong | Chỉ giữ cạnh thuộc đường cong như cung, đường tròn, nét vẽ tay, đường cong đã hàn. Không giữ đa giác. |  |
| 21 | `keep_only_polygons` | Chỉ giữ đa giác | Chỉ giữ cạnh của đa giác vẽ bằng lệnh Đa giác, kín hay hở. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 22 | `keep_only_faces` | Chỉ giữ mặt | Chỉ giữ mặt trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 23 | `keep_only_soft_faces` | Chỉ giữ mặt mềm | Chỉ giữ mặt có ít nhất một cạnh mềm. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 24 | `keep_only_smooth_faces` | Chỉ giữ mặt mịn | Chỉ giữ mặt có ít nhất một cạnh mịn. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 25 | `keep_only_guides` | Chỉ giữ đường dựng | Chỉ giữ đường dựng và điểm dựng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 26 | `keep_only_guide_lines` | Chỉ giữ đường dựng thẳng | Chỉ giữ đường dựng thẳng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 27 | `keep_only_guide_points` | Chỉ giữ điểm dựng | Chỉ giữ điểm dựng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 28 | `keep_only_containers` | Chỉ giữ vật chứa | Chỉ giữ group và component trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 29 | `keep_only_groups` | Chỉ giữ group | Chỉ giữ group trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 30 | `keep_only_components` | Chỉ giữ component | Chỉ giữ bản sao component trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 31 | `keep_only_dimensions` | Chỉ giữ kích thước | Chỉ giữ kích thước trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 32 | `keep_only_linear_dimensions` | Chỉ giữ kích thước thẳng | Chỉ giữ kích thước thẳng trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 33 | `keep_only_radial_dimensions` | Chỉ giữ kích thước bán kính | Chỉ giữ kích thước bán kính và đường kính trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 34 | `keep_only_text_labels` | Chỉ giữ nhãn chữ | Chỉ giữ nhãn chữ trong vùng chọn hiện tại, cả chữ có dẫn lẫn chữ trên màn hình. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 35 | `keep_only_single_text` | Chỉ giữ chữ đơn | Chỉ giữ chữ không có nét dẫn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 36 | `keep_only_leader_text` | Chỉ giữ chữ có dẫn | Chỉ giữ chữ có nét dẫn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 37 | `keep_only_images` | Chỉ giữ ảnh | Chỉ giữ ảnh trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 38 | `keep_only_section_planes` | Chỉ giữ mặt cắt | Chỉ giữ mặt cắt trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 39 | `keep_only_hidden` | Chỉ giữ vật ẩn | Chỉ giữ vật ẩn trong vùng chọn hiện tại. Chưa chọn gì thì lọc trên cả ngữ cảnh đang mở. |  |
| 40 | `same_material` | Cùng vật liệu | Chọn mọi mặt và vật dùng một trong các vật liệu của vùng chọn, tính cả hai phía của mặt. |  |
| 41 | `select_by_length` | Chọn theo chiều dài | Chọn cạnh theo chiều dài ngay khi gõ giá trị, trong các cạnh đang chọn, hay trong ngữ cảnh đang mở khi chưa chọn cạnh nào. |  |
| 42 | `same_size` | Cùng kích thước | Chọn mọi group và component có cùng kích thước thật với vùng chọn, bất kể góc xoay. Chưa chọn gì thì bấm một vật để lấy thuộc tính làm mẫu. |  |
| 43 | `select_by_area` | Chọn theo diện tích | Chọn mặt theo diện tích ngay khi gõ giá trị, trong các mặt đang chọn, hay trong ngữ cảnh đang mở khi chưa chọn mặt nào. |  |

## Tab Settings (22 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `megasu_changelog` | Nhật ký thay đổi Megasu | Mở nhật ký thay đổi của các phiên bản. |  |
| 2 | `import_settings` | Nhập cài đặt | Thay cài đặt bằng tệp đã lưu qua lệnh Xuất cài đặt và áp dụng ngay. Mã kích hoạt của máy này giữ nguyên. |  |
| 3 | `download_settings` | Tải cài đặt xuống | Thay cài đặt bằng bản đã lưu qua lệnh Tải cài đặt lên, sau khi hỏi, và áp dụng ngay. |  |
| 4 | `export_settings` | Xuất cài đặt | Lưu cài đặt, như tab tự tạo, bộ màu và tùy chọn công cụ, ra tệp để sao lưu hay chuyển sang máy khác. Mã kích hoạt không nằm trong tệp. |  |
| 5 | `upload_settings` | Tải cài đặt lên | Lưu cài đặt, như tab tự tạo, bộ màu và tùy chọn công cụ, lên tài khoản của mã kích hoạt này để máy khác dùng cùng mã tải về. |  |
| 6 | `reset_settings` | Đặt lại cài đặt | Đặt lại mọi cài đặt về mặc định sau khi hỏi, kể cả tab tự tạo, bộ màu và tùy chọn công cụ. Mã kích hoạt của máy này giữ nguyên. |  |
| 7 | `preview_color` | Màu xem trước | Đặt màu xem trước của công cụ trên khung nhìn. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 8 | `ribbon_accent` | Màu nhấn thanh công cụ | Đặt màu của thanh công cụ: màu nhấn, nền và chữ. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 9 | `ribbon_icon` | Icon thanh công cụ | Đặt màu icon trên thanh công cụ. Bấm một chấm để đổi màu, hoặc mở danh sách để chọn bộ màu có sẵn. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 10 | `tiny_size` | Cỡ rất nhỏ | Hạ thanh công cụ xuống thấp nhất để khung nhìn model rộng nhất. Nút giữ nguyên chiều rộng, nút xếp chồng thấp hơn. |  |
| 11 | `small_size` | Cỡ nhỏ | Hạ thấp thanh công cụ để khung nhìn model rộng hơn. Nút giữ nguyên chiều rộng, nút xếp chồng thấp hơn. |  |
| 12 | `medium_size` | Cỡ vừa | Dùng chiều cao thanh công cụ chuẩn. |  |
| 13 | `large_size` | Cỡ lớn | Tăng chiều cao thanh công cụ để nút xếp chồng thoáng hơn và vùng icon của nút lớn thành hình vuông. |  |
| 14 | `huge_size` | Cỡ rất lớn | Nâng thanh công cụ lên cao nhất để nút xếp chồng thoáng nhất. Nút lớn rộng hơn để vùng icon vẫn vuông. |  |
| 15 | `language_en` | English | Chuyển Megasu sang English. |  |
| 16 | `language_mixed` | Hỗn hợp | Giữ tên trên thanh công cụ bằng tiếng Anh, hiện tooltip, thông báo và hộp thoại bằng tiếng Việt. |  |
| 17 | `dark_mode` | Chế độ tối | Hiện thanh công cụ và cửa sổ SketchUp bằng màu tối: thanh tiêu đề, menu, toolbar SketchUp và khay. Khung nhìn model giữ nguyên kiểu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 18 | `light_mode` | Chế độ sáng | Hiện thanh công cụ và cửa sổ SketchUp bằng màu sáng. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `line_weight` | Độ dày nét | Đặt độ dày nét xem trước, từ 1 tới 5 điểm ảnh, nét phụ mảnh hơn theo cùng tỉ lệ. Kéo thanh trượt hay bấm vào số để gõ giá trị. |  |
| 20 | `face_opacity` | Độ đục mặt | Đặt độ đục mặt xem trước theo nấc từ 0 tới 10, mỗi nấc 10%, mặt nổi bật đậm hơn theo cùng tỉ lệ. Kéo thanh trượt hay bấm vào số để gõ nấc. |  |
| 21 | `handle_size` | Cỡ núm | Đặt cỡ núm tròn của lệnh Núm co giãn, từ 5 tới 21 điểm ảnh. Kéo thanh trượt hay bấm vào số để gõ giá trị. |  |
| 22 | `third_party_notices` | Giấy phép bên thứ ba | Hiện giấy phép và thông báo của các thành phần bên thứ ba, gồm Qt theo giấy phép GNU LGPL. |  |

## Tab Tools (42 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `move_to_origin` | Dời về gốc tọa độ | Dời vùng chọn để tâm khung bao nằm đúng gốc tọa độ của trục vẽ. |  |
| 2 | `nudge` | Nhích | Nhích vùng chọn từng bước cố định theo trục vẽ bằng phím mũi tên. Bước bằng 0 thì nhích một điểm ảnh. |  |
| 3 | `distribute` | Dàn đều | Dàn đều group và component dọc một trục, theo tổng chiều dài từ tâm vật đầu tới tâm vật cuối hoặc theo khe hở giữa hai vật kề nhau. |  |
| 4 | `exploded_view` | Bung rời | Bung các phần bên trong một group theo X, Y và Z bằng thanh trượt, các phần dời ngay trên model. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 5 | `place_on_face` | Đặt lên mặt | Đặt vùng chọn, hoặc group hay component vừa bấm, lên mặt được bấm sau đó, xoay cho trục Z trùng pháp tuyến mặt. |  |
| 6 | `place_by_brush` | Đặt bằng cọ | Đặt các bản sao ngẫu nhiên của vùng chọn theo nét cọ kéo trên mặt, mỗi bản đứng trên bề mặt. |  |
| 7 | `gravity` | Trọng lực | Thả group và component thẳng xuống mặt bên dưới, hoặc nâng lên tới khi chạm mặt bên trên, theo hình học thật. |  |
| 8 | `geometry_gravity` | Trọng lực hình học | Thả đỉnh, cạnh và mặt trong ngữ cảnh đang mở thẳng xuống mặt bên dưới, hoặc nâng lên tới khi chạm mặt bên trên. |  |
| 9 | `mate_faces` | Áp mặt | Áp mặt vừa bấm của một vật sát vào mặt của vật khác, tự xoay khi cần. |  |
| 10 | `lattice_deform` | Biến dạng lưới | Biến dạng group, component hoặc hình học bằng cách dời điểm của lưới 2 tới 4 điểm bao quanh vật, xem trước rồi nhấn Enter. |  |
| 11 | `spline_lattice` | Lưới spline | Biến dạng group, component hoặc hình học bằng lưới tới 16 điểm mỗi trục, mỗi điểm chỉ uốn phần gần nó, để uốn cục bộ dọc vật dài. |  |
| 12 | `attractor_rotate` | Xoay theo điểm hút | Xoay từng vật một góc thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 13 | `attractor_scale` | Co giãn theo điểm hút | Co giãn từng vật theo hệ số thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 14 | `attractor_move` | Dời theo điểm hút | Dời từng vật một khoảng thay đổi tùy khoảng cách tới một hay nhiều điểm hút, hoặc dọc một đường dẫn lấy từ cạnh hay đường cong. |  |
| 15 | `random_scale` | Co giãn ngẫu nhiên | Co giãn từng vật đã chọn theo hệ số ngẫu nhiên trong giới hạn đã đặt, mỗi trục một khoảng riêng hoặc đều cả ba trục. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `random_move` | Dời ngẫu nhiên | Dời từng vật đã chọn một khoảng ngẫu nhiên theo trục toàn cục hoặc trục cục bộ của từng vật. Mặt và cạnh liền nhau tính là một vật. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 17 | `align_by_points` | Căn theo điểm | Căn vùng chọn bằng cách khớp 1 tới 3 điểm nguồn với điểm đích, có thể kèm co giãn. |  |
| 18 | `mirror_3_points` | Đối xứng 3 điểm | Đối xứng vùng chọn qua mặt phẳng đi qua 3 điểm bấm, giữ hoặc thay bản gốc. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `reset_rotation` | Đặt lại góc xoay | Đặt lại góc xoay của group và component theo trục của ngữ cảnh đang mở, giữ vị trí và tỉ lệ. |  |
| 20 | `taper` | Vuốt côn | Vuốt côn vật bằng cách kéo một núm trên khung bao để đổi cỡ riêng phía đó, mọi đỉnh ở giữa dời theo tỉ lệ. |  |
| 21 | `bend_on_path` | Uốn theo đường | Uốn group hoặc component thẳng theo đường dẫn gồm các cạnh, giữ vật thẳng đứng trên đường dốc. |  |
| 22 | `bend_to_surface` | Uốn theo mặt | Uốn vật đã chọn từ một chữ nhật tham chiếu phẳng lên mặt cong lưới tứ giác để vật bám theo mặt: bấm chữ nhật rồi bấm mặt cong. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 23 | `repeat_step` | Lặp bước | Lặp lại phần dời, xoay và co giãn giữa 2 bản sao vừa bấm của một group hoặc component N lần, hoặc chia thành N bước. |  |
| 24 | `copy_multiple` | Chép nhiều | Chép vùng chọn từ một điểm gốc tới nhiều điểm bấm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 25 | `polar_array` | Mảng tròn | Chép vùng chọn quanh tâm vừa bấm, theo trọn vòng hoặc theo cung. Sau khi dựng, chọn mảng để đổi thông số trong Entity Info. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 26 | `path_array` | Mảng theo đường | Chép một group hoặc component dọc từng chuỗi cạnh hay viền mặt đã chọn, theo bước cố định hoặc bước tối đa. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 27 | `copy_relative` | Chép tương đối | Chép một vật nguồn lên từng đích đã chọn, giữ vị trí tương đối với một vật tham chiếu. |  |
| 28 | `copy_to_instances` | Chép lên bản sao | Chép một vật nguồn lên mọi bản sao của component tham chiếu, giữ vị trí tương đối. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 29 | `pattern_tile` | Ô lặp | Tạo ô lặp nhỏ nhất của một mặt đục lỗ thành component có chiều dày. |  |
| 30 | `pattern_guides` | Đường dựng ô lặp | Tạo đường dựng quanh ô lặp nhỏ nhất giữa các lỗ của một mặt. |  |
| 31 | `pick_stamp_profile` | Lấy hình dập | Lấy một mặt phẳng, hoặc đường viền phẳng lớn nhất của một group hay component, làm hình mẫu cho Dập hình và Dập mảng, đúng kích thước thật.… |  |
| 32 | `stamp_shape` | Dập hình | Dập hình mẫu ở Hình dập lên mặt phẳng hoặc mặt cong theo một chiều sâu: số dương làm nổi, số âm làm chìm hoặc khoét thủng, 0 chỉ in viền. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 33 | `stamp_array` | Dập mảng | Dập lặp hình mẫu ở Hình dập lên mặt theo lưới thẳng hoặc so le, làm nổi, làm chìm hoặc chỉ in viền như Dập hình, bám theo mặt cong. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 34 | `create_stamp_profile` | Tạo hình dập | Lưu một mặt phẳng, hoặc đường viền phẳng lớn nhất của một group hay component, đúng kích thước thật thành hình dập mới trong thư mục Saved,… |  |
| 35 | `edit_stamp` | Sửa dập | Sửa lỗ, núm hoặc dấu in do Dập hình tạo, hoặc hình của Dập mảng. |  |
| 36 | `replace_stamp` | Thay hình dập | Thay hình của từng dấu dập bấm vào, kể cả trong group, bằng hình dập đang dùng, giữ nguyên vị trí, độ sâu và các thiết lập. |  |
| 37 | `replace_all_stamps` | Thay hình dập hàng loạt | Bấm một dấu dập hoặc Dập mảng: mọi dấu dập và Dập mảng cùng hình, cùng cỡ, kể cả trong group, nhận hình dập đang dùng, giữ nguyên vị trí, độ… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 38 | `sweep_profile` | Quét tiết diện | Quét tiết diện đang dùng theo các điểm bấm của đường dẫn thành thanh, có xem trước trực tiếp. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 39 | `profile_along_path` | Tiết diện theo đường | Dựng ngay tiết diện đang dùng dọc các cạnh chọn sẵn, chưa chọn gì thì dọc chuỗi cạnh vừa bấm. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 40 | `create_profile` | Tạo tiết diện | Lưu một mặt phẳng, có thể có lỗ, hoặc tiết diện của một thanh thành tiết diện mới trong thư mục Saved, hỏi tên rồi đặt làm tiết diện đang dù… |  |
| 41 | `replace_profile` | Thay tiết diện | Thay tiết diện của từng thanh bấm vào, kể cả trong group, bằng tiết diện đang dùng cùng mọi thông số, giữ nguyên đường dẫn của thanh. |  |
| 42 | `replace_all_profiles` | Thay tiết diện hàng loạt | Bấm một thanh: mọi thanh cùng tiết diện trong model, ở mọi cấp lồng, nhận tiết diện đang dùng cùng mọi thông số, giữ nguyên đường dẫn. | có thể đã có trong Công cụ dưới tên tiếng Anh |

## Tab View (19 lệnh)

| STT | Mã lệnh | Tên (tiếng Việt trên máy) | Công dụng | Ghi chú |
|---|---|---|---|---|
| 1 | `floating_viewport` | Khung nhìn nổi | Mở khung nhìn thứ hai trong một cửa sổ riêng, kéo sang màn hình khác và đổi cỡ được. Khung mới bắt đầu nhìn từ trên xuống. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 2 | `sk_scene_tabs` | Tab scene | Bật tắt hàng tab scene phía trên khung nhìn. | lệnh gốc SketchUp gói lại; có thể đã có trong Công cụ dưới tên tiếng Anh |
| 3 | `text_labels` | Nhãn chữ | Hiện hay ẩn mọi chữ và nhãn trong model. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 4 | `sk_hide_rest` | Ẩn phần còn lại | Bật tắt ẩn phần còn lại của model khi đang mở một group hay component để sửa. | lệnh gốc SketchUp gói lại |
| 5 | `sk_hide_other_instances` | Ẩn bản sao khác | Bật tắt ẩn các bản sao khác của component khi đang mở một bản sao để sửa. | lệnh gốc SketchUp gói lại |
| 6 | `hide_fade` | Bỏ làm mờ | Thôi làm mờ phần còn lại của model khi đang mở group hay component để sửa, phần đó giữ đủ màu. |  |
| 7 | `sk_section_plane` | Mặt phẳng cắt | Đặt mặt cắt lên mặt được bấm. | lệnh gốc SketchUp gói lại |
| 8 | `section_box` | Hộp cắt | Tạo hộp cắt quanh vùng chọn hay cả model, có 6 mặt để kéo hay gõ số. Các hộp cắt và cặp mặt cắt khác thôi cắt. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 9 | `section_pair` | Cặp mặt cắt | Tạo cặp mặt cắt gồm hai mặt cắt ngược chiều, chỉ giữ phần model nằm giữa hai mặt. |  |
| 10 | `edit_section` | Sửa mặt cắt | Sửa mặt cắt, hộp cắt hay cặp mặt cắt: kéo hay gõ khoảng cách để dời mặt cắt, kéo các mặt của hộp hay cặp mặt cắt. |  |
| 11 | `align_section` | Căn mặt cắt | Xoay mặt cắt hay cặp mặt cắt sang hướng mới, giữ tên và trạng thái trong các scene. |  |
| 12 | `sk_shadows` | Bóng đổ | Bật tắt bóng đổ của mặt trời trong khung nhìn hiện tại. | lệnh gốc SketchUp gói lại |
| 13 | `saved_shadows` | Bóng đổ đã lưu | Lưu thiết lập bóng đổ hiện tại như giờ, ngày, độ sáng, độ tối, đặt tên lần lượt Bóng 1, Bóng 2. |  |
| 14 | `saved_fog` | Sương mù đã lưu | Lưu thiết lập sương mù hiện tại như khoảng cách, màu, đặt tên lần lượt Sương 1, Sương 2. Chọn sương mù đã lưu trong danh sách để áp dụng. |  |
| 15 | `edit_sun` | Sửa nắng | Bấm một điểm để đặt la bàn, rồi bấm hoặc kéo quanh nó, gõ góc hay kéo thanh trượt Góc hướng bắc để xoay mặt trời. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 16 | `edit_fog` | Sửa sương mù | Đặt chỗ sương mù bắt đầu và chỗ sương mù dày hẳn: bấm một điểm nơi sương bắt đầu, rồi một điểm nơi sương dày hẳn, hoặc kéo thanh trượt Khoản… | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 17 | `color_by_slope` | Màu theo độ dốc | Tô màu mặt trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì, theo khoảng độ dốc kèm chú giải. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 18 | `color_by_height` | Màu theo cao độ | Tô màu mặt trong vùng chọn, hay trong ngữ cảnh đang mở khi chưa chọn gì, theo dải cao độ kèm chú giải. Nhấn Enter để áp màu thành vật liệu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
| 19 | `attractor_color` | Màu theo điểm hút | Tô màu group, component đang chọn bằng dải màu chuyển theo khoảng cách tới điểm bấm. Nhấn Enter để giữ màu. | có thể đã có trong Công cụ dưới tên tiếng Anh |
