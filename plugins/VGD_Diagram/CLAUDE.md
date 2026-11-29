# VGD Diagram — hướng dẫn cho Claude

## Thông tin plugin

- Tên extension: `VGD Diagram`; loader `runtime/vgd_diagram.rb`; mã trong `runtime/vgd_diagram/`.
- Toolbar: `VGD DGM`, nút bật / tắt (`VGD::Diagram.toggle_dialog`: đang mở thì đóng, theo quy tắc chung ở `CLAUDE.md` gốc). Menu con: `Extensions → VGD → VGD Diagram`, có mục `Tải lại code`; mục menu của hộp thoại chỉ mở (`show_dialog`, lệnh riêng, không dùng chung với nút toolbar).
- Số phiên bản hiện dưới logo trong hộp thoại: Ruby gửi `onVersion` khi `ready`.
- Phiên bản: `runtime/vgd_diagram/version.rb`; README phải khớp khi đổi.
- Mục tiêu: sơ đồ cây lắp ráp, mô hình 3D tách rời và nhãn số cho khách hàng và thợ lắp đặt. Chưa làm: sơ đồ mũi tên hướng lắp, SVG vector, dùng đúng style đang bật của model.

## Cấu trúc

- `tree.rb`: logic thuần (gom cấu kiện, sắp thứ tự, kiểm tra trùng, xuất SVG). Không gọi API SketchUp.
- `scene.rb`: lấy hình học 3D (mặt, đã đổi về tọa độ thế giới, mm) từ model. Chỉ đọc. Giới hạn 100.000 tam giác. Chỉ lấy đối tượng đang thấy (`ModelIO.visible?`).
- `model_io.rb`: đọc cây (từ danh sách thực thể đã chọn), vị trí nhóm để đề xuất thứ tự, ghi thuộc tính `VGD_Diagram/order` trong một thao tác (Undo được), chọn cấu kiện.
- `dialog.rb`, `dialog.html`, `dialog.css`, `dialog.js`: hộp thoại `UI::HtmlDialog`. Giao tiếp Ruby ↔ JS qua `VGD.onTree`, `VGD.onToast`, `VGD.onError` và `sketchup.<tên>(JSON)`.
- `code_files.rb`: danh sách file mã (`CODE_FILES`, theo thứ tự nạp, main cuối), MỘT nơi duy nhất cho cả lúc mở SketchUp (`main.rb`) và `reload.rb`. Thêm file mới thì thêm vào đây và vào `dev/package.py` (`dev/test_reload.rb` kiểm tra).
- `reload.rb`: đọc lại `code_files.rb` từ đĩa, kiểm tra cú pháp cả bộ file trước khi nạp lại (lỗi thì trả danh sách cũ, bản đang chạy giữ nguyên).
- `vendor/three.min.js`: three.js r150.1 (MIT). Không sửa, không thay bằng CDN: plugin phải chạy khi không có mạng.
- `vgd-theme/`: bản copy của `shared/vgd-theme`, đồng bộ bằng `tools/sync_vgd_theme.py`. Không sửa tay.
- `.graphifyignore`: loại `vendor/` (three.js đã nén) khỏi đồ thị `graphify-out/`, để đồ thị chỉ còn mã của plugin.

## Kiểm thử

