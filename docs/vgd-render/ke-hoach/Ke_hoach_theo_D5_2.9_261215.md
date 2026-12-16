# Kế hoạch sửa và bổ sung VGD Render theo D5 Render 2.9 (15/12/2026)

Đối chiếu VGD Render 0.20.0-beta.45 (nhánh `claude/vgd-render-dev`) với bộ tính năng D5 Render tính đến bản 2.9.
Bản này thay cho phần "Gợi ý thứ tự làm tiếp" trong `D5_checklist_261215.md`.

> **Quy tắc của anh (15/12/2026):** "không làm địa hình nhé. chỉ làm môi trường thôi, địa hình nó thuộc dựng hình rồi,
> quy tắc là chỉ để render và làm video. không dựng hình gì cả (trừ phần đặt đèn,rải cây cỏ)".
> Nghĩa là VGD Render không tạo hay nắn khối, mặt, địa hình. Được làm: môi trường (trời, mây, sương, thời tiết, HDRI),
> vật liệu, camera, hậu kỳ, xuất ảnh / video, đặt đèn, rải cây cỏ. Mục nào trái quy tắc này thì gạch, không làm.
>
> **Anh đã chốt:** chuột theo D5 (beta.46, thêm bấm đúp chuột trái phóng tới vật); Q giữ như cũ (Q xuống, E lên);
> thứ tự A, B, C rồi D; đợt D bỏ địa hình.

## 1. Tóm tắt

1. D5 2.9 ra ngày 26/10/2024. Sau đó có 2.10 (3/2025), 2.11 (7/2025), 3.0 (1/2026). Mốc ở đây là mọi thứ có tới 2.9.
2. Chỗ lệch dễ lộn tay nhất: **mỗi Scene của D5 lưu luôn môi trường và hậu kỳ**, còn VGD mới lưu camera và tỉ lệ khung.
   Kế đó là phím (Q / E, Shift, Alt + V, Z, L, I) và bảng Hậu kỳ (phơi sáng nằm ở bảng Camera, nhiệt độ màu không theo độ K).
3. Một số mục trong checklist cũ có từ 2.10 trở lên, nay để **ngoài phạm vi**: chiếu song song, đèn đĩa, IES, trời đêm,
   mây thể tích, biển, nhóm scene, tạo thành phố. Path tracing là của 2.10 nhưng mình đã làm, khử nhiễu là anh yêu cầu: giữ.
4. Đề nghị 4 đợt: A sửa sai lệch (beta.46 tới 48), B tính năng thiếu dễ làm (beta.49 tới 53), C môi trường (beta.54 tới 55),
   D việc nặng để anh cân nhắc (decal, người đi theo đường...). ~~Địa hình~~: bỏ theo quy tắc của anh.

## 2. Nguồn

Đọc ngày 15/12/2026:

1. Ghi chú phát hành chính thức trên diễn đàn D5:
   - Danh sách bản: https://forum.d5render.com/t/release-notes-of-d5-render/5791
   - 2.7: https://forum.d5render.com/t/what-s-new-in-d5-render-2-7/31125
   - 2.8: https://forum.d5render.com/t/what-s-new-in-d5-render-2-8/34492
   - 2.9: https://forum.d5render.com/t/what-s-new-in-d5-render-2-9/38759
   - 2.10: https://forum.d5render.com/t/what-s-new-in-d5-render-2-10/54126
   - 2.11: https://forum.d5render.com/t/what-s-new-in-d5-render-2-11/60053
   - 3.0: https://forum.d5render.com/t/what-s-new-in-d5-render-3-0/68270
2. Bài tin bản 2.9: https://www.cgchannel.com/2024/10/dimension-5-techs-releases-d5-render-2-9
3. Tài liệu D5 (bản hiện hành, không ghi theo số bản):
   - Danh sách scene: https://docs.d5render.com/user-guide/resource/what-is-the-scene-list
   - Hậu kỳ: https://docs.d5render.com/user-guide/effect/what-effects-can-each-of-the-parameters-in-post-processing-achieve
   - Điều hướng: https://docs.d5render.com/user-guide/view/navigation
   - Phím tắt mặc định: https://docs.d5render.com/user-guide/preference/how-to-view-and-change-the-default-shortcuts
   - Giao diện: https://docs.d5render.com/getting-started/d5-workflow/interface-shortcuts-camera
