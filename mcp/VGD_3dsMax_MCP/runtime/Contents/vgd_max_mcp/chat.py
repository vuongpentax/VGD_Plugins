"""Bong bóng VGD AI Chat từ 3ds Max: mở hoặc ẩn nó, và nhận việc của nó qua ve.py.

Bong bóng là chương trình riêng (mcp/VGD_AI_Chat_Panel), một cái cho cả SketchUp, 3ds Max và AutoCAD. Không nhúng trang vào cửa sổ 3ds Max:
trình duyệt kèm Qt của 3ds Max 2022, 2025 tắt ngang khi bấm vào ô nhắn, mà nó tắt là 3ds Max tắt theo, mất cảnh chưa lưu.
"""
import os
import subprocess

from . import peer, ve
from .qt import QtWidgets

TITLE = 'VGD AI Chat'
NOT_INSTALLED = 'Chưa cài bong bóng VGD AI Chat trên máy này. Chạy CAI_DAT.BAT trong gói cài VGD AI Chat rồi mở lại 3ds Max.'


def program():
    return os.path.join(peer.folder(), 'VGD_AI_Chat.exe')


class Chat(object):
    def __init__(self, tools, window):
        self.tools, self.window, self.link = tools, window, None

    def start(self):
        """Có cài bong bóng thì mở sẵn đường cho nó, dù nó được mở từ phần mềm nào."""
        if self.link is None and os.path.isfile(program()):
            self.link = ve.PanelLink(self.tools)

    def toggle(self):
        """Bong bóng chưa chạy thì mở, đang chạy thì ẩn hoặc hiện nó."""
        self.start()
        if self.link is None:
            return self._tell(NOT_INSTALLED)
        subprocess.Popen([program(), 'max'], cwd=os.path.dirname(program()))
        return None

    def shutdown(self):
        link, self.link = self.link, None
        if link:
            link.shutdown()

    def tick(self):
        if self.link:
            self.link.tick()

    def _tell(self, words):
        QtWidgets.QMessageBox.information(self.window, TITLE, words)
