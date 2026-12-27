"""Đường riêng cho khung VGD AI Chat nằm trong 3ds Max này.

Khung chat biết người dùng vừa nhắn gì và đang chọn cấp độ quyền nào, nên việc phải hỏi thì khung chat hỏi, không hiện thêm ô của phần nối.
Ở đây vẫn soi lệnh như thường: việc nào đụng tới cảnh hay tới file thì trả vé, chưa làm gì. Khung chat xét xong gọi lại kèm vé mới làm.
Cổng và khoá mỗi lần mở một khác, chỉ đưa cho khung chat lúc khởi động nó, không ghi ra tệp nào.
"""
import json
import os
import secrets
import time

from . import risk, scene
from .link import Link
from .server import Server, _dict, _rpc

KEY = 've_vgd'
# Vé để quá chừng này giây thì hết hạn
LAST = 3600
MAX_TICKETS = 50


class PanelServer(Server):
    def _answer(self, client, message, params, session):
        """Khung chat hỏi đang mở file nào, để ghi trên đầu khung và biết thư mục dự án."""
        if message['method'] == 'vgd/tep':
            return self._respond(client, 200, _rpc(message['id'], {'tep': self.link.tool_box.path()}))
        return super(PanelServer, self)._answer(client, message, params, session)

    def _ask(self, session, params, reply):
        return self.link.call(session, str(params.get('name')), _dict(params.get('arguments')), reply, str(_dict(params.get('_meta')).get(KEY) or ''))


class PanelLink(Link):
    """tools: scene.Tools dùng chung với đường nối ngoài, để hoàn tác biết đủ các lần sửa."""

    def __init__(self, tools):
        super(PanelLink, self).__init__(tools)
        self.key, self.tickets, self.ticket = secrets.token_hex(32), {}, ''
        self.server = PanelServer(self, 0, self.key)

    @property
    def port(self):
        return self.server.port

    def look(self):
        """Không theo công tắc của đường nối ngoài: người dùng mở khung chat là đang dùng."""
        self.look_at = time.time() + 3600

    def shutdown(self):
        self._release()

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
        return json.dumps([name, args, plan.kinds, plan.files, self.tool_box.path()], sort_keys=True, default=str)

    def _ask_panel(self, call, plan, mark):
        number = secrets.token_hex(12)
        self.tickets[number] = (mark, time.time())
        while len(self.tickets) > MAX_TICKETS:
            self.tickets.pop(next(iter(self.tickets)))
        self._close(call)
        ids = [risk.IDS[kind] for kind in plan.kinds]
        call.reply({'content': [], 'isError': False, '_meta': {KEY: {
            've': number, 'viec': ids, 'xoa': plan.gone, 'ghi_de': plan.over, 'ro': plan.clear, 'chi_tep': plan.only_files,
            'tep': self.tool_box.path(), 'chua_luu': bool(scene.rt.getSaveRequired()), 'chi_tiet': plan.detail}}})

    def _change(self, call, plan):
        """Cho khung chat biết lần sửa này có lùi được không, để làm nút Hoàn tác cả lượt."""
        before, reply = len(self.tool_box.marks), call.reply
        call.reply = lambda result: reply(dict(result, _meta={'hoan_tac': len(self.tool_box.marks) > before}))
        super(PanelLink, self)._change(call, plan)

    def _guide(self, call):
        """Khung chat có hướng dẫn riêng cho 3ds Max (mcp/VGD_AI_Chat_Panel/app/max.md)."""
        return []


def env(link):
    """Biến môi trường cho khung chat: cổng, khoá của đường này và số tiến trình 3ds Max."""
    return dict(os.environ, VGD_KHUNG=json.dumps({'port': link.port, 'key': link.key, 'pid': os.getpid()}))
