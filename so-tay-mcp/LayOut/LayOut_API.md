---
ten: LayOut - API (Ruby, C) va khi nao dung API thay chuot
cong_cu: LayOut Ruby API (module Layout trong SketchUp), LayOut C API (SketchUp SDK), Sketchup.send_to_layout
phien_ban_tham_chieu: SketchUp/LayOut 2027.0
nguon: ruby.sketchup.com (file.LayOut, Layout, Layout::Document, Layout::SketchUpModel, Layout::LinearDimension, Layout::Table, Sketchup.send_to_layout); extensions.sketchup.com/developers/layout_c_api; blog.sketchup.com (ABC's of LayOut's C API); ghi chu phat hanh 2024.0 toi 2027.0; doc ngay 21/12/2026
doc_khi: can tao, sua, xuat file .layout hang loat; quyet dinh lam bang API hay bang chuot; viet ma Ruby chay qua MCP (eval_ruby) de dung trang LayOut
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 04_Ket_noi_MCP.md, 06_Cach_lam_viec_va_chay_code.md, 07_Ho_so_do_go.md, LayOut/LayOut_Cong_cu.md, LayOut/LayOut_Cap_nhat.md]
---

# LayOut: API có gì, làm được gì, khi nào dùng thay chuột (cập nhật 24/12/2026)

Nhãn: [TL] theo trang chính thức; [CT] đã chạy trên máy anh; [SL] suy luận, chưa chạy thử; (chưa rõ). **Mã đã chạy thử nằm ở `06_Cach_lam_viec_va_chay_code.md` mục B5 (dựng trang), B6 (xuất PDF nét)**: dùng mã đó trước. Mã mẫu ở mục 4 dưới đây chưa chạy thử nguyên bài [SL], giữ lại cho phần B5 không có: khổ giấy mm, tỉ lệ, chiếu song song, nét vector; dựa trên tài liệu API và cách plugin VGD Scenes của anh đang gọi (`plugins/VGD_Scenes/runtime/vgd_scenes/sheet_builder.rb`).

## 1. LayOut có ba đường lập trình

| Đường | Chạy ở đâu | Làm được | Nguồn |
|---|---|---|---|
| **LayOut Ruby API** (module `Layout`) | Bên trong **SketchUp** (Ruby Console, plugin, MCP `eval_ruby`); có sẵn, không phải cài thêm | Tạo mới, mở, sửa, lưu file .layout; thêm trang, layer, viewport model, chữ, kích thước, nhãn, bảng, ảnh, hình; xuất PDF, JPG, PNG | [TL] ruby.sketchup.com, có từ LayOut 2018 |
| **LayOut C API** | Chương trình C/C++ riêng hoặc plugin SketchUp viết bằng C; tải trong SketchUp SDK (Windows 64-bit, Visual Studio 2019) | Đọc, ghi file .layout; xuất PDF | [TL] extensions.sketchup.com |
| **`Sketchup.send_to_layout(file)`** | Ruby trong SketchUp | Mở một file .skp hoặc .layout bằng ứng dụng LayOut; trả về true/false (false nếu không có LayOut hoặc không có file) | [TL] ruby.sketchup.com, có từ SketchUp 2018 |

1. **Không có Ruby bên trong ứng dụng LayOut** [TL theo hướng: trang chính thức chỉ nói API nằm trong SketchUp, không nhắc cách chạy mã trong LayOut]. LayOut không có Ruby Console hay plugin Ruby riêng.
2. **API không điều khiển cửa sổ LayOut đang mở** [SL]: API làm việc trên **file** .layout (mở vào bộ nhớ, sửa, lưu). Nó không bấm nút, không đổi trang đang xem, không thấy thay đổi chưa lưu trong cửa sổ LayOut. Muốn LayOut thấy kết quả: lưu file rồi mở (lại) trong LayOut.
3. **Hệ quả cho luồng MCP:** MCP của anh nối vào SketchUp (`04_Ket_noi_MCP.md`), nên Claude gọi được LayOut Ruby API qua `eval_ruby`. Còn thao tác trong cửa sổ LayOut thì chỉ có chuột, bàn phím (`LayOut/LayOut_Cong_cu.md`).