4. Phần VGD Render đối chiếu từ code và README trên nhánh (beta.45, chưa thử SketchUp thật).

## 3. Chỗ chưa chắc

1. **Tài liệu D5 là bản hiện hành (3.x), không ghi từng mục có từ bản nào.** Em chỉ chắc một mục thuộc 2.9 trở về trước
   khi ghi chú phát hành ghi nó ra đời trước 2.9, hoặc bản 2.10 trở lên ghi là "tối ưu" (tức đã có từ trước).
   Mục nào chỉ dựa vào tài liệu thì em ghi "(tài liệu)".
2. **Scene lưu môi trường và hậu kỳ, hai chế độ "Lưu riêng" / "Áp cho tất cả":** có trong tài liệu; em tin có từ trước 2.9
   nhưng không thấy ghi chú phát hành nào ghi rõ bản. Riêng **nhóm scene** ghi rõ là của 2.11, nên ngoài phạm vi.
3. **Điều hướng 2.9:** bản 3.0 gộp Xoay quanh và Bay thành kiểu "Tự do". Bản 2.9 còn ba kiểu Xoay quanh / Bay / Đi bộ,
   đổi bằng Alt + V. VGD đang làm theo kiểu "Tự do" (đọc tài liệu mới). Em không có tài liệu riêng của 2.9 về nút chuột
   từng kiểu, nên phần chuột **cần anh xác nhận theo tay anh quen** (mục 5.1).
4. **Phím Q / E:** trang phím tắt ghi "W A S D Q E: tiến, lùi, trái, phải, lên, xuống", tức Q lên, E xuống. VGD đang để
   ngược (Q xuống, E lên). Anh thử D5 2.9 trên máy anh xem Q là lên hay xuống giúp em.
5. **Phím 1 tới 4 thêm đèn:** trang phím tắt hiện hành ghi "phím số 1 tới 4 không còn thêm đèn", tức bản cũ có. Em đoán
   2.9 còn, nên VGD giữ.
6. **LUT, viền nét (outline), chế độ đất sét:** trang Hậu kỳ không nhắc. Em không chắc D5 2.9 có trong bảng Hậu kỳ, nên
   không đưa vào đợt sửa sai lệch, chỉ để ở đợt D.

## 4. Ngoài phạm vi (chỉ có từ 2.10 trở lên)

| Tính năng | Bản D5 | VGD | Xử lý |
|---|---|---|---|
| Path tracing | 2.10 (thử), 2.11 (chính thức) | Có, beta.41, chỉ khi xuất | Đã làm: giữ |
| Khử nhiễu path tracing | D5 không có nút riêng | Có, beta.44 | Anh yêu cầu: giữ |
| Trời đêm: trăng, sao, Ngân Hà | 2.10 | Không | Bỏ khỏi kế hoạch |
| Tạo thành phố từ OpenStreetMap | 2.10 | Không | Bỏ |
| Xóa nhiều scene một lần | 2.10 | Không | Bỏ |
| Chiếu song song, công cụ Align Views | 2.11 | Không | Bỏ (checklist cũ có đề nghị, nay rút) |
| Đèn đĩa, IES, hướng chiếu cho đèn mảng và đèn dải | 2.11 | Không | Bỏ |
| Bù phơi sáng khi tự phơi sáng | 2.11 | Không | Bỏ (chỉ làm tự phơi sáng bật / tắt) |
| Nhóm scene, Ctrl + G trong danh sách scene | 2.11 | Không | Bỏ |
| Đường đi tự vẽ (Custom Path), đích nhìn cho đoạn video | 2.11 | Không | Bỏ |
| Biển, mây thể tích, sương tối ưu | 3.0 | Không | Bỏ |
| Màu nền tùy ý cho hậu kỳ, kênh Material ID cho outline | 3.0 | Không | Bỏ |
| Kiểu điều hướng "Tự do" | 3.0 | VGD đang theo kiểu này | Xem mục 3.3 và 5.1 |
| Cột bên co giãn, độ phân giải HDRI | 3.0 | Không | Bỏ |
| AI (Post-AI, Style Transfer, Text to 3D, Material Snap...), D5 Teams, Showreel, XR Tour, DLSS / FSR | 2.7 tới 3.0 | Không | Ngoài tầm (cần máy chủ AI, đám mây, card đồ họa riêng) |

## 5. Bảng đối chiếu với D5 2.9

