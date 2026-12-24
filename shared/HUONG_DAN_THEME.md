# Hướng dẫn theme VGD cho các plugin

Gói này gồm: quy tắc thiết kế, bộ theme dùng chung (`shared/vgd-theme/`), quy tắc icon, và công cụ đồng bộ (`tools/sync_vgd_theme.py`). Nguồn gốc là repo `vuongpentax/VGD_Plugins`, thư mục `shared/` và `tools/`.

## 1. Nguyên tắc chung

- **Một nguồn duy nhất:** sửa theme ở `shared/vgd-theme/`, không sửa bản copy trong từng plugin.
- **Mỗi plugin giữ một bản copy** trong thư mục dialog của nó, vì plugin phải chạy được khi không có repo.
- **Lần đầu mở:** theo chế độ sáng/tối của Windows.
- **Người dùng bấm nút:** lựa chọn được lưu theo key riêng của plugin và giữ cho lần mở sau.
- **Nút đổi theme:** một ký hiệu, không chữ. Hiện `☾` khi đang sáng (bấm để sang tối), `☀` khi đang tối (bấm để sang sáng).

## 2. Bảng màu (token)

Tên token và giá trị khớp với `vgd-theme.css`.

| Token | Tối (mặc định) | Sáng | Dùng cho |
|---|---|---|---|
| `--vgd-bg` | `#121212` | `#F7F7F5` | Nền cửa sổ |
| `--vgd-surface` | `#1E1E1E` | `#FFFFFF` | Thẻ, panel, điều hướng |
| `--vgd-elevated` | `#2B2B2B` | `#F0EEE9` | Header, nút nổi |
| `--vgd-border` | `#3A3A3A` | `#E5E5E5` | Viền, đường chia |
| `--vgd-text` | `#E2E8F0` | `#222222` | Chữ chính |
| `--vgd-muted` | `#A7B0BD` | `#6F6F6F` | Nhãn, chú thích |
| `--vgd-accent` | `#B48963` | `#B48963` | Màu nhấn, nút chính |
| `--vgd-accent-strong` | `#C8A98A` | `#8E6B4C` | Chữ nhấn, hover |
| `--vgd-tint` | `#372C24` | `#F3ECE5` | Vùng đang chọn |
| `--vgd-danger` | `#E79C91` | `#A73D36` | Xóa, lỗi |
| `--vgd-success` | `#A8C69D` | `#507247` | Thành công |
| `--vgd-on-accent` | `#121212` | `#FFFFFF` | Chữ trên nền nhấn |

Quy tắc dùng: nút chính dùng màu nhấn; nút phụ dùng nền trung tính và viền; nút xóa dùng màu `danger` và không được giống nút chính. Viền focus 2 px màu nhấn.

## 3. Cách áp vào một dialog

1. Chạy `python tools/sync_vgd_theme.py` từ thư mục gốc repo. Lệnh này copy `vgd-theme/` vào các plugin đã khai báo trong `TARGETS`.
2. Trong file HTML, thêm **trước** CSS riêng và JS riêng:
   ```html
   <link rel="stylesheet" href="vgd-theme/vgd-theme.css">
   <script src="vgd-theme/vgd-theme.js"></script>
   ```
3. Thêm `class="vgd-ui"` vào `<body>`.
4. Đặt nút đổi theme (rỗng, JS sẽ điền ký hiệu):
   ```html
   <button class="vgd-theme-btn" id="theme" type="button" aria-pressed="false"></button>
   ```
5. Sau khi DOM sẵn sàng, gọi:
   ```js
   VGDTheme.start({ key: 'vgd.<plugin>.theme', button: document.getElementById('theme') });
   ```
   `VGDTheme.current()` trả về `'dark'` hoặc `'light'` nếu cần biết theme đang dùng. Sự kiện `vgdtheme` được gửi mỗi lần đổi.
6. Thay mọi màu cứng bằng `var(--vgd-…)`. Không để màu hex trong CSS riêng của plugin.
7. Kiểm tra cả hai theme ở kích thước cửa sổ SketchUp thường dùng.

**Plugin dùng `set_html` (không có file HTML trên đĩa, ví dụ VGD Cabinet):** `<link>` và `<script src>` không tìm được file. Cách làm: vẫn để bản sao `vgd-theme/` trong thư mục mã (đã khai báo trong `TARGETS`, nên `--check` kiểm được), đặt placeholder `#{vgd_theme_css}`, `#{vgd_controls_css}`, `#{vgd_theme_js}` trong mẫu HTML và để bộ dựng HTML nhúng nội dung file vào lúc mở hộp thoại; phông `url("fonts/...")` đổi thành `data:font/woff2;base64,...`. Mẫu: `plugins/VGD_Cabinet/runtime/vgd_cabinet/ui_renderer.rb`. Mọi file `vgd-theme/` cần dùng phải có trong danh sách đóng gói và cài đặt của plugin.

