# Test trên Windows thật: biên dịch bằng csc, chạy CAI_DAT.BAT, rồi cho bản vừa cài nói chuyện với một cửa sổ đóng vai AutoCAD.
# Chỉ dùng trên máy test (GitHub Actions): có cài vào thư mục người dùng và sửa danh sách MCP của Claude Code.
# Từ gốc repo: python mcp/VGD_AutoCAD_MCP/dev/test_windows.py <thư mục để ảnh chụp>
import base64
import ctypes
import io
import json
import os
from pathlib import Path
import queue
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import zipfile

root = Path(__file__).resolve().parent.parent
pictures = Path(sys.argv[1]).resolve()
pictures.mkdir(parents=True, exist_ok=True)
home = Path(os.environ['LOCALAPPDATA']) / 'VGD_AutoCAD_MCP'
program = home / 'VGD_AutoCAD_MCP.exe'
bundle = Path(os.environ['APPDATA']) / 'Autodesk/ApplicationPlugins/VGD_AutoCAD_MCP.bundle'
csc = Path(os.environ['WINDIR']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
user32 = ctypes.windll.user32
user32.SetProcessDPIAware()
bad = []


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else f'  {detail}'), flush=True)
    if not ok:
        bad.append(name)


def text_of(window):
    size = user32.SendMessageW(ctypes.c_void_p(window), 0x0E, 0, 0) + 1
    words = ctypes.create_unicode_buffer(size)
    user32.SendMessageW(ctypes.c_void_p(window), 0x0D, size, words)
    return words.value


def inside(window):
    found = []
    each = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
    user32.EnumChildWindows(ctypes.c_void_p(window), each(lambda child, _: found.append(child) or True), 0)
    return found


def wait(what, seconds=30):
    end = time.time() + seconds
    while time.time() < end:
        got = what()
        if got:
            return got
        time.sleep(0.1)
    return None


user32.FindWindowW.restype = ctypes.c_void_p


def window(title, seconds=30):
    return wait(lambda: user32.FindWindowW(None, title), seconds)


def press(parent, words):
    for child in inside(parent):
        if text_of(child) == words:
            user32.PostMessageW(ctypes.c_void_p(child), 0xF5, 0, 0)  # BM_CLICK
            return True
    return False


def picture(name):
    from PIL import ImageGrab
    time.sleep(0.4)
    show(name, ImageGrab.grab())


def show(name, image):
    # In ảnh nhỏ vào nhật ký để xem được mà không cần tải tệp
    image.save(pictures / f'{name}.png')
    small = image.convert('RGB')
    small.thumbnail((1100, 1100))
    raw = io.BytesIO()
    small.save(raw, 'JPEG', quality=60)
    print(f'ANH {name} ' + base64.b64encode(raw.getvalue()).decode(), flush=True)


class Claude:
    # Đóng vai Claude ở đầu bên kia của stdio
    def __init__(self, command, env=None):
        self.process = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=env)
        self.lines, self.last = queue.Queue(), 0
        threading.Thread(target=self._read, daemon=True).start()
        self.hello = self.ask('initialize', {'protocolVersion': '2025-06-18', 'capabilities': {}, 'clientInfo': {'name': 'test', 'version': '1'}})
        self.tell('notifications/initialized')

    def _read(self):
        for line in self.process.stdout:
            self.lines.put(json.loads(line.decode('utf-8')))
        self.lines.put(None)

    def tell(self, method, params=None):
        self.process.stdin.write((json.dumps({'jsonrpc': '2.0', 'method': method, 'params': params or {}}, ensure_ascii=False) + '\n').encode('utf-8'))
        self.process.stdin.flush()

    def send(self, method, params):
        self.last += 1
        self.process.stdin.write((json.dumps({'jsonrpc': '2.0', 'id': self.last, 'method': method, 'params': params}, ensure_ascii=False) + '\n').encode('utf-8'))
        self.process.stdin.flush()
        return self.last

    def answer(self, number, seconds=40):
        end = time.time() + seconds
        while time.time() < end:
            try:
                got = self.lines.get(timeout=1)
            except queue.Empty:
                continue
            if got is None:
                raise RuntimeError('chương trình đã thoát')
            if got.get('id') == number:
                return got.get('result') or got
        raise RuntimeError('không có trả lời')

    def ask(self, method, params):
        return self.answer(self.send(method, params))

    def call(self, tool, args=None, reply=None, seconds=40):
        number = self.send('tools/call', {'name': tool, 'arguments': args or {}})
        if reply:
            box = window('Claude xin phép')
            check('có ô hỏi', bool(box))
            picture('o_hoi_' + tool)
            check('có nút ' + reply, press(box, reply))
            check('ô hỏi đóng', bool(wait(lambda: not user32.FindWindowW(None, 'Claude xin phép'), 5)))
        return self.answer(number, seconds)

    def close(self):
        self.process.stdin.close()
        return self.process.wait(10)


