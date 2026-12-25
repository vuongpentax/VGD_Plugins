# VGD_BIM

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD BIM (VGD Center nhận tên này qua `find_installed_extension`; tên cũ `VGD_BIM` vẫn được nhận cho bản đã cài). Namespace: `VGD::BIM`. Id trong catalog của Center: `bim`.
- Loader: `runtime/vgd_bim.rb` (nạp `vgd_bim/loader`). Thư mục và tên file giữ `vgd_bim` vì Center khai báo đúng hai đường dẫn này.
- Phiên bản: hằng `VERSION` trong `runtime/vgd_bim.rb` (dạng `x.y.z` hoặc `x.y.z-beta.N`, không có chữ `v`). Tiêu đề README phải khớp số này. Đóng gói cần có `RELEASE_NOTES_v<x.y.z>.md` (bản beta dùng chung ghi chú của bản chốt).
- SketchUp tối thiểu: 2022. Windows là môi trường chính.
- Dữ liệu trong model: dictionary `VGD_BIM` (Group/ComponentInstance) và `VGD_BIM_RULES` (quy tắc, lưu JSON). Cài đặt riêng của file (loại trừ, trạng thái bảng gồm sheet, gợi ý nhập) nằm ở `settings.json` cạnh file SketchUp (`core/model_settings.rb`).
- Dữ liệu trên máy: file JSON trong `%APPDATA%\VGD\VGD_BIM\` (biến `VGD_BIM_DATA_DIR` đổi thư mục). Danh sách file và cách lưu ảnh: `docs/vgd_bim/CHI_TIET_MA.md` mục "Dữ liệu trên máy và ảnh".

## Cấu trúc

- `runtime/vgd_bim/loader.rb`: danh sách `FILES` (thứ tự nạp, dùng chung cho lúc mở SketchUp và `VGD::BIM.reload`).
- `runtime/vgd_bim/`: `core/` (logic), `intake/`, `ui/` (phần gọi SketchUp và cửa sổ), `html/` (giao diện), `config/` (`vi.json`, `en.json`). Vai trò từng file: `CHI_TIET_MA.md` mục "Vai trò từng file".
- `dev/`: test, fixture, `stubs/`, `package.py`, `deploy.ps1`, `native_smoke.rb`.
- Gốc plugin: README, SPECIFICATION (đặc tả gốc, có ghi chú cập nhật), VALIDATION, HUONG_DAN_SU_DUNG, RELEASE_NOTES_*.

## Kiểm thử

CI (`.github/workflows/vgd-bim-tests.yml`) tự chạy các lệnh dưới đây khi đẩy code có thay đổi trong plugin hoặc `tests/` (Ruby 3.3 và Playwright 1.63.0). CI không thay thế kiểm tra trong SketchUp thật.

Chạy từ `plugins/VGD_BIM`:
- `ruby dev/run_tests.rb`: kiểm tra cú pháp mọi file Ruby và chạy các `dev/test_*.rb` bằng Ruby thường (mô phỏng, không thay SketchUp). Mỗi test cũng chạy riêng được, ví dụ `ruby dev/test_table.rb`.
- `dev/test_ui.cjs`, `dev/test_ui_images.cjs`, `dev/test_ui_sheets.cjs`, `dev/test_ui_en.cjs`, `dev/test_ui_rename.cjs`, `dev/test_ui_context.cjs`, `dev/test_ui_elevation.cjs`, `dev/test_ui_image_editor.cjs`, `dev/test_report_page.cjs`: Playwright + trình duyệt headless (cần `ruby` trong PATH cho hai bộ sau); đặt `VGD_PLAYWRIGHT_MODULE` nếu Playwright không cài local, `VGD_BROWSER_CHANNEL=msedge` để dùng Edge.
- `dev/native_smoke.rb`: chỉ chạy trong một tiến trình SketchUp mới với model trống. Không chạy trên model của người dùng.
- Phần chưa xác minh trong SketchUp thật: xem `VALIDATION.md`.

## Đóng gói

- Từ gốc repo: `python plugins/VGD_BIM/dev/package.py <phiên bản>`, ra `outputs/local_release_<phiên bản>/VGD_BIM_v<phiên bản>.rbz`, kèm SHA-256. Script không ghi đè gói đã có.
- `dev/deploy.ps1` cài nguồn vào SketchUp 2022: `-VerifyOnly` để kiểm tra trước, `-PluginRoot` chọn bản SketchUp khác. Script chỉ copy file của plugin này, có sao lưu và kiểm tra SHA-256.
- File `.rbz` và `outputs/` không đưa vào git.

## Tài liệu đọc trước khi sửa

- `README.md` (cách dùng, ý nghĩa dữ liệu, giới hạn), `SPECIFICATION.md`, `VALIDATION.md`.
- `docs/vgd_bim/CHI_TIET_MA.md`: chi tiết từng tính năng (hàm, callback, khóa lưu, quyết định đã chốt). **Đọc đúng mục của phần sắp sửa trước khi sửa**, không cần đọc cả file: `grep -n '^## ' docs/vgd_bim/CHI_TIET_MA.md` rồi đọc từ dòng đó. Đổi hành vi thì cập nhật mục tương ứng trong cùng commit.

| Sắp sửa | Mục trong `CHI_TIET_MA.md` |
|---|---|
| Số đo, loại trừ, khối lượng, công thức | Số đo thân; Khối lượng theo tag |
| Chọn món, thu phóng, khung đánh dấu | Thu phóng, khung đánh dấu và ngữ cảnh |
| Tag: gắn tự động, thư mục, cây tag, hút / đổ | Gắn tag tự động và thư mục; Quản lý tag trong model; Cửa sổ Soạn tag |
| Đổi tên, mã đối tượng, VGD ID | Cửa sổ Đổi tên; Mã đối tượng; VGD ID |
| Chụp, dán, xem trước ảnh | Ảnh món đồ; Dữ liệu trên máy và ảnh |
| Xuất Excel / PDF | Xuất Excel và PDF |
| Mặt trước, sửa trục, cao độ | Mặt trước; Cao độ và nhập cao độ |
| Tầng, phòng, trừ cửa | Tầng; Phòng |
| Cầu nối, VGD Structure | Cầu nối và VGD Structure |
| Cột thêm tay, thứ tự dòng, khóa sheet | Cột thêm tay; Thứ tự dòng kéo tay; Khóa sheet |
| Bảng nổi, menu Công cụ, chuột phải | Bảng nổi; Menu chuột phải |
| Nhập dữ liệu từ file, vật liệu, luật kiểm tra, mốc | Nhập dữ liệu từ file; Vật liệu; Luật kiểm tra; Mốc phiên bản |
| Cài đặt theo file, Save As, đổi file | Cài đặt riêng từng file SketchUp |

## Quy tắc riêng

Model và hình học
- Chỉ HAI chỗ được đổi hình học model: "Sửa trục theo mặt trước" và "Nhập cao độ để dời món". Không nới điều kiện an toàn của hai chỗ này khi chưa được yêu cầu.
- Mỗi lệnh ghi là một `Data.transaction` (một bước hoàn tác), bỏ qua đối tượng khóa, và Ruby tính lại kế hoạch lúc áp dụng thay vì tin dữ liệu giao diện.
- Không ghi vào dictionary của plugin khác. Nhãn tầng / phòng ở `VGD_BIM_LOC`, VGD ID ở `VGD_BIM_ID`, không để ở `VGD_BIM` (làm `Data.has_data?` đổi nghĩa).
- Độ phóng to (scale) của một đối tượng lấy từ `Geometry.scales(transform)` (độ dài ba cột của ma trận `to_a`), không dùng `Transformation#xaxis.length`: SketchUp trả về trục đơn vị nên cách đó luôn ra 1 và làm mất scale. Bản giả lập trong `dev/` phải trả trục đơn vị như SketchUp thật.
- Vị trí group đang mở lấy bằng `Geometry.path_transform`, không dùng `Model#edit_transform`; thu phóng qua `UI::Dialog#zoom_to_bounds`, không dùng `View#zoom`.
- Không đặt lại giới hạn số mặt cho `MeasureProbe`, không thêm lại tự cắt phần nhô theo hình học.
- Số liệu hình học thô (faces, diện tích vật liệu) là RAW QUANTITY / RAW GEOMETRY, chưa phải BOQ. Diện tích khối lượng không có diện tích mặt thật (VGD Structure) lấy Rộng x Cao của khung bao và ghi chú "ước tính theo khối bao" (`Quantity.amount`). Mặt trước và mặt sau tách riêng, không cộng thành một khối lượng. Plugin không đọc cạnh (edge).
- Chuyển đổi trong tab Phân loại: mỗi batch chỉ có một bước hoàn tác và không sửa hình học (riêng "Sửa trục theo mặt trước" và "Nhập cao độ để dời món" của Bảng khối lượng có sửa hình học, xem mục Mặt trước và mục Nhập cao độ bên dưới), tên, thẻ hoặc vật liệu. Riêng bảng khối lượng, người dùng chủ động nhấp đúp để đổi tên, tag, vật liệu của đối tượng (một bước hoàn tác, bỏ qua đối tượng khóa, không đụng vào mặt bên trong).
- Các tab quét model (Quét & xuất, Phân loại, Kiểm tra) KHÔNG tự quét khi mở: `UI::Dialog#refresh` gửi `scan_pending` cho tới khi người dùng bấm Quét ngay (`scan_start` đặt `@scan_armed`, `switch_mode` tắt lại); không đưa lại quét tự động vì model lớn sẽ treo SketchUp.
- Chọn đối tượng không được quét toàn model: tab Bảng khối lượng chỉ đọc đối tượng đang chọn (quét sâu chỉ khi bật "Chọn sâu bên trong"); chỉ các tab Quét & xuất, Phân loại, Kiểm tra mới quét model.
- Khung đánh dấu: từ SketchUp 2023 dùng lớp phủ `UI::BoundsOverlay` (`Sketchup::Overlay`, chỉ vẽ) để không chiếm công cụ Select; SketchUp 2022 và khi lớp phủ lỗi dùng `UI::BoundsPreview`. `Sketchup::Tool` không tồn tại nên `BoundsPreview` là lớp thường với các hàm `draw` / `onLButtonDown` / `onCancel`. Test không được thêm stub cho lớp không có trong API SketchUp, vì stub có thể che lỗi thật (stub `Sketchup::Overlay` trong `dev/test_overlay.rb` chỉ mô phỏng phần API được dùng).
- Ảnh chỉ chụp khi người dùng bấm nút. Chụp cô lập nằm trong `start_operation` rồi `abort_operation`, trả lại camera, lựa chọn, hiển thị trong `ensure`. Ảnh vị trí không đổi gì trong model.
- Khối phòng 3D là KHUNG DÂY (chủ dự án yêu cầu), không đưa lại khối đặc.

