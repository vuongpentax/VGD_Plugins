# Đóng gói VGD 3dsMax MCP thành .mzp (kéo thả vào 3ds Max để cài). Từ gốc repo: python mcp/VGD_3dsMax_MCP/dev/package.py
# Kết quả: mcp/VGD_3dsMax_MCP/outputs/VGD_3dsMax_MCP_v<phiên bản>.mzp (outputs/ không đưa vào git).
from pathlib import Path
import hashlib
import re
import sys
import zipfile

root = Path(__file__).resolve().parent.parent
runtime, installer = root / 'runtime', root / 'installer'
version = re.search(r"^VERSION = '([^']+)'", (runtime / 'Contents/vgd_max_mcp/__init__.py').read_text(encoding='utf-8'), re.M).group(1)
main = version.split('-')[0]


def fail(message):
    print(f'LỖI: {message}')
    sys.exit(1)


if f'AppVersion="{main}"' not in (runtime / 'PackageContents.xml').read_text(encoding='utf-8'):
    fail(f'AppVersion trong PackageContents.xml không phải {main}')
if not (root / f'RELEASE_NOTES_v{main}.md').exists():
    fail(f'Thiếu RELEASE_NOTES_v{main}.md')
if version not in (root / 'README.md').read_text(encoding='utf-8'):
    fail(f'README.md chưa ghi {version}')
target = root / 'outputs' / f'VGD_3dsMax_MCP_v{version}.mzp'
if target.exists():
    fail(f'Đã tồn tại, không ghi đè: {target}')
target.parent.mkdir(exist_ok=True)

files = {path.name: path for path in installer.iterdir()}
files.update({'goi/' + path.relative_to(runtime).as_posix(): path for path in sorted(runtime.rglob('*')) if path.is_file() and '__pycache__' not in path.parts})
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as pack:
    for name, path in files.items():
        pack.write(path, name)
listed = (installer / 'cai_dat.ms').read_text(encoding='utf-8-sig')
for folder in {path.parent.relative_to(runtime).as_posix() for path in runtime.rglob('*') if path.is_file() and '__pycache__' not in path.parts} - {'.'}:
    if '"' + folder.replace('/', '\\\\') + '\\\\"' not in listed:
        fail(f'cai_dat.ms chưa chép thư mục {folder}')
data = target.read_bytes()
print(f'Đã tạo: {target}\nSố file: {len(files)}  Dung lượng: {len(data)} byte\nSHA-256: {hashlib.sha256(data).hexdigest()}')
