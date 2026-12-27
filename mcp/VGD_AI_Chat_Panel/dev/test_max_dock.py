"""Khung gắn trong cửa sổ 3ds Max: trình duyệt thật của Qt (PySide6), chương trình khung chat thật, 3ds Max và Claude Code giả.

Chạy: python dev/test_max_dock.py [thư mục đã cài]   (cần PySide6; Linux chạy qua xvfb-run)
VGD_SHOTS=<thư mục> thì lưu ảnh chụp.
"""
import faulthandler
import json
import os
import sys
import time

import khung_gia as kg

INSTALLED = sys.argv[1] if len(sys.argv) > 1 else None
sys.path[:0] = [str(kg.repo / 'mcp/VGD_3dsMax_MCP/dev')]
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
if kg.WINDOWS:
    # Máy test không có card đồ hoạ
    os.environ.setdefault('QT_QPA_PLATFORM', 'windows')
else:
    os.environ.setdefault('QTWEBENGINE_DISABLE_SANDBOX', '1')
faulthandler.enable()
import fake_max  # noqa: E402

RT = fake_max.install()
RT.enableAccelerators = True
from vgd_max_mcp import chat, scene, store  # noqa: E402
from vgd_max_mcp.qt import QtCore, QtWidgets  # noqa: E402

if kg.WINDOWS:
    QtCore.QCoreApplication.setAttribute(QtCore.Qt.AA_UseSoftwareOpenGL)
check_first = chat.web()
QtCore.QCoreApplication.setAttribute(QtCore.Qt.AA_ShareOpenGLContexts)
APP = QtWidgets.QApplication([])
window = QtWidgets.QMainWindow()
window.setCentralWidget(QtWidgets.QTextEdit('vùng vẽ'))
window.resize(1300, 820)
window.show()
failed = []


def check(name, got, want=True):
    print('%s %s' % ('ĐẠT' if got == want else 'SAI', name), '' if got == want else '-> %r' % (got,), flush=True)
    if got != want:
        failed.append(name)


def pump(done, seconds=40):
    end = time.time() + seconds
    while not done():
        box.tick()
        APP.processEvents()
        if time.time() > end:
            raise AssertionError('chờ quá lâu: %r' % (out_text(),))
        time.sleep(0.003)


def run(code, then):
    box.view.page().runJavaScript(code, 0, then)


def out_text():
    got = []
    if box.view:
        run('document.body.innerText', got.append)
        end = time.time() + 2
        while not got and time.time() < end:
            APP.processEvents()
    return got


def js(code):
    out = []
    run(code, out.append)
    pump(lambda: out)
    return out[0]


def shot(name):
    if os.environ.get('VGD_SHOTS'):
        end = time.time() + 0.6
        pump(lambda: time.time() > end)
        file = os.path.join(DATA, name + '.png')
        window.grab().save(file)
        kg.picture(name, file)


check('3ds Max không mở đường cho trình duyệt thì dùng cửa sổ riêng', check_first, None)
chat._notes = []
chat.Chat._tell = lambda self, words: chat._notes.append(words)
box = chat.Chat(scene.Tools(), window)
if not INSTALLED:
    box.toggle()
    check('chưa cài thì báo, không mở khung', (chat._notes, box.dock), ([chat.NOT_INSTALLED], None))
    line = kg.command('max')
    chat.command = lambda: (line, line)
    chat.os.path.isfile, real = (lambda _: True), chat.os.path.isfile
    chat.folder = lambda: DATA
box.toggle()
if not INSTALLED:
    chat.os.path.isfile = real
check('khung gắn bên phải', window.dockWidgetArea(box.dock), QtCore.Qt.RightDockWidgetArea)
pump(lambda: box.view is not None)
pump(lambda: js("document.body && document.body.dataset.app") == 'max')
check('trang tự nhận ra đang ở 3ds Max', js("document.body.dataset.app"), 'max')
pump(lambda: store.settings().get('khung_thu') == 0)
if APP.activeWindow() is None:
    # Màn hình ảo không có trình quản lý cửa sổ
    APP.setActiveWindow(window)
check('thử: trả về undefined', js("void 0"), None)
check('thử: gọi sketchup', js("sketchup.links(); 1"), 1)
check('thử: gọi sketchup, undefined', js("sketchup.links()"), None)
end = time.time() + 2
pump(lambda: time.time() > end)
box.view.setFocus()
pump(lambda: not RT.enableAccelerators, 10)
check('gõ trong khung thì tắt phím tắt của 3ds Max', RT.enableAccelerators, False)
end = time.time() + 2
pump(lambda: time.time() > end)
check('thử: sau khi có con trỏ, chờ 2 giây', True)
check('thử: trả số', js("1"), 1)
check('thử: undefined', js("void 0"), None)
TEXT = 'chào em, dựng giúp anh cái hộp\nGOI max_scene_info\nGOI max_build ' + json.dumps({'viec': 'dựng hộp', 'mon': [{'ten': 'Hộp', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}]}, ensure_ascii=False)
js("sketchup.pick_mode('default')")
js("const i = document.querySelector('#text'); i.focus(); i.value = %s; i.dispatchEvent(new Event('input'))" % json.dumps(TEXT))
shot('max_1')
js("document.querySelector('#send').click()")
pump(lambda: 'Cho phép sửa trong 3ds Max' in js('document.body.innerText'))
shot('max_2')
check('chưa bấm thì chưa sửa', len(RT.objects), 0)
js("[...document.querySelectorAll('button')].find(b => /^Cho phép/.test(b.innerText.trim()) && b.offsetParent).click()")
pump(lambda: 'Đã nghe: chào em' in js('document.body.innerText'))
check('bấm cho phép thì dựng', len(RT.objects), 1)
shot('max_3')
window.centralWidget().setFocus()
pump(lambda: RT.enableAccelerators)
box.toggle()
check('bấm menu lần nữa thì ẩn khung', box.dock.isVisible(), False)
box.toggle()
check('rồi hiện lại, đoạn chat còn nguyên', (box.dock.isVisible(), 'Đã nghe: chào em' in js('document.body.innerText')), (True, True))
box.view.setUrl(QtCore.QUrl('http://example.com/'))
end = time.time() + 1
pump(lambda: time.time() > end)
check('trang không đi đâu ngoài khung chat', box.view.url().host(), '127.0.0.1')
process = box.process
process.kill()
pump(lambda: box.process is None)
check('phần chat tắt ngang thì nói rõ', box.dock.widget().text(), chat.STOPPED)
if not INSTALLED:
    chat.os.path.isfile = lambda _: True
box.toggle()
pump(lambda: box.view is not None)
pump(lambda: 'Đã nghe: chào em' in (js('document.body.innerText') or ''))
check('mở lại thì đoạn chat vẫn còn', True)
process = box.process
box.shutdown()
check('tắt 3ds Max thì phần chat tự tắt', process.wait(15), 0)
kg.clean(DATA, INSTALLED)
print('CÓ %d LỖI' % len(failed) if failed else 'TẤT CẢ ĐẠT')
sys.stdout.flush()
os._exit(1 if failed else 0)
