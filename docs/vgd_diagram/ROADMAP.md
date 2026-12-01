# VGD Diagram — Roadmap giao diện kiểu editor video

Trạng thái: **đang chờ mẫu tham khảo từ chủ dự án** trước khi dựng bố cục (Đợt 1). Lỗi khung view đã sửa ở 0.17.0-beta.2.

## Quyết định đã chốt (chủ dự án)

- Làm **kiểu phần mềm dựng video**, **từng đợt**, mỗi đợt gửi RBZ để thử.
- **Xem trước giữ trong cửa sổ plugin** (three.js trong `UI::HtmlDialog`). Không phát animation trên khung nhìn chính của SketchUp, không di chuyển đối tượng thật: plugin vẫn chỉ đọc model (chỉ ghi thuộc tính `VGD_Diagram` khi bấm Lưu).
- Cần tinh chỉnh được: **cỡ chữ** (nhãn, chú thích, tiêu đề bước), **sắp xếp nhãn**, **thời gian riêng từng bước**, **camera theo từng bước**, cùng mọi thông số đã có (màu, kiểu vẽ, guide, tốc độ, tỉ lệ, chất lượng).
- Chủ dự án sẽ gửi thêm **mẫu tham khảo**; đưa vào mục "Mẫu tham khảo" bên dưới rồi mới chốt bố cục.

## Vấn đề của bố cục hiện tại (0.17.0)

- Cột phải xếp chồng dọc: khung 3D, thanh Tách rời, ô chọn, nút Xuất, rồi mục Tùy chọn xuất dài. Mở Tùy chọn thì khung 3D bị ép còn khoảng 180 px (ở cửa sổ 980 × 680), không còn chỗ để xem trước khi chỉnh.
- Mọi thông số nằm chung một mục gập, không phân nhóm theo việc đang làm (khung hình, hình thức, nhãn, thời gian, xuất).
- Chưa có thanh phát / tua cho bước lắp; chưa có nơi nhìn toàn bộ các bước theo thời gian.

## Phác bố cục đề xuất (Đợt 1 và 2)

```
┌────────────────────────────────────────────────────────────────┐
│ VGD Diagram                                              [☾]  │
├──────────────┬───────────────────────────────┬─────────────────┤
│ DANH SÁCH    │ XEM TRƯỚC (đúng khung xuất)   │ THUỘC TÍNH      │
│ [Cây|Thứ tự] │   ┌─────────────────────┐     │ [Khung][Hình]   │
│ cấu kiện     │   │   mô hình 3D        │     │ [Nhãn][Guide]   │
│ và bước      │   │   nhãn, guide       │     │ [Tốc độ][Xuất]  │
│              │   └─────────────────────┘     │ ô chỉnh theo    │
│ [Lưu thứ tự] │  ⏮ ▶ ⏭  0:03 / 0:07   Tách ▓░ │ thẻ đang chọn   │
├──────────────┴───────────────────────────────┴─────────────────┤
│ TIMELINE (Đợt 2): [Bước 1][Bước 2   ][Bước 3]  ▲ đầu phát     │
└────────────────────────────────────────────────────────────────┘
```

- **Xem trước** vẽ đúng trong ô khung xuất (cùng tỉ lệ, cùng góc), thay vì khung 3D tự do có thêm một ô viền: nhìn gì xuất đó.
- **Thuộc tính** chia thẻ theo việc đang làm; mỗi thẻ ngắn, không cuộn dài.
- **Danh sách** (Cây, Thứ tự lắp) giữ như hiện nay, chuyển sang cột trái.
- Chân trang chỉ giữ dòng trạng thái.

### Chỗ đặt các điều khiển hiện có

| Điều khiển hiện nay | Chỗ mới |
| --- | --- |
| Số trên mô hình (công tắc, kiểu) | Thuộc tính → Nhãn |
| Khung xuất (công tắc, tỉ lệ) | Thuộc tính → Khung; công tắc nhanh ở góc xem trước |
| Tách rời, Cụm, Hướng tách, Góc nhìn, Khoảng cách | Dưới xem trước (thanh phát) và Thuộc tính → Hình |
| Phát lắp ráp, Đặt lại | Thanh phát dưới xem trước |
| Bảng màu, Kiểu vẽ, màu riêng, nền trong suốt | Thuộc tính → Hình |
| Guide | Thuộc tính → Guide |
| Tốc độ, nối bước, mũi tên | Thuộc tính → Tốc độ |
| Chất lượng video, kích thước, khung/giây, bitrate | Thuộc tính → Xuất |
| Nút Xuất SVG, Ảnh, Video | Thuộc tính → Xuất (và nút nhanh trên đầu) |

## Các đợt

1. **Đợt 1: bố cục và xem trước.** Ba vùng (Danh sách, Xem trước, Thuộc tính), xem trước vẽ trong ô khung xuất, thanh phát, thẻ Thuộc tính, lưu trạng thái bố cục (kích thước vùng, thẻ đang mở). Giữ nguyên toàn bộ hành vi và cài đặt hiện có.
2. **Đợt 2: timeline.** Mỗi bước là một khối trên trục thời gian, đầu phát kéo tua được, bấm khối để chọn bước; hiện tổng thời lượng.
3. **Đợt 3: cỡ chữ, sắp xếp nhãn, thời gian riêng từng bước.** Cỡ chữ tách riêng cho nhãn, chú thích bước, dòng "Lắp ráp hoàn chỉnh"; nhãn dạt trái / phải / tự chia, độ dày đường nối, kéo nhãn tới chỗ mong muốn; kéo mép khối trên timeline để đổi thời gian bay và nghỉ của từng bước.
4. **Đợt 4: camera theo từng bước.** Mỗi bước có thể có góc nhìn / phóng to riêng (camera đổi giữa video).

