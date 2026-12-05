# Kiểm thử

Tóm tắt trạng thái kiểm chứng của VGD_BIM. Các bước kiểm tra trên SketchUp thật (làm theo thứ tự, ghi kết quả) nằm ở `KIEM_TRA_TREN_SKETCHUP.md`. Mọi kết quả dưới đây là **mô phỏng ngoài SketchUp**; chưa có kiểm chứng nào của bản 1.1.0 trong SketchUp thật.

## Bản 1.1.2 (chốt)

Giống mã 1.1.2-beta.14, chỉ đổi số phiên bản. Các mục "chưa xác minh trong SketchUp thật" ở các bản beta bên dưới vẫn còn hiệu lực.

## Bản 1.1.2-beta.14: đã kiểm tra tự động

Kiểu nét chỉ còn biểu tượng. Đã xác minh tự động: `dev/test_ui_image_editor.cjs` (danh sách không có chữ, tên nằm ở tooltip). Chưa xác minh trong SketchUp thật.

## Bản 1.1.2-beta.13: đã kiểm tra tự động

Kiểu nét và thanh công cụ gọn của trình ghi chú ảnh. Đã xác minh tự động: `dev/test_ui_image_editor.cjs` (danh sách 5 kiểu nét, ẩn / hiện theo công cụ, chọn Nét đứt thì đường vẽ ra nhiều đoạn rời), `test_ui_en`, `test_ui_images`; xem ảnh chụp màn hình thanh công cụ trong Chromium. Chưa xác minh: hiển thị trong `UI::HtmlDialog` của SketchUp thật, kiểu Chấm / Gạch-chấm với nét rất mảnh hoặc rất dày.

## Bản 1.1.2-beta.12: đã kiểm tra tự động

Trình ghi chú ảnh nâng cấp (`html/image_editor.js`). Đã xác minh tự động: `dev/test_ui_image_editor.cjs` (số bước, tô sáng, chọn và dời, đổi màu, xóa, hoàn tác, làm mờ kéo không lỗi, Lưu gửi `image_set`), `test_ui_en`. Chưa có test tự động cho: kéo góc đổi cỡ, phím Delete / Ctrl+Z, hiệu ứng mosaic có đủ mờ (chỉ kiểm tra không lỗi). Chưa xác minh trong SketchUp thật.

## Bản 1.1.2-beta.11: đã kiểm tra tự động

Nút Mở thư mục ảnh sáng sau lần chụp đầu (`imagesDone` ở `html/images.js`). Đã xác minh tự động: `dev/test_ui_image_editor.cjs` (nút mờ khi chưa có thư mục, sáng sau `images_done` có ảnh). Chưa xác minh trong SketchUp thật.

## Bản 1.1.2-beta.10: đã kiểm tra tự động

Trình sửa / ghi chú ảnh (`html/image_editor.js`, `UI::ImageActions#image_edit_load`).

- Đã xác minh tự động (Chromium, không phải SketchUp): `dev/test_ui_image_editor.cjs` (mục menu chuột phải chỉ hiện khi ô có ảnh, gửi `image_edit_load`, canvas đúng cỡ gốc, vẽ nét / khung / chữ, hoàn tác, Lưu gửi `image_set` với PNG chứa ghi chú, ảnh vị trí gửi `kind`, Esc hủy, không lỗi JS); `test_ui_en`, `test_ui_context`, `test_ui_images` vẫn đạt; cú pháp Ruby đạt.
- Chưa xác minh: đọc ảnh và ghi đè file PNG thật trong SketchUp (`image_edit_load`, `image_set`), nét vẽ bằng chuột thật trong `UI::HtmlDialog`, hiển thị lại ô ảnh sau khi lưu.
- Lưu ý: `test_storage_replace.rb` và `test_xlsx_formulas.rb` báo lỗi cả trước thay đổi này (môi trường cloud: mã hóa US-ASCII, quyền root), không do thay đổi.

## Bản 1.1.2-beta.9: đã kiểm tra tự động

Theme chung đầy đủ cho giao diện (`html/index.html`, `style.css`, `rename.css`, `app.js`, `tag_auto.js`).

- Đã xác minh tự động (Chromium, không phải SketchUp): `dev/test_ui_images.cjs` (thêm kiểm tra: trang nạp `vgd-controls.css`, `body.vgd-ui`, `.sw` có `vgd-switch`, `input.cb` có `vgd-checkbox`, nút gạt 180 ms, không thanh cuộn dọc, không hex trong `style.css` / `rename.css`); gỡ link `vgd-controls.css` thì 8 kiểm tra thất bại. Chạy đủ `test_ui`, `test_ui_context`, `test_ui_elevation`, `test_ui_en`, `test_ui_images`, `test_ui_rename`, `test_ui_sheets`, `test_report_page`: đạt. So sánh computed style trước / sau trên `index.html` và `rename.html`: chỉ khác phần đã nêu ở README.
- Chưa xác minh: độ mượt nút gạt và hiển thị thật trong `UI::HtmlDialog` của SketchUp.

## Bản 1.1.2-beta.8: đã kiểm tra tự động

Sửa công cụ hút / đổ tag khi đang mở sửa group (`ui/tag_sample.rb`: `pick_path`, `full_path`).

- Nguyên nhân (suy ra từ mã, chưa tái hiện trong SketchUp): `pick_path` dùng `path.size <= độ sâu` và `path[độ sâu]` nên chỉ đúng khi `PickHelper#path_at` trả đường dẫn đầy đủ từ gốc model; nếu SketchUp trả đường dẫn tính từ group đang mở thì bấm vào group con (đường dẫn dài 1) bị bỏ qua hoàn toàn. Đây đúng là điểm "đường pick có gồm các group đang mở không" từng ghi là chưa xác minh.
- `dev/test_tag_tree.rb` (6 kiểm tra trong khối đổ tag khi mở sửa group, 5 mới và 1 viết lại cho đủ hai kiểu đường pick; viết trước khi sửa và đã thấy lỗi tái hiện): đường pick đầy đủ và đường pick tương đối đều đổ được lên group con ở cấp đang mở; đường pick tương đối `[group con, mặt]` đổ group con, không đổ mặt bên trong; đối tượng ngoài group đang mở (cả hai kiểu đường dẫn) không bị đổ nhầm; không mở group nào thì như cũ. Thử phá nhánh đường pick tương đối thì 2 kiểm tra báo lỗi. Phát hiện thêm: code cũ có thể đổ nhầm đối tượng của group khác khi đường pick đầy đủ nhưng không đi qua group đang mở; nay bị bỏ qua.
- `ruby dev/run_tests.rb` và mọi `dev/test_ui*.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** SketchUp trả đường pick kiểu nào (đầy đủ hay tương đối) và công cụ sau sửa đổ đúng khi mở sửa group một cấp, nhiều cấp, group trong component; tô sáng đúng vị trí khi mở sửa group; so sánh định nghĩa cha bằng `entityID` hoạt động trên đối tượng thật. Nếu vẫn không đổ được, lỗi còn nằm chỗ khác (cần log từ Ruby Console).

## Bản 1.1.2-beta.7: đã kiểm tra tự động

Nhập cao độ trong bảng để dời món (`core/elevation.rb`, `ui/elevation_actions.rb`).

- `dev/test_elevation.rb` (45 kiểm tra, SketchUp giả lập với ma trận 4×4 tự cài đặt độc lập: nhân, nghịch đảo Gauss-Jordan): kiểm tra giá trị nhập (chữ, NaN, vô hạn, ngoài ±1 km); kế hoạch dời (cốt 0, sàn tầng, số âm, món khóa, nhiều bản sao, không đo được, dung sai 0,05 mm, đích vượt giới hạn); dời món ở gốc model có xoay (X, Y và ma trận xoay không đổi); món trong group cha xoay 90° và co giãn ×2 (Z thế giới đúng, X, Y thế giới không đổi, cha không bị dời); chọn cả cha và con (con đã đúng cao độ không bị cha kéo lệch, thử phá bằng đảo thứ tự hoặc bỏ nhóm "đã đúng" thì test bắt được); một bước hoàn tác; hỏi xác nhận từ 20 món (từ chối thì không dời); từ chối cột lạ, giá trị chữ, ngoài giới hạn, bảng cũ, món đã xóa, đổi model; vị trí ngang lệch sau khi dời thì hủy cả đợt (hoàn trả món đã dời).
- `dev/test_ui_elevation.cjs` (+36 kiểm tra, Chromium): nhấp đúp mở ô nhập với số theo đơn vị của bảng; chỉ Enter gửi `table_set_elevation`, Esc / Tab / bấm ra ngoài hủy; Enter không đổi số thì không gửi; các cách gõ số (`2.400`, `2400,5`, `-120`, dấu − Unicode, dấu thập phân "."), chữ sai không gửi và báo; món chưa gán tầng không mở ô sàn tầng; chọn nhiều dòng gửi cho mọi dòng; đơn vị mét đổi đúng sang mm; món khóa; menu chuột phải → Sửa ô này.
- `dev/test_table.rb`, `dev/test_build.rb`: cập nhật kiểm tra cột sửa được (hai cột cao độ giờ editable). `ruby dev/run_tests.rb` và mọi `dev/test_ui*.cjs`, `test_report_page.cjs`: đạt.

**Chưa xác minh trong SketchUp thật** (đây là chỗ BIM đổi hình học nên cần thử kỹ): gán `Instance#transformation=` cho Group / ComponentInstance rồi so cao độ với thước đo; dời món trong group đang mở sửa, group lồng nhiều cấp, có xoay / co giãn; món trong component nhiều bản sao có bị bỏ qua đúng không (`definition.instances.size`, nhất là Group sao chép chưa Make Unique); Ctrl+Z trả lại cả đợt trong một bước; hộp `UI.messagebox` xác nhận từ 20 món; dời hàng trăm món có chậm không; dời món rồi bảng làm mới đúng; món cha và con cùng chọn; component động (Dynamic Components) có tự đặt lại vị trí khi dời không.

## Bản 1.1.2-beta.6: đã kiểm tra tự động

Hai cột Cao độ gốc trục (từ cốt 0 và từ sàn tầng).

- `dev/test_table.rb` (14 kiểm tra mới): `Table.origin_z` đổi inch sang mm, làm tròn 0,1, số âm, không ra -0,0, không có biến đổi hoặc số vô hạn thì nil; `Table.origin_above_floor` (350, âm, 0,0, thiếu dữ liệu thì nil); hai cột là cột số không sửa tay, nhãn có đơn vị mm, không nằm trong preset có sẵn; tổng số cột 50. `dev/test_preset.rb`: 50 cột.
- `dev/test_build.rb` (6 kiểm tra mới, `Table.build` với model giả có danh sách tầng): món gán Tầng 2 (sàn 3000) cao 3350 cho 3350 / 350; Tầng 1 (sàn 0) hai số bằng nhau; chưa gán tầng và tầng đã xóa thì cột sàn tầng trống; thấp hơn sàn thì âm; không đo được vị trí thì cả hai trống mà bảng vẫn dựng.
- `dev/test_ui_elevation.cjs` (13 kiểm tra, Chromium): cột mặc định ẩn, tick hiện, số âm, ô trống, căn phải, sắp xếp, xuất Excel / PDF quy đổi đơn vị như Rộng / Sâu / Cao, đổi sang mét.
- `dev/test_ui*.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** giá trị cao độ với group lồng nhiều cấp, có xoay / co giãn, đang mở sửa group, và component có trục không ở gốc; so sánh số với thước đo của SketchUp (Tape Measure / Entity Info); cao độ sàn tầng khớp với tầng đã đặt.

## Bản 1.1.2-beta.5: đã kiểm tra tự động

Menu chuột phải của Bảng khối lượng (tiêu đề cột, dòng, dòng nhóm).

- `dev/test_ui_context.cjs` (39 kiểm tra, Chromium): menu cột đủ mục, mục mờ đúng lúc, sắp xếp / bỏ sắp xếp, vừa độ rộng và đặt lại, đổi tên cột và về tên gốc, ẩn cột, mở Chọn cột, Esc và bấm ngoài đóng menu; chuột phải dòng chưa chọn gửi `table_select` có `quiet`, dòng đã trong vùng chọn không gửi lại, Thu phóng tới món gửi `table_zoom` cho cả vùng chọn, Sửa ô này mờ với ô không sửa được, chuột phải trong ô nhập không hiện menu, Chọn các dòng cùng giá trị, menu dòng nhóm (chọn, thu gọn, mở, bỏ nhóm); mọi mục có bản dịch tiếng Anh.
- `dev/test_dialog_logic.rb`: `table_select` với `quiet` không đổi camera dù công tắc Thu phóng đang bật, không `quiet` vẫn thu phóng, `table_zoom` thu phóng bất kể công tắc và không đổi lựa chọn, chỉ số lạ / danh sách trống bị từ chối.
- `dev/test_ui*.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** sự kiện chuột phải trong hộp thoại SketchUp (Windows / Mac), vị trí menu gần mép cửa sổ, camera thật khi chọn bằng chuột phải (không nhảy) và khi Thu phóng tới món, mục Dán ảnh từ clipboard và Chụp lại ảnh từ menu, việc bảng có bị vẽ lại làm mất menu sau khi Ruby trả lời lệnh chọn dòng hay không.

## Bản 1.1.2-beta.2: đã kiểm tra tự động

Mục menu **Hút / đổ tag** (`VGD::BIM.toggle_tag_paint`) để đặt phím tắt (SketchUp chỉ cho đặt phím tắt cho lệnh có trong menu). Tag = tag gần đây đầu tiên còn có trong file (`recent_tags`), không có thì chế độ hút. Cửa sổ Soạn tag đang đóng: `ui/tag_paint_runner.rb` (`UI::TagPaintRunner` dùng lại phần hút / đổ của `TagManager`, không gửi gì cho cửa sổ); đang mở: `UI::Dialog#paint_shortcut`. Mở cửa sổ Soạn tag hoặc tải lại code thì công cụ bật bằng phím tắt thoát trước.

- `dev/test_tag_tree.rb`: phím tắt khi cửa sổ đóng bật công cụ đổ với tag đã cho và Color by Tag, đổ được (một bước hoàn tác, Bảng khối lượng được báo), bấm lại thì thoát và trả Color by Tag, chưa có tag thì ở chế độ hút, dừng thì thoát công cụ.
- `dev/test_loader_menu.rb`: menu có mục Hút / đổ tag, bấm gọi đúng lệnh.

**Chưa xác minh trong SketchUp thật:** mục mới trong Window → Preferences → Shortcuts và phím tắt đã đặt, bật / thoát công cụ bằng phím tắt khi cửa sổ Soạn tag đóng và khi đang mở.

## Bản 1.1.2-beta.1: đã kiểm tra tự động

Sửa lỗi chủ dự án báo: công cụ hút / đổ tag không hiện con trỏ nào trong vùng vẽ (Windows). Nguyên nhân: từ 1.1.1-beta.43 `TagPaintTool` không còn `onSetCursor`. Sửa: dùng lại hai file con trỏ SVG của beta.41 (ống hút, thùng sơn) qua `UI.create_cursor` / `UI.set_cursor`, chỉ Windows. Không dùng mã con trỏ có sẵn của SketchUp (không được công bố, mã sai có thể làm SketchUp văng).

- `dev/test_tag_tree.rb`: chế độ hút đặt con trỏ ống hút, chế độ đổ đặt con trỏ thùng sơn (đúng file, điểm nóng), mỗi con trỏ tạo một lần, hai file có trong plugin, máy Mac để SketchUp tự chọn.

**Chưa xác minh trong SketchUp thật:** con trỏ hiện ra và đổi khi nhấn Alt, điểm nóng (đầu ống hút / giọt sơn) trúng đúng đối tượng, cỡ con trỏ trên màn hình độ phân giải cao.

## Bản 1.1.1 (ổn định, chốt 28/11/2026)

Cùng mã với 1.1.1-beta.59, chỉ đổi số phiên bản. Chủ dự án đã thử bản beta.59 trong SketchUp và chốt phát hành. Đã chạy lại đủ test tự động của plugin trước khi đóng gói (`dev/run_tests.rb` và các bộ Playwright). Những mục "chưa xác minh" ghi ở từng bản beta bên dưới là danh sách tự động ghi lúc làm, không phải biên bản thử của chủ dự án.

## Bản 1.1.1-beta.59: đã kiểm tra tự động

Beta.59: nút trên thanh công cụ là nút bật / tắt (`VGD::BIM.toggle_window`, quy tắc chung mới trong `CLAUDE.md` gốc của repo).

- `dev/test_loader_menu.rb`: mỗi nút (Bảng khối lượng, Đổi tên, Soạn tag) mở khi cửa sổ đóng, bấm lại khi cửa sổ đang mở thì đóng mà không mở thêm, bấm tiếp thì mở lại.

**Chưa xác minh trong SketchUp thật:** bấm nút khi cửa sổ đang mở nhưng bị cửa sổ khác che (vẫn tính là đang mở nên sẽ đóng).

## Bản 1.1.1-beta.58 (trước đó)

Beta.58: sửa lỗi chủ dự án báo ở beta.57: cửa sổ Soạn tag vài giây sau tự hiện Bảng khối lượng. Nguyên nhân: `config` của cửa sổ Soạn tag cũng làm giao diện chạy `restoreView`; với file có sheet khóa, `applyRowsLock` gọi `table_lock_apply` (và `applySheetExclude` gọi `settings_save`), Ruby dựng bảng trong cửa sổ Soạn tag. Sửa: không `restoreView` khi `config.window = 'tags'`, và `UI::Dialog#table_build` bỏ qua ở cửa sổ Soạn tag.

- `dev/test_ui.cjs`: cửa sổ Soạn tag nhận trạng thái bảng có sheet khóa và tag loại trừ mà không gửi `table_lock_apply` hay `settings_save` (đã thử bỏ bản sửa: test báo lỗi đúng hai lệnh này).
- `dev/test_dialog.rb`: `table_build` ở cửa sổ Soạn tag không gửi gì.

**Chưa xác minh trong SketchUp thật:** mở Soạn tag ở file có sheet khóa, có và không có cửa sổ chính đang mở.

## Bản 1.1.1-beta.57 (trước đó)

Beta.57: Soạn tag thành cửa sổ riêng (`UI::Dialog.new('tags', :tags)`, `VGD::BIM.open_tags`), thanh công cụ có thêm nút Đổi tên / Soạn tag (`assets/icons/rename.svg`, `tag.svg`), menu có mục Soạn tag; ghi ở cửa sổ Soạn tag / Đổi tên báo `VGD::BIM.model_edited` để Bảng khối lượng đọc lại (gom bằng hẹn giờ 0,3 giây).

- `dev/test_loader_menu.rb`: menu có Soạn tag; thanh công cụ có ba nút đúng thứ tự, mỗi nút có file icon SVG có thật, bấm mở đúng cửa sổ; tải lại code đóng rồi mở lại cửa sổ Soạn tag đang mở.
- `dev/test_dialog.rb` (qua `test_bim.rb`): lệnh cũ mở Soạn tag tạo cửa sổ riêng, không chuyển cửa sổ chính, không tạo cửa sổ thứ hai, cửa sổ Soạn tag không chuyển sang chức năng khác; hai lần ghi ở cửa sổ Soạn tag làm bảng đọc lại đúng một lần, cửa sổ chính không tự báo.
- `dev/test_ui.cjs`: cửa sổ chính có 4 tab, không còn Soạn tag; cửa sổ Soạn tag ẩn thanh tab và nút Preset.

**Chưa xác minh trong SketchUp thật:** hai nút mới trên thanh công cụ (chỉ hiện sau khi mở lại SketchUp; icon SVG ở cỡ nhỏ / lớn), hai cửa sổ mở cùng lúc (vị trí, cỡ được nhớ riêng), công cụ hút / đổ tag chạy từ cửa sổ riêng, bảng tự đọc lại sau khi gán / đổ tag.

