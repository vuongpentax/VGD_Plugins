"""Bong bóng chung trên Windows thật: VGD_AI_Chat.exe đã cài, WebView2 thật, chuột và bàn phím thật, nổi trên cửa sổ đóng vai AutoCAD.

python dev/test_cua_so.py <thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>    (test_windows.py gọi)
"""
import ctypes
from ctypes import wintypes
import json
import os
import subprocess
import sys

import khung_gia as kg
import cua_so_that as cs
from cua_so_that import check, rect, shown, wait

INSTALLED, ACAD = sys.argv[1], int(sys.argv[2])
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
# Thông báo của Windows hiện đúng góc của bong bóng, che mất chỗ cần bấm; nó có bài riêng (test_thong_bao.py)
subprocess.run(['reg', 'add', r'HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications', '/v', 'ToastEnabled', '/t', 'REG_DWORD', '/d', '0', '/f'], stdout=subprocess.PIPE)
# Bài test trước để chuột trên ô nhắn thì lời mách của ô đó che nút tròn
cs.user32.SetCursorPos(5, 300)
line = [os.path.join(INSTALLED, 'VGD_AI_Chat.exe'), 'cad']
# Từ đáy cửa sổ tới đáy khung chat
UP = 66 + cs.PAD
LINE = 'GOI cad_draw ' + json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]})


def screen():
    box = wintypes.RECT()
    cs.user32.SystemParametersInfoW(0x30, 0, ctypes.byref(box), 0)
    return [box.left, box.top, box.right, box.bottom]


def order(what):
    """Nút trên thanh tiêu đề. Cửa sổ vừa hiện ra còn đang chờ trình duyệt nhận bàn phím, Windows bỏ mất lệnh gửi tới đúng lúc đó."""
    wait(lambda: False, 0.7)
    cs.user32.PostMessageW(cs.P(window), 0x112, what, 0)


def forward(window):
    """Đưa cửa sổ khác ra trước như người dùng bấm vào nó."""
    cs.user32.ShowWindow(cs.P(window), 5)
    # Windows chỉ cho đổi cửa sổ trước mặt khi người dùng vừa bấm gì đó: giữ Alt trong lúc đổi. Khung chat phóng to che kín thì bấm chuột vào góc không tới được cửa sổ kia
    cs.user32.keybd_event(0x12, 0, 0, 0)
    cs.user32.SetForegroundWindow(cs.P(window))
    cs.user32.keybd_event(0x12, 0, 2, 0)
    if cs.user32.GetForegroundWindow() != window:
        left, top, right, _ = rect(window)
        # Góc trái, để khỏi trúng khung chat đang nằm trên
        cs.click(left + 200, top + 12)
    return bool(wait(lambda: cs.user32.GetForegroundWindow() == window, 5))


def backdrop(color):
    """Cửa sổ một màu, che hết màn hình, nằm dưới bong bóng."""
    code = "import tkinter as t; w=t.Tk(); w.overrideredirect(True); w.geometry('%dx%d+0+0' % (w.winfo_screenwidth(), w.winfo_screenheight())); w.configure(bg='" + color + "'); w.after(60000, w.destroy); w.mainloop()"
    started = subprocess.Popen([sys.executable, '-c', code])
    wait(lambda: cs.windows(started.pid), 15)
    wait(lambda: False, 1)
    return started


main = cs.biggest(cs.windows(ACAD))
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
check('hiện cửa sổ', bool(window))
cs.ready(window, up=UP)
area = screen()
x, y = area[2] - 52, area[3] - 52
cs.bubble(window, area, 'chung')
cs.send(window, 'vẽ giúp anh một đường\nGOI cad_info\n' + LINE, up=UP)
check('gõ, gửi, vẽ được, không phải bật gì trong AutoCAD', bool(wait(lambda: 'Đã vẽ 1 hình' in cs.talk(DATA), 40)), cs.talk(DATA)[-800:])
wait(lambda: False, 1.5)
kg.picture('chung_dang_chat')

