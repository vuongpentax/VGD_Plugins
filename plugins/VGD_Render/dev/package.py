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
    'vgd_render/core/tree.rb',
    'vgd_render/core/model_io.rb',
    'vgd_render/core/scene.rb',
    'vgd_render/core/phasing.rb',
    'vgd_render/core/mp4_export.rb',
    'vgd_render/core/glb_writer.rb',
    'vgd_render/core/model_export.rb',
    'vgd_render/core/render_materials.rb',
    'vgd_render/core/render_library.rb',
    'vgd_render/core/render_env.rb',
    'vgd_render/core/render_lights.rb',
    'vgd_render/core/render_assets.rb',
    'vgd_render/core/render_scatter.rb',
    'vgd_render/core/render_views.rb',
    'vgd_render/core/render_output.rb',
    'vgd_render/core/render_objects.rb',
    'vgd_render/core/render_queue.rb',
    'vgd_render/core/render_look.rb',
    'vgd_render/core/render_favorites.rb',
    'vgd_render/core/live_sync.rb',
    'vgd_render/ui/dialog.rb',
    'vgd_render/ui/light_tool.rb',
    'vgd_render/ui/dialog.html',
    'vgd_render/ui/dialog.css',
    'vgd_render/ui/dialog.js',
    'vgd_render/ui/render.js',
    'vgd_render/ui/render_camera.js',
    'vgd_render/ui/vgd_logo_light.svg',
    'vgd_render/ui/vgd_logo_dark.svg',
    'vgd_render/anim/segments.js',
    'vgd_render/anim/timeline.js',
    'vgd_render/anim/scenes.js',
    'vgd_render/anim/shots.js',
    'vgd_render/anim/mp4mux.js',
    'vgd_render/anim/video_probe_worker.js',
    'vgd_render/anim/render_views.js',
    'vgd_render/anim/render_quality.js',
    'vgd_render/anim/render_materials.js',
    'vgd_render/anim/render_env.js',
    'vgd_render/anim/render_look.js',
    'vgd_render/anim/render_lights.js',
    'vgd_render/anim/render_output.js',
    'vgd_render/anim/render_scatter.js',
    'vgd_render/main.rb',
    'vgd_render/reload.rb',
    'vgd_render/ui/render.svg',
    'vgd_render/ui/sync.svg',
    'vgd_render/ui/light.svg',
    'vgd_render/ui/live_sync.svg',
    'vgd_render/ui/view_sync.svg',
    'vgd_render/vendor/three.bundle.js',
    'vgd_render/vendor/THREE_LICENSE.txt',
    'vgd_render/vendor/PATHTRACER_LICENSE.txt',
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

# ffmpeg đi kèm (tùy chọn): có đủ cả hai file nhị phân thì đóng gói kèm SHA256SUMS và giấy phép LGPL và kiểm SHA-256;
# không có file nào thì bỏ qua (từng bỏ ở beta.25, khôi phục ở beta.28).
ffmpeg_dir = runtime / 'vgd_render' / 'ffmpeg'
ffmpeg_binaries = ['vgd_render/ffmpeg/win/ffmpeg.exe', 'vgd_render/ffmpeg/mac/ffmpeg']
present = [name for name in ffmpeg_binaries if (runtime / name).is_file()]
if present and len(present) != len(ffmpeg_binaries):
    raise SystemExit('ffmpeg đi kèm phải có đủ cả bản Windows và macOS, hoặc không có bản nào.')
if present:
    ffmpeg_extra = ['vgd_render/ffmpeg/SHA256SUMS', 'vgd_render/ffmpeg/LGPL_NOTICE.txt', 'vgd_render/ffmpeg/COPYING.LGPLv2.1']
    for name in ffmpeg_extra:
        if not (runtime / name).is_file():
            raise SystemExit(f'Thiếu file runtime: {name}')
    for line in (ffmpeg_dir / 'SHA256SUMS').read_text(encoding='utf-8').splitlines():
        expected, name = line.split()
        if hashlib.sha256((ffmpeg_dir / name).read_bytes()).hexdigest() != expected:
            raise SystemExit(f'SHA-256 của ffmpeg không khớp SHA256SUMS: {name}')
    runtime_files += ffmpeg_binaries + ffmpeg_extra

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
