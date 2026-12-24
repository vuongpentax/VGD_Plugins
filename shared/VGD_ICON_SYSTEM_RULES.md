# VGD Icon System — Quy tắc thiết kế HTML preview

Tài liệu này ghi lại các quy tắc cho bộ icon đang được duyệt trong [`VGD_ICON_SYSTEM_PREVIEW.html`](VGD_ICON_SYSTEM_PREVIEW.html). Đây là đặc tả cho preview; chưa tự động thay SVG hoặc icon trong runtime của các plugin.

## 1. Nguyên tắc chung

- Dùng SVG `viewBox="0 0 24 24"` cho icon lệnh.
- Giữ nét chính đồng nhất, stroke `1,0` (đã chốt 13/12/2026, bằng nét logo Center cũ), đầu nét và góc nối bo tròn (`stroke-linecap: round`, `stroke-linejoin: round`).
- Các đoạn tạo thành cùng một hình phải nối đúng điểm; tránh khe hở ngoài ý muốn, nét đè lên nhau và chi tiết quá nhỏ.
- Glyph không có nền hoặc khung trang trí. Chỉ vẽ hình vật thể hay dấu hiệu cần thiết để hiểu chức năng.
- Giữ hình đơn giản, vẫn nhận ra được ở cỡ 16–24 px. Một icon chỉ nên có một ý chính.
- Icon chính của mỗi plugin giữ hình đã chốt; icon lệnh có thể dùng modifier nhỏ để chỉ thao tác.

## 2. Màu và chế độ sáng/tối

Màu áp dụng cho icon trong preview, không thay thế toàn bộ token giao diện plugin.

| Vai trò | Nền sáng | Nền tối |
|---|---|---|
| Nét chính | `#292B2D` | `#F1EDE6` |
| Điểm nhấn | **Nâu đồng VGD** `#B48963` | **Nâu đồng VGD** `#B48963` |
| Nền toolbar xem trước | Xám sáng `#D8D7D4` | Xám than `#292B2D` |

- Điểm nhấn giữ nguyên `#B48963` ở cả hai theme.
- Icon đã có trong plugin vẫn dùng `#A67C58`. Đồng bộ các icon này là việc riêng, làm từng plugin sau khi duyệt.
- Nét chính đổi từ than `#292B2D` sang trắng ngà `#F1EDE6` khi chuyển từ sáng sang tối.
- Các mảng của logo Center cũng đổi màu theo theme để giữ tương phản.

## 3. Quy tắc riêng đã chốt

- **VGD Dim:** chỉ một đường dim ngang, có hai chân gióng đi xuống và dấu endpoint; không vẽ box hoặc vật thể đo. Đường dim nằm phía trên.
- **Smart Dim:** giữ biểu tượng đo đơn giản và thêm tia sét nhỏ để gợi thao tác nhanh.
- **VGD Center:** dùng lại logo cũ đã chốt khi làm Center; bỏ nền vuông, chỉ đổi màu cho phù hợp theme. Không tự vẽ lại thành biểu tượng khác.
- **Dọn tag con:** dùng silhouette tag dễ nhận diện, có lỗ tag và dấu cập nhật bên trong.
- **Thư viện model:** dùng ghế ở phối cảnh isometric.
- **Xuất ảnh phụ:** thể hiện ba hình ảnh/texture xếp lớp.
- **Lưu/cập nhật view:** dùng hình camera chính của VGD Scenes, thêm dấu cập nhật nhỏ ở góc.
- **Library:** phương án icon vật liệu xếp lớp A đã được chọn; không đưa phương án B trở lại preview.

## 4. Thẻ và bố cục HTML preview

- Dùng cùng kích thước glyph và vùng đệm để các icon cân bằng khi đặt cạnh tên lệnh.
- Thẻ preview có thể có nền giao diện sáng/tối; quy tắc “không nền” áp dụng cho glyph bên trong, không áp dụng cho thẻ trình bày.
- Thanh toolbar mẫu phải dùng cùng bộ path với gallery và hàng thử kích thước để tránh các bản vẽ lệch nhau.
- Duy trì nút đổi theme để xem cả hai bảng màu.

## 5. Khi cập nhật bộ icon

1. Sửa đường dẫn SVG trong `paths` của file preview.
2. Xem icon trong gallery, toolbar và ở các cỡ 16/24/32 px.
3. Chuyển qua cả nền sáng và tối; kiểm tra tương phản, nét nối, nét chồng và khoảng cách.
4. Chỉ sau khi được duyệt mới xuất hoặc đồng bộ icon vào plugin runtime.