## 2. Ruby API: các lớp và quy tắc [TL]

1. **Tọa độ trên giấy tính bằng inch**, gốc ở **góc trên trái** trang, X sang phải, **Y xuống dưới**. Đổi mm: chia 25,4. `Geom::Point3d` chỉ dùng cho tọa độ trong model của viewport.
2. **Lớp chính** (32 lớp trong `Layout`):
   1. Tài liệu: `Document`, `Pages`, `Page`, `PageInfo` (khổ giấy, lề), `Layers`, `Layer`, `LayerInstance`, `Grid`, `AutoTextDefinitions`, `AutoTextDefinition`, `Dictionary` (thuộc tính riêng, từ 2026.0).
   2. Đối tượng: `Entity`, `Entities`, `Group`, `Path`, `Rectangle`, `Ellipse`, `FormattedText`, `Image`, `SketchUpModel` (viewport), `Label`, `LinearDimension`, `AngularDimension`, `Table`, `TableRow`, `TableColumn`, `TableCell`, `ReferenceEntity`, `ConnectionPoint`, `Style`.
   3. Lỗi: `LockedEntityError`, `LockedLayerError`.
3. **Quy tắc phải giữ:**
   1. Tài liệu luôn có ít nhất một trang, một layer; tài liệu mới có sẵn mỗi thứ một.
   2. Mỗi trang luôn còn ít nhất một layer mở khóa và đang hiện.
   3. Đối tượng, layer bị khóa thì không dời, xoay, sửa được (báo lỗi `Locked...Error`): mở khóa trước, sửa xong khóa lại.
   4. Một group không trộn đối tượng của layer dùng chung và layer thường.
   5. `Path` cần ít nhất hai điểm; `FormattedText` không được rỗng.
   6. LayOut có thể rút gọn phép biến đổi: đọc lại bounds sau khi sửa, không tin số mình vừa đặt.
4. **`Layout::Document`:**
   1. `Document.open(đường_dẫn)`, `Document.new` hoặc `Document.new(đường_dẫn_mẫu)` (từ mẫu .layout).
   2. `pages`, `layers`, `page_info`, `shared_entities`, `add_entity(vật, layer, trang)` (bỏ trang khi layer dùng chung), `remove_entity`.
   3. `units`, `units=`, `precision`; `object_snap_enabled=`, `grid_snap_enabled=`.
   4. `save` hoặc `save(đường_dẫn)`.
   5. `export(đường_dẫn, tùy_chọn)` (từ 2020.1): đuôi `.pdf`, `.jpg`, `.png`. Tùy chọn: `:start_page`, `:end_page`, `:page_range` (chuỗi như `"1,3-5"`, từ 2024.0), `:compress_images`, `:compress_quality` (PDF), `:dpi` (ảnh). `:start_page`, `:end_page` đếm trang đầu là **0** [CT] (tài liệu ghi lẫn 0 và 1); `:page_range` đếm từ mấy: chưa thử.
   6. `render_mode_override=` (từ 2023.1): `NO_OVERRIDE`, `VECTOR_RENDER`, `HYBRID_RENDER` (không nhận RASTER).
   7. `set_attribute`, `get_attribute` (từ 2026.0): ghi dấu riêng của VGD vào file.
5. **`Layout::SketchUpModel` (viewport):**
   1. `SketchUpModel.new(đường_dẫn_skp, Geom::Bounds2d)`.
   2. `scenes` (mảng tên scene), `current_scene=` (chỉ số), `current_scene_modified?`. Lấy chỉ số bằng `scenes.index(tên)`, không tự đếm (tài liệu và plugin VGD Scenes ghi chỉ số của "Last saved SketchUp View" khác nhau, chưa rõ).
   3. `perspective=` (false là song song), `view=` (`TOP_VIEW`, `FRONT_VIEW`, `ISO_VIEW`...), `scale=` (chỉ khi song song; 1:50 là `1.0/50`), `preserve_scale_on_resize=`.
   4. `render_mode=` (`RASTER_RENDER`, `HYBRID_RENDER`, `VECTOR_RENDER`), `render_needed?`, `render`. Đổi `render_mode` xong phải gọi `render` cho từng khung rồi mới xuất, không thì PDF mất nét viền [CT].
   5. `line_weight=`, `dash_scale=`, `display_background=`, `clip_mask=`.
   6. Kiểm, đặt lại phần bị chỉnh trong LayOut (từ 2020.1): `camera_modified?` / `reset_camera`, `effects_modified?` / `reset_effects`, `layers_modified?` / `reset_layers`, `style_modified?` / `reset_style`.
   7. `model_to_paper_point(Point3d)`: đổi điểm trong model ra điểm trên giấy (dùng để đặt kích thước, nhãn đúng chỗ) [CT].
