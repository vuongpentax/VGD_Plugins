"""Hỏi và bấm vào cửa sổ Windows thật, cho các bài test khung chat trên Windows."""
import ctypes
from ctypes import wintypes
import json
import os
import subprocess
import time

import khung_gia as kg

user32, kernel32 = ctypes.windll.user32, ctypes.windll.kernel32
if not user32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4)):
    user32.SetProcessDPIAware()
P = ctypes.c_void_p
user32.GetForegroundWindow.restype = user32.GetAncestor.restype = user32.WindowFromPoint.restype = P
user32.WindowFromPoint.argtypes = [wintypes.POINT]
kernel32.GlobalAlloc.restype = kernel32.GlobalLock.restype = P
kernel32.GlobalAlloc.argtypes = [ctypes.c_uint, ctypes.c_size_t]
kernel32.GlobalLock.argtypes = kernel32.GlobalUnlock.argtypes = [P]
user32.SetClipboardData.argtypes = [ctypes.c_uint, P]
bad = []


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else '  %s' % (detail,)), flush=True)
    if not ok:
        bad.append(name)


def wait(what, seconds=40, pump=lambda: None):
    end = time.time() + seconds
    while time.time() < end:
        pump()
        got = what()
        if got:
            return got
        time.sleep(0.02)
    return None


def _each(call):
    found = []
    call(ctypes.WINFUNCTYPE(ctypes.c_bool, P, P)(lambda window, _: found.append(window) or True))
    return found


def windows(pid):
    """Cửa sổ chính đang hiện của một chương trình."""
    def mine(window):
        owner = wintypes.DWORD()
        user32.GetWindowThreadProcessId(P(window), ctypes.byref(owner))
        return owner.value == pid and shown(window)
    return [w for w in _each(lambda f: user32.EnumWindows(f, 0)) if mine(w)]


def inside(window, wanted):
    """Cửa sổ con đầu tiên có tên loại này."""
    for child in _each(lambda f: user32.EnumChildWindows(P(window), f, 0)):
        name = ctypes.create_unicode_buffer(80)
        user32.GetClassNameW(P(child), name, 80)
        if wanted in name.value.upper():
            return child
    return None


def answers(window, most=5000):
    """Cửa sổ trả lời sau bao nhiêu giây, chờ tối đa most phần nghìn giây."""
    start = time.time()
    user32.SendMessageTimeoutW(P(window), 0, 0, 0, 0, most, None)
    return time.time() - start


def stacks(pid):
    """In các luồng của chương trình đang đứng, nếu máy có trình gỡ lỗi của Windows SDK."""
    tool = r'C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\cdb.exe'
    if not os.path.exists(tool):
        return print('không có cdb', flush=True)
    said = subprocess.run([tool, '-p', str(pid), '-pv', '-c', '.symopt+0x40;~*k 40;q'], stdout=subprocess.PIPE, timeout=120).stdout.decode('utf-8', 'replace')
    print(said[-15000:], flush=True)


def texts(window):
    """Chữ của các cửa sổ con."""
    found = []
    for child in _each(lambda f: user32.EnumChildWindows(P(window), f, 0)):
        said = ctypes.create_unicode_buffer(500)
        user32.GetWindowTextW(P(child), said, 500)
        found.append(said.value)
    return found


def rect(window):
    box = wintypes.RECT()
    user32.GetWindowRect(P(window), ctypes.byref(box))
    return box.left, box.top, box.right, box.bottom


def biggest(found):
    return max(found, key=lambda w: (rect(w)[2] - rect(w)[0]) * (rect(w)[3] - rect(w)[1]))


def shown(window):
    return bool(user32.IsWindowVisible(P(window)))


def click(x, y):
    user32.SetCursorPos(x, y)
    for kind in (2, 4):
        user32.mouse_event(kind, 0, 0, 0, 0)
        time.sleep(0.05)


def at(x, y):
    """Cửa sổ chính nhận chuột ở điểm này."""
    return user32.GetAncestor(P(user32.WindowFromPoint(wintypes.POINT(x, y))), 2)


def settle(window, pump):
    """Đợi cửa sổ đứng yên."""
    last = [None, 0]

    def still():
        now = rect(window)
        last[1] = last[1] + 1 if now == last[0] else 0
        last[0] = now
        return last[1] > 25
    wait(still, 10, pump)


# Mỗi phía của cửa sổ nới thêm 14 điểm cho bóng đổ, chỗ đó vẫn nhận chuột
PAD = 14


