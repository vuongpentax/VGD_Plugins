# Đóng gói VGD Claude Chat thành .rbz. Từ gốc repo: python plugins/VGD_Claude_Chat/dev/package.py <phiên bản>
# <phiên bản> phải khớp VERSION trong runtime/vgd_claude_chat/version.rb.
# Kết quả: plugins/VGD_Claude_Chat/outputs/local_release_<phiên bản>/VGD_Claude_Chat_v<phiên bản>.rbz (outputs/ không đưa vào git).
from pathlib import Path
import hashlib
import re
import sys
import zipfile

root = Path(__file__).resolve().parent.parent
runtime = root / 'runtime'


def fail(message):
    print(f'LỖI: {message}')
    sys.exit(1)


version_file = runtime / 'vgd_claude_chat' / 'version.rb'
match = re.search(r"VERSION = '(\d+\.\d+\.\d+(?:-(?:alpha|beta)\.\d+)?)'", version_file.read_text(encoding='utf-8'))
if not match:
    fail('Không tìm thấy VERSION hợp lệ trong runtime/vgd_claude_chat/version.rb')
version = match.group(1)
if len(sys.argv) > 1 and sys.argv[1] != version:
    fail(f'VERSION trong mã là {version}, không phải {sys.argv[1]}.')
notes = root / f"RELEASE_NOTES_v{version.split('-')[0]}.md"
if not notes.exists():
    fail(f'Thiếu {notes.name}')

out_dir = root / 'outputs' / f'local_release_{version}'
target = out_dir / f'VGD_Claude_Chat_v{version}.rbz'
if target.exists():
    fail(f'Đã tồn tại, không ghi đè: {target}')
out_dir.mkdir(parents=True, exist_ok=True)

files = sorted(path for path in runtime.rglob('*') if path.is_file() and '__pycache__' not in path.parts)
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as archive:
    for path in files:
        archive.write(path, path.relative_to(runtime).as_posix())

with zipfile.ZipFile(target) as archive:
    if archive.testzip() is not None:
        fail('Gói zip bị lỗi.')
    names = archive.namelist()
    for required in ['vgd_claude_chat.rb', 'vgd_claude_chat/main.rb', 'vgd_claude_chat/ui/index.html']:
        if required not in names:
            fail(f'Gói thiếu {required}')
    for name in names:
        if archive.read(name) != (runtime / name).read_bytes():
            fail(f'Nội dung gói khác nguồn: {name}')

data = target.read_bytes()
print(f'Đã tạo: {target}')
print(f'Số file: {len(names)}  Dung lượng: {len(data)} byte')
print(f'SHA-256: {hashlib.sha256(data).hexdigest()}')
