"""Cửa sổ khung chat cho AutoCAD trên Windows thật: VGD_AI_Chat.exe đã cài, WebView2 thật, áp mép và đi theo cửa sổ đóng vai AutoCAD.

python dev/test_cua_so.py <thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>    (test_windows.py gọi; cần playwright để bấm trong trang)
"""
import ctypes
from ctypes import wintypes
import json
import os
import subprocess
import sys
import time

import khung_gia as kg

INSTALLED, ACAD = sys.argv[1], int(sys.argv[2])
PORT = 9223
user32 = ctypes.windll.user32
user32.SetProcessDPIAware()
user32.FindWindowW.restype = user32.FindWindowExW.restype = user32.GetForegroundWindow.restype = ctypes.c_void_p
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
bad = []


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else '  %s' % (detail,)), flush=True)
    if not ok:
        bad.append(name)


def wait(what, seconds=40):
    end = time.time() + seconds
    while time.time() < end:
        got = what()
        if got:
            return got
        time.sleep(0.05)
    return None


def windows(pid):
    found = []

    def each(window, _):
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(ctypes.c_void_p(window), ctypes.byref(owner))
        if owner.value == pid and user32.IsWindowVisible(ctypes.c_void_p(window)):
            found.append(window)
        return True
    user32.EnumWindows(ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)(each), 0)
    return found


def rect(window):
    box = wintypes.RECT()
    user32.GetWindowRect(ctypes.c_void_p(window), ctypes.byref(box))
    return box.left, box.top, box.right, box.bottom


def shown(window):
    return bool(user32.IsWindowVisible(ctypes.c_void_p(window)))


main = max(windows(ACAD), key=lambda w: (rect(w)[2] - rect(w)[0]) * (rect(w)[3] - rect(w)[1]))
sheet = user32.FindWindowExW(ctypes.c_void_p(main), None, None, None)


def find_sheet():
    found = []

    def each(window, _):
        name = ctypes.create_unicode_buffer(80)
        user32.GetClassNameW(ctypes.c_void_p(window), name, 80)
        if 'MDICLIENT' in name.value.upper():
            found.append(window)
        return True
    user32.EnumChildWindows(ctypes.c_void_p(main), ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)(each), 0)
    return found[0]


sheet = find_sheet()
line = [os.path.join(INSTALLED, 'VGD_AI_Chat.exe'), 'cad', str(ACAD)]
frame = subprocess.Popen(line, env=dict(os.environ, WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS='--remote-debugging-port=%d' % PORT))
window = wait(lambda: next(iter(windows(frame.pid)), None))
check('hiện cửa sổ', bool(window))


def beside():
    """Mép phải khung trùng mép phải vùng vẽ, cao bằng vùng vẽ."""
    a, b = rect(window), rect(sheet)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]


from playwright.sync_api import sync_playwright  # noqa: E402

with sync_playwright() as play:
    def connect():
        try:
            return play.chromium.connect_over_cdp('http://127.0.0.1:%d' % PORT)
        except Exception as error:  # trang chưa mở xong
            why.append(str(error))
            return None
    why = []
    browser = wait(connect, 60)
    if browser is None:
        kg.picture('cad_hong')
        log = os.path.join(DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        print(why[-1][:600], open(log, encoding='utf-8').read()[:3000] if os.path.exists(log) else 'không có lỗi ghi lại',
              subprocess.run(['tasklist'], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace')[-3000:], sep='\n')
    page = wait(lambda: next((p for p in browser.contexts[0].pages if p.url.startswith('http://127.0.0.1')), None))
    page.wait_for_function("document.body.dataset.app === 'cad'")
    check('trang tự nhận ra đang ở AutoCAD', True)
    check('có tên bản vẽ', bool(wait(lambda: 'Mặt bằng.dwg' in page.inner_text('header'), 15)), page.inner_text('header'))
    check('áp mép phải vùng vẽ', bool(wait(beside, 20)), (rect(window), rect(sheet)))
    page.wait_for_function("document.querySelector('#text').offsetParent !== null")
    page.fill('#text', 'vẽ giúp anh một đường\nGOI cad_info\nGOI cad_draw ' + json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]}))
    page.click('#send')
    page.wait_for_function("document.body.innerText.includes('Đã nghe: vẽ giúp')", timeout=60000)
    check('vẽ được qua khung chat', 'Đã vẽ 1 hình' in page.inner_text('body'), page.inner_text('body')[-600:])
    user32.SetForegroundWindow(ctypes.c_void_p(main))
    time.sleep(1)
    kg.picture('cad_1')
    user32.SetWindowPos(ctypes.c_void_p(main), None, 90, 60, 860, 640, 0x14)
    check('AutoCAD đổi chỗ, đổi cỡ thì đi theo', bool(wait(beside, 10)), (rect(window), rect(sheet)))
    user32.ShowWindow(ctypes.c_void_p(main), 6)
    check('AutoCAD thu nhỏ thì ẩn', bool(wait(lambda: not shown(window), 10)))
    user32.ShowWindow(ctypes.c_void_p(main), 9)
    check('mở lại thì hiện, vẫn áp mép', bool(wait(lambda: shown(window) and beside(), 15)), (rect(window), rect(sheet)))
    check('gõ lệnh lần nữa thì chương trình thứ hai tự thoát', subprocess.run(line, timeout=30).returncode == 0)
    check('và khung ẩn', bool(wait(lambda: not shown(window), 10)))
    subprocess.run(line, timeout=30)
    check('gõ nữa thì hiện', bool(wait(lambda: shown(window), 10)))
    check('đoạn chat còn nguyên', 'Đã nghe: vẽ giúp' in page.inner_text('body'))
    page.evaluate("sketchup.tray('left')")
    check('áp mép trái', bool(wait(lambda: rect(window)[0] == rect(sheet)[0], 10)), (rect(window), rect(sheet)))
    kg.picture('cad_2')
    page.evaluate("sketchup.tray('right')")
    page.evaluate("location.href = 'http://example.com/'")
    time.sleep(1)
    check('trang không đi đâu ngoài khung chat', page.url.startswith('http://127.0.0.1'), page.url)

rubies = subprocess.run(['tasklist', '/fi', 'imagename eq rubyw.exe', '/fo', 'csv', '/nh'], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace')
check('có một phần chat đang chạy', rubies.count('rubyw.exe') == 1, rubies)
subprocess.run(['taskkill', '/f', '/pid', str(ACAD)], stdout=subprocess.PIPE)
check('AutoCAD đóng thì khung tự đóng', wait(lambda: frame.poll() is not None, 20) is True, frame.poll())
check('phần chat cũng tắt', bool(wait(lambda: 'rubyw.exe' not in subprocess.run(['tasklist', '/fi', 'imagename eq rubyw.exe', '/nh'], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace'), 20)))
log = os.path.join(DATA, 'VGD_AI_Chat', 'khung_loi.txt')
check('không có lỗi ghi lại', not os.path.exists(log), open(log, encoding='utf-8').read()[:3000] if os.path.exists(log) else '')
print('Hỏng %d: %s' % (len(bad), bad))
sys.exit(1 if bad else 0)