def words(result):
    return '\n'.join(part.get('text', '') for part in result.get('content', []))


def stand_in(how, folder):
    fake = folder / 'cad_gia.exe'
    if not fake.exists():
        shutil.copy(folder / 'Test.exe', fake)
    started = subprocess.Popen([fake, sys.executable, root, how])
    check('mở cửa sổ giả ' + how, bool(window('AutoCAD 2022 - [Mặt bằng.dwg]')))
    time.sleep(1.5)
    return started


LINE = {'hinh': [{'loai': 'line', 'diem': [[0, 0], [3000, 4000]], 'lop': 'Tường'}], 'viec': 'vẽ thử một bức tường'}

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
    place = Path(place)
    print('--- công cụ', flush=True)
    refs = 'System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll,System.IO.Compression.dll'
    built = subprocess.run([csc, '/nologo', '/langversion:5', '/codepage:65001', '/main:VGD.AutoCad.Tests', f'/out:{place / "Test.exe"}', f'/r:{refs}',
                            f'/resource:{root / "src/huong_dan.md"},huong_dan.md', root / 'src/*.cs', root / 'dev/Test.cs'])
    check('biên dịch bộ test', built.returncode == 0)
    check('bộ test công cụ', subprocess.run([place / 'Test.exe', sys.executable, root], timeout=300).returncode == 0)

    print('--- cài đặt', flush=True)
    odd = place / 'Thư mục (tải về) & 100%'
    shutil.copytree(root, odd, ignore=shutil.ignore_patterns('dev', 'outputs'))
    for path in odd.rglob('*.lsp'):
        Path(str(path) + ':Zone.Identifier').write_text('[ZoneTransfer]\nZoneId=3\n')
    for again in range(2):
        done = subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', '/im'], cwd=odd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        check(f'CAI_DAT.BAT lần {again + 1}', done.returncode == 0 and program.exists(), done.stdout.decode('utf-8', 'replace'))
    print(done.stdout.decode('utf-8', 'replace'))
    for name in ('PackageContents.xml', 'Contents/vgd_mcp.lsp'):
        check('chép đúng ' + name, (bundle / name).read_bytes() == (root / 'VGD_AutoCAD_MCP.bundle' / name).read_bytes())
    check('bỏ dấu tải từ mạng', not os.path.exists(str(bundle / 'Contents/vgd_mcp.lsp') + ':Zone.Identifier'))
    (place / 'thieu').mkdir()
    shutil.copy(root / 'CAI_DAT.BAT', place / 'thieu')
    check('chưa giải nén thì báo', subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', '/im'], cwd=place / 'thieu', stdout=subprocess.PIPE).returncode == 1)

    print('--- bảng điều khiển', flush=True)
    title = 'VGD AutoCAD MCP ' + [line.split('"')[1] for line in (root / 'src/Store.cs').read_text(encoding='utf-8').splitlines() if 'string Version' in line][0]
    started = subprocess.Popen([program])
    panel = window(title)
    check('mở bảng', bool(panel))
    picture('bang')
    press(panel, 'Cho Claude kết nối')
    check('bật', bool(wait(lambda: (home / 'cai_dat.json').exists() and json.loads((home / 'cai_dat.json').read_text(encoding='utf-8')).get('on') is True, 10)))
    claude = shutil.which('claude')
    if claude:
        for _ in range(2):  # bấm lại lần nữa vẫn phải được
            press(panel, 'Nối với Claude Code')
            joined = wait(lambda: any(text_of(c).startswith('Đã nối với Claude Code') for c in inside(panel)), 90)
            check('nối Claude Code', bool(joined), [text_of(c) for c in inside(panel)])
            press(panel, 'Mở bản sao lưu')
            time.sleep(1)
        # Claude Code chỉ chạy thử máy chủ trong thư mục đã tin
        settings = Path.home() / '.claude.json'
        known = json.loads(settings.read_text(encoding='utf-8'))
        known.setdefault('projects', {}).setdefault(Path.cwd().as_posix(), {})['hasTrustDialogAccepted'] = True
        settings.write_text(json.dumps(known), encoding='utf-8')
        listed = subprocess.run([claude, 'mcp', 'list'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120).stdout.decode('utf-8', 'replace')
        check('Claude Code nối được', any('vgd-autocad' in line and 'Connected' in line for line in listed.splitlines()), listed)
        print(listed)
    else:
        print('BỎ QUA: máy không có Claude Code')
    picture('bang_da_noi')
    press(panel, 'Tạo gói cho app Claude')
    # Tệp hiện ra trước khi ghi xong: đọc được mới tính là có, rồi mới đóng chương trình
    pack = wait(lambda: next((file for file in (home / 'app_claude').glob('*.mcpb') if zipfile.is_zipfile(file)), None), 15)
    check('có gói mcpb', bool(pack))
    started.kill()

    print('--- vẽ qua WM_COPYDATA', flush=True)
    acad = stand_in('cua-so', place)
    mine = [program, 'mcp', '--chuong-trinh=cad_gia']
    link = Claude(mine)
    check('bắt tay', link.hello.get('serverInfo', {}).get('name') == 'vgd-autocad', link.hello)
    said = words(link.call('cad_info'))
    check('cad_info', 'Mặt bằng.dwg' in said, said)
    said = words(link.call('draw', LINE, 'Không'))
    check('bấm Không', 'không cho phép' in said, said)
    said = words(link.call('draw', LINE, 'Cho phép lần này'))
    check('bấm Cho phép', 'Đã vẽ 1 hình' in said, said)
    said = words(link.call('run_lisp', {'code': '(vl-file-delete "D:/thử.txt")', 'xoa': ['D:/thử.txt']}, 'Không'))
    check('xoá file phải hỏi', 'không cho phép' in said, said)
    number = link.send('tools/call', {'name': 'draw', 'arguments': LINE})
    check('ô hỏi hiện', bool(window('Claude xin phép')))
    link.tell('notifications/cancelled', {'requestId': number})
    check('huỷ thì ô hỏi đóng', bool(wait(lambda: not user32.FindWindowW(None, 'Claude xin phép'), 5)))
    said = words(link.call('read_objects'))
    check('chỉ có một đoạn thẳng', 'trong 1:' in said and 'lớp Tường' in said, said)
    shot = [part for part in link.call('screenshot').get('content', []) if part.get('type') == 'image']
    check('chụp', bool(shot))
    if shot:
        from PIL import Image
        with Image.open(io.BytesIO(base64.b64decode(shot[0]['data']))) as image:
            show('chup_acad', image)
            middle = image.convert('RGB').getpixel((image.width // 2, image.height // 2))
        check('ảnh đúng vùng vẽ', middle == (72, 61, 139), middle)
    second = Claude(mine)
    check('hai phiên cùng lúc', 'Mặt bằng.dwg' in words(second.call('cad_info')))
    second.close()
    check('đóng stdin thì thoát', link.close() == 0)
    if pack:
        with zipfile.ZipFile(pack) as inside_pack:
            inside_pack.extractall(place / 'goi')
        manifest = json.loads((place / 'goi/manifest.json').read_text(encoding='utf-8'))
        check('manifest', len(manifest['tools']) == 9 and manifest['server']['type'] == 'node', manifest)
        through = Claude(['node', place / 'goi/server/index.js'])
        check('nối qua gói của app Claude', 'Chưa thấy AutoCAD' in words(through.call('cad_info')))
        through.close()
    acad.kill()

    print('--- vẽ bằng cách gõ chữ', flush=True)
    acad = stand_in('cua-so-go', place)
    link = Claude(mine)
    said = words(link.call('cad_info'))
    check('cad_info kiểu gõ', 'Mặt bằng.dwg' in said, said)
    link.close()
    acad.kill()
    said = Claude(mine)
    check('AutoCAD đã đóng', 'Chưa thấy AutoCAD' in words(said.call('cad_info')))
    said.close()

print(f'Hỏng {len(bad)}: {bad}')
sys.exit(1 if bad else 0)