## Quyết định còn mở

- **Nơi lưu thông số riêng từng bước** (Đợt 3 và 4): trong thuộc tính `VGD_Diagram` của đối tượng (theo model, bấm Lưu mới ghi) hay chỉ trong cài đặt trình duyệt của hộp thoại (theo máy, không theo model). Nghiêng về thuộc tính `VGD_Diagram`, vì khác máy mở cùng model vẫn ra cùng video; cần chủ dự án duyệt.
- **Cỡ cửa sổ tối thiểu.** Ba cột cần rộng hơn 720 px. Đề xuất: ở cửa sổ hẹp, cột Thuộc tính thu thành ngăn kéo hoặc thẻ; hoặc nâng tối thiểu (hiện 720 × 560, `Dialog.show`). Cần chọn.
- **Xem trước trong ô khung xuất** đổi cách vẽ khung 3D (camera, kích thước vẽ, vị trí nhãn và guide); cần thử kỹ ở nhiều tỉ lệ.

## Rủi ro và việc chưa xác minh

- Mọi bố cục và hiệu năng chỉ thử bằng Chromium; **chưa thử trong `UI::HtmlDialog` thật** (kéo thả, đổi cỡ cửa sổ, WebCodecs, tốc độ dựng video cỡ lớn).
- Thay đổi lớn một lúc dễ phát sinh lỗi; vì vậy chia đợt, mỗi đợt kèm test giao diện (`dev/test_ui.cjs`) và ảnh chụp bố cục ở 720 × 560, 980 × 680, 1280 × 800.
- Không dùng framework giao diện mới: tiếp tục HTML / CSS / JavaScript thuần theo `shared/HUONG_DAN_THEME.md`.

## Mẫu tham khảo

Ảnh chụp giao diện D5 (27 ảnh, đang bổ sung dần) và mục lục: [docs/reference/d5render/README.md](../reference/d5render/README.md). Chỉ dùng nội bộ.

## Nhật ký

