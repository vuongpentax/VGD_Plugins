---
ten: Ket noi MCP voi SketchUp
ap_dung_cho: moi cong cu (Megasu, ZSU, KSU, SketchUp goc deu di qua ket noi ni)
nguon: tai lieu luong MCP viet theo may anh (Windows 11, SketchUp 2027, da chay that), anh gui ngay 2026-12-21
doc_khi: cai MCP cho SketchUp lan dau; khong noi duoc SketchUp; loi token, uvx, eval_ruby; truoc khi chay ma Ruby trong SketchUp; bat loi, qua han, chia viec lon thanh nhieu luot
file_lien_quan: [00_Muc_luc.md, 01_Quy_tac_chung.md, 03_Bai_hoc.md, 06_Cach_lam_viec_va_chay_code.md, Megasu/Megasu_Cong_cu.md]
---

# Kết nối MCP với SketchUp (cập nhật 24/12/2026)

Cách AI (Claude Code, Claude Desktop, Cursor...) nối vào SketchUp để vẽ. Theo tài liệu luồng MCP viết trên máy anh (Windows 11, SketchUp 2027), đã chạy thật **[CT 21/12/2026]**.

1. **File ni có:** mô hình kết nối (mục 1), việc anh làm một lần (mục 2), cài phía AI (mục 3), kiểm tra (mục 4), công cụ MCP có sẵn (mục 5), quy tắc khi dùng (mục 6), lỗi hay gặp (mục 7), ví dụ thử (mục 8), chạy `eval_ruby` an toàn: đọc kết quả, bắt lỗi, quá hạn, chia lượt (mục 9), an toàn (mục 10).
2. **Không có ở đây:** cách gọi lệnh Megasu (`Megasu/Megasu_Cong_cu.md` Phần E), quy tắc dựng chung (`01_Quy_tac_chung.md`).
3. **Đường dẫn:** `<tên>` là tên tài khoản Windows trên máy. Không ghi tên thật, không ghi token vào bộ sổ tay (repo công khai).

## 1. Mô hình kết nối

```
AI (Claude, Cursor...)  ->  MCP server "sketchup-mcp2" (Python, chạy bằng uvx)
                        ->  plugin trong SketchUp (cổng 127.0.0.1:9876, có token)
                        ->  SketchUp vẽ
```

1. Plugin **MCP for SketchUp** (gói `sketchup-mcp2`, bản 0.5.0) cài trong SketchUp.
2. MCP server là chương trình Python, AI mở bằng `uvx sketchup-mcp2==0.5.0`.
3. Hai bên nói chuyện qua cổng nội bộ **127.0.0.1:9876**, chỉ máy này vào được, có **token** bảo vệ.

## 2. Việc anh làm một lần (AI không tự làm)

1. Cài plugin **MCP for SketchUp** (file `.rbz`): Extensions > Extension Manager > Install Extension. AI không tự cài.
2. Khởi động lại SketchUp, mở một file.
3. Bật server: Extensions > MCP Server > Start Server (cổng 9876).
4. Trong cài đặt plugin, bật **Enable Ruby evaluation** nếu muốn AI gọi plugin khác (Megasu, ZSU, KSU) và vẽ bằng mã Ruby. Tắt nếu chỉ cho dùng công cụ có sẵn ở mục 5.1.
5. Token nằm ở `%APPDATA%\MCPforSketchUp\auth_token` (64 ký tự). Không dán token vào chat, không đưa vào file cấu hình dùng chung, không đưa lên GitHub.

## 3. Cài phía AI

### 3.1 Cài uv (bộ chạy Python)

PowerShell:

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

`uvx.exe` nằm ở `C:\Users\<tên>\.local\bin\uvx.exe`.

### 3.2 File chạy đọc token lúc mở (khuyên dùng)

Tạo `sketchup_mcp.ps1` (vd trong thư mục `.claude` của người dùng). Token đọc từ file của plugin mỗi lần chạy, không nằm trong cấu hình:

