"""Nút gạt Mở cùng Windows, trên Windows thật: bấm bằng chuột thật, rồi mở bằng chính biểu tượng nó đặt trong thư mục Startup, như lúc Windows đăng nhập.

python dev/test_mo_cung_windows.py <thư mục đã cài>    (test_windows.py gọi)
"""
import ctypes
from ctypes import wintypes
import json
import os
import subprocess
import sys
import threading
import time

import khung_gia as kg
import cua_so_that as cs
from cua_so_that import check, rect, wait

INSTALLED = sys.argv[1]
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
EXE = os.path.join(INSTALLED, 'VGD_AI_Chat.exe')
SETTINGS = os.path.join(DATA, 'VGD_AI_Chat', 'settings.json')
UP = 66 + cs.PAD


def shell(line, **more):
    # Windows PowerShell in chữ theo bảng mã cũ, nên ép về UTF-8
    line = '[Console]::OutputEncoding = [Text.Encoding]::UTF8; ' + line
    return subprocess.run(['powershell', '-NoProfile', '-Command', line], stdout=subprocess.PIPE, env={**os.environ, **more}).stdout.decode('utf-8', 'replace').strip()


STARTUP, DESKTOP = [os.path.join(shell("[Environment]::GetFolderPath('%s')" % name), 'VGD AI Chat.lnk') for name in ('Startup', 'Desktop')]


def link(path):
    return shell('$l = (New-Object -ComObject WScript.Shell).CreateShortcut($env:TEP); $l.TargetPath + "|" + $l.Arguments', TEP=path) if os.path.exists(path) else None


def find(name):
    """Giữa ô có tên này trong trang, hỏi qua phần trợ năng của Windows như trình đọc màn hình."""
    said = shell('''Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = [Windows.Automation.AutomationElement]::FromHandle([IntPtr][long]$env:CUA_SO)
$is = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty, $env:TEN)
foreach ($one in $root.FindAll('Descendants', $is)) { $b = $one.Current.BoundingRectangle; if ($one.Current.ControlType.ProgrammaticName -match 'CheckBox|Button' -and -not $b.IsEmpty) { "$([int]($b.X + $b.Width / 2)) $([int]($b.Y + $b.Height / 2))"; break } }''', CUA_SO=str(window), TEN=name)
    return tuple(int(v) for v in said.split()) if said else None


def switch(name):
    """Mở ngăn bên trái rồi bấm nút gạt."""
    left, top = rect(window)[:2]
    cs.click(left + cs.PAD + 25, top + cs.PAD + 26)
    wait(lambda: False, 1)
    spot = wait(lambda: find('Mở cùng Windows'), 40)
    check('thấy nút gạt Mở cùng Windows', bool(spot))
    kg.picture(name + '_truoc')
    if spot:
        cs.click(*spot)
    wait(lambda: False, 1.5)
    kg.picture(name)
    cs.click(left + cs.PAD + 25, top + cs.PAD + 26)
    wait(lambda: False, 0.6)


def stop():
    shell("[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()")
    return bool(wait(lambda: not cs.running('VGD_AI_Chat.exe') and not cs.running('rubyw.exe'), 20))


def started():
    """Cửa sổ của bong bóng vừa mở."""
    return wait(lambda: next(iter(cs.windows(int(shell('(Get-Process VGD_AI_Chat -ErrorAction SilentlyContinue | Select-Object -First 1).Id') or 0))), None), 40)


os.path.exists(STARTUP) and os.remove(STARTUP)
subprocess.Popen([EXE, 'desktop'])
window = started()
cs.ready(window, up=UP)
check('cài xong thì chưa tự mở cùng Windows', link(STARTUP) is None)
switch('mo_cung_windows_bat')
check('gạt bật thì có biểu tượng trong Startup, trỏ đúng chương trình', (link(STARTUP) or '').lower() == (EXE + '|cung_windows').lower(), link(STARTUP))
check('tắt được', stop())

