"""Đóng vai trình duyệt: mở chương trình khung chat thật, nói chuyện với trang của nó bằng đúng giao thức trong page.rb. Dùng chung cho các bài test."""
import base64
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request

here = Path(__file__).resolve().parent
repo = here.parents[2]
WINDOWS = os.name == 'nt'


def command(installed=None):
    """installed: thư mục đã cài, để test đúng bản đóng gói. Không có thì chạy từ mã nguồn bằng Ruby của máy."""
    if installed:
        return [str(Path(installed) / 'ruby/bin/rubyw.exe'), '--disable=gems', str(Path(installed) / 'app/khung.rb')]
    return ['ruby', '--disable=gems', str(here.parent / 'app/khung.rb' if WINDOWS else here / 'khung_linux.rb')]


def place(installed=None):
    """Chỗ để dữ liệu của bài test. Bản đã cài luôn đọc thư mục người dùng thật, nên chỉ chạy trên máy test của GitHub, và dọn dữ liệu lần trước."""
    if not (installed and WINDOWS):
        return tempfile.mkdtemp()
    assert os.environ.get('GITHUB_ACTIONS') == 'true', 'chỉ chạy trên GitHub Actions'
    data = os.environ['LOCALAPPDATA']
    shutil.rmtree(os.path.join(data, 'VGD_AI_Chat'), ignore_errors=True)
    if os.path.exists(os.path.join(data, 'claude_gia.jsonl')):
        os.remove(os.path.join(data, 'claude_gia.jsonl'))
    return data


def clean(data, installed=None):
    if not (installed and WINDOWS):
        shutil.rmtree(data, ignore_errors=True)


def picture(name, image=None):
    """Lưu ảnh vào VGD_SHOTS; trên GitHub thì in thêm ảnh nhỏ vào nhật ký để xem được mà không cần tải tệp. image: đường dẫn PNG, bỏ trống là chụp màn hình."""
    folder = os.environ.get('VGD_SHOTS')
    if not folder:
        return
    from PIL import Image, ImageGrab
    shot = Image.open(image) if image else ImageGrab.grab()
    os.makedirs(folder, exist_ok=True)
    shot.save(os.path.join(folder, name + '.png'))
    if os.environ.get('GITHUB_ACTIONS') == 'true':
        small = shot.convert('RGB')
        small.thumbnail((1100, 1100))
        raw = io.BytesIO()
        small.save(raw, 'JPEG', quality=60)
        print('ANH %s %s' % (name, base64.b64encode(raw.getvalue()).decode()), flush=True)


def prepare(data):
    """Dữ liệu trống, có sẵn Claude Code giả."""
    # Windows suy ra thư mục người dùng từ USERPROFILE, nên với bản đã cài thì giữ nguyên
    if str(data) != os.environ.get('LOCALAPPDATA'):
        os.environ['LOCALAPPDATA'] = os.environ['USERPROFILE'] = str(data)
    data = str(data)
    os.makedirs(os.path.join(data, 'Documents'), exist_ok=True)
    folder = os.path.join(data, 'VGD_AI_Chat')
    os.makedirs(folder, exist_ok=True)
    if WINDOWS:
        program = os.path.join(data, 'claude.cmd')
        with open(program, 'w', encoding='mbcs') as f:
            f.write('@"%s" "%s" %%*\r\n' % (sys.executable, here / 'claude_gia.py'))
    else:
        program = os.path.join(data, 'claude.cmd')
        with open(program, 'w') as f:
            f.write('#!/bin/sh\nexec "%s" "%s" "$@"\n' % (sys.executable, here / 'claude_gia.py'))
        os.chmod(program, 0o755)
    with open(os.path.join(folder, 'settings.json'), 'w', encoding='utf-8') as f:
        json.dump({'claude': program.replace('\\', '/')}, f)
    return folder


def pretend_installed(data):
    """Chạy từ mã nguồn thì chưa có bong bóng nào được cài: đặt tệp trống ở chỗ đó, để SketchUp và 3ds Max mở đường cho nó."""
    folder = os.path.join(data, 'Programs', 'VGD_AI_Chat')
    os.makedirs(folder, exist_ok=True)
    open(os.path.join(folder, 'VGD_AI_Chat.exe'), 'w').close()


