# VGD Center 1.2.8

Bản đang thử: 1.2.8-beta.1, file cài `VGD_Center_v1.2.8-beta.1.rbz`, thay đổi ở [RELEASE_NOTES_v1.2.8.md](RELEASE_NOTES_v1.2.8.md). Bản đã phát hành gần nhất là 1.2.6; 1.2.7 chưa phát hành riêng, gộp vào 1.2.8.

**1.2.8-beta.1 (plugin tự cập nhật khi mở SketchUp).** Xem mục "Tự cập nhật khi mở SketchUp". Kiểm tra tự động: `ruby dev/test_auto_update.rb` và các test có sẵn; **chưa thử trong SketchUp thật**.

**1.2.7 (tab Góp ý, dán ảnh bằng Ctrl+V).** Thêm dán ảnh chụp bằng Ctrl+V vào form; nếu cài đè mà chưa mở lại SketchUp, form báo rõ cần mở lại hoặc Tải lại code.

**1.2.7-beta.3 (thêm tab Góp ý).** Tab "Góp ý" gửi báo lỗi, đề xuất kèm tối đa 3 ảnh chụp lên VGD Web (`/api/feedback`); VGD Web chưa sẵn sàng nên gửi sẽ báo lỗi kết nối cho tới khi có phía nhận. Chưa thử trong SketchUp thật.

**1.2.7-beta.2 (theme chung đầy đủ).** Dùng chuẩn điều khiển chung `vgd-theme/vgd-controls.css`: nút gạt "Tự động cập nhật VGD Center" (trang Cài đặt) đổi từ 34 × 19 sang 40 × 22 px theo chuẩn, dùng chung với nút gạt bật/tắt ở tab Quản lý (bỏ bản CSS riêng `.mgr-switch`); tùy chọn "Ghi đè" là nút gạt 40 × 22; ô chọn trong danh sách plugin là ô tick chuẩn 15 × 15; không hiện thanh cuộn dọc. Nền trắng của mã QR dùng token `--qr-paper` (mã QR luôn cần nền trắng). Cỡ chữ giữ nguyên. Chỉ đổi giao diện. Kiểm tra tự động: `ruby dev/test_center.rb` và các `dev/test_manager_*.rb`, `dev/test_guides.rb`, `ruby dev/test_reload.rb`, `node dev/test_ui_theme.cjs` (Chromium; có thử đột biến); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa gửi RBZ; không đổi `shared/vgd-center/`.

Trước đó, **1.2.7-beta.1 (khóa chuột phải và khóa bôi chữ).** Hộp thoại không còn hiện menu chuột phải mặc định của trình duyệt (Tải lại, Kiểm tra...); riêng trong ô nhập vẫn giữ Sao chép / Dán. Kéo chuột trái không còn bôi xanh chữ hay cả bảng (ô nhập vẫn chọn được chữ). Menu chuột phải riêng của plugin (nếu có) vẫn chạy. Thay đổi nằm ở theme chung (`vgd-theme/vgd-theme.css` và `vgd-theme.js`), không đổi tính năng khác. Vùng cần chép chữ bằng chuột thì thêm class `vgd-selectable`. Kiểm tra tự động: `node tests/test_theme_locks.cjs` (Chromium, từ gốc repo); **chưa thử trong SketchUp thật**. Bản thử, chưa phát hành, chưa đóng gói.

VGD Center quản lý các plugin VGD trong SketchUp. Danh mục hiển thị phiên bản mới nhất đã được chọn, bao gồm cả beta và alpha. Cài gói phát hành VGD Center 1.2.6 qua Extension Manager; RBZ không được lưu trong thư mục source này. Mở VGD Center bằng nút trên toolbar hoặc menu Extensions.

## Tính năng