```powershell
# Đọc token từ file của plugin, không lưu token trong cấu hình
$env:SKETCHUP_MCP_TOKEN = (Get-Content (Join-Path $env:APPDATA 'MCPforSketchUp\auth_token') -Raw).Trim()
# Để Python và cache của uv ngoài AppData (uv trong AppData từng lỗi khi chạy từ app)
$env:UV_PYTHON_INSTALL_DIR = Join-Path $env:USERPROFILE '.uv-mcp\python'
$env:UV_CACHE_DIR = Join-Path $env:USERPROFILE '.uv-mcp\cache'
$env:UV_TOOL_DIR = Join-Path $env:USERPROFILE '.uv-mcp\tools'
& (Join-Path $env:USERPROFILE '.local\bin\uvx.exe') --python 3.12 'sketchup-mcp2==0.5.0'
```

### 3.3 Khai báo MCP server

1. **Claude Code, Claude Desktop** (`~/.claude.json` hoặc `claude_desktop_config.json`), mục `mcpServers`:

```json
{
  "mcpServers": {
    "sketchup": {
      "type": "stdio",
      "command": "C:\\WINDOWS\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
      "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
               "-File", "C:\\Users\\<tên>\\.claude\\sketchup_mcp.ps1"],
      "env": { "SKETCHUP_MCP_TIMEOUT": "120" }
    }
  }
}
```

2. Hoặc một dòng cho Claude Code:

```powershell
claude mcp add sketchup --scope user -- powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File C:\Users\<tên>\.claude\sketchup_mcp.ps1
```

3. **Ứng dụng AI khác** (Cursor, Windsurf...): cùng `command` và `args`, chỉ khác tên file, mục cấu hình. App không chạy được file `.ps1` thì khai báo thẳng, token chỉ dán trên máy riêng:

```json
{ "command": "uvx", "args": ["--python", "3.12", "sketchup-mcp2==0.5.0"],
  "env": { "SKETCHUP_MCP_TOKEN": "<token, chỉ dán trên máy riêng>", "SKETCHUP_MCP_TIMEOUT": "120" } }
```

4. `SKETCHUP_MCP_TIMEOUT=120`: số giây chờ tối đa mỗi lệnh. Lệnh chờ hộp thoại SketchUp sẽ quá hạn (mục 7).

## 4. Kiểm tra kết nối

1. SketchUp đang mở, server đã Start Server.
2. Mở lại ứng dụng AI để nạp MCP.
3. Gọi `get_version`, rồi `get_model_info`. Trả về số phiên bản và tên file là đã nối.

## 5. Công cụ MCP có sẵn

1. **Công cụ có kiểu sẵn:** `create_component`, `transform_component`, `delete_component`, `list_components`, `find_components`, `get_component_info`, `set_material`, `create_layer`, `list_layers`, `get_selection`, `boolean_operation`, `chamfer_edge`, `fillet_edge`, `create_mortise_tenon`, `export_scene`, `undo`, `get_model_info`, `get_version`, `get_viewport_screenshot` (SketchUp 2026 trở lên).
2. **`eval_ruby`:** chạy mã Ruby trong SketchUp. Vẽ được mọi thứ và gọi được plugin khác (`Megasu::Commands.run`...). Cần bật Enable Ruby evaluation (mục 2.4).
3. **Đơn vị:** công cụ có kiểu sẵn dùng **mm** và độ, tọa độ thế giới. Ruby SketchUp dùng **inch**: đổi bằng `.mm` (vd `100.mm`) và `.to_mm`.

## 6. Quy tắc khi dùng kết nối

1. **Đúng file:** gọi `get_model_info` trước, kiểm `Sketchup.active_model.path` đúng file cần sửa. `active_model` là tab đang mở; anh có thể đổi tab giữa chừng (SketchUp 2027 mở nhiều model bằng tab), nên kiểm lại trước mỗi việc lớn.
2. **Không đụng file anh đang làm** nếu anh chưa dặn. Việc lớn: lưu bản sao rồi làm trên bản sao.
3. **Một lần Ctrl+Z:** mọi thay đổi bằng Ruby bọc trong `model.start_operation('Tên', true)` ... `model.commit_operation`, để anh hoàn tác một lần. Đối tượng Megasu vẫn không xóa được bằng Ctrl+Z (`01_Quy_tac_chung.md` mục 4.7).
4. **Lưu file:** nhắc anh Ctrl+S thường xuyên. Chỉ tự lưu (`model.save`) khi anh cho phép.
5. **LayOut:** không đổi camera, tên, thứ tự các scene đã dùng trong LayOut.
6. **Kiểm sau khi dựng:** chụp `get_viewport_screenshot` để tự xem, đọc bounds của vật vừa tạo.
7. Vật giống nhau làm component, tên ngắn, kích thước tròn (`01_Quy_tac_chung.md` mục 3).
8. Plugin cài sẵn (Megasu, ZSU, KSU) dùng qua lệnh của chúng, không giải mã mã nguồn.
9. Không in token ra chat, không đưa token vào dịch vụ bên ngoài.

