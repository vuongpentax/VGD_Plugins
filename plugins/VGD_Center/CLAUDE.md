# VGD Center

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Center. Namespace: `VGD::Center`.
- Loader: `vgd_center.rb` (nạp `vgd_center/main`). Mã chạy ở `vgd_center/` trong thư mục plugin.
- Phiên bản: `VERSION` trong `vgd_center/main.rb`, khớp `extension.version` trong `vgd_center.rb`. Đóng gói cần có `RELEASE_NOTES_v<phiên bản>.md`.
- SketchUp tối thiểu: 2022 (Ruby 2.7).
- Dữ liệu trong `Plugins/vgd_center/data`: tab Quản lý (`disabled/`, `sets.json`), sổ cài đặt (`installs.json`, `install.lock`, `installing_<id>.json`, `backup_*/`).

## Cấu trúc

- `vgd_center/`: `main.rb`, `auto_update.rb` (tự cập nhật lúc mở SketchUp), `install_state.rb` (khóa, nhật ký cài, khôi phục), `dialog.html`, `manager/` (tab Quản lý: Ruby, JS, CSS), `guides/`, `assets/`, `vgd-theme/`, bản catalog và `center-update.json` đi kèm gói.
- `dev/`: `package.py`, các file `test_*.rb`, `stub/` (giả lập SketchUp).
- Ngoài plugin: `shared/vgd-center/catalog.json`, `center-update.json` và `guides/` là bản Center đọc qua URL raw trên nhánh `main`; `shared/VGD_CENTER_ARCHITECTURE.md` mô tả luồng phát hành và quy tắc.

## Kiểm thử

- Tải lại code: `ruby dev/test_reload.rb` (chạy từ `plugins/VGD_Center`; giả lập SketchUp, kiểm tra mục menu, không nhân đôi giao diện, lỗi file giữ bản đang chạy).
- Chạy từ `plugins/VGD_Center`: `ruby dev/test_center.rb`, `ruby dev/test_auto_update.rb`, `ruby dev/test_manager_toggle.rb`, `ruby dev/test_manager_linker.rb`, `ruby dev/test_manager_dialog.rb`, `ruby dev/test_manager_bundle.rb`, `ruby dev/test_manager_i18n.rb`, `ruby dev/test_manager_load.rb`, `ruby dev/test_guides.rb`, `ruby dev/test_feedback.rb` (hòm thư góp ý, hợp đồng API trong `shared/VGD_CENTER_ARCHITECTURE.md`).
- Giao diện: `node dev/test_ui_theme.cjs` (cần Playwright; `VGD_PLAYWRIGHT_MODULE` nếu không cài local). GitHub tự chạy tất cả: `.github/workflows/vgd-center-tests.yml` (Ruby 2.7 và 3.3 trên Windows).
- Test dùng giả lập SketchUp trong `dev/stub`. Dời file plugin thật, hộp thoại và hộp chọn file chưa được xác minh trong SketchUp thật.

## Đóng gói

- Từ gốc repo: `python plugins/VGD_Center/dev/package.py <phiên bản>` (nhận cả bản thử `x.y.z-beta.N`, dùng chung `RELEASE_NOTES_vx.y.z.md`). Script chép `catalog.json` và `center-update.json` từ `shared/vgd-center/` vào gói rồi kiểm tra.
- Phát hành là việc riêng, chỉ làm khi được yêu cầu: GitHub Release, rồi cập nhật `shared/vgd-center/center-update.json`. Sửa các file trong `shared/vgd-center/` trên `main` có hiệu lực ngay với người dùng.

## Tài liệu đọc trước khi sửa

- `README.md` và `shared/VGD_CENTER_ARCHITECTURE.md`.

## Quy tắc riêng