- Kho plugin có nhãn stable, beta hoặc alpha cho từng plugin.
- Đọc phiên bản extension đang cài trong SketchUp (nhận cả plugin đăng ký tên khác catalog: Cabinet, Library, và BIM đăng ký là `VGD_BIM` từ 1.2.4).
- Tải RBZ, xác minh dung lượng và SHA-256 trước khi cài.
- Chỉ ghi đúng hai đường dẫn của từng plugin VGD (loader và thư mục cùng tên). Plugin có sẵn dùng danh sách trong mã nguồn; plugin mới theo quy tắc ở mục "Thêm plugin mới vào kho".
- Sao lưu file bị thay và khôi phục nếu SketchUp cài gói thất bại; từ 1.2.8 khôi phục được cả khi SketchUp tắt ngang lúc đang cài (lần mở sau).
- Nhắc lưu model và khởi động lại SketchUp sau khi cài hoặc cập nhật.
- Cài nhanh tất cả plugin VGD còn thiếu từ mục Tổng quan.
- Kiểm tra và tự cập nhật VGD Center từ bản stable đã phát hành; gói được xác minh bằng SHA-256.
- Gỡ từng plugin đã cài, kèm xác nhận và nhắc khởi động lại SketchUp.
- Mỗi thẻ plugin có nút **Hướng dẫn**; các trang HTML tiếng Việt, giao diện tối/sáng và nút in PDF. Từ 1.2.2, bấm nút sẽ tải trang mới nhất từ kho (`shared/vgd-center/guides/<id>.html`), kiểm tra rồi mở; không có mạng hoặc trang lỗi thì dùng bản đi kèm gói. Thêm hoặc sửa hướng dẫn không cần phát hành Center mới (xem "Hướng dẫn cho plugin").
- Từ 1.2.6: hướng dẫn tương tác (hoạt ảnh chạy trực tiếp trên giao diện Center) đặt trên GitHub Pages của kho. Trang **Tổng quan** có nút **Hướng dẫn** của Center; thẻ plugin mở trang tương tác nếu catalog có `guide_url`. Không có mạng hoặc trang lỗi thì mở trang hướng dẫn chữ như cũ.
- Tab **Quản lý** (từ 1.2.1, thay VGD Plugin Manager): bật/tắt plugin (có hiệu lực sau khi khởi động lại SketchUp; plugin vừa bật có nút **Nạp ngay** để dùng luôn mà không cần khởi động lại), bộ plugin, chuyển plugin giữa SketchUp 2022 và 2024 (từ 1.2.3 có ô tìm kiếm theo tên, hai tab Bật/tắt và Chuyển plugin cùng bố cục), xuất gói .rbz tổng (chỉ chứa file của plugin, không thêm tệp nào khác), cho mọi plugin trong thư mục Plugins. Chuyển plugin (từ 1.2.4) không chép dở: đích đã có plugin mà không tick Ghi đè thì bỏ qua cả loader lẫn thư mục; sau khi chép so lại từng file với bản gốc và báo plugin nào thiếu hoặc sai dung lượng; cảnh báo plugin có file mã hóa (.rbe), RubyEncoder hoặc thư viện nhị phân (.so/.dll) vì thường gắn với bản Ruby nên cần cài lại bản dành cho SketchUp đích; chuyển thành công không tạo file nhật ký (`manager.log` chỉ ghi khi có lỗi). Có tiếng Anh đầy đủ. VGD Center không bao giờ bị tắt hay chuyển. Plugin đã tắt và bộ plugin nằm trong `Plugins/VGD_Center/data`; dữ liệu cũ của Plugin Manager được tự chuyển sang đây. Mã nằm trong `VGD_Center/manager/`.
- Từ 1.2.3: bấm logo ở thanh đầu để mở trang web VGD (`WEBSITE_URL` trong `main.rb`); khung Center cao bằng cửa sổ, thanh bên và mã QR đứng yên khi chuyển trang.
- Tự cập nhật các plugin VGD đã cài khi mở SketchUp (từ 1.2.8), có công tắc riêng trong Cài đặt.
- Chọn ngôn ngữ giao diện và bật/tắt tự động cập nhật VGD Center khi khởi động SketchUp.
- Xem thời điểm kiểm tra cập nhật Center gần nhất.
- Giao diện tối mặc định, có thể chuyển sang sáng.

