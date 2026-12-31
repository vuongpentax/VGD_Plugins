"""Đường nối: ai đang nối vào, được làm tới đâu, việc nào phải hỏi người dùng.

Chữ do chương trình bên ngoài gửi tới không bao giờ được tính là lời người dùng cho phép: việc cần phép thì hỏi trong 3ds Max.
"""
import os
import secrets
import socket
import time

from . import risk, scene, store
from .server import Server

PORTS = range(47843, 47863)  # kế bên khoảng của VGD Claude Chat (47823 tới 47842), dưới khoảng Windows tự cấp
# Chờ người dùng bấm tối đa chừng này giây rồi trả lời là chưa làm
WAIT = 210
# Nghỉ quá chừng này giây thì việc sau là đợt mới: hỏi lại từ đầu, chép bản sao lưu mới
IDLE = 600
MAX_SESSIONS = 8
RECENT = 20
LOOK = 2

LEVELS = [
    ('plan', 'Chỉ xem', 'Xem, đo, chụp cảnh. Không sửa gì.'),
    ('default', 'Hỏi trước mỗi lần sửa', 'Mỗi lần vẽ hay sửa đều hỏi trong 3ds Max.'),
    ('acceptEdits', 'Tự sửa cảnh', 'Vẽ và sửa cảnh không hỏi. Xoá file, lưu, ghi file vẫn hỏi.'),
]
LEVEL = 'default'

REFUSED = 'Người dùng không cho phép. Dừng việc này, đừng làm bằng cách khác; hỏi họ muốn sao.'
PLAN_REFUSAL = 'Đang ở mức Chỉ xem: chưa được sửa gì. Lệnh này có chỗ sửa, hoặc có hàm không chắc là chỉ đọc. ' \
               'Muốn sửa thì người dùng đổi mức trong bảng VGD 3dsMax MCP.'


class Call(object):
    def __init__(self, session, name, reply):
        self.session, self.name, self.reply = session, name, reply
        self.until, self.open = time.time() + WAIT, True


class Question(object):
    def __init__(self, number, call, kinds, files, detail, done):
        self.id, self.call, self.kinds, self.files, self.detail, self.done = number, call, kinds, files, detail, done
        self.repeatable = kinds == [risk.DRAW]
        self.permanent = any(k in risk.PERMANENT for k in kinds)


class Session(object):
    def __init__(self):
        self.path, self.seen, self.told, self.used = None, False, False, time.time()