## Bản 1.1.1-beta.56 (trước đó)

Beta.56: cửa sổ Đổi tên có Chọn sâu, bấm dòng chọn món trong SketchUp, ô nhập Tiền tố / Tên / Hậu tố đổi ngay. `ui/rename_window.rb` nhớ các món gốc người dùng chọn (`@roots`), dựng danh sách từ đó (sâu: duyệt định nghĩa, bỏ món đang ẩn, mỗi món một dòng, đánh dấu món trong định nghĩa có nhiều bản sao), bỏ qua lựa chọn do chính cửa sổ đặt (`@own_pick`).

- `dev/test_rename_window.rb`: bấm dòng chọn đúng món, danh sách không thu lại; chọn lại trong SketchUp thì danh sách theo vùng chọn mới; dữ liệu chọn sai bị từ chối; chọn sâu thêm món bên trong (bỏ món ẩn), cấp lồng, nhãn dùng chung; bấm món bên trong mở group cha rồi chọn; đổi tên món bên trong; tắt chọn sâu về đúng món đã chọn; bật Ẩn không làm danh sách đọc lại.
- `dev/test_ui_rename.cjs`: bấm dòng gửi đúng các món; ô nhập hiện giá trị của dòng đang chọn, gõ đổi ngay mà không mất con trỏ, + tắt khi đã có trong mẫu, + lưu mẫu, × xóa chữ và bỏ phần đó; không còn chữ "Thêm"; công tắc Chọn sâu gửi Ruby, dòng phạm vi, nhãn dùng chung, bản dịch tiếng Anh.

**Chưa xác minh trong SketchUp thật:** bấm dòng mở group cha (`active_path`) và chọn món trong SketchUp 2022+, chọn sâu với model lớn (tối đa 2.000 dòng), đổi tên món trong component dùng chung, bộ gõ tiếng Việt trong ba ô nhập.

## Bản 1.1.1-beta.55 (trước đó)

Beta.55: cửa sổ Đổi tên riêng. `core/rename_list.rb` (kiểm tra danh sách tên gửi lên, mẫu tên trên máy) và `ui/rename_window.rb` (cửa sổ `UI::HtmlDialog` riêng theo vùng chọn của SketchUp, một bước hoàn tác, ẩn món vừa đổi tên); giao diện `html/rename.html`, `rename.js`, `rename.css`.

- `dev/test_rename_window.rb`: tên trống / quá 200 ký tự / có ký tự điều khiển / món lạ / gửi trùng / quá số món bị từ chối; mẫu tên làm sạch và đọc lại đúng tiếng Việt; cửa sổ gửi các món đang chọn (bỏ mặt, báo khóa, cả khi đang mở trong group khóa), tự cập nhật khi chọn lại, áp dụng một bước hoàn tác, món khóa / đã xóa / file khác không đổi gì, bật Ẩn thì ẩn và bỏ khỏi vùng chọn, mở file khác thì gắn sang file mới, đóng cửa sổ bỏ mọi observer.
- `dev/test_loader_menu.rb`: menu có **Đổi tên**; tải lại code đóng rồi mở lại cửa sổ Đổi tên đang mở, không tự mở khi đang đóng.
- `dev/test_ui_rename.cjs` (mới, có trong CI): gom món cùng định nghĩa, tiền tố + tên + hậu tố, đánh số khi trùng, bấm lại mẫu để bỏ, nhấp đúp gõ tay, Thay → Bằng, viết hoa, dữ liệu gửi khi Áp dụng (không gửi món khóa), thêm / xóa / lưu mẫu, giữ tên chưa áp dụng khi vùng chọn đổi, bản dịch tiếng Anh của mọi chữ và thông báo.
- `dev/test_ui.cjs`, `dev/test_ui_images.cjs`: mục **Đổi tên...** của Công cụ mở cửa sổ riêng, **Đổi tên theo mẫu...** vẫn mở bảng cũ.

**Chưa xác minh trong SketchUp thật:** cửa sổ mở / đóng / tải lại code trong SketchUp, theo vùng chọn khi chọn nhiều món hoặc chọn trong group đang mở, ẩn món sau khi đổi tên và hoàn tác, mở file khác khi cửa sổ đang mở, bộ gõ tiếng Việt trong ô nhập, vị trí và cỡ cửa sổ được nhớ.

## Bản 1.1.1-beta.54 (trước đó)

Beta.54: xuất Excel ghi ô tính toán thành công thức. `core/xlsx_formulas.rb` (dựng công thức theo khóa cột và dữ liệu tính của dòng: diện tích X*Z / X*Y, thành tiền, khối lượng tính theo cách tính và theo công thức tag, hao hụt, tiền vật liệu, SUBTOTAL cho nhóm / tổng, bỏ dòng không được cộng; không bao giờ chép chữ người dùng vào công thức), `core/xlsx.rb` (ô `<f>` kèm số đã tính, `calcPr fullCalcOnLoad`), `core/table_report.rb` (kiểm tra `key`, `si`, `calc`), `core/formula.rb` (so sánh, hàm ROUND / ROUNDUP / ROUNDDOWN / CEILING / MIN / MAX / IF / ABS / SQRT / PI tính bằng BigDecimal như Excel, `to_excel`), giao diện gửi khóa cột, hệ số đổi đơn vị, dữ liệu tính và tự thêm cột gốc ở cuối file Excel.

- `dev/test_xlsx_formulas.rb`: dữ liệu sai bị từ chối (khóa lạ, hệ số âm, cách tính lạ, đơn vị chèn chữ, số đo không phải số); từng công thức của dòng; số chính xác giữ là số; thiếu cột gốc thì không dựng công thức; ô nhóm / tổng SUBTOTAL nhiều khoảng, bỏ dòng con; khối lượng khác đơn vị không cộng; ô chữ không thành công thức; **mở bằng LibreOffice (headless) tính lại từ công thức và so số** (diện tích, thành tiền, công thức tag ROUNDUP, hao hụt, tiền vật liệu, tổng nhóm, tổng cộng). Máy không có LibreOffice thì phần này báo bỏ qua.
- `dev/test_formula.rb`: thêm hàm Excel (làm tròn nửa lên, ROUNDUP không sai số dấu phẩy động, ROUND số chữ số âm, CEILING kể cả số âm / bội 0, MIN / MAX, IF chỉ tính nhánh chọn, so sánh, ABS / SQRT / PI), lỗi số đối số và ngoặc, hàm lạ bị từ chối, dịch sang công thức Excel.
- `dev/test_ui.cjs`, `dev/test_ui_en.cjs`: xuất Excel gửi khóa / hệ số / dữ liệu tính, cột gốc đang ẩn thêm ở cuối có nhãn (cột gốc), PDF không thêm; bản dịch Anh.

**Chưa xác minh trong Excel và SketchUp thật:** mở file bằng Microsoft Excel (tính lại khi mở, dấu ngăn đối số theo vùng), file nhiều sheet, bảng rất lớn (SUBTOTAL quá 200 khoảng thì ghi số).

## Bản 1.1.1-beta.53 (trước đó)

Beta.53: công thức khối lượng theo tag. `core/formula.rb` (tự đọc từng ký hiệu và tính trên cây phép tính, không chạy mã Ruby; chỉ số, + - * / và ngoặc, các số đo Rộng / Sâu / Cao / Diện tích / Thể tích, tối đa 200 ký tự và 20 lớp ngoặc), `Quantity` (cách tính `formula` chỉ đặt theo tag, lưu trong `tag_quantity.json` dạng `{method, formula, unit}`, dòng có `calc_unit` và `calc_formula`), `MaterialLibrary.cost(unit:)`, lệnh `table_calc_formula`, ô nhập công thức ở cột Cách tính, dòng tổng cộng theo đơn vị.

- `dev/test_formula.rb`: tính đúng (thứ tự phép tính, không dấu, `x` / `×`, dấu phẩy thập phân, số âm, tên tiếng Anh), thiếu số đo và chia cho 0 không ra số, công thức sai bị từ chối (ký tự lạ, mã Ruby, ngoặc thiếu / thừa, số đo lạ, lồng quá sâu), lưu kèm đơn vị, dòng của bảng, dữ liệu trong món vẫn thắng, file hỏng bỏ mục sai, ghi vào món chỉ ghi đơn vị, thành tiền theo vật liệu.
- `dev/test_dialog_logic.rb`: đặt công thức cho tag của các dòng, công thức sai không đổi tag nào, dữ liệu sai bị từ chối.
- `dev/test_ui.cjs`, `dev/test_ui_en.cjs`: menu có Theo công thức…, ô nhập không gửi khi trống, gửi công thức + đơn vị, dòng công thức hiện đơn vị riêng và số lẻ theo đơn vị, chú thích có công thức, dòng tổng theo đơn vị, mở lại hiện công thức cũ, bản dịch Anh.

**Chưa xác minh trong SketchUp thật:** gõ công thức trong cửa sổ SketchUp (bộ gõ tiếng Việt), số đo của món thật.

## Bản 1.1.1-beta.52 (trước đó)

Beta.52: trừ cửa khỏi tường của phòng theo tag cửa do người dùng chọn. `core/room_openings.rb` (ghép cửa với phòng: tâm cửa cách cạnh viền / lỗ không quá `REACH` = 400 mm và khoảng cao chồng lên phòng; cửa cao hơn trần chỉ trừ phần trong phòng; kiểm tra tag và dữ liệu `openings` lưu trong phòng), `core/opening_probe.rb` (duyệt model tìm group / component trên tag cửa, không đi vào bên trong cửa, định nghĩa không chứa cửa chỉ duyệt một lần, giới hạn 200.000 đối tượng; cửa VGD Structure dùng `dims` w, h), `Rooms.metrics` (`wall_gross`, `openings_area`, `openings_count`, `wall_area` đã trừ, không âm), lệnh `table_room_openings`, hộp Trừ cửa khỏi tường trong **Quản lý phòng**.

- `dev/test_room_openings.rb`: cửa tường ngoài chỉ trừ cho một phòng, cửa tường chung trừ cho hai phòng, món xa tường / ở tầng khác không trừ, cửa cao hơn trần, cửa sát lỗ, lưu và đọc lại `openings`, số đo đã trừ / chưa trừ, dữ liệu sai bị từ chối, danh sách tag; đọc cửa trong model giả lập (cửa trong group, cửa xoay 90 độ, cửa VGD Structure, bản sao trùng chỗ, tủ không phải cửa), giới hạn duyệt, định nghĩa không có cửa chỉ duyệt một lần.
- `dev/test_rooms.rb`: số đo phòng chưa trừ cửa giữ nguyên.
- `dev/test_dialog_logic.rb`: lỗi khi chưa chọn tag / tag không có / dữ liệu sai; ghi số cửa vào phòng, tường đã trừ; thông báo cửa không sát phòng và cửa ước tính; lưu phòng ở giao diện giữ số cửa; cập nhật viền bỏ số cửa và nhắc trừ lại.
- `dev/test_ui.cjs`, `dev/test_ui_en.cjs`: nút tắt khi chưa tick, gửi đúng tag, số đo ghi đã trừ, tick sẵn theo lần trước, bản dịch Anh.

**Chưa xác minh trong SketchUp thật:** cửa trong model thật (component cửa tải về, cửa lồng nhiều cấp, cửa xoay góc lẻ: khung bao có thể lớn hơn cửa), ngưỡng 400 mm với tường dày hơn 600 mm, thời gian duyệt model lớn, hoàn tác.

## Bản 1.1.1-beta.51 (trước đó)

Beta.51: dò vùng phòng từ tường. `core/room_detect.rb` (thuật toán thuần: tách đoạn tại giao điểm / chạm chữ T / đoạn chồng nhau, bỏ đầu cụt, duyệt mặt của đồ thị phẳng, cụm tường nằm trong mặt của cụm khác thành lỗ, lọc vùng nhỏ và vùng hẹp), `core/room_detect_probe.rb` (đọc mặt đứng của đối tượng đang chọn, đi sâu group / component, cắt ở độ cao cắt bằng quy tắc chẵn lẻ nên lỗ cửa bị cắt qua để lại khe), lệnh `table_room_detect` (xem trước, chỉ đọc) và `table_room_detect_apply` (dò lại rồi tạo vùng đã tích, một bước hoàn tác), phần giao diện trong **Quản lý phòng**.

- `dev/test_room_detect.rb`: hình chữ nhật, đoạn chia nhỏ / chồng nhau, vách ngăn (hai phòng), tường dày hai lớp (ruột tường bị bỏ), hai lớp lồng nhau (vành bị bỏ nhờ độ dày trung bình), đầu hở (phòng không kín không thành vùng, báo số đầu hở), tường thừa nhô ra / nhô vào, khe cửa nối hai phòng, cột đứng một mình thành lỗ (qua `Rooms.holes!`), tam giác, hành lang hẹp theo ngưỡng, sai số dưới 1 mm khép kín, hở 5 mm không khép, hai phòng chạm góc, lưới 3 x 2, dấu nhận dạng ổn định, dữ liệu sai bị từ chối.
- `dev/test_room_detect_probe.rb` (model giả lập): bốn mặt tường, cao độ cắt tính từ chân tường, cắt cao hơn tường, lỗ cửa thấp / cao hơn mặt cắt, bỏ mặt nằm ngang, group và component lồng có dời chỗ, ngữ cảnh group đang mở, đối tượng / tag ẩn bị bỏ, quá nhiều mặt, mặt lõm, mặt nghiêng nhẹ.
- `dev/test_dialog_logic.rb`: lỗi khi chưa chọn / chọn mặt sàn / cắt cao hơn tường / tham số sai; xem trước không đổi model; tạo chỉ vùng được tích, dấu nhận dạng không còn khớp thì báo dò lại, tên và cao độ sàn đúng.
- `dev/test_ui.cjs`, `dev/test_ui_en.cjs`: mặc định 2400 / 350, gửi tham số đã sửa, vùng tích sẵn, bỏ tích cập nhật nút, chỉ gửi vùng đã tích, xóa kết quả sau khi tạo, bản dịch Anh.

**Chưa xác minh trong SketchUp thật:** giao tuyến trên model thật (tường có cửa, tường cong, group lồng nhau), hiệu năng với model lớn (giới hạn 30.000 mặt và 2.500 đoạn), hoàn tác một bước. Test ngoài SketchUp chỉ dùng model giả lập. Khi chạy `ruby dev/run_tests.rb` trong môi trường không đặt `LANG` UTF-8, `dev/test_storage_replace.rb` báo lỗi 3 mục do so chuỗi tiếng Việt khác mã hóa (đặt `LANG=C.UTF-8` thì đạt; có từ trước, không do bản này).

## Bản 1.1.1-beta.50 (trước đó)

Beta.50: `RoomVolume.create_volume` dựng khối phòng bằng cạnh thay vì mặt đùn: `add_edges` cho viền sàn và viền trần, `add_line` cho cạnh đứng ở mỗi góc, làm tương tự cho viền từng lỗ; không còn mặt, không còn vật liệu trong suốt. Nếu SketchUp tự sinh mặt từ cạnh khép kín thì xóa mặt rồi kiểm tra còn đủ cạnh, không đủ thì báo lỗi và hủy thao tác (khối cũ còn nguyên). Tag `VGD_ROOMS` mới tạo có màu xanh nhạt.

- `dev/test_room_volume.rb` (viết lại): 12 cạnh cho phòng bốn góc, không có mặt; viền sàn / trần đúng cao độ và chiều cao, cạnh đứng đúng từng góc; chiều viền không ảnh hưởng; phòng có hai lỗ ra 36 cạnh; mô phỏng SketchUp tự sinh mặt (mặt bị xóa, cạnh còn) và xóa mặt làm mất cạnh (báo lỗi, hủy thao tác); tag màu mới và giữ màu cũ; dựng lại giữ VGD ID; một thao tác; dựng nhiều phòng. Đạt. `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật (điểm cần thử đầu tiên):** `Entities#add_edges` / `add_line` có tự tạo mặt từ cạnh khép kín không, và `Entities#erase_entities` trên mặt có giữ lại cạnh không (nếu SketchUp xóa luôn cạnh, nút Dựng khối sẽ báo \"Không tạo được khung dây\", khi đó cần đổi cách dựng); mặt cắt có hết bị tô kín; khung dây dễ chọn bằng chuột hay khó chọn (khối chỉ chọn được bằng cạnh); màu cạnh theo tag khi bật Tô màu theo tag.

### Bản 1.1.1-beta.49 (trước đó)

Beta.49: nhấn Alt trong công cụ hút / đổ tag làm Windows mở thanh menu của SketchUp (Alt nhấn rồi thả mà không có phím nào xen giữa). Mỗi lần nhấn Alt (qua phím hoặc qua cờ chuột) công cụ gọi `PasteKeys.cancel_alt_menu` gửi một phím không gán (VK 0xE8, nhấn rồi thả) bằng `keybd_event` để Windows coi Alt đã đi kèm phím khác, không mở menu. Cùng điều kiện an toàn với cách dán ảnh: chỉ Windows, chỉ khi cửa sổ đang chọn thuộc tiến trình SketchUp; lỗi thì bỏ qua, công cụ vẫn chạy.

- `dev/test_tag_tree.rb`: nhấn Alt gửi phím chặn menu đúng một lần và vẫn đổi chế độ; giữ Alt (phím lặp) không gửi thêm; Ctrl không gửi; Alt báo qua cờ chuột cũng gửi một lần. `dev/test_paste_keys.rb`: gửi đúng một phím không gán, lỗi thì trả false không ném lỗi, không phải Windows thì không gửi. `ruby dev/run_tests.rb`, `test_ui*.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** thanh menu có thật sự không bật nữa khi thả Alt (cách làm dựa vào hành vi chuẩn của Windows: menu chỉ mở nếu không có phím nào xen giữa lúc nhấn và thả Alt); phím 0xE8 không gây hiệu ứng phụ trong SketchUp; thời điểm gửi phím so với việc SketchUp xử lý Alt.

### Bản 1.1.1-beta.48 (trước đó)

Beta.48: thêm cách 2 cho nút dán ảnh: Ruby gửi phím Ctrl+V của Windows (`core/paste_keys.rb`, Fiddle gọi `keybd_event`, lệnh `image_paste_keys`, sự kiện `paste_keys`; `injectedPaste` ở `html/images.js`) để cửa sổ xử lý như người dùng nhấn Ctrl+V thật. Chỉ gửi khi trang đang có tiêu điểm (`document.hasFocus()`) và cửa sổ đang chọn thuộc tiến trình SketchUp (`GetForegroundWindow` + `GetWindowThreadProcessId`); chỉ gửi tổ hợp Ctrl+V.

- `dev/test_paste_keys.rb` (mới, bản gửi giả, KHÔNG gửi phím thật): đúng thứ tự phím, lỗi được báo ra, không phải Windows thì từ chối, mã có kiểm tra tiến trình sở hữu cửa sổ, chỉ có hai mã phím. `dev/test_image_actions.rb`: `image_paste_keys` báo ok / không ok. `dev/test_ui_images.cjs`: Ruby gửi phím rồi sự kiện paste tới thì dán đúng món và không chạy các cách sau; Ruby báo không gửi được thì chuyển ngay; phím gửi mà không có paste nào tới (quá 1,2 giây) thì chuyển. `ruby dev/run_tests.rb`, `test_ui.cjs`, `test_ui_en.cjs`: đạt.

**Chưa xác minh trong SketchUp thật (rủi ro cao hơn các cách trước):** Ruby của SketchUp có nạp được `fiddle` và gọi `user32` không; phím Ctrl+V được gửi có tới trang BIM và sinh sự kiện paste ảnh không; nếu tiêu điểm không đúng cửa sổ BIM thì phím có thể rơi vào cửa sổ SketchUp chính (Ctrl+V trong SketchUp dán nội dung đã copy trong SketchUp), nên đã chặn bằng kiểm tra tiêu điểm của trang trước khi gửi, nhưng chưa thử thực tế; phần mềm diệt virus có thể coi `keybd_event` là đáng ngờ.

### Bản 1.1.1-beta.47 (trước đó)

Beta.47: nút dán ảnh thử trước hết lệnh dán của trình duyệt (`document.execCommand('paste')` vào một ô `contenteditable` tạm, như nhấn Ctrl+V; `nativePaste` ở `html/images.js`), sau đó mới tới API clipboard (1,5 giây) rồi PowerShell của beta.46.

- `dev/test_ui_images.cjs`: lệnh dán giả lập chạy được thì lưu luôn đúng món và loại ảnh, không gọi API clipboard hay Ruby; ô tạm được gỡ; clipboard chỉ có chữ thì báo chưa có ảnh, không lưu, không gọi Ruby; lệnh dán bị chặn thì chuyển sang cách tiếp theo. Các test beta.46 vẫn đạt. `ruby dev/run_tests.rb`, `test_ui.cjs`, `test_ui_en.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** cửa sổ SketchUp có cho `document.execCommand('paste')` chạy không (trình duyệt thường chặn lệnh này vì lý do bảo mật; nếu bị chặn thì tự chuyển sang cách tiếp theo); phần PowerShell như ghi ở beta.46 bên dưới.