- 0.19.0-beta.3: bố cục kiểu D5 (ba cột: cây, khung 3D lớn nhất, thuộc tính và xuất; dải timeline dưới cùng). Thanh chia kéo được và nhớ cỡ. Cỡ mặc định 1040 × 780, tối thiểu 800 × 640. `test_ui.cjs` 356.
- 0.19.0-beta.4: giao diện gọn hơn (chữ 12 px, cột trái xếp dọc gập được, thẻ Xuất gập, ẩn / hiện cột), thuộc tính segment sang cột phải, thanh phát và vạch chạy, 3D và video chạy theo timeline, 7 mẫu chuyển động (Theo Tách rời, Drop, Rise, Fly in, Ascend, Descend, Fly out). Chưa làm: đồng bộ bảng Thứ tự lắp, thanh nhịp / easing / sắp xếp / khoảng cách trong giao diện, Pop In / Pop Out / Implode.
- 0.19.0-beta.5: thuộc tính segment có Easing, Nhịp (thanh trượt 0 nối tiếp đến 1 đồng loạt), Sắp xếp (thứ tự nhập, trục X, Y, Z, từ tâm ra) và Đảo chiều. `test_ui.cjs` 399, `test_anim.cjs` 56.
- 0.19.0-beta.6: khoảng cách bay theo từng segment (đơn vị của file SketchUp, có Tự động) và ẩn / hiện trước và sau. Ruby gửi `onUnits`. `test_ui.cjs` 418, `test_anim.cjs` 61, `test_tree.rb` 68.
- 0.19.0-beta.7: Solo (chạy riêng segment đang chọn), chặn menu chuột phải của trình duyệt và chặn bôi đen chữ (ô nhập vẫn chọn được). `test_ui.cjs` 432.
- 0.19.0-beta.8: nút Kiểm tra video (chẩn đoán H.264, WebAssembly, Worker, đọc file) để chọn cách xuất MP4. Chưa chọn hướng: ffmpeg.wasm (GPL, cần Worker nạp file), MP4 chứa VP9, hoặc giữ WebM. `test_ui.cjs` 445.
- 0.19.0-beta.9: nhận khối ống / bo cong đúng hơn (tọa độ 0,01 mm, pháp tuyến mượt), nhận màu / trong suốt / texture của SketchUp (ô bật tắt), timeline chỉ hiện segment của món đang chọn và reset khi đổi món. `test_ui.cjs` 463.
- 0.19.0-beta.23: mẫu Pop In / Pop Out (co giãn tại chỗ), easing Ease In cho segment, easing camera cho từng shot. Implode chờ ảnh D5 của chủ dự án. Chưa xác minh trong SketchUp thật.
- 0.19.0-beta.24: nhập thời lượng mỗi vật và độ trễ bằng giây, Trượt 4 hướng (Slide), nút Tháo dỡ (đảo quá trình lắp). Bounce nảy theo vị trí dự kiến beta.26. Chưa xác minh trong SketchUp thật.
- 0.19.0-beta.25: bỏ file nhị phân ffmpeg đi kèm (giữ mã dự phòng và giấy phép); `package.py` coi ffmpeg là tùy chọn.
- 0.19.0-beta.26: chia thư mục mã thành `core/`, `ui/`, `anim/` (không đổi tính năng).
- 0.19.0-beta.27: lỗi MP4 mức quá cao nêu rõ cỡ bị từ chối và gợi ý mức dùng được (không tự đổi mức). Chưa xác minh trong SketchUp thật.
- 0.19.0-beta.28: khôi phục ffmpeg đi kèm làm đường dự phòng khi trình duyệt không mã hóa được cỡ đã chọn (1440p trên máy của chủ dự án). Bounce nảy theo vị trí dự kiến beta.29.
- 0.19.0-beta.22: thu phóng timeline bằng Alt + cuộn chuột (10 đến 160 px/giây, vạch chia thưa theo mức), shot mới đặt tại vạch chạy (trùng thì sang chỗ trống gần nhất). Chưa xác minh trong SketchUp thật: Alt + cuộn chuột.
- 0.19.0-beta.21: xuất MP4 thử mức H.264 4.0 trở lên trước (máy thật hỏng ở mức 3.1 với 720p, 1080p chạy được); thử tối đa 6 cách mã hóa. Chưa xác minh trong SketchUp thật.
- 0.19.0-beta.20: sửa xuất MP4 báo Encoding error (thử cách mã hóa khác gồm bộ mã hóa phần mềm, không dồn khung cho bộ mã hóa). Chưa xác minh trong SketchUp thật.
- 0.19.0-beta.19: làn Scene (shot) trên timeline cùng trục thời gian với segment, nút Switch View (Animation / Scene), Add Current View (Alt + C) tạo scene mới + shot, camera bay mượt giữa các shot khi phát / tua / xuất video, nhóm ẩn của scene áp dụng lúc shot bắt đầu (cắt cứng), shot lưu cùng scene (mảng `shots`). `shots.js` thuần + `test_shots.cjs`. Khác D5: shot nối scene bằng id nên sửa scene đổi theo mọi shot dùng nó. Chưa xác minh trong SketchUp thật: Alt + C, kéo shot, video dài, chênh khung hình video so với khung 3D. Chưa làm: thu phóng timeline bằng Alt + cuộn chuột, mờ dần theo shot, đặt shot tại vạch chạy.
- 0.19.0-beta.18: cột phải kiểu D5 (tab Animation: 7 thẻ kiểu có hình minh họa; tab Thiết lập), thẻ Export nhỏ ở góc dưới bên phải dải timeline, phím Space phát / tạm dừng timeline. Còn lại: làn Shot và video theo scene (bản 3). `test_ui.cjs` 630.
- 0.19.0-beta.17: cột trái kiểu D5 (Scene, Tag, Object; Thứ tự lắp thành tab của Object), bảng Tag (ẩn / hiện chỉ trong Diagram, lưu theo scene), khóa nhóm (không bấm chọn được trên 3D). Còn lại: cột phải kiểu D5 và Export nhỏ góc dưới phải (bản 2), làn Shot (bản 3). `test_scenes.cjs` 14, `test_ui.cjs` 609.
- 0.19.0-beta.16: Scene (góc nhìn + nhóm đang ẩn, ảnh thu nhỏ, lưu trong model), nút mắt ẩn / hiện nhóm trong Cây (chỉ khung 3D). Lane Shot trên timeline và video theo scene để bản sau. `test_scenes.cjs` 11, `test_ui.cjs` 589.
- 0.19.0-beta.15: timeline phủ hết bề ngang, quét chọn và chọn nhiều (dời, sao chép, cắt, dán, nhân bản, xóa, đổi thuộc tính hàng loạt), kéo bước thả vào timeline (một segment cho cả bước, nhớ số bước), nút Cập nhật từ thứ tự. `test_anim.cjs` 86, `test_ui.cjs` 557.
- 0.19.0-beta.14: MP4 H.264 dựng thẳng trong trình duyệt (WebCodecs + `mp4mux.js`), dựa trên kết quả Kiểm tra video của chủ dự án trên SketchUp 2024; ffmpeg đi kèm giữ làm dự phòng. `test_mp4mux.cjs` 10, `test_ui.cjs` 527.
- 0.19.0-beta.13: thao tác xem 3D giống SketchUp (chuột giữa xoay, Shift + chuột giữa pan, cuộn zoom về phía con trỏ, nhấp đúp chuột giữa xem vừa, chuột trái chỉ để chọn, xoay không chặn góc dọc). Chưa có phím thay thế cho máy không có chuột giữa. `test_ui.cjs` 508.
- 0.19.0-beta.12: Rotate (xoay quanh trục Z, góc cố định theo cấu kiện) và Bounce (phình 8 % trong 0,3 giây khi vào chỗ lắp). Pop In / Out và Implode để sau. `test_anim.cjs` 69, `test_ui.cjs` 494.
- 0.19.0-beta.11: sửa Tải lại code (dọn hằng số của `Mp4Export`, test bắt cảnh báo định nghĩa lại hằng số); sửa hộp thoại giả trong `test_reload.rb`.
- 0.19.0-beta.10: xuất MP4 bằng ffmpeg tối giản đi kèm (LGPL, mã hóa bằng Media Foundation / VideoToolbox của hệ điều hành), dựng và thử bằng CI trên Windows và macOS. `test_mp4.rb` 18, `test_ui.cjs` 478.
- 0.19.0-beta.2: timeline chuyển động nhiều làn (dải dưới cùng, kéo dời / đổi thời lượng / đổi làn, đổi tên, nhân bản, cắt, dán, xóa, hoàn tác, menu chuột phải, lưu). `timeline.js` có test Node; `test_ui.cjs` 344. Chiều cao tối thiểu 760. Phát lắp ráp, video và cột Thứ tự lắp chuyển sang segment ở beta.3.
- 0.19.0-beta.1: lưu segment trong model (`phasing.rb`, thuộc tính `VGD_DiagramPhasing`, định danh bằng `persistent_id`), cấu kiện không tìm thấy bị bỏ và đếm, `dev/test_phasing.rb` 9 test. Timeline chuyển sang 0.19.0-beta.2.
- 0.18.0-beta.1: mô hình segment `segments.js` (sắp thứ tự, nhịp 0–1, easing, ẩn/hiện trước sau mặc định ẩn), bước cũ thành segment, `dev/test_anim.cjs` 29 test. Lưu segment vào model chuyển sang 0.19.0 (`persistent_id` có từ SketchUp 2017, nhưng PID có thể đổi khi nhóm hoặc gộp, nên phải xử lý `onPidChanged`).
- 0.17.0-beta.2: sửa lỗi khung 3D bị kéo giãn và lệch ô khung khi mở Tùy chọn xuất hoặc đổi cỡ cửa sổ (nguyên nhân: bộ vẽ chỉ được đặt lại khi cửa sổ đổi cỡ, không khi khung 3D đổi cỡ; nay theo dõi bằng `ResizeObserver`).

