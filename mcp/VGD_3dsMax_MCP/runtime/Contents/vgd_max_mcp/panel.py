"""Bảng điều khiển và ô hỏi phép. Màu theo shared/VGD_UI_DESIGN_SYSTEM.md."""
import os

from . import TITLE, VERSION, claude_code, link as linking
from .qt import QtCore, QtGui, QtWidgets

STYLE = '''
QDialog { background: #F7F7F5; } QWidget { color: #222222; font-size: 13px; }
QLabel#tieude { font-size: 18px; font-weight: 800; } QLabel#muc { font-size: 15px; font-weight: 700; } QLabel#mo { color: #6F6F6F; }
QLabel#canh { color: #A73D36; font-weight: 700; }
QPushButton { background: #FFFFFF; border: 1px solid #E5E5E5; border-radius: 6px; padding: 7px 12px; }
QPushButton:hover { border-color: #B48963; } QPushButton:focus { border-color: #8E6B4C; } QPushButton:disabled { color: #A5A5A5; }
QPushButton#chinh { background: #8E6B4C; color: #FFFFFF; border-color: #8E6B4C; }
QPlainTextEdit { background: #FFFFFF; border: 1px solid #E5E5E5; border-radius: 6px; font-family: Consolas, monospace; font-size: 12px; }
QCheckBox, QRadioButton { spacing: 8px; }
'''
WHERE = {
    'off': 'Đang tắt. Bật lên thì Claude Code và app Claude trên máy này mới thấy 3ds Max.',
    'here': 'Đã nối: cửa sổ 3ds Max này đang nhận việc.',
    'elsewhere': 'Cửa sổ 3ds Max khác đang nhận việc.',
    'port': 'Cổng kết nối đang bị chương trình khác dùng. Chờ vài giây, vẫn vậy thì bấm Đổi khoá.',
}


def _label(text, name=None):
    label = QtWidgets.QLabel(text)
    label.setWordWrap(True)
    label.setTextFormat(QtCore.Qt.PlainText)
    if name:
        label.setObjectName(name)
    return label


def _button(text, action, name=None):
    button = QtWidgets.QPushButton(text)
    button.setAutoDefault(False)
    button.clicked.connect(lambda *_: action())
    if name:
        button.setObjectName(name)
    return button