- Plugin mới vào kho không cần sửa Center nếu mục catalog đạt quy tắc trong `shared/VGD_CENTER_ARCHITECTURE.md` (id, tên extension bắt đầu bằng `VGD `, đúng hai đường dẫn). Không nới quy tắc này mà không được yêu cầu.
- Tự cập nhật (`auto_update.rb`): chỉ plugin đã cài và đang bật, chỉ theo danh mục vừa tải được, không hạ bản, beta chỉ cho máy đang dùng beta. Không tự cài plugin mới, không nới các điều này mà không được yêu cầu. Quy tắc đầy đủ trong `README.md`.
- Mọi lần cài đi qua `install_verified_package`: khóa giữa các cửa sổ SketchUp, sao lưu và nhật ký trong `data/` trước khi gọi `install_from_archive`. Không chuyển bản sao lưu ra thư mục tạm: SketchUp tắt ngang thì cần nó để khôi phục. Sổ này là file, không dùng `Sketchup.write_default` vì mỗi cửa sổ SketchUp giữ bản riêng trong bộ nhớ.
- Khối `UI.start_timer` có thể mở hộp thoại thì dùng `run_once_after`: SketchUp gọi lại khối hẹn giờ khi hộp thoại trong đó còn mở.
- Tab Quản lý dời file thật của mọi plugin. `VGD_Center` và `VGD_PluginManager` luôn được bảo vệ (không hiện, không tắt được); tên `VGD_PluginManager` cũng bị giữ chỗ trong catalog. Không làm yếu các bảo vệ này.
- Nạp ngay chỉ nạp plugin chưa chạy trong phiên (xem `Toggle.already_running?`). Không nạp lại plugin đã chạy: sẽ nhân đôi menu, toolbar, observer. Không thay `Sketchup.require` bằng `load`.
- Trang hướng dẫn tải từ kho phải qua `valid_guide_html?` trước khi ghi; không nới kiểm tra này (script, khung nhúng, tài nguyên và liên kết ra ngoài). Bản gốc hướng dẫn ở `shared/vgd-center/guides/`, bản trong `vgd_center/guides/` phải giống hệt (test kiểm tra).
- Plugin đăng ký tên extension khác `extension_name` trong catalog (Cabinet, Library, BIM) được nhận qua nhánh `case` trong `find_installed_extension`. Đổi `extension_name` của plugin có sẵn trong catalog làm các Center cũ loại mục đó khỏi Kho (so khớp đúng tên trong `PLUGIN_LAYOUTS`), nên chỉ đổi khi phát hành bản plugin mới và sau khi Center nhận tên mới đã được phát hành.
- Cấu trúc gói và tên extension cũ của `dim`, `cabinet`, `bim` (thư mục `VGD_Dim/`, `VGD_Cabinet/`, tên `VGD_BIM`) còn được chấp nhận qua `LEGACY_LAYOUTS` trong `main.rb`, để catalog trên `main` chưa đổi vẫn hợp lệ cho tới khi các bản mới được phát hành. Center 1.2.4 trở về trước so khớp đường dẫn trong gói theo đúng hoa thường nên không tự cập nhật lên Center có thư mục chữ thường: phải cài tay một lần.
- Chuyển plugin phải chép trọn một plugin (loader và thư mục cùng lúc), kiểm tra lại từng file sau khi chép (`verify_copy`) và chỉ ghi `manager.log` khi có lỗi (chuyển thành công không ghi gì). Không quay lại cách bỏ qua riêng từng mục.
- Hộp thoại dùng `STYLE_DIALOG` như các plugin VGD khác (kiểu cửa sổ độc lập từng bị chìm sau SketchUp).
- Chữ giao diện mới phải có cả tiếng Việt và tiếng Anh: bảng `englishText` trong `dialog.html`, bảng `I18N` trong `manager/manager.js`, `manager/text.rb` cho thông báo từ Ruby của tab đó, và `AutoUpdate::TEXT` cho thông báo tự cập nhật. `dev/test_manager_i18n.rb` kiểm tra đủ cặp.
- Hướng dẫn tương tác chạy script chỉ được mở qua `web_guide_url` (đúng tên miền Pages của kho, thư mục `guides/<id>/` của chính plugin) bằng `set_url` trong cửa sổ không đăng ký `add_action_callback` nào. Không nới `valid_guide_html?` cho trang chữ, không thêm callback Ruby vào cửa sổ trang tương tác, không mở địa chỉ khác tên miền; quy tắc đầy đủ trong `shared/VGD_CENTER_ARCHITECTURE.md`.
- Giao diện dùng bộ theme chung `vgd_center/vgd-theme/` (bản sao do `tools/sync_vgd_theme.py` chép, không sửa tay): `<body class="vgd-ui">`; nút bật/tắt là `<button class="vgd-switch" role="switch" aria-checked>` (đổi `aria-checked`, không dùng class `on`), tùy chọn checkbox là `class="vgd-switch-input"`, ô chọn trong danh sách là `class="vgd-checkbox"`. `dev/test_ui_theme.cjs` kiểm cỡ nút gạt, thanh cuộn và mã màu cứng (chỉ cho phép các token riêng theo theme).