---

# Roadmap v2: chuyển động theo bước, kiểu D5 Render (chờ chốt)

Nguồn: bản phân tích video "Phasing Animation" của D5 Render (bản tóm tắt bạn dán vào, chưa đối chiếu với video gốc: các mốc thời gian trong bản tóm tắt chưa được kiểm tra) và bản kế hoạch 6 giai đoạn đi kèm. Mục này đối chiếu hai nguồn đó với code hiện tại (0.17.0-beta.2) và đề xuất lại thứ tự làm.

## 1. D5 làm gì (tóm tắt, bằng ngôn ngữ thường)

1. Gom nhiều cấu kiện lại thành một **segment** (một "đoạn chuyển động").
2. Chọn một **mẫu chuyển động** cho segment: rơi xuống (drop), trồi lên (rise), bung ra (explode), hiện dần (appear)...
3. Chỉnh **thời điểm bắt đầu và thời lượng** của segment trên thanh thời gian (timeline). Kéo để dời, kéo hai đầu để đổi độ dài, nhấn đúp để đổi tên.
4. Quyết định **thứ tự** cấu kiện chạy: tự sắp theo tọa độ (trục X, Y, Z) hoặc kéo tay.
5. Quyết định **nhịp**: đồng loạt (simultaneous), chồng nhau mượt (cascading), hay nối đuôi (sequential). Ba kiểu này là ba điểm trên cùng một thanh trượt.
6. Quyết định **ẩn/hiện trước và sau** khi segment chạy, **khoảng cách** dịch chuyển, và **hiệu ứng phụ** (xoay, nhún).
7. **Solo play**: xem riêng một segment, trong khi vẫn xoay camera tự do.

Bước 1 của D5 (xuất nhóm từ phần mềm dựng hình sang D5 bằng LiveSync) **không áp dụng cho VGD**: plugin đọc thẳng nhóm và component đang có trong SketchUp.

## 2. VGD đã có gì, thiếu gì

| Khái niệm D5 | Hiện trạng VGD (0.17.0) | Ghi chú |
| --- | --- | --- |
| Segment (nhóm cấu kiện) | Có một phần: "bước" = các nhóm cùng số thứ tự | Bước là segment với sắp xếp theo thứ tự đã nhập |
| Nhịp cascading / sequential / simultaneous | **Đã có về toán**: `timing()` có `fly` (thời gian bay) và `stagger` (khoảng cách giữa hai bước). Chế độ "Chồng lên nhau" chính là cascading; "Nối tiếp" là sequential có nghỉ | Đây là cùng một công thức với IntervalScheduler trong kế hoạch. Thiếu chế độ đồng loạt, và chưa có thanh trượt gộp ba chế độ |
| Mẫu (drop, rise, explode, appear) | Chỉ có một kiểu: bay từ vị trí tách về chỗ lắp | Tách rời (explode) có sẵn; drop/rise/appear chưa có |
| Sắp xếp theo trục / từ tâm ra | Chưa có. Thứ tự chạy do người dùng nhập | Thêm được bằng cách sắp `part.center` trong JS |
| Ẩn/hiện trước và sau | Chưa có. Cấu kiện luôn hiện | Cần thêm cờ cho từng segment |
| Khoảng cách dịch chuyển | Có, theo từng cụm (khoảng cách mm, hướng) | Đổi tên sang "distance" của segment |
| Xoay, nhún (hiệu ứng phụ) | Chưa có | |
| Timeline nhiều làn, kéo segment, đổi tên, menu chuột phải | Chưa có (đây là Đợt 2 trong roadmap editor) | |
| Solo play | Chưa có. Phát lắp ráp đã chạy trong khung xem trước, nên làm solo là việc nhỏ | |
| Xem trước trong cửa sổ plugin | Có | Đúng quyết định đã chốt |

**Kết luận:** phần lõi "nhịp thời gian" gần như đã có. Việc còn lại chủ yếu là mô hình dữ liệu segment, mẫu chuyển động, ẩn/hiện trước sau, sắp xếp, hiệu ứng phụ và giao diện timeline.

## 3. Những điểm trong kế hoạch 6 giai đoạn cần sửa