Catalog hiển thị các phiên bản VGD hiện hành; bản beta và alpha được ghi nhãn rõ để người dùng nhận biết.

## Cài đặt

1. Trong SketchUp, mở Extension Manager.
2. Chọn Install Extension và chọn file RBZ.
3. Mở VGD Center từ toolbar hoặc menu Extensions.
4. Chọn plugin cần cài hoặc cập nhật và xem nhãn kênh phát hành trên thẻ plugin.
5. Dùng **Cài tất cả** trong mục Tổng quan nếu muốn cài các plugin còn thiếu; các plugin đã cài có nút cập nhật và gỡ trong Kho plugin.
6. Kiểm tra hoặc cài bản cập nhật VGD Center trong mục Cài đặt.
7. Lưu model và khởi động lại SketchUp khi Center báo hoàn tất.
8. Mở hướng dẫn riêng của plugin bằng nút **Hướng dẫn** trên thẻ trong Kho plugin.

## Mã nguồn và phát hành

Thư mục này chứa mã nguồn và tài nguyên VGD Center, không kèm RBZ hoặc source ZIP tạo sẵn. Ghi chú phát hành được giữ trong các file RELEASE_NOTES_v*.md. Đóng gói bằng `python plugins/VGD_Center/dev/package.py <phiên bản>` (từ thư mục gốc repo; nhận cả bản thử `x.y.z-beta.N`). Test (chạy từ thư mục `plugins/VGD_Center`, dùng stub SketchUp trong `dev/stub`): `ruby dev/test_center.rb` (catalog, cài/gỡ), `ruby dev/test_auto_update.rb` (tự cập nhật, cài dở, khôi phục), `ruby dev/test_manager_toggle.rb`, `ruby dev/test_manager_linker.rb`, `ruby dev/test_manager_dialog.rb`, `ruby dev/test_manager_bundle.rb`, `ruby dev/test_manager_i18n.rb` (tab Quản lý, gồm tiếng Anh), `ruby dev/test_manager_load.rb` (nút Nạp ngay), `ruby dev/test_guides.rb` (tải trang hướng dẫn).

## Tự cập nhật khi mở SketchUp

Khoảng 6 giây sau khi SketchUp mở, Center chạy ngầm:

1. Trả về bản cũ nếu lần trước SketchUp tắt giữa lúc đang cài.
2. Tải thông tin bản mới của Center và danh mục plugin. Không có mạng thì thôi, không báo; không dùng danh mục đi kèm gói để tự cài.
3. Cài lần lượt Center rồi các plugin có bản mới hơn, qua cùng các bước kiểm dung lượng, SHA-256, đường dẫn và sao lưu như nút Cập nhật.
4. Báo một lần: plugin nào đã cập nhật, plugin nào chưa, và nhắc lưu model rồi mở lại SketchUp.

Quy tắc:

- Chỉ cập nhật plugin đã cài và đang bật. Bỏ qua plugin đã tắt ở tab Quản lý hoặc bỏ tick trong Extension Manager.
- Không hạ bản. Danh mục ghi bản beta hay alpha thì chỉ tự cài cho máy đang dùng beta hay alpha của plugin đó.
- Người dùng tự lùi về bản cũ thì Center không kéo lên lại đúng bản đó, chỉ cập nhật khi có bản mới hơn nữa.
- Lỗi mạng thì lần mở sau thử lại. Gói sai hoặc cài lỗi thì báo ở lần đầu, tối đa 3 lần rồi thôi; nút Cập nhật trong Kho plugin vẫn dùng được.
- Center đang bận việc người dùng bấm thì chờ rồi thử lại, tối đa 5 lần, mỗi lần cách 1 phút. Tải đứng quá 1 phút thì bỏ.
- Nhiều cửa sổ SketchUp cùng mở: chỉ một cửa sổ cài, cửa sổ khác bỏ qua.

