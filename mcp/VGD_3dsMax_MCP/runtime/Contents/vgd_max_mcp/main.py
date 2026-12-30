"""Khởi động trong 3ds Max: nối các phần lại, chạy timer trên luồng chính."""
from . import chat, panel, scene, store
from .link import Link
from .qt import QtCore, QtWidgets

TICK = 50  # mili giây
WAIT = 3000

_state = {}


def launch():
    """3ds Max gọi lúc khởi động. Chưa làm gì ngay: chờ nó mở xong hẳn, không còn hộp thoại nào đang hỏi, rồi mới nối."""
    QtCore.QTimer.singleShot(WAIT, _when_ready)


def _when_ready():
    window = _main_window()
    if (window is not None and not window.isVisible()) or QtWidgets.QApplication.activeModalWidget() is not None:
        return launch()
    start()


def start():
    if _state:
        return
    tools = scene.Tools()
    link = Link(tools)
    timer = QtCore.QTimer()
    window = _main_window()
    _state.update(link=link, timer=timer, panel=None, asks={}, window=window, chat=chat.Chat(tools, window))
    link.on_change = _changed
    link.on_ask = _changed
    timer.timeout.connect(_tick)
    timer.start(TICK)
    app = QtWidgets.QApplication.instance()
    app.aboutToQuit.connect(link.shutdown)
    app.aboutToQuit.connect(_state['chat'].shutdown)
    link.look()
    _state['chat'].start()
    # Lần đầu sau khi cài thì mở bảng cho người dùng thấy
    if not store.settings().get('seen'):
        store.save({'seen': True})
        toggle()


def toggle():
    """Lệnh menu: bảng đang mở thì đóng, đang đóng thì mở."""
    start()
    now = _state['panel']
    if now is not None and now.isVisible():
        now.close()
        return
    if now is None:
        now = _state['panel'] = panel.Panel(_state['link'], _state['window'])
    now.refresh()
    now.show()


def toggle_chat():
    """Lệnh menu: bật, tắt bong bóng VGD AI Chat."""
    start()
    _state['chat'].toggle()


def _tick():
    _state['link'].tick()
    _state['chat'].tick()
    if _state['panel'] is not None:
        _state['panel'].step()


def _changed():
    link, asks = _state['link'], _state['asks']
    waiting = {q.id: q for q in link.questions}
    for number in [n for n in asks if n not in waiting]:
        ask = asks.pop(number)
        ask.answered = True  # bên kia thôi chờ, đóng ô mà không trả lời
        ask.close()
    for number, question in waiting.items():
        if number not in asks:
            asks[number] = panel.Ask(link, question, scene.Tools.path() or 'cảnh chưa lưu', _state['window'])
            asks[number].show()
    if _state['panel'] is not None:
        _state['panel'].refresh()


def _main_window():
    try:
        from qtmax import GetQMaxMainWindow
        return GetQMaxMainWindow()
    except ImportError:
        return None