Các điểm dưới đây mâu thuẫn với quyết định đã chốt hoặc với quy tắc của repo. Nếu làm đúng như kế hoạch, sẽ phải làm lại.

1. **Ghi chuyển động lên cấu kiện trong SketchUp** (giai đoạn 1, 3, 5, 6: `base_transformation`, nhân ma trận, xoay quanh tâm, solo play khi xoay camera). Trái với quy tắc "chỉ đọc model" và quyết định "xem trước trong cửa sổ plugin". Đề xuất: bỏ hẳn. Toàn bộ tính toán chuyển động làm trong JavaScript (three.js), Ruby chỉ lưu và đọc dữ liệu segment.
2. **Bộ tính toán chuyển động viết bằng Ruby**, gọi mỗi khung hình. Mỗi khung phải đi qua Ruby và trình duyệt, rất chậm trên model lớn, và kế hoạch cũng phải thêm đoạn đệm (cache) để bù. Đề xuất: bộ tính toán là hàm thuần trong JS (`SegmentEvaluator`), dùng chung cho xem trước, phát và video. Viết test bằng Node, không cần mở SketchUp hay trình duyệt, nên chạy nhanh.
3. **ffmpeg** (giai đoạn 6). Bạn đã yêu cầu bỏ ffmpeg hoàn toàn ở 0.12.0. Kế hoạch đưa lại. Cần bạn chốt (câu hỏi 2 ở mục 5).
4. **Xuất chuỗi PNG** (giai đoạn 6). Đã có video dựng từng khung (WebM) và ảnh theo bước. PNG chuỗi làm tệp rất lớn mà không thêm giá trị cho đối tượng dùng. Cần bạn chốt (có cần không).
5. **Namespace `VGD::DiagramAnim`**. Đề xuất giữ `VGD::Diagram`: một plugin, một namespace. Tạo namespace mới sẽ làm rối tên và trùng lặp menu, trái quy ước repo.
6. **Hai khái niệm thứ tự song song** (`order` của bước hiện tại và `VGD_DiagramPhasing` của segment). Dễ lệch nhau và khó hiểu với người dùng. Đề xuất: **segment thay cho bước**; mỗi bước hiện tại tự động thành một segment với sắp xếp "theo thứ tự nhập" và nhịp "Chồng lên nhau" hoặc "Nối tiếp" như đang có. Dữ liệu `order` cũ vẫn đọc được.
7. **Ghi định danh cấu kiện**. Plugin hiện dùng `entityID`, mã này đổi khi sao chép. Segment cần định danh bền qua lần lưu và mở lại. Kế hoạch đề xuất `persistent_id`, nhưng chưa kiểm tra đã có trong SketchUp 2022 hay chưa (quy tắc tương thích). Phải kiểm tra trước khi viết dữ liệu.
8. **Công thức cascading chưa đủ**. Kế hoạch viết "chồng lấn theo tham số overlap" nhưng không nói cách tính. Đề xuất: đặt `item_dur` (thời gian bay của một cấu kiện) trong khoảng `[thời lượng / N, thời lượng]`. Bước giữa hai cấu kiện là `step = (thời lượng − item_dur) / (N − 1)`, nên cấu kiện cuối kết thúc đúng lúc `start + thời lượng`. Khi `item_dur = thời lượng / N` là nối tiếp; khi `item_dur = thời lượng` là đồng loạt. Một thanh trượt "Chồng lên nhau" từ 0 đến 1 phủ được cả ba kiểu. Lưu ý: khi `N = 1` phải tránh chia cho 0.
9. **Chia quá nhiều việc vào một bản phát hành**. Sáu giai đoạn trong một đợt là rủi ro lớn. Chia thành các bản nhỏ dưới đây, mỗi bản có RBZ để bạn thử.

## 4. Roadmap đề xuất (đã sửa)

Mỗi bản có RBZ, tăng số phiên bản theo quy tắc repo, README và test đi kèm. Chưa xác minh trong SketchUp thật cho đến khi bạn thử.

**Bản 0.18.0: mô hình segment và bộ tính toán (chưa đổi giao diện lớn)**
- Dữ liệu segment (`VGD_DiagramPhasing`, chỉ ghi khi bấm Lưu). Bước cũ tự động thành segment mặc định. Dữ liệu cũ vẫn mở được.
- `SegmentEvaluator` thuần JS: sắp xếp theo thứ tự nhập, theo trục X, Y, Z, và theo tâm ra ngoài; nhịp đồng loạt, chồng lên nhau, nối tiếp.
- **Kiểm tra:** `dev/test_anim.cjs` (Node, không cần trình duyệt). Các trường hợp: `N = 1`; cấu kiện cuối kết thúc đúng `start + thời lượng`; không có cấu kiện nào vượt ra ngoài thanh segment; sắp theo trục cho thứ tự đúng.
- **Kiểm tra Ruby:** dữ liệu đọc lại giống lúc ghi; model không đổi vị trí cấu kiện (so sánh transformation trước và sau).

**Bản 0.19.0: mẫu chuyển động, ẩn/hiện, khoảng cách**
- Mẫu drop, rise, explode, appear. Khoảng cách theo segment.
- Ẩn/hiện trước khi bắt đầu và sau khi kết thúc.
- Nút Solo play cho từng segment (xem riêng một segment trong khung xem trước).
- **Kiểm tra:** trạng thái của từng cấu kiện tại thời điểm t (node). Solo phát đúng segment, không phát các segment khác.