Chữ: **Có**, **Một phần**, **Thiếu**. Cột "Sai lệch": chỗ mình đã có nhưng cách làm, bố cục, phím hay tên khác D5 2.9.

### 5.1 Điều hướng và phím

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Ba kiểu Xoay quanh / Bay / Đi bộ, Alt + V để đổi | Hai kiểu Tự do / Đi bộ, chọn trong bảng Điều hướng | Không có Alt + V; gộp Xoay quanh và Bay như 3.0 | beta.46: thêm Alt + V đổi kiểu (giữ Tự do nếu anh muốn) |
| Chuột: theo tài liệu 3.0, chuột phải xoay quanh (Xoay quanh) hoặc nhìn quanh (Bay), Shift + chuột phải dời | Chuột giữa xoay quanh (như SketchUp), Shift + chuột giữa dời, chuột phải nhìn quanh | Khác D5, giống SketchUp | **Hỏi anh** giữ kiểu SketchUp hay đổi theo D5, hay cho chọn |
| Q lên, E xuống (trang phím tắt) | Q xuống, E lên | **Ngược** (chưa chắc, mục 3.4) | beta.46 sau khi anh xác nhận |
| Shift nhanh gấp 4, Space chậm, Shift + Space gấp 2 | Shift gấp 3, Space chậm | Hệ số khác, thiếu Shift + Space | beta.46 |
| Z: phóng tới vật đang chọn | Không | Thiếu phím | beta.46 |
| L: ẩn / hiện mọi dấu (đèn, camera...) | Dấu đèn chỉ tự ẩn khi xuất | Thiếu phím | beta.46 |
| Alt + L (2.9): hiện tầm đèn (bán kính, góc nón) | Không | Thiếu | beta.46 |
| I: hút vật liệu | Có nút Chọn vật liệu, không phím | Thiếu phím | beta.46 |
| M: thư viện; 1 tới 4: thêm đèn | M, 1 tới 4 có | Khớp | Giữ |
| F: mặt trước, T: mặt bằng, P: phối cảnh | P đang là "tắt 2 điểm tụ" | Trùng phím P khác nghĩa; F / T cần chiếu song song (2.11) | beta.46: P về phối cảnh thường (đã gần đúng), không làm F / T |
| Shift + H, ~ (ẩn cột) | Có (làm từ beta.26) | Khớp | Giữ |
| Ctrl + Z hoàn tác trong cửa sổ render | Hoàn tác bằng Ctrl + Z của SketchUp | Khác chỗ bấm | Ghi chú, không sửa (dữ liệu nằm trong model SketchUp) |

### 5.2 Scene và camera

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Scene lưu camera (vị trí, góc mở, 2 điểm tụ, tỉ lệ khung, DOF, mặt cắt gần) | Lưu vị trí, góc mở, 2 điểm tụ, tỉ lệ khung (beta.45) | DOF, mặt cắt gần dùng chung | beta.47 |
| **Scene lưu môi trường (mặt trời, bầu trời, sương) và hậu kỳ** (tài liệu) | Dùng chung cho cả model | **Lệch lớn**: đổi scene không đổi giờ nắng, hậu kỳ | beta.47 |
| Chế độ "Lưu riêng từng scene" / "Áp cho tất cả" | Không | Thiếu | beta.47 |
| Nút Cập nhật scene, chấm tím báo đã cập nhật | Có nút Cập nhật (chỉ camera) | Không có dấu đã cập nhật | beta.47 |
| Chép / dán thông số môi trường và hậu kỳ sang scene khác | Không | Thiếu | beta.47 |
| Scene lưu trạng thái ẩn / hiện đối tượng | Scene SketchUp tự lưu ẩn hiện; góc nhìn lưu trong Render thì không | Một phần | Ghi chú, không làm (đã nhờ Scene SketchUp) |
| Hiệu ứng chuyển cảnh khi đổi scene (bật / tắt) | Nhảy thẳng tới góc mới | Thiếu hiệu ứng và công tắc | beta.47 |
| Camera PiP góc phải dưới (Advanced Camera, 2.6) | Không | Thiếu | Đợt D |
| Xoay nghiêng camera (roll) | Không | Thiếu (VGD cố ý giữ trục đứng) | Không làm, trừ khi anh cần |

