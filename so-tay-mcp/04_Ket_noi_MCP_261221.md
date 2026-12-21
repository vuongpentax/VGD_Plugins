---
ten: Ket noi MCP voi SketchUp
ap_dung_cho: moi cong cu (Megasu, ZSU, KSU, SketchUp goc deu di qua ket noi ni)
nguon: tai lieu luong MCP viet theo may anh (Windows 11, SketchUp 2027, da chay that), anh gui ngay 2026-12-21
cap_nhat: 2026-12-21
doc_khi: cai MCP cho SketchUp lan dau; khong noi duoc SketchUp; loi token, uvx, eval_ruby; truoc khi chay ma Ruby trong SketchUp
file_lien_quan: [00_Muc_luc_261221.md, 01_Quy_tac_chung_261221.md, 03_Bai_hoc.md, Megasu/Megasu_Cong_cu_261221.md]
---

# Kết nối MCP với SketchUp

Cách AI (Claude Code, Claude Desktop, Cursor...) nối vào SketchUp để vẽ. Theo tài liệu luồng MCP viết trên máy anh (Windows 11, SketchUp 2027), đã chạy thật **[CT 21/12/2026]**.

1. **File ni có:** mô hình kết nối (mục 1), việc anh làm một lần (mục 2), cài phía AI (mục 3), kiểm tra (mục 4), công cụ MCP có sẵn (mục 5), quy tắc khi dùng (mục 6), lỗi hay gặp (mục 7), ví dụ thử (mục 8), an toàn (mục 9).
2. **Không có ở đây:** cách gọi lệnh Megasu (`Megasu/Megasu_Cong_cu_261221.md` Phần E), quy tắc dựng chung (`01_Quy_tac_chung_261221.md`).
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
3. **Một lần Ctrl+Z:** mọi thay đổi bằng Ruby bọc trong `model.start_operation('Tên', true)` ... `model.commit_operation`, để anh hoàn tác một lần. Đối tượng Megasu vẫn không xóa được bằng Ctrl+Z (`01_Quy_tac_chung_261221.md` mục 4.7).
4. **Lưu file:** nhắc anh Ctrl+S thường xuyên. Chỉ tự lưu (`model.save`) khi anh cho phép.
5. **LayOut:** không đổi camera, tên, thứ tự các scene đã dùng trong LayOut.
6. **Kiểm sau khi dựng:** chụp `get_viewport_screenshot` để tự xem, đọc bounds của vật vừa tạo.
7. Vật giống nhau làm component, tên ngắn, kích thước tròn (`01_Quy_tac_chung_261221.md` mục 3).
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
| Công cụ chỉ chạy khi rê chuột, bấm thật | Vài plugin (VGD Cabinet Draw, ZSU Tạo ván) cần chuột thật, phải điều khiển máy (computer use). Hỏi anh trước khi chiếm chuột. |
| Không có `get_viewport_screenshot` | SketchUp cũ hơn 2026. |
| Mất kết nối giữa chừng | SketchUp khởi động lại thì MCP đứt, mất phần chưa lưu. Bật lại Start Server, mở lại ứng dụng AI (`01_Quy_tac_chung_261221.md` mục 4.3). |

## 8. Ví dụ thử: hộp 100 x 100 x 100 mm bằng `eval_ruby`

```ruby
m = Sketchup.active_model
m.start_operation('Hop thu', true)
g = m.entities.add_group
f = g.entities.add_face([0,0,0],[100.mm,0,0],[100.mm,100.mm,0],[0,100.mm,0])
f.reverse! if f.normal.z < 0
f.pushpull(100.mm)
g.name = 'HOP_THU'
m.commit_operation
```

## 9. An toàn

1. Server chỉ nghe ở `127.0.0.1`, không mở ra mạng. Không đổi sang `0.0.0.0`.
2. Bật Ruby evaluation là cho AI chạy mã trên máy. Chỉ bật cho AI tin cậy, tắt khi không dùng.
3. Không đưa file `auth_token` lên GitHub hay cho người lạ.
