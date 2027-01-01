"""GitHub giả cho bài test cập nhật: danh sách bản phát hành đúng dạng của https://docs.github.com/rest/releases, và tải tệp qua một địa chỉ chuyển tiếp như GitHub thật."""
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import io
import json
import threading
import time
import zipfile

REPO = 'vuongpentax/VGD_Plugins'


def small_pack(version):
    """Gói nhỏ nhất mà khung chat chịu nhận."""
    raw = io.BytesIO()
    with zipfile.ZipFile(raw, 'w', zipfile.ZIP_DEFLATED) as pack:
        for name, text in {'CAI_DAT.BAT': '@echo off', 'tep_cai/khung/app/khung.rb': '', 'tep_cai/khung/app/cap_nhat/chay.rb': '', 'tep_cai/khung/chat/version.rb': "VERSION = '%s'" % version}.items():
            pack.writestr(name, text)
    return raw.getvalue()


class GitHub:
    def __init__(self):
        self.releases, self.files, self.asked = [], {}, []
        self.code, self.slow = 200, 0
        outer = self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *_):
                pass

            def do_GET(self):
                outer.asked.append((self.path, dict(self.headers)))
                code, more, body = outer.answer(self.path)
                self.send_response(code)
                for name, value in dict(more, **{'Content-Length': str(len(body))}).items():
                    self.send_header(name, value)
                try:
                    self.end_headers()
                    self.wfile.write(body)
                except OSError:
                    pass

        self.server = ThreadingHTTPServer(('127.0.0.1', 0), Handler)
        self.server.daemon_threads = True
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.base = 'http://127.0.0.1:%d' % self.server.server_address[1]

    def answer(self, path):
        if self.code != 200:
            return self.code, {}, b'{}'
        if path.startswith('/repos/%s/releases?' % REPO):
            return 200, {'Content-Type': 'application/json'}, json.dumps(self.releases, ensure_ascii=False).encode()
        name = path.rsplit('/', 1)[-1]
        if name not in self.files:
            return 404, {}, b''
        if path.startswith('/%s/releases/download/' % REPO):
            return 302, {'Location': self.base + '/kho/' + name}, b''
        time.sleep(self.slow)
        return 200, {}, self.files[name]

    def publish(self, version, data=None, notes='- Thêm **cái mới**\n- Sửa cái cũ', sha=None, trial=True):
        """data: gói thật; bỏ trống là gói nhỏ. sha: ghi mã khác với mã thật."""
        data = data or small_pack(version)
        name = 'VGD_AI_Chat_v%s_261231.zip' % version
        self.files[name] = data
        sha = sha or hashlib.sha256(data).hexdigest()
        self.releases.insert(0, {'tag_name': 'vgd-ai-chat-v' + version, 'name': 'VGD AI Chat ' + version, 'draft': False, 'prerelease': trial, 'body': '%s\n\nSHA-256: `%s`' % (notes, sha),
                                 'assets': [{'name': name, 'size': len(data), 'state': 'uploaded', 'digest': 'sha256:' + sha}]})