### 5.3 Hậu kỳ (bảng Effects)

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Phơi sáng nằm trong Hậu kỳ, lưu theo scene | Nằm ở bảng Camera, dùng chung | Chỗ đặt khác | beta.48: chuyển sang Hậu kỳ (bảng Camera để lối tắt) |
| Tự phơi sáng (bật / tắt) | Không | Thiếu | beta.48 |
| Tương phản, Vùng sáng (Highlight), Vùng tối (Shadow) | Có Tương phản; thiếu hai cái kia | Thiếu | beta.48 |
| Cân bằng trắng theo độ K (mặc định 6500 K) và Tint | "Nhiệt độ" từ -1 tới 1, không Tint | Tên và đơn vị khác | beta.48 (model cũ đổi tự động sang K) |
| Bão hòa | Có | Khớp | Giữ |
| Bloom | Có | Khớp | Giữ |
| Lóa ống kính (Lens Flare) | Không | Thiếu | beta.48 |
| Lệch màu viền (Chromatic Aberration) | Không | Thiếu | beta.48 |
| Tối viền | Có | Khớp | Giữ |
| Lóa cầu vồng quanh mặt trời (2.8, chỉ khi dùng bầu trời mẫu) | Không | Thiếu | beta.48 nếu còn sức, không thì đợt C |
| Độ nét (Sharpen) | Có (VGD thêm) | D5 2.9 đưa độ nét vào Post-AI | Giữ |
| AO, phản chiếu màn hình, ánh sáng hắt, SMAA | Có | D5 không để người dùng chỉnh như vậy (tự động) | Giữ, là phần riêng của VGD |

### 5.4 Ánh sáng

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Đèn điểm, rọi, mảng, dải; đổi loại đèn và hướng (2.7) | Có | Cần kiểm lại có đổi loại đèn tại chỗ chưa | beta.53 kiểm và bổ sung nếu thiếu |
| Đèn sân khấu, máy chiếu (widget, 2.9 cho đặt phím) | Không | Thiếu | Đợt D |
| Ánh sáng thể tích (tài sản 2.7) | Không | Thiếu | Đợt C |
| Tụ quang mặt trời (Sunlight Caustics, 2.8) | Không | Thiếu | Không làm (raster không làm nổi, path tracing đã có một phần) |

### 5.5 Môi trường

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Mặt trời theo vị trí, ngày giờ; bầu trời mẫu; HDRI, màu trời cho HDRI (2.8) | Có (trừ màu trời cho HDRI) | Hướng Bắc chưa thử chắc | Thử trên SketchUp thật |
| Sương, hiệu ứng Tyndall (tia sáng qua sương) | Sương theo tầm nhìn | Thiếu tia sáng | Đợt C |
| Mưa, tuyết (2.10 ghi "tối ưu", nên 2.9 đã có) | Không | Thiếu | beta.55 |
| Mây trên bầu trời mẫu, gió (tài liệu) | Không | Thiếu | beta.54 |

### 5.6 Vật liệu

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Mẫu vật liệu, bộ ảnh PBR, trải UV, gồ ghề (displacement có từ 2.8) | Có 7 mẫu, có ô gồ ghề | Gồ ghề mới là normal, chưa đẩy mặt thật | Đợt D |
| Vật liệu bán trong, "chịu ánh sáng" (2.8) | Có kính, không có tùy chọn này | Một phần | Đợt D |
| Bộ vật liệu mới 2.9 (gạch, sàn, vải, đất) | Thư viện online Poly Haven, ambientCG | Nguồn khác, không chép thư viện D5 | Giữ |
| Ghi lại vào vật liệu SketchUp | Có (anh dặn giữ) | D5 không có | Giữ |

### 5.7 Xuất, video, hàng chờ

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Ảnh kênh trong suốt (2.7, có màu) | Không | Thiếu | beta.50 |
| Hàng chờ: thêm nhiều scene một lần (2.7 "tối ưu hàng chờ") | Thêm từng việc | Thiếu | beta.49 |
| Mẫu video (2.7): bay vòng, đẩy tới, lia... | Video chỉ bay giữa các góc đã lưu | Thiếu | beta.51 |
| Video theo đoạn (shot), mỗi đoạn có khung khóa, dòng thời gian | Video là một chuỗi góc nhìn, mỗi đoạn cùng thời lượng | Cách làm khác | beta.51 (thời lượng riêng từng đoạn); dòng thời gian đầy đủ để đợt D |
| **Diễn hoạt lắp ráp (Phasing, 2.9) nằm trong chế độ Video** | Có ở chế độ Sơ đồ lắp ráp (từ VGD Diagram): rơi, nâng, gom, nổ, xoay, nảy, ease | Chỗ đặt khác; tham số gần như khớp | Đợt D: hỏi anh có cần đưa vào Video của Render không |
| Ảnh 360°, ảnh tới 16K | 360° có; tới 8K | 16K chưa | Không làm (bộ nhớ trình duyệt trong SketchUp có hạn) |