6. **Kích thước, bảng:**
   1. `LinearDimension.new(điểm_đầu, điểm_cuối, khoảng_cách)`; từ 2026.0 thêm tham số hướng (`DIMENSION_LINE_ALIGNED`, `..._VERTICAL`, `..._HORIZONTAL`). `connect(ConnectionPoint, ConnectionPoint)` gắn hai đầu vào đối tượng để tự cập nhật. Trang chỉ có ví dụ gắn vào `Rectangle`; gắn vào viewport model (chưa rõ). Đặt kích thước đúng tỉ lệ hình, tìm chữ tự động, nền trắng cho chữ [CT]: `07_Ho_so_do_go.md` mục 6.
   2. `Table.new(Bounds2d, số_hàng, số_cột)`; `table[hàng, cột].data = FormattedText`; `merge(...)`; `size_to_fit` co hàng, cột vừa chữ [Mới 2027].

## 3. LayOut C API [TL]

1. Dành cho lập trình viên C/C++; tài liệu và thư viện trong SketchUp SDK (Windows, Mac). Có sẵn trong SketchUp nên plugin SketchUp dùng được không phải kèm thư viện.
2. Làm được: tạo, đọc, sửa file .layout; xuất PDF (`LODocumentExportToPDF`, cần `pdflib.dll` trên Windows). Từ 2026.0 có đặt camera viewport (`LOSketchUpModelSetCamera`...); từ 2027.0 có `LOTableSizeToFit`.
3. Trang chính thức không nói C API điều khiển giao diện LayOut.
4. **Với luồng MCP của anh: không cần C API.** Ruby API đủ cho mọi việc dàn trang; C API chỉ đáng khi viết chương trình riêng chạy ngoài SketchUp [SL].

## 4. Mã mẫu chạy qua MCP `eval_ruby` [SL, chưa chạy thử]

Trước khi chạy: hỏi anh đường dẫn lưu file và được phép ghi file (`01_Quy_tac_chung.md`). Không ghi đè file .layout đang mở trong LayOut. Đường dẫn dưới đây là chỗ để điền, không phải đường dẫn thật.

```ruby
mm = 1.0 / 25.4                                  # 1 mm tính ra inch
skp = Sketchup.active_model.path                 # model phải đã lưu
doc = Layout::Document.new                        # hoặc Layout::Document.new('<file_mau.layout>')
info = doc.page_info
info.width  = 420 * mm                           # A3 ngang
info.height = 297 * mm
layer = doc.layers.first
page  = doc.pages.first

vp = Layout::SketchUpModel.new(skp, Geom::Bounds2d.new(20 * mm, 20 * mm, 300 * mm, 200 * mm))
doc.add_entity(vp, layer, page)
idx = vp.scenes.index('<ten_scene>')
raise 'Không thấy scene' unless idx
vp.current_scene = idx
vp.perspective = false
vp.scale = 1.0 / 50                              # 1:50
vp.render_mode = Layout::SketchUpModel::VECTOR_RENDER
vp.render if vp.render_needed?

text = Layout::FormattedText.new('MẶT BẰNG TẦNG 1  1:50',
  Geom::Point2d.new(20 * mm, 230 * mm), Layout::FormattedText::ANCHOR_TYPE_TOP_LEFT)
doc.add_entity(text, layer, page)

out = '<thu_muc_anh_cho_phep>/<ten_file>.layout'
doc.save(out)
doc.export(out.sub(/\.layout\z/, '.pdf')) if doc.respond_to?(:export)
Sketchup.send_to_layout(out)                     # mở bằng LayOut để anh xem
```

