"""Cửa sổ cho test_bong_bong.py: một cửa sổ chính có vùng vẽ con, và một hộp thoại thuộc nó, trong là Chromium nhúng (CEF) hiện đúng trang khung chat,
tức là cùng cách SketchUp làm UI::HtmlDialog. Cần cefpython3 (Python 3.9), chỉ chạy trên Windows.

python dev/bong_bong_cua_so.py <thư mục tạm>     in ra: CUA_SO <cửa sổ chính> <vùng vẽ> <hộp thoại>, rồi GOI <JSON [tên, tham số]> mỗi lần trang gọi sang.
                                                 nhận ở stdin: mỗi dòng một tin JSON cho trang
"""
import ctypes
from ctypes import wintypes
import json
import os
import pathlib
import shutil
import sys
import threading

from cefpython3 import cefpython as cef

user32, kernel32 = ctypes.windll.user32, ctypes.windll.kernel32
P = ctypes.c_void_p
UI = pathlib.Path(__file__).resolve().parent.parent / 'runtime/vgd_ai_chat/ui'
NAME = 'VGD_THU_BONG_BONG'


class WNDCLASS(ctypes.Structure):
    _fields_ = [('style', wintypes.UINT), ('proc', P), ('a', ctypes.c_int), ('b', ctypes.c_int), ('instance', P), ('icon', P), ('cursor', P), ('brush', P), ('menu', wintypes.LPCWSTR), ('name', wintypes.LPCWSTR)]


def make(title, style, box, owner):
    user32.CreateWindowExW.restype = P
    user32.CreateWindowExW.argtypes = [wintypes.DWORD, wintypes.LPCWSTR, wintypes.LPCWSTR, wintypes.DWORD] + [ctypes.c_int] * 4 + [P] * 4
    kernel32.GetModuleHandleW.restype = P
    return user32.CreateWindowExW(0, NAME, title, style, box[0], box[1], box[2], box[3], owner, None, kernel32.GetModuleHandleW(None), None)


def say(words):
    print(words, flush=True)


folder = os.path.join(sys.argv[1], 'ui')
shutil.copytree(str(UI), folder)
page = pathlib.Path(folder) / 'index.html'
page.write_text(page.read_text(encoding='utf-8').replace('<head>', '<head><script>window.sketchup = new Proxy({}, { get: (_, name) => (...args) => goi(JSON.stringify([name, args])) });</script>', 1), encoding='utf-8')

user32.SetProcessDPIAware()
kind = WNDCLASS(name=NAME, brush=2, proc=ctypes.cast(user32.DefWindowProcW, P).value)
user32.RegisterClassW(ctypes.byref(kind))
VISIBLE, FRAME, CHILD, DIALOG = 0x10000000, 0x00CF0000, 0x40000000, 0x00CC0000
main = make('SketchUp gia', VISIBLE | FRAME, [30, 20, 940, 690], None)
view = make('', VISIBLE | CHILD, [40, 20, 840, 590], main)
dialog = make('VGD AI Chat', VISIBLE | DIALOG, [200, 60, 436, 600], main)

cef.Initialize({'multi_threaded_message_loop': False, 'log_severity': cef.LOGSEVERITY_ERROR, 'log_file': os.path.join(sys.argv[1], 'cef.log')})
info = cef.WindowInfo()
info.SetAsChild(dialog, [0, 0, 420, 560])
browser = cef.CreateBrowserSync(info, url=page.as_uri())
bindings = cef.JavascriptBindings(bindToFrames=False, bindToPopups=False)
bindings.SetFunction('goi', lambda text: say('GOI ' + text))
browser.SetJavascriptBindings(bindings)


last = [None, 0]


def regrow():
    """Như SketchUp thật: hộp thoại đã bị bỏ viền, vậy mà mỗi lần đổi cỡ, lát sau nó vẫn cộng thêm bề dày viền vào."""
    box = wintypes.RECT()
    user32.GetWindowRect(P(dialog), ctypes.byref(box))
    size = (box.right - box.left, box.bottom - box.top)
    if user32.GetWindowLongW(P(dialog), -16) & 0x00C40000 or size == last[0]:
        last[1] = 0
        return
    last[1] += 1
    if last[1] > 3:
        last[0] = (size[0] + 16, size[1] + 39)
        user32.SetWindowPos(P(dialog), None, 0, 0, last[0][0], last[0][1], 0x0016)


def fit():
    """Trang luôn đầy hộp thoại."""
    regrow()
    box, inner = wintypes.RECT(), P(browser.GetWindowHandle())
    user32.GetClientRect(P(dialog), ctypes.byref(box))
    now = wintypes.RECT()
    user32.GetClientRect(inner, ctypes.byref(now))
    if (now.right, now.bottom) != (box.right, box.bottom):
        user32.SetWindowPos(inner, None, 0, 0, box.right, box.bottom, 0x0014)
        browser.NotifyMoveOrResizeStarted()
    cef.PostDelayedTask(cef.TID_UI, 30, fit)


def listen():
    for line in sys.stdin:
        cef.PostTask(cef.TID_UI, browser.ExecuteJavascript, 'receive(%s)' % line.strip())
    cef.PostTask(cef.TID_UI, cef.QuitMessageLoop)


fit()
threading.Thread(target=listen, daemon=True).start()
say('CUA_SO %d %d %d' % (main, view, dialog))
cef.MessageLoop()
os._exit(0)