## 7. Lỗi hay gặp

| Triệu chứng | Nguyên nhân, cách xử lý |
|---|---|
| Không nối được, quá hạn | Chưa bấm Start Server, hoặc cổng 9876 bị chiếm. Kiểm Extensions > MCP Server. |
| Lỗi xác thực, 401 | Token sai hoặc đã đổi sau khi cài lại plugin. Đọc lại `auth_token`, mở lại ứng dụng AI. |
| `uvx` báo lỗi thư mục ảo trong AppData | Đặt `UV_PYTHON_INSTALL_DIR`, `UV_CACHE_DIR`, `UV_TOOL_DIR` ra `C:\Users\<tên>\.uv-mcp` như mục 3.2. |
| `eval_ruby` bị từ chối | Chưa bật Enable Ruby evaluation. |
| Lệnh treo 120 giây | SketchUp đang hiện hộp thoại chờ người bấm (vd ZSU Tạo ván khi có mặt đang chọn). Nhờ anh bấm OK. |
| `eval_ruby` báo quá hạn hoặc stale socket | SketchUp có thể vẫn chạy xong và commit. Không gửi lại ngay; gọi công cụ chỉ đọc để kiểm trước (mục 9.4). |
| Công cụ chỉ chạy khi rê chuột, bấm thật | Vài plugin (VGD Cabinet Draw, ZSU Tạo ván) cần chuột thật, phải điều khiển máy (computer use). Hỏi anh trước khi chiếm chuột. |
| Không có `get_viewport_screenshot` | SketchUp cũ hơn 2026. |
| Mất kết nối giữa chừng | SketchUp khởi động lại thì MCP đứt, mất phần chưa lưu. Bật lại Start Server, mở lại ứng dụng AI (`01_Quy_tac_chung.md` mục 4.3). |

## 8. Ví dụ thử: hộp 100 x 100 x 100 mm bằng `eval_ruby`

Chạy mã `sua.rb` ở `06_Cach_lam_viec_va_chay_code.md` mục B4 (đã chạy trên máy anh [CT]). Ra `them 1, 100.0 x 100.0 x 100.0 mm` là kết nối tốt; Ctrl+Z một lần là hết hộp.

## 9. Chạy `eval_ruby` an toàn: đọc kết quả, bắt lỗi, chia lượt

Nguồn: tài liệu Ruby API chính thức (ruby.sketchup.com, trang `Sketchup::Model`, `Geom::BoundingBox`) và mô tả công cụ trong mã gói `sketchup-mcp2` 0.5.0, đọc ngày 23/12/2026 **[TL]**. Mã hộp thử ở `06_Cach_lam_viec_va_chay_code.md` mục B4 đã chạy trên máy anh [CT] (nhánh lỗi gọi `abort_operation` có chạy qua hay chưa thì chưa rõ); phần trả JSON và lượt gọi Megasu trong mã mẫu mục 9.6 **chưa chạy thử [SL]**; chạy được thì đổi nhãn và ghi vào `03_Bai_hoc.md`. Phần chống văng theo lỗi cụ thể chờ anh gửi ảnh báo lỗi.

### 9.1 Đọc kết quả trả về

1. `eval_ruby` trả về `.to_s` của **biểu thức cuối cùng**. `puts`, `p` không về tới AI. [TL]
2. Dòng cuối của mã luôn là một giá trị gọn: `require 'json'` ở đầu, cuối cùng `kq.to_json`. Không để dòng cuối trả cả mảng entity hay model (chuỗi dài, khó đọc).
3. Hash kết quả nên có: `viec` (tên việc), `ok` (true/false), `buoc` (bước đang làm), số vật thêm, kích thước và góc bằng mm, `id` (`persistent_id`) để lượt sau tìm lại, `loi` khi hỏng.
4. Số đo trả bằng mm, làm tròn: `v.to_mm.round(1)`.
5. Không `def` hàm, không đặt hằng số (tên viết hoa) trong mã gửi đi: chúng thành toàn cục trong SketchUp và ở lại tới khi tắt SketchUp. [TL] Dùng biến thường hoặc `lambda`.