Dữ liệu
- Mã schema giữ nguyên để các plugin VGD dùng chung; bản dịch chỉ áp dụng ở giao diện và báo cáo.
- Nguồn dữ liệu (`VGD`, `MAPPED`, `RAW`, `MANUAL`) lưu trong metadata `_source`, tách khỏi schema nghiệp vụ v1.
- Không dùng `Sketchup.write_default` cho dữ liệu JSON (chuỗi có dấu ngoặc kép hoặc tiếng Việt bị hỏng khi đọc lại); dùng `core/storage.rb`. Mọi lần ghi file thay thế (settings, ảnh, luật, bộ tag) đi qua `Storage.replace_file`: file cũ được giữ `.bak` đến khi đổi tên xong, lỗi thì trả lại file cũ.
- Preset (`core/preset.rb`): thiết lập, tiêu đề cột và file preset nhập từ ngoài phải qua `Preset` (bản chặt cho dữ liệu người dùng, bản dễ tính khi đọc file đã lưu hoặc nhập từ plugin khác). Cột Link / Cỡ / Đơn giá ghi vào dictionary `VGD_BIM_TABLE` qua `Table::Extras`, không thêm vào schema dùng chung; link chỉ http / https.
- Mã đối tượng, đường dẫn và ảnh do giao diện gửi lên phải qua `Images` / `Settings` / `Preset` (chỉ nhận PNG, giới hạn dung lượng, mã phải có trong bảng). Không nối đường dẫn từ chuỗi thô của giao diện.
- Cài đặt, ảnh, trạng thái bảng theo từng file SketchUp phải lấy qua `ModelSettings.folder` / `ModelSettings.effective` / `Images.dir` / `Table.view_state(model)`, không đọc bản chung trong `Settings`.
- Công thức theo tag: KHÔNG bao giờ `eval`; không chép chữ người dùng vào công thức Excel. Không cộng lẫn đơn vị.
- `core/bridge.rb` là bản sao GIỐNG HỆT `plugins/VGD_Structure/runtime/vgd_structure/bridge_registry.rb`: sửa một nơi phải sửa nơi kia. Đổi khóa hay đơn vị `dims` phải đổi cả hai plugin (`docs/vgd_structure/SPEC.md` mục 2).