at = rect(window)
spot = (at[2] - 28 - cs.PAD, at[3] - 28 - cs.PAD)
for color in ('white', 'black'):
    behind = backdrop(color)
    if color == 'black':
        cs.smooth(window, 'chung_nen_black')
        checks = [cs.moving(lambda: cs.click(*spot), at) for _ in range(2)]
        cs.click(*spot)
        wait(lambda: False, 0.8)
        cs.click(*spot)
        cs.flash([(at[0], at[1] + 40, at[0] + 3, at[3] - 120), (at[0] + 40, at[1], at[2] - 40, at[1] + 3), (at[0] + 20, at[3] - 60, spot[0] - 45, at[3])], 'chung_bung_nen_den')
        check('bấm nút tròn thì khung thu, bung có chuyển động', min(checks) >= 1, checks)
    else:
        kg.picture('chung_nen_white')
    behind.kill()
cs.user32.ShowWindow(cs.P(main), 3)
check('bấm qua phần mềm khác phóng to hết màn hình, bong bóng vẫn nổi ở trên', forward(main) and bool(wait(lambda: cs.at(*spot) == window, 5)), (cs.at(*spot), window))
cs.click(*spot)
check('thu lại còn nút tròn', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) != window and cs.at(*spot) == window, 10)))
wait(lambda: False, 0.6)
kg.picture('chung_tren_phan_mem')

# Hỏi phép lúc người dùng đang ở phần mềm khác: có lời nhắn cạnh bong bóng, không giành con trỏ
cs.click(*spot)
cs.settle(window, lambda: None)
path = os.path.join(DATA, 'VGD_AI_Chat', 'settings.json')
with open(path, encoding='utf-8') as f:
    settings = json.load(f)
settings['folder'] = DATA.replace('\\', '/')
settings['modes'] = {settings['folder'].lower(): 'default'}
with open(path, 'w', encoding='utf-8') as f:
    json.dump(settings, f)
cs.send(window, 'vẽ thêm một đường\nCHO 4\n' + LINE, up=UP)
wait(lambda: len(kg.heard(DATA)) == 2, 20)
cs.click(*spot)
wait(lambda: False, 0.6)
forward(main)
note = (spot[0] - 28 - 10 - 98, spot[1])
check('chờ cho phép thì hiện lời nhắn cạnh bong bóng', bool(wait(lambda: cs.at(*note) == window, 20)))
# Mấy dải hẹp quanh lời nhắn: trên, dưới, bên trái
cs.flash([(note[0] - 90, note[1] - 31, note[0] + 60, note[1] - 21), (note[0] - 90, note[1] + 22, note[0] + 60, note[1] + 31), (note[0] - 110, note[1] - 8, note[0] - 100, note[1] + 8)], 'chung_loi_nhan')
check('con trỏ vẫn ở phần mềm đang dùng', cs.user32.GetForegroundWindow() == main)
wait(lambda: False, 0.6)
kg.picture('chung_cho_phep_thu_gon')
cs.click(*note)
check('bấm lời nhắn thì khung bung ra', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) == window, 10)))
wait(lambda: False, 1)
kg.picture('chung_cho_phep')
at = rect(window)
cs.click(at[2] - 54, at[3] - 68 - UP)
check('bấm Dừng thì lượt đang chờ cho phép dừng', bool(wait(lambda: 'Đã dừng.' in cs.talk(DATA), 10)), cs.talk(DATA)[-300:])

# ---- ba ô phần mềm: bấm thì đưa cửa sổ ra trước, hoặc mở; bản SketchUp giả lấy đường dẫn của nó làm tên cửa sổ
def tile(number):
    left, top, right, _ = rect(window)
    wide = (right - left - 2 * cs.PAD - 2 - 20 - 8) / 3
    return round(left + cs.PAD + 11 + wide * (number + 0.5) + 4 * number), top + cs.PAD + 72