### 5.8 Thư viện, đặt mô hình, rải

| D5 2.9 | VGD beta.45 | Sai lệch | Việc |
|---|---|---|---|
| Đặt ngẫu nhiên (Random Placement, phím U, 2.9): cỡ, xoay, vị trí ngẫu nhiên khi đặt | Không | Thiếu | beta.52 |
| Rải: tỉ lệ từng loại cây dạng thanh, sửa nhiều loại một lần (2.9) | Tới 6 loại, chia đều, không chỉnh tỉ lệ | Thiếu tỉ lệ | beta.52 |
| Cọ vẽ cây, rải theo đường (công cụ Plant) | Không | Thiếu | Đợt D |
| Mặt cắt / hộp cắt (Section, widget) | Không | Thiếu | beta.53 |
| ~~**Địa hình (tính năng chính của 2.9):** nắn bằng cọ, ảnh độ cao, sơn 6 lớp đất~~ | Không | Thiếu | **Bỏ**: dựng hình, trái quy tắc của anh |
| Hạt (lửa, khói), người và xe đi theo đường | Không | Thiếu | Đợt D |
| Yêu thích, thông tin tài sản | Yêu thích có (beta.35) | Gần khớp | Giữ |

## 6. Kế hoạch chia đợt

Thứ tự: sửa sai lệch dễ lộn tay trước, rồi tính năng thiếu dễ làm, rồi môi trường, việc nặng để sau.
Mỗi bản vẫn theo quy trình cũ: test tái hiện trước, tự test đạt mới qua bản kế, không gộp main, không phát hành.

### Đợt A: sửa sai lệch (làm trước)

1. **beta.46 Phím và chuột theo D5 2.9** (anh chốt: chuột theo D5, thêm bấm đúp chuột trái phóng tới vật, Q giữ như cũ)
   - Đang làm trong beta.46: chuột như D5 và bấm đúp phóng tới vật. Q xuống / E lên giữ nguyên.
   - Phần phím còn lại dưới đây để bản sau của đợt A (chưa làm):
   - Shift gấp 4, Shift + Space gấp 2.
   - Alt + V đổi kiểu điều hướng; Z phóng tới vật đang chọn; L ẩn / hiện mọi dấu; Alt + L tầm đèn; I hút vật liệu.
   - Chuột: làm theo câu trả lời của anh (giữ kiểu SketchUp, đổi theo D5, hoặc cho chọn trong bảng Điều hướng).
   - Bảng "Phím và chuột" ghi lại cho đúng.
   - Rủi ro: anh đã quen tay với bản VGD hiện tại thì đổi phím sẽ lộn ngược lại một thời gian. Hộp thoại HtmlDialog có
     thể không nhận Alt + phím trên Windows (Alt mở menu SketchUp); chưa thử được, nếu không nhận thì đổi sang phím khác.
2. **beta.47 Scene lưu môi trường và hậu kỳ như D5**
   - Mỗi góc nhìn / Scene lưu: mặt trời, bầu trời, sương, hậu kỳ, DOF, mặt cắt gần (đã có tỉ lệ khung từ beta.45).
   - Công tắc "Lưu riêng từng scene" / "Áp cho tất cả"; nút Cập nhật có dấu đã cập nhật; Chép / Dán thông số;
     bay chuyển cảnh khi đổi scene, có công tắc tắt.
   - Model cũ chưa có dữ liệu theo scene: dùng thiết lập chung như bây giờ, không đổi gì cho tới khi anh bấm Cập nhật.
   - Rủi ro: **đây là thay đổi hành vi lớn nhất**; dữ liệu mỗi Scene ghi thêm vào model (vài KB mỗi scene, chấp nhận
     được). Ảnh HDRI lưu theo scene thì chỉ lưu tên ảnh, không chép ảnh. Hàng chờ và video phải đọc thông số của
     đúng scene khi xuất. Khó vừa.
