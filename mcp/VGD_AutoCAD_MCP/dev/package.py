# Đóng gói VGD AutoCAD MCP thành .zip (giải nén rồi chạy CAI_DAT.BAT). Từ gốc repo: python mcp/VGD_AutoCAD_MCP/dev/package.py
# Kết quả: mcp/VGD_AutoCAD_MCP/outputs/VGD_AutoCAD_MCP_v<phiên bản>.zip (outputs/ không đưa vào git).
from pathlib import Path
import hashlib
import re
import sys
import zipfile

root = Path(__file__).resolve().parent.parent
version = re.search(r'string Version = "([^"]+)"', (root / 'src/Store.cs').read_text(encoding='utf-8')).group(1)
main = version.split('-')[0]


def fail(message):
    print(f'LỖI: {message}')
    sys.exit(1)


manifest = (root / 'VGD_AutoCAD_MCP.bundle/PackageContents.xml').read_text(encoding='utf-8')
if f'AppVersion="{main}"' not in manifest or f' Version="{main}"' not in manifest:
    fail(f'Phiên bản trong PackageContents.xml không phải {main}')
if f'AssemblyVersion("{main}.0")' not in (root / 'src/Program.cs').read_text(encoding='utf-8'):
    fail(f'AssemblyVersion trong Program.cs không phải {main}.0')
if not (root / f'RELEASE_NOTES_v{main}.md').exists():
    fail(f'Thiếu RELEASE_NOTES_v{main}.md')
if version not in (root / 'README.md').read_text(encoding='utf-8'):
    fail(f'README.md chưa ghi {version}')
for name in ('CAI_DAT.BAT', 'VGD_AutoCAD_MCP.bundle/Contents/vgd_mcp.lsp'):
    if not (root / name).read_bytes().isascii():
        fail(f'{name} có chữ không phải ASCII')
if b'\r\n' not in (root / 'CAI_DAT.BAT').read_bytes():
    fail('CAI_DAT.BAT phải xuống dòng kiểu Windows (CRLF)')
target = root / 'outputs' / f'VGD_AutoCAD_MCP_v{version}.zip'
if target.exists():
    fail(f'Đã tồn tại, không ghi đè: {target}')
target.parent.mkdir(exist_ok=True)

files = [root / 'CAI_DAT.BAT', root / 'HUONG_DAN.md'] + sorted(p for folder in ('src', 'VGD_AutoCAD_MCP.bundle') for p in (root / folder).rglob('*') if p.is_file())
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as pack:
    for path in files:
        pack.write(path, path.relative_to(root).as_posix())
data = target.read_bytes()
print(f'Đã tạo: {target}\nSố file: {len(files)}  Dung lượng: {len(data)} byte\nSHA-256: {hashlib.sha256(data).hexdigest()}')
