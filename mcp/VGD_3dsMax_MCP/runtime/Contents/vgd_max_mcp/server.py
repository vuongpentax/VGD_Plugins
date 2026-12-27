"""Máy chủ MCP qua HTTP cho Claude Code và app Claude trên cùng máy. Chỉ nghe ở 127.0.0.1, phải có khoá.

Chạy bằng tick() trên luồng chính của 3ds Max, không dùng luồng phụ, vì pymxs chỉ gọi được từ luồng chính.
Trang web nào cũng gọi được tới 127.0.0.1, nên có Origin là từ chối, tên máy lạ là từ chối, rồi mới xét khoá.
"""
import hashlib
import hmac
import json
import socket
import time
import uuid

from . import NAME, VERSION

# Bản giao thức mới nhất có bước bắt tay initialize. Bản sau đó thì trả 400 trống, chương trình tự lùi về bản này
LAST_VERSION = '2025-11-25'
MAX_REQUEST = 5000000
MAX_CLIENTS = 40
SILENT = 30
PING_SECONDS = 10


class _Client(object):
    def __init__(self, sock):
        self.sock, self.data, self.out, self.at, self.closing = sock, b'', b'', time.time(), False


class _Waiting(object):
    def __init__(self, client, message_id, session, progress):
        self.client, self.id, self.session, self.progress = client, message_id, session, progress
        self.call, self.beats, self.ping_at = None, 0, time.time() + PING_SECONDS


