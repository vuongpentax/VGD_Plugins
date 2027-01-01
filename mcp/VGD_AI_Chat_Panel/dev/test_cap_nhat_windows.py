"""Cập nhật thật từ đầu tới cuối trên Windows: bản đang cài dò thấy bản mới trên GitHub giả, bấm nút bằng chuột thật, tự tải, tắt, cài bằng CAI_DAT.BAT trong gói, tự mở lại; và gói hỏng thì trả lại bản cũ.

    python dev/test_cap_nhat_windows.py <gói zip vừa đóng>   (test_windows.py gọi, chỉ trên GitHub Actions, vì có cài vào thư mục người dùng)

"Bản cũ" là chính gói này, chỉ sửa địa chỉ GitHub trong đó thành máy chủ giả. "Bản mới" là gói đó với số bản khác. Không có cách nào đổi địa chỉ từ bên ngoài với bản thật.
"""
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import zipfile

import cua_so_that as cs
from cua_so_that import check, wait
import github_gia
import khung_gia as kg

assert os.environ.get('GITHUB_ACTIONS') == 'true', 'chỉ chạy trên GitHub Actions'
PACK = Path(sys.argv[1])
LOCAL, ROAMING = Path(os.environ['LOCALAPPDATA']), Path(os.environ['APPDATA'])
INSTALLED = LOCAL / 'Programs/VGD_AI_Chat'
DATA = kg.place(str(INSTALLED))
kg.prepare(DATA)
FOLDER = LOCAL / 'VGD_AI_Chat/cap_nhat'
PLUGINS = ROAMING / 'SketchUp/SketchUp 2025/SketchUp/Plugins'
VERSION_FILE = 'tep_cai/khung/chat/version.rb'
hub = github_gia.GitHub()


def pack_like(version, **changes):
    """Gói này với số bản khác, và vài tệp khác."""
    raw = io.BytesIO()
    with zipfile.ZipFile(PACK) as old, zipfile.ZipFile(raw, 'w', zipfile.ZIP_DEFLATED) as new:
        for name in old.namelist():
            data = old.read(name)
            if name == VERSION_FILE:
                data = data.replace(BASE.encode(), version.encode())
            elif name == 'tep_cai/khung/app/cap_nhat/ban.rb':
                data = data.replace(b'https://api.github.com', hub.base.encode()).replace(b"'https://github.com'", b"'%s'" % hub.base.encode())
                assert data.count(hub.base.encode()) == 2
            new.writestr(name, changes.get(name.rsplit('/', 1)[1] if '/' in name else name, data))
    return raw.getvalue()


def shell(line, **more):
    line = '[Console]::OutputEncoding = [Text.Encoding]::UTF8; ' + line
    return subprocess.run(['powershell', '-NoProfile', '-Command', line], stdout=subprocess.PIPE, env={**os.environ, **more}).stdout.decode('utf-8', 'replace').strip()


def find(name):
    """Giữa nút có tên này, hỏi qua phần trợ năng của Windows như trình đọc màn hình."""
    if not bubble():
        return None
    said = shell('''Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = [Windows.Automation.AutomationElement]::FromHandle([IntPtr][long]$env:CUA_SO)
$is = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty, $env:TEN)
foreach ($one in $root.FindAll('Descendants', $is)) { $b = $one.Current.BoundingRectangle; if (-not $b.IsEmpty) { "$([int]($b.X + $b.Width / 2)) $([int]($b.Y + $b.Height / 2))"; break } }''', CUA_SO=str(bubble()), TEN=name)
    return tuple(int(v) for v in said.split()) if said else None


def bubble():
    """Cửa sổ của khung chat đang mở."""
    pid = int(shell('(Get-Process VGD_AI_Chat -ErrorAction SilentlyContinue | Select-Object -First 1).Id') or 0)
    return next(iter(cs.windows(pid)), None) if pid else None


def press(name):
    spot = wait(lambda: find(name), 60)
    check('thấy nút ' + name, bool(spot))
    if spot:
        cs.click(*spot)


def words(name, part):
    """Trên trang có chữ này không."""
    return shell('''Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = [Windows.Automation.AutomationElement]::FromHandle([IntPtr][long]$env:CUA_SO)
foreach ($one in $root.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition)) { if ($one.Current.Name -like ('*' + $env:PHAN + '*')) { $one.Current.Name; break } }''', CUA_SO=str(bubble() or 0), PHAN=part) if bubble() else ''


def version(folder):
    try:
        return (folder / 'version.rb').read_text(encoding='utf-8').split("'")[1]
    except OSError:
        return None


def told(part, name, seconds=150):
    said = wait(lambda: words('', part), seconds)
    check(name, bool(said), log())
    return said


def log():
    return ' | '.join((FOLDER / name).read_text(encoding='utf-8', errors='replace')[-1200:] for name in ('nhat_ky.txt', 'nhat_ky_cai.txt') if (FOLDER / name).exists())


with zipfile.ZipFile(PACK) as pack:
    BASE = pack.read(VERSION_FILE).decode('utf-8').split("'")[1]
NEW, BROKEN = '9.0.0-beta.1', '9.0.0-beta.2'
place = Path(tempfile.mkdtemp())
with zipfile.ZipFile(io.BytesIO(pack_like(BASE))) as pack:
    pack.extractall(place / 'cu')
