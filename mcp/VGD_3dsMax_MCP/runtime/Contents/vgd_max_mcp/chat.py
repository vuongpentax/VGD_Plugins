"""Khung VGD AI Chat trong 3ds Max: mở cửa sổ khung chat, cho nó biết chỗ vùng nhìn để áp mép, và nhận việc của nó qua ve.py.

Khung chat là chương trình riêng (mcp/VGD_AI_Chat_Panel), dùng đúng mã của khung chat trong SketchUp. Không nhúng trang vào cửa sổ 3ds Max:
trình duyệt kèm Qt của 3ds Max 2022, 2025 tắt ngang khi bấm vào ô nhắn (dev/ của khung chat), mà nó tắt là 3ds Max tắt theo, mất cảnh chưa lưu.
"""
import os
import queue
import subprocess
import threading

from . import ve
from .qt import QtCore, QtWidgets

TITLE = 'VGD AI Chat'
NOT_INSTALLED = 'Chưa cài khung VGD AI Chat trên máy này. Chạy CAI_DAT.BAT trong gói cài VGD AI Chat rồi mở lại 3ds Max.'


def program():
    return os.path.join(os.environ.get('LOCALAPPDATA') or '', 'Programs', 'VGD_AI_Chat', 'VGD_AI_Chat.exe')


def command():
    return [program(), 'max']


class Chat(object):
    def __init__(self, tools, window):
        self.tools, self.window = tools, window
        self.link = self.process = self.lines = self.area = None

    def toggle(self):
        if self.process is None:
            return self.start()
        return self._say('TAT_BAT')

    def start(self):
        if not os.path.isfile(program()):
            return self._tell(NOT_INSTALLED)
        self.link = self.link or ve.PanelLink(self.tools)
        self.process = subprocess.Popen(command(), stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=ve.env(self.link), cwd=os.path.dirname(program()),
                                        creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        self.lines, self.area = queue.Queue(), None
        threading.Thread(target=self._read, args=(self.process, self.lines), daemon=True).start()
        return None

    def shutdown(self):
        """Đóng đầu vào là khung chat tự thoát, kể cả lượt đang chạy."""
        process, self.process = self.process, None
        if process:
            process.stdin.close()
        if self.link:
            self.link.shutdown()
            self.link = None

    @staticmethod
    def _read(process, lines):
        process.stdout.read()
        lines.put(None)

    def _say(self, words):
        try:
            self.process.stdin.write((words + '\n').encode('utf-8'))
            self.process.stdin.flush()
        except OSError:
            pass

    def tick(self):
        if self.process is None:
            return
        if not self.lines.empty():
            return self.shutdown()
        self.link.tick()
        area = self._views()
        if area and area != self.area:
            self.area = area
            self._say('VUNG %d %d %d %d' % area)

    def _views(self):
        """Chỗ của vùng nhìn trong cửa sổ 3ds Max: trái, trên, rộng, cao, tính bằng điểm ảnh thật từ góc trong của cửa sổ. None là không biết."""
        middle = self.window.centralWidget() if isinstance(self.window, QtWidgets.QMainWindow) else None
        if middle is None or not middle.isVisible():
            return None
        corner, scale = middle.mapTo(self.window, QtCore.QPoint(0, 0)), self.window.devicePixelRatioF()
        return tuple(int(round(v * scale)) for v in (corner.x(), corner.y(), middle.width(), middle.height()))

    def _tell(self, words):
        QtWidgets.QMessageBox.information(self.window, TITLE, words)
