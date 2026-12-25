# VGD Render — hướng dẫn cho Claude

## Thông tin plugin

- Tên extension: `VGD Render`; loader `runtime/vgd_render.rb`; mã trong `runtime/vgd_render/`.
- Toolbar: `VGD RND`, nút bật / tắt (`VGD::Render.toggle_dialog`: đang mở thì đóng, theo quy tắc chung ở `CLAUDE.md` gốc). Menu con: `Extensions → VGD → VGD Render`, có mục `Tải lại code`; mục menu của hộp thoại chỉ mở (`show_dialog`, lệnh riêng, không dùng chung với nút toolbar).
- Số phiên bản hiện dưới logo trong hộp thoại: Ruby gửi `onVersion` khi `ready`.
- Phiên bản: `runtime/vgd_render/version.rb`; README phải khớp khi đổi.
- Đổi tên từ VGD Diagram. Dữ liệu trong model ở `VGD_Render` và `VGD_RenderPhasing`, `localStorage` `vgd.render.*`: KHÔNG đọc dữ liệu của Diagram cũ (chủ dự án chọn). Tên hàm JS cũ (`checkDiagram`...) giữ nguyên.
- Mục tiêu: render thời gian thực kiểu D5 (kế hoạch VGD Render) và sơ đồ cây lắp ráp, mô hình 3D tách rời và nhãn số cho khách hàng và thợ lắp đặt. Chưa làm: sơ đồ mũi tên hướng lắp, SVG vector, dùng đúng style đang bật của model.

## Cấu trúc

```text
runtime/vgd_render.rb     loader
runtime/vgd_render/
├── main.rb  version.rb  code_files.rb  reload.rb
├── core/     Ruby: logic, đọc / ghi model, không phụ thuộc giao diện
├── ui/       hộp thoại: dialog.* (sơ đồ lắp ráp), render.js và render_camera.js (chế độ Render), vgd-theme/
├── anim/     JS thuần, không đụng DOM, test bằng node
├── vendor/   three.bundle.js (dựng bằng dev/three_bundle/)
└── ffmpeg/   ffmpeg đi kèm và giấy phép
```

Giữ quy tắc này khi thêm file: Ruby không phụ thuộc giao diện vào `core/`, mọi thứ của hộp thoại vào `ui/`, JS không đụng DOM vào `anim/`. HTML gọi script bằng `../vendor/`, `../anim/`; `vgd-theme/` nằm cạnh `dialog.html` nên đường dẫn theme không đổi; `tools/sync_vgd_theme.py` đồng bộ vào `ui/`. Trong `code_files.rb` ghi tên kèm thư mục (`core/tree`, `ui/dialog`).

- `code_files.rb`: danh sách file mã (`CODE_FILES`, theo thứ tự nạp, main cuối), MỘT nơi duy nhất cho cả lúc mở SketchUp (`main.rb`) và `reload.rb`. Thêm file mới thì thêm vào đây và vào `dev/package.py` (`dev/test_reload.rb` kiểm tra).
- `ui/vgd-theme/`: bản copy của `shared/vgd-theme`, đồng bộ bằng `tools/sync_vgd_theme.py`. Không sửa tay.
- `.graphifyignore`: loại `vendor/` (three.js đã nén) khỏi đồ thị `graphify-out/`, để đồ thị chỉ còn mã của plugin.

## Kiểm thử

Chạy từ `plugins/VGD_Render`. Phần đang sửa: chạy test cùng tên (`dev/test_render_lights.rb` và `.cjs` cho đèn...); mỗi test kiểm gì xem `docs/vgd-render/CHI_TIET_MA.md` mục "Danh sách test". Cả bộ, một lần ở cuối:

- `for f in dev/test_*.rb; do ruby "$f" || echo "LỖI $f"; done`
- `for f in dev/test_*.cjs; do node "$f" || echo "LỖI $f"; done` (`test_ui.cjs`, `test_render_ui.cjs` cần Playwright; `test_compat.cjs` cần `cd dev/three_bundle && npm ci`)
- `ruby tests/test_vgd_conventions.rb` (từ gốc repo) sau khi đổi tên, menu, toolbar.
- CI: `.github/workflows/vgd-render-tests.yml` chạy các lệnh trên (Playwright 1.63.0; `test_ui.cjs` nhận `VGD_PLAYWRIGHT_MODULE`). CI không thay thế kiểm tra trong SketchUp thật.

## Đóng gói

`python dev/package.py` (từ thư mục plugin). Ghi SHA-256 khi gửi RBZ. `outputs/` và `*.rbz` không commit.

## Tài liệu đọc trước khi sửa

- `README.md` (hành vi và giả định gom nhóm, thứ tự).
- `shared/vgd-theme/` và `shared/HUONG_DAN_THEME.md` mục 9 (chuẩn giao diện dialog).
- `docs/vgd-render/CHI_TIET_MA.md`: chi tiết từng tính năng (hàm, callback, khóa lưu, quyết định đã chốt). **Đọc đúng mục của phần sắp sửa trước khi sửa**, không cần đọc cả file: `grep -n '^## ' docs/vgd-render/CHI_TIET_MA.md` rồi đọc từ dòng đó. Đổi hành vi thì cập nhật mục tương ứng trong cùng commit.