class Server(object):
    """link: đối tượng có instructions(), tools(), call(session, name, args, reply) và drop(call)."""

    def __init__(self, link, port, key):
        self.link, self.key = link, key
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        if hasattr(socket, 'SO_EXCLUSIVEADDRUSE'):
            self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        else:  # chạy test ngoài Windows
            self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        try:
            self.sock.bind(('127.0.0.1', port))
            self.sock.listen(16)
        except OSError:
            self.sock.close()
            raise
        self.sock.setblocking(False)
        self.port = self.sock.getsockname()[1]
        self.clients, self.waiting = [], []

    def tick(self):
        self._accept()
        for client in list(self.clients):
            self._read(client)
        self._ping()
        for client in list(self.clients):
            self._flush(client)

    def close(self):
        for waiting in self.waiting:
            self.link.drop(waiting.call)
        for client in self.clients:
            client.sock.close()
        self.clients, self.waiting = [], []
        self.sock.close()

    # ---- kết nối

    def _accept(self):
        while True:
            try:
                sock = self.sock.accept()[0]
            except OSError:
                break
            sock.setblocking(False)
            self.clients.append(_Client(sock))
        held = [w.client for w in self.waiting]
        idle = [c for c in self.clients if c not in held and not c.out]
        for client in [c for c in idle if time.time() - c.at > SILENT] + idle[MAX_CLIENTS:]:
            self._drop(client)

    def _read(self, client):
        try:
            while True:
                data = client.sock.recv(65536)
                if not data:
                    return self._gone(client)
                client.data += data
                if len(client.data) > MAX_REQUEST:
                    return self._drop(client)
        except BlockingIOError:
            pass
        except OSError:
            return self._gone(client)
        if client.closing or any(w.client is client for w in self.waiting):
            client.data = b''
            return None
        request = self._parse(client.data)
        if request:
            client.data = b''
            self._handle(client, *request)

    def _gone(self, client):
        """Bên kia đóng kết nối là thôi chờ: việc đó cũng thôi, kể cả câu đang hỏi người dùng."""
        for waiting in [w for w in self.waiting if w.client is client]:
            self.waiting.remove(waiting)
            self.link.drop(waiting.call)
        if not client.closing or not client.out:
            self._drop(client)

    def _drop(self, client):
        if client in self.clients:
            self.clients.remove(client)
        client.sock.close()

    def _flush(self, client):
        """Ảnh có thể dài hơn chỗ chứa của socket, nên phần chưa gửi hết để lượt sau."""
        try:
            while client.out:
                client.out = client.out[client.sock.send(client.out):]
        except BlockingIOError:
            return
        except OSError:
            client.out = b''
            return self._gone(client)
        if client.closing:
            self._drop(client)

    @staticmethod
    def _parse(data):
        head, split, body = data.partition(b'\r\n\r\n')
        if not split:
            return None
        lines = head.decode('latin-1').split('\r\n')
        headers = {}
        for line in lines[1:]:
            name, colon, value = line.partition(':')
            if colon:
                headers[name.strip().lower()] = value.strip()
        length = int(headers['content-length']) if headers.get('content-length', '').isdigit() else 0
        if len(body) < length:
            return None
        return lines[0].split(' ') + ['', ''], headers, body[:length]

    # ---- giao thức

    def _handle(self, client, first, headers, body):
        verb, path = first[0], first[1]
        if 'origin' in headers or headers.get('host', '').lower() not in ('127.0.0.1:%d' % self.port, 'localhost:%d' % self.port):
            return self._respond(client, 403)
        if not self._right_key(headers.get('authorization', '')):
            return self._respond(client, 401)
        if path != '/mcp':
            return self._respond(client, 404)
        if verb != 'POST':
            return self._respond(client, 405)
        try:
            message = json.loads(body.decode('utf-8'))
        except ValueError:
            return self._respond(client, 400)
        if not isinstance(message, dict) or self._newer(headers, message):
            return self._respond(client, 400)
        session = headers.get('mcp-session-id', '')[:80]
        params = _dict(message.get('params'))
        if message.get('id') is None or not message.get('method'):
            return self._heard(client, message, params, session)
        return self._answer(client, message, params, session)

    def _right_key(self, sent):
        """So bằng mã băm để thời gian so không lộ ra khoá đúng được mấy ký tự."""
        digest = [hashlib.sha256(text.encode('utf-8')).digest() for text in (sent, 'Bearer ' + self.key)]
        return hmac.compare_digest(*digest)

    @staticmethod
    def _newer(headers, message):
        meta = _dict(_dict(message.get('params')).get('_meta'))
        asked = [headers.get('mcp-protocol-version'), meta.get('io.modelcontextprotocol/protocolVersion')]
        return message.get('method') == 'server/discover' or any(v and str(v) > LAST_VERSION for v in asked)

    def _answer(self, client, message, params, session):
        method, message_id = message['method'], message['id']
        if method == 'initialize':
            wanted = str(params.get('protocolVersion') or LAST_VERSION)
            result = {'protocolVersion': min(wanted, LAST_VERSION), 'capabilities': {'tools': {}},
                      'serverInfo': {'name': NAME, 'version': VERSION}, 'instructions': self.link.instructions()}
            return self._respond(client, 200, _rpc(message_id, result), 'Mcp-Session-Id: %s\r\n' % (session or uuid.uuid4().hex))
        if method == 'ping':
            return self._respond(client, 200, _rpc(message_id, {}))
        if method == 'tools/list':
            return self._respond(client, 200, _rpc(message_id, {'tools': self.link.tools()}))
        if method == 'tools/call':
            return self._call(client, message_id, params, session)
        error = {'jsonrpc': '2.0', 'id': message_id, 'error': {'code': -32601, 'message': 'Method not found'}}
        return self._respond(client, 200, json.dumps(error).encode())

    def _call(self, client, message_id, params, session):
        waiting = _Waiting(client, message_id, session, _dict(params.get('_meta')).get('progressToken'))
        state = {'answered': False, 'waiting': False}

        def reply(result):
            state['answered'] = True
            if state['waiting']:
                self._finish(waiting, result)
            else:
                self._respond(client, 200, _rpc(message_id, result))

        waiting.call = self._ask(session, params, reply)
        if state['answered']:
            return
        # Chưa xong ngay: giữ kết nối, báo đều là còn đang chờ, vì bên kia tự bỏ khi lâu quá không nghe gì
        state['waiting'] = True
        client.out += (b'HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-cache\r\n'
                       b'Connection: close\r\n\r\n: cho\n\n')
        self.waiting.append(waiting)

    def _ask(self, session, params, reply):
        return self.link.call(session, str(params.get('name')), _dict(params.get('arguments')), reply)

    def _finish(self, waiting, result):
        if waiting not in self.waiting:
            return
        self.waiting.remove(waiting)
        waiting.client.out += b'event: message\ndata: ' + _rpc(waiting.id, result) + b'\n\n'
        waiting.client.closing = True

    def _ping(self):
        for waiting in self.waiting:
            if time.time() < waiting.ping_at:
                continue
            waiting.ping_at = time.time() + PING_SECONDS
            waiting.beats += 1
            if waiting.progress is None:
                waiting.client.out += b': cho\n\n'
                continue
            note = {'progressToken': waiting.progress, 'progress': waiting.beats, 'message': 'Đang chờ trong 3ds Max'}
            text = json.dumps({'jsonrpc': '2.0', 'method': 'notifications/progress', 'params': note})
            waiting.client.out += b'event: message\ndata: ' + text.encode() + b'\n\n'

    def _heard(self, client, message, params, session):
        self._respond(client, 202)
        if message.get('method') != 'notifications/cancelled':
            return
        for waiting in [w for w in self.waiting if w.id == params.get('requestId') and w.session == session]:
            self.waiting.remove(waiting)
            self.link.drop(waiting.call)
            waiting.client.closing = True

    @staticmethod
    def _respond(client, status, body=b'', headers=''):
        word = 'OK' if status < 300 else 'Error'
        client.out += ('HTTP/1.1 %d %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\n%sConnection: close\r\n\r\n'
                       % (status, word, len(body), headers)).encode() + body
        client.closing = True


def _dict(value):
    return value if isinstance(value, dict) else {}


def _rpc(message_id, result):
    return json.dumps({'jsonrpc': '2.0', 'id': message_id, 'result': result}).encode()