Tắt ở **Cài đặt → Tự động cập nhật plugin VGD** (công tắc Center riêng). Chưa từng đụng công tắc này thì nó theo công tắc của Center.

Sổ ghi nằm trong `Plugins/vgd_center/data`: `installs.json`, `install.lock`, và trong lúc cài có thêm `installing_<id>.json`, `backup_<mã>/`.

## Thêm plugin mới vào kho

Từ 1.2.0, plugin mới không cần cập nhật Center. Cần: (1) GitHub Release có file `.rbz`; (2) một mục trong `shared/vgd-center/catalog.json` với `id` dạng `ten_plugin`, `extension_name` bắt đầu bằng `VGD `, `allowed_paths` gồm đúng hai đường dẫn `["VGD_Ten.rb", "VGD_Ten/"]` (hoặc `vgd_ten.rb`), cùng URL, dung lượng và SHA-256 của file. Đường dẫn không được trùng plugin khác. Mục tùy chọn `uninstall_note` hiện ghi chú khi gỡ. Plugin mới dùng icon hộp mặc định; muốn icon riêng thì cần cập nhật Center. Trang hướng dẫn thì không cần: xem mục bên dưới.

## Hướng dẫn cho plugin

Từ 1.2.2, trang hướng dẫn không cần phát hành Center mới:

1. Viết trang `shared/vgd-center/guides/<id>.html` (id trùng `id` trong catalog), theo kiểu các trang có sẵn: HTML tĩnh, dùng `../vgd-theme/vgd-theme.css` và `../icon.svg`.
2. Với plugin chưa có trang trong gói Center, thêm `"guide": true` vào mục catalog để hiện nút **Hướng dẫn**.
3. Chép đúng nội dung sang `plugins/VGD_Center/VGD_Center/guides/` (bản đi kèm gói, dùng khi không có mạng; `package.py` tự chép khi đóng gói và `dev/test_guides.rb` kiểm tra hai nơi giống nhau).
4. Đưa lên `main`: người dùng thấy bản mới ngay lần bấm Hướng dẫn kế tiếp.

Trang phải là tài liệu tĩnh: không `<script>`, khung nhúng, form, `<base>`, `meta refresh`, tài nguyên hay liên kết ra ngoài (`http:`, `//`, `javascript:`, `data:`); liên kết chỉ tới trang `.html` khác trong thư mục guides hoặc `#mục`; dung lượng 200 byte đến 300 KB. Trang không đạt bị bỏ qua và Center dùng bản đang có.

Hướng dẫn tương tác (từ 1.2.6): thêm `"guide_url": "https://vuongpentax.github.io/VGD_Plugins/guides/<id>/"` vào mục catalog (tùy chọn `?bai=<số>` ở cuối). Chỉ nhận đúng địa chỉ này (https, đúng tên miền, đúng thư mục `guides/<id>/` của chính plugin), địa chỉ khác bị bỏ qua. Trang nằm trong `tools/video-huong-dan/guides/<id>/` và được đăng bằng workflow GitHub Pages (xem `tools/video-huong-dan/HUONG-DAN.md`). Center kiểm tra trang còn tải được rồi mở trong cửa sổ hướng dẫn không có callback Ruby, nên mã trên trang không điều khiển được SketchUp; mất mạng, lỗi hoặc quá `GUIDE_TIMEOUT` thì quay về trang hướng dẫn chữ. Thêm hướng dẫn tương tác cho plugin mới không cần phát hành Center mới. Quy tắc kiểm tra trang hướng dẫn chữ ở trên không đổi.

## Tải lại code

Menu **Extensions → VGD → VGD Center → Tải lại code** nạp lại mã sau khi cài đè bản mới mà không cần mở lại SketchUp (không cho tải lại khi đang tải hoặc cài plugin; lỗi file thì giữ bản đang chạy). Menu và toolbar mới chỉ có tác dụng sau khi mở lại SketchUp. Kiểm tra: `ruby dev/test_reload.rb` (chạy từ `plugins/VGD_Center`, bằng giả lập SketchUp).