**Bản 0.20.0: timeline nhiều làn và thao tác segment** (chỉ làm nếu bạn chốt có nhiều làn)
- Kéo segment để dời, kéo hai đầu để đổi độ dài, nhấn đúp để đổi tên, menu chuột phải (nhân bản, cắt, đảo chiều, xóa).
- Trùng với Đợt 2 của roadmap editor: làm chung một lần, không làm hai lần.
- **Kiểm tra:** `dev/test_ui.cjs` (kéo thả, đổi tên, menu).

**Bản 0.21.0: hiệu ứng phụ**
- Xoay quanh tâm riêng của từng cấu kiện (tính trong JS, không đổi model). Góc ngẫu nhiên cố định theo cấu kiện để không giật khi kéo thanh thời gian.
- Nhún kích thước (scale bounce) khi kết thúc.
- **Kiểm tra:** node, kiểm tra góc quay đúng tâm.

**Bản 0.22.0: chọn nhóm thông minh trên SketchUp**
- Chọn trực tiếp trên khung nhìn SketchUp, lấy nhóm và component cấp ngoài cùng, bỏ cạnh và mặt rời.
- Làm rõ tên plugin cần tương thích trước khi làm.

**Sau đó (chỉ khi bạn yêu cầu)**
- Xuất ảnh chuỗi PNG. Video WebM và MP4 đã có.
- Phát chuyển động ngay trong khung nhìn chính của SketchUp. Đây là việc riêng, rủi ro cao (phải đổi vị trí thật, hoàn tác, khóa, lồng nhóm), cần duyệt riêng.

## 5. Câu hỏi cần bạn chốt

1. **Chuyển động trong SketchUp:** chỉ trong cửa sổ plugin (khuyến nghị, đúng quyết định trước), hay để mục riêng sau này?
2. **ffmpeg:** không dùng (khuyến nghị, đúng như 0.12.0), hay thêm tùy chọn để ghép MP4 nếu máy có ffmpeg?
3. **Nhiều làn trên timeline:** một làn đủ cho đợt đầu (khuyến nghị), hay cần nhiều làn ngay?
4. **Bước thành segment:** bước hiện tại trở thành segment mặc định (khuyến nghị, không làm rối người dùng), hay giữ hai khái niệm riêng?
5. **Mẫu tham khảo** (đã hẹn ở mục trước): gửi khi sẵn sàng.

## 5a. Quyết định đã chốt (chủ dự án)

1. **Chuyển động chỉ trong cửa sổ plugin.** Không đổi vị trí cấu kiện trong SketchUp. Mục "phát trong SketchUp" bị bỏ khỏi roadmap.
2. **Không dùng ffmpeg.** Giữ như 0.12.0.
3. **Timeline có nhiều làn ngay từ đầu.** Rủi ro: giao diện và logic kéo thả phức tạp hơn; xem thứ tự bản phát hành bên dưới.
4. **Bước thành segment mặc định.** Dữ liệu thứ tự cũ vẫn mở được; không có hai khái niệm song song.

**Thứ tự bản phát hành đã cập nhật (thay cho mục 4):**
- **0.18.0:** mô hình segment (bước = segment mặc định), `SegmentEvaluator` thuần JS (sắp theo thứ tự nhập / trục / tâm; nhịp đồng loạt, chồng lên nhau, nối tiếp), test Node và kiểm tra Ruby.
- **0.19.0:** timeline nhiều làn: segment hiện trên làn, kéo dời, kéo hai đầu đổi thời lượng, kéo dọc đổi làn, nhấn đúp đổi tên, menu chuột phải (nhân bản, cắt, đảo chiều, xóa). Kiểm tra bằng `dev/test_ui.cjs`.
- **0.20.0:** mẫu drop / rise / explode / appear, khoảng cách theo segment, ẩn/hiện trước và sau, Solo play từng segment.
- **0.21.0:** hiệu ứng phụ (xoay quanh tâm riêng, nhún) tính trong JS.
- **0.22.0:** chọn nhóm thông minh trên SketchUp (chỉ đọc).

**Rủi ro của thứ tự mới:** 0.19.0 gộp timeline nhiều làn với segment. Đây là bản lớn nhất của roadmap. Nếu thấy khó thử, tách 0.19.0 thành hai bản: (a) segment trên một làn, rồi (b) thêm làn.

**Câu hỏi còn mở:** mẫu tham khảo giao diện D5. Trang hướng dẫn chính thức trả về lỗi 403 khi đọc tự động; cần bạn dán nội dung hoặc gửi ảnh chụp.

## 5b. Việc chưa xác minh

- Mốc thời gian trong bản phân tích video chưa được đối chiếu với video gốc.
- `persistent_id` có trong SketchUp 2022 không, và có ổn định qua lần lưu không: chưa kiểm tra.
- Mọi hành vi trong hộp thoại SketchUp thật: chưa xác minh.

---

# Roadmap v3: tổng hợp giao diện D5 và kế hoạch cập nhật (chờ chốt)

Nguồn: 37 ảnh trong `docs/reference/d5render/` (xem mục lục ở đó) và bản tóm tắt video do chủ dự án cung cấp. Khi hai nguồn khác nhau, **ảnh được ưu tiên** vì là giao diện thật. Mục này thay thế mục 4 của Roadmap v2 (các bản 0.18–0.22), giữ nguyên thứ tự và bổ sung các chi tiết còn thiếu.

## 1. Giao diện D5 cần biết (từ ảnh)

