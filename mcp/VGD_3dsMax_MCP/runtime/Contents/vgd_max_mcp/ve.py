"""Đường riêng cho bong bóng VGD AI Chat, là khung chat chạy riêng cho cả SketchUp, 3ds Max và AutoCAD.

Khung chat biết người dùng vừa nhắn gì và đang chọn cấp độ quyền nào, nên việc phải hỏi thì khung chat hỏi, không hiện thêm ô của phần nối.
Ở đây vẫn soi lệnh như thường: việc nào đụng tới cảnh hay tới file thì trả vé, chưa làm gì. Khung chat xét xong gọi lại kèm vé mới làm.
Cổng và khoá mỗi lần mở 3ds Max một khác, ghi vào tệp noi_khung/<số tiến trình>.json cùng tên file đang mở, để bong bóng tìm ra cửa sổ này.
Có khoá vẫn chưa đủ: chỉ đúng chương trình bong bóng đã cài mới được nhận (peer.py).
"""
import json
import os
import secrets
import time

from . import note_view, peer, risk, scene, store
from .link import Link
from .server import Server, _dict, _rpc

KEY = 've_vgd'
# Vé để quá chừng này giây thì hết hạn
LAST = 3600
MAX_TICKETS = 50
FOLDER = 'noi_khung'
# Bao lâu ghi lại một lần đang mở file nào
LOOK = 1


class PanelServer(Server):
    def _handle(self, client, *rest):
        try:
            caller = client.sock.getpeername()[1]
        except OSError:  # vừa ngắt
            caller = 0
        return super(PanelServer, self)._handle(client, *rest) if peer.panel(caller, self.port) else self._respond(client, 403)

    def _answer(self, client, message, params, session):
        # Việc riêng của bong bóng, không phải công cụ của bot
        if message['method'] in PanelLink.LOOKS:
            return self._respond(client, 200, _rpc(message['id'], self.link.look_for(message['method'], params)))
        return super(PanelServer, self)._answer(client, message, params, session)

    def _ask(self, session, params, reply):
        return self.link.call(session, str(params.get('name')), _dict(params.get('arguments')), reply, str(_dict(params.get('_meta')).get(KEY) or ''))


class PanelLink(Link):
    """tools: scene.Tools dùng chung với đường nối ngoài, để hoàn tác biết đủ các lần sửa."""
    LOOKS = ('vgd/goc_nhin', 'vgd/cho')

    def __init__(self, tools):
        super(PanelLink, self).__init__(tools)
        self.key, self.tickets, self.ticket = secrets.token_hex(32), {}, ''
        self.server, self.shown = PanelServer(self, 0, self.key), None
        self.look()

    @property
    def port(self):
        return self.server.port

    def look(self):
        """Không theo công tắc của đường nối ngoài: người dùng mở bong bóng là đang dùng. Ở đây chỉ ghi lại đang mở file nào."""
        self.look_at = time.time() + LOOK
        if not self.server:  # đã tắt
            return
        now = {'port': self.port, 'key': self.key, 'tep': self.tool_box.path().replace('\\', '/'), 'chua_luu': bool(scene.rt.getSaveRequired())}
        if now == self.shown:
            return
        try:
            os.makedirs(os.path.dirname(_file()), exist_ok=True)
            draft = _file() + '.tam'
            with open(draft, 'w', encoding='utf-8') as f:
                json.dump(now, f, ensure_ascii=False)
            os.replace(draft, _file())
            self.shown = now
        except OSError:  # bong bóng đang đọc tệp đó, nhịp sau ghi lại
            pass

    def look_for(self, method, params):
        """Người dùng ghi chú lên ảnh khung nhìn: chụp, hoặc tìm món ở chỗ vừa chấm."""
        try:
            found = note_view.take(self.tool_box) if method == self.LOOKS[0] else note_view.at(self.tool_box, params.get('goc'), params.get('x') or 0, params.get('y') or 0)
        except Exception as error:  # lỗi của 3ds Max đủ loại, báo cho bong bóng chứ không làm đứt đường nối
            return scene.text('Không chụp được khung nhìn 3ds Max: %s' % error, True)
        return dict(scene.text(''), **found)

    def shutdown(self):
        self._release()
        try:
            os.remove(_file())
        except OSError:
            pass

    def call(self, session_id, name, args, reply, ticket=''):
        self.ticket = ticket
        return super(PanelLink, self).call(session_id, name, args, reply)

    def _run(self, call, name, args):
        ticket, self.ticket = self.ticket, ''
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
        mark = self._mark(name, args, plan)
        if ticket:
            given = self.tickets.pop(ticket, None)
            if given is None or given[0] != mark or time.time() - given[1] > LAST:
                return self._finish(call, scene.text('Chưa làm gì: cảnh hoặc file vừa đổi trong lúc chờ cho phép. Gọi lại từ đầu.', True))
            return self._change(call, plan)
        return self._ask_panel(call, plan, mark)

    def _mark(self, name, args, plan):
        """Gọi lại phải đúng y việc đã xin: cùng công cụ, cùng nội dung, cùng file đang mở."""
        return json.dumps([name, args, plan.kinds, plan.files, plan.stamp, self.tool_box.path()], sort_keys=True, default=str)

    def _ask_panel(self, call, plan, mark):
        number = secrets.token_hex(12)
        self.tickets[number] = (mark, time.time())
        while len(self.tickets) > MAX_TICKETS:
            self.tickets.pop(next(iter(self.tickets)))
        self._close(call)
        ids = [risk.IDS[kind] for kind in plan.kinds]
        call.reply({'content': [], 'isError': False, '_meta': {KEY: {
            've': number, 'viec': ids, 'xoa': plan.gone, 'ghi_de': plan.over, 'ro': plan.clear, 'chi_tep': plan.only_files, 'mo': plan.vague, 'nhac': plan.named, 'cho': plan.waits,
            'tep': self.tool_box.path(), 'chua_luu': bool(scene.rt.getSaveRequired()), 'chi_tiet': plan.detail}}})

    def _change(self, call, plan):
        """Cho khung chat biết lần sửa này có lùi được không, để làm nút Hoàn tác cả lượt."""
        before, reply = len(self.tool_box.marks), call.reply
        call.reply = lambda result: reply(dict(result, _meta={'hoan_tac': len(self.tool_box.marks) > before}))
        super(PanelLink, self)._change(call, plan)

    def _guide(self, call):
        """Khung chat có hướng dẫn riêng cho 3ds Max (mcp/VGD_AI_Chat_Panel/app/max.md)."""
        return []


def _file():
    return os.path.join(store.root(), FOLDER, '%d.json' % os.getpid())