class Panel(QtWidgets.QDialog):
    def __init__(self, link, parent=None):
        super(Panel, self).__init__(parent)
        self.link, self.job = link, None
        self.setWindowTitle('%s %s' % (TITLE, VERSION))
        self.setStyleSheet(STYLE)
        self.setMinimumWidth(430)
        box = QtWidgets.QVBoxLayout(self)
        box.setSpacing(9)
        box.addWidget(_label(TITLE, 'tieude'))
        self.on = QtWidgets.QCheckBox('Cho Claude kết nối')
        self.on.clicked.connect(lambda *_: link.turn_on() if self.on.isChecked() else link.turn_off())
        box.addWidget(self.on)
        self.where = _label('', 'mo')
        box.addWidget(self.where)
        self.take = _button('Nhận việc ở cửa sổ này', link.take)
        box.addWidget(self.take)

        box.addWidget(_label('Claude được làm tới đâu', 'muc'))
        self.levels = {}
        for level, title, note in linking.LEVELS:
            radio = QtWidgets.QRadioButton('%s: %s' % (title, note))
            radio.clicked.connect(lambda _checked=False, wanted=level: link.set_level(wanted))
            self.levels[level] = radio
            box.addWidget(radio)

        box.addWidget(_label('Nối với chương trình', 'muc'))
        self.join = QtWidgets.QWidget()
        rows = QtWidgets.QGridLayout(self.join)
        rows.setContentsMargins(0, 0, 0, 0)
        buttons = [('Nối với Claude Code', self.add), ('Gỡ khỏi Claude Code', self.remove), ('Tạo gói cho app Claude', self.package),
                   ('Chép lệnh nối', self.copy), ('Đổi khoá', link.new_key), ('Mở bản sao lưu', self.backups)]
        for i, (title, action) in enumerate(buttons):
            rows.addWidget(_button(title, action), i // 2, i % 2)
        box.addWidget(self.join)
        self.said = _label('', 'mo')
        box.addWidget(self.said)
        box.addWidget(_label('Việc gần đây', 'muc'))
        self.recent = _label('', 'mo')
        box.addWidget(self.recent)
        box.addStretch(1)
        self.refresh()

    def refresh(self):
        link = self.link
        self.on.setChecked(link.saved().get('on') is True)
        self.where.setText(WHERE[link.where])
        self.take.setVisible(link.where == 'elsewhere')
        self.levels[link.level].setChecked(True)
        self.join.setEnabled(link.where != 'off')
        self.said.setText(link.said)
        self.said.setVisible(bool(link.said))
        self.recent.setText('\n'.join('%s  %s%s' % (at, what, '' if ok else ' (chưa làm được)') for at, what, ok in link.recent[:6]) or 'Chưa có.')

    def _run(self, add):
        if self.job:
            return
        try:
            self.job = claude_code.Job(self.link, add)
            self.link.tell('Đang nói với Claude Code…')
        except OSError as error:
            self.link.tell(str(error))

    def add(self):
        self._run(True)

    def remove(self):
        self._run(False)

    def step(self):
        """Gọi đều từ timer trong main.py."""
        if not self.job:
            return
        adding = self.job.add
        try:
            done = self.job.step()
        except OSError:
            done = False
        if done is None:
            return
        self.job = None
        good = 'Đã nối với Claude Code. Mở phiên Claude Code mới là dùng được.' if adding else 'Đã gỡ khỏi Claude Code.'
        self.link.tell(good if done else 'Chưa nối được với Claude Code. Bấm Chép lệnh nối rồi tự chạy trong Command Prompt.')

    def copy(self):
        QtWidgets.QApplication.clipboard().setText(claude_code.command(self.link))
        self.link.tell('Đã chép lệnh. Trong lệnh có khoá, chỉ dán vào Command Prompt trên máy này.')

    def package(self):
        try:
            target = claude_code.package(self.link.tools(), self.link.instructions())
        except OSError as error:
            return self.link.tell('Chưa tạo được gói cài: %s' % error)
        self._open(os.path.dirname(target))
        return self.link.tell('Đã tạo %s. Trong thư mục vừa mở, bấm đúp vào tệp đó rồi bấm Install trong app Claude.' % os.path.basename(target))

    def backups(self):
        from . import store
        folder = os.path.join(store.root(), 'sao_luu')
        if os.path.isdir(folder):
            return self._open(folder)
        return self.link.tell('Chưa có bản sao lưu nào.')

    @staticmethod
    def _open(folder):
        QtGui.QDesktopServices.openUrl(QtCore.QUrl.fromLocalFile(folder))


class Ask(QtWidgets.QDialog):
    """Ô hỏi phép. Không khoá 3ds Max, không nút nào nhận Enter sẵn, để đang gõ dở khỏi bấm nhầm."""

    def __init__(self, link, question, scene_name, parent=None):
        super(Ask, self).__init__(parent, QtCore.Qt.WindowStaysOnTopHint)
        self.link, self.number, self.answered = link, question.id, False
        self.setAttribute(QtCore.Qt.WA_ShowWithoutActivating)
        self.setWindowTitle('Claude xin phép')
        self.setStyleSheet(STYLE)
        self.setMinimumWidth(480)
        box = QtWidgets.QVBoxLayout(self)
        box.addWidget(_label('Claude muốn %s' % ', '.join(question.kinds), 'muc'))
        box.addWidget(_label('Trong file: %s' % scene_name, 'mo'))
        if question.files:
            box.addWidget(_label('File đụng tới:\n' + '\n'.join(question.files)))
        if question.permanent:
            box.addWidget(_label('Ctrl+Z trong 3ds Max không lấy lại được việc này.', 'canh'))
        self.detail = QtWidgets.QPlainTextEdit(question.detail)
        self.detail.setReadOnly(True)
        self.detail.setMinimumHeight(150)
        box.addWidget(self.detail)
        row = QtWidgets.QHBoxLayout()
        self.no = _button('Không', lambda: self.answer(False))
        self.free = _button('Cho vẽ, sửa 10 phút', lambda: self.answer(True, True))
        self.free.setVisible(question.repeatable)
        self.yes = _button('Cho phép lần này', lambda: self.answer(True), 'chinh')
        row.addWidget(self.no)
        row.addStretch(1)
        row.addWidget(self.free)
        row.addWidget(self.yes)
        box.addLayout(row)

    def answer(self, allowed, free=False):
        if self.answered:
            return
        self.answered = True
        self.close()
        self.link.answer(self.number, allowed, free)

    def keyPressEvent(self, event):
        if event.key() == QtCore.Qt.Key_Escape:
            self.answer(False)

    def closeEvent(self, event):
        event.accept()
        self.answer(False)
