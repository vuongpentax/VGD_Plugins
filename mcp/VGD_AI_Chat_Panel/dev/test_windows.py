"""Bản đóng gói trên Windows thật: đóng gói, giải nén vào thư mục tên lạ, chạy CAI_DAT.BAT, rồi chạy mọi bài test với bản vừa cài.

Chỉ dùng trên máy test (GitHub Actions), vì có cài vào thư mục người dùng: python mcp/VGD_AI_Chat_Panel/dev/test_windows.py
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

assert os.environ.get('GITHUB_ACTIONS') == 'true', 'chỉ chạy trên GitHub Actions'
here = Path(__file__).resolve().parent
repo = here.parents[2]
cad = repo / 'mcp/VGD_AutoCAD_MCP'
installed = Path(os.environ['LOCALAPPDATA']) / 'Programs/VGD_AI_Chat'
csc = Path(os.environ['WINDIR']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
bad = []


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else f'  {detail}'), flush=True)
    if not ok:
        bad.append(name)


def run(name, *line, seconds=400):
    print(f'--- {name}', flush=True)
    try:
        check(name, subprocess.run([sys.executable, *map(str, line)], timeout=seconds).returncode == 0)
    except subprocess.TimeoutExpired:
        check(name, False, 'quá giờ')


with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
    place = Path(place)
    check('đóng gói', subprocess.run([sys.executable, here / 'package.py']).returncode == 0)
    pack = next((here.parent / 'outputs').glob('VGD_AI_Chat_v*.zip'))
    odd = place / 'Tải về (1) & 100%'
    with zipfile.ZipFile(pack) as files:
        files.extractall(odd)
    # Dấu "tải từ mạng" mà Windows gắn cho mọi tệp giải nén từ gói tải về
    for path in odd.rglob('*'):
        if path.is_file():
            Path(str(path) + ':Zone.Identifier').write_text('[ZoneTransfer]\nZoneId=3\n')
    folder = odd / '2_Bong_bong_chung'
    for again in range(2):
        # Lần hai cài đè lúc bong bóng đang chạy: nó phải tự tắt để thay được tệp
        bubble = subprocess.Popen([installed / 'VGD_AI_Chat.exe']) if again else None
        time.sleep(8 if again else 0)
        done = subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', '/im'], cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        print(done.stdout.decode('utf-8', 'replace'))
        check(f'CAI_DAT.BAT lần {again + 1}', done.returncode == 0 and (installed / 'VGD_AI_Chat.exe').exists())
        check('bong bóng đang chạy thì tự tắt trước khi cài', bubble is None or bubble.poll() == 0)
    check('bỏ dấu tải từ mạng', not os.path.exists(str(installed / 'Microsoft.Web.WebView2.Core.dll') + ':Zone.Identifier'))
    addins = Path(os.environ['APPDATA']) / 'Autodesk/ApplicationPlugins'
    check('cài phần nối 3ds Max', (addins / 'VGD_3dsMax_MCP/Contents/vgd_max_mcp/chat.py').exists())
    check('cài phần nối AutoCAD', (addins / 'VGD_AutoCAD_MCP.bundle/Contents/vgd_mcp.lsp').exists() and (Path(os.environ['LOCALAPPDATA']) / 'VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe').exists())
    (place / 'thieu').mkdir()
    shutil.copy(folder / 'CAI_DAT.BAT', place / 'thieu')
    check('chưa giải nén thì báo', subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', '/im'], cwd=place / 'thieu', stdout=subprocess.PIPE).returncode == 1)

    refs = 'System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll,System.IO.Compression.dll'
    # Tên acad.exe để phần nối nhận là AutoCAD
    fake = place / 'acad.exe'
    built = subprocess.run([csc, '/nologo', '/langversion:5', '/codepage:65001', '/main:VGD.AutoCad.Tests', f'/out:{fake}', f'/r:{refs}', f'/resource:{cad / "src/huong_dan.md"},huong_dan.md', cad / 'src/*.cs', cad / 'dev/Test.cs'])
    check('dựng AutoCAD giả', built.returncode == 0)

    def acad():
        started = subprocess.Popen([fake, sys.executable, cad, 'cua-so'])
        time.sleep(3)
        return started

    window = acad()
    run('bong bóng với cả ba phần mềm', here / 'test_chung.py', installed, window.pid)
    window.kill()
    window = acad()
    run('cửa sổ bong bóng', here / 'test_cua_so.py', installed, window.pid)
    window.kill()

print(f'Hỏng {len(bad)}: {bad}')
sys.exit(1 if bad else 0)
