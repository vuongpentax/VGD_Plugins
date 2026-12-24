"""Đóng gói VGD Claude Chat thành file .rbz.

Chạy từ plugins/VGD_Claude_Chat:  python dev/package.py
"""
import hashlib
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUNTIME = ROOT / 'runtime'
OUTPUT = ROOT / 'outputs'


def main():
    version_text = (RUNTIME / 'vgd_claude_chat/version.rb').read_text(encoding='utf-8')
    version = re.search(r"VERSION = '([^']+)'", version_text).group(1)
    OUTPUT.mkdir(exist_ok=True)
    package = OUTPUT / f'vgd_claude_chat_{version}.rbz'
    files = sorted(p for p in RUNTIME.rglob('*') if p.is_file())
    with zipfile.ZipFile(package, 'w', zipfile.ZIP_DEFLATED) as archive:
        for file in files:
            archive.write(file, file.relative_to(RUNTIME).as_posix())
    print(package.name, len(files), 'files', hashlib.sha256(package.read_bytes()).hexdigest())


if __name__ == '__main__':
    main()