| Sắp sửa | Mục trong `CHI_TIET_MA.md` |
|---|---|
| Vai trò file, tải lại code | Vai trò từng file |
| Bản three.js, ffmpeg | three.js đi kèm; ffmpeg đi kèm |
| `render.js`, `render_camera.js` | Chế độ Render; Bố cục Render |
| `live_sync.rb`, `model_export.rb` | LiveSync; Đọc model từng lượt |
| Góc nhìn, look theo Scene | Góc nhìn; Thiết lập theo Scene |
| Vật liệu, thư viện CC0, yêu thích | Vật liệu |
| Mặt trời, HDRI, sương, hậu kỳ | Môi trường Render; Hậu kỳ |
| Đèn, mô hình, vùng rải | Đèn; Mô hình thư viện; Vùng rải |
| Xuất ảnh, video, 360°, hàng chờ | Xuất ảnh, video và hàng chờ; Path tracing |
| Chất lượng, bóng, phản chiếu | Mức chất lượng; Phản chiếu cảnh xung quanh |
| Sơ đồ: nhãn, màu, guide, khung xuất | Sơ đồ: nhãn và kiểu vẽ |
| Sơ đồ: segment, phát, thứ tự lắp | Sơ đồ: segment và timeline; Sơ đồ: thứ tự lắp và phát |
| Sơ đồ: scene, shot, clip, tag | Sơ đồ: scene, shot, clip, tag |
| Sơ đồ: camera, môi trường, phím | Sơ đồ: camera, phím, chuột; Sơ đồ: môi trường và khối 3D |
| Sơ đồ: xuất MP4 / WebM | Sơ đồ: xuất video |
| Bố cục, cỡ cửa sổ, theme của hộp thoại | Sơ đồ: giao diện |

## Quy tắc riêng

Model và dữ liệu
- Không sửa, xóa, di chuyển hình học có sẵn. Chỗ DUY NHẤT sửa vật liệu SketchUp là nút Ghi vào vật liệu SketchUp; đèn, mô hình thư viện, vùng rải chỉ ghi khi người dùng ra lệnh.
- Mọi lần ghi model phải nằm trong `start_operation` / `commit_operation`, lỗi thì `abort_operation`.
- Không ghi thuộc tính lên đối tượng bị khóa: bỏ qua và báo số lượng. Chỉ đọc đối tượng đang thấy (`ModelIO.visible?`), dùng chung cho cây và khung 3D.
- Trong observer chỉ ghi nhận, không đọc model; gỡ hết observer khi đóng cửa sổ và khi tải lại code. Đọc model theo từng lượt hẹn giờ, không dùng Fiber.
- Sơ đồ làm việc trên các đối tượng đã chọn lúc bấm Làm mới, gắn với đúng model lúc đó; chế độ Render đọc cả model đang thấy.
- Mở file khác thì không tự đọc model mới, chờ người dùng bấm Nhập model (chủ dự án chọn).
- Giới hạn và phép làm sạch dữ liệu có ở cả Ruby và JS, phải khớp nhau; dữ liệu chung nằm ở `dev/render_*_cases.json`, đổi giới hạn thì sinh lại.
- Không tải lại code khi đang ghi (`Dialog.busy?`).

JavaScript và WebGL
- Mã giao diện phải chạy trên Chromium 88 (SketchUp 2022 / 2023) và khi không có mạng: không ES module, không CDN. Không sửa tay `vendor/three.bundle.js` và file nhị phân ffmpeg.
- Khung sơ đồ giữ hình như trước khi nâng three.js (`keepLegacyLook`); bộ vẽ Render tách riêng, không đụng biến của sơ đồ.
- Thứ phụ trợ (dấu đèn, khung chọn, tầm chiếu) không được lọt vào file xuất: đi qua `showHelpers` / `markersShown`.
- Mỗi renderer WebGL tạm của lần xuất ảnh / video phải trả bằng `releaseRenderer` (`dispose` + `forceContextLoss`); trình duyệt chỉ cho khoảng 16 context cùng lúc.
- Không quay lại hằng màu, kích thước hay thời gian cố định: màu từ `palette`, cỡ video từ `videoSettings()`, thời gian từ `timing()`.
- Xuất MP4 không được tự hạ cỡ video khi bộ mã hóa từ chối, chỉ gợi ý mức khác (chủ dự án chốt); không thêm x264 hay thư viện GPL; không bỏ ffmpeg đi kèm khi chưa có cách khác.
- Timeline là nơi DUY NHẤT định thứ tự lắp. Mọi chỗ gửi Ruby dùng `allSegments()` / `allShots()`, không dùng `segments` / `shots` (chỉ là clip đang mở).

Xuất file
- Xuất ảnh vẽ bằng three.js (style mặc định SketchUp giả lập), không gọi API camera/`write_image` của SketchUp.
- Tên ảnh xuất chỉ gồm chữ thường, số và gạch ngang (kiểm tra ở `Dialog::IMAGE_KEY`).
- Tên file lấy đuôi bằng `File.extname` (không phân biệt hoa thường), không `basename(path, ".png")`.
- CSV (`Tree.csv_cell`): ô bắt đầu bằng `=`, `+`, `-`, `@`, tab hoặc CR được thêm dấu nháy đơn (Excel không hiểu là công thức).
- Không giới hạn số nhãn trên một ảnh (đã bỏ `MAX_TAGS` và cảnh báo "quá 15 nhãn" theo yêu cầu người dùng). Kiểm tra (`diagramWarnings`) chỉ báo nhóm chưa có thứ tự theo số hiện tại (`stepRanks`).

- Kết quả kiểm thử trong SketchUp thật phải ghi là "chưa xác minh" cho đến khi có người thử trên SketchUp.