Kit đã cung cấp sẵn: `color-scheme`, font Manrope (bundle sẵn, không cần mạng), cỡ chữ 13 px cho nội dung, 18 px cho tiêu đề dialog (`h1`), 15 px cho tiêu đề mục (`h2`).

## 4. Hiện trạng các plugin

Mọi plugin có giao diện đều dùng bộ theme chung (`vgd-theme.css`, `vgd-controls.css`, `vgd-theme.js`; 14 bản sao do `tools/sync_vgd_theme.py` chép) và `<body class="vgd-ui">`.

| Plugin | File dialog | Key lưu theme |
|---|---|---|
| VGD Dim | `runtime/vgd_dim/dialog.html` | `vgd.dim.theme` |
| VGD Claude Chat | `runtime/vgd_claude_chat/ui/index.html` | `vgd.claude_chat.theme` |
| VGD Cabinet | `runtime/vgd_cabinet/VGD_Cabinet_UI.html` (nhúng bằng `ui_renderer.rb`) | `vgd_cabinet_theme` |
| VGD Cabinet Draw | `runtime/vgd_cabinet_draw/dialog.html` | `vgd.cabinet_draw.theme` |
| VGD Center | `vgd_center/dialog.html` | `vgd-center-theme` |
| VGD Scenes | `runtime/vgd_scenes/dialog.html` | `VGD.Scenes.Theme` |
| VGD Library | `runtime/vgd_library/dialog.html`, `seamless.html` | `VGD.Library.Theme` |
| VGD Image Importer | `runtime/vgd_image_importer/dialog.html` | `vgd.image_importer.theme` |
| VGD BIM | `runtime/vgd_bim/html/index.html`, `rename.html` | `VGD_BIM_theme` |
| VGD Reference | `runtime/vgd_reference/ui/web/index.html` | `vgd.reference.theme` |
| VGD Package | `vgd_package/ui/dialog.html` | `vgd-package-theme` |
| VGD Structure | `runtime/vgd_structure/html/index.html` | `vgd.structure.theme` |
| VGD Diagram | `runtime/vgd_diagram/ui/dialog.html` | `vgd.diagram.theme` |
| VGD Transform | `runtime/vgd_transform/html/index.html` | `vgd.transform.theme` |

**Quy tắc về key (đã chốt):**
- Plugin đang có: giữ nguyên key cũ, không đổi tên. Đổi tên sẽ làm người dùng mất lựa chọn đã lưu: họ mở lại sẽ thấy theme mặc định của Windows.
- Plugin mới hoặc làm lại từ đầu: dùng `vgd.<tên_plugin>.theme`, ví dụ `vgd.cabinet_draw.theme`.

## 5. Màu hex còn lại (đã chấp nhận)

Đã chuyển mọi plugin sang token `--vgd-*` và chuẩn điều khiển (mục 9). Mã hex chỉ còn ở các chỗ sau, đều có chủ đích:

- **Token riêng theo từng theme** (ba khối: sáng, `[data-theme=dark]`, và `@media (prefers-color-scheme: dark)` cho `:root:not([data-theme=light])`): Dim (`--vgd-tile`, `--vgd-input`, logo), Center, Cabinet (logo, nền nút xóa), Reference (`--hover`, `--selected`, `--thumb`).
- **Màu chức năng cố định**: giấy trắng của QR (Center), giấy xem trước (Scenes, `--vgd-paper`).
- **Màu bản vẽ của VGD Structure**: khối `:root` đầu `style.css` (`--st-*`, khớp bộ tag mẫu của VGD BIM, không đổi theo theme); CSS dùng `var(--st-...)`, JS đọc bằng `getComputedStyle`, không viết hex trong JS vẽ.
- **Dữ liệu, không phải màu giao diện**: màu mặc định của lớp tường / hoàn thiện (Structure `app.js`) và màu mặc định tag (BIM, ô `<input type=color>` cần `#rrggbb`); bảng màu kiểu xuất hình `PALETTES`, màu ô chọn màu và mẫu thử bộ mã hóa video của Diagram.
- Bóng đổ và lớp phủ mờ dạng `#0004` (độ trong suốt cố định), nền caro `#8883` của BIM.

Test từng plugin kiểm các điều trên (`dev/test_ui*.cjs`, `dev/test_theme.cjs` của Cabinet). Kiểm tra nhanh: `grep -rlE "#[0-9A-Fa-f]{6}\b" plugins --include=*.css --include=*.html --include=*.js` rồi loại `node_modules`, `outputs`, `graphify-out`, `reference`, `vgd-theme/` và các file thử `dev/preview*.html`.