Giao diện
- Mọi ô tìm và lọc danh sách (Tìm trong bảng, Tìm cột, Loại trừ tag, gợi ý khi sửa ô, Tìm tag trong Soạn tag) dùng `foldText` (đầu `html/app.js`): không phân biệt hoa thường và dấu tiếng Việt. Không so khớp bằng `toLocaleLowerCase` trực tiếp. Ruby dùng `Measure.normalize` cho việc tương tự. Riêng việc loại trừ tag vẫn so đúng toàn bộ tên.
- Ngôn ngữ English chỉ đổi giao diện: từ điển và mẫu trong `html/i18n.js`, từ điển dữ liệu `config/en.json`. Chuỗi tiếng Việt mới trong giao diện phải có bản dịch (chạy `dev/test_ui_en.cjs`). Báo cáo CSV, thông báo kiểm tra của Ruby và hộp thoại gốc của SketchUp giữ tiếng Việt. Số liệu gốc luôn là mm; đơn vị chiều dài chỉ đổi khi hiển thị.
- Nhập / xuất preset JSON nằm trong bảng Preset (`html/presets.js`), không ở menu Công cụ.
- Màu giao diện lấy từ theme VGD (`runtime/vgd_bim/html/vgd-theme/`), không tự đặt màu riêng.
- Nút gạt, ô tick, thanh cuộn và ngăn Chọn cột trong `html/style.css` theo chuẩn chung `shared/vgd-theme/vgd-controls.css` (số đo và thời lượng hiệu ứng giống nhau). BIM chưa dùng trực tiếp file chung, nên sửa số đo ở đâu thì sửa cả hai chỗ.
- Cửa sổ Soạn tag không nạp trạng thái bảng và không dựng bảng. Đóng bảng nổi không được gọi `tableView` (mất con trỏ ở ô tìm).
- Đổi tên hoặc đường dẫn extension phải kiểm tra lại `find_installed_extension` và `PLUGIN_LAYOUTS` của VGD Center (`plugins/VGD_Center/vgd_center/main.rb`).