### 9.2 Kiểm sau khi dựng

1. **Đếm:** `m.entities.size` trước và sau. Số ni chỉ đếm cấp ngoài cùng (như `get_model_info`); vật trong group thì đếm `g.entities.size`. [TL]
2. **Kích thước:** `bb = g.bounds`; `bb.width` là theo X, `bb.height` theo Y, `bb.depth` theo Z; góc nhỏ nhất `bb.min`. [TL] Group nằm trong group khác thì bounds tính theo hệ trục của group cha.
3. So với số dự định. Lệch thì dừng, báo anh, không làm lượt sau.
4. Chụp `get_viewport_screenshot` để tự xem (mục 6.6).
5. Lượt sau tìm lại vật: `m.find_entity_by_persistent_id(id)` (có từ SketchUp 2017). [TL]

### 9.3 Bắt lỗi để model không dở dang

1. Mỗi lượt sửa model một operation: `m.start_operation('Tên', true)`, rồi `begin` ... `m.commit_operation` là dòng cuối trong `begin`, rồi `rescue StandardError => e` gọi `m.abort_operation`. Tham số `true` là `disable_ui`, tài liệu khuyên luôn bật. [TL]
2. `abort_operation` bỏ mọi thay đổi từ `start_operation`, thường gọi trong `rescue`. [TL] Chỉ gọi khi operation của mình còn mở; không gọi sau khi đã commit.
3. Không dùng operation trong suốt (tham số thứ tư `transparent = true`): tài liệu dặn không bao giờ abort operation trong suốt, vì hủy luôn operation trước nó. [TL]
4. Operation không lồng được: mở operation mới khi cái cũ chưa đóng thì cái cũ tự đóng. [TL] Hệ quả: lệnh Megasu, ZSU gọi bên trong operation của mình có thể tự mở operation riêng, lúc đó abort không còn hủy được phần trước [SL]. Nên gọi lệnh plugin ở **lượt riêng**, không bọc trong `start_operation` của mình (mẫu 9.6).
5. Thoát nhóm (`m.active_path = nil`) làm **trước** `start_operation`: đổi nhóm đang mở thì API tự mở, đóng operation trong suốt, không sửa hình cùng operation được. [TL]
6. Bắt `StandardError`, không bắt `Exception` (để lỗi hệ thống vẫn dừng mã).
7. Lỗi cú pháp không bắt được bằng `rescue` vì mã chưa chạy; lỗi về dạng `[mã] thông báo` kèm tên lớp lỗi. [TL] Model chưa đổi: sửa mã rồi gửi lại.
8. Đối tượng Megasu không xóa được bằng Ctrl+Z (`01_Quy_tac_chung.md` mục 4.7), nên `abort_operation` có thể cũng không gỡ được [SL]. Lượt gọi Megasu hỏng: đếm lại, còn sót thì báo anh.

### 9.4 Quá hạn và mất kết nối

1. Quá hạn (mặc định 60 giây, máy anh đặt `SKETCHUP_MCP_TIMEOUT=120`) thì MCP cắt kết nối, nhưng **SketchUp không dừng**: lượt đó vẫn chạy tiếp và có thể vẫn commit. [TL]
2. Không gửi lại ngay, dễ dựng đôi. Gọi công cụ chỉ đọc trước (`get_model_info`, `find_components` theo tên) để biết lượt trước đã vào chưa, rồi mới quyết. Báo lỗi "stale socket" (SketchUp vừa khởi động lại) cũng làm như rứa. [TL]
3. Treo do hộp thoại chờ người bấm: mục 7.

### 9.5 Chia việc lớn thành nhiều lượt