### Bản 1.1.1-beta.46 (trước đó)

Beta.46: sửa nút dán ảnh từ clipboard không phản hồi (Ctrl+V vẫn tốt). Nút thử API clipboard của cửa sổ web tối đa 1,5 giây (chờ quyền mãi cũng không treo); lỗi, không có API hoặc không trả lời thì Ruby đọc ảnh clipboard bằng PowerShell (`core/clipboard_image.rb`, lệnh `image_clipboard`), gửi PNG về giao diện (sự kiện `clipboard_image`) để thu nhỏ và lưu bằng `image_set`.

- `dev/test_clipboard_image.rb` (mới, runner giả, KHÔNG chạy PowerShell thật): trả đúng bytes PNG, xóa file tạm, clipboard không có ảnh, PowerShell lỗi (chỉ dòng lỗi đầu), không có file, không phải PNG, quá lớn, không phải Windows thì báo dùng Ctrl+V; đường dẫn file đích đi bằng biến môi trường, lệnh chỉ đọc clipboard. `dev/test_image_actions.rb`: `image_clipboard` gửi đúng món / loại ảnh, từ chối mã lạ / loại lạ, báo lỗi khi không có ảnh, chưa lưu gì. `dev/test_ui_images.cjs`: web từ chối / không có API / không trả lời (chờ quá giờ) đều chuyển sang nhờ Ruby và có thông báo; Ruby gửi ảnh thì lưu đúng món, đúng loại ảnh. `ruby dev/run_tests.rb`, `test_ui.cjs`, `test_ui_en.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** việc chạy `powershell.exe` thật từ SketchUp (có thể hiện cửa sổ console chớp nhanh; phần mềm diệt virus có thể cảnh báo); `Clipboard.GetImage` lấy được ảnh chụp bằng Win+Shift+S và ảnh copy từ trình duyệt / Paint (ảnh có nền trong suốt có thể mất độ trong); thời gian chờ lần đầu; macOS chưa hỗ trợ.

### Bản 1.1.1-beta.45 (trước đó)

Beta.45: bỏ ô chọn độ cao hàng (Hàng: Vừa / Gọn / Thoáng) khỏi ngăn Chọn cột (đã có Ctrl + lăn chuột); sửa nút Xóa sheet bị chữ đỏ trên nền đỏ.

- `dev/test_ui_images.cjs`: ngăn Chọn cột không còn ô chọn độ cao hàng. `dev/test_ui_sheets.cjs`: tương phản chữ / nền của nút Xóa sheet đủ đọc ở trạng thái thường và sau lần bấm đầu (kiểm tra này báo lỗi với CSS cũ, đạt với CSS mới). `test_ui.cjs`, `test_ui_en.cjs`, `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** hiển thị nút Xóa sheet trong cửa sổ HtmlDialog thật. Bảng đã lưu với mật độ hàng Gọn / Thoáng vẫn giữ mật độ đó (không còn ô để đổi lại; Ctrl + lăn chuột đặt độ cao hàng riêng thay thế).

### Bản 1.1.1-beta.44 (trước đó)

Beta.44: (1) đổi chế độ bằng Alt mượt hơn: nhận phím qua cả `onKeyDown` lẫn cờ phím của sự kiện chuột, cùng một lần nhấn không tính hai lần, lần thả bị mất không bắt nhấn hai lần; (2) tô sáng đối tượng sắp được đổ theo cấp (khung bao group / component, hoặc mặt và cạnh), chiếu lên màn hình bằng cách chung với khung đánh dấu của bảng (`OutlineDrawing`, xử lý cả lúc mở sửa group); (3) nhãn trên con trỏ và dòng trạng thái bằng tiếng Anh theo 5D AutoTag; chỉ tính màu tag một lần thay vì mỗi lần rê chuột.

- `dev/test_tag_tree.rb`: Alt / Ctrl qua cờ chuột, báo trùng phím + cờ chỉ tính một lần, thả rồi nhấn lại đổi tiếp, lần thả bị mất vẫn tính lần nhấn sau (đồng hồ giả); tô sáng khung bao đúng vị trí thế giới ở cấp trên cùng và trong cùng (cộng dồn biến đổi các group), mặt / cạnh (tam giác và cạnh), không tô ở chế độ hút và khi chuột ở chỗ trống, lỗi chiếu không làm hỏng công cụ; chữ tiếng Anh của nhãn và dòng trạng thái. Đạt.

**Chưa xác minh trong SketchUp thật:** nguyên nhân thật khiến Alt đôi lúc phải nhấn hai lần (nghi thanh menu Windows lấy phím Alt khi thả; cách sửa mới chưa thử); đường pick (`PickHelper#path_at`) có gồm các group đang mở không (từ beta.8 công cụ nhận cả hai kiểu, xem bản beta.8; vẫn cần xác minh kiểu thật); khung tô sáng đúng vị trí khi đang mở sửa group và khi camera phối cảnh; tốc độ khi rê chuột trên model lớn (mỗi lần rê chế độ đổ có một lần pick và tính lại khung, mặt lớn có nhiều tam giác); `Face#mesh`, `View#text_bounds` ở SketchUp 2022.

### Bản 1.1.1-beta.43 (trước đó)

Beta.43: công cụ hút / đổ tag bỏ con trỏ riêng (xóa hai file SVG), làm theo cách dùng của 5D AutoTag: Alt đổi giữa hút và đổ, Ctrl đổi cấp đối tượng (trên cùng / trong cùng / mặt-cạnh), hút lấy tag đang hiển thị (kể cả tag con), nhãn tên + màu tag cạnh con trỏ vẽ bằng `View#draw2d` / `draw_text`.

- `dev/test_tag_tree.rb`: Alt đổi chế độ (giữ phím không đổi lặp), hút xong tự về đổ, chưa có tag thì bắt đầu ở hút và Alt không chuyển sang đổ; Ctrl đổi cấp theo vòng, đổ đúng đối tượng ở từng cấp (group ngoài cùng, group trong cùng, mặt; không có group thì chính mặt); hút lấy tag con đang hiển thị, mặt Untagged trong group lấy tag của group, không có tag lấy Untagged; nhãn chế độ hút (tên + ô màu) và chế độ đổ (tên + ô màu + nhãn đen cấp), chuột ở chỗ trống không vẽ nhãn, khi không có `View#text_bounds` thì ước lượng; không còn con trỏ riêng. Đạt. `test_ui.cjs`, `test_ui_en.cjs` (câu hướng dẫn mới đã dịch), `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** phím Alt / Ctrl có tới `onKeyDown` đúng một lần mỗi lần nhấn trên Windows (Alt có thể bị thanh menu của SketchUp lấy); `View#text_bounds` có trong SketchUp 2022 không (nếu không, bề rộng nhãn là ước lượng); hình dạng nhãn vẽ bằng `draw2d` / `draw_text` và việc nhãn cập nhật kịp khi rê chuột; tag đang hiển thị của mặt không có tag nằm trong group có tag (SketchUp tô theo tag của group hay của chính mặt) khớp với cách hút; Ctrl có làm SketchUp đổi sang chế độ sao chép của công cụ khác không.

### Bản 1.1.1-beta.42 (trước đó)

Beta.42: ô kiểu nét của tag hiện ký hiệu (nét liền, gạch, chấm, gạch chấm, gạch hai chấm, gạch ba chấm) thay cho chữ; `dev/test_ui_images.cjs` kiểm tra ký hiệu từng kiểu (số đoạn nét), tên lạ hiện chữ, gợi ý là tên kiểu, bấm chọn gửi `tm_line_style`, chọn lại kiểu đang dùng không gửi gì, Esc đóng, bảng nhập Excel hiện ký hiệu; `test_ui_en.cjs` (nhãn "Kiểu nét: ..." đã dịch) và các bộ khác đạt. **Chưa xác minh trong SketchUp thật:** tên kiểu nét thật của model có được nhận đúng ký hiệu không (nhận theo từ khóa tiếng Anh), danh sách hiện đúng vị trí trong cửa sổ thật.

Beta.39: nút Loại trừ tag luôn hiện trên thanh công cụ của Bảng khối lượng. Beta.40: con trỏ riêng cho công cụ hút / đổ tag. Beta.41: vẽ lại hai con trỏ theo mẫu con trỏ 5D AutoTag người dùng cung cấp (ống hút kèm vòng tròn, thùng sơn kèm giọt sơn, viền trắng), điểm nóng ở tâm vòng và giọt sơn.

- `dev/test_tag_tree.rb` (beta.40-41, con trỏ riêng): đã bỏ ở beta.43.
- `dev/test_ui_images.cjs`: nút Loại trừ tag hiện cả khi chưa loại trừ tag nào (chữ "Loại trừ tag"), có số khi đang loại trừ. Cùng `test_ui.cjs`, `test_ui_sheets.cjs`, `test_ui_en.cjs`, `test_report_page.cjs`, `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** vị trí nút Loại trừ tag trên thanh trong cửa sổ thật.

## Bản 1.1.1-beta.38: đã kiểm tra tự động

Quản lý phòng, đợt 4 và 5. Đợt 4: "Gợi ý mã cho phòng đã chọn" điền mã cho phòng đã chọn còn trống mã theo tiền tố và tầng (vd WC-T1-01), không đổi mã đã có, không trùng mã có sẵn. Đợt 5: mục "Cần kiểm tra" liệt kê phòng thiếu tầng hoặc thiếu mã; bấm một dòng để mở đúng phòng. Phòng chưa dựng khối 3D chỉ được đếm.

- `dev/test_ui.cjs`: gợi ý mã WC-T1-01 / WC-T1-02 và giữ mã P02; liệt kê 8 phòng cần kiểm tra; bấm mở đúng phòng. Đạt.
- `dev/test_ui_en.cjs`, `test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_report_page.cjs`: đạt. `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** bố cục các mục mới trong hộp Quản lý phòng với model thật.

## Bản 1.1.1-beta.37: đã kiểm tra tự động

Quản lý phòng, đợt 3: chọn từng phòng (ô chọn), "Chọn tất cả đang hiện", "Bỏ chọn"; đổi tầng, chiều cao và hoàn thiện sàn / tường / trần cho các phòng đã chọn bằng một lần gửi (Ruby kiểm tra cả danh sách, một bước hoàn tác). Ô để trống thì giữ nguyên. Chưa xóa được một hoàn thiện đã có bằng ô trống.

- `dev/test_ui.cjs`: chọn ba phòng, đổi tầng, chiều cao, hoàn thiện sàn; kiểm tra gói gửi đi đúng và phòng khác giữ nguyên; bỏ chọn. Đạt.
- `dev/test_ui_en.cjs`, `test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_report_page.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** hoàn tác một lần đổi hàng loạt trong SketchUp.

## Bản 1.1.1-beta.36: đã kiểm tra tự động

Quản lý phòng, đợt 2: "Nhóm theo tầng" chia danh sách theo từng tầng, mỗi nhóm ghi số phòng, gập / mở được; nhóm không còn phòng khớp tìm kiếm thì ẩn. Phòng có tầng đã xóa hoặc chưa có tầng nằm chung nhóm "Chưa có tầng". Chỉ đổi cách hiển thị.

- `dev/test_ui.cjs`: hai nhóm với số phòng, gập một nhóm, tìm theo mã ẩn nhóm không khớp, bỏ nhóm thì về danh sách phẳng. Đạt.
- `dev/test_ui_en.cjs`: chuỗi mới có bản dịch. Đạt.
- `dev/test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_report_page.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** bố cục nhóm trong hộp Quản lý phòng.

## Bản 1.1.1-beta.35: đã kiểm tra tự động

Quản lý phòng, đợt 1 (gọn cho nhiều phòng): ô tìm theo tên hoặc mã (không phân biệt hoa thường, dấu), lọc theo tầng (gồm "Chưa có tầng"), mỗi phòng có hàng tóm tắt và nút ▾ / ▸ để thu gọn, nút "Thu gọn tất cả" / "Mở tất cả", đếm "Hiển thị X / Y phòng". Tìm và lọc chỉ ẩn hàng trên màn hình, không đổi dữ liệu. Trạng thái tìm, lọc và thu gọn giữ khi bảng làm mới.

- `dev/test_ui.cjs`: tìm "p03" và "phong 12", lọc không tầng và theo tầng, thu gọn một phòng và giữ sau khi làm mới, nút thu gọn / mở tất cả. Đạt.
- `dev/test_ui_en.cjs`: chuỗi mới có bản dịch Anh. Đạt.
- `dev/test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_report_page.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** bố cục hộp Quản lý phòng khi có nhiều phòng.

## Bản 1.1.1-beta.34: đã kiểm tra tự động

Quản lý phòng: tên phòng được phép trùng (vd hai "Vệ sinh" trong cùng một tầng hoặc khác tầng); mã phòng vẫn không được trùng trong toàn model (không phân biệt hoa thường, mã rỗng không tính).

- `dev/test_rooms.rb`: tên trùng với mã khác được nhận; mã trùng vẫn bị từ chối (trước khi sửa: tên trùng bị từ chối, kiểm tra đỏ).
- `ruby dev/run_tests.rb` và `dev/test_dialog_logic.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** nhập hai phòng cùng tên, khác mã trong hộp Quản lý phòng.

## Bản 1.1.1-beta.33: đã kiểm tra tự động

Quản lý phòng: sửa tên / mã / tầng của một phòng làm hộp quay về phòng đầu tiên sau mỗi lần nhập (bảng được dựng lại làm mất vị trí cuộn). Giờ hộp giữ vị trí cuộn khi bảng làm mới.

- `dev/test_ui.cjs`: thêm kiểm tra 12 phòng, cuộn xuống cuối, sửa tên phòng cuối, vị trí cuộn không đổi và tên mới hiện đúng (trước khi sửa: cuộn 2194 về 0, kiểm tra đỏ).
- `dev/test_ui.cjs`, `test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_ui_en.cjs`, `test_report_page.cjs`: đạt. `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** nhập tên phòng trong hộp Quản lý phòng với model thật.

## Bản 1.1.1-beta.32: đã kiểm tra tự động

Đọc móng và mái do VGD Structure 0.29.0-beta.1 dựng (`core/structure_source.rb`): kind `footing` (dims như cột, tính thể tích), `roof` (diện tích nghiêng, thể tích = diện tích x dày), nhóm chứa `footings`, `roofs`.

- `dev/test_structure_source.rb`: thêm kiểm tra đế móng 1200 x 1000 x 400 (0,48 m³) và tấm mái 50 m² dày 100 (5 m³), cách tính mặc định, nhóm chứa. `ruby dev/run_tests.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** bảng khối lượng với móng, mái dựng thật.

## Bản 1.1.1-beta.31: đã kiểm tra tự động

Rà lại beta.28–30, sửa lỗi (mỗi lỗi có test tái hiện viết trước khi sửa):

- Công cụ hút / đổ cũ báo thoát muộn từng tắt phiên mới (và trả Color by Tag sai lúc): mọi lời gọi lại mang theo công cụ, công cụ cũ bị bỏ qua (`paint_tool?`).
- Đổi file SketchUp khi đang bật công cụ: đổ tag từng ghi theo file của cửa sổ; nay luôn ghi vào file đã bật công cụ (`@paint[:model]`, `tm_default_layer`).
- Đóng cửa sổ khi đang đổ: công cụ từng chạy tiếp, Color by Tag còn bật, mở lại cửa sổ thì nút báo sai trạng thái; nay đóng cửa sổ là thoát công cụ (`tm_paint_shutdown`) và dữ liệu tab gửi kèm trạng thái công cụ (`paint`).
- Bấm Tô màu theo tag trong lúc đổ: thoát công cụ từng ghi đè lựa chọn của người dùng; nay giữ.
- Đổ cho cả lựa chọn từng bỏ cạnh (dùng bộ lọc của Gán tag), kể cả khi bấm đúng vào cạnh; nay đổ cho mọi thứ có tag trong lựa chọn.
- Tên Layer0 lộ ở chip ghim / gần đây và ô Gán tag: nay ghi Untagged; dòng Untagged không còn nút ghim.

Kiểm tra: `dev/test_tag_tree.rb` (thêm 7 kiểm tra), `dev/test_ui_images.cjs` (520), `dev/test_ui_en.cjs`, `dev/test_ui.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`, `ruby tests/test_vgd_conventions.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** như beta.30; thêm: `select_tool(nil)` trong lúc đóng cửa sổ.

## Bản 1.1.1-beta.30: đã kiểm tra tự động

Công cụ Hút / đổ tag (như Paint Bucket), thay Lấy mẫu; bật Color by Tag trong lúc dùng.

- `dev/test_tag_tree.rb`: bật công cụ (Color by Tag bật, không thành bước hoàn tác); bấm đổ đối tượng ở cấp đang mở, không vào bên trong, một bước hoàn tác; bấm lại món đúng tag không tạo bước hoàn tác; Alt + bấm hút (cả chỗ trống); Shift + bấm mọi bản sao, bỏ bản khóa; bấm món trong lựa chọn đổ cả lựa chọn, món ngoài chỉ món đó; tag chưa có được tạo, ghi gần đây; đổ Untagged; báo tag đang tắt; Esc trả Color by Tag như trước, deactivate sau đó không báo hai lần; bấm nút lần nữa thì thoát và giữ Color by Tag đã bật từ trước; tên sai bị từ chối; đang mở group thì đổ ở cấp đó.
- `dev/test_ui_images.cjs` (515): nút gửi tag ở ô Gán tag; thanh đổ tag theo trạng thái Ruby; hút tag chọn đúng tag, mở thư mục; bấm tên tag hoặc đổi ô Gán tag khi đang bật thì đổi tag để đổ, đã thoát thì không; Thoát.
- `dev/test_ui_en.cjs`, `dev/test_ui.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`, `ruby tests/test_vgd_conventions.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** cờ Alt / Shift của `onLButtonDown` (Alt trên Windows có thể làm thanh menu của SketchUp nhận phím), đổi `DisplayColorByLayer` ngoài thao tác có tạo bước hoàn tác hay không, `Group#definition.instances` cho Shift + bấm group, trạng thái thanh trạng thái (status bar).

## Bản 1.1.1-beta.29: đã kiểm tra tự động

Soạn tag, đợt A + B so với Auto Tag: tạo tag / thư mục, đổi tên bằng nhấp đúp, rã thư mục, bật / tắt tất cả tag hoặc thư mục, thư mục theo scene, danh sách loại trừ, chế độ thu gọn.