| Vùng | Thành phần | Ghi chú từ ảnh |
| --- | --- | --- |
| Bên phải | Tab Environment, Effect, Template, Inspector | Tab Template có "Camera Movement" và "Animation" |
| Template > Animation | 10 mẫu: Drop, Rise, Ascend, Descend, Fly in, Fly out, Pop In, Pop Out, Implode, Explode | Mỗi mẫu có ảnh minh họa động. Có ghi chú "Limited Free" |
| Inspector của segment | Animation: kiểu chuyển động (ví dụ Ease In Out) có nút xem thử | Chưa có trong roadmap |
| Inspector: Objects | Ô sắp xếp "Sort by object list" / "Sort by world coordinate"; nút cài đặt bên cạnh | Khi chọn tọa độ: công tắc **Reverse** và nút **X / Y / Z** |
| Inspector: Time Interval | Ba biểu tượng (Simultaneous, Cascading, Sequential) và nút **Custom** kèm **thanh trượt số** (ví dụ 0,2709 đến 0,7324) | Bản tóm tắt chỉ nói ba kiểu, không nói thanh trượt |
| Inspector: Distance | Ô nhập có đơn vị **m** (mặc định 10 m; các giá trị đã thấy 7,5 m, 36 m) | Dùng đơn vị của model |
| Inspector: Visibility | "Visible before the start" (mặc định **tắt**), "Visible after the end" (mặc định **bật**) | |
| Inspector: Effect | Hai công tắc: **Rotate**, **Bounce** | |
| Chuột phải trên segment | Cut, Restore, Duplicate (Ctrl+D), Copy (Ctrl+C), Paste (Ctrl+V), Delete | "Restore" chưa có trong roadmap |
| Timeline | Các làn Clip 1..7; mỗi segment có tên và thời lượng (ví dụ "3s"); kéo hai đầu để đổi độ dài | Segment có thể nằm chồng lên nhau trên nhiều làn |
| Chế độ Edit Objects | Danh sách đối tượng với tay nắm kéo đổi thứ tự, nút − để bỏ; nút **Done** | Mở từ segment |
| Chọn đối tượng | Chọn trong danh sách Object; phím **G** chuyển sang chế độ chọn nhóm | |
| Khung xuất | Resolution (4k), Format (.mp4), Frame Rate (60 fps), tùy chọn "Export Camera Movement Path" | |

## 2. Khác nhau giữa bản tóm tắt và ảnh

1. **Nhịp thời gian:** tóm tắt chỉ có ba kiểu. Ảnh cho thấy thêm **Custom** với thanh trượt liên tục. Ba kiểu chỉ là ba điểm đặt sẵn trên thanh này.
2. **Sắp xếp:** tóm tắt chỉ nói "theo tọa độ". Ảnh cho thấy thêm **chiều đảo (Reverse)** và **chọn trục**, mỗi trục có cả dương và âm (video cho thấy X, −X, Y, −Y, Z, −Z cho ra thứ tự khác nhau).
3. **Bước 1 (D5 LiveSync):** không áp dụng cho VGD. Plugin đọc trực tiếp nhóm và component trong SketchUp.
4. **Quy tắc "tối đa 2 lớp":** tóm tắt nói nhóm phải sâu tối đa 2 lớp. Ảnh không thể hiện điều này. VGD đọc mọi độ sâu, nên không cần ràng buộc này.
5. **Mục bị thiếu trong tóm tắt:** easing, Restore, mặc định ẩn/hiện trước khi bắt đầu, đơn vị m, mẫu Camera Movement.

## 3. Đối chiếu với VGD 0.17.0

| Thành phần D5 | Trạng thái VGD | Ghi chú |
| --- | --- | --- |
| Segment (nhóm đối tượng) | Có dạng "bước" | Bước thành segment mặc định (quyết định đã chốt) |
| Nhịp Cascading / Sequential | Có, hai chế độ rời (Chồng lên nhau / Nối tiếp) | Gộp thành một thanh trượt 0 đến 1 |
| Simultaneous | Chưa có | Tương đương thanh trượt ở mức tối đa |
| Custom (thanh trượt) | Chưa có | |
| Mẫu chuyển động | Chỉ có "bay về chỗ lắp" (từ tách rời) | Cần thêm Drop, Rise, Ascend/Descend, Fly in/out, Pop, Implode/Explode |
| Sắp theo thứ tự nhập | Có | |
| Sắp theo trục + Reverse + chọn trục | Chưa có | |
| Easing | Chưa có (bay tuyến tính theo đường cong cố định) | Thêm kiểu Ease In Out và linear |
| Ẩn/hiện trước và sau | Chưa có. Mọi cấu kiện luôn hiện | Mặc định của D5 khác mặc định hiện tại của VGD (xem mục 4) |
| Distance | Có, theo cụm, đơn vị mm | Đổi sang theo segment; hiển thị theo m |
| Rotate, Bounce | Chưa có | |
| Chuột phải segment | Chưa có | |
| Timeline nhiều làn | Chưa có | |
| Edit Objects (kéo đổi thứ tự, −) | Có một phần: bảng thứ tự và Đảo thứ tự | Chưa có chế độ chọn riêng trên khung 3D |
| Khung xuất, tỉ lệ, tốc độ | Có, và tốt hơn D5 ở điểm chỉnh được tốc độ bằng số | |

## 4. Kế hoạch cập nhật (đã sửa theo ảnh)

Mỗi bản có RBZ, tăng số phiên bản, README và test. Chưa xác minh trong SketchUp thật cho đến khi bạn thử.

