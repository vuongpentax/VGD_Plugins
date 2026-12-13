"""Đóng gói VGD Diagram thành RBZ kèm SHA-256 (chạy từ plugins/VGD_Diagram: python dev/package.py).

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

version_text = (runtime / 'vgd_diagram' / 'version.rb').read_text(encoding='utf-8')
match = re.search(r"VERSION\s*=\s*'([^']+)'", version_text)
if not match:
    raise SystemExit('Không đọc được phiên bản VGD Diagram.')
version = match.group(1)

runtime_files = [
    'vgd_diagram.rb',
    'vgd_diagram/code_files.rb',
    'vgd_diagram/version.rb',
    'vgd_diagram/core/tree.rb',
    'vgd_diagram/core/model_io.rb',
    'vgd_diagram/core/scene.rb',
    'vgd_diagram/core/phasing.rb',
    'vgd_diagram/core/mp4_export.rb',
    'vgd_diagram/core/glb_writer.rb',
    'vgd_diagram/core/model_export.rb',
    'vgd_diagram/ui/dialog.rb',
    'vgd_diagram/ui/dialog.html',
    'vgd_diagram/ui/dialog.css',
    'vgd_diagram/ui/dialog.js',
    'vgd_diagram/ui/render.js',
    'vgd_diagram/anim/segments.js',
    'vgd_diagram/anim/timeline.js',
    'vgd_diagram/anim/scenes.js',
    'vgd_diagram/anim/shots.js',
    'vgd_diagram/anim/mp4mux.js',
    'vgd_diagram/anim/video_probe_worker.js',
    'vgd_diagram/main.rb',
    'vgd_diagram/reload.rb',
    'vgd_diagram/ui/diagram.svg',
    'vgd_diagram/vendor/three.bundle.js',
    'vgd_diagram/vendor/THREE_LICENSE.txt',
    'vgd_diagram/ui/vgd-theme/vgd-theme.css',
    'vgd_diagram/ui/vgd-theme/vgd-theme.js',
    'vgd_diagram/ui/vgd-theme/vgd-controls.css',
    'vgd_diagram/ui/vgd-theme/fonts/manrope-latin-wght-normal.woff2',
    'vgd_diagram/ui/vgd-theme/fonts/manrope-vietnamese-wght-normal.woff2',
    'vgd_diagram/ui/vgd-theme/fonts/LICENSE',
]
for name in runtime_files:
    if not (runtime / name).is_file():
        raise SystemExit(f'Thiếu file runtime: {name}')

# ffmpeg đi kèm (tùy chọn): có đủ cả hai file nhị phân thì đóng gói kèm SHA256SUMS và giấy phép LGPL và kiểm SHA-256;
# không có file nào thì bỏ qua (từng bỏ ở beta.25, khôi phục ở beta.28).
ffmpeg_dir = runtime / 'vgd_diagram' / 'ffmpeg'
ffmpeg_binaries = ['vgd_diagram/ffmpeg/win/ffmpeg.exe', 'vgd_diagram/ffmpeg/mac/ffmpeg']
present = [name for name in ffmpeg_binaries if (runtime / name).is_file()]
if present and len(present) != len(ffmpeg_binaries):
    raise SystemExit('ffmpeg đi kèm phải có đủ cả bản Windows và macOS, hoặc không có bản nào.')
if present:
    ffmpeg_extra = ['vgd_diagram/ffmpeg/SHA256SUMS', 'vgd_diagram/ffmpeg/LGPL_NOTICE.txt', 'vgd_diagram/ffmpeg/COPYING.LGPLv2.1']
    for name in ffmpeg_extra:
        if not (runtime / name).is_file():
            raise SystemExit(f'Thiếu file runtime: {name}')
    for line in (ffmpeg_dir / 'SHA256SUMS').read_text(encoding='utf-8').splitlines():
        expected, name = line.split()
        if hashlib.sha256((ffmpeg_dir / name).read_bytes()).hexdigest() != expected:
            raise SystemExit(f'SHA-256 của ffmpeg không khớp SHA256SUMS: {name}')
    runtime_files += ffmpeg_binaries + ffmpeg_extra

rbz = output / f'VGD_Diagram_v{version}.rbz'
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