def smooth(window, name):
    """Mép có mịn không: để nền đen, đếm điểm ảnh xám nằm giữa viền sáng và nền ở vành nút tròn và ở góc khung chat. Cắt thẳng thì không có điểm nào."""
    from PIL import Image, ImageGrab
    left, top, right, bottom = rect(window)
    scale = user32.GetDpiForWindow(P(window)) / 96
    pad, size = round(PAD * scale), round(56 * scale)
    grey = lambda box, least, most: sum(n for n, c in ImageGrab.grab(box).convert('L').getcolors() if least < c < most)
    ring = (right - pad - size, bottom - pad - size, right - pad, bottom - pad)
    # Góc trên trái của nút: chỉ có nền đen, vành trắng, nút nâu (sáng khoảng 146)
    part = (ring[0], ring[1], ring[0] + size // 3, ring[1] + size // 3)
    corner = (left + pad, top + pad, left + pad + round(14 * scale), top + pad + round(14 * scale))
    found = grey(part, 20, 130) + grey(part, 160, 240), grey(corner, 20, 200)
    # Ảnh phóng to 5 lần: nút tròn và góc trên trái của khung
    part = [ImageGrab.grab(box).convert('RGB') for box in ((ring[0] - pad, ring[1] - pad, right, bottom), (left, top, left + size + 2 * pad, top + size + 2 * pad))]
    close = Image.new('RGB', (sum(one.width for one in part) * 5, max(one.height for one in part) * 5))
    for one, at_x in zip(part, (0, part[0].width * 5)):
        close.paste(one.resize((one.width * 5, one.height * 5), Image.NEAREST), (at_x, 0))
    file = os.path.join(os.environ.get('TEMP', '.'), name + '.png')
    close.save(file)
    kg.picture(name, file)
    check('mép mịn: %s' % name, found[0] >= 8 and found[1] >= 3, found)


def flash(boxes, name, seconds=1.5):
    """Chỗ trống quanh các hình, vừa mới lộ thêm: có loé trắng không. Chụp liên tiếp, lưu tấm trắng nhất."""
    from PIL import ImageGrab
    white = lambda box: sum(n for n, c in ImageGrab.grab(box).convert('L').getcolors() if c > 235)
    found, end = [], time.time() + seconds
    while time.time() < end:
        found.append(sum(white(box) for box in boxes))
        if found[-1] and found[-1] == max(found) and len(found) < 6:
            kg.picture('%s_%d' % (name, len(found)))
    check('không loé trắng: ' + name, not any(found), found[:12] + ['cuối', found[-1]])


def moving(what, box):
    """Làm một việc rồi chụp liên tiếp: có bao nhiêu hình khác nhau trước khi đứng yên."""
    from PIL import ImageGrab
    first = ImageGrab.grab(box).tobytes()
    what()
    shots, end = [], time.time() + 1
    while time.time() < end:
        shots.append(ImageGrab.grab(box).tobytes())
    return len(set(shots) - {first, shots[-1]})


def bubble(window, area, name, pump=lambda: None):
    """Khung kiểu bong bóng: bấm thu, kéo đi, bấm bung, bằng chuột thật. area: [trái, trên, phải, dưới] của màn hình, không kể thanh tác vụ. Cỡ hiển thị 100%."""
    # Bong bóng lúc chưa kéo: cách góc dưới phải 24 điểm, rộng 56
    x, y = area[2] - 52, area[3] - 52
    settle(window, pump)
    check('bong bóng: hiện ở góc dưới phải, khung bung ở trên', at(x, y) == window and at(x - 100, y - 120) == window, (rect(window), area))
    outside = [(-41, 41), (41, 41), (-100, 0)]
    check('bong bóng: ngoài hình nút là của phần mềm bên dưới', all(at(x + a, y + b) != window for a, b in outside), [(a, b) for a, b in outside if at(x + a, y + b) == window])
    box = rect(window)
    check('bong bóng: thanh tiêu đề và viền bị giấu', not user32.GetWindowLongW(P(window), -16) & 0x00C40000 and at(box[0] + 1, box[1] + 1) != window, box)
    kg.picture(name + '_bung')
    click(x, y)
    check('bong bóng: bấm thì thu lại còn nút tròn', bool(wait(lambda: at(x, y) == window and at(x - 100, y - 120) != window, 10, pump)))
    # Đưa chuột ra chỗ khác, để ảnh chụp nút tròn lúc bình thường
    user32.SetCursorPos(x - 300, y - 300)
    wait(lambda: False, 1, pump)
    kg.picture(name + '_thu')
    user32.SetCursorPos(x, y)
    user32.mouse_event(2, 0, 0, 0, 0)
    wait(lambda: False, 0.4, pump)
    for step in range(1, 21):
        user32.SetCursorPos(x - 10 * step, y - 9 * step)
        wait(lambda: False, 0.02, pump)
    wait(lambda: False, 0.2, pump)
    check('bong bóng: kéo thì đi theo chuột', at(x - 200, y - 180) == window and at(x, y) != window, rect(window))
    user32.mouse_event(4, 0, 0, 0, 0)
    settle(window, pump)
    check('bong bóng: thả ra thì nằm lại đó, vẫn thu gọn', at(x - 200, y - 180) == window and at(x - 241, y - 221) != window and at(x - 260, y - 180) != window, rect(window))
    click(x - 200, y - 180)
    check('bong bóng: bấm nữa thì khung bung ra', bool(wait(lambda: at((rect(window)[0] + rect(window)[2]) // 2, (rect(window)[1] + rect(window)[3]) // 2) == window, 10, pump)))
    settle(window, pump)
    kg.picture(name + '_doi_cho')


def keys(*codes):
    for code in codes:
        user32.keybd_event(code, user32.MapVirtualKeyW(code, 0), 0, 0)
    for code in reversed(codes):
        user32.keybd_event(code, user32.MapVirtualKeyW(code, 0), 2, 0)
    time.sleep(0.2)


def ready(window, pump=lambda: None, up=0):
    """Trang đã hiện xong: thấy nút gửi (chấm nâu) ở góc dưới bên phải. Lần mở đầu WebView2 dựng hồ sơ nên lâu hơn."""
    from PIL import ImageGrab

    def button():
        _, _, right, bottom = rect(window)
        part = ImageGrab.grab((right - 80, bottom - 130 - up, right, bottom - 40 - up)).convert('RGB')
        return sum(n for n, (r, g, b) in part.getcolors(8000) or [] if abs(r - 184) < 14 and abs(g - 138) < 14 and abs(b - 100) < 14) > 200
    check('trang chat hiện xong', bool(wait(button, 60, pump)))


def send(window, text, pump=lambda: None, up=0):
    """Bấm vào ô nhắn (nằm sát đáy khung), dán, Enter: như người dùng làm."""
    data = (text + '\0').encode('utf-16-le')
    block = kernel32.GlobalAlloc(2, len(data))
    ctypes.memmove(kernel32.GlobalLock(block), data, len(data))
    kernel32.GlobalUnlock(block)
    wait(lambda: user32.OpenClipboard(None), 5)
    user32.EmptyClipboard()
    user32.SetClipboardData(13, block)
    user32.CloseClipboard()
    left, _, right, bottom = rect(window)
    click((left + right) // 2, bottom - 116 - up)
    front = wait(lambda: user32.GetForegroundWindow() == window, 5, pump)
    check('bấm vào ô nhắn thì khung chat nhận bàn phím', bool(front), (user32.GetForegroundWindow(), window))
    wait(lambda: False, 1, pump)
    keys(0x11, 0x56)
    wait(lambda: False, 0.5, pump)
    keys(0x0D)


def talk(data):
    """Mọi tin trong các đoạn chat trên máy, gộp một chuỗi."""
    folder = os.path.join(data, 'VGD_AI_Chat', 'chats')
    text = ''
    for name in os.listdir(folder) if os.path.isdir(folder) else []:
        try:
            with open(os.path.join(folder, name), encoding='utf-8') as f:
                text += '\n'.join(str(m.get('text')) for m in json.load(f).get('log', []))
        except (OSError, ValueError):
            pass
    return text


def running(name):
    return subprocess.run(['tasklist', '/fi', 'imagename eq ' + name, '/fo', 'csv', '/nh'], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace').count(name)


def finish(data):
    log = os.path.join(data, 'VGD_AI_Chat', 'khung_loi.txt')
    words = ''
    if os.path.exists(log):
        with open(log, encoding='utf-8') as f:
            words = f.read()[:3000]
    check('không có lỗi ghi lại', not words, words)
    print('Hỏng %d: %s' % (len(bad), bad), flush=True)
    kg.clean(data, True)
    os._exit(1 if bad else 0)
