# VGD Structure

Quy tắc chung của repo: xem `CLAUDE.md` ở gốc repo. File này chỉ ghi phần riêng của plugin, và chỉ ghi điều kiểm chứng được từ mã hoặc tài liệu của plugin. Số phiên bản không ghi ở đây vì dễ lỗi thời: xem nơi giữ phiên bản ở mục "Thông tin plugin".

## Thông tin plugin

- Tên extension: VGD Structure. Namespace: `VGD::Structure`. Id dự kiến trong catalog của Center: `structure` (chưa thêm, thêm khi phát hành).
- Loader: `runtime/vgd_structure.rb` (nạp `vgd_structure/loader`).
- Phiên bản: hằng `VERSION` trong `runtime/vgd_structure.rb`. Tiêu đề README phải khớp. Đóng gói cần `RELEASE_NOTES_v<x.y.z>.md` (bản beta dùng chung ghi chú của bản chốt).
- SketchUp tối thiểu: 2022. Dữ liệu lưu mm.
- Dữ liệu trong model: dictionary `VGD_STRUCT` (dữ liệu nguồn của plugin và dữ liệu riêng trên khối dựng ra), cộng `VGD_BIM_ID` / `VGD_BIM_SOURCE` theo hợp đồng cầu nối (`docs/vgd_bim/BRIDGE.md`).

## Cấu trúc

- `runtime/vgd_structure/loader.rb`: danh sách `FILES` (thứ tự nạp, dùng chung cho lúc mở SketchUp và `VGD::Structure.reload`).
- `runtime/vgd_structure/`: `core/` logic thuần (`*_plan.rb` lập kế hoạch, `*_types.rb` loại, `levels.rb` và `state.rb` kiểm tra dữ liệu), `*_builder.rb` dựng hình, `panel.rb` cửa sổ, `su_*.rb` phần đọc / vẽ trong SketchUp, `html/` giao diện. Vai trò từng file: `docs/vgd_structure/CHI_TIET_MA.md` mục "Vai trò từng file".
- `dev/`: `run_tests.rb`, các `test_*.rb`, `test_ui.cjs`, `fake_sketchup.rb` (SketchUp giả lập), `ui_validate.rb`, `ui_fixture.rb`, `package.py`, `stubs/`.
- Kế hoạch và đặc tả: `docs/vgd_structure/PLAN.md`, `docs/vgd_structure/SPEC.md`.

## Kiểm thử

Từ `plugins/VGD_Structure`: `ruby dev/run_tests.rb`, và `node dev/test_ui.cjs` (Playwright, đặt `VGD_PLAYWRIGHT_MODULE` nếu cần). Test dùng SketchUp giả lập; phần dựng hình thật chưa xác minh trong SketchUp.

## Đóng gói

Từ gốc repo: `python plugins/VGD_Structure/dev/package.py <phiên bản>`. File `.rbz` và `outputs/` không đưa vào git.

## Tài liệu đọc trước khi sửa

- `docs/vgd_structure/PLAN.md` (kế hoạch, quyết định đã chốt), `docs/vgd_structure/SPEC.md` (dữ liệu và quy tắc hình học), `docs/vgd_bim/BRIDGE.md` (hợp đồng cầu nối).
- `docs/vgd_structure/CHI_TIET_MA.md`: chi tiết từng tính năng (hàm, khóa dữ liệu, quyết định đã chốt). **Đọc đúng mục của phần sắp sửa trước khi sửa**, không cần đọc cả file: `grep -n '^## ' docs/vgd_structure/CHI_TIET_MA.md` rồi đọc từ dòng đó. Đổi hành vi thì cập nhật mục tương ứng trong cùng commit.

| Sắp sửa | Mục trong `CHI_TIET_MA.md` |
|---|---|
| Lưới, ký hiệu trục | Lưới trục và ký hiệu |
| Cột, dầm | Cột; Dầm |
| Tường, nối góc, nhiều lớp | Tường; Nối góc tường; Tường nhiều lớp |
| Cửa, vách kính | Cửa; Vách kính |
| Sàn, trần, lỗ sàn, lớp hoàn thiện | Sàn và trần; Lỗ sàn; Hoàn thiện sàn, trần |
| Móng, mái, cầu thang, phòng | Móng; Mái; Cầu thang; Phòng |
| Phần tử tự do, xiên, đa giác | Phần tử tự do, xiên và đa giác |
| Đề xuất, dựng tất cả | Đề xuất; Dựng tất cả |
| VGD ID, nối BIM | Nối VGD BIM |
| Vẽ, sửa, nhận đối tượng trong SketchUp | Liên kết SketchUp; Vẽ trực tiếp trong SketchUp; Sửa trong SketchUp; Nhận đối tượng SketchUp thường |
| Mặt bằng, công cụ, cây dự án, ghi chú | Mặt bằng; Cây dự án; Nét 2D và ghi chú; Giao diện kiểu Revit |
| Mặt cắt, mặt đứng | Mặt cắt 2D; Mặt đứng 2D |
| Xem trước (ghost) | Xem trước khi vẽ |

## Quy tắc riêng