def heard(data):
    """Những gì Claude Code giả đã nhận."""
    try:
        with open(os.path.join(data, 'claude_gia.jsonl'), encoding='utf-8') as f:
            return [json.loads(line) for line in f]
    except OSError:
        return []


class Khung(object):
    def __init__(self, command, pump=None):
        self.pump = pump or (lambda: None)
        self.process = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.lines, self.events, self.over = [], [], False
        threading.Thread(target=self._read, daemon=True).start()
        self.address = json.loads(self.wait(lambda: next((line[6:] for line in self.lines if line.startswith('TRANG ')), None), 30))
        self.root, _, self.key = self.address.partition('/?k=')
        self.page = self.ask('GET', '/?k=' + self.key)[1].decode('utf-8')
        self.seen = json.loads(self.page.split('const start = ', 1)[1].split(';\n', 1)[0])['toi']
        threading.Thread(target=self._listen, daemon=True).start()
        self.call('ready')
        self.wait(lambda: self.last('state'))

    def _read(self):
        for line in self.process.stdout:
            self.lines.append(line.decode('utf-8').strip())

    def notices(self):
        """Các thông báo của Windows mà cửa sổ được nhờ hiện."""
        return [json.loads(line[4:]) for line in self.lines if line.startswith('BAO ')]

    def ask(self, verb, path, body=None, headers=None):
        request = urllib.request.Request(self.root + path, None if body is None else json.dumps(body).encode(), dict({'X-VGD': self.key}, **(headers or {})), method=verb)
        try:
            with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(request, timeout=40) as answer:
                return answer.status, answer.read()
        except urllib.error.HTTPError as error:
            return error.code, error.read()

    def _listen(self):
        while not self.over:
            try:
                got = json.loads(self.ask('POST', '/doi', {'toi': self.seen})[1])
            except (OSError, ValueError):
                time.sleep(0.1)
                continue
            self.seen = got['toi']
            self.events += got['tin']

    def call(self, name, *args):
        # Phần mềm giả phải chạy tiếp trong lúc gọi
        done = []
        threading.Thread(target=lambda: done.append(self.ask('POST', '/goi', {'ten': name, 'gui': list(args)})), daemon=True).start()
        self.wait(lambda: done)
        return done[0][0]

    def last(self, kind):
        return next((event for event in reversed(self.events) if event['type'] == kind), None)

    def every(self, kind):
        return [event for event in self.events if event['type'] == kind]

    def wait(self, what, seconds=25):
        end = time.time() + seconds
        while True:
            got = what()
            if got:
                return got
            if time.time() > end:
                raise AssertionError('chờ quá lâu; tin gần nhất: %s' % json.dumps(self.events[-6:], ensure_ascii=False)[:1500])
            self.pump()
            time.sleep(0.005)

    def send(self, text, files=(), images=(), notes=None, drawn=None):
        self.call('send', text, list(images), False, self.last('state')['tab'], list(files), [], notes, drawn)

    def said(self):
        return [event['text'] for event in self.every('message') if event['role'] == 'assistant']

    def turn(self, text, answer=None, *shots):
        """Gửi một tin, chờ trả lời xong. answer: True hoặc False là bấm cho phép hoặc không, với mọi câu hỏi."""
        start = len(self.events)
        asked = set()
        self.send(text, (), *shots)

        def over():
            fresh = self.events[start:]
            for event in fresh:
                if event['type'] == 'question' and event['id'] not in asked and answer is not None:
                    asked.add(event['id'])
                    self.call('answer', event['id'], answer, False)
            running = [event['value'] for event in fresh if event['type'] == 'running']
            return True in running and running[-1] is False
        self.wait(over, 40)
        fresh = self.events[start:]
        return [e['text'] for e in fresh if e['type'] == 'message' and e['role'] in ('assistant', 'error', 'note')], [e for e in fresh if e['type'] == 'question']

    def close(self):
        self.over = True
        if self.process.poll() is None:
            self.process.stdin.close()
            self.process.wait(15)