PLUGINS.mkdir(parents=True, exist_ok=True)
(PLUGINS / 'plugin_khac.rb').write_text('khác', encoding='utf-8')
check('cài bản cũ', subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', '/im'], cwd=place / 'cu', stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, timeout=300).returncode == 0)
settings = LOCAL / 'VGD_AI_Chat/settings.json'
settings.write_text(json.dumps(dict(json.loads(settings.read_text(encoding='utf-8')), dau_rieng='giữ nguyên'), ensure_ascii=False), encoding='utf-8')
rules = LOCAL / 'VGD_AI_Chat/quy_tac.json'
rules.write_text('[]', encoding='utf-8')

# SketchUp giả đang mở suốt lúc cập nhật
(place / 'cho.cs').write_text('class P { static void Main() { System.Threading.Thread.Sleep(900000); } }')
subprocess.run([Path(os.environ['WINDIR']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe', '/nologo', f'/out:{place / "SketchUp.exe"}', place / 'cho.cs'], check=True)
sketchup = subprocess.Popen([place / 'SketchUp.exe'])

hub.publish(NEW, pack_like(NEW), notes='- Bản để test nút cập nhật')
subprocess.Popen([INSTALLED / 'VGD_AI_Chat.exe', 'desktop'])
wait(bubble, 40)
told('Có bản mới ' + NEW, 'tự dò rồi nhắc trên trang', 90)
kg.picture('cap_nhat_that_1_co_ban_moi')
check('chưa bấm thì chưa thay gì', version(INSTALLED / 'chat') == BASE and not (FOLDER / 'viec.json').exists())
old = int(shell('(Get-Process VGD_AI_Chat).Id'))
start = time.time()
press('Cập nhật')
check('khung chat tự tắt', bool(wait(lambda: not cs.running('VGD_AI_Chat.exe') or int(shell('(Get-Process VGD_AI_Chat -ErrorAction SilentlyContinue | Select-Object -First 1).Id') or 0) != old, 90)), log())
# Có người bấm mở đúng lúc đang thay tệp: chỉ báo chờ, không làm hỏng việc cài
early = subprocess.Popen([INSTALLED / 'VGD_AI_Chat.exe', 'hien']) if (INSTALLED / 'VGD_AI_Chat.exe').exists() else None
told('Đã cập nhật lên ' + NEW, 'tự mở lại và báo đã lên bản mới')
print('từ lúc bấm tới lúc báo xong: %d giây' % (time.time() - start), flush=True)
kg.picture('cap_nhat_that_2_xong')
check('đúng bản mới', version(INSTALLED / 'chat') == NEW, version(INSTALLED / 'chat'))
check('chỉ một khung chat chạy', cs.running('VGD_AI_Chat.exe') == 1 and (early is None or early.poll() is not None), cs.running('VGD_AI_Chat.exe'))
check('không tắt SketchUp, phần trong SketchUp chờ', sketchup.poll() is None and version(PLUGINS / 'vgd_ai_chat') == BASE, version(PLUGINS / 'vgd_ai_chat'))
check('giữ nguyên cài đặt, quy tắc', json.loads(settings.read_text(encoding='utf-8')).get('dau_rieng') == 'giữ nguyên' and rules.read_text(encoding='utf-8') == '[]')
check('phần 3ds Max, AutoCAD cũng cài', (ROAMING / 'Autodesk/ApplicationPlugins/VGD_3dsMax_MCP/Contents/vgd_max_mcp/ve.py').exists() and (LOCAL / 'VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe').exists())
sketchup.kill()
check('đóng SketchUp thì phần đó tự thay', bool(wait(lambda: version(PLUGINS / 'vgd_ai_chat') == NEW, 60)), log())
check('không đụng plugin khác', (PLUGINS / 'plugin_khac.rb').read_text(encoding='utf-8') == 'khác')
check('khung chat vẫn chạy', cs.running('VGD_AI_Chat.exe') == 1)
wait(lambda: not list(FOLDER.glob('viec.json')), 30)

# ---- bản hỏng: cài xong mà không mở được thì trả lại bản đang dùng
cs.user32.SetCursorPos(5, 5)
hub.publish(BROKEN, pack_like(BROKEN, **{'khung.rb': b"raise 'ban hong'"}), notes='- Bản hỏng')
shell("[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()")
wait(lambda: not cs.running('VGD_AI_Chat.exe') and not cs.running('rubyw.exe'), 30)
before = {path.relative_to(INSTALLED).as_posix(): path.read_bytes() for path in INSTALLED.rglob('*') if path.is_file()}
subprocess.Popen([INSTALLED / 'VGD_AI_Chat.exe', 'desktop'])
wait(bubble, 40)
told('Có bản mới ' + BROKEN, 'thấy bản hỏng', 90)
press('Cập nhật')
told('Chưa cập nhật được', 'báo hỏng và đang dùng lại bản cũ', 330)
kg.picture('cap_nhat_that_3_tra_lai')
after = {path.relative_to(INSTALLED).as_posix(): path.read_bytes() for path in INSTALLED.rglob('*') if path.is_file()}
odd = sorted(name for name in before.keys() | after.keys() if before.get(name) != after.get(name) and not name.startswith('cu_'))
check('trả lại đúng từng tệp', not odd, odd[:10])
check('phần trong SketchUp cũng trả lại', version(PLUGINS / 'vgd_ai_chat') == NEW, version(PLUGINS / 'vgd_ai_chat'))
print(log(), flush=True)
shell("[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()")
wait(lambda: not cs.running('VGD_AI_Chat.exe') and not cs.running('rubyw.exe'), 30)
# Bản hỏng thì khung chat của nó có ghi lỗi, đúng như dự tính
errors = LOCAL / 'VGD_AI_Chat/khung_loi.txt'
said = errors.read_text(encoding='utf-8') if errors.exists() else ''
check('khung chat không ghi lỗi nào khác', all('ban hong' in part for part in said.strip().split('\n\n') if part), said[:1500])
print('Hỏng %d: %s' % (len(cs.bad), cs.bad), flush=True)
os._exit(1 if cs.bad else 0)
