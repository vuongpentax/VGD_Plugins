"""Mở, đóng khung VGD AI Chat từ 3ds Max (chat.py), với một chương trình đóng vai cửa sổ khung chat. Cửa sổ thật: mcp/VGD_AI_Chat_Panel/dev/test_max_dock.py."""
import json
import os
import sys
import tempfile
import time
import unittest

import fake_max

fake_max.install()
os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
from vgd_max_mcp import chat, scene  # noqa: E402
from vgd_max_mcp.qt import QtCore, QtWidgets  # noqa: E402

APP = QtWidgets.QApplication([])
# Ghi lại những gì nhận được, thoát khi bị đóng đầu vào
ECHO = '''import os, sys
with open(sys.argv[1], "w") as f:
    f.write(os.environ["VGD_KHUNG"] + "\\n"); f.flush()
    for line in sys.stdin:
        if line.strip() == "CHET": sys.exit(3)
        f.write(line); f.flush()
    f.write("HET\\n")
'''


class Chat(unittest.TestCase):
    def setUp(self):
        self.window = QtWidgets.QMainWindow()
        self.window.setCentralWidget(QtWidgets.QTextEdit())
        side = QtWidgets.QDockWidget('x', self.window)
        side.setWidget(QtWidgets.QTextEdit())
        self.window.addDockWidget(QtCore.Qt.LeftDockWidgetArea, side)
        self.window.resize(900, 600)
        self.window.show()
        self.notes, self.log = [], os.path.join(tempfile.mkdtemp(), 'nhan.txt')
        chat.Chat._tell = lambda _, words: self.notes.append(words)
        self.box = chat.Chat(scene.Tools(), self.window)
        self.addCleanup(self.box.shutdown)

    def start(self):
        chat.program, chat.command = lambda: sys.executable, lambda: [sys.executable, '-c', ECHO, self.log]
        self.box.toggle()

    def heard(self):
        try:
            with open(self.log) as f:
                return f.read().splitlines()
        except OSError:
            return []

    def pump(self, done):
        end = time.time() + 20
        while not done():
            self.box.tick()
            APP.processEvents()
            self.assertLess(time.time(), end, self.heard())
            time.sleep(0.005)

    def test_not_installed(self):
        chat.program = lambda: '/khong/co'
        self.box.toggle()
        self.assertEqual(([chat.NOT_INSTALLED], None), (self.notes, self.box.process))

    def test_talk(self):
        self.start()
        self.pump(lambda: len(self.heard()) >= 2)
        given = json.loads(self.heard()[0])
        self.assertEqual((os.getpid(), self.box.link.port, self.box.link.key), (given['pid'], given['port'], given['key']))
        middle = self.window.centralWidget()
        where = middle.mapTo(self.window, QtCore.QPoint(0, 0))
        self.assertGreater(where.x(), 0)
        self.assertEqual('VUNG %d %d %d %d' % (where.x(), where.y(), middle.width(), middle.height()), self.heard()[1])
        self.window.resize(1000, 700)
        self.pump(lambda: len(self.heard()) == 3)
        self.box.toggle()
        self.pump(lambda: self.heard()[-1] == 'TAT_BAT')
        process = self.box.process
        self.box.shutdown()
        self.assertEqual(0, process.wait(10))
        self.assertEqual('HET', self.heard()[-1])

    def test_panel_dies(self):
        self.start()
        self.pump(lambda: self.heard())
        self.box._say('CHET')
        self.pump(lambda: self.box.process is None)
        self.assertIsNone(self.box.link)
        self.start()
        self.pump(lambda: self.heard())
        self.assertIsNotNone(self.box.process)


if __name__ == '__main__':
    unittest.main()