3. **beta.48 Bảng Hậu kỳ theo D5**
   - Phơi sáng chuyển sang Hậu kỳ, thêm Tự phơi sáng, Vùng sáng, Vùng tối, Cân bằng trắng (K) và Tint, Lóa ống kính,
     Lệch màu viền; Lóa cầu vồng nếu kịp.
   - Model cũ: "Nhiệt độ" -1..1 đổi sang độ K, ảnh trông như cũ.
   - Rủi ro: Tự phơi sáng cần đo độ sáng khung hình mỗi lúc (tốn thêm một lượt vẽ nhỏ); ảnh xuất từng mảnh phải dùng
     chung một mức phơi sáng, không thì lệch sáng giữa các mảnh. Lóa ống kính cần biết mặt trời có bị che không.

### Đợt B: tính năng thiếu, làm được trong plugin

4. **beta.49 Hàng chờ thêm nhiều scene một lần**: tick chọn nhiều scene, thêm vào hàng chờ theo thứ tự, mỗi việc mang
   thông số của scene đó (cần beta.47). Dễ.
5. **beta.50 Ảnh nền trong suốt**: PNG có kênh alpha (bầu trời thành trong suốt), thêm kênh "Trong suốt" vào ảnh kênh.
   Rủi ro: phản chiếu và bloom ở mép vật có thể ra viền; path tracing cần thêm một lượt riêng.
6. **beta.51 Mẫu video và thời lượng từng đoạn**: mẫu Bay vòng quanh, Đẩy tới, Lia ngang, Nâng lên; mỗi đoạn tự đặt
   số giây. Rủi ro thấp (dùng lại bộ xuất MP4 có sẵn).
7. **beta.52 Đặt ngẫu nhiên và tỉ lệ trong vùng rải**: phím U bật / tắt cỡ, xoay ngẫu nhiên khi đặt mô hình; vùng rải có
   tỉ lệ từng loại (thanh kéo). Dễ.
8. **beta.53 Mặt cắt và hộp cắt; kiểm đổi loại đèn tại chỗ**: mặt cắt chỉ cắt trong khung render (không đụng model
   SketchUp), lưu theo scene. Rủi ro: bóng đổ và phản chiếu của phần bị cắt phải bỏ theo, path tracing cần cắt riêng.

### Đợt C: môi trường

9. **beta.54 Mây và gió**: lớp mây trên bầu trời mẫu (độ dày, độ phủ); gió làm cây thư viện đung đưa nhẹ.
   Rủi ro: mây phải khớp với ánh sáng bầu trời; cây đung đưa làm path tracing nhòe.
10. **beta.55 Mưa, tuyết, tia sáng qua sương**: hạt mưa, tuyết trong khung xem và video; tia nắng (Tyndall) bằng hậu kỳ.
    Rủi ro: tuyết phủ mặt (trắng mặt ngửa) khó làm đẹp; tia nắng làm bằng hậu kỳ chỉ đúng khi mặt trời trong khung.

### Đợt D: việc nặng, anh chọn có làm hay không

- ~~**Địa hình** (nắn bằng cọ, ảnh độ cao, sơn nhiều lớp)~~: **bỏ**, vì là dựng hình. Cần địa hình thì dựng trong
  SketchUp (Sandbox) rồi phủ vật liệu ở Render.
- **Diễn hoạt lắp ráp trong chế độ Video**: đưa phần Sơ đồ lắp ráp vào Video như D5 2.9. Khó vừa, đụng cả phần Sơ đồ.
- **Dòng thời gian video có khung khóa** như D5. Nặng.
- **Camera PiP, đèn sân khấu, máy chiếu, cọ vẽ cây, rải cây theo đường, hạt lửa khói, người xe đi theo đường.**
  (Rải cây theo đường chỉ dùng đường có sẵn trong model, không vẽ đường mới trong Render.)
- **Vật liệu: gồ ghề thật, bán trong chịu ánh sáng, decal, triplanar, xáo UV.**
- **LUT, viền nét, chế độ đất sét** (chưa chắc D5 2.9 có, mục 3.6).

## 6b. Bổ sung sau khi đọc tên gọi trong D5 3.1 trên máy anh (15/12/2026)