def sketchups():
    """Số tiến trình => đường dẫn."""
    said = subprocess.run(['powershell', '-NoProfile', '-Command', 'ConvertTo-Json -Compress @(Get-Process SketchUp -ErrorAction SilentlyContinue | Select-Object Id, Path)'], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace').strip()
    return {one['Id']: one['Path'] for one in json.loads(said or '[]')}


wait(lambda: False, 3)
kg.picture('chung_ba_o_den')
cs.user32.ShowWindow(cs.P(main), 6)
wait(lambda: False, 0.5)
cs.click(*tile(2))
check('bấm ô AutoCAD đang thu nhỏ thì cửa sổ hiện lại, ra trước', bool(wait(lambda: cs.user32.GetForegroundWindow() == main and not cs.user32.IsIconic(cs.P(main)), 10)))
cs.click(*tile(0))
found = wait(sketchups, 15) or {}
check('bấm ô SketchUp chưa mở thì mở bản có trên máy', len(found) == 1 and '2026' in ''.join(found.values()), found)
first = next(iter(found), 0)
sketch = wait(lambda: next(iter(cs.windows(first)), None), 15)
wait(lambda: False, 3)
forward(main)
cs.click(*tile(0))
check('bấm nữa thì đưa ra trước, không mở thêm', bool(wait(lambda: cs.user32.GetForegroundWindow() == sketch, 10)) and len(sketchups()) == 1, sketchups())
wait(lambda: False, 2.5)
kg.picture('chung_ba_o_da_mo')
cs.user32.SetCursorPos(*tile(0))
for kind in (8, 16):
    cs.user32.mouse_event(kind, 0, 0, 0, 0)
wait(lambda: False, 0.8)
kg.picture('chung_chon_ban')
cs.keys(0x28)
cs.keys(0x0D)
check('chuột phải chọn bản khác thì mở đúng bản đó', bool(wait(lambda: '2024' in ''.join(sketchups().values()), 15)), sketchups())
subprocess.run(['taskkill', '/f', '/im', 'SketchUp.exe'], stdout=subprocess.PIPE)

# ---- dán ảnh vào chat: bấm xem thì khung rộng ra, đóng thì về cũ; gửi đi thì giữ lại để xem
from PIL import Image
paste = os.path.join(DATA, 'anh dan.png')
Image.new('RGB', (1200, 800), (40, 110, 160)).save(paste)
subprocess.run(['powershell', '-NoProfile', '-STA', '-Command', 'Set-Clipboard -LiteralPath $env:VGD_ANH'], env={**os.environ, 'VGD_ANH': paste})
at = rect(window)
cs.click((at[0] + at[2]) // 2, at[3] - UP - 116)
wait(lambda: False, 0.5)
cs.keys(0x11, 0x56)
wait(lambda: False, 1.5)
kg.picture('chung_dan_anh')
cs.click(at[0] + 68, at[3] - UP - 167)
check('bấm ảnh vừa dán thì khung rộng ra, nút tròn đứng yên', bool(wait(lambda: rect(window)[2] - rect(window)[0] > (at[2] - at[0]) * 1.5 and rect(window)[2:] == at[2:], 10)), (at, rect(window)))
wait(lambda: False, 1)
kg.picture('chung_xem_anh')
cs.keys(0x1B)
check('đóng thì khung về cỡ cũ', bool(wait(lambda: rect(window) == at, 10)), (at, rect(window)))
cs.send(window, 'giống hình ni', up=UP)
sent = lambda: [os.path.join(folder, name) for folder, _, names in os.walk(os.path.join(DATA, 'VGD_AI_Chat', 'da_gui')) for name in names]
check('gửi rồi thì ảnh được giữ lại để xem', bool(wait(lambda: any(name.endswith('.png') for name in sent()), 20)), sent())
wait(lambda: False, 2)
kg.picture('chung_da_gui_anh')

# ---- chụp vùng: bấm nút, màn hình phủ tối, kéo chọn một vùng, ảnh vào ô nhắn; Esc thì thôi
def snip():
    cs.click(at[0] + 263, at[3] - UP - 93)
    return wait(lambda: next((one for one in cs.windows(frame.pid) if one != window), None), 10)


cover = snip()
check('bấm Chụp vùng thì phủ cả màn hình, khung chat không che', bool(cover) and rect(cover) == (0, 0, cs.user32.GetSystemMetrics(0), cs.user32.GetSystemMetrics(1)) and cs.at(*spot) == cover, (cover and rect(cover), cs.at(*spot)))
wait(lambda: False, 0.6)
kg.picture('chung_chup_vung')
cs.user32.SetCursorPos(120, 200)
cs.user32.mouse_event(2, 0, 0, 0, 0)
for step in range(1, 11):
    cs.user32.SetCursorPos(120 + 32 * step, 200 + 20 * step)
    wait(lambda: False, 0.03)
kg.picture('chung_chup_vung_keo')
cs.user32.mouse_event(4, 0, 0, 0, 0)
check('thả chuột thì hết phủ, khung chat hiện lại đúng chỗ', bool(wait(lambda: not cs.user32.IsWindow(cs.P(cover)) and cs.at(*spot) == window, 10)) and rect(window) == at, rect(window))
wait(lambda: False, 1.5)
kg.picture('chung_chup_vung_xong')
before = set(sent())
cs.send(window, 'xem hình vừa chụp', up=UP)
new = wait(lambda: [name for name in sent() if name not in before and name.endswith('.png')], 20) or []
sizes = [Image.open(name).size for name in new]
check('ảnh gửi đi đúng vùng đã kéo', (320, 200) in sizes, sizes)
wait(lambda: False, 2)
cover = snip()
wait(lambda: False, 0.5)
cs.keys(0x1B)
check('Esc thì thôi', bool(cover) and bool(wait(lambda: not cs.user32.IsWindow(cs.P(cover)) and cs.at(*spot) == window, 10)))
wait(lambda: False, 1)

# ---- kéo mép cho khung to lên, phóng to, trả về; bong bóng đứng nguyên
def hold(start, by):
    """Nhấn chuột ở một chỗ, kéo đi, thả."""
    cs.user32.SetCursorPos(*start)
    wait(lambda: False, 0.3)
    cs.user32.mouse_event(2, 0, 0, 0, 0)
    wait(lambda: False, 0.3)
    for step in range(1, 11):
        cs.user32.SetCursorPos(start[0] + by[0] * step // 10, start[1] + by[1] * step // 10)
        wait(lambda: False, 0.03)
    wait(lambda: False, 0.2)
    cs.user32.mouse_event(4, 0, 0, 0, 0)
    cs.settle(window, lambda: None)


hold((at[0] + cs.PAD + 3, at[1] + cs.PAD + 3), (-150, 20))
wide = rect(window)
check('kéo góc thì khung đổi cỡ theo, bong bóng đứng nguyên', abs(at[0] - wide[0] - 150) <= 2 and abs(wide[1] - at[1] - 20) <= 2 and wide[2:] == at[2:], (at, wide))
kg.picture('chung_keo_to')
# Nút phóng to nằm ngoài cùng bên phải đầu khung
corner = (at[2] - cs.PAD - 25, wide[1] + cs.PAD + 26)
cs.click(*corner)
check('bấm nút phóng to thì khung đầy chỗ trống, bong bóng đứng nguyên', bool(wait(lambda: rect(window)[0] <= area[0] + 20 and rect(window)[2:] == at[2:], 10)), (area, rect(window)))
wait(lambda: False, 1)
kg.picture('chung_phong_to')
cs.click(corner[0], rect(window)[1] + cs.PAD + 26)
check('bấm nữa thì về cỡ vừa kéo', bool(wait(lambda: rect(window) == wide, 10)), (wide, rect(window)))
cs.settle(window, lambda: None)
hold((wide[0] + cs.PAD + 3, wide[1] + cs.PAD + 3), (at[0] - wide[0], at[1] - wide[1]))
check('kéo về cỡ cũ', all(abs(a - b) <= 2 for a, b in zip(rect(window), at)), (at, rect(window)))
at = rect(window)
cs.click(corner[0] - 36, at[1] + cs.PAD + 26)
check('nút thu nhỏ trên đầu khung thì còn bong bóng', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) != window and cs.at(*spot) == window, 10)))
wait(lambda: False, 0.6)
cs.click(*spot)
cs.settle(window, lambda: None)

