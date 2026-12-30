"""Thông báo của Windows ở góc màn hình (window/ThongBao.cs), trên Windows thật với bản đã cài.

python dev/test_thong_bao.py <thư mục đã cài>    (test_windows.py gọi)
"""
import ctypes
from ctypes import wintypes
import os
import subprocess
import sys

import khung_gia as kg
import cua_so_that as cs
from cua_so_that import P, check, rect, user32, wait

INSTALLED = sys.argv[1]
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
UP = 66 + cs.PAD
shell32 = ctypes.windll.shell32


class Tray(ctypes.Structure):
    _fields_ = [('size', wintypes.DWORD), ('window', P), ('number', ctypes.c_uint), ('guid', ctypes.c_byte * 16)]


def tray():
    """Cửa sổ ẩn đang giữ biểu tượng ở khay của khung chat, None là không có biểu tượng."""
    for one in cs._each(lambda f: user32.EnumWindows(f, 0)):
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(P(one), ctypes.byref(owner))
        if owner.value != frame.pid:
            continue
        for number in range(4):
            if shell32.Shell_NotifyIconGetRect(ctypes.byref(Tray(ctypes.sizeof(Tray), one, number)), ctypes.byref(wintypes.RECT())) == 0:
                return one
    return None


def on_screen(words):
    """Phần trợ năng của Windows có thấy chữ này trên màn hình không."""
    line = '''[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$is = New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty, $env:TEN)
foreach ($top in [Windows.Automation.AutomationElement]::RootElement.FindAll('Children', [Windows.Automation.Condition]::TrueCondition)) { if ($top.FindFirst('Descendants', $is)) { $top.Current.ClassName; $top.Current.Name } }'''
    return subprocess.run(['powershell', '-NoProfile', '-Command', line], stdout=subprocess.PIPE, env={**os.environ, 'TEN': words}).stdout.decode('utf-8', 'replace').split('\n')


frame = subprocess.Popen([os.path.join(INSTALLED, 'VGD_AI_Chat.exe'), 'desktop'])
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
cs.ready(window, up=UP)
code = "import tkinter as t; w=t.Tk(); w.title('khac'); w.geometry('500x400+20+60'); w.after(180000, w.destroy); w.mainloop()"
other = subprocess.Popen([sys.executable, '-c', code])
away = wait(lambda: next(iter(cs.windows(other.pid)), None), 15)
at = rect(window)

# Máy test bật sẵn Không làm phiền: mở bảng thông báo (Win+N), nút đó đang được chọn, bấm phím cách để tắt
cs.keys(0x5B, 0x4E)
wait(lambda: False, 3)
cs.keys(0x20)
wait(lambda: False, 2)
kg.picture('thong_bao_tat_khong_lam_phien')
cs.keys(0x1B)
wait(lambda: False, 1)

cs.send(window, 'xem thử\nNOI Xong rồi, đang nhìn khung chat.', up=UP)
wait(lambda: 'Xong rồi, đang nhìn' in cs.talk(DATA), 20)
check('đang nhìn khung chat thì không báo', wait(tray, 3) is None)

cs.send(window, 'Dựng tủ bếp dưới\nCHO 3\nNOI Đã dựng xong **7 tấm**, chưa có tấm nào chồng nhau.', up=UP)
cs.click(200, 72)
check('đã qua phần mềm khác', bool(wait(lambda: user32.GetForegroundWindow() == away, 5)))
found = wait(tray, 25)
check('làm xong lúc người dùng ở phần mềm khác thì có thông báo', bool(found))
check('thông báo không giành con trỏ', user32.GetForegroundWindow() == away)
wait(lambda: False, 1.5)
kg.picture('thong_bao_xong')
print('thấy trên màn hình:', on_screen('Bot đã làm xong'), flush=True)
# Bảng thông báo có giữ lại không
cs.keys(0x5B, 0x4E)
wait(lambda: False, 3)
kg.picture('thong_bao_trong_bang')
print('thấy trong bảng thông báo:', on_screen('Bot đã làm xong'), flush=True)
cs.keys(0x1B)
wait(lambda: False, 1)
# Thu gọn khung trong lúc đó: bấm vào thông báo phải bung ra. Không bấm X, vì không có phần mềm nào mở mà ẩn khung thì nó tự tắt
middle = ((at[0] + at[2]) // 2, at[1] + 200)
cs.click(at[2] - 28 - cs.PAD, at[3] - 28 - cs.PAD)
check('thu gọn khung chat', bool(wait(lambda: cs.at(*middle) != window, 5)))
cs.click(200, 72)
# WM_TRAYMOUSEMESSAGE của NotifyIcon, NIN_BALLOONUSERCLICK: tin Windows gửi khi người dùng bấm vào thông báo
user32.PostMessageW(P(found or 0), 0x800, 0, 0x405)
check('bấm vào thông báo thì khung chat hiện ra', bool(wait(lambda: cs.at(*middle) == window, 10)))
check('và cất biểu tượng ở khay', bool(wait(lambda: tray() is None, 5)))

cs.send(window, 'Xuất file\nCHO 3\nHONG You have hit your usage limit', up=UP)
cs.click(200, 72)
check('gặp lỗi cũng có thông báo', bool(wait(tray, 25)))
wait(lambda: False, 1.5)
kg.picture('thong_bao_loi')
wait(lambda: False, 10)
cs.click((at[0] + at[2]) // 2, at[3] - 116 - UP)
check('tự bấm vào khung chat thì biểu tượng ở khay cũng hết', bool(wait(lambda: tray() is None, 5)))
# Chuột để trên ô nhắn thì lời mách của ô đó che mất chỗ bài test sau cần bấm
user32.SetCursorPos(5, 300)
other.kill()
subprocess.run(['powershell', '-NoProfile', '-Command', "[Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set()"], stdout=subprocess.PIPE)
check('tắt được', wait(lambda: frame.poll() is not None, 20) is True)
cs.finish(DATA)