## 6. Quyết định đã chốt và việc còn mở

1. **Màu nhấn: `#B48963`** cho cả UI và icon. Tài liệu icon và file preview đã đổi sang `#B48963`. Icon đang nằm trong plugin vẫn dùng `#A67C58`, chưa đổi, cần duyệt riêng từng plugin.
2. **Danh sách plugin trong tài liệu thiết kế:** để bổ sung sau. Hiện chưa ghi Cabinet Draw, Center, Package, Reference.
3. **Key lưu theme:** giữ nguyên key của các plugin đang có, không đổi tên. Plugin mới dùng chuẩn `vgd.<tên_plugin>.theme`.

## 7. Trước khi phát hành

- `python tools/sync_vgd_theme.py --check` phải báo đủ số bản copy khớp (hiện là 14/14).
- Mở dialog trong SketchUp ở cả hai theme. Ghi rõ đã thử thủ công hay chưa, và chưa thử thì không được ghi là đã thử.
- Kiểm tra icon ở cỡ thật trên toolbar (xem `VGD_ICON_SYSTEM_RULES.md`).

## 8. Icon (tóm tắt)

- SVG `viewBox="0 0 24 24"`, nét khoảng 1.8 px, đầu nét và góc nối bo tròn.
- Nét chính: `#292B2D` khi nền sáng, `#F1EDE6` khi nền tối. Điểm nhấn `#B48963` ở cả hai nền (quyết định 1).
- Icon đã có trong plugin (ví dụ Library, Scenes, Dim, Reference) vẫn dùng `#A67C58`. Đổi các icon này là việc riêng, làm từng plugin.
- Không nền, không khung trang trí. Nhận ra được ở 16–24 px.
- Chỉ đưa vào plugin sau khi đã duyệt trong `VGD_ICON_SYSTEM_PREVIEW.html`.

## 9. Chuẩn điều khiển và hiệu ứng (nút gạt, thanh cuộn, ngăn trượt)

Rút ra từ VGD_BIM (bản 1.1.0-beta.19) và tab Quản lý của VGD Center. Mã dùng chung là `shared/vgd-theme/vgd-controls.css`, xem mẫu chạy được ở `shared/vgd-ui/vgd-controls-preview.html`. Khi sửa hoặc làm mới dialog của một plugin, áp theo chuẩn này; không tự đặt số đo khác.

File CSS nằm trong bộ theme nên `python tools/sync_vgd_theme.py` đã chép nó vào `vgd-theme/` của mọi plugin trong `TARGETS` (không sửa bản copy). Plugin nào dùng thì thêm sau `vgd-theme.css`: `<link rel="stylesheet" href="vgd-theme/vgd-controls.css">` và để `<body class="vgd-ui">`. Nếu plugin có danh sách file đóng gói riêng (ví dụ VGD Dim `dev/package.py`), thêm `vgd-theme/vgd-controls.css` vào danh sách đó khi bắt đầu dùng. Plugin chưa dùng thì file chỉ nằm trong source, không ảnh hưởng giao diện.

**Nút gạt** (`.vgd-switch`, `<button role="switch" aria-checked>`):
- Cỡ cố định **40 x 22 px**, bo 11 px, viền 1 px. Đầu gạt **16 x 16 px**, cách mép 2 px, gạt sang `left: 20px`.
- Tắt: nền `--vgd-elevated`, đầu gạt `--vgd-muted`. Bật: nền và viền `--vgd-accent`, đầu gạt `--vgd-on-accent`.
- Chữ nhãn 12 px (gọn: 11 px), màu muted khi tắt, màu chữ chính khi bật; bấm vào chữ cũng gạt. Có `aria-label`, viền focus 2 px.
- Dùng nút gạt cho tuỳ chọn bật / tắt có hiệu lực ngay. Danh sách chọn nhiều mục dùng **ô tick** (`.vgd-checkbox`, 15 x 15 px).
- Tuỳ chọn vẫn là `<input type="checkbox">` (để giữ `id`, `checked`, `change`) thì dùng **`.vgd-switch-input`**: cùng cỡ 40 x 22 và cùng hiệu ứng như `.vgd-switch`, không cần JS đổi `aria-checked`.