## 6. Phong cách logo và icon đã chốt (cập nhật 08/12/2026)

Nguồn sự thật là `VGD_ICON_SYSTEM_PREVIEW.html` (bộ SVG chung, mọi icon nằm trong `paths`). Người dùng duyệt từng plugin qua ảnh xem trước rồi mới đồng bộ vào runtime; không tự sửa SVG trong plugin khi chưa được duyệt.

- **Hình dạng:** lưới 24 × 24, nét 1,0 bo tròn, không nền, một ý chính mỗi icon. Nét viền dùng màu nét chính, phần "dữ liệu / thao tác" dùng nét nhấn nâu đồng `#B48963`.
- **Không chồng nét:** hai nét không nối với nhau phải cách nhau ít nhất khoảng 1,2 đơn vị (tính cả bề dày nét). Lỗi từng gặp: dòng dữ liệu chạm viền đáy ngôi nhà (BIM), mũi tên xoay đè lên hình vuông (Xoay map), vòng xoáy đặc trong tag (Dọn tag con). Luôn xem icon ở cỡ phóng to 4 lần và ở 16 px.
- **Biểu tượng plugin nên có hình riêng:** BIM = ngôi nhà + danh sách dữ liệu có chấm đầu dòng. Công cụ của plugin kế thừa hình của plugin (Đổi tên = khung tên + con trỏ gõ chữ, Soạn tag = thẻ tag có lỗ treo, Quét/kiểm tra = tài liệu + kính lúp).
- **Logo VGD (khối đa diện, ô cửa mở, mặt cong bên phải):** lưới 180 × 180, không có nền vuông. Nét viền 6, các mặt phẳng tô tông trung tính, riêng mặt trên bên phải và bậc cửa dưới cùng màu `#B48963`. Màu tô các mặt theo biến `--logo-top / --logo-left / --logo-right / --logo-inner`:
  - Nền tối: `#292B2D`, `#222426`, `#343638`, `#191A1B`; nét `#F1EDE6`.
  - Nền sáng: `#FFFFFF`, `#E9E4DC`, `#F3F0EA`, `#D6D0C6`; nét `#292B2D`. Không dùng các mảng đậm của logo Center trên nền sáng vì quá đen.
  - Logo chỉ dùng cỡ lớn; ở 16 px chi tiết bị mờ, nên dùng icon đơn giản trên toolbar.
- **Icon VGD Center chính là logo VGD** (một hình duy nhất, id `center` trong preview). Không còn logo Center riêng.
- **Quy trình làm với người dùng:** làm theo từng plugin (VGD và BIM xong trước), xuất PNG xem trước có cả nền sáng và tối ở cỡ 64/32/24/16 px, người dùng duyệt rồi mới làm plugin tiếp theo. Công cụ vẽ chỉ cần Python + `cairosvg`, không bắt buộc VectorCraft.
- **Việc còn lại:** các plugin đã có đủ icon trong bộ chung; còn xuất SVG vào runtime từng plugin (đổi `#A67C58` sang `#B48963`, tăng phiên bản theo `CLAUDE.md`).
- **Nét 1,0 đã chốt (13/12/2026):** mọi nét về 1,0 trên lưới 24 (tương đương 7,5 trên lưới logo 180). Bộ 61 icon trong `VGD_ICON_SYSTEM_PREVIEW.html` đã theo chuẩn này; xem thêm mục 7-9 (rà soát, định dạng xuất SVG/PDF, cỡ và canh giữa). Phần xuất SVG riêng từng icon vào runtime plugin làm ở phiên khác, chưa đồng bộ.

## 7. Rà soát icon theo plugin (09/12/2026)

Đã có trong bộ chung: Dim, Cabinet, Cabinet Draw (8 nút), Library, Image Importer, Scenes, BIM (6), Center (= logo VGD), Reference (icon chính), Structure (lưới trục + 9 công cụ vẽ), Transform (3 nút), Render (icon chính + 3 nút đồng bộ; Diagram gộp vào Render, id `diagram` giữ cho chế độ Sơ đồ lắp ráp). Nhóm icon Library `fit` dùng chung hình Auto Scale.

Chưa có icon, nên không cần vẽ: VGD Package (chỉ có menu), VGD DC Exporter (chỉ có menu), các mục menu của Reference và Library (Dán ảnh, Ẩn/Hiện tất cả, Thêm nguồn online...).

