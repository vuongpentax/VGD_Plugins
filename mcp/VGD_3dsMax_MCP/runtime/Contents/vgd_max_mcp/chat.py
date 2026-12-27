"""Khung VGD AI Chat gắn trong 3ds Max: mở chương trình khung chat, hiện trang của nó trong một khung dock.

Phần chat chạy ở chương trình riêng (mcp/VGD_AI_Chat_Panel), dùng đúng mã của khung chat trong SketchUp. Ở đây chỉ có cái khung và đường ve.py.
"""
import json
import os
import queue
import subprocess
import threading
import time

from . import store, ve
from .qt import QtCore, QtWidgets

TITLE = 'VGD AI Chat'
WIDTH = 420
TRIES = 2
NOT_INSTALLED = 'Chưa cài khung VGD AI Chat trên máy này. Chạy CAI_DAT.BAT trong gói cài VGD AI Chat rồi mở lại 3ds Max.'
STOPPED = 'Khung chat vừa tắt. Bấm menu VGD, VGD AI Chat lần nữa để mở lại; đoạn chat vẫn còn.'


def folder():
    return os.path.join(os.environ.get('LOCALAPPDATA') or '', 'Programs', 'VGD_AI_Chat')


def command():
    """Lệnh mở phần chat, và lệnh mở cửa sổ riêng khi không gắn được vào 3ds Max."""
    here = folder()
    return [os.path.join(here, 'ruby', 'bin', 'rubyw.exe'), '--disable=gems', os.path.join(here, 'app', 'khung.rb'), 'max'], [os.path.join(here, 'VGD_AI_Chat.exe'), 'max']


def web():
    """Trình duyệt kèm trong 3ds Max: PySide6 từ bản 2025, PySide2 ở bản trước. None là bản này không có, hoặc 3ds Max không mở sẵn đường cho nó:
    Qt đòi AA_ShareOpenGLContexts đặt trước khi chương trình chính khởi động, thiếu thì trang có thể trắng hoặc làm 3ds Max tắt ngang."""
    if not QtCore.QCoreApplication.testAttribute(QtCore.Qt.AA_ShareOpenGLContexts):
        return None
    try:
        try:
            from PySide6 import QtWebEngineCore as core, QtWebEngineWidgets as widgets
        except ImportError:
            from PySide2 import QtWebEngineWidgets as widgets
            core = widgets
        return widgets.QWebEngineView, core.QWebEnginePage, core.QWebEngineProfile, core.QWebEngineSettings
    except ImportError:
        return None