1. Mỗi lượt một việc trọn, một operation có tên rõ (anh thấy trong Edit > Undo). Gợi ý cỡ lượt: một loại cấu kiện của một tầng, hoặc một phòng.
2. Mỗi lượt nên xong trong vài giây, xa mức quá hạn. Lượt đầu làm nhỏ để đo thời gian, rồi mới tăng. Chưa đo trên máy anh nên chưa có số giới hạn (chưa rõ).
3. Giữa hai lượt: đọc JSON, kiểm số lượng và kích thước (9.2). Sai thì dừng, không làm lượt sau. Không dùng `sleep` trong mã gửi đi: mã chạy trên luồng chính, `sleep` làm SketchUp đứng hình [SL]. Nghỉ giữa lượt là chờ kết quả và chụp màn hình xong rồi mới gửi lượt sau.
4. Trước lượt gọi lệnh Megasu, ZSU: `m.active_path = nil`. Sau khi lệnh xong (kể cả các bước Enter, gõ số nếu lệnh cần): `m.select_tool(nil)` để về công cụ Select [TL], rồi mới lượt sau.
5. Không sửa trực tiếp dữ liệu của đối tượng tham số Megasu, ZSU (thuộc tính, từ điển, hình bên trong) bằng Ruby, vì mất tham số (`01_Quy_tac_chung.md`). Chỉ dùng các cách gọi đã ghi trong file công cụ (vd Megasu D13, D14).
6. Sau vài lượt, nhắc anh Ctrl+S (mục 6.4); không tự lưu.

### 9.6 Mã mẫu trả JSON [SL, chưa chạy thử]

Lượt dựng bằng Ruby (cùng cái hộp ở mục 8, thêm bước đang làm và `id`):

```ruby
require 'json'
m = Sketchup.active_model
m.active_path = nil if m.active_path   # thoát hết nhóm, trước operation
truoc = m.entities.size
kq = { viec: 'HOP_THU', ok: false, buoc: 'bat dau' }
m.start_operation('Hop thu', true)
begin
  kq[:buoc] = 've mat day'
  g = m.entities.add_group
  f = g.entities.add_face([0,0,0],[100.mm,0,0],[100.mm,100.mm,0],[0,100.mm,0])
  f.reverse! if f.normal.z < 0
  kq[:buoc] = 'day khoi'
  f.pushpull(100.mm)
  g.name = 'HOP_THU'
  bb = g.bounds
  kq.merge!(ok: true, buoc: 'xong', id: g.persistent_id,
            them: m.entities.size - truoc,
            kich_thuoc_mm: [bb.width, bb.height, bb.depth].map { |v| v.to_mm.round(1) },
            goc_mm: bb.min.to_a.map { |v| v.to_mm.round(1) })
  m.commit_operation                   # dòng cuối trong begin
rescue StandardError => e
  m.abort_operation                    # bỏ hết phần đã làm trong lượt ni
  kq[:ok] = false
  kq[:loi] = "#{e.class}: #{e.message}"
end
kq.to_json
```

Kết quả mong đợi: `{"viec":"HOP_THU","ok":true,"buoc":"xong","id":...,"them":1,"kich_thuoc_mm":[100.0,100.0,100.0],"goc_mm":[0.0,0.0,0.0]}`.

Lượt gọi lệnh Megasu (không bọc operation của mình):

```ruby
require 'json'
m = Sketchup.active_model
m.active_path = nil if m.active_path
truoc = m.entities.size
kq = { viec: 'ten_lenh', ok: false }
begin
  Megasu::Commands.run(:ten_lenh)      # tra mã lệnh trong Megasu/Megasu_Bang_lenh.md
  kq[:ok] = true
rescue StandardError => e
  m.select_tool(nil)                   # hỏng thì thoát công cụ ngay
  kq[:loi] = "#{e.class}: #{e.message}"
end
kq[:them] = m.entities.size - truoc
kq[:cong_cu_con_mo] = !Megasu::Tool.current.nil? rescue nil
kq.to_json
```

`Megasu::Tool.current` là gọi nội bộ (Megasu D14), có thể đổi sau mỗi bản. Lệnh còn chờ Enter hoặc gõ số thì làm tiếp các bước đó, xong mới `select_tool(nil)`.

## 10. An toàn

1. Server chỉ nghe ở `127.0.0.1`, không mở ra mạng. Không đổi sang `0.0.0.0`.
2. Bật Ruby evaluation là cho AI chạy mã trên máy. Chỉ bật cho AI tin cậy, tắt khi không dùng.
3. Không đưa file `auth_token` lên GitHub hay cho người lạ.
