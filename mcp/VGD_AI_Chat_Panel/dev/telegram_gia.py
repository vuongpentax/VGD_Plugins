"""Máy chủ Telegram giả cho bài test: đúng cách trả lời của https://core.telegram.org/bots/api ở những phần khung chat dùng, kể cả giữ tin tới khi được báo đã nhận,
từ chối thẻ HTML hỏng, và không cho hai nơi cùng nghe một bot."""
import email.parser
import email.policy
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import html.parser
import itertools
import json
import re
import sys
import threading
import time

TOKEN = '123456789:AAGiaTokenChiDeTestKhongDungDuocODau'
TAGS = {'b', 'i', 'code', 'pre', 'a'}


class Check(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.open, self.words = [], ''

    def handle_starttag(self, tag, attrs):
        assert tag in TAGS, 'thẻ lạ ' + tag
        self.open.append(tag)

    def handle_endtag(self, tag):
        assert self.open and self.open.pop() == tag, 'đóng sai thẻ ' + tag

    def handle_data(self, data):
        self.words += data


class Telegram:
    def __init__(self):
        self.lock = threading.Condition()
        self.updates, self.numbers, self.calls, self.messages, self.files = [], itertools.count(1), [], {}, {}
        self.webhook, self.listening, self.down, self.confirmed = '', 0, False, 0
        self.seen_paths = []
        outer = self

        class Handler(BaseHTTPRequestHandler):
            protocol_version = 'HTTP/1.1'

            def log_message(self, *_):
                pass

            def do_GET(self):
                self.answer_with(*outer.file(self.path))

            def do_POST(self):
                body = self.rfile.read(int(self.headers.get('Content-Length') or 0))
                self.answer_with(*outer.answer(self.path, self.headers, body))

            def answer_with(self, code, body):
                if code is None:
                    self.close_connection = True
                    return self.connection.close()
                raw = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode()
                self.send_response(code)
                self.send_header('Content-Length', str(len(raw)))
                try:
                    self.end_headers()
                    self.wfile.write(raw)
                except OSError:
                    pass

        class Server(ThreadingHTTPServer):
            # Khung chat tắt ngang lúc đang chờ là chuyện thường
            def handle_error(self, request, client_address):
                if not isinstance(sys.exc_info()[1], ConnectionError):
                    super().handle_error(request, client_address)

        self.server = Server(('127.0.0.1', 0), Handler)
        self.server.daemon_threads = True
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.base = 'http://127.0.0.1:%d' % self.server.server_address[1]

    def file(self, path):
        found = re.match(r'/file/bot([^/]+)/(.+)\Z', path)
        ok = found and found.group(1) == TOKEN and found.group(2) in self.files
        return (200, self.files[found.group(2)]) if ok else (404, b'')

    def answer(self, path, headers, body):
        if self.down:
            return None, None
        token, _, name = path[4:].partition('/')
        if token != TOKEN:
            return 401, {'ok': False, 'error_code': 401, 'description': 'Unauthorized'}
        kind, files = headers.get('Content-Type') or '', {}
        if kind.startswith('multipart/form-data'):
            whole = email.parser.BytesParser(policy=email.policy.HTTP).parsebytes(b'Content-Type: ' + kind.encode() + b'\r\n\r\n' + body)
            params = {}
            for part in whole.iter_parts():
                slot = part.get_param('name', header='content-disposition')
                if part.get_filename():
                    files[slot] = (part.get_filename(), part.get_content_type(), part.get_payload(decode=True))
                else:
                    params[slot] = part.get_payload(decode=True).decode()
        else:
            params = json.loads(body or b'{}')
        if name == 'getUpdates':
            return self.get_updates(params)
        with self.lock:
            try:
                result = getattr(self, 'do_' + name)(params, files)
            except AssertionError as error:
                self.calls.append(('TU_CHOI ' + name, str(error)))
                return 400, {'ok': False, 'error_code': 400, 'description': 'Bad Request: %s' % error}
            self.calls.append((name, params))
            self.lock.notify_all()
        return 200, {'ok': True, 'result': result}

    def get_updates(self, params):
        end = time.time() + params.get('timeout', 0)
        with self.lock:
            if self.webhook:
                return 409, {'ok': False, 'error_code': 409, 'description': 'Conflict: webhook'}
            if self.listening:
                return 409, {'ok': False, 'error_code': 409, 'description': 'Conflict: terminated by other getUpdates request'}
            self.listening += 1
            try:
                if params.get('offset'):
                    self.updates = [one for one in self.updates if one['update_id'] >= params['offset']]
                while not self.updates and time.time() < end and not self.down:
                    self.lock.wait(0.05)
                if self.down:
                    return None, None
                return 200, {'ok': True, 'result': self.updates[:params['limit']]}
            finally:
                self.listening -= 1

    def do_getMe(self, *_):
        return {'id': 1, 'is_bot': True, 'first_name': 'Bot thử', 'username': 'vgd_thu_bot'}

    def do_getWebhookInfo(self, *_):
        return {'url': self.webhook}

    def do_setMyCommands(self, *_):
        return True

    do_setMessageReaction = do_sendChatAction = do_answerCallbackQuery = do_setMyCommands

    @staticmethod
    def text(params):
        words = params['text']
        if params.get('parse_mode') == 'HTML':
            check = Check()
            check.feed(words)
            check.close()
            assert not check.open, 'thẻ chưa đóng'
            words = check.words
        assert 0 < len(words) <= 4096, 'dài %d' % len(words)
        return words

    @staticmethod
    def keys(params):
        keys = [key for row in params.get('reply_markup', {}).get('inline_keyboard', []) for key in row]
        assert all(len(key['callback_data'].encode()) <= 64 for key in keys)
        return keys

    def put(self, params, **more):
        number = next(self.numbers)
        self.messages[number] = dict({'to': int(params['chat_id']), 'keys': self.keys(params), 'silent': params.get('disable_notification', False)}, **more)
        return {'message_id': number}

    def do_sendMessage(self, params, _):
        return self.put(params, text=self.text(params))

    def do_sendPhoto(self, params, files):
        name, kind, data = files['photo']
        assert data[:4] == b'\x89PNG' or data[:2] == b'\xff\xd8', 'không phải ảnh'
        return self.put(params, photo=data, kind=kind, text=params.get('caption', ''))

    def do_sendVideo(self, params, files):
        name, kind, data = files['video']
        assert data[4:8] == b'ftyp', 'không phải mp4'
        return self.put(params, video=data, kind=kind, text=params.get('caption', ''))

    def do_sendDocument(self, params, files):
        return self.put(params, file=files['document'], text=params.get('caption', ''))

    def do_editMessageText(self, params, _):
        self.messages[params['message_id']].update(text=self.text(params), keys=self.keys(params))
        return True

    def do_editMessageReplyMarkup(self, params, _):
        self.messages[params['message_id']]['keys'] = []
        return True

    def do_getFile(self, params, _):
        return {'file_id': params['file_id'], 'file_path': params['file_id']}

    # ---- người dùng làm gì trên điện thoại

    def push(self, **update):
        with self.lock:
            self.updates.append(dict({'update_id': next(self.numbers)}, **update))
            self.lock.notify_all()

    def says(self, who, text=None, chat=None, **more):
        message = dict({'message_id': next(self.numbers), 'date': int(time.time()), 'from': {'id': who, 'is_bot': False, 'first_name': 'Người %d' % who, 'username': 'u%d' % who},
                        'chat': chat or {'id': who, 'type': 'private'}}, **more)
        if text is not None:
            message['text'] = text
        self.push(message=message)

    def photo(self, who, name, data, **more):
        self.files[name] = data
        self.says(who, photo=[{'file_id': 'nho', 'file_size': 10}, {'file_id': name, 'file_size': len(data)}], **more)

    def press(self, who, data, message=0):
        self.push(callback_query={'id': 'q%d' % next(self.numbers), 'from': {'id': who, 'is_bot': False}, 'data': data, 'message': {'message_id': message}})

    def sent(self, to, since=0):
        with self.lock:
            return [dict(one, number=number) for number, one in sorted(self.messages.items()) if one['to'] == to and number > since]
