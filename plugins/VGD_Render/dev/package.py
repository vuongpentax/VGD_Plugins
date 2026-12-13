"""Đóng gói VGD Render thành RBZ kèm SHA-256 (chạy từ plugins/VGD_Render: python dev/package.py).

Kết quả nằm trong outputs/ (thư mục này không được commit).
"""
import hashlib
import re
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent
runtime = root / 'runtime'
output = root / 'outputs'
output.mkdir(exist_ok=True)

version_text = (runtime / 'vgd_render' / 'version.rb').read_text(encoding='utf-8')
match = re.search(r"VERSION\s*=\s*'([^']+)'", version_text)
if not match:
    raise SystemExit('Không đọc được phiên bản VGD Render.')
version = match.group(1)

runtime_files = [
    'vgd_render.rb',
    'vgd_render/code_files.rb',
    'vgd_render/version.rb',
    'vgd_render/core/glb_writer.rb',
    'vgd_render/core/model_export.rb',
    'vgd_render/ui/dialog.rb',
    'vgd_render/ui/dialog.html',
    'vgd_render/ui/dialog.css',
    'vgd_render/ui/viewer.js',
    'vgd_render/ui/render.svg',
    'vgd_render/main.rb',
    'vgd_render/reload.rb',
    'vgd_render/vendor/three.bundle.js',
    'vgd_render/vendor/THREE_LICENSE.txt',
    'vgd_render/ui/vgd-theme/vgd-theme.css',
    'vgd_render/ui/vgd-theme/vgd-theme.js',
    'vgd_render/ui/vgd-theme/vgd-controls.css',
    'vgd_render/ui/vgd-theme/fonts/manrope-latin-wght-normal.woff2',
    'vgd_render/ui/vgd-theme/fonts/manrope-vietnamese-wght-normal.woff2',
    'vgd_render/ui/vgd-theme/fonts/LICENSE',
]
for name in runtime_files:
    if not (runtime / name).is_file():
        raise SystemExit(f'Thiếu file runtime: {name}')

rbz = output / f'VGD_Render_v{version}.rbz'
with zipfile.ZipFile(rbz, 'w', zipfile.ZIP_DEFLATED) as archive:
    for name in runtime_files:
        archive.write(runtime / name, name)

with zipfile.ZipFile(rbz) as archive:
    if archive.testzip() is not None or archive.namelist() != runtime_files:
        raise SystemExit('Kiểm tra RBZ thất bại: sai danh sách file hoặc file hỏng.')
    for name in runtime_files:
        if archive.read(name) != (runtime / name).read_bytes():
            raise SystemExit(f'Nội dung RBZ khác bản runtime: {name}')

digest = hashlib.sha256(rbz.read_bytes()).hexdigest()
print(f'{rbz.name}')
print(f'  dung lượng: {rbz.stat().st_size} byte')
print(f'  SHA-256: {digest}')