1. Đọc lại sau khi chạy: `Layout::Document.open(out)`, đếm trang, đọc `bounds` của viewport, `vp.scenes[vp.current_scene]`.
2. Sửa file có sẵn: `Document.open`, sửa, `save`. **Anh phải đóng file đó trong LayOut trước** [SL]: LayOut đang mở bản cũ trong bộ nhớ; lưu từ LayOut sau đó sẽ đè mất phần Ruby vừa sửa.
3. Đối tượng trên layer khóa: mở khóa (`layer.locked = false`), sửa, khóa lại (`layer.locked = true`) [TL tên hàm `Layout::Layer#locked=`, `locked?`]. Ẩn hiện theo trang đi qua `layer.layer_instance(page)` (tên hàm ẩn hiện chưa rõ).

## 5. Khi nào dùng API, khi nào dùng chuột

| Việc | Dùng | Lý do |
|---|---|---|
| Dựng bộ trang mới từ nhiều scene (mặt bằng, mặt đứng, mặt cắt) | **API** (hoặc plugin VGD Scenes của anh) | Nhanh, số chắc, không bấm sai |
| Đặt khổ giấy, tỉ lệ, chế độ render cho nhiều viewport | **API** | Đặt bằng số, kiểm lại bằng số |
| Xuất PDF, ảnh nhiều trang | **API** `export`, theo `06_Cach_lam_viec_va_chay_code.md` mục B6 | Không phải qua hộp thoại |
| Xuất trang có hatch mặt cắt của SketchUp 2027 | **Chuột**, xuất từ cửa sổ LayOut | Hatch không ra khi xuất bằng API [CT] |
| Đọc thông tin file (số trang, scene, viewport bị chỉnh camera chưa) | **API** | Chuột chỉ thấy được trang đang mở |
| Bảng số liệu (thống kê, bảng cửa) | **API** `Table` | Gõ từng ô bằng chuột dễ sai |
| Chỉnh vị trí, căn chỉnh nhìn bằng mắt, kéo nhãn cho khỏi đè | **Chuột** | Cần nhìn trang thật |
| Kích thước bắt vào điểm trên hình model | **Chuột** (D2) | API gắn kích thước vào model (chưa rõ) |
| Việc anh đang làm dở trong cửa sổ LayOut (file đang mở, chưa lưu) | **Chuột** | API không thấy cửa sổ đang mở |
| Draw Mode, Image Adjustments, Scrapbook | **Chuột** | Trang API đã đọc không có các phần này |

1. Làm phần lớn bằng API, phần tinh chỉnh bằng chuột. Thứ tự: API dựng và lưu file → `Sketchup.send_to_layout` mở → chuột chỉnh → nhắc anh Ctrl+S.
2. Không trộn: khi chuột đang chỉnh file trong LayOut thì không dùng API ghi vào cùng file đó.

## 6. Rủi ro

1. Quên đổi mm sang inch: viewport bé hoặc to gấp 25,4 lần.
2. Ghi đè file anh đang làm: luôn lưu tên mới hoặc hỏi anh.
3. Model chưa lưu thì viewport lấy bản .skp cũ trên đĩa: nhắc anh lưu model trước (plugin VGD Scenes lưu một bản sao sạch rồi mới dựng).
4. Repo công khai: không ghi đường dẫn, tên máy thật vào sổ tay hay mã mẫu.

## Nguồn (đọc ngày 21/12/2026)
- https://ruby.sketchup.com/file.LayOut.html
- https://ruby.sketchup.com/Layout.html
- https://ruby.sketchup.com/Layout/Document.html
- https://ruby.sketchup.com/Layout/SketchUpModel.html
- https://ruby.sketchup.com/Layout/LinearDimension.html
- https://ruby.sketchup.com/Layout/Table.html
- https://ruby.sketchup.com/Layout/Layer.html
- https://ruby.sketchup.com/Sketchup.html (send_to_layout)
- https://extensions.sketchup.com/developers/layout_c_api/layout/index.html
- https://blog.sketchup.com/article/abcs-layouts-c-api
