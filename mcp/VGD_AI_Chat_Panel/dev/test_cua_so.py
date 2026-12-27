"""Cửa sổ khung chat cho AutoCAD trên Windows thật: VGD_AI_Chat.exe đã cài, WebView2 thật, chuột và bàn phím thật, áp mép và đi theo cửa sổ đóng vai AutoCAD.

python dev/test_cua_so.py <thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>    (test_windows.py gọi)
"""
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
cs.choose(DATA, 'cad', 'right')

main = cs.biggest(cs.windows(ACAD))
sheet = cs.inside(main, 'MDICLIENT')
line = [os.path.join(INSTALLED, 'VGD_AI_Chat.exe'), 'cad', str(ACAD)]
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
check('hiện cửa sổ', bool(window))


def beside():
    """Mép phải khung trùng mép phải vùng vẽ, cao bằng vùng vẽ."""
    a, b = rect(window), rect(sheet)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]


check('áp mép phải vùng vẽ', bool(wait(beside, 30)), (rect(window), rect(sheet)))
check('phần chat nối được với phần nối AutoCAD', bool(wait(lambda: cs.running('VGD_AutoCAD_MCP.exe'), 20)))
cs.ready(window)
kg.picture('cad_1')
cs.send(window, 'vẽ giúp anh một đường\nGOI cad_info\nGOI cad_draw ' + json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]}))
check('gõ, gửi, vẽ được', bool(wait(lambda: 'Đã vẽ 1 hình' in cs.talk(DATA), 40)), cs.talk(DATA)[-800:])
wait(lambda: False, 1.5)
kg.picture('cad_2')
cs.user32.SetWindowPos(cs.P(main), None, 90, 60, 860, 640, 0x14)
check('AutoCAD đổi chỗ, đổi cỡ thì đi theo', bool(wait(beside, 10)), (rect(window), rect(sheet)))
cs.user32.ShowWindow(cs.P(main), 6)
check('AutoCAD thu nhỏ thì ẩn', bool(wait(lambda: not shown(window), 10)))
cs.user32.ShowWindow(cs.P(main), 9)
check('mở lại thì hiện, vẫn áp mép', bool(wait(lambda: shown(window) and beside(), 15)), (rect(window), rect(sheet)))
check('gõ lệnh lần nữa thì chương trình thứ hai tự thoát', subprocess.run(line, timeout=30).returncode == 0)
check('và khung ẩn', bool(wait(lambda: not shown(window), 10)))
subprocess.run(line, timeout=30)
check('gõ nữa thì hiện', bool(wait(lambda: shown(window), 10)))
cs.user32.PostMessageW(cs.P(window), 0x112, 0xF060, 0)
check('bấm X thì ẩn, phần chat chạy tiếp', bool(wait(lambda: not shown(window), 10)) and frame.poll() is None)
subprocess.run(line, timeout=30)
wait(lambda: shown(window), 10)
cs.send(window, 'tin thứ hai')
check('mở lại vẫn nhắn tiếp được', bool(wait(lambda: 'Đã nghe: tin thứ hai' in cs.talk(DATA), 30)))
check('cùng một cuộc trò chuyện', len({g['session'] for g in kg.heard(DATA)}) == 1)

frame.kill()
wait(lambda: not cs.running('rubyw.exe'), 15)
cs.choose(DATA, 'cad', 'bubble')
frame = subprocess.Popen(line)
window = wait(lambda: next(iter(cs.windows(frame.pid)), None))
cs.ready(window, up=66)
cs.bubble(window, rect(sheet), 'cad_bong_bong')
cs.send(window, 'tin trong bong bóng', up=66)
check('bong bóng: nhắn được', bool(wait(lambda: 'Đã nghe: tin trong bong bóng' in cs.talk(DATA), 30)))
cs.user32.ShowWindow(cs.P(main), 6)
check('bong bóng: AutoCAD thu nhỏ thì ẩn', bool(wait(lambda: not shown(window), 10)))
cs.user32.ShowWindow(cs.P(main), 9)
wait(lambda: shown(window), 15)

check('có một phần chat đang chạy', cs.running('rubyw.exe') == 1)
subprocess.run(['taskkill', '/f', '/pid', str(ACAD)], stdout=subprocess.PIPE)
check('AutoCAD đóng thì khung tự đóng', wait(lambda: frame.poll() is not None, 20) is True, frame.poll())
check('phần chat và phần nối cũng tắt', bool(wait(lambda: not cs.running('rubyw.exe') and not cs.running('VGD_AutoCAD_MCP.exe'), 20)))
cs.finish(DATA)