**0.18.0: mô hình segment và bộ tính toán JS**
- Dữ liệu segment; bước cũ thành segment mặc định; dữ liệu cũ vẫn mở được.
- `SegmentEvaluator`: sắp theo thứ tự nhập, theo X/Y/Z, theo tâm ra ngoài, **có Reverse và chọn trục**.
- Nhịp: thanh trượt liên tục 0 đến 1 (0 = nối tiếp, 1 = đồng loạt), có ba điểm đặt sẵn.
- Easing: Ease In Out và Linear.
- Kiểm tra: `dev/test_anim.cjs` (Node). Các trường hợp: N = 1; cấu kiện cuối kết thúc đúng thời điểm; không vượt thanh segment; sắp theo trục và đảo chiều đúng; thanh trượt ở 0, 0,5 và 1.

**0.19.0: timeline nhiều làn**
- Segment trên làn, kéo dời, kéo hai đầu đổi thời lượng, kéo dọc đổi làn, nhấn đúp đổi tên.
- Chuột phải: Cut, Restore, Duplicate, Copy, Paste, Delete.
- Kiểm tra: `dev/test_ui.cjs`.

**0.20.0: mẫu chuyển động, ẩn/hiện, khoảng cách, Solo**
- Mẫu theo thứ tự ưu tiên: Drop, Rise, Explode (đã có một phần), rồi Ascend/Descend, Fly in/out, Pop in/out, Implode.
- Distance theo segment; hiển thị theo m, lưu theo đơn vị model.
- Visible before the start (mặc định tắt cho segment **mới**) và Visible after the end (mặc định bật).
- Solo play từng segment.

**0.21.0: hiệu ứng phụ**
- Rotate quanh tâm riêng từng cấu kiện (góc ngẫu nhiên cố định theo cấu kiện, không giật khi kéo).
- Bounce (nhún kích thước khi kết thúc). Pop và Implode có thể cần co giãn; xem câu hỏi 3.

**0.22.0: chọn nhóm trên SketchUp (chỉ đọc)**
- Chọn trực tiếp trên khung nhìn, lấy nhóm và component cấp ngoài cùng.
- Phím G để chuyển sang chế độ chọn nhóm (giống D5).

**Ngoài phạm vi các bản trên (để sau, chỉ khi bạn yêu cầu):** Camera Movement, nhiều "shot" như D5, LiveSync, chuyển động trong SketchUp thật.

## 5a. Quyết định đã chốt (Roadmap v3)

1. **Ẩn trước khi bắt đầu:** segment **mới** mặc định ẩn trước khi bắt đầu. Video cũ (bước đã có) giữ nguyên hành vi hiện (luôn hiện).
2. **Đơn vị khoảng cách:** theo đơn vị của file SketchUp đang hoạt động (`model.options` đơn vị). Lưu nội bộ bằng mm như hiện tại; chuyển sang đơn vị hiển thị khi nhập và xuất.
3. **Pop và Implode:** để sau 0.21.0, khi phần co giãn kích thước đã kiểm tra.

**Quyết định bổ sung cho 0.19.0 (đã chốt):**
- **Timeline là nguồn chính** của segment (cấu kiện, thời điểm, thời lượng, nhịp, easing). Bảng "Thứ tự lắp" đọc và ghi qua segment, không còn là nguồn riêng.
- **Một cấu kiện được nằm trong nhiều segment** (nhân bản rồi chạy lại). Vì vậy không còn mô hình "mỗi nhóm một số thứ tự".

**Hệ quả cần xử lý trong 0.19.0:**
- Chuyển dữ liệu cũ: khi mở model chưa có segment, các bước hiện tại thành segment bằng `fromLegacySteps` (đã có, đã test).
- Thuộc tính `order` cũ trên từng nhóm: giữ để đọc dữ liệu cũ; khi lưu segment, không ghi `order` nữa (chỉ ghi `VGD_DiagramPhasing`).
- Mã định danh: `persistent_id`. Khi cấu kiện không tìm thấy (đã xóa, gộp nhóm), báo rõ trong hộp thoại và bỏ khỏi segment, không tự đoán.

**Việc kỹ thuật còn mở trước 0.18.0:** kiểm tra API định danh cấu kiện bền qua lần lưu (`persistent_id`) có trong SketchUp 2022 không. Phải kiểm tra trước khi ghi dữ liệu segment.

## 5. Việc cần bạn chốt

1. **Mặc định ẩn trước khi bắt đầu:** D5 mặc định ẩn, nhưng video VGD hiện tại luôn hiện. Đề xuất: segment **mới** mặc định ẩn trước khi bắt đầu; các video cũ giữ nguyên hành vi (hiện). Bạn đồng ý không?
2. **Đơn vị khoảng cách:** D5 hiển thị theo m. VGD hiện dùng mm. Đề xuất: hiển thị theo đơn vị đang dùng trong SketchUp (m, cm hoặc mm), lưu nội bộ bằng mm. Bạn chọn đơn vị nào làm mặc định?
3. **Mẫu Pop và Implode:** cần co giãn kích thước. Đề xuất đưa vào sau 0.21.0, khi có phần co giãn đã kiểm tra. Bạn đồng ý không?

## 6. Việc chưa xác minh

- Mọi hành vi trong hộp thoại SketchUp thật, kể cả kéo thả trên timeline.
- Mốc thời gian trong bản tóm tắt: chưa đối chiếu được với video gốc.
- Hiệu năng khi có nhiều segment và nhiều làn: chưa thử.