Nguồn: `D5_tham_khao_bo_sung_261215.md` (chỉ tên gọi, bố cục đọc từ file chữ của D5 3.1.1). Máy anh là 3.1, mốc làm
vẫn là 2.9: mục nào chưa chắc có ở 2.9 thì ghi "đối chiếu 2.9" và hỏi anh trước khi làm. Bỏ Terrain, Ocean, City,
Path (đường tự vẽ, 2.11), chiếu song song / isometric (2.11), trời đêm có trăng sao (ngoài 2.9).

| Mục | D5 (tên trong file chữ) | VGD hiện tại | Đưa vào |
|---|---|---|---|
| Lăn chuột khi đang đi | Lăn khi đang di chuyển đổi tốc độ | Phải giữ chuột phải + lăn | Bản phím còn lại của đợt A |
| Đổi kiểu điều hướng | Alt đổi preset điều hướng | Nút Bay / Đi bộ | Đợt A (thay "Alt + V" trong mục 6) |
| Ẩn mọi bảng | F9 | Phím riêng từ beta.26 | Đợt A, đối chiếu 2.9 |
| Khung xem nhẹ / hủy xem thử | F2 (Smooth), F12 hủy render preview | Mức Thấp / Vừa / Cao | Đợt A, đối chiếu 2.9 |
| Về góc trước, khóa điều hướng | Back to Previous View, Lock Navigation | Không | Đợt A |
| Chọn theo group | G chọn theo model / group | Công cụ Chọn đối tượng | Đợt A, nhỏ |
| Tiêu cự, nghiêng máy | Focal Length cạnh FOV, Roll, Eye Level | FOV, cao mắt; chưa có mm và nghiêng | beta.47 (Scene lưu cùng) |
| Lấy nét | Set Focus (bấm chọn điểm nét), Follow Focus | DOF nhập khoảng cách | beta.47 |
| Hậu kỳ | Color Grading (toàn ảnh / vùng tối / giữa / sáng), LUT có Intensity, Vignette, Outline | Có tối góc; chưa có cân màu theo vùng | beta.48 (cân màu); LUT, Outline đợt D |
| Ảnh kênh | Sky Mask, AO, Material ID, Reflection, Z Depth, EXR | Độ sâu, Vùng vật liệu, Vùng đối tượng, AO | beta.50 (thêm Mặt nạ trời cùng nền trong suốt); EXR đợt D |
| Video | Add Current View (Alt + C), Watermark, xuất chuỗi ảnh, chọn khung / giây | Có khung / giây; chưa có chuỗi ảnh, dấu ảnh | beta.51 |
| Mặt trời, HDRI | Follow HDRI, Softness; HDRI: Area of Effect (chiếu sáng / nền / cả hai), Temperature, Saturation | Có xoay, lật HDRI | Đợt C, đối chiếu 2.9 |
| Mây, sương, mưa | Mây: Amount, Speed, Direction, Height, Thickness, Density, Cast Shadow, Seed, mẫu Cumulus / Stratus / Clear Blue Sky. Sương: Volume Light, Start Distance, Falloff. Mưa: Puddle; tuyết: Snow Flake Size | Có sương thường | beta.54-55 lấy đúng tên và bố cục này |
| Mùa | Seasons: Date, Global Tint | Không | Đợt C, đối chiếu 2.9 |
| Đèn | Gobo, Visible in Reflection, đơn vị cd / lm, Source Radius | Chưa có Gobo, đơn vị | Đợt D (Gobo), đơn vị đối chiếu 2.9 |
| Rải cây | Probability từng loại, chọn vùng theo vật liệu / model, Seed, tối đa 15 loại; ngẫu nhiên mặc định cỡ 80-120%, xoay ±20° | Tới 6 loại, có gieo lại | beta.52 (tỉ lệ, 15 loại, mặc định ngẫu nhiên như D5); vẽ cây bằng cọ đợt D |
| Vật liệu | Clear Coat, loại SSS / Foliage / Grass / Water | Chưa có | Đợt D |
| Hiển thị | Light / Wireframe / Clay | Chưa có | Đợt D (đã ghi) |

## 7. Câu hỏi đã trả lời (15/12/2026)

1. Chuột: **theo D5**; thêm bấm đúp chuột trái phóng tới vật.
2. Q / E: **giữ như cũ** (Q xuống, E lên).
3. Thứ tự: **A, B, C rồi D**.
4. Đợt D: **bỏ địa hình**; quy tắc chỉ render và làm video, không dựng hình (trừ đặt đèn, rải cây cỏ).
