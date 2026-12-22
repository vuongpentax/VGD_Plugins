# VGD Cabinet 4.5.6

**4.5.6 (icon theo bộ chung nét 1,0).** Đồng bộ icon Dựng tủ với bộ icon chung `shared/VGD_ICON_SYSTEM_PREVIEW.html`: nét 1,0, màu nhấn `#B48963` (thay `#A67C58` cũ), cỡ và canh giữa chuẩn. Chỉ đổi hình icon, không đổi tính năng hay cách dùng. Cần mở lại SketchUp để icon thanh công cụ hiện bản mới.

Bản 4.5.5 chưa đổi tính năng dựng tủ. **beta.1:** đổi tên thư mục trong repository (`cabinet_work/` thành `runtime/`, `cabinet_dev/` thành `dev/`). **beta.2:** giao diện theo bộ theme chung của VGD (phông Manrope, theo giờ Windows lần đầu mở, nút gạt 40 × 22, ẩn thanh cuộn dọc, khóa chuột phải và bôi chữ trên nền). Gói RBZ thêm thư mục `vgd_cabinet/vgd-theme/` (28 file thay vì 22). Chi tiết: `RELEASE_NOTES_v4.5.5.md`. Mới kiểm tra tự động, chưa thử trong SketchUp thật.

VGD_Cabinet là plugin dựng và sửa tủ cho SketchUp, mục tiêu từ SketchUp 2022. Runtime 4.5.5 tập trung vào hình học tủ, giao diện `HtmlDialog`, preview, preset, thư viện và chuyển hộp thành tủ. VGD_EXPLODE và VGD_UNTAG không còn nằm trong runtime, menu hay gói Cabinet 4.5.3.

## Cấu trúc repository

```text
VGD_Plugins/
├── CLAUDE.md, README.md, .gitignore
├── docs/, tools/, tests/, archive/
└── plugins/VGD_Cabinet/
    ├── CLAUDE.md, HANDOFF.md, README.md
    ├── runtime/  # loader và runtime được đóng gói
    └── dev/      # test, fixture, nguồn UI, generator và công cụ
```

`runtime/vgd_cabinet.rb` là loader; runtime chính là `runtime/vgd_cabinet/main43.rb`. `dev/` không thuộc runtime. HTML được đóng gói tại `runtime/vgd_cabinet/VGD_Cabinet_UI.html`, sửa trực tiếp trong file này (không sinh lại bằng `dev/redesign_ui.cjs`, xem `CLAUDE.md`). Bộ theme chung nằm ở `runtime/vgd_cabinet/vgd-theme/` (do `tools/sync_vgd_theme.py` chép, không sửa tay) và được `ui_renderer.rb` nhúng vào trang lúc mở hộp thoại. Repository hiện không lưu thư mục `outputs/`; `dev/package_menu.py` tạo output cục bộ tại `outputs/vgd_cabinet_modeling/` khi được chạy.

## Tính năng

- Dựng tủ theo 3 điểm, xem trước cấu kiện trong viewport và sửa cabinet đã chọn.
- Cấu hình cánh, kính, Pano/Shaker, ngăn kéo, đợt, vách và các kiểu joinery hiện có.
- Xem trước rồi áp dụng cài đặt cánh/hộc cho nhiều cabinet; mỗi cabinet giữ kích thước và bố cục module riêng.
- Nhập mô tả cấu hình JSON đã kiểm tra; plugin không tự phân tích ảnh hoặc văn xuôi.
- Lưu preset thông số và thư viện cabinet riêng. Thư viện giữ hình học SKP đã lưu, kể cả chỉnh sửa thủ công.
- Chuyển group/component thành cabinet theo trục cục bộ của đối tượng.

Cabinet T+ cũ được nhận diện qua dictionary `TPlus_Cabinet`; cabinet mới/cập nhật ghi dữ liệu VGD. Preset nằm tại `%APPDATA%/VGD/SketchUp/vgd_cabinet/presets_v1.json`; thư viện nằm trong thư mục `library` cùng đường dẫn. Sao lưu dữ liệu người dùng trước khi chuyển máy hoặc bảo trì thủ công.

## Tạo gói và kiểm tra

Không có thư mục build được lưu sẵn trong repository. Từ thư mục `plugins/VGD_Cabinet`, `python dev/package_menu.py` tạo RBZ và source ZIP trong `outputs/vgd_cabinet_modeling/`. Các test và điều kiện chạy được ghi trong [TESTS.txt](TESTS.txt); kết quả đã ghi nhận nằm trong [VALIDATION.json](VALIDATION.json).

Hồ sơ native hiện kế thừa các kiểm tra trên runtime 4.5.1. Gói 4.5.2 đã được ghi nhận triển khai đủ file và xác minh checksum tại SketchUp 2022, nhưng chưa khởi động lại/chạy native với gói sạch. Undo trên model, đóng/mở lại model và UI batch mới còn chờ xác minh. Bản 4.5.3 chỉ được kiểm tra tự động (cú pháp Ruby, JSON, đóng gói RBZ và source ZIP), chưa chạy lại trong SketchUp 2022; chi tiết thay đổi ở [RELEASE_NOTES_v4.5.3.md](RELEASE_NOTES_v4.5.3.md). Xem [HANDOFF.md](HANDOFF.md) để biết rõ phạm vi và chênh lệch deploy cần xử lý.

Trước khi đóng góp, đọc `CLAUDE.md` trong plugin và hướng dẫn repository ở root.