# ---- chọn thư mục bằng bảng của Explorer: dán đường dẫn, Enter
place = os.path.join(DATA, 'THU MUC MOI')
os.makedirs(place, exist_ok=True)
subprocess.run(['powershell', '-NoProfile', '-STA', '-Command', 'Set-Clipboard -Value $env:VGD_CHU'], env={**os.environ, 'VGD_CHU': place})
cs.click(at[0] + cs.PAD + (at[2] - at[0] - 2 * cs.PAD - 70) // 2, at[1] + cs.PAD + 37)


def kind(found):
    name = ctypes.create_unicode_buffer(80)
    cs.user32.GetClassNameW(cs.P(found), name, 80)
    return name.value


dialog = wait(lambda: kind(cs.user32.GetForegroundWindow()) == '#32770' and cs.user32.GetForegroundWindow(), 10)
wait(lambda: False, 1.5)
kg.picture('chung_chon_thu_muc')
check('bấm Thư mục thì mở bảng của Explorer, nằm trên bong bóng', bool(dialog) and bool(cs.inside(dialog, 'DIRECTUI')), dialog)
# Bảng phải mở sẵn ở thư mục đang dùng. Chữ trên thanh địa chỉ mỗi bản Windows một khác, không đọc được thì bỏ qua
shown_at = [said for said in cs.texts(dialog) if ':\\' in said]
print('thanh địa chỉ:', shown_at, flush=True)
if shown_at:
    check('bảng mở sẵn ở thư mục đang dùng', any(said.rstrip('\\').endswith('Local') for said in shown_at), shown_at)
cs.keys(0x11, 0x56)
wait(lambda: False, 0.5)
# Enter lần đầu là vào thư mục đó, lần nữa là chọn: cách của Windows
cs.keys(0x0D)
wait(lambda: False, 4)
if cs.user32.IsWindow(cs.P(dialog)):
    cs.keys(0x0D)
chosen = lambda: json.load(open(path, encoding='utf-8')).get('folder', '')
check('dán đường dẫn, Enter thì đổi thư mục', bool(wait(lambda: chosen().replace('\\', '/').endswith('/THU MUC MOI'), 10)), chosen())
wait(lambda: False, 1)

# ---- bot nhắc tới file thì bấm mở được
with open(os.path.join(place, 'Bang ke (tang 1).txt'), 'w') as f:
    f.write('a')
cs.send(window, 'NOI Đã xuất [Bang ke.txt](<file:///%s>)' % os.path.join(place, 'Bang ke (tang 1).txt').replace('\\', '/'), up=UP)
wait(lambda: False, 5)
kg.picture('chung_file_bam_duoc')

# ---- ghi chú: bấm một nút là chụp AutoCAD, bấm lên hình là có số, gõ, Enter hai lần là gửi
cs.click(at[0] + 116, at[3] - UP - 93)
check('bấm Ghi chú thì khung rộng ra', bool(wait(lambda: rect(window)[2] - rect(window)[0] > (at[2] - at[0]) * 1.5, 10)), (at, rect(window)))
wait(lambda: False, 4)
big = rect(window)
cs.click(big[0] + (big[2] - big[0] - 264) // 3, (big[1] + big[3] - UP) // 2)
wait(lambda: False, 1)
for letter in 'DAY NET':
    cs.keys(ord(letter))
wait(lambda: False, 0.5)
cs.click(big[0] + (big[2] - big[0] - 264) * 2 // 3, (big[1] + big[3] - UP) // 2 + 40)
wait(lambda: False, 1)
for letter in 'BO CUNG':
    cs.keys(ord(letter))
wait(lambda: False, 1)
kg.picture('chung_ghi_chu')
cs.keys(0x0D)
cs.keys(0x0D)
check('chấm hai chỗ, gõ rồi Enter hai lần thì gửi cả hai ghi chú', bool(wait(lambda: '1. day net' in cs.talk(DATA).lower() and '2. bo cung' in cs.talk(DATA).lower(), 20)), cs.talk(DATA)[-600:])
check('gửi xong thì khung về cỡ cũ', bool(wait(lambda: rect(window) == at, 10)), (at, rect(window)))
wait(lambda: False, 3)
kg.picture('chung_da_gui_ghi_chu')

cs.user32.ShowWindow(cs.P(main), 6)
wait(lambda: False, 1)
check('phần mềm thu nhỏ thì bong bóng vẫn ở đó', shown(window) and cs.at(*spot) == window)
cs.user32.ShowWindow(cs.P(main), 9)
check('bấm nút ở phần mềm khác thì vẫn một bong bóng: chương trình thứ hai tự thoát', subprocess.run([line[0], 'su'], timeout=30).returncode == 0)
check('và bong bóng ẩn', bool(wait(lambda: not shown(window), 10)))
subprocess.run([line[0], 'max'], timeout=30)
check('bấm nữa thì hiện', bool(wait(lambda: shown(window), 10)))
check('SketchUp gọi dậy để hỏi (hien) mà bong bóng đang chạy thì không bị ẩn mất', subprocess.run([line[0], 'hien'], timeout=30).returncode == 0 and not wait(lambda: not shown(window), 1.5))
# Ẩn, hiện liên tục: cửa sổ lúc nào cũng phải trả lời ngay
slow = 0
for _ in range(16):
    subprocess.run([line[0], 'max'], timeout=30)
    slow = max(slow, cs.answers(window))
if not shown(window):
    subprocess.run([line[0], 'max'], timeout=30)
check('ẩn, hiện 16 lần liền, cửa sổ không đứng', slow < 3 and bool(wait(lambda: shown(window), 10)), slow)
order(0xF060)
check('bấm X thì ẩn, phần chat chạy tiếp', bool(wait(lambda: not shown(window), 10)) and frame.poll() is None, (shown(window), frame.poll()))
subprocess.run(line, timeout=30)
wait(lambda: shown(window), 10)
check('có một phần chat, một phần nối đang chạy', cs.running('rubyw.exe') == 1 and cs.running('VGD_AutoCAD_MCP.exe') == 1, (cs.running('rubyw.exe'), cs.running('VGD_AutoCAD_MCP.exe')))
# Tắt hẳn tại chỗ, rồi mở lại
at = rect(window)
spot = (at[2] - 28 - cs.PAD, at[3] - 28 - cs.PAD)
cs.user32.SetCursorPos(*spot)
wait(lambda: False, 1)
from PIL import ImageGrab
near = ImageGrab.grab((spot[0] - 42, spot[1] - 42, spot[0] + 42, spot[1] + 42))
near.resize((504, 504), Image.NEAREST).save(os.path.join(DATA, 'nut_x.png'))
kg.picture('chung_nut_x', os.path.join(DATA, 'nut_x.png'))
cs.click(spot[0] + 22, spot[1] - 24)
wait(lambda: False, 1)
kg.picture('chung_hoi_tat')
check('bấm nút tắt nhỏ thì hỏi trước, chưa tắt', frame.poll() is None and shown(window))
cs.keys(0x0D)
check('bấm Tắt thì tắt hẳn, phần chat và phần nối tắt theo', wait(lambda: frame.poll() is not None, 15) is True and bool(wait(lambda: not cs.running('rubyw.exe') and not cs.running('VGD_AutoCAD_MCP.exe'), 20)), frame.poll())


def put(side):
    """Chỗ đặt khung cho lần mở sau."""
    with open(path, encoding='utf-8') as f:
        now = json.load(f)
    now.setdefault('tray_chung', {})['side'] = side
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(now, f)


# ---- khung tự do: như cửa sổ thường, có nút thu nhỏ, phóng to, có ô trên thanh tác vụ
put('free')
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
cs.ready(window)
style, more = [cs.user32.GetWindowLongW(cs.P(window), one) for one in (-16, -20)]
check('khung tự do có nút thu nhỏ, phóng to, có ô trên thanh tác vụ', style & 0x30000 == 0x30000 and more & 0x40000 and not more & 0x80, (hex(style), hex(more)))
kg.picture('chung_tu_do')
plain = rect(window)
order(0xF030)
check('phóng to thì đầy màn hình', bool(wait(lambda: cs.user32.IsZoomed(cs.P(window)), 10)))
wait(lambda: False, 1.5)
kg.picture('chung_tu_do_phong_to')
check('phóng to rồi thì không đè lên phần mềm khác', forward(main) and cs.at((area[0] + area[2]) // 2, (area[1] + area[3]) // 2) == main, (cs.user32.GetForegroundWindow(), main, window))
subprocess.run(line, timeout=30)
check('bấm nút ở phần mềm thì khung đang phóng to hiện ra trước, không ẩn', bool(wait(lambda: cs.user32.GetForegroundWindow() == window, 10)) and shown(window))
order(0xF120)
check('trả về cỡ cũ, lại nổi trên hết', bool(wait(lambda: rect(window) == plain and cs.user32.GetWindowLongW(cs.P(window), -20) & 8, 10)), (plain, rect(window)))
order(0xF020)
check('thu nhỏ xuống thanh tác vụ', bool(wait(lambda: cs.user32.IsIconic(cs.P(window)), 10)))
subprocess.run(line, timeout=30)
check('bấm nút ở phần mềm thì hiện lại đúng cỡ', bool(wait(lambda: not cs.user32.IsIconic(cs.P(window)) and rect(window) == plain, 10)), (plain, rect(window)))
# Phần vẽ trang của Windows tắt ngang: cửa sổ phải tự hiện lại, không để trống trơn
subprocess.run(['powershell', '-NoProfile', '-Command', "Get-CimInstance Win32_Process -Filter \"Name='msedgewebview2.exe'\" | Where-Object { $_.CommandLine -match 'VGD_AI_Chat' -and $_.CommandLine -match '--type=renderer' } | ForEach-Object { $_.ProcessId; Stop-Process -Id $_.ProcessId -Force }"])
wait(lambda: False, 5)
kg.picture('chung_tu_hien_lai')
cs.ready(window)
subprocess.run(['powershell', '-NoProfile', '-Command', "[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()"], stdout=subprocess.PIPE)
check('tắt khung tự do', wait(lambda: frame.poll() is not None, 20) is True)
wait(lambda: not cs.running('rubyw.exe'), 20)
put('bubble')
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
check('bấm nút ở phần mềm thì mở lại được', bool(window))
cs.ready(window, up=UP)

# Mép ở tỉ lệ hiển thị 125%, 150%. Máy test không đổi được thì bỏ qua, có ghi lại
subprocess.run(['powershell', '-NoProfile', '-Command', 'Set-DisplayResolution -Width 1920 -Height 1080 -Force'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
wait(lambda: False, 2)
for step in (1, 2):
    cs.user32.SystemParametersInfoW(0x009F, step, None, 1)
    if not wait(lambda: cs.user32.GetDpiForWindow(cs.P(window)) == 96 + 24 * step, 6):
        print('BỎ QUA tỉ lệ %d%%: máy này không đổi được, đang là %d' % (100 + 25 * step, cs.user32.GetDpiForWindow(cs.P(window))), flush=True)
        continue
    behind = backdrop('black')
    wait(lambda: False, 2)
    cs.smooth(window, 'chung_ti_le_%d' % (100 + 25 * step))
    behind.kill()
cs.user32.SystemParametersInfoW(0x009F, 0, None, 1)
wait(lambda: False, 2)

subprocess.run(['taskkill', '/f', '/pid', str(ACAD)], stdout=subprocess.PIPE)
wait(lambda: False, 5)
check('phần mềm vừa đóng thì bong bóng chờ một lúc', frame.poll() is None)
check('không mở lại phần mềm nào thì tự tắt', wait(lambda: frame.poll() is not None, 70) is True, frame.poll())
check('phần chat và phần nối cũng tắt', bool(wait(lambda: not cs.running('rubyw.exe') and not cs.running('VGD_AutoCAD_MCP.exe'), 20)))

# ---- mở từ biểu tượng ngoài màn hình, khi không có phần mềm nào: ở lại tới khi người dùng tắt
desktop = subprocess.run(['powershell', '-NoProfile', '-Command', "[Environment]::GetFolderPath('Desktop')"], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace').strip()
os.startfile(os.path.join(desktop, 'VGD AI Chat.lnk'))
number = lambda: int((subprocess.run(['powershell', '-NoProfile', '-Command', '(Get-Process VGD_AI_Chat -ErrorAction SilentlyContinue | Select-Object -First 1).Id'], stdout=subprocess.PIPE).stdout.decode().strip() or 0))
pid = wait(number, 20) or 0
window = wait(lambda: next(iter(cs.windows(pid)), None), 40)
check('bấm biểu tượng ngoài màn hình thì mở được khung chat', bool(window))
cs.ready(window, up=UP)
kg.picture('chung_tu_man_hinh')
wait(lambda: False, 45)
check('không mở phần mềm nào vẫn ở lại', number() == pid and shown(window))
at = rect(window)
spot = (at[2] - 28 - cs.PAD, at[3] - 28 - cs.PAD)
cs.click(*spot)
check('thu gọn được', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) != window, 10)))
wait(lambda: False, 0.6)
os.startfile(os.path.join(desktop, 'VGD AI Chat.lnk'))
check('bấm biểu tượng lần nữa thì khung bung ra, không ẩn đi', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) == window, 15)) and number() == pid)
wait(lambda: False, 0.6)
subprocess.run(['powershell', '-NoProfile', '-Command', "[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()"], stdout=subprocess.PIPE)
check('trình cài đặt vẫn tắt được nó', bool(wait(lambda: not cs.running('VGD_AI_Chat.exe') and not cs.running('rubyw.exe'), 20)))
cs.finish(DATA)