- `dev/test_tag_tree.rb`: `tm_all_visible` (Untagged giữ hiện, không tạo bước hoàn tác khi không có gì đổi, SketchUp cũ báo rõ); `tm_create` (tag ở gốc / trong thư mục, thư mục gốc / con, tên trùng tag hoặc thư mục cùng cấp, rỗng, quá dài, Untagged / Layer0, thư mục lạ); `tm_rename` (tag, thư mục, ghim / gần đây theo tên mới, đổi hoa thường của chính nó, Untagged, trùng tên); `tm_explode` (thư mục con lên thư mục cha, thư mục gốc ra ngoài cùng); `tm_hide_words` (lưu, giới hạn từ khóa, xóa trống); `tm_scene_visibility` với thư mục (`Page#layer_folders`, SketchUp cũ báo rõ). `dev/test_settings.rb`: thêm mục `tag_hide_words`.
- `dev/test_ui_images.cjs` (507): ô tạo (gốc, trong thư mục, tên trống), menu chuột phải của thư mục (scene, tạo bên trong, rã), nhấp đúp đổi tên (Enter, Esc, Untagged không đổi), Bật / Tắt tất cả, Chế độ thu gọn (nhớ localStorage), danh sách loại trừ (ẩn thư mục cả nội dung, không phân biệt hoa thường / dấu, đếm mục ẩn, sửa và lưu).
- `dev/test_ui_en.cjs`, `dev/test_ui.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`, `ruby tests/test_vgd_conventions.rb`: đạt.

**Chưa xác minh trong SketchUp thật:** `LayerFolder#add_folder` / `Layers#add_folder` nhận thư mục có sẵn để chuyển chỗ và `remove_folder` (Rã thư mục; bản giả lập làm theo tài liệu API), `LayerFolder#name=` / `Layer#name=`, `Page#layer_folders` và `Page#set_visibility` với thư mục, nhấp đúp đổi tên trong HtmlDialog thật.

## Bản 1.1.1-beta.28: đã kiểm tra tự động

Soạn tag: tag mặc định hiện tên Untagged và đứng đầu; chuột phải vào tag để hiện / ẩn ở mọi scene, có danh sách scene loại trừ; gom lệnh ít dùng vào nút Thêm ▾ và Nhập / xuất ▾.

- `dev/test_tag_tree.rb`: cờ `default` cho Untagged / Layer0; danh sách scene (lưu tag hay không, tag đang ẩn); `tm_scene_visibility` ẩn / hiện ở mọi scene, giữ nguyên scene loại trừ, bỏ qua scene không lưu tag, không đổi hiển thị model khi scene đang mở bị loại trừ, từ chối Untagged, scene không có, giá trị sai.
- `dev/test_ui_images.cjs` (483): thứ tự Untagged → thư mục → tag; tìm "untag"; menu chuột phải (đếm scene đang hiện, trạng thái từng scene, scene không lưu tag không tick được, gửi đúng `{id, visible, exclude}`, nhớ loại trừ trong phiên, Esc / bấm ra ngoài / dữ liệu mới thì đóng, Untagged và model chưa có scene không có nút); menu Thêm và Nhập / xuất mở / đóng đúng.
- `dev/test_ui_en.cjs` (chữ mới và thông báo Ruby mới có bản dịch), `dev/test_ui.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`: đạt.
- Đã chụp ảnh ở 860 × 640 (menu chuột phải, Thêm ▾, Nhập / xuất ▾).

**Chưa xác minh trong SketchUp thật:** `Page#set_visibility` trên model có scene thật (scene lưu / không lưu Visible Tags, scene đang mở bị loại trừ), hoàn tác một bước; menu chuột phải trong HtmlDialog thật (CEF có thể hiện menu mặc định nếu không chặn được).

## Bản 1.1.1-beta.27: đã kiểm tra tự động

Giao diện gọn: hàng tab chung hàng đầu, Tùy chọn / Công cụ lên thanh trên (bỏ hàng dưới bảng), Đổi tên / Mặt trước / Loại trừ tag vào menu Công cụ (nhóm Bảng), menu Công cụ chia nhóm gập, bảng Preset và hộp Cập nhật ảnh gập sẵn, chữ ngắn hơn.

- `dev/test_ui_images.cjs` (462): nút preset ghi "Preset: <tên>"; bảng Preset có 7 nhóm gập sẵn với dòng tóm tắt đúng (đơn vị, cỡ / góc nhìn ảnh, số từ khóa); thứ tự 7 công tắc Tùy chọn theo nhóm mới; menu Công cụ có nhóm Bảng (Loại trừ tag, Đổi tên..., Mặt trước...); trang sạch: menu Công cụ chỉ mở nhóm Xuất, nằm trọn trong cửa sổ 860 × 740, mở nhóm thì nhớ (localStorage `vgd.bim.tools.open`); chip Loại trừ N tag hiện / cập nhật số khi tick, bấm chip mở / đóng ngăn; hộp Cập nhật ảnh gập "Ảnh khác"; thanh sheet nằm dưới khung bảng.
- `dev/test_ui.cjs`, `dev/test_ui_sheets.cjs` (97), `dev/test_ui_en.cjs` (tiếng Anh: mọi chữ mới có bản dịch, gồm mẫu "Preset: …", "Loại trừ N tag", "bỏ N từ khóa", tóm tắt ảnh), `dev/test_report_page.cjs`, `ruby dev/run_tests.rb`: đạt.
- Lưu ý môi trường: `dev/test_storage_replace.rb` cần locale UTF-8 (`LANG=C.UTF-8`) vì so chữ có dấu đọc từ file; CI chạy UTF-8.
- Đã chụp ảnh trước / sau ở 860 × 740 (Bảng khối lượng, Tùy chọn, Công cụ, Preset).

**Chưa xác minh trong SketchUp thật:** bố cục mới trong HtmlDialog thật (hàng tab chung hàng đầu ở cửa sổ hẹp, menu Công cụ có cuộn khi cửa sổ thấp), nút gạt Tùy chọn trượt mượt khi khu menu nằm trên thanh công cụ.

## Bản 1.1.1-beta.26: đã kiểm tra tự động

Cao độ sàn phòng theo tầng (phòng chỉ nhập chiều cao; hạ nền khác thì nhập tay).

- `dev/test_rooms.rb`: nguồn cao độ được giữ / từ chối; cao độ theo tầng bỏ qua số đã lưu; hạ nền dùng cao độ nhập tay; tầng đã xóa giữ cao độ đã lưu; phòng cũ được chuyển đúng (không đổi số liệu); đổi cao độ tầng thì phòng tự đổi; tạo từ mặt chọn tầng sát cao độ; gán món theo cao độ dùng cao độ theo tầng.
- `dev/test_ui.cjs`: ô cao độ sàn khóa với phòng theo tầng; bật Hạ nền khác mở ô và gửi nguồn nhập tay; bỏ tầng thì bắt buộc nhập tay.
- Các bộ Playwright khác (ảnh, sheet, tiếng Anh, báo cáo) và test Ruby đầy đủ đạt.

**Chưa xác minh trong SketchUp thật:** tạo phòng từ mặt trên model thật (mặt sát tầng và mặt hạ nền); đổi cao độ tầng rồi kiểm tra khối 3D cần Dựng lại khối.
**Lưu ý:** khối 3D đã dựng trước đó không tự đổi khi đổi cao độ tầng.

## Bản 1.1.1-beta.25: đã kiểm tra tự động

Sửa lỗi người dùng báo: gán tầng theo cao độ không chạy khi chọn tất cả món trong model. Nguyên nhân: bảng nổi lấy các dòng đang chọn lúc MỞ bảng, chọn thêm sau đó không được dùng. Cùng lỗi ở Gán phòng và Đặt mã đối tượng. Dòng gộp chỉ gán cho món đầu tiên.

- `dev/test_ui.cjs`: mở bảng gán tầng khi chọn một dòng, rồi chọn thêm bằng chuột (Shift), bấm gán: gửi đủ `[0,1,2]`. Đã kiểm tra: test thất bại trước khi sửa.
- Các bộ Playwright khác (ảnh, sheet, tiếng Anh, báo cáo) đạt.

**Chưa xác minh trong SketchUp thật:** gán tầng cho cả model (vài nghìn món) có đủ nhanh và không lỗi trên model thật; dòng gộp trên SketchUp thật.
**Lưu ý:** dòng chữ đếm "N dòng đang chọn" trong bảng nổi vẫn tính lúc mở; nút đã dùng đúng lựa chọn lúc bấm.

## Bản 1.1.1-beta.24: đã kiểm tra tự động

Dọn code thừa và gộp tính hộp bao (`Table.base_point`, một lần cho mỗi món).

- `dev/test_table.rb`: tâm đáy X, Y và cao độ đáy Z đúng mm; chỉ tính hộp bao một lần cho món.
- Bộ test Ruby đầy đủ (`run_tests.rb`), test quy ước repo, và năm bộ Playwright đều đạt.

**Chưa xác minh trong SketchUp thật:** dựng bảng và gợi ý tầng / phòng trên model thật (kết quả không đổi về logic).

## Bản 1.1.1-beta.23: đã kiểm tra tự động

Nhóm lỗi vừa của đợt rà soát: tô màu tag là thao tác hoàn tác; ghi file an toàn; khối phòng tìm trong group lồng; diện tích ước tính; chụp không zoom khi thiếu hộp bao.

- `dev/test_storage_replace.rb` (mới): thay file cũ, không còn `.bak`, đổi tên lỗi giữ nguyên file cũ, khôi phục `.bak` dở.
- `dev/test_tag_tree.rb`: tô màu tag là bước hoàn tác.
- `dev/test_quantity.rb`, `dev/test_structure_source.rb`: diện tích khung bao có ghi chú ước tính; diện tích mặt thật không có ghi chú.
- `dev/test_room_volume.rb`: tìm khối trong group lồng nhau.
- `dev/test_capture.rb`: món không đo được hộp bao không gọi `View#zoom`.
- Playwright: `test_ui_en.cjs` (nhãn tường phòng có bản dịch mới).

**Chưa xác minh trong SketchUp thật:** thao tác hoàn tác của tô màu tag; ghi file khi file đang bị phần mềm khác giữ (đổi tên thật trên Windows); chụp món không có hộp bao.

## Bản 1.1.1-beta.22: đã kiểm tra tự động

Sửa ba lỗi rà soát: vị trí món trong group đang mở, mã đối tượng sửa tay trùng, tải lại code khi đang bận.

- `dev/test_open_group.rb` (mới, đưa vào `run_tests.rb`): tích biến đổi của đường dẫn; quét lựa chọn trong group đang mở cho đúng vị trí (không theo `edit_transform` sai).
- `dev/test_object_code.rb`: `check_edit!` từ chối mã trùng (khác hoa thường), mã của chính món được giữ, xóa mã luôn được, một mã cho nhiều món bị từ chối.
- `dev/test_dialog_logic.rb`: sửa tay mã trùng báo lỗi và không mở bước hoàn tác; sửa mã mới được ghi.
- `dev/test_loader_menu.rb`: tải lại khi đang chụp hoặc đang vẽ không nạp file nào, báo việc đang làm.
- Các test cũ dùng stub `Geometry` / `Geom::Transformation` đã thêm `path_transform` và phép nhân điểm (đúng như SketchUp thật).
- Playwright (`test_ui`, `test_ui_images`, `test_ui_sheets`, `test_ui_en`): xem kết quả trong báo cáo cuối lượt.

**Chưa xác minh trong SketchUp thật:** vị trí món trong group đang mở trên SketchUp 2024 / 2025; hộp tải lại khi đang chụp thật; `layers.add` khi tag đã tồn tại.

## Bản 1.1.1-beta.21: đã kiểm tra tự động

Khóa sheet: sheet khóa giữ các món đã khóa, không đổi theo lựa chọn; mở khóa thì theo lựa chọn; xuất nhiều sheet dựng đúng món của từng sheet khóa.

- `dev/test_sheet_lock.rb`: chuỗi mã bền của món lồng, chụp lựa chọn (từ chối rỗng, mã 0, quá nhiều), tìm lại trong model (hai bản sao cùng định nghĩa cho hai món khác nhau), món đã xóa được đếm là thiếu, dữ liệu khóa sai bị từ chối.
- `dev/test_dialog_logic.rb`: khóa sheet thường theo lựa chọn; mở sheet khóa dùng đúng món đã khóa; chọn món khác không đổi bảng; mở khóa trả về lựa chọn; thao tác sai bị từ chối.
- `dev/test_sheets.rb`: sheet khóa hợp lệ giữ `lock`, sheet có khóa sai bỏ `lock` nhưng giữ sheet.
- `dev/test_ui_sheets.cjs`: nút khóa gửi lệnh khóa; Ruby xác nhận thì nút bật, tab có dấu khóa, tên tab không đổi, khóa được lưu; chuyển sang sheet thường gửi bỏ khóa, quay lại gửi lại khóa; bấm mở khóa; sheet mới không kế thừa khóa; xuất nhiều sheet có sheet khóa (Ruby mô phỏng) đủ mọi sheet và dựng lại đúng khóa.

**Chưa xác minh trong SketchUp thật:** `Model#entities` / `definition.entities` khi tìm lại món trong model lớn (thời gian quét một lần khi mở khóa hoặc mở sheet khóa); `persistent_id` giữ nguyên sau khi lưu và mở lại file; kiểm tra khóa và xuất bằng cửa sổ HtmlDialog thật.

## Bản 1.1.1-beta.20: đã kiểm tra tự động

Kéo đổi chỗ tab sheet (HTML5 kéo thả, đổi chỗ khi kéo, tab khác trượt bằng FLIP 150 ms, chốt khi thả).

- `test_ui_sheets.cjs`: kéo tab đầu xuống cuối: các tab khác đang trượt giữa chừng, thứ tự đúng, sheet đang mở không đổi, thứ tự được lưu vào `table_view`, sau đó bấm tab mở đúng sheet.
- `test_ui_en.cjs`: tooltip sheet có bản dịch EN mới.

**Chưa xác minh trong SketchUp thật:** kéo thả tab sheet trong cửa sổ HtmlDialog thật (CEF).

## Bản 1.1.1-beta.19: đã kiểm tra tự động

Nút **Cập nhật từ bảng hiện tại** và **Xóa preset này** trong khối Đang chọn của bảng Preset (chỉ với preset tự tạo; preset có sẵn chỉ hiện ghi chú).

- `test_ui_images.cjs`: chọn preset tự tạo, bấm Cập nhật thì gửi `save` đúng tên và đúng cột / thiết lập đang hiện; bấm Xóa thì gửi `delete` đúng tên; chọn preset có sẵn thì không có nút nào trong khối và có ghi chú.
- `test_ui_en.cjs`: chuỗi tiếng Việt mới có bản dịch EN.

**Chưa xác minh trong SketchUp thật:** lưu và xóa preset qua cửa sổ SketchUp thật (lệnh Ruby `table_preset` đã có từ trước, không đổi).

## Bản 1.1.1-beta.18: đã kiểm tra tự động

Các ô tìm chỉ khớp đúng chữ hoa / thường và có dấu. Bản này dùng chung `foldText` (bỏ dấu, đ thành d, chữ thường) cho mọi ô tìm và lọc, kể cả gợi ý khi sửa ô.

- `test_ui.cjs`: `foldText('Bàn ĐÔI Ắ') = 'ban doi a'`; tìm "BAN DOI" thấy đúng dòng "Bàn Đôi"; tìm "ban" vẫn thấy; tìm cột "MO TA" chỉ thấy "Mô tả"; Loại trừ tag tìm "tuong" thấy "000 TUONG" và không thấy "000 CUA". Đã kiểm: trên code trước bản này test báo lỗi.
- `test_ui_en.cjs`, `test_ui_images.cjs`, `test_ui_sheets.cjs`, `test_report_page.cjs`: đạt.

**Chưa xác minh trong SketchUp thật:** các ô tìm với tiếng Việt có dấu trong cửa sổ SketchUp; gợi ý tự điền khi sửa ô với chữ không dấu.

## Bản 1.1.1-beta.17: đã kiểm tra tự động

Preset JSON không mang định nghĩa cột thêm tay nên file khác không nhận được kiểu cột; khóa `custom_N` khác nghĩa giữa các máy có thể gán nhầm cột.

- `test_preset_custom.rb` (mới): xuất có định nghĩa; nhập vào máy chưa có cột (tạo mới, đổi khóa, giữ tiêu đề); máy đã có đúng định nghĩa (dùng lại); máy có cùng khóa nhưng khác định nghĩa (không gán nhầm); tệp cũ không có định nghĩa (bỏ khóa lạ); định nghĩa sai (từ chối, không lưu gì).
- Toàn bộ `ruby dev/run_tests.rb` đạt (gồm test preset cũ).

**Chưa xác minh trong SketchUp thật:** xuất / nhập preset giữa hai file SketchUp và hai máy; hộp chọn file trong SketchUp.

## Bản 1.1.1-beta.16: đã kiểm tra tự động

Nút dán ảnh từ clipboard không đọc được clipboard trong SketchUp (đã có từ trước, nguyên nhân chưa rõ). Bản này chỉ làm thông báo rõ hơn để chẩn đoán; chưa sửa nguyên nhân.

- `test_ui_images.cjs`: khi clipboard bị từ chối, thông báo ghi `NotAllowedError`; khi trình duyệt không có API clipboard, thông báo nói rõ nguyên nhân.
- `test_ui_en.cjs`: câu thông báo mới có bản dịch tiếng Anh.

**Chưa xác minh trong SketchUp thật:** nút dán và thông báo mới trong SketchUp; nguyên nhân gốc vẫn cần xác định từ thông báo đó.

## Bản 1.1.1-beta.15: đã kiểm tra tự động

Sửa: sửa tên, cập nhật ảnh hay sửa một ô làm bảng nhảy lên đầu, mất dấu món đang làm.

- `test_ui.cjs`: đặt bảng cuộn xuống dòng 60 px, vẽ lại bảng, vị trí cuộn vẫn là 60 px. Đã kiểm: bỏ phần giữ vị trí trong `renderGrid` thì test báo lỗi (về 0 px).

**Chưa xác minh trong SketchUp thật:** sửa tên / cập nhật ảnh ở món cuối bảng (món 100) trên model thật; bảng có giữ vị trí.

## Bản 1.1.1-beta.14: đã kiểm tra tự động

Cập nhật viền phòng từ đúng một mặt đang chọn (không cần vẽ lại phòng).

- `test_dialog_logic.rb`: viền và cao độ theo mặt mới; tên, mã, chiều cao giữ nguyên; chọn nhiều mặt bị từ chối và viền không đổi; mã phòng không có thì báo lỗi; dữ liệu gửi lên sai bị từ chối. Viền 4 x 3 m được khôi phục cho các kiểm tra gán món phía sau.
- `test_ui.cjs`: nút Cập nhật viền gửi đúng mã phòng.
- Lỗi tìm được khi viết test: file test không nạp `core/room_volume.rb` nên `RoomVolume` không có; đã thêm vào danh sách nạp của test.

**Chưa xác minh trong SketchUp thật:** chọn mặt rồi bấm cập nhật trên model thật; khối 3D cũ không đổi cho đến khi Dựng lại; hoàn tác.

## Bản 1.1.1-beta.13: đã kiểm tra tự động

Nhập VGD Room vào VGD_BIM (dựng khối 3D của phòng) và đổi nút Dựng khối sang gọi trực tiếp `core/room_volume.rb`.

- `test_room_volume.rb` (khôi phục từ bản VGD_Room, đổi sang module của BIM): dữ liệu sai bị từ chối, khối đúng viền / cao độ / chiều cao / hướng, lỗ, tag / vật liệu / tên, VGD ID giữ khi dựng lại, khối khóa, một thao tác cho một và cho cả đợt, hủy khi lỗi.
- `test_ui.cjs`: nút Dựng khối (đổi thành Dựng lại khối khi đã có khối) và Dựng khối tất cả phòng gửi đúng lệnh.
- `test_ui_en.cjs`: nhãn tiếng Anh của hai nút.