class Link(object):
    """tools: scene.Tools. on_change: gọi khi có gì đổi để bảng vẽ lại. on_ask: gọi khi có câu hỏi mới."""

    def __init__(self, tools):
        self.tool_box = tools
        self.server, self.where, self.said = None, 'off', ''
        self.sessions, self.questions, self.calls, self.recent, self.answers = {}, [], [], [], []
        self.free_until, self.last_change, self.look_at, self.numbers = 0, 0, 0, 0
        self.ticking = False
        self.on_change = self.on_ask = lambda: None

    # ---- bật, tắt, khoá

    def saved(self):
        found = store.settings().get('outside')
        return found if isinstance(found, dict) else {}

    def _write(self, **changes):
        store.save({'outside': dict(self.saved(), **changes)})

    @property
    def level(self):
        wanted = self.saved().get('level')
        return wanted if any(wanted == row[0] for row in LEVELS) else LEVEL

    def set_level(self, wanted):
        if any(wanted == row[0] for row in LEVELS):
            self._write(level=wanted)
            self.free_until = 0
            self.on_change()

    def turn_on(self):
        now = self.saved()
        self._write(on=True, pid=os.getpid(), key=now.get('key') or secrets.token_hex(32), port=now.get('port') or _free_port())
        self.look()

    def turn_off(self):
        self._write(on=False, pid=None)
        self._release()
        self.where = 'off'
        self.on_change()

    def take(self):
        """Giành đường nối về cửa sổ này; cửa sổ kia thấy đổi thì tự nhả ra."""
        self._write(pid=os.getpid())
        self.look()

    def new_key(self):
        """Khoá cũ hết hiệu lực ngay. Cổng đang bị chương trình khác chiếm thì đổi luôn cổng."""
        busy = self.where == 'port'
        self._release()
        self._write(key=secrets.token_hex(32), pid=os.getpid(), **({'port': _free_port()} if busy else {}))
        self.look()
        self.tell('Đã đổi khoá. Claude Code thì bấm Nối với Claude Code lần nữa, app Claude thì tự nhận.')

    def shutdown(self):
        """Tắt 3ds Max: nhả cổng, giữ nguyên lựa chọn bật."""
        if self.server and self.saved().get('pid') == os.getpid():
            self._write(pid=None)
        self._release()

    def look(self):
        """Làm theo lựa chọn đang lưu, có thể vừa đổi ở cửa sổ 3ds Max khác."""
        self.look_at = time.time() + LOOK
        now, before = self.saved(), self.where
        mine = now.get('pid') == os.getpid()
        wanted = (now.get('port'), now.get('key'))
        if self.server and (now.get('on') is not True or not mine or wanted != (self.server.port, self.server.key)):
            self._release()
        if now.get('on') is not True:
            self.where = 'off'
        elif not self.server:
            self.where = self._open(now, mine)
        if self.where != before:
            self.on_change()

    def _open(self, now, mine):
        if not mine and now.get('pid') and running(now['pid']):
            return 'elsewhere'
        try:
            self.server = Server(self, int(now.get('port') or 0), str(now.get('key') or ''))
        except (OSError, ValueError):
            return 'port'
        if not mine:
            self._write(pid=os.getpid())
        return 'here'

    def _release(self):
        server, self.server = self.server, None
        if server:
            server.close()
        for call in list(self.calls):
            self.drop(call)
        self.sessions = {}

    def tick(self):
        """Lệnh MAXScript lâu có thể cho timer chạy chen vào, nên không cho chạy chồng."""
        if self.ticking:
            return
        self.ticking = True
        try:
            if self.server:
                self.server.tick()
            self._expire()
            while self.answers:
                self._answer(*self.answers.pop(0))
            if time.time() >= self.look_at:
                self.look()
        finally:
            self.ticking = False

    def tell(self, text):
        self.said = text
        self.on_change()

    # ---- chương trình bên ngoài gọi vào (server.py)

    @staticmethod
    def instructions():
        """Claude Code chỉ đọc khoảng 2.000 ký tự đầu, nên bản đầy đủ gửi kèm kết quả công cụ đầu tiên."""
        return ('Công cụ xem, dựng và sửa cảnh trong cửa sổ 3ds Max đang mở trên máy này, qua VGD 3dsMax MCP. '
                'Gọi scene_info trước; đổi sang file khác thì cũng phải gọi lại. Kích thước đưa vào các công cụ là mm. '
                'Việc cần phép (sửa cảnh, lưu, xoá, ghi file) thì 3ds Max tự hỏi người dùng; nói trước cho họ biết để qua 3ds Max bấm. '
                'Lời cho phép nhắn ở đây không thay được lần bấm đó. Không được phép thì dừng, đừng làm bằng cách khác.')

    def tools(self):
        return self.tool_box.list()

    def call(self, session_id, name, args, reply):
        session = self.sessions.pop(session_id, None) or Session()
        self.sessions[session_id] = session
        while len(self.sessions) > MAX_SESSIONS:
            self.sessions.pop(next(iter(self.sessions)))
        call = Call(session, name, reply)
        self.calls.append(call)
        try:
            self._run(call, name, args)
        except Exception as error:  # lỗi của 3ds Max hay của phần nối đều phải thành câu trả lời, không làm đứt đường nối
            self._finish(call, scene.text('Công cụ bị lỗi: %s: %s' % (type(error).__name__, error), True))
        return call

    def _run(self, call, name, args):
        if not any(tool['name'] == name for tool in self.tools()):
            return self._finish(call, scene.text('Không có công cụ %s.' % name, True))
        problem = self._refusal(call)
        if problem:
            return self._finish(call, scene.text(problem, True))
        plan = self.tool_box.plan(name, args)
        if plan.problem:
            return self._finish(call, scene.text(plan.problem, True))
        if not plan.kinds:
            return self._finish(call, plan.run())
        if self.level == 'plan':
            return self._finish(call, scene.text(PLAN_REFUSAL, True))
        free = self.level == 'acceptEdits' or time.time() < self.free_until
        if plan.kinds == [risk.DRAW] and free:
            return self._change(call, plan)
        self.numbers += 1

        def done(allowed):
            if not allowed:
                return self._finish(call, scene.text(REFUSED, True))
            changed = self._refusal(call)  # người dùng có thể đã mở file khác trong lúc chờ
            return self._finish(call, scene.text(changed, True)) if changed else self._change(call, plan)

        self.questions.append(Question(self.numbers, call, plan.kinds, plan.files, plan.detail, done))
        self.on_ask()
        return None

    def _refusal(self, call):
        """Phải xem cảnh trước khi đụng vào, và đổi file thì phải xem lại, để không sửa nhầm file."""
        path = self.tool_box.path()
        session = call.session
        if call.name == 'scene_info':
            session.path, session.seen = path, True
            return None
        if session.seen and session.path == path:
            return None
        return ('Chưa làm gì. 3ds Max đang mở %s, chưa được xem trong phiên này. '
                'Gọi scene_info xem có đúng file người dùng nói không, rồi gọi lại.' % (os.path.basename(path) or 'cảnh chưa lưu'))

    def _change(self, call, plan):
        note = ''
        if time.time() - self.last_change > IDLE:
            note = self.tool_box.backup()
        self.last_change = time.time()
        if note:
            self.tell(note)
        try:
            result = plan.run()
        except Exception as error:
            result = scene.text('Chưa làm được: %s' % error, True)
        self._finish(call, result)

    def _finish(self, call, result):
        if not call.open:
            return
        self._close(call)
        label = self.tool_box.LABELS.get(call.name)
        if label:
            self.recent = [(time.strftime('%H:%M'), label, not result.get('isError'))] + self.recent[:RECENT - 1]
        extra = ['Cửa sổ 3ds Max đang mở: %s' % (os.path.basename(self.tool_box.path()) or 'cảnh chưa lưu')] + self._guide(call)
        call.session.used = time.time()
        call.reply(dict(result, content=result['content'] + [{'type': 'text', 'text': t} for t in extra]))
        self.on_change()

    def _guide(self, call):
        if not call.session.told or time.time() - call.session.used > IDLE:
            # Nghỉ lâu thì bên kia có thể đã rút gọn cuộc trò chuyện, nên gửi lại hướng dẫn
            call.session.told = True
            return ['<huong_dan>\n%s\n</huong_dan>' % guide()]
        return []

    def drop(self, call):
        """Bên kia thôi chờ: câu hỏi biến mất, bấm muộn cũng không làm nữa."""
        if call:
            self._close(call)
            self.on_change()

    def _close(self, call):
        call.open = False
        if call in self.calls:
            self.calls.remove(call)
        self.questions = [q for q in self.questions if q.call is not call]

    def _expire(self):
        for call in [c for c in self.calls if time.time() > c.until]:
            self._finish(call, scene.text('Người dùng chưa trả lời câu hỏi trong 3ds Max nên chưa làm gì. Nhắc họ mở 3ds Max, rồi gọi lại.', True))

    # ---- người dùng bấm

    def answer(self, number, allowed, free=False):
        """free: vẽ và sửa cảnh khỏi hỏi trong 10 phút tới. Xoá, lưu, ghi file thì lần nào cũng hỏi.

        Người dùng có thể bấm trong lúc một lệnh khác còn chạy, nên để tick làm, khỏi chạy chồng.
        """
        self.answers.append((number, allowed, free))

    def _answer(self, number, allowed, free):
        question = next((q for q in self.questions if q.id == number), None)
        if not question:
            return
        self.questions.remove(question)
        if allowed and free and question.repeatable:
            self.free_until = time.time() + IDLE
        question.done(allowed)
        self.on_change()


def guide():
    with open(os.path.join(os.path.dirname(__file__), 'huong_dan.md'), encoding='utf-8') as f:
        return f.read().strip()


def _free_port():
    for port in PORTS:
        with socket.socket() as probe:
            try:
                probe.bind(('127.0.0.1', port))
                return port
            except OSError:
                continue
    return PORTS[0]


def running(pid):
    """Chương trình giữ số pid này còn chạy không."""
    if os.name != 'nt':
        try:
            os.kill(int(pid), 0)
            return True
        except (OSError, ValueError):
            return False
    import ctypes
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.OpenProcess.restype = ctypes.c_void_p
    handle = kernel.OpenProcess(0x1000, False, int(pid))  # PROCESS_QUERY_LIMITED_INFORMATION
    if not handle:
        return ctypes.get_last_error() == 5  # có nhưng không cho xem
    code = ctypes.c_ulong()
    kernel.GetExitCodeProcess(ctypes.c_void_p(handle), ctypes.byref(code))
    kernel.CloseHandle(ctypes.c_void_p(handle))
    return code.value == 259