Chưa đồng bộ vào runtime: các id `cd_*`, `st_*`, `tf_*`, `ref`, `diagram`, `bim_pick`, `bim_qty` mới chỉ nằm trong bản xem trước, chờ người dùng duyệt.
- **Hút tag / Đổ tag (BIM):** lấy đúng hình của con trỏ có sẵn trong plugin (`plugins/VGD_BIM/runtime/vgd_bim/assets/cursors/tag_sample.svg` là ống hút có vòng tròn điểm hút, `tag_paint.svg` là thùng sơn nghiêng có giọt sơn). Chỉ đổi sang nét 1,0 và hai màu chuẩn, không vẽ lại hình. Trước khi vẽ icon cho một chức năng, luôn tìm icon hoặc con trỏ đã có trong plugin và giữ hình đó.
- **Nét cong phải mượt:** dùng cung tròn hoặc Bézier liên tục (hai đoạn nối nhau có cùng hướng tiếp tuyến tại điểm nối); không xấp xỉ đường cong bằng nhiều đoạn thẳng. Chỗ nhọn chủ ý (đỉnh giọt, góc thùng, mũi tên) thì giữ góc. Đã sửa giọt sơn và thân thùng của icon Đổ tag theo quy tắc này.
- **Thứ tự vẽ (nét nhấn nằm dưới, cả nền sáng và tối):** trong mỗi icon, mọi phần nét nhấn nâu đồng `#B48963` được vẽ trước, nét chính vẽ sau, nên nét chính luôn đè lên nét nhấn ở chỗ giao nhau. Khi thêm icon mới trong `paths`, đặt các phần `class="accent"` / `class="fill-accent"` đứng trước các phần `class="outline"`. Logo VGD (mảng tô nhiều lớp) giữ thứ tự riêng.

## 8. Định dạng khi đưa icon vào plugin SketchUp

Theo tài liệu SketchUp Ruby API (`UI::Command#small_icon=`, `large_icon=`): từ SketchUp 2016 dùng ảnh vector; Windows dùng SVG, Mac dùng PDF (từ SketchUp 2027 Mac mới dùng được SVG). Một file vector dùng được cho cả icon lớn (32 × 32, chừa lề 4 px) và nhỏ (24 × 24). Vì repo hỗ trợ SketchUp 2022 trở lên nên **không cần PNG**.

- Xuất **SVG** cho Windows và **PDF** cho Mac (chọn theo `Sketchup.platform == :platform_win`).
- SVG đưa vào plugin phải ghi màu trực tiếp trên từng phần tử (`stroke="#292B2D"`), không dùng thẻ `<style>`, lớp CSS, biến CSS `var(--...)`, gradient, filter hay clip-path vì bộ vẽ SVG của SketchUp trên Windows không hỗ trợ. Nên ghi `width="24" height="24"` trên thẻ `<svg>`.
- Hộp thoại HTML trong plugin có thể dùng SVG trực tiếp, kể cả biến CSS.
- Bản `paths` trong file xem trước dùng lớp CSS để đổi sáng / tối; khi xuất sang plugin phải đổi thành màu cố định (nền sáng `#292B2D`, nền tối `#F1EDE6`, nhấn `#B48963`).
- **Chỉ dùng nét, không tô đặc:** mọi hình trong icon là nét (đường viền hoặc đường), không tô đặc (ví dụ giọt sơn của Đổ tag là đường viền rỗng, không phải giọt đặc). Ngoại lệ: logo VGD (các mảng phẳng của khối). Điểm tròn nhỏ dùng nét rỗng hoặc nét cực ngắn đầu tròn.
- **Đổ tag (thùng sơn nghiêng):** giữ hình con trỏ cũ; hai cạnh cong (góc trên trái và góc dưới phải của thân thùng) chỉ cong nhẹ, bán kính nhỏ, đoạn thẳng dài hơn.
- **Icon còn tô đặc, chưa đổi sang nét (09/12/2026):** `dim` (hai chấm đầu), `trace` (ba điểm neo), `cd_resize` (điểm neo), `ref` (đầu ghim), `tf_move` / `tf_rotate` (chấm giữa), `tf_scale` (ô nhỏ tô mờ). Chờ người dùng quyết định, riêng bộ Transform người dùng yêu cầu giữ hình kiểu cũ.
- **Ngoại lệ thứ tự vẽ:** khi chính hình nhấn là vật nằm phía trên (ví dụ kính lúp đè lên tờ giấy trong icon Quét / kiểm tra), vẽ nét nhấn sau cùng để nó nằm trên; nét của vật phía dưới được cắt hở quanh vật đó (không tô nền che) để nhìn rõ chỗ chồng.
- **Đổ tag:** hình lon sơn dùng lại đúng hình gốc của con trỏ trong plugin (`tag_paint.svg`), không biến thành lon đứng hay lon nghiêng tự vẽ. Đã thử lon đứng, lon nghiêng 45° và lon cong nhẹ; người dùng chọn hình gốc.