**Chưa làm:** dò vùng phòng từ tường (đặc tả `docs/vgd_bim/ROOM_FROM_WALLS.md`, còn các điểm D1–D4 cần chốt).

**Chưa xác minh trong SketchUp thật:** khối 3D dựng trên model thật, hoàn tác, khối cũ của VGD_Room bản trước được nhận diện qua `kind = room`.

## Bản 1.1.1-beta.12: đã kiểm tra tự động

Sửa: so sánh phiên bản vẫn dùng mốc / kết quả của file cũ sau khi mở file khác.

- `test_dialog_logic.rb`: thao tác mốc khi model đang mở khác với model của cửa sổ thì nạp lại cửa sổ trước; cùng file thì không nạp lại.
- `test_ui.cjs`: đổi file (nhận `config` với mã file khác) thì xóa danh sách mốc và kết quả so sánh; bấm So sánh phiên bản xóa danh sách cũ trước khi xin danh sách mới. Đã kiểm: bỏ phần reset thì test báo lỗi.

**Chưa xác minh trong SketchUp thật:** mở file thứ hai trong cùng phiên SketchUp, mở panel So sánh phiên bản: chỉ thấy mốc của file thứ hai.

## Bản 1.1.1-beta.11: đã kiểm tra tự động

Cột mốc 4 (phần): điều kiện lọc theo nhóm hạng mục cho luật kiểm tra.

- `test_check_rules.rb`: luật có nhóm được giữ; nhóm rỗng nghĩa là mọi nhóm; nhóm không có trong danh sách và nhóm sai kiểu bị từ chối; luật chỉ xét dòng đúng nhóm; luật cũ (không có trường nhóm) vẫn áp cho mọi nhóm.
- `test_ui.cjs`: mỗi luật có ô Nhóm hạng mục, mặc định Tất cả nhóm.

**Chưa xác minh trong SketchUp thật:** ô Nhóm hạng mục trong hộp Luật kiểm tra hiển thị đúng, và kết quả kiểm tra chỉ gồm món đúng nhóm.

## Bản 1.1.1-beta.10: đã kiểm tra tự động

Gỡ plugin VGD_Room và các nút Dựng khối (theo quyết định ngày 18/11/2026: việc xác định phòng do VGD Structure làm).

- `test_dialog_logic.rb`: bỏ bộ kiểm tra dựng khối qua cầu nối (`table_room_build`, `table_room_build_all`). Các kiểm tra còn lại (phòng, tầng, vật liệu, VGD ID, Structure) vẫn đạt.
- `test_ui.cjs`: bỏ các kiểm tra nút Dựng khối / Dựng khối tất cả phòng. Các kiểm tra phòng khác (sửa, xóa, tạo từ mặt đang chọn, gán theo vị trí) vẫn đạt.
- `test_ui_en.cjs`: đổi thông báo tạo phòng (không còn câu về VGD_Room).
- `tests/test_vgd_conventions.rb`: danh sách ngoại lệ "không có mục menu" để rỗng (VGD_Room đã bỏ).
- `plugins/VGD_Structure/dev/test_bridge.rb`: chỉ so sánh bản sao cầu nối với VGD_BIM (không còn VGD_Room).

**Chưa xác minh trong SketchUp thật:** model cũ có khối phòng do VGD_Room dựng vẫn mở được, không tính khối lượng và không gây lỗi bảng.

## Bản 1.1.1-beta.9: đã kiểm tra tự động

Chạy từ `plugins/VGD_BIM`: `ruby dev/run_tests.rb` (cú pháp `ui/dialog.rb` và các test Ruby) và các bộ Playwright `dev/test_ui.cjs`, `dev/test_ui_images.cjs`, `dev/test_ui_en.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_report_page.cjs`. Đã chạy đủ và đạt.

- `test_ui.cjs` (mới ở beta.9): hộp thông báo sau khi xuất hiện đúng đường dẫn; nền hộp lấy từ token `--surface` của theme chung; Xem ngay gọi `export_open`, Mở thư mục gọi `export_open_folder`, Đóng tắt hộp.
- `test_ui.cjs` (mới ở beta.8): xuất khi đang gộp dòng và thu gọn nhóm vẫn đủ mọi món; Mở / Thu gọn tất cả.
- Bản sửa beta.8 đã được bắt bằng test: chạy `test_ui.cjs` với `app.js` của beta.7 dừng đúng ở kiểm tra xuất khi đang gộp dòng.

**Chưa xác minh trong SketchUp thật:**
- File .xlsx xuất từ bảng đang gộp dòng và thu gọn nhóm có đủ mọi món và tổng đúng.
- Popover Nhóm theo hiển thị đúng.
- Hộp thông báo sau khi xuất hiện đúng trong cửa sổ SketchUp, cả hai theme.
- Nút **Xem ngay** và **Mở thư mục chứa file** (`UI.openURL` với file và thư mục trên Windows) mở đúng file và thư mục.
- Lệnh `export_open` không nhận đường dẫn từ giao diện; chỉ mở file Ruby đã ghi (chưa có test Ruby riêng cho nhánh này, chỉ kiểm tra bằng đọc mã và cú pháp).

## Bản 1.1.0-beta.77: đã kiểm tra tự động

Chạy từ `plugins/VGD_BIM`: `ruby dev/run_tests.rb` (cú pháp mọi file Ruby và 35 bộ test) và các bộ Playwright `dev/test_ui.cjs`, `dev/test_ui_images.cjs`, `dev/test_ui_en.cjs`, `dev/test_report_page.cjs`.