- `ruby dev/test_tree.rb`: logic và model giả lập.
- `ruby dev/test_reload.rb`: menu, toolbar, tải lại nhiều lần, lỗi cú pháp.
- `ruby dev/test_scene.rb`: lấy hình học 3D từ model giả lập.
- `ruby dev/test_formats.rb`: đuôi file và định dạng khi lưu.
- `timeline.js` (thuần, `dev/test_anim.cjs`): thao tác trên danh sách segment (`add`, `move`, `resize`, `rename`, `duplicate`, `copy`, `cut`, `paste`, `remove`, `setMembers`). Mỗi thao tác trả về danh sách MỚI; từ chối khi chồng lên segment khác trên cùng làn. `dialog.js` (mục "Timeline chuyển động") giữ `segments`, lịch sử `segUndo`, và vẽ dải; Lưu gửi `save_segments`, Ruby đọc / ghi qua `Phasing`. Dữ liệu cũ tạo bằng `fromLegacySteps`, mỗi bước một làn. Phát lắp ráp và video chưa đọc segment (beta.3). Hook kiểm thử: `window.VGD.__timeline()`.
- `ruby dev/test_phasing.rb`: lưu và đọc segment trong model (`phasing.rb`), bằng đối tượng giả lập.
- `node dev/test_anim.cjs`: mô hình segment và bộ tính toán chuyển động (`segments.js`), không cần trình duyệt.
- `node dev/test_ui.cjs`: giao diện, khung 3D, nhãn số (công tắc và 3 kiểu), đề xuất thứ tự, xuất ảnh, cụm, bước, quay video, bố cục (980×680, 720×560, 1280×800), theme sáng / tối và giải phóng WebGL trong Chromium (Playwright có sẵn; WebGL chạy bằng swiftshader).
- `ruby tests/test_vgd_conventions.rb` (từ gốc repo) sau khi đổi tên, menu, toolbar.
- CI: `.github/workflows/vgd-diagram-tests.yml` chạy các lệnh trên (Playwright 1.63.0; `test_ui.cjs` nhận `VGD_PLAYWRIGHT_MODULE`). CI không thay thế kiểm tra trong SketchUp thật.

## Đóng gói

`python dev/package.py` (từ thư mục plugin). Ghi SHA-256 khi gửi RBZ. `outputs/` và `*.rbz` không commit.

## Tài liệu đọc trước khi sửa

- `README.md` (hành vi và giả định gom nhóm, thứ tự).
- `shared/vgd-theme/` và `shared/HUONG_DAN_THEME.md` mục 9 (chuẩn giao diện dialog).

## Quy tắc riêng