Dữ liệu và dựng hình
- Quy tắc hình học (vị trí cột lọt trong khung lưới: cột giữa tâm trên giao điểm, cột biên và cột góc tiếp giáp trục biên; dầm cùng cốt với sàn (đỉnh dầm bằng đỉnh sàn), sàn lọt lòng giữa dầm; không chồng khối) nằm ở `docs/vgd_structure/SPEC.md` mục 4 và 5; khi viết mã chỉ giữ ở MỘT bảng hằng số có giải thích, không rải trong nhiều chỗ.
- Mỗi tầng là riêng (cao độ, quy cách, phần đề xuất); không gom tầng giống nhau.
- Mỗi lần dựng là MỘT thao tác hoàn tác; kiểm tra lại mọi dữ liệu người dùng trước khi ghi vào model; không đụng dictionary của plugin khác; VGD ID do VGD_BIM cấp, plugin không tự sinh.
- Dữ liệu `VGD_STRUCT` là nguồn đúng; dựng lại thì hình theo dữ liệu, giữ VGD ID cũ.
- Mọi dữ liệu từ giao diện qua `State.normalize!` (và `Levels.*!`) trước khi đụng model; lập kế hoạch toàn bộ TRƯỚC khi mở thao tác. Dữ liệu cũ thiếu khóa mới vẫn phải đọc được; khóa tùy chọn chỉ lưu khi có.
- Một nguồn: vị trí, lỗi, cảnh báo đều từ các `*Plan` của Ruby; xem trước, dựng, kiểm tra, thống kê cùng dùng kế hoạch đó.
- Thêm loại phần tử: types + picks + plan + builder + preview + tab, builder tách `prepare` (không đổi model) và `apply` (KHÔNG gọi `start_operation`).
- Trường mới làm đổi hình dựng ra phải thêm vào `ModelSync::FP_FIELDS` hoặc `FP_OPTIONAL`, không thì trạng thái báo sai là "khớp".
- Mỗi loại một nhóm riêng theo tầng (kind): dựng, xóa, dọn mồ côi chỉ đụng kind của chính nó, bỏ qua nhóm khóa.
- `WallPlan.place_openings` là nguồn duy nhất kiểm vị trí cửa; `pos` tính từ đầu tường CHƯA nối góc. Mọi nơi gọi `WallPlan` / `CeilingPlan` phải truyền `opening_types`, gọi `SlabPlan` phải truyền `stair_types`.
- Cột, dầm, tường theo cốt kết cấu; cao trần và ngưỡng cửa theo cốt hoàn thiện. Đừng đổi riêng lẻ (`test_structure_levels.rb`). Đỉnh dầm bằng đỉnh sàn (chủ dự án chốt).
- `core/checker.rb` chỉ ĐỌC; kiểm tra thêm phải đi qua các `*Plan` để lỗi và cảnh báo có một nguồn.
- Tag theo bộ mẫu của BIM (`Schema::TAGS`, `GRID_TAG`), tag và nét người dùng đã chọn giữ nguyên.
- `bridge_registry.rb` là bản sao GIỐNG HỆT `plugins/VGD_BIM/runtime/vgd_bim/core/bridge.rb`: sửa một nơi phải sửa nơi kia (`test_bridge.rb` kiểm). Đổi khóa hay đơn vị `dims` phải đổi cả `plugins/VGD_BIM/runtime/vgd_bim/core/structure_source.rb`.

Giao diện
- Mọi thay đổi dữ liệu trên giao diện đi qua `VGDS.mutate` (`app.js`). Khoảng giá trị ở JS phải khớp hằng số Ruby. `UI::HtmlDialog` không có `prompt()`; không dùng `confirm()`.
- Công cụ mới: thêm vào `COMMANDS`, `TOOL_TAB` (và `TOOL_PANEL` nếu là công cụ vẽ) trong `plan_view.js`.
- Hướng cửa `flip` / `mirror`: đổi cách hiểu phải đổi cả ba nơi (Ruby dựng, `drawOpening`, `swingGhost`). Cách đặt tên mã ô / nhịp nằm ở cả `app.js` và `plan_modify.js`.
- Vùng chọn do SketchUp đẩy sang (`viaSU`) không được gửi ngược lại.
- Giao diện dùng bộ theme chung `html/vgd-theme/` (bản sao do `tools/sync_vgd_theme.py` chép, không sửa tay). Tùy chọn bật / tắt là `<input type="checkbox" class="vgd-switch-input">` (nút gạt 40 × 22), ô tick của danh sách / bảng là `vgd-checkbox`. Mã màu hex chỉ nằm ở khối `:root` đầu `html/style.css` (token `--st-*`: màu bản vẽ khớp tag mẫu VGD BIM, không đổi theo theme); CSS dùng `var(--st-...)`, các file JS vẽ đọc token bằng `getComputedStyle` (không viết hex trong JS). Ngoại lệ: màu mặc định của lớp trong `app.js` (`FINISH_FN`, `WALL_FN`) là dữ liệu cho `<input type=color>`. `dev/test_ui.cjs` kiểm tra các điều này.