- `test_row_order.rb` (beta.50): thứ tự dòng kéo tay. Dữ liệu sai (không phải mảng, mã không phải số nguyên dương, quá 20.000 món) bị từ chối, gộp theo chỗ (món của bảng khác giữ chỗ, món mới thêm cuối), ghi / đọc / bỏ trong dictionary của model giả lập (một thao tác trong suốt, không ghi lại khi không đổi, dữ liệu hỏng coi như chưa sắp, ghi lỗi thì hủy thao tác); `test_dialog_logic.rb` (`table_order`: ghi, bỏ, từ chối mã sai, từ chối khi model đã đổi); `test_ui.cjs` kéo thả bằng chuột thật trong trình duyệt (đổi chỗ trước / sau dòng, thứ tự từ model, món mới xuống cuối, kéo cả cụm đang chọn, không thả sang nhóm khác, kéo khi đang sắp theo cột, Bỏ xếp tay, dòng không có mã thì không có tay nắm), `test_ui_en.cjs` (bản dịch); beta.51: `test_ui.cjs` kéo tiêu đề cột bằng chuột thật (dời trước / sau cột khác, thả lên chính nó không đổi, thứ tự được lưu vào trạng thái bảng, không để lại vạch chỉ chỗ thả).
- Cú pháp Ruby của mọi file runtime. Runtime viết theo cú pháp Ruby 2.7 để target SketchUp 2022; phần kiểm tra cú pháp chạy bằng Ruby của máy thử, không phải Ruby 2.7.
- `test_bim.rb`: schema/enum/boolean, trường `status`, cập nhật từng phần, xóa, trường bắt buộc, UNCLASSIFIED, ưu tiên nguồn, quy tắc JSON, đóng gói một operation và abort khi lỗi; hình học nested (mirror, xoay, scale không đều), quét bỏ qua cạnh, báo cáo không có dữ liệu cạnh, 2.000 cấp lồng nhau, chống đệ quy; xuất CSV (tiêu đề tiếng Việt, UTF-8 BOM, dấu chấm phẩy, an toàn công thức Excel); cửa sổ (một cửa sổ cho mọi menu, điều hướng trước khi HTML sẵn sàng, hủy thế hệ quét cũ, tháo observer, đóng/mở lại).
- Số đo theo phóng to (beta.24): bản giả lập `dev/geometry_fixture.rb` nay trả trục **đơn vị** như SketchUp thật (trước đây trả trục mang theo độ phóng to nên che mất lỗi), và `Geometry.scales` đọc phóng to từ ma trận; `test_core` (đối tượng lồng, xoay, lật gương, scale không đều: 480 x 90 x 320 mm) và `test_table.rb` (thể tích khối phóng to 2 lần ra 8 lần) bắt được lỗi cũ. Chưa kiểm trên model thật: hành vi `Transformation#xaxis` (đã giả định trả vector đơn vị theo lỗi người dùng báo), và phóng to của đối tượng lồng nhiều tầng có scale ở nhiều cấp.
- `test_measure.rb`: số đo thân theo từ khóa. Logic thuần: từ khóa (bỏ dấu, hoa thường, đ -> d, giới hạn 12 từ / 40 ký tự / 200 ký tự), ghi chú. Duyệt hình trên model giả lập: loại theo tên bản sao / tên định nghĩa / tag / tag của mặt, tay nắm nằm sâu trong component cánh (cộng dồn dịch chuyển), component con xoay 90°, không khớp thì nil (số đo y như cũ), tất cả bị loại thì giữ khung bao gốc, quá 20.000 mặt thì không đo, cạnh rời vẫn tính, cache theo định nghĩa. `Geometry.dimensions` có đo thân nhân đúng phóng to và đổi chỗ theo mặt trước. Cài đặt (từ khóa hợp lệ, danh sách trống được giữ, trường cũ `trim_protrusions` bị bỏ qua). `test_columns.rb` kiểm tra cột Ghi chú số đo; `dev/test_ui_images.cjs` kiểm tra ô từ khóa trong bảng Preset. Loại trừ theo tag (beta.27): `parse_tags`, so đúng toàn bộ tên (không khớp một phần), tag của nhóm / mặt / cạnh, dùng cùng từ khóa, `Context` chỉ có tag, cài đặt `exclude_tags` (sai kiểu bị từ chối, file hỏng thì bỏ qua); giao diện: ngăn tick (tag của model theo thứ tự, tick sẵn, đếm, tìm, Chọn tất cả chỉ tác động tag đang lọc, tick nhiều lần chỉ gửi lưu một lần, tag đã lưu không có trong model, chuyển qua lại với ngăn Chọn cột).
- Beta.29: `test_measure.rb` có hệ 3 cấp gộp thành một món (tay nắm trong cánh trong thùng, LED, thiết bị trong chậu 25.000 mặt) và 200 bản sao dùng chung một định nghĩa (chỉ duyệt một lần); trước khi sửa, món trên 20.000 mặt trả về không loại trừ (tái hiện lỗi). `test_build.rb`: dòng gắn tag loại trừ bị ẩn, món con trong nhóm bị ẩn cũng ẩn, chỉ số dòng khớp sau khi lọc, không xét group đang mở sửa.
- Beta.34: `test_tag_rules.rb` (kiểm tra luật, từ khóa, khớp bỏ dấu / luật trên thắng, kế hoạch gắn / đúng sẵn / giữ / không khớp / khóa, lưu / đặt lại / đọc file hỏng, JSON và file luật của 5D Auto Tag) và `test_tag_auto.rb` (đang chọn / cả model, lồng bên trong và định nghĩa dùng chung chỉ duyệt một lần, cha bị khóa, quá 20.000 đối tượng, dựa theo, áp dụng một bước hoàn tác, ghi đè, tag đang ẩn, lưu / đặt lại / nhập / xuất); giao diện thẻ gắn tag trong `test_ui_images.cjs`, bản dịch trong `test_ui_en.cjs`.
- Beta.49: `test_tag_excel.rb` (bộ đọc .xlsx: chữ dùng chung / nội tuyến, chữ nhiều đoạn, ô cách cột, trang tính đầu theo quan hệ, giới hạn dung lượng / file nén bom / số dòng / số cột, file hỏng / mã hóa; ánh xạ cột: dòng tiêu đề, thư mục kiểu Auto Tag, các dạng màu, kiểu nét, cảnh báo, kiểm tra lại dữ liệu giao diện; đọc lại file do plugin tự xuất), `test_tag_tree.rb` (áp dụng nhập: tạo tag, màu, kiểu nét, thư mục, ghi đè, SketchUp cũ), giao diện thẻ xem trước trong `test_ui_images.cjs` / `test_ui_en.cjs`. File thử do bộ ghi zip của plugin dựng, **chưa thử với file do Excel / LibreOffice / Google Sheets tạo**.
- Beta.48: `test_tag_tree.rb` (công cụ lấy mẫu: cấp đang mở, Untagged, chỗ trống, Esc; xóa tag: đếm kể cả trong định nghĩa, gán lại sang tag khác, về Untagged, tag hiện hành, từ chối dữ liệu sai, không xóa đối tượng, bỏ khỏi ghim / gần đây) và giao diện trong `test_ui_images.cjs` / `test_ui_en.cjs`.
- Beta.47: `test_settings.rb` (ghim, gần đây tối đa 8, không trùng, file sửa tay), `test_tag_tree.rb` (`tm_pin`, `tm_move`: vào thư mục, ra gốc, đã nằm sẵn, Untagged, mã sai, SketchUp cũ), giao diện chip / nút ghim / chọn tag / kéo thả (mô phỏng chuỗi sự kiện DragEvent) trong `test_ui_images.cjs`, bản dịch trong `test_ui_en.cjs`.
- Beta.46: mũi tên lên / xuống trong bảng (`test_ui.cjs`: chuyển dòng, giữ phím chỉ gửi một lệnh, dừng ở dòng đầu / cuối, Shift mở rộng và đảo chiều, chưa chọn gì, vẽ lại bảng vẫn dùng được phím, ô nhập không bị chiếm phím, Ctrl + mũi tên bỏ qua; `test_ui_images.cjs`: bảng 60 dòng tự cuộn cho dòng chọn luôn hiện trọn vẹn).
- Beta.45: ảnh vị trí: `test_images.rb` (file `_loc`, file tạm riêng, xóa riêng), `test_capture.rb` (không ẩn gì, mở món làm ngữ cảnh lúc chụp, một thao tác mở rồi hủy, trả ngữ cảnh và camera, vùng nhìn theo hệ số, trái / phải đối xứng, lỗi giữa chừng vẫn trả lại), `test_image_actions.rb`, `test_columns.rb`, `test_preset.rb` (hệ số 2..20), `test_table_report.rb` (xlsx và trang PDF có ảnh vị trí), giao diện trong `test_ui_images.cjs` / `test_ui_en.cjs`. Chưa chụp thử trong SketchUp thật.
- Beta.44: `test_dialog_logic.rb` kiểm tra `context_transform` (dùng tích biến đổi của group trong `active_path`, trùng `edit_transform` thì không báo, khác thì dùng tích và báo một lần, không mở group thì giữ `edit_transform`). **Đã xác nhận trong SketchUp 2024:** người dùng chọn tay món con trong group vừa nhấp đúp mở thì khung đúng; nhật ký ghi `Model#edit_transform` báo vị trí dịch khoảng (128, 283, 9) trong khi tích biến đổi của group đang mở là (0, 0, 0), tức `edit_transform` không đáng tin khi đọc ngay lúc quét.
- Beta.43: `test_overlay.rb` đo kiểu tọa độ của `View#screen_coords` bằng điểm trên trục nhìn camera (không dùng công thức chiếu của plugin) và vẽ khung bằng `draw2d` khi đang mở sửa group; kiểm tra cả hai cách SketchUp có thể hiểu tọa độ cho cùng một vị trí màn hình, điểm sau camera, đo lỗi quay về cách cũ. Lỗi lệch khung của món con **chưa tái hiện được ngoài SketchUp**, nên đây là sửa theo phân tích, cần bạn thử lại.
- Beta.42: `test_tag_tree.rb` thêm màu (#rrggbb hợp lệ / sai), kiểu nét (có / không có trong model, SketchUp cũ), tô màu theo tag (bật / tắt / giá trị sai), và giao diện ô màu / kiểu nét / nút Tô màu theo tag trong `test_ui_images.cjs` / `test_ui_en.cjs`.
- Beta.41: `test_tag_tree.rb` (cây thư mục / tag, thư mục lồng, kế hoạch cô lập tag và thư mục, khôi phục đúng hiển thị gốc kể cả tag đã ẩn sẵn, chuyển mục khi đang cô lập, đổi model thì bỏ trạng thái cô lập, dữ liệu sai bị từ chối, SketchUp cũ không có thư mục tag) và giao diện tab Trong model trong `test_ui_images.cjs` / `test_ui_en.cjs`.
- Beta.40: bố cục tab Soạn tag trong `test_ui_images.cjs` (thanh Gán tag thấy ở cả ba tab nhỏ, nhóm gập kèm số tag, ô tìm / lọc nhóm / Thêm tag / đổi nhóm / Xóa, Lưu giữ thứ tự gốc, giữ tab và nhóm đã mở khi vẽ lại, bảng luật gập mặc định) và `test_ui_en.cjs` (mọi tab nhỏ đã dịch); chưa xem thử trong `UI::HtmlDialog` thật.
- Beta.39: kéo rộng ngăn bên (Chọn cột / Loại trừ tag) bằng mép phải trong `test_ui_images.cjs` (mặc định 230 px, giới hạn 180 px đến chừa 300 px cho bảng, giữ khi đổi ngăn, về 230 px khi mở lại); chưa thử bằng chuột thật trong `UI::HtmlDialog` của SketchUp.
- Beta.38: `test_folder_rules.rb` (kiểm tra luật thư mục và tên thư mục, 18 luật mặc định đặt đủ 201 tag của thư viện mẫu vào đúng cụm, luật trên thắng, nhập file thư mục của 5D Auto Tag, lưu / đặt lại) và `test_tag_folders.rb` (xem trước / áp dụng trên model giả lập: dùng lại thư mục đã có, tạo thư mục mới, giữ tag đã ở thư mục khác và ghi đè, bỏ Untagged, SketchUp cũ không có thư mục, một bước hoàn tác); giao diện thẻ thư mục trong `test_ui_images.cjs`, bản dịch trong `test_ui_en.cjs`. `run_tests.rb` nay chạy cả `test_tag_rules.rb`, `test_tag_auto.rb`, `test_tag_catalog.rb` (trước đó có file nhưng chưa nằm trong danh sách).
- `test_table.rb`, `test_build.rb`: dựng bảng khối lượng, preset (kể cả tên có ngoặc kép), lưu và đọc lại trạng thái bảng, chế độ chọn nông và chọn sâu.
- `test_dialog_logic.rb`: bấm vùng trống giữ nguyên bảng, chọn lại thì đọc lại.
- `test_preview.rb`: khung đánh dấu (vị trí chữ, tự tắt khi đối tượng bị xóa).
- `test_dialog_logic.rb` và `dev/test_ui.cjs` còn kiểm tra chọn nhiều dòng (Ctrl, Shift, Ctrl+Shift, Ctrl+A, Esc, bấm ô sửa, SketchUp chọn theo, dòng khác cấp lồng, phạm vi đổi tên theo dòng đã chọn).
- `test_dialog_logic.rb`, `test_tags.rb`, `test_build.rb` và `dev/test_ui.cjs` còn kiểm tra sửa bằng nhấp đúp (tên, mô tả, tình trạng, tag, vật liệu; nhiều dòng; đối tượng khóa; tag mới; dữ liệu sai), danh sách chọn, dòng cha, nhóm theo, thu gọn / chọn cả nhóm và gộp dòng giống nhau.
- `test_rename.rb`, `test_dialog_logic.rb`: tính tên mới (mẫu, số thứ tự, thứ tự đánh số, tìm và thay nguyên văn, kiểu chữ có dấu tiếng Việt, đối tượng khóa, tên trống, quá dài, trùng, kiểm tra dữ liệu sai) và áp dụng đổi tên (một bước hoàn tác, bỏ qua đối tượng khóa, từ chối khi đối tượng không còn).
- `test_table_report.rb`: xuất bảng ra Excel và PDF. Dữ liệu giao diện gửi lên bị kiểm tra (cột, kiểu, số lẻ, số ô mỗi dòng, ô số vô hạn, chữ quá dài, mã đối tượng, giới hạn 60 cột / 50.000 dòng). File .xlsx được đọc lại bằng bộ đọc zip tự viết (CRC, dung lượng) và bộ phân tích XML: đủ các phần, quan hệ trỏ đúng, ô số / chữ đúng giá trị, chữ có `<` `&` được mã hóa, ký tự điều khiển bị bỏ, chữ bắt đầu bằng `=` là văn bản không thành công thức, ảnh nhúng nguyên byte (ảnh 512 x 512 nhúng đủ độ phân giải, chỉ hiển thị thu nhỏ vừa ô), đặt đúng ô cột Ảnh, giữ tỉ lệ và nằm trong ô, link chỉ http / https, cố định hàng tiêu đề, định dạng số theo số lẻ, 60 cột (AA..BH), 5.000 dòng có ảnh. Trang HTML cho PDF: mã hóa chữ, không chèn được thẻ, số theo dấu thập phân của preset và làm tròn nửa lên như màn hình, tiêu đề lặp mỗi trang. Ngoài bộ test, file mẫu được mở bằng openpyxl và LibreOffice (chuyển sang PDF) để xem ảnh trong ô và bố cục; trang HTML được in ra PDF bằng Chromium.
- `test_image_actions.rb` còn kiểm tra xuất qua cửa sổ (`table_export`): chọn nơi lưu và thêm đuôi .xlsx, hủy hộp lưu thì không ghi, nhúng đúng số ảnh và đúng ảnh gốc theo cỡ đã chụp (không phải ảnh thu nhỏ), bỏ ảnh của mã không thuộc bảng, mở trang báo cáo bằng địa chỉ file:///.
- `test_front.rb`: logic chọn mặt trước (`core/front.rb`) với số đo dựng giả: bằng chứng tường (sát tường, khoảng cách tối thiểu, góc tường, kẹp giữa hai tường, mâu thuẫn), chi tiết hình học (ngưỡng và tỉ lệ), độ tin cậy cao / trung bình / thấp, món không đứng thẳng / lệch góc / lật gương / component động, đổi hướng cục bộ <-> thế giới (kể cả món xoay 90° và có scale), xoay 90° / đảo chiều, lưu và đọc ở định nghĩa (giá trị sai bị từ chối, file sửa tay hỏng thì coi như chưa có).
- `test_front_probe.rb`: phần đo (`core/front_probe.rb`) trên model giả lập đơn giản (Geom, Face, `raytest` trả [điểm, đường dẫn] như SketchUp): mặt trong khung cục bộ, 12 tia và khoảng thoáng, món xoay, hướng camera, mũi tên, giới hạn 4000 mặt. Đã thử phá code (đảo hướng tia, đảo dấu hướng) và test báo lỗi.
- Beta.21: `test_front.rb` còn kiểm tra hướng camera theo mặt trước (Iso ra (1, -1, 0,8) khi mặt trước -y như cũ, quay đúng cho +y, +x, -x; luôn ở phía trước và bên phải; Chính diện thẳng), hoán đổi Rộng / Sâu và `Geometry.dimensions` thật (có scale). `test_front_probe.rb` kiểm tra mũi tên trên mặt trên (9 điểm tô, 14 điểm viền, nằm trọn trong mặt trên, đúng hướng, món xoay) và `front_world`. `test_capture.rb` kiểm tra chụp theo mặt trước (Iso, Chính diện, món xoay 90°, chưa có mặt trước thì theo trục thế giới và có ghi chú, Khung nhìn hiện tại không đổi). `test_preview.rb` / `test_overlay.rb` kiểm tra vẽ mũi tên (cả khi đang mở sửa group). `test_front_actions.rb` kiểm tra mũi tên vào khung đánh dấu và công tắc `label`. `dev/test_ui_images.cjs` kiểm tra công tắc Bảng tên trên model.
- `test_front_align.rb`: sửa trục bằng ma trận biến đổi 4x4 thật (có nghịch đảo): với mỗi mặt trước +y / +x / -x, sau khi sửa mọi điểm của cả ba bản sao (kể cả xoay 37° và scale không đều) giữ nguyên chỗ trong thế giới, nội dung xoay đúng bội 90°, gốc tọa độ giữ nguyên, dữ liệu thành -y và giữ nguồn / độ tin cậy / ghi chú; group lồng bên trong cũng xoay cùng; bỏ qua và nêu lý do (chưa có mặt trước, đã -y, component động, ảnh, rỗng, bản sao bị khóa / chuỗi cha khóa / lật gương); hai bản sao cùng định nghĩa gộp một mục; bản sao ngoài danh sách chọn cũng được bù. Đã thử phá (bỏ phần bù, đảo chiều quay, không xoay nội dung) và test báo lỗi. `test_front_actions.rb` kiểm tra xem trước / áp dụng ở cấp cửa sổ (bắt buộc chọn dòng, một thao tác, hủy khi lỗi, tính lại kế hoạch khi áp dụng, giới hạn 500). `dev/test_ui_images.cjs` kiểm tra bảng sửa trục (Áp dụng bị khóa tới khi có bản xem trước đúng dòng).
- `test_front_actions.rb`: các lệnh của cửa sổ (`front_detect`, `front_set`, `front_clear`): ghi đúng nguồn / độ tin cậy, một bước hoàn tác, món đặt tay được giữ, món khóa bị bỏ qua, các bản sao dùng chung định nghĩa (trùng thì gộp, mâu thuẫn thì tin cậy thấp, camera cho hướng khác nhau thì hủy cả lệnh), xoay / đảo khi chưa có mặt trước, giới hạn 500, báo lỗi tiếng Việt. `dev/test_ui_images.cjs` kiểm tra cột, tooltip lý do, nhóm theo và bảng Mặt trước gửi đúng lệnh; `dev/test_ui_en.cjs` kiểm tra bản dịch.
- Beta.28: `test_table_report.rb` kiểm tra độ rộng cột (số 20..2000, sai bị từ chối), trang HTML không tự gọi hộp in, chia cột theo phần trăm đúng tỉ lệ, có tay kéo ở mọi cột trừ cột cuối và nút đặt lại, ẩn khi in. `dev/test_report_page.cjs` (Playwright, mở trang thật): mở trang không gọi `window.print`, bấm nút In gọi một lần, kéo mép tiêu đề đổi đúng độ rộng hai cột liền kề và giữ tổng 100%, không hẹp quá 3%, đặt lại về ban đầu, chữ dài xuống dòng không tràn, ẩn thanh nút khi in. `test_image_actions.rb`: mở thư mục ảnh trên Windows bằng `explorer.exe` với đường dẫn gạch ngược (không qua `UI.openURL`).
- `test_tags.rb`, `test_tags_io.rb`: bộ tag, xuất / nhập CSV và JSON, gộp tag trùng tên.
- `test_loader_menu.rb`, `test_load.rb`: menu VGD_BIM và Tải lại code, phiên bản đúng chuẩn, nạp được mọi file.
- `dev/test_ui_images.cjs` còn kiểm tra kích thước nút thanh đầu theo CSS Modus của Auto Info: nút Sáng/Tối và bánh răng 32x32 (padding 7px 5px, bo 4px, nền trong suốt), biểu tượng 18px / 20px không méo, nút Preset chữ 14px đậm, khoảng cách 4px. Chỉ kiểm bằng trình duyệt headless, chưa xem trong hộp thoại SketchUp thật.
- `dev/test_ui.cjs`: nhãn tiếng Việt, sửa nhiều đối tượng chỉ ghi trường được bật, tên đối tượng không chèn HTML, xem trước và xác nhận chuyển đổi, chọn dòng kiểm tra, quy tắc, tùy chọn quét và xuất, bấm ô bảng gửi đúng dòng và cột, sáng/tối, cửa sổ nhỏ không tràn.
- `test_settings.rb`: cài đặt chung (ngôn ngữ, thư mục ảnh): mặc định, từ chối giá trị sai và không ghi nửa chừng, file sửa tay hỏng thì về mặc định, bỏ mục cũ đã chuyển sang preset.
- `test_preset.rb`: thiết lập theo preset (đơn vị, số lẻ, dấu thập phân, tiền tệ, cỡ / góc nhìn / kiểu / nền ảnh; bản chặt từ chối giá trị sai, bản dễ tính về mặc định), tiêu đề cột tự đặt, 11 preset có sẵn hợp lệ, lưu và đọc preset tự tạo, chuyển preset cũ (chỉ có cột), nhập preset định dạng của plugin tham khảo (hệ số đơn vị, thứ tự cột, giá trị không hiểu được về mặc định, bỏ cột lạ, đổi tên trùng preset có sẵn, giới hạn số lượng) và định dạng riêng, xuất rồi nhập lại giống hệt.
- `test_columns.rb`: Hãng, Link, Cỡ, Đơn giá, Thành tiền (đọc, kiểm tra khi ghi, link chỉ http / https, giá không dùng dấu nghìn, đối tượng khóa), Lớp IFC, Diện tích chiếu (khối kín chia đôi, mặt phẳng hở, mặt nghiêng, không tính khi chưa bật).
- `test_images.rb`: đường dẫn ảnh theo model và mã đối tượng (không thoát khỏi thư mục ảnh), chỉ nhận PNG, giới hạn dung lượng, ghi qua file tạm, xóa.
- `test_images.rb` còn kiểm tra mã model cố định: thư mục theo mã lưu trong model (mở lại với guid khác vẫn đúng thư mục), `ensure_model_id` tạo mã đúng dạng một lần bằng thao tác trong suốt, chuyển thư mục ảnh của phiên hiện tại sang mã mới, không đè thư mục đã có, bỏ qua mã sai dạng, không ghi được thì hủy thao tác và dùng guid như cũ. `test_image_actions.rb` kiểm tra bảng gọi `ensure_model_id` trước khi đọc ảnh.
- `test_capture.rb` (SketchUp giả lập; `RenderingOptions#each_key` giả lập chỉ chạy khi có khối như SketchUp thật, vì bản beta.15 gọi không khối và lỗi `LocalJumpError` trong SketchUp 2024; `Selection#add` giả lập báo lỗi khi gọi rỗng như SketchUp thật): chọn rỗng, các bước khôi phục chạy độc lập (một bước lỗi không làm hỏng lần chụp đã thành công), `write_image` bị từ chối hoặc báo lỗi thì tự thử lại không nền trong suốt rồi không khử răng cưa và trả ghi chú, mọi cách đều thất bại thì báo kèm đường dẫn / cỡ ảnh và ghi `capture.log`, thư mục ảnh không ghi được; chụp Iso và Chính diện (cô lập, đặt camera đúng hướng và đủ xa, zoom, cỡ ảnh rộng x cao theo preset, chỉ một ảnh gốc mỗi lần chụp), Khung nhìn hiện tại (không đổi gì), kiểu Màu và nền trắng (tạm đổi tuỳ chọn hiển thị rồi trả lại); camera, lựa chọn, tuỳ chọn hiển thị và trạng thái ẩn luôn được trả lại kể cả khi chụp lỗi giữa chừng; ảnh cũ còn nguyên khi chụp lỗi; dọn file tạm; từ chối thiết lập sai.
- `test_image_actions.rb`: chụp theo lô bằng bộ hẹn giờ với thiết lập ảnh của preset gửi kèm (kiểm tra lại, sai thì từ chối trước khi chụp), nút Dừng, đóng cửa sổ hoặc đổi model giữa chừng, một đối tượng lỗi không dừng cả lô, giới hạn 200 đối tượng, bỏ qua sự kiện chọn khi đang chụp, ảnh dán / kéo thả (từ chối mã lạ và dữ liệu không phải PNG), ảnh gốc dự phòng gửi về giao diện (tối đa 6 ảnh mỗi lần), đường dẫn file ảnh trong dòng bảng và sự kiện ảnh đổi, lưu cài đặt chung (đổi ngôn ngữ vẽ lại cửa sổ).
- `test_dialog_logic.rb` còn kiểm tra sửa Hãng / Link / Cỡ / Đơn giá, Thay thế hàng loạt (không phân biệt hoa thường, chuỗi thay nguyên văn, bỏ đối tượng khóa, một bước hoàn tác), mở link (chỉ http / https), công tắc Diện tích chiếu, lưu preset kèm tiêu đề và thiết lập, nhập / xuất preset qua hộp chọn file (file quá lớn, không phải JSON), xuất bảng đang hiện ra CSV (`test_reports.rb` kiểm tra chống công thức và giới hạn kích thước).
- `dev/test_ui_images.cjs` còn kiểm tra ngăn Chọn cột (trượt ra từ từ, đẩy bảng sang phải để cột đầu không bị che, danh sách gọn, bật / tắt cột không dựng lại ngăn và giữ vị trí cuộn, kéo đổi chỗ có hiệu ứng và đổi thứ tự cột, đóng thì bảng về chỗ cũ) và nút gạt chân trang (cùng một phần tử, đầu gạt trượt từ từ). Hiệu ứng được đo giữa chừng bằng trình duyệt headless; chưa xem bằng mắt trong HtmlDialog thật (tốc độ, độ mượt, kéo thả HTML5 trong SketchUp).
- `dev/test_ui_images.cjs` còn kiểm tra không có thanh cuộn dọc ở bảng, bảng Chọn cột, bảng Preset và khung chính, vẫn cuộn được bằng con lăn, thanh cuộn ngang của bảng vẫn còn (chạy với `--hide-scrollbars` tắt, vì Playwright mặc định ẩn mọi thanh cuộn nên nếu không tắt thì phép đo vô nghĩa).
- `dev/test_ui_images.cjs`: bố cục (bảng chiếm hết chiều cao, chỉ khung bảng cuộn, tiêu đề cột / hàng đơn vị / dòng tổng cộng dính, chân trang cố định, nút gạt 40 x 22, không còn Cách dùng nhanh và nút Bỏ chọn), nút Preset cạnh Sáng/Tối và bảng preset (thiết lập hiện đúng, đổi đơn vị / số lẻ / dấu thập phân cập nhật bảng ngay, tạo / cập nhật / xóa / khôi phục preset, thư mục ảnh), bánh răng ngôn ngữ, đổi tên tiêu đề cột (Enter, Esc, để trống), Thay thế, chân trang (công tắc, Nhập / Xuất, xuất bảng), 7 cột mới (hiển thị, sửa bằng nhấp đúp, mở link), cột Ảnh (ảnh gốc nạp bằng đường dẫn file, dự phòng xin theo lô và dùng bộ nhớ đệm, Ctrl + lăn chuột đổi độ cao hàng đều nhau và giới hạn 28 đến 640 px, nút khi rê chuột, ảnh không tự chụp, hộp xác nhận Cập nhật ảnh, Dừng, kéo thả, dán), tab Thông tin theo đơn vị của preset, đổi ngôn ngữ thì tải lại.
- `dev/test_ui_en.cjs`: chế độ English không còn chữ tiếng Việt chưa dịch ở mọi tab, bảng chọn, thông báo (dùng dữ liệu thật do `dev/ui_fixture.rb` lấy từ Ruby); chế độ Tiếng Việt không bị dịch nhầm. Thông báo lỗi phát sinh từ Ruby ngoài danh sách đã liệt kê, và hộp thoại gốc của SketchUp (hộp chọn file, hỏi xác nhận) vẫn bằng tiếng Việt.
- Kiểm tra đột biến: đổi thử một nhánh của khung đánh dấu thì `run_tests.rb` báo lỗi đúng chỗ; bỏ khôi phục camera / lựa chọn / tuỳ chọn hiển thị / hủy thao tác / dọn file tạm trong `capture.rb`, bỏ kiểm tra mã đối tượng, nút Dừng, giới hạn lô, kiểm tra PNG trong phần ảnh thì test tương ứng báo lỗi.
- Rà soát mã (bug và tuân thủ CLAUDE.md) trên phần thay đổi: đã sửa lỗi khung đánh dấu pop nhầm công cụ của người dùng khi đổi công cụ (có test `đổi sang công cụ khác`). Các điểm còn lại ở mục dưới.

## Chưa được xác nhận trong SketchUp thật

Các điểm sau chỉ kiểm được trong SketchUp thật:

1. Nạp extension, menu, toolbar, context menu, HtmlDialog và Tải lại code.
2. Khung đánh dấu trong viewport: chữ trong khung tên có rõ, nằm đúng giữa và nằm trọn trong hộp không (hộp đo bằng `View#text_bounds`, có từ SketchUp 2020; nếu không đo được thì ước lượng theo số ký tự); tọa độ 2D trên màn hình độ phân giải cao có lệch không; chọn nhiều đối tượng của model lớn có còn lag không (từ beta.10 khung chỉ là hộp bao, đã bỏ tô từng mặt của đối tượng); khung có tắt khi xóa đối tượng không; chọn trong SketchUp có hiện khung ngay không; kéo chọn nhiều và nhấp đúp vào group khi khung đang bật.
3. Lưu cài đặt: preset và cột còn sau khi tắt mở SketchUp (`%APPDATA%\VGD\VGD_BIM\`).
4. Thể tích chỉ tính cho group kín; khung bao theo bounding box chứ không theo cạnh thật.
5. Chế độ **Cô lập**: ẩn / hiện đối tượng ngoài một bước hoàn tác riêng (`Table.isolate` / `Table.restore` không bọc `start_operation`); chưa biết Ctrl+Z xử lý thế nào, và file lưu khi đang cô lập mang các đối tượng ở trạng thái ẩn.
6. Khung đánh dấu khi đang mở sửa group / component: ảnh chụp từ SketchUp thật (bản beta.5) cho thấy khung và khung tên lệch khỏi đối tượng đúng bằng vị trí của ngữ cảnh đang mở. Từ beta.6 điểm vẽ được đổi sang tọa độ cục bộ của ngữ cảnh (`edit_transform.inverse`) theo suy luận từ ảnh đó; test chỉ dùng mô phỏng nên cần xem lại trong SketchUp thật (mở sửa component, chọn đối tượng con, ở nhiều cấp lồng).
7. Khung đánh dấu bằng lớp phủ (`Sketchup::Overlay`, SketchUp 2023+): chưa kiểm tra trong SketchUp thật việc đăng ký lớp phủ (`model.overlays.add`, `enabled=`), việc vẽ khung, và việc Shift/Ctrl, kéo chọn, nhấp đúp vào group hoạt động như mặc định; test dùng lớp `Sketchup::Overlay` mô phỏng đúng phần API được dùng (`new(id, name)`). Nếu lớp phủ báo lỗi, plugin quay về công cụ (cách của SketchUp 2022): với cách này chọn công cụ khác (Move, Tape) giữa chừng cần kiểm tra không làm hỏng thao tác của người dùng.
8. `VGD::BIM.reload` nạp lại `vgd_bim.rb` và `loader.rb` có `file_loaded?`: nếu đường dẫn nạp lại khác lần đầu thì menu và toolbar có thể bị đăng ký hai lần.
9. Sửa tag và vật liệu từ bảng: `entity.layer=` và `entity.material=` trên Group / ComponentInstance trong một operation (Ctrl+Z hoàn tác cả đợt); tag mới tạo bằng `model.layers.add`; danh sách vật liệu theo `display_name`; nhấp đúp trong HtmlDialog của SketchUp (hai lần bấm có bị SketchUp nuốt không).
10. Chọn nhiều dòng trong bảng: SketchUp chọn theo (`selection.add` nhiều đối tượng, đổi `active_path` về cấp chung), thu phóng tới nhiều đối tượng, khung đánh dấu nhiều đối tượng, và bảng không bị quét lại khi SketchUp báo đúng vùng chọn vừa đặt; phím Ctrl / Shift / Ctrl+A / Esc trong HtmlDialog của SketchUp.
11. Đổi tên hàng loạt trong SketchUp thật: gán `name` cho Group / ComponentInstance trong một operation (Ctrl+Z hoàn tác cả đợt), vị trí khi đánh số theo vị trí (góc nhỏ nhất của khung bao, tọa độ thế giới), giao diện panel trong cửa sổ thật.
12. Undo thật của sửa bảng và chuyển đổi; chọn dòng kiểm tra tới đúng đối tượng lồng nhau; lưu và mở lại metadata; model thật đang dùng.
13. **Chụp ảnh** (`View#write_image`; bản beta.13 báo "không chụp được ảnh", nghi do gọi `Selection#add` rỗng khi trả lại vùng chọn, đã sửa và thêm tự thử lại + `capture.log`; chưa xác nhận trong SketchUp thật, nếu còn lỗi hãy gửi nội dung thông báo và file `capture.log`): ảnh có thật sự đúng (Iso `(1, -1, 0.8)` và Chính diện nhìn từ phía -Y, zoom vừa món đồ, nền trong suốt `transparent: true`, nền trắng bằng `BackgroundColor` / `DrawGround` / `DrawHorizon`); kiểu Màu bằng `RenderMode = 3` (shaded có texture, chưa chắc đúng số này) và `DisplayColorByLayer = false`; khung đánh dấu và đường viền chọn không lọt vào ảnh; `start_operation(..., true)` rồi `abort_operation` trả đúng trạng thái ẩn / hiện mà không để lại bước hoàn tác; camera, lựa chọn, tuỳ chọn hiển thị được trả lại; thời gian chụp nhiều đối tượng; thư mục lưu ảnh (tạo thư mục, ký tự có dấu trong đường dẫn).
14. **Giao diện trong HtmlDialog thật**: bảng Preset hiện đủ trong cửa sổ (kéo thả, dán Ctrl+V, `createImageBitmap` / canvas, ảnh bằng data URL, nhấp đúp tiêu đề cột, nút hiện khi rê chuột); hộp chọn thư mục `UI.select_directory`, mở thư mục bằng `UI.openURL("file:///…")`, mở link bằng `UI.openURL`, hộp chọn file nhập / xuất preset và xuất CSV (`UI.openpanel` / `UI.savepanel`). Nếu kéo thả hoặc dán không hoạt động trong SketchUp, vẫn dùng được nút ⋯.
15. **Cột mới**: Lớp IFC lấy từ dictionary `AppliedSchemaTypes` của định nghĩa (chưa xác minh tên dictionary trên model thật); Diện tích chiếu dùng `Group#manifold?` để chia đôi khối kín và pháp tuyến mặt (không chính xác khi phóng to không đều); Link / Cỡ / Đơn giá ghi vào dictionary `VGD_BIM_TABLE`.
16. **Ngôn ngữ English**: đổi ngôn ngữ làm cửa sổ tự tải lại (`location.reload`) rồi nhận cấu hình mới; cần kiểm tra trong HtmlDialog thật không bị treo hay mất trạng thái. Đơn vị cm / m / in / ft trên nhãn khung đánh dấu trong viewport.
20. **Mã model cố định** (beta.22): `Model#set_attribute` / `start_operation` với `transparent = true` trên model SketchUp thật (có thêm bước Ctrl+Z hay không, có đánh dấu file đã sửa), mã còn sau khi lưu và mở lại file, Save As dùng chung mã (thư mục ảnh dùng chung giữa các bản sao), model chưa lưu. Đã xác nhận trên SketchUp 2024 chưa; lỗi ban đầu do người dùng báo (ảnh mất mỗi lần mở lại) chỉ suy ra từ việc `model.guid` đổi theo phiên.
21. **Sửa trục theo mặt trước** (beta.23): `Entities#transform_entities` trên định nghĩa (cả group và component, có nội dung lồng), `Instance#transformation=` cho mọi bản sao kể cả bản sao lồng trong định nghĩa khác, `ComponentDefinition#instances` của group, hành vi với component có glue / cut-opening / mặt luôn quay về camera, Dynamic Component, thời gian với định nghĩa rất lớn hoặc rất nhiều bản sao, Ctrl+Z một lần hoàn tác đủ, plugin khác của VGD (Cabinet Draw, Library, Scenes) có giả định trục cũ không. Mọi phép kiểm tra hiện chỉ là mô phỏng toán học; chưa thử trên model thật. Hãy sao lưu file trước khi dùng lần đầu.
22. **Số đo thân** (beta.25; beta.26 bỏ tự cắt; beta.27 thêm loại trừ theo tag): `Layer#name` của group / component / mặt / cạnh với tag lồng nhau (tag của nhóm cha có kế thừa sang con không, SketchUp coi tag từng phần tử riêng), danh sách tag của model (`model.layers`) đúng,  chưa kiểm trên model thật: `Face#bounds` / `Face#area(transform)` / `Edge#start.position` qua nhiều tầng biến đổi, tốc độ khi bảng có nhiều đối tượng (mỗi định nghĩa duyệt toàn bộ mặt một lần, cache theo định nghĩa), tay nắm thật của model (tên, tag, hay dính liền) có bị nhận / cắt đúng không. Tốc độ: mỗi loại component chỉ duyệt một lần trong một lần dựng bảng (beta.29, không còn giới hạn 20.000 mặt); chưa đo trên model thật, và kết quả chưa được nhớ giữa các lần dựng bảng. Hộp bao của component con xoay không phải bội 90° được tính bằng hộp bao của nó (như SketchUp tính), nên có thể lớn hơn đo từng mặt. Lỗi "tag nằm sâu vẫn bị tính" do người dùng báo; nguyên nhân giả định là giới hạn 20.000 mặt, chưa xác nhận trên model của người dùng.
23. **Mở thư mục ảnh** (beta.28): lỗi cửa sổ Explorer bị dẹp lép khi mở bằng `UI.openURL("file:///...")` là do người dùng báo, chưa tái hiện được ngoài Windows; bản sửa mở bằng `explorer.exe` (`Process.spawn`) chưa thử trên Windows thật (cửa sổ có hiện đủ cỡ không, đường dẫn có dấu tiếng Việt hoặc khoảng trắng).
24. **Ẩn dòng theo tag loại trừ** (beta.29): `Layer#name` của group / component ở các cấp khi chọn sâu, tag của nhóm cha có ảnh hưởng đến con trong SketchUp thật (tính theo từng phần tử, không kế thừa), dòng hiện "Đã ẩn N đối tượng" đúng, chọn toàn bộ model không chậm.
25. **Thu phóng và khung đánh dấu món con** (beta.30, beta.31): beta.30 dùng `View#zoom(Geom::BoundingBox)` và người dùng báo không hoạt động; beta.31 đặt camera bằng `core/view_fit.rb` (`Camera#set`, `Camera#height=`, `View#camera=`, `fov_is_height?`, `vpwidth` / `vpheight`; chưa thử trong SketchUp thật: khoảng cách và lề có vừa mắt không, camera song song). Khung đánh dấu bị lệch ở món lồng sâu: nguyên nhân giả định là `Table.build` dựng lại bảng bằng ngữ cảnh đang mở (đã bị đổi bởi `table_select`) thay vì ngữ cảnh lúc quét; beta.31 nhớ ngữ cảnh lúc quét (`scan_context`). Beta.32: người dùng báo khung vẫn lệch và cho rằng lớp phủ vẽ theo tọa độ thế giới (khớp với ảnh lỗi: khung lệch đúng bằng vị trí group đang mở); plugin nay tự đo kiểu tọa độ (`local_drawing?` trong `ui/bounds_preview.rb`, chiếu thử bằng `ViewFit.project` rồi so `View#screen_coords`) thay vì giả định. Chưa thử trong SketchUp thật: độ chính xác của phép chiếu thử (fov ngang hay dọc, camera song song) so với SketchUp; kết quả đo nằm trong log SketchUp (dòng "Khung đánh dấu khi mở sửa group"), cần xem log nếu khung vẫn lệch. Ảnh chụp cô lập (`ui/capture.rb`) vẫn dùng `view.zoom(entity)`, chưa đổi.
65. **Gọn thanh công cụ và chân trang bảng** (beta.77): đã kiểm bằng Playwright (nút Tùy chọn gom bảy công tắc, menu Công cụ chia nhóm, công tắc vẫn trượt mượt khi đổi trạng thái, tiếng Anh) và ảnh chụp trình duyệt headless ở rộng 1000 px. Chưa xác minh trong hộp thoại thật của SketchUp: thanh công cụ một hàng ở các độ rộng cửa sổ khác nhau, bảng Tùy chọn / Công cụ mở lên không bị cắt ở cửa sổ thấp.
64. **Rà soát chữ bị cắt** (beta.76): đã rà bằng ảnh chụp trình duyệt headless trên 106 màn hình của bộ test (tiếng Việt, rộng 1000 px) và bộ dò chữ tràn trong tiếng Việt / Anh. Chưa xác minh trong hộp thoại thật của SketchUp: cỡ chữ và chiều cao ô chọn trong các hộp Phòng, Thư viện vật liệu, Luật kiểm tra, So sánh phiên bản; cửa sổ hẹp hơn 1000 px.
63. **Tab quét không tự quét** (beta.75): đã kiểm bằng mô phỏng (`test_dialog_logic.rb`: đổi tab thì tắt quét, Quét ngay thì bật) và Playwright (trang chờ quét ở Quét & xuất, Phân loại, Kiểm tra; tiếng Anh). Chưa xác minh trong SketchUp thật: mở ba tab này trên model lớn không còn đứng hình, bấm Quét ngay quét đúng như trước, chọn phạm vi quét trước khi bấm.
62. **Bảng Preset gọn hơn** (beta.74): đã kiểm bằng Playwright (bốn nhóm ảnh gập được, mọi ô vẫn có nhãn đọc màn hình, tiếng Anh) và chụp ảnh màn hình trình duyệt headless. Chưa xác minh trong hộp thoại thật của SketchUp: bố cục các ô số nhỏ (Lề, Lệch, Cao), nhóm gập / mở và cỡ chữ trên màn hình thật.
61. **Cột Ảnh 3 / Ảnh 4** (beta.73): đã kiểm bằng mô phỏng (`test_images.rb`, `test_photo_settings.rb`, `test_preset.rb`, `test_capture.rb`, `test_image_actions.rb`, `test_table_report.rb`) và Playwright (cột, nút chụp / xóa / dán, thông số riêng, bảng preset, tiếng Anh). Chưa xác minh trong SketchUp thật: chụp ảnh 3 / ảnh 4 (cô lập món, góc Chính diện / Iso theo thiết lập x1_* / x2_*), file _x1.png / _x2.png cạnh ảnh món, xuất Excel / PDF có hai cột ảnh phụ, xem trước góc chụp cho ảnh phụ.
60. **Cài đặt riêng theo từng file SketchUp** (beta.72): đã kiểm bằng mô phỏng (`test_model_settings.rb`, `test_image_actions.rb`, `test_table.rb`) và Playwright. Chưa xác minh trong SketchUp thật: mở file A, đổi thư mục ảnh / tag loại trừ / cột bảng, mở file B rồi mở lại A thì A giữ nguyên và ảnh không mất; file cũ lần đầu mở bản này được ghi lại cài đặt đang dùng; chuyển file sang máy khác mà thư mục ảnh không còn thì báo thư mục không tồn tại và chọn lại một lần.
59. **So sánh phiên bản và preset Tủ** (beta.71): đã kiểm bằng mô phỏng (`test_snapshots.rb`: chụp, lưu / đọc trong model, so sánh thêm / xóa / đổi, làm tròn; `test_dialog_logic.rb`; `test_preset.rb`) và Playwright (hộp So sánh phiên bản, tiếng Anh, bảng preset). Chưa xác minh trong SketchUp thật: mốc lưu trong file .skp và còn khi mở lại, kích thước file khi chụp nhiều món (mốc tối đa 5000 món, 5 mốc), so sánh trên bảng thật (món copy / xóa / sửa), bấm kết quả chọn đúng món, preset Tủ hiển thị đúng.
58. **Luật kiểm tra tự đặt** (beta.70): đã kiểm bằng mô phỏng (`test_check_rules.rb`: kiểm tra dữ liệu, so sánh, lưu / đọc trong model, giới hạn; `test_dialog_logic.rb`) và Playwright (hộp Luật kiểm tra, tiếng Anh). Chưa xác minh trong SketchUp thật: luật lưu trong file .skp và còn khi mở lại / gửi cho người khác, chạy luật trên bảng thật (số mm, cột Tầng / Phòng / VGD ID), bấm kết quả chọn đúng món trong SketchUp.
57. **Gán VGD ID hàng loạt ở tab Kiểm tra** (beta.69): đã kiểm bằng mô phỏng (`test_core.rb`, `test_dialog_logic.rb`) và Playwright. Chưa xác minh trong SketchUp thật: nút gán ID cho mọi món liệt kê (trừ món khóa), một bước hoàn tác, danh sách tự cập nhật sau khi gán.
56. **Thư viện vật liệu** (beta.67): đã kiểm bằng mô phỏng (`test_material_library.rb`, `test_table.rb`, `test_dialog_logic.rb`) và Playwright (hộp Thư viện vật liệu, 5 cột vật liệu, tiếng Anh). Chưa xác minh trong SketchUp thật: danh sách vật liệu SketchUp trong ô chọn, nối vật liệu theo tên với món thật, số lượng có hao hụt và thành tiền khớp tay, xuất Excel / PDF có các cột vật liệu.
55. **Cầu nối và dựng khối phòng bằng VGD Room** (beta.66; plugin `VGD_Room` 0.1.0-beta.1): đã kiểm bằng mô phỏng (`test_dialog_logic.rb`, `test_rooms.rb`, và `plugins/VGD_Room/dev/test_builder.rb` với SketchUp giả lập) và Playwright. Chưa xác minh trong SketchUp thật: hai plugin cùng nạp thì BIM thấy VGD Room qua `VGD::Bridge` (không phụ thuộc thứ tự nạp), `add_face` + `pushpull` dựng đúng khối từ viền thẳng và lõm, mặt hướng lên, tag `VGD_ROOMS` và vật liệu trong suốt, dựng lại thay khối cũ và giữ VGD ID, một bước hoàn tác, khối phòng không xuất hiện trong Bảng khối lượng khi chọn / quét sâu.
54. **Phòng, phần dữ liệu** (beta.65, cột mốc 2b): đã kiểm bằng mô phỏng (`test_rooms.rb`, `test_dialog_logic.rb`) và Playwright. Chưa xác minh trong SketchUp thật: Tạo phòng từ mặt đang chọn (đọc `Face#outer_loop`, tọa độ thế giới khi mặt nằm trong group đang mở, đổi inch sang mm, mặt có lỗ chỉ lấy vòng ngoài), danh sách phòng còn nguyên sau khi lưu / mở lại file, diện tích / thể tích đúng với phòng thật, gán món theo tâm đáy món. Khối 3D của phòng CHƯA có (plugin `VGD_Room` làm ở bước sau).
53. **Tầng (Level)** (beta.64, cột mốc 2a): đã kiểm bằng mô phỏng (`test_levels.rb`, `test_dialog_logic.rb`) và Playwright. Chưa xác minh trong SketchUp thật: danh sách tầng còn nguyên sau khi lưu / mở lại file (dictionary `VGD_BIM_MODEL` khóa `levels`), cao độ đáy món (`Table.base_point` từ hộp bao thế giới, đơn vị inch sang mm) cho món nằm trong group đang mở hoặc lồng sâu, gán tầng theo cao độ đúng với model có gốc tọa độ không ở sàn tầng 1, ghi nhãn tầng ở dictionary `VGD_BIM_LOC` của món.
52. **Mã đối tượng hàng loạt, ID trùng ở tab Kiểm tra, danh mục mở rộng** (beta.63, cột mốc 1b / 1c): đã kiểm bằng mô phỏng (`test_object_code.rb`, `test_dialog_logic.rb`, `test_core.rb`) và Playwright. Chưa xác minh trong SketchUp thật: ghi trường `code` vào món (dữ liệu VGD) qua hộp Đặt mã đối tượng, cột Mã sửa được bằng nhấp đúp, cảnh báo ID trùng hiện đúng ở tab Kiểm tra khi quét cả model, chọn danh mục mới (Tường, Cửa, ...) ở tab Thông tin. Danh mục mới chưa có luật khối lượng riêng (cột Hạng mục suy ra từ tag vẫn theo nhóm tag).
51. **VGD ID** (beta.62, cột mốc 1a của `docs/vgd_bim/ROADMAP.md`): đã kiểm bằng mô phỏng (`test_vgd_id.rb`, `test_dialog_logic.rb`) và Playwright (cột, nút Gán, nút Sửa trùng). Chưa xác minh trong SketchUp thật: ghi dictionary `VGD_BIM_ID` vào Group / ComponentInstance và còn sau khi lưu / mở lại file, ID có bị nhân đôi khi copy món (như dự đoán) và nút Sửa trùng xử lý đúng, hoàn tác một bước, món lồng sâu trong group.
50. **Cột thêm tay** (beta.61): đã kiểm bằng mô phỏng (`test_custom_columns.rb`, `test_dialog_logic.rb`, `test_table.rb`) và Playwright (form, thêm / xóa cột, sửa cột tự nhập). Chưa xác minh trong SketchUp thật: đọc thuộc tính tùy chọn và thuộc tính Dynamic Components của model thật (tên dictionary `dynamic_attributes`, khóa viết thường, giá trị công thức hay đơn vị inch), giá trị lưu ở định nghĩa của component, ghi cột tự nhập vào món (một bước hoàn tác), cột mới tự hiện sau khi thêm.
49. **Xuất Excel / PDF theo độ cao hàng** (beta.61): đã kiểm bằng đọc lại file .xlsx (chiều cao hàng, độ rộng cột, kích thước và vị trí ảnh) và chuỗi HTML của trang PDF. Chưa xác minh: file mở trong Excel thật có ảnh nằm đúng ô và đúng cỡ với hàng rất cao (tới 409 point), trang PDF in ra từ trình duyệt thật có hàng cao đúng tỉ lệ.
48. **Bảng nổi tự đóng khi bấm ra ngoài** (beta.60): đã kiểm bằng Playwright trong trình duyệt (`dev/test_ui.cjs`: bấm ô tìm, bấm Preset, bấm nút bảng khác, bấm bảng dữ liệu; chọn dòng không đóng Đổi tên / Mặt trước / Cập nhật ảnh; ô tìm vẫn gõ được ngay sau khi bảng đóng). Chưa xác minh trong `UI::HtmlDialog` của SketchUp thật: bấm ra ngoài có đóng đúng bảng và không làm mất lần bấm đầu hay không.
47. **Khối lượng tính theo tag** (beta.59): đã kiểm bằng mô phỏng (`test_quantity.rb`: ưu tiên dữ liệu món > ghi đè theo tag > từ khóa > nhóm > mặc định, khối lượng theo cách tính, lưu ghi đè, giá trị ghi vào món; `test_build.rb`: dòng của bảng; `test_dialog_logic.rb`: đổi cách tính theo tag, Ghi cách tính vào món; `test_ui.cjs`: cột, tổng theo đơn vị, menu, nút). Cần xem trong SketchUp thật: (1) diện tích Rộng x Cao và mét dài = Rộng có đúng với món có mặt trước (Rộng theo mặt trước, bỏ tay nắm) và món nằm xoay trong group lồng; (2) thể tích khối của group (`Group#volume`) và khối không kín dùng khối bao; (3) từ khóa trong tên tag và bảng nhóm tag mặc định có hợp với bộ tag của bạn (đổi riêng theo tag khi sai); (4) `Data.write` vào món (hạng mục, cách tính, đơn vị) có hợp lệ với bước Kiểm tra (đơn vị cần khớp cách tính), một bước hoàn tác khi ghi nhiều món, tốc độ với vài trăm món; (5) file `tag_quantity.json` trên máy (cách tính theo tag dùng chung cho mọi model, không nằm trong file SketchUp). Chưa có plugin VGD khác đọc dữ liệu chuẩn này.
46. **Nút dán ảnh từ clipboard** (beta.58): đã kiểm bằng giả lập `navigator.clipboard.read` trong trình duyệt thử (`test_ui_images.cjs`: có ảnh, không có ảnh, từ chối quyền, không có API, Ctrl+V vào ô ảnh vị trí). Cần xem trong SketchUp thật: `navigator.clipboard.read()` có chạy trong `UI::HtmlDialog` (có thể bị chặn hoặc hỏi quyền) với ảnh chụp bằng Snipping Tool / Win+Shift+S / Ctrl+C ảnh từ trình duyệt; nếu không chạy thì cách dự phòng là Ctrl+V; chưa có đường đọc clipboard từ phía Ruby.
45. **Xem trước góc chụp** (beta.57): đã kiểm bằng mô phỏng (`Capture.shoot(preview:)` trong `test_capture.rb`: cùng camera / cô lập như chụp thật, ảnh nhỏ đúng tỉ lệ, không lưu file, dọn file tạm; `images_preview` trong `test_image_actions.rb`; bảng xem trước trong `test_ui_images.cjs`). Cần xem trong SketchUp thật: (1) `View#write_image` ra ảnh nhỏ 360 điểm ảnh có nhanh (mỗi khung bao lâu, lô vài chục món có chấp nhận được), ảnh nháp có khác ảnh thật không (khử răng cưa, nền trong suốt); (2) chụp liên tiếp nhiều khung (cô lập rồi hủy mỗi lần) có làm khung nhìn nhấp nháy hoặc để lại thay đổi nào; (3) ảnh nháp gửi qua `execute_script` dạng data URL (khoảng 50 đến 150 KB mỗi khung) cho lô lớn (hàng chục đến vài trăm món) có làm cửa sổ chậm hay đứng; (4) tên file `.preview_<mã>.png` (bắt đầu bằng dấu chấm) trong thư mục ảnh của model có ghi / xóa được trên Windows; (5) nút Dừng / Esc khi đang vẽ dở có dừng đúng và trả camera, ngữ cảnh như cũ.
44. **Nút ◉ chụp view hiện tại và thông số ảnh riêng từng món** (beta.56): đã kiểm bằng mô phỏng (`test_photo_settings.rb`, `test_image_actions.rb`: thông số riêng ghép vào thiết lập khi chụp, nút chụp một lần bỏ qua góc nhìn riêng, thông số nhập trong khung dùng thay thông số đã lưu, món bị khóa; `test_ui_images.cjs`: nút ◉, ⚙, khung thông số, hàng Gọn). Cần xem trong SketchUp thật: (1) `set_attribute` JSON nhỏ trên group / component trong `Data.transaction` có tạo một bước hoàn tác gọn và còn sau khi lưu file không; (2) ◉ chụp đúng khung nhìn đang thấy (không đổi camera, mặt cắt trần, trần đã ẩn) và đúng cỡ ảnh của preset; (3) thông số riêng của món có theo bản sao / sao chép dán (thông số lưu theo đối tượng, không theo định nghĩa); (4) khung ⚙ (`position: fixed`) hiện đúng chỗ và không bị cắt trong cửa sổ SketchUp nhỏ; (5) nút ⚙ ở hàng Gọn / độ cao thấp có bấm được dễ không.
43. **Ảnh vị trí có thiết lập riêng, góc lệch trái / phải và góc cao** (beta.55): đã kiểm bằng mô phỏng hướng camera (`Front.camera_direction` với `yaw` / `pitch`, `test_front.rb`; `Capture` đọc mục `loc_*` cho ảnh vị trí, `test_capture.rb`) và giao diện (`test_ui_images.cjs`). Cần xem trong SketchUp thật: (1) chiều lệch đúng quy ước (số dương = camera sang bên phải của người nhìn vào mặt trước, thấy thêm cạnh bên phải trong ảnh; trùng với Iso phải) cho món có mặt trước theo cả bốn hướng; (2) Chính diện lệch / nâng góc có còn ôm trọn món (khoảng cách tính theo hộp bao cầu, góc nào cũng đủ) và ảnh vị trí Chính diện với vùng nhìn lớn có bị tường che không; (3) ảnh vị trí chọn Khung nhìn hiện tại chụp đúng khung đang thấy; (4) cỡ ảnh, kiểu hiển thị, nền riêng của ảnh vị trí có áp đúng khi chụp xen kẽ với ảnh chính; (5) chưa có mặt trước thì lệch quanh hướng -Y của thế giới (có ghi chú) đã chấp nhận được chưa.
42. **FOV khi chụp ảnh** (beta.53, sửa ở beta.54): beta.53 đổi FOV sang góc ngang khi `fov_is_height?` bằng true nên 60 độ thành 82,32 độ sau mỗi lần chụp (người dùng báo từ SketchUp thật, tăng thêm mỗi lần); beta.54 gán nguyên `Camera#fov` cho camera mới và khi trả khung nhìn, không đổi chế độ ngang / dọc (SketchUp hiểu giá trị theo chế độ của khung nhìn; giả lập trong test `FakeView#camera=` mô phỏng điều này, nhưng chưa thể xác nhận bằng SketchUp thật). Cần xem trong SketchUp thật: FOV của khung nhìn có giữ nguyên (60 vẫn là 60) sau một và nhiều lần chụp không; ảnh Iso / vị trí có nhìn đúng FOV đó không (so FOV 20 với 60); camera song song không còn đọc `fov` (hết cảnh báo "fov is only valid for perspective cameras" trong Ruby Console khi chụp, riêng cảnh báo khi thu phóng ở `UI::Dialog#zoom_to_bounds` chưa sửa). Ô Vùng nhìn ảnh vị trí nhận 1 đến 20 (1 = đúng như ảnh Iso).
41. **Sắp xếp dòng thủ công** (beta.50) và **dời cột bằng kéo tiêu đề** (beta.51; kéo thả HTML5 của ô tiêu đề trong `UI::HtmlDialog` thật, kéo không làm kích hoạt sắp theo cột hay đổi tên cột): `Model#set_attribute` / `get_attribute` trên model cho danh sách mã món (tới 20.000 mã dạng JSON) trong thao tác trong suốt (có gộp vào bước hoàn tác trước không, file có bị đánh dấu đã sửa mỗi lần kéo), mã bền `persistent_id` của group / component còn giữ sau khi lưu và mở lại file, kéo thả HTML5 của tay nắm ⋮⋮ trong `UI::HtmlDialog` thật (hiện tay nắm khi rê chuột, đường chỉ chỗ thả, tự cuộn khi kéo sát mép bảng dài), hành vi với món bị sao chép / dán lại (mã mới nên xuống cuối bảng).
40. **Nhập tag từ Excel** (beta.49): bộ đọc .xlsx tự viết có đọc được file do Excel thật tạo không (ô hợp nhất, ô công thức, ngày, chữ định dạng nhiều đoạn, nhiều trang tính, tên trang tính tiếng Việt, file lưu từ LibreOffice / Google Sheets); `UI.openpanel` với bộ lọc `Excel|*.xlsx||`; `Layers#add` rồi `Layer#color=`; `Layer#line_style=` với tên kiểu nét suy ra từ Excel (khớp gần); tạo thư mục `add_folder` cho nhiều tag; tốc độ khi nhập 200 tag trong một thao tác.
39. **Lấy mẫu tag và xóa tag** (beta.48): công cụ tự viết có các hàm `activate` / `onLButtonDown` / `onCancel` được `model.select_tool` nhận không và có thoát về công cụ Select sau khi bấm (`select_tool(nil)`); `PickHelper#path_at` lấy đúng đối tượng ở cấp đang mở; `Layers#remove(layer)` mặc định đưa đối tượng về Untagged (không xóa hình học) và có từ chối gỡ tag đang hiện hành không (plugin đã đặt hiện hành về Untagged trước); `Entity#layer=` cho mặt, cạnh, group, component trong mọi định nghĩa, kể cả đối tượng bị khóa (chưa thử: đối tượng khóa có thể không đổi tag được); tốc độ đếm và gán lại trên model rất lớn (duyệt toàn bộ `model.definitions`).
38. **Kéo thả tag vào thư mục** (beta.47): `Layer#folder=` với thư mục và với `nil` (đưa ra gốc) có chạy đúng không; kéo thả HTML5 giữa các dòng trong `UI::HtmlDialog` (kéo được và thả được không, vùng thả "ra ngoài thư mục" hiện đúng lúc, hình mờ khi kéo); ghim / gần đây lưu ở `settings.json` và dùng chung mọi model.
37. **Mũi tên lên / xuống trong bảng** (beta.46): phím mũi tên có tới `UI::HtmlDialog` khi tiêu điểm đang ở bảng (sau khi bấm một dòng) không, hay SketchUp giữ phím để xoay / dời camera; bảng có giữ tiêu điểm sau khi SketchUp đổi vùng chọn; tốc độ khi mỗi dòng kéo theo thu phóng và cô lập (đang gộp lệnh cách 0,12 giây).
36. **Ảnh vị trí trong công trình** (beta.45, sửa ở beta.52): từ beta.52 không còn mở món làm ngữ cảnh sửa và không còn thao tác trong model (bỏ cách làm mờ bằng `active_path=` vì chưa kiểm chứng và dễ ảnh hưởng mặt cắt / trần đã ẩn). Cần xem trong SketchUp thật: (1) ảnh `View#write_image` có đúng như khung nhìn đang thấy (mặt cắt trần, trần đã ẩn) không; (2) camera lùi xa gấp N lần theo góc Iso có bị rơi ra sau tường hoặc vào trong tường nên tường che món không (nếu có, giảm ô Vùng nhìn hoặc cần thêm cách nâng góc nhìn); (3) hướng nhìn và tâm ảnh có đúng như ảnh Iso của món, đúng bên trái / phải (cùng quy ước với Iso) không; (4) chụp nhiều món liên tiếp có làm chậm hoặc nhấp nháy khung nhìn không. Món không được tô nổi trong ảnh (theo yêu cầu); nếu khó nhận ra món, cách bổ sung là tô màu món bằng vật liệu tạm trong thao tác mở rồi hủy.
35. **Chọn tay món con trong group vừa nhấp đúp mở** (beta.44, đã xác nhận đạt trong SketchUp 2024): `Model#edit_transform` đã thấy khác tích `transformation` của các phần tử trong `active_path` (plugin dùng tích; nếu khác, plugin báo "Lưu ý: SketchUp báo vị trí group đang mở khác..." và ghi vào Ruby Console dòng "edit_transform khác tích ..."); dòng chẩn đoán "[VGD BIM] Khung đánh dấu: N đối tượng, nằm sâu K cấp, hộp thế giới ..." ghi mỗi lần vẽ khung để đối chiếu vị trí thật.
34. **Khung đánh dấu món con khi đang mở sửa group** (beta.43): `View#screen_coords` hiểu điểm theo tọa độ thế giới hay cục bộ khi mở sửa group (phép đo ghi dòng "screen_coords lệch tâm ...px" vào log của BIM); `View#draw2d` với `GL_LINES` / `GL_TRIANGLES` có hỗ trợ nét đứt (`line_stipple`), độ dày nét và màu có độ trong suốt trong `Sketchup::Overlay#draw` (SketchUp 2023+) và `Sketchup::Tool#draw` (2022); khung vẽ 2D luôn nằm trên mặt model (không bị che bởi hình học), khác bản vẽ 3D cũ; điểm sau camera bị bỏ.
33. **Màu tag, kiểu nét, Tô màu theo tag** (beta.42): `Layer#color` / `Layer#color=` với `Sketchup::Color`; `Layer#line_style` / `line_style=`, `Model#line_styles` (tên các kiểu nét có sẵn, `Sketchup::LineStyle#name`) và việc chọn kiểu theo tên; `model.rendering_options['DisplayColorByLayer']` có bật được và có hiện ngay trên model không; ô chọn màu `<input type="color">` trong `UI::HtmlDialog` (cửa sổ bộ chọn màu có mở / đóng đúng không, sự kiện change có tới Ruby không); đổi màu / kiểu nét là một bước Ctrl+Z, còn bật Color by Tag thì không nằm trong lịch sử hoàn tác.
32. **Quản lý tag: ẩn / hiện và cô lập** (beta.41): `LayerFolder#visible=` / `visible?`, `LayerFolder#folders`, `Layer#folder`, `persistent_id` của tag và thư mục; ẩn tag đang là tag hiện hành (`model.active_layer`) có bị SketchUp từ chối không (khi cô lập có thể gặp); tag ẩn theo từng cảnh (scene) có bị `Layer#visible=` đổi chung không; cô lập rồi người dùng tự đổi hiển thị trong SketchUp thì Khôi phục trả về đúng trạng thái trước cô lập (không giữ thay đổi tay); một bước Ctrl+Z hoàn tác cả đợt; trạng thái cô lập chỉ nhớ trong phiên làm việc (đóng cửa sổ / mở model khác thì mất).
31. **Xếp tag vào thư mục** (beta.38): API thư mục tag của SketchUp 2021+ chưa thử trong SketchUp thật: `model.layers.add_folder(name)`, `model.layers.folders`, `Layer#folder` / `Layer#folder=` (kể cả tên thư mục trùng, thư mục lồng nhau mà giao diện này không tạo, tag đã nằm sẵn trong thư mục lồng), thư mục trống còn lại sau khi chuyển tag, tốc độ với 201 tag, một bước Ctrl+Z hoàn tác cả đợt. Quy ước khớp (từ khóa chứa trong tên tag, luật trên thắng) là suy ra từ giao diện của 5D Auto Tag chứ chưa đối chiếu với hành vi thật; 18 luật mặc định là suy từ tiền tố của các cụm.
30. **Thư viện tag mẫu và 18 nhóm** (beta.37): `model.layers.add` cho 201 tag trong một thao tác (tốc độ, số tag lớn), tag tạo xong có hiện đúng trong bảng Tag của SketchUp, đổi nhóm của dữ liệu cũ (bộ tag, preset đã lưu, trạng thái bảng) không làm mất dữ liệu; hai nhãn tiếng Việt `Nội thất` (I. INTERIOR) và `Tham chiếu` (@ REFERENCES) do mình đặt vì file của Auto Tag để trống; dữ liệu thư viện đọc từ file Excel mẫu của Auto Tag (`docs/reference/5d_auto_tag/assets/default_tags_summary.json`), chưa có màu, nét đứt, lớp IFC và thư mục tag trong model.
29. **Iso trái / phải và lề ảnh** (beta.36): `Front.camera_direction(name, front, 'left')` (đối xứng với bên phải theo mặt trước) và hướng thế giới khi món chưa có mặt trước (`-X`), chưa thử trong SketchUp thật: món chữ L sát tường bên phải có thật sự thấy mặt trước khi chụp bên trái, bên "trái / phải" có đúng theo cảm nhận của người dùng (phải = camera đứng bên tay phải của người nhìn vào mặt trước), ô Chừa lề (%) với món rất lớn, thanh nút trong ô ảnh khi hàng Gọn.
28. **Chụp ảnh: lùi camera trước khi chụp** (beta.35): `Capture.frame` đặt camera theo `ViewFit` với hộp bao thế giới, lấy khoảng cách xa hơn giữa tỉ lệ ảnh và tỉ lệ khung nhìn, lề 20% (`CAPTURE_MARGIN`); nguyên nhân giả định của lỗi cắt mép là `View#zoom` khung theo khung nhìn trong khi `write_image` xuất ảnh tỉ lệ khác; chưa thử trong SketchUp thật: món rất dài / cao ở Iso và Chính diện, camera song song, ảnh tỉ lệ khác nhiều so với khung nhìn, ảnh có bị chừa lề quá rộng không (chỉnh `CAPTURE_MARGIN`).
27. **Gắn tag tự động theo tên** (beta.34): `Entity#layer=` cho group / component ở cấp lồng bên trong và trong group đang mở, `model.entities` cho phạm vi cả model, tốc độ với model rất lớn (giới hạn 20.000 đối tượng mỗi lần chưa đo thực tế), tag mới tạo bằng `model.layers.add`, hành vi khi tag đích đang tắt hiển thị, một bước Ctrl+Z hoàn tác cả đợt. Quy ước khớp (từ khóa chứa trong tên, luật trên thắng) là suy ra từ giao diện của 5D Auto Tag (mã Ruby bị mã hóa) chứ chưa đối chiếu với hành vi thật của nó.
26. **Ảnh gốc nạp bằng đường dẫn file** (beta.33): `<img src="file:///...">` trong `UI::HtmlDialog` trên SketchUp Windows thật (có bị chặn không; nếu bị chặn thì dự phòng qua Ruby tự chạy nhưng chậm hơn với bảng nhiều ảnh), ảnh gốc lớn (từ 512 px) với bảng vài trăm dòng có mượt không, Ctrl + lăn chuột có bị cửa sổ HtmlDialog dùng để phóng to trang không (`preventDefault` đã có, chưa thử thật).
19. **Mặt trước** (beta.20, beta.21): phần đo trong SketchUp thật chưa kiểm: `Model#raytest` (kết quả [điểm, đường dẫn], ignore_hidden), tia xuyên qua vật ẩn / tag tắt, `Face#bounds.center` và `Face#normal` qua `Transformation` của group lồng nhau, tốc độ với món rất nhiều mặt, mũi tên tô đặc trên mặt trên (có bị nhấp nháy với mặt trên không, độ nhích 3 mm có đủ không, hiện đúng khi đang mở sửa group), ảnh chụp theo mặt trước (hướng camera Iso / Chính diện đúng với mặt trước thật, zoom vừa khung khi camera xoay), số đo Rộng / Sâu đổi chỗ đúng, `get_attribute` / `set_attribute` trên định nghĩa của group đang bị khóa. Các ngưỡng (250 / 400 / 3000 mm, 12% lớp ngoài, 1,5 và 2,5 lần) là giá trị khởi đầu chưa chỉnh trên model thật; cần thử trên model thật rồi chỉnh. Độ chính xác của việc đoán mặt trước chưa đo trên công trình thật.
18. **Xuất Excel / PDF** (bản beta.17 và beta.18): file .xlsx chưa mở bằng Excel thật (chỉ bằng openpyxl và LibreOffice): cần kiểm tra không có cảnh báo "sửa chữa file", ảnh nằm đúng ô, độ rộng cột, tên vùng in tiêu đề, link. Trang báo cáo PDF mở bằng `UI.openURL` với địa chỉ `file:///` và tự gọi hộp in: chưa kiểm tra trên SketchUp / trình duyệt mặc định thật (tên người dùng có dấu, đường dẫn có khoảng trắng); phông chữ in phụ thuộc máy. Hộp lưu file `UI.savepanel` đuôi .xlsx chưa thử thật.
17. `dev/native_smoke.rb` (chạy trong tiến trình SketchUp mới với model trống) chưa chạy cho bản 1.1.0 và chưa bao phủ bảng khối lượng, soạn tag, khung đánh dấu.

## Lịch sử

Bản 0.1.x từng được cài và xác minh hash trong Plugins của SketchUp 2022 và kiểm tra giao diện bằng Playwright, nhưng lần chạy `native_smoke.rb` thử trong một tiến trình SketchUp riêng không sinh được `native_report.json` do công cụ điều khiển cửa sổ lỗi, nên không coi là đã pass. Bản 1.0.0 chỉ được kiểm tra tự động (cú pháp Ruby, JSON, đóng gói RBZ).