**Thanh cuộn:**
- **Không hiện thanh cuộn dọc ở bất kỳ đâu** (khung chính, bảng, danh sách, bảng thả xuống). Người dùng vẫn cuộn bằng con lăn chuột; thanh dọc dễ bị lăn nhầm và làm giao diện rối.
- Chỉ giữ **thanh cuộn ngang mảnh 10 px** ở bảng nhiều cột, để trượt xem.
- Làm bằng `::-webkit-scrollbar { width: 0; height: 10px }`. **Không** đặt `scrollbar-width` hoặc `scrollbar-gutter` trên các phần tử đó vì trình duyệt sẽ bỏ qua `::-webkit-scrollbar`.
- Playwright mặc định chạy với `--hide-scrollbars` nên không đo được thanh cuộn; test phải khởi động với `ignoreDefaultArgs: ['--hide-scrollbars']`.

**Hiệu ứng:**
- Thời lượng: ô tick và đổi chỗ trong danh sách 150 ms, nút gạt 180 ms (`cubic-bezier(.4,0,.2,1)`), ngăn / bảng trượt 220 ms (`ease`). Biến: `--vgd-dur-check`, `--vgd-dur-switch`, `--vgd-dur-panel`, `--vgd-ease`.
- Hiệu ứng chỉ chạy khi **đổi trạng thái trên cùng một phần tử**. Nếu đoạn mã dựng lại phần tử (xoá rồi tạo mới) sau mỗi lần bấm thì hiệu ứng bị cắt. Khi trạng thái đến từ Ruby, cập nhật `aria-checked` tại chỗ thay vì vẽ lại cả khối.
- **Ngăn trượt (drawer)** (`.vgd-split` / `.vgd-drawer`): mở ra thì **đẩy** nội dung sang bên, không đè lên, để cột đầu của bảng không bị che. Mở bằng cách thêm class `open` sau hai `requestAnimationFrame` lồng nhau (để width 0 được vẽ trước); đóng bằng cách bỏ `open`, rồi dọn nội dung sau 220 ms.
- **Kéo đổi chỗ trong danh sách:** dùng kéo thả HTML5, đổi chỗ trực tiếp khi kéo và làm các mục khác trượt bằng kỹ thuật FLIP (ghi vị trí cũ, đổi DOM, đặt `translateY` chênh lệch rồi cho về 0 bằng `transition: transform 150ms ease`). Chốt thứ tự khi thả (`dragend`). Mẫu đầy đủ trong `vgd-controls-preview.html`.
- Tôn trọng `prefers-reduced-motion: reduce`: tắt toàn bộ hiệu ứng (đã có trong CSS).
- Chỉ dùng hiệu ứng để giải thích thay đổi (bật / tắt, đổi chỗ, mở ngăn). Không thêm hiệu ứng trang trí.

**Kiểm tra:** đo hiệu ứng giữa chừng (ví dụ đọc `left` của đầu gạt sau 60 ms phải nằm giữa 2 và 20 px) và thử phá code để chắc test báo lỗi đúng. Phần chưa kiểm trong HtmlDialog thật (độ mượt, kéo thả HTML5 trong SketchUp) phải ghi là chưa xác minh.

## 10. Khóa chuột phải và khóa bôi chữ (mọi hộp thoại)

Hộp thoại không có chức năng cho chuột phải mặc định của trình duyệt và cho việc kéo chuột trái bôi xanh chữ, nên theme chung khóa cả hai (đã chốt với chủ dự án):

- **Chuột phải:** `vgd-theme/vgd-theme.js` chặn `contextmenu` ở cấp tài liệu. Trong ô nhập (`input`, `textarea`, vùng `contenteditable`) vẫn giữ menu Sao chép / Dán. Plugin có menu chuột phải riêng thì tự xử lý ở phần tử của nó (gọi `preventDefault` rồi hiện menu); khóa chung không ngăn việc đó.
- **Bôi chữ:** `vgd-theme/vgd-theme.css` đặt `user-select: none` cho `body`; `input`, `textarea`, `select`, `[contenteditable="true"]` và class **`.vgd-selectable`** vẫn chọn được chữ. Vùng người dùng cần chép chữ (nhật ký, thông báo lỗi) thì thêm class `vgd-selectable`. Chỉ dùng selector loại cho khóa chung để quy tắc riêng của plugin (class, id) luôn thắng khi cần mở lại việc chọn chữ.
- **Không sửa tay trong từng plugin:** sửa ở `shared/vgd-theme`, rồi `python tools/sync_vgd_theme.py` và `python tools/sync_vgd_theme.py --check`.
- **Kiểm tra:** `node tests/test_theme_locks.cjs` từ gốc repo (Chromium, mở từng hộp thoại bằng `file://`). Chỉ kiểm hành vi của trang, không thay cho thử trong SketchUp thật. Ô nhập tạo động sau khi tải trang chưa được kiểm.
- **Ngoại lệ:** không còn. Plugin không được tự chặn `contextmenu` toàn trang bằng mã riêng (sẽ chặn cả ô nhập); chỉ gắn handler ở phần tử có menu riêng.
