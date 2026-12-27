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
line = [os.path.join(INSTALLED, 'VGD_AI_Chat.exe'), 'cad']
# Từ đáy cửa sổ tới đáy khung chat
UP = 66 + cs.PAD
LINE = 'GOI cad_draw ' + json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]})


def screen():
    box = wintypes.RECT()
    cs.user32.SystemParametersInfoW(0x30, 0, ctypes.byref(box), 0)
    return [box.left, box.top, box.right, box.bottom]


def forward(window):
    """Đưa cửa sổ khác ra trước như người dùng bấm vào nó."""
    cs.user32.ShowWindow(cs.P(window), 5)
    cs.user32.SetForegroundWindow(cs.P(window))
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
sent = lambda: [name for _, _, names in os.walk(os.path.join(DATA, 'VGD_AI_Chat', 'da_gui')) for name in names]
check('gửi rồi thì ảnh được giữ lại để xem', bool(wait(lambda: any(name.endswith('.png') for name in sent()), 20)), sent())
wait(lambda: False, 2)
kg.picture('chung_da_gui_anh')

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
cs.user32.PostMessageW(cs.P(window), 0x112, 0xF060, 0)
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