# ---- như lúc đăng nhập: người dùng đang gõ ở cửa sổ khác
other = subprocess.Popen([sys.executable, '-c', "import tkinter as t; w=t.Tk(); w.geometry('500x300+60+60'); t.Entry(w).pack(); w.after(180000, w.destroy); w.mainloop()"])
mine = cs.biggest(wait(lambda: cs.windows(other.pid), 15))
cs.click(rect(mine)[0] + 200, rect(mine)[1] + 12)
wait(lambda: cs.user32.GetForegroundWindow() == mine, 5)
# Cửa sổ nào ở trước, từ lúc mở: để biết ai giành con trỏ, lúc nào
fronts, begun = [], time.time()


def watch():
    while len(fronts) < 60 and time.time() - begun < 25:
        front = cs.user32.GetForegroundWindow()
        if not fronts or fronts[-1][1] != front:
            fronts.append((round(time.time() - begun, 2), front))
        time.sleep(0.01)


threading.Thread(target=watch, daemon=True).start()
os.startfile(STARTUP)
window = started()
opened = round(time.time() - begun, 2)
box = wintypes.RECT()
cs.user32.SystemParametersInfoW(0x30, 0, ctypes.byref(box), 0)
spot = (box.right - 52, box.bottom - 52)
above = (spot[0], spot[1] - 150)
seen, drawn = [], 0
check('Windows mở thì hiện nút tròn', bool(wait(lambda: cs.at(*spot) == window or seen.append(cs.at(*above) == window), 60)))
drawn = round(time.time() - begun, 2)
wait(lambda: False, 2)
check('thu gọn sẵn, không bung khung chat ra giữa chừng', cs.at(*above) != window and not any(seen), sum(seen))
check('không giành con trỏ của cửa sổ đang dùng', [front for _, front in fronts] == [mine], (mine, window, opened, drawn, fronts))
kg.picture('mo_cung_windows_thu_gon')
again = subprocess.run([EXE, 'cung_windows'], timeout=30)
wait(lambda: False, 1.5)
check('đang chạy rồi thì thôi, không ẩn, không bung', again.returncode == 0 and cs.at(*spot) == window and cs.at(*above) != window)
os.startfile(DESKTOP)
check('bấm biểu tượng ngoài màn hình thì bung khung chat', bool(wait(lambda: cs.at(*above) == window, 15)))
cs.ready(window, up=UP)
cs.settle(window, lambda: None)
cs.send(window, 'chào', up=UP)
check('gõ, gửi được', bool(wait(lambda: 'Đã nghe: chào' in cs.talk(DATA), 40)), cs.talk(DATA)[-300:])
switch('mo_cung_windows_tat')
check('gạt tắt thì hết biểu tượng trong Startup, biểu tượng ngoài màn hình còn nguyên', not os.path.exists(STARTUP) and os.path.exists(DESKTOP))
check('tắt được lần nữa', stop())

# ---- khung để tự do thì nằm dưới thanh tác vụ
with open(SETTINGS, encoding='utf-8') as f:
    settings = json.load(f)
settings['tray_chung'] = dict(settings.get('tray_chung') or {}, side='free')
with open(SETTINGS, 'w', encoding='utf-8') as f:
    json.dump(settings, f)
cs.click(rect(mine)[0] + 200, rect(mine)[1] + 12)
subprocess.Popen([EXE, 'cung_windows'])
window = started()
check('khung tự do thì thu xuống thanh tác vụ', bool(wait(lambda: cs.user32.IsIconic(cs.P(window)), 60)))
check('cũng không giành con trỏ', cs.user32.GetForegroundWindow() == mine)
subprocess.run([EXE, 'desktop'], timeout=30)
check('bấm biểu tượng thì hiện lại', bool(wait(lambda: not cs.user32.IsIconic(cs.P(window)) and cs.user32.GetForegroundWindow() == window, 15)))
wait(lambda: False, 1.5)
kg.picture('mo_cung_windows_tu_do')
stop()
other.kill()
cs.finish(DATA)