class Chat(object):
    def __init__(self, tools, window):
        self.tools, self.window = tools, window
        self.link = self.process = self.dock = self.view = self.lines = None
        self.alone, self.good_at = False, 0

    # ---- bật, tắt

    def toggle(self):
        if self.process is None:
            return self.start()
        if self.alone:
            return self._say('TAT_BAT')
        self.dock.setVisible(not self.dock.isVisible())
        return None

    def start(self):
        inside, alone = command()
        if not os.path.isfile(inside[0]) or not os.path.isfile(inside[-2]):
            return self._tell(NOT_INSTALLED)
        self.link = self.link or ve.PanelLink(self.tools)
        # Trình duyệt trong 3ds Max mở lên hỏng hai lần liền thì từ nay dùng cửa sổ riêng, khỏi làm 3ds Max tắt ngang lần nữa
        self.alone = web() is None or self._tries() >= TRIES
        self.process = subprocess.Popen(alone if self.alone else inside, stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=ve.env(self.link), cwd=folder(),
                                        creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        self.lines = queue.Queue()
        threading.Thread(target=self._read, args=(self.process, self.lines), daemon=True).start()
        if not self.alone:
            self._build()
        return None

    @staticmethod
    def _tries():
        found = store.settings().get('khung_thu')
        return found if isinstance(found, int) else 0

    def shutdown(self):
        """Đóng đầu vào là phần chat tự thoát, kể cả lượt đang chạy."""
        process, self.process = self.process, None
        if process:
            process.stdin.close()
        if self.link:
            self.link.shutdown()
            self.link = None

    # ---- khung dock

    def _build(self):
        if self.dock is None:
            self.dock = QtWidgets.QDockWidget(TITLE, self.window)
            self.dock.setObjectName('VGD_AI_Chat')
            side = store.settings().get('khung_ben')
            area = QtCore.Qt.LeftDockWidgetArea if side == 'trai' else QtCore.Qt.RightDockWidgetArea
            self.dock.dockLocationChanged.connect(self._moved)
            if self.window is not None:
                self.window.addDockWidget(area, self.dock)
                self.window.resizeDocks([self.dock], [WIDTH], QtCore.Qt.Horizontal)
            else:
                self.dock.resize(WIDTH, 720)
            QtWidgets.QApplication.instance().focusChanged.connect(self._focus)
        self._message('Đang mở khung chat…')
        self.dock.show()

    def _moved(self, area):
        store.save({'khung_ben': 'trai' if area == QtCore.Qt.LeftDockWidgetArea else 'phai'})

    def _message(self, words):
        label = QtWidgets.QLabel(words)
        label.setWordWrap(True)
        label.setAlignment(QtCore.Qt.AlignCenter)
        label.setMargin(20)
        self.view = None
        self.dock.setWidget(label)

    def _open(self, address):
        """address: trang do phần chat mở trên máy này, có khoá của riêng lần mở này."""
        View, Page, Profile, Settings = web()
        store.save({'khung_thu': self._tries() + 1})

        class OnlyHere(Page):
            """Trang chỉ được ở đúng địa chỉ của khung chat; liên kết ra ngoài do phần chat mở bằng trình duyệt."""

            def acceptNavigationRequest(self, url, *_):
                return url.host() == '127.0.0.1' and url.port() == QtCore.QUrl(address).port()

        view = View()
        # Hồ sơ không tên: không ghi cookie hay lịch sử nào ra đĩa
        self.profile = Profile(self.dock)
        page = OnlyHere(self.profile, view)
        kinds = getattr(Settings, 'WebAttribute', Settings)
        page.settings().setAttribute(kinds.JavascriptCanAccessClipboard, True)
        view.setPage(page)
        view.setContextMenuPolicy(QtCore.Qt.NoContextMenu)
        view.loadFinished.connect(self._loaded)
        view.setUrl(QtCore.QUrl(address))
        self.view = view
        self.dock.setWidget(view)

    def _loaded(self, good):
        self.good_at = time.time() + 2 if good else 0

    def _focus(self, _old, now):
        """Đang gõ trong khung chat thì tắt phím tắt của 3ds Max, không thì chữ gõ thành lệnh."""
        inside = now is not None and self.dock is not None and (now is self.dock or self.dock.isAncestorOf(now))
        if inside != getattr(self, 'typing', False):
            self.typing = inside
            from .scene import rt
            rt.enableAccelerators = not inside

    # ---- nói chuyện với phần chat

    @staticmethod
    def _read(process, lines):
        for line in process.stdout:
            lines.put(line.decode('utf-8', 'replace').strip())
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
        if self.link:
            self.link.tick()
        if self.good_at and time.time() > self.good_at:
            self.good_at = 0
            store.save({'khung_thu': 0})
        while self.process is not None and not self.lines.empty():
            self._heard(self.lines.get())

    def _heard(self, line):
        if line is None:
            self.shutdown()
            if self.dock is not None and not self.alone:
                self._message(STOPPED)
        elif line.startswith('TRANG ') and not self.alone:
            self._open(json.loads(line[6:]))
        elif line == 'HIEN' and self.dock is not None:
            self.dock.show()
            self.dock.raise_()

    def _tell(self, words):
        QtWidgets.QMessageBox.information(self.window, TITLE, words)