## 9. Cỡ và canh giữa (chuẩn đồng đều, 09/12/2026)

Để các icon đứng cạnh nhau không bị to nhỏ, mọi icon trong lưới 24 × 24 đo bằng khung bao thực tế (đã tính cả bề dày nét), rồi chuẩn hóa như sau:

- **Diện tích tương đương:** căn bậc hai của (rộng × cao) của khung bao ≈ **17** (cho phép 15,5 đến 17,5). Icon vuông thì khoảng 17 × 17. Icon dẹt (ngang) và icon cao hẹp được phóng nhẹ lên (tối đa khoảng 1,14 lần) để không nhỏ hơn hẳn các icon vuông.
- **Giới hạn cạnh dài:** cạnh dài nhất của khung bao không quá **20** (lề tối thiểu 2 mỗi bên). Hình nào quá to (ống hút, lon sơn) được thu nhỏ lại.
- **Canh giữa:** tâm khung bao của icon nằm ở (12, 12), lệch không quá 0,5.
- **Bề dày nét không đổi:** khi phóng hoặc thu một icon, bề dày nét vẫn là 1,0 (bù lại bằng cách chia bề dày cho hệ số phóng). Icon nào cần phóng hoặc thu thì bọc trong một nhóm `<g transform="translate() scale()">`; không sửa từng tọa độ.
- **Kiểm tra:** dùng ảnh khung lưới (ô 24 × 24 và vùng an toàn 20 × 20 nét đứt) để xem các icon cạnh nhau, rồi đo lại khung bao bằng script. Khi thêm icon mới, đo và chuẩn hóa theo đúng các bước trên. Script nằm trong `shared/icon-update/` (`normalize.py` chuẩn hóa, `keyline.py` dựng ảnh khung lưới, `measure.py` đo).
- **Ngoại lệ:** logo VGD (id `center`) cho cạnh dài đến 20 vì có hình cao; bề dày nét của logo thu theo hệ số phóng (khoảng 0,9) chứ không bù lại.

## 10. VGD Render (13/12/2026)

- VGD Diagram gộp vào **VGD Render** (toolbar VGD RND). Biểu tượng chính `render` = khối hộp isometric + mặt trời nét nhấn (gợi "render có ánh sáng"); ba nút `rd_sync` (Đồng bộ sang Render: hai cung tròn, mũi tên nét nhấn), `rd_live` (LiveSync: hai cung tròn có mũi tên + tia sét nét nhấn), `rd_view` (Đồng bộ góc nhìn: máy quay, ống kính nét nhấn).
- Tham khảo ý hình của Material Symbols (Google): `deployed_code` + `light_mode`, `sync`, `bolt`, `videocam`; vẽ lại theo chuẩn VGD (nét 1,0, không tô, cỡ và canh giữa mục 9), không chép path của Google.
- Đã xuất vào runtime VGD Render (SVG nền sáng, màu ghi trực tiếp). Thanh tiêu đề hộp thoại dùng logo VGD (`vgd_logo_light.svg` / `vgd_logo_dark.svg`, đổi theo theme) như VGD Scenes.
- `rd_light` (Đặt đèn, 14/12/2026): bóng đèn nét chính + năm tia nét nhấn, tia vẽ trước bóng (mục 7), tia cách bóng 2,2 đơn vị tính từ tâm nét; đuôi đèn tách khỏi bóng (không chồng nét); chuẩn hóa cỡ theo mục 9 (tương đương 17,2, tâm 12; 11,9). Đã xuất vào runtime VGD Render (`ui/light.svg`). Bốn icon còn lại của Render đã đo lại: đúng thứ tự vẽ và cỡ; `rd_view` hơi nhỏ (tương đương 15,2) vì cạnh ngang đã chạm giới hạn 20, giữ nguyên.

## 11. VGD Claude Chat (24/12/2026)

- Biểu tượng chính `claude_chat` = bong bóng chat nét chính, bên trong có hai mắt nét nhấn, phía trên có ăng ten nét nhấn (gợi "trợ lý"). Chủ dự án chọn trong 5 mẫu. Không dùng logo hay biểu tượng của hãng AI nào.
- Chuẩn hóa cỡ theo mục 9 (tương đương 17,3, tâm 12; 12). Đã xuất vào runtime VGD Claude Chat (`icon.svg`, SVG nền sáng, màu ghi trực tiếp).
