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
        cs.click((left + right) // 2, top + 12)
    return bool(wait(lambda: cs.user32.GetForegroundWindow() == window, 5))


main = cs.biggest(cs.windows(ACAD))
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
check('hiện cửa sổ', bool(window))
cs.ready(window, up=66)
area = screen()
x, y = area[2] - 52, area[3] - 52
cs.bubble(window, area, 'chung')
cs.send(window, 'vẽ giúp anh một đường\nGOI cad_info\n' + LINE, up=66)
check('gõ, gửi, vẽ được, không phải bật gì trong AutoCAD', bool(wait(lambda: 'Đã vẽ 1 hình' in cs.talk(DATA), 40)), cs.talk(DATA)[-800:])
wait(lambda: False, 1.5)
kg.picture('chung_dang_chat')

at = rect(window)
spot = (at[2] - 28, at[3] - 28)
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
cs.send(window, 'vẽ thêm một đường\nCHO 4\n' + LINE, up=66)
wait(lambda: len(kg.heard(DATA)) == 2, 20)
cs.click(*spot)
forward(main)
note = (spot[0] - 28 - 10 - 98, spot[1])
check('chờ cho phép thì hiện lời nhắn cạnh bong bóng', bool(wait(lambda: cs.at(*note) == window, 20)))
check('con trỏ vẫn ở phần mềm đang dùng', cs.user32.GetForegroundWindow() == main)
wait(lambda: False, 0.6)
kg.picture('chung_cho_phep_thu_gon')
cs.click(*note)
check('bấm lời nhắn thì khung bung ra', bool(wait(lambda: cs.at(spot[0], spot[1] - 150) == window, 10)))
wait(lambda: False, 1)
kg.picture('chung_cho_phep')
at = rect(window)
cs.click(at[2] - 40, at[3] - 134)
check('bấm Dừng thì lượt đang chờ cho phép dừng', bool(wait(lambda: 'Đã dừng.' in cs.talk(DATA), 10)), cs.talk(DATA)[-300:])

cs.user32.ShowWindow(cs.P(main), 6)
wait(lambda: False, 1)
check('phần mềm thu nhỏ thì bong bóng vẫn ở đó', shown(window) and cs.at(*spot) == window)
cs.user32.ShowWindow(cs.P(main), 9)
check('bấm nút ở phần mềm khác thì vẫn một bong bóng: chương trình thứ hai tự thoát', subprocess.run([line[0], 'su'], timeout=30).returncode == 0)
check('và bong bóng ẩn', bool(wait(lambda: not shown(window), 10)))
subprocess.run([line[0], 'max'], timeout=30)
check('bấm nữa thì hiện', bool(wait(lambda: shown(window), 10)))
cs.user32.PostMessageW(cs.P(window), 0x112, 0xF060, 0)
check('bấm X thì ẩn, phần chat chạy tiếp', bool(wait(lambda: not shown(window), 10)) and frame.poll() is None)
subprocess.run(line, timeout=30)
wait(lambda: shown(window), 10)
check('có một phần chat, một phần nối đang chạy', cs.running('rubyw.exe') == 1 and cs.running('VGD_AutoCAD_MCP.exe') == 1, (cs.running('rubyw.exe'), cs.running('VGD_AutoCAD_MCP.exe')))
subprocess.run(['taskkill', '/f', '/pid', str(ACAD)], stdout=subprocess.PIPE)
wait(lambda: False, 5)
check('phần mềm vừa đóng thì bong bóng chờ một lúc', frame.poll() is None)
check('không mở lại phần mềm nào thì tự tắt', wait(lambda: frame.poll() is not None, 70) is True, frame.poll())
check('phần chat và phần nối cũng tắt', bool(wait(lambda: not cs.running('rubyw.exe') and not cs.running('VGD_AutoCAD_MCP.exe'), 20)))
cs.finish(DATA)
