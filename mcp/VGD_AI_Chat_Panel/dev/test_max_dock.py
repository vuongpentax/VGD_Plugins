"""Cửa sổ khung chat của 3ds Max trên Windows thật: bản đã cài, WebView2 thật, chuột và bàn phím thật; 3ds Max là cửa sổ Qt giả có vùng nhìn và khung dock bên trái.

python dev/test_max_dock.py <thư mục đã cài>    (test_windows.py gọi; cần PySide6 hoặc PySide2)
"""
import json
import os
import sys

import khung_gia as kg

INSTALLED = sys.argv[1]
os.environ['QT_QPA_PLATFORM'] = 'windows'
sys.path[:0] = [str(kg.repo / 'mcp/VGD_3dsMax_MCP/dev')]
import cua_so_that as cs  # noqa: E402
from cua_so_that import check, rect, shown  # noqa: E402

DATA = kg.place(INSTALLED)
kg.prepare(DATA)
cs.choose(DATA, 'max', 'right')
import fake_max  # noqa: E402

RT = fake_max.install()
from vgd_max_mcp import chat, scene  # noqa: E402
from vgd_max_mcp.qt import QtCore, QtWidgets  # noqa: E402

APP = QtWidgets.QApplication([])
window = QtWidgets.QMainWindow()
window.setWindowTitle('3ds Max gia')
views = QtWidgets.QTextEdit('vùng nhìn')
window.setCentralWidget(views)
side = QtWidgets.QDockWidget('Scene Explorer', window)
side.setWidget(QtWidgets.QTextEdit())
window.addDockWidget(QtCore.Qt.LeftDockWidgetArea, side)
window.setGeometry(60, 70, 900, 620)
window.show()
notes = []
chat.Chat._tell = lambda self, words: notes.append(words)
box = chat.Chat(scene.Tools(), window)


def pump():
    box.tick()
    APP.processEvents()


def wait(what, seconds=40):
    return cs.wait(what, seconds, pump)


real = chat.program
chat.program = lambda: os.path.join(DATA, 'khong_co.exe')
box.toggle()
check('chưa cài thì báo, không mở gì', notes == [chat.NOT_INSTALLED] and box.process is None)
chat.program = real
box.toggle()
frame = wait(lambda: next(iter(cs.windows(box.process.pid)), None))
check('hiện cửa sổ', bool(frame))


def beside():
    """Mép phải khung trùng mép phải vùng nhìn, cao bằng vùng nhìn; khung dock bên trái không bị che."""
    corner = views.mapToGlobal(QtCore.QPoint(0, 0))
    a = rect(frame)
    return (a[1], a[2], a[3]) == (corner.y(), corner.x() + views.width(), corner.y() + views.height())


check('áp mép phải vùng nhìn', bool(wait(beside, 30)), (rect(frame), views.geometry()))
cs.ready(frame, pump)
kg.picture('max_1')
cs.send(frame, 'dựng giúp anh cái hộp\nGOI max_scene_info\nGOI max_build ' + json.dumps({'viec': 'dựng hộp', 'mon': [{'ten': 'Hộp', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}]}), pump)
check('gõ, gửi, dựng được', bool(wait(lambda: len(RT.objects) == 1)), cs.talk(DATA)[-800:])
wait(lambda: 'Đã nghe: dựng giúp' in cs.talk(DATA))
wait(lambda: False, 1.5)
kg.picture('max_2')
window.resize(1000, 560)
check('3ds Max đổi cỡ thì đi theo', bool(wait(beside, 10)), (rect(frame), views.geometry()))
side.hide()
check('vùng nhìn đổi cỡ thì đi theo', bool(wait(beside, 10)), (rect(frame), views.geometry()))
box.toggle()
check('bấm menu lần nữa thì ẩn', bool(wait(lambda: not shown(frame), 10)))
box.toggle()
check('rồi hiện lại', bool(wait(lambda: shown(frame), 10)))
box.process.kill()
check('khung tắt ngang thì 3ds Max không sao, mở lại được', bool(wait(lambda: box.process is None, 10)))
wait(lambda: not cs.running('rubyw.exe'), 15)
cs.choose(DATA, 'max', 'bubble')
window.resize(900, 620)
box.toggle()
frame = wait(lambda: next(iter(cs.windows(box.process.pid)), None))
cs.ready(frame, pump, 66)
corner = views.mapToGlobal(QtCore.QPoint(0, 0))
cs.bubble(frame, [corner.x(), corner.y(), corner.x() + views.width(), corner.y() + views.height()], 'max_bong_bong', pump)
cs.send(frame, 'tin sau khi mở lại', pump, 66)
check('đoạn chat vẫn còn, nhắn tiếp được', bool(wait(lambda: 'Đã nghe: tin sau khi mở lại' in cs.talk(DATA))) and len({g['session'] for g in kg.heard(DATA)}) == 1)
process = box.process
box.shutdown()
check('tắt 3ds Max thì khung chat tự tắt', cs.wait(lambda: process.poll() is not None and not cs.running('rubyw.exe'), 20) is True)
cs.finish(DATA)
