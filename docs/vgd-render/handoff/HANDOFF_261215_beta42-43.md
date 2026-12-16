# Bàn giao VGD Render 0.20.0-beta.42 đến beta.43 (15/12/2026)

Nhánh `claude/vgd-render-dev` trên `vuongpentax/VGD_Plugins`, nối tiếp beta.41 (d5703de). Chưa gộp `main`, chưa phát hành.
Đầu nhánh lúc bàn giao: **70d2674**. CI run 49469309817 đạt cả hai job (Ruby + quy ước, giao diện Playwright 350 đạt / 0 lỗi).

## 1. Các commit

| Commit | Việc |
|---|---|
| e3e650d | test chọn nhiều đối tượng (viết trước, tái hiện) |
| 1c5b99e | code chọn nhiều đối tượng |
| 33213b1 | 0.20.0-beta.42: số phiên bản, README, ghi chú CLAUDE.md |
| 2a37ac6 | test hàng chờ nạp lại khi mở file .skp khác (viết trước, tái hiện) |
| f90effb | đồ thị mã (chọn nhiều) |
| 41064e5 | code hàng chờ tự đổi theo file đang mở |
| c615683 | test tải lại giữ một observer theo dõi mở file |
| face3cf | 0.20.0-beta.43: số phiên bản, README, ghi chú CLAUDE.md |
| 44f5a54 | sửa test giao diện (chờ thông tin đối tượng trước khi bấm Chọn trong SketchUp; giữ việc xuất khi đổi file) |
| 70d2674 | đồ thị mã (hàng chờ theo file đang mở) |

## 2. Từng việc

1. **Chọn nhiều đối tượng (beta.42).** Ở chế độ Chọn đối tượng, phím như SketchUp: Ctrl + bấm thêm, Shift + bấm thêm / bớt, Ctrl + Shift + bấm bớt, bấm thường chỉ còn cái vừa bấm. Mỗi đối tượng một khung viền, tab Thuộc tính ghi số đang chọn và hiện thông tin cái bấm sau cùng. Nút **Chọn trong SketchUp** chọn đủ cả danh sách (cái đã bị xóa thì bỏ qua, báo số thiếu). Chọn hai chiều cả danh sách: chọn nhiều nhóm / component trong SketchUp thì khung render chọn theo (mặt rời và đèn lẫn trong nhiều thứ thì bỏ qua). Danh sách gửi sang Ruby sai kiểu hoặc quá 500 thì chỉ chọn đối tượng chính.
2. **Hàng chờ theo file đang mở (beta.43).** Mở, tạo mới hay chuyển sang file .skp khác khi cửa sổ VGD Render đang mở thì Hàng chờ tự đổi sang hàng chờ đã lưu trong file đó (chưa có thì rỗng), báo trên dòng thông báo. Đang xuất hay đang chạy hàng chờ thì dừng (bỏ file dở). Thay đổi hàng chờ chưa ghi của file cũ thì bỏ, không ghi nhầm vào file mới. Đang ở Render thì đọc lại cả model mới; đang ở Sơ đồ lắp ráp thì đọc lại khi bấm sang Render. Cách làm: `LiveSync::ModelSwitchWatcher` (AppObserver) gắn khi mở cửa sổ, gỡ khi đóng; gom 0,2 giây rồi so model đang mở với model của hàng chờ.
3. **Yêu thích thư viện: giữ theo máy, không đổi code.** File `favorites.json` cạnh thư mục `%APPDATA%\VGD\RenderLibrary` (từ beta.35), dùng chung mọi model trên máy đó. Lý do giữ: mục yêu thích là mục thư viện tải về máy (vật liệu, HDRI, mô hình CC0), cũng nằm theo máy; D5 cũng giữ yêu thích theo máy. Không thấy lỗi thật nên không đổi. Đổi máy thì mất danh sách yêu thích (chép `favorites.json` sang máy mới là được).

## 3. Kết quả test

- Máy làm việc (Linux, Ruby giả lập SketchUp): mọi `dev/test_*.rb` đạt (có `test_render_objects.rb` 30, `test_render_queue.rb` 31, `test_reload.rb` 39); mọi `dev/test_*.cjs` không phải giao diện đạt; `tests/test_vgd_conventions.rb` đạt; `tests/check_graphs.rb` không có đồ thị cũ.
- CI run 49469309817 (70d2674): Test Ruby và quy ước repo đạt; Test giao diện (Playwright, Chromium giả lập) 350 đạt / 0 lỗi, có 2 mục mới về đổi file và 12 mục chọn nhiều.
- Lần CI trước (33213b1) hỏng ở test giao diện chọn nhiều: test bấm nút Chọn trong SketchUp khi Ruby giả chưa trả thông tin đối tượng (nút nằm trong phần thông tin nên còn ẩn). Lỗi ở test, không phải code; đã sửa test (44f5a54).

## 4. Gói cài

- `VGD_Render_v0.20.0-beta.43_261215.rbz`: SHA-256 `46dab054ce2039b2cf3dee6b949605df5714b61d93d804d12ccc488176a568a9`, 3.080.413 byte, đóng từ 70d2674 bằng `dev/package.py`.
- `VGD_Render_v0.20.0-beta.43_261215_rbz.zip`: bọc RBZ để app không đổi đuôi thành .bin (giải nén ra file .rbz rồi cài).
- `VGD_Render_src_0.20.0-beta.43_261215.zip`: mã nguồn plugin tại 70d2674.
- Không đóng gói riêng beta.42 (beta.43 đã gồm cả beta.42).

## 5. Đã xác minh / chưa xác minh

- Đã xác minh tự động: các test ở mục 3.
- Đã xác minh thủ công: không có.
- **Chưa xác minh trong SketchUp thật**: phím Ctrl / Shift khi bấm trong khung render của HtmlDialog trên Windows; SketchUp báo `onOpenModel` / `onActivateModel` / `onNewModel` khi cửa sổ đang mở (Windows mở file khác là đóng file cũ); đọc lại model mới khi đổi file; dừng xuất khi đổi file.

## 6. Thấy mà chưa làm

- Khi đổi file mà đang ở Sơ đồ lắp ráp, theo dõi thay đổi (LiveSync) vẫn gắn vào model cũ đã đóng cho tới khi bấm sang Render; không gây lỗi trong test nhưng chưa thử trên SketchUp thật.
- Sơ đồ lắp ráp (cây, timeline) khi đổi file không nằm trong việc này, giữ như cũ.
- Đổi đối tượng chính khi chọn nhiều: nút Chọn trong SketchUp ẩn trong lúc chờ Ruby trả thông tin đối tượng mới (thường rất nhanh), như khi chọn một.