- Chỉ đọc hình học model. Không sửa, xóa, di chuyển cấu kiện. Chỉ ghi thuộc tính `VGD_Diagram`, và chỉ khi người dùng bấm Lưu.
- Phạm vi làm việc là các đối tượng đã chọn lúc bấm Làm mới (`Dialog@scope_ids`), gắn với đúng model lúc đó (`@scope_model`: `entityID` chỉ có nghĩa trong một model, đổi file SketchUp thì phạm vi cũ bị bỏ). Không tự cập nhật khi đổi lựa chọn.
- Xuất ảnh vẽ bằng three.js (style mặc định SketchUp giả lập), không gọi API camera/`write_image` của SketchUp.
- Tên ảnh xuất chỉ gồm chữ thường, số và gạch ngang (kiểm tra ở `Dialog::IMAGE_KEY`).
- Tối đa 15 nhãn trên một ảnh (`MAX_TAGS` trong `dialog.js`).
- Số trên mô hình (`dialog.js`): `numberSettings {on, style}` (chấm số | số. tên | nhãn có đường dẫn) lưu `localStorage` khóa `vgd.diagram.numbers` (bọc try/catch), dùng chung cho khung 3D (`updateLabels`, DOM + SVG `#leaders`) và ảnh / video xuất (`drawLabels`). Cả hai gọi cùng hàm bố trí `layoutLabels` (thuần, đơn vị u: 1 khung 3D, `EXPORT_LABEL_SCALE` 2 ảnh xuất, `VIDEO_LABEL_SCALE` 1,3 video): đổi cách bố trí thì sửa MỘT chỗ. Kiểu có đường dẫn xếp nhãn thành hai cột sát mép (`layoutSides`): điểm tham chiếu `rx, ry` quyết định cột và thứ tự, điểm neo `x, y` chỉ là đầu đường nối; khung 3D và video truyền tham chiếu là chỗ LẮP (`part.center`) để chữ đứng yên khi cấu kiện bay, ảnh xuất dùng vị trí hiện tại. Tắt số thì không vẽ nhãn nào, kể cả khi xuất. Kiểm thử đọc `VGD.__layout`, `VGD.__setNumbers`, `__debug().exportLog`.
- Bảng màu, kiểu vẽ, chất lượng video (`dialog.js`, mục "Bảng màu, kiểu vẽ, chất lượng video"): `exportSettings` lưu `localStorage` khóa `vgd.diagram.export` (bọc try/catch, luôn qua `sanitizeExport`), đổi bằng `applyExport`. KHÔNG dùng hằng màu hay kích thước cố định: màu lấy từ `palette` (`effectiveColors`: `PALETTES` + màu riêng), tô mảnh bằng `paintPart` (kiểu Khung cạnh tô màu cạnh vì mặt ẩn), kích thước / khung hình / bitrate video từ `videoSettings()`, cỡ nhãn và chữ video theo `scale` = cạnh ngắn / 720. Bảng Mặc định giữ đúng giao diện cũ (khung 3D và nhãn theo theme, `viewTag: false`). Nền trong suốt chỉ PNG (`exportTransparent`). `drawCaption` nhận kích thước khung đang vẽ (đừng quay lại dùng `EXPORT_W/H` cho video). Kiểm thử đọc `__debug().appearance`, `lastDraw`, `__setExport`.
- Đường guide nét đứt (`dialog.js`, mục guide): `exportSettings.guide {mode: off|center|corners, weight, dash}` (hằng `GUIDE_MODES/WEIGHTS/DASHES`, màu `palette.guide`), nối từ vị trí đang tách (`home + offset`) về chỗ gắn (`home`). Tính ở MỘT chỗ `guideSegments` (góc ngoài cùng ở tư thế đã lắp: `silhouetteCorners`, tọa độ thế giới = góc cục bộ + `part.center`), vẽ bằng `updateGuides` (SVG `#guides`, khung 3D) và `drawGuides` (canvas, ảnh tổng quan / theo bước / video; ảnh theo cụm không vẽ). Là lớp 2D phủ lên, KHÔNG bị mặt ván che. Kiểm thử đọc `__debug().exportLog` (`guides`, `guideWidth`, `guideDash`) và `lastDraw.guides`.
- Khung xuất và góc xuất (`dialog.js`): `exportSettings.aspect` (+ `frame` bật / tắt khung) là MỘT tỉ lệ chung cho ảnh và video: `exportRatio()`, `imageSize()` (cạnh dài `IMAGE_LONG_SIDE`; `EXPORT_W/H` do `updateFrame` đặt lại mỗi lần đổi cài đặt), `videoSettings()` (mức dựng sẵn lấy cạnh ngắn = 720 / 1080 / 1440); cỡ nhãn ảnh theo `exportLabelScale()`. `updateFrame` vẽ khung trên khung 3D (`#frame`, tính lại bằng `ResizeObserver`). Ảnh theo cụm, theo bước, `gocxem` và video nhìn theo `viewDirection()` (góc đang xem), căn vừa bằng `fitCamera` (hộp bao bố cục tách); 4 góc chuẩn (trước, phải, trên, iso) vẫn theo trục. Kiểm thử đọc `exportLog[].dir`, `lastDraw.dir`, `VGD.__fit`, `__debug().frame`.
- Lưu segment (`phasing.rb`, thuộc tính `VGD_DiagramPhasing`, chuỗi JSON, định dạng `FORMAT` = 1): cấu kiện lưu bằng `persistent_id`, đọc bằng `decode` (cấu kiện không tìm thấy bị bỏ và đếm, không đoán); dữ liệu hỏng hoặc khác định dạng báo `ArgumentError`. Ghi qua `Phasing.write` trong một thao tác (abort khi lỗi). Ngoài lúc người dùng bấm Lưu, không ghi. Ghi chú: `persistent_id` đổi khi nhóm hoặc gộp cấu kiện; xử lý ở 0.19.0-beta.2. Kiểm thử: `dev/test_phasing.rb`.
- Segment chuyển động (`segments.js`, thuần, không DOM, không SketchUp): `normalize` chuẩn hóa mọi dữ liệu lạ thành mặc định (không ném lỗi); `schedule` cho lịch chạy từng cấu kiện (thanh trượt `interval` 0 = nối tiếp, 1 = đồng loạt, cấu kiện cuối kết thúc đúng `start + duration`); `orderMembers` sắp theo thứ tự nhập / trục X, Y, Z / từ tâm ra ngoài, có `reverse`; `evaluate` trả `{visible, progress}` (vị trí = khoảng tách × (1 − progress)); `fromLegacySteps` chuyển bước cũ thành segment đồng loạt với `ease_out`, để video cũ không đổi. Phát lắp ráp và video chưa dùng mô-đun này (sẽ chuyển ở 0.19.0). Mặc định segment mới: ẩn trước khi bắt đầu, hiện sau khi kết thúc. Kiểm thử: `dev/test_anim.cjs`.
- Tốc độ lắp ráp và mũi tên (`dialog.js`): `exportSettings.timing {mode: overlap|sequence, fly, gap, hold}` và `exportSettings.arrows`; MỘT nơi tính thời gian là `timing()` (`fly`, `stagger` = khoảng giữa hai bước bắt đầu, `hold`) và `playSeconds`, dùng chung cho Phát lắp ráp (`playing.timing` chốt lúc bấm phát), video (`s.timing`, `videoT`, `drawTimelineFrame`) và dòng tổng thời lượng (`updateTimingSummary`). Không dùng hằng thời gian cố định. Mũi tên (`addArrow`) chỉ vẽ khi `exportSettings.arrows`: ảnh theo bước, video, và phát lắp ráp (`updatePlaybackArrows`, dọn bằng `clearPlaybackArrows`). Kiểm thử đọc `__debug().timing` / `arrows`, `lastDraw.arrows`, `exportLog[].arrows`, `videoRun.total`.
- Video WebM dựng từng khung (`encodeVideoFrames`): WebCodecs `VideoEncoder` (VP9 rồi VP8, `pickFrameCodec`), khung i vẽ ở thời điểm i / fps, ghép bằng `buildWebm` (EBML tự viết, có Cues). Không có WebCodecs hoặc bộ mã hóa không hỗ trợ cỡ đó thì `recordRealtime` (MediaRecorder). Trong `dev/test_ui.cjs`, `VideoEncoder` bị tắt từ đầu (test quay thời gian thực), test video từng khung bật lại từ `window.__realVideoEncoder`; đặt `VGD_TEST_OUT=<thư mục>` để lưu các file WebM mẫu rồi kiểm bằng `ffprobe -count_frames`.
- Video MP4 (và WebM khi không có WebCodecs) quay bằng `MediaRecorder` từ canvas trong giao diện (thời gian thực). Định dạng là webm hoặc mp4 (`VIDEO_EXT`, `VIDEO_FORMATS`); MP4 tùy trình duyệt trong SketchUp, nên giao diện dò bằng `MediaRecorder.isTypeSupported` (`VIDEO_TYPES`, `updateVideoFormats`) và khóa mục không quay được. Không dùng chương trình ngoài (không ffmpeg, không `Process.spawn`) và không xuất chuỗi khung hình. Hàm lưu: `Dialog#save_video`. Đuôi file trong hộp lưu quyết định định dạng (`Dialog::resolve_format`, test ở `dev/test_formats.rb`).
- Ảnh xuất: png hoặc jpg, chọn như video.
- Thứ tự lắp: MỘT dãy chung cho mọi nhóm có hình học (nút có `number`), số trùng là cùng một bước; `Tree.plan` không còn chặn trùng (chỉ chặn giá trị sai và khóa không có), `Tree.suggest` nhận cây đã `Tree.number` và trả dãy chung từ dưới lên (`Z_TOLERANCE`, đơn vị của positions). Nhóm không có hình học không dùng thứ tự. Phát lắp ráp, video và ảnh theo bước dùng HẠNG BƯỚC (`stepOrders().indexOf(part.order)`), không dùng thứ hạng từng cấu kiện.
- Bảng thứ tự (`dialog.js`, mục "Bảng thứ tự lắp"): nguồn dữ liệu duy nhất là các ô nhập trong cây (`entries`); `currentModel()` dựng các bước từ đó, mọi thao tác (`stepOps`, bấm 3D `pickAt`, đề xuất) sửa mô hình bước rồi ghi lại bằng `commitModel` (đánh lại số 1..n liên tục, đẩy ảnh chụp vào `undoStack`). Thêm thao tác mới thì đi qua `commitModel`, không ghi trực tiếp vào ô. Thẻ "Chưa có thứ tự" nằm ngoài vùng cuộn (`#unassigned`) để luôn thả vào được. Nút Đảo thứ tự (`stepOps.reverse`) đảo `model.steps` rồi `commitModel`. Kéo thả là HTML5 drag and drop; luôn có nút tương đương (▲ ▼ Gộp lên Tách ✕ +) và ô nhập ở thẻ Cây phòng khi kéo thả không chạy trong SketchUp. Kiểm thử đọc `__debug().screen` / `ranks` / `steps`.
- Tách rời (`dialog.js`): vị trí mọi cụm luôn qua `explodedOffset` (khung 3D, ảnh xuất, video dùng chung). Hướng và khoảng cách riêng từng cụm lưu trong `explodeSettings` theo id, chỉ trong phiên mở hộp thoại; khoảng cách `null` là tự động.
- Tên file lấy đuôi bằng `File.extname` (không phân biệt hoa thường), không `basename(path, ".png")`.
- Mỗi renderer WebGL tạm của lần xuất ảnh / video phải trả bằng `releaseRenderer` (`dispose` + `forceContextLoss`); trình duyệt chỉ cho khoảng 16 context cùng lúc.
- Giao diện (`dialog.html`, `dialog.css`): theo `shared/HUONG_DAN_THEME.md`. Chỉ dùng token `--vgd-*` có trong `vgd-theme.css` (không có `--vgd-input`: nền ô nhập là biến cục bộ `--field`), nạp `vgd-theme/vgd-controls.css`, ô chọn / ô nhập / nút theo theme, không màu hex cứng; nút mặc định là nút phụ, nút chính (Lưu thứ tự) dùng `.primary`. Bố cục kiểu D5: lưới ba cột (`main.workspace`: cây trái, khung 3D giữa lớn nhất, thuộc tính và xuất phải) và dải timeline dưới cùng. Độ rộng cột và chiều cao timeline là biến `--w-left`, `--w-right`, `--h-tl`, người dùng kéo bằng `.splitter` / `.splitter-h` và được nhớ trong `vgd.diagram.sizes` (JS: `clampPanels`, `applyPanels`, giới hạn `PANEL_MIN` / `PANEL_MAX`, nhấp đúp về `PANEL_DEFAULT`). Cỡ mở mặc định 1040 × 780; cỡ tối thiểu 800 × 640 (`Dialog.show`). Dưới cỡ này bố cục vỡ, không hạ thêm. Không đặt tên hằng số của thanh chia trùng với hằng xuất (`SIZE_MIN` / `SIZE_MAX` là giới hạn kích thước video). Sửa bố cục thì chạy `dev/test_ui.cjs` (kiểm tra tràn trang, cột, thanh chia, token, theme sáng / tối).
- Mọi lần ghi model phải nằm trong `start_operation` / `commit_operation`, lỗi thì `abort_operation`.
- Không tải lại code khi đang ghi (`Dialog.busy?`).
- Sơ đồ chỉ gồm đối tượng đang thấy: `ModelIO.visible?` loại đối tượng ẩn, tag tắt và tag trong thư mục tag tắt, dùng chung cho cây (`raw_level`) và khung 3D (`Scene.collect`, kể cả mặt) để số nhãn khớp. Không ghi thuộc tính lên đối tượng bị khóa: `apply_orders` bỏ qua và trả số bản bỏ qua, `Dialog.save_message` báo.
- CSV (`Tree.csv_cell`): ô bắt đầu bằng `=`, `+`, `-`, `@`, tab hoặc CR được thêm dấu nháy đơn (Excel không hiểu là công thức).
- Kết quả kiểm thử trong SketchUp thật phải ghi là "chưa xác minh" cho đến khi có người thử trên SketchUp.
