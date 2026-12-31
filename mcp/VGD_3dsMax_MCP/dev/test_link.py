"""Đường nối thật qua HTTP: khoá, phép, chờ người dùng bấm, bảng điều khiển, cầu nối Node, Claude Code thật (nếu có). Chạy: python dev/test_link.py"""
import json
import os
import shutil
import socket
import subprocess
import tempfile
import threading
import time
import unittest
import zipfile

import fake_max

RT = fake_max.install()
os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
from vgd_max_mcp import claude_code, link as linking, main, panel, scene, store  # noqa: E402
from vgd_max_mcp.qt import QtWidgets  # noqa: E402

APP = QtWidgets.QApplication([])
BUILD = {'viec': 'x', 'mon': [{'ten': 'A', 'co': [10, 10, 10], 'o': [0, 0, 0]}]}


def http(link, body, key=None, extra='', path='/mcp', verb='POST', session='s1', until=None):
    """Gửi một yêu cầu trong luồng phụ, còn luồng này chạy tick như timer của 3ds Max."""
    port, out = link.saved()['port'], []

    def go():
        data = json.dumps(body).encode()
        with socket.create_connection(('127.0.0.1', port), 10) as sock:
            sock.sendall(('%s %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nAuthorization: Bearer %s\r\nMcp-Session-Id: %s\r\nContent-Length: %d\r\n%s\r\n'
                          % (verb, path, port, key or link.saved()['key'], session, len(data), extra)).encode() + data)
            text = b''
            while True:
                part = sock.recv(65536)
                if not part:
                    break
                text += part
        out.append(text.decode())
    worker = threading.Thread(target=go)
    worker.start()
    pump(lambda: not worker.is_alive(), until)
    return int(out[0].split(' ')[1]), out[0].partition('\r\n\r\n')[2]


def pump(done, each=None, seconds=15):
    end = time.time() + seconds
    while not done():
        main._tick()
        APP.processEvents()
        if each:
            each()
        if time.time() > end:
            raise AssertionError('chờ quá lâu')
        time.sleep(0.002)


def idle(seconds):
    end = time.time() + seconds
    pump(lambda: time.time() > end)


def call(link, name, args=None, each=None, session='s1'):
    body = http(link, {'jsonrpc': '2.0', 'id': 7, 'method': 'tools/call', 'params': {'name': name, 'arguments': args or {}}}, until=each, session=session)[1]
    raw = body if body.startswith('{') else [line[5:] for line in body.split('\n') if line.startswith('data:')][-1]
    return json.loads(raw)['result']


def press(which):
    """Bấm nút trong ô hỏi khi ô hiện ra."""
    def each():
        for ask in list(main._state['asks'].values()):
            if not ask.answered:
                getattr(ask, which).click()
    return each


class Joined(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        main.start()
        cls.link = main._state['link']

    def setUp(self):
        RT.nodes[:] = []
        RT.maxFilePath = RT.maxFileName = ''
        self.link.turn_on()
        self.link.set_level('default')
        self.link.sessions = {}

    def tearDown(self):
        self.link.turn_off()

    def test_off_at_first_and_panel_shown_once(self):
        self.assertTrue(main._state['panel'].isVisible())
        self.assertTrue(store.settings()['seen'])
        self.link.turn_off()
        self.assertIsNone(self.link.server)
        self.assertRaises(OSError, socket.create_connection, ('127.0.0.1', self.link.saved()['port']), 1)

    def test_only_the_key_opens(self):
        ping = {'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}
        self.assertEqual(200, http(self.link, ping)[0])
        self.assertEqual(401, http(self.link, ping, key='sai')[0])
        self.assertEqual(403, http(self.link, ping, extra='Origin: http://x\r\n')[0])
        self.assertEqual(404, http(self.link, ping, path='/khac')[0])
        self.assertEqual(405, http(self.link, ping, verb='GET')[0])
        self.assertEqual(400, http(self.link, ping, extra='MCP-Protocol-Version: 2026-06-30\r\n')[0])
        self.assertEqual(202, http(self.link, {'jsonrpc': '2.0', 'method': 'notifications/initialized'})[0])
        old = self.link.saved()['key']
        self.link.new_key()
        self.assertEqual(401, http(self.link, ping, key=old)[0])

    def test_must_look_first_and_again_after_other_file(self):
        first = call(self.link, 'build', BUILD)
        self.assertIn('Gọi scene_info', first['content'][0]['text'])
        self.assertIn('<huong_dan>', first['content'][-1]['text'])
        self.assertNotIn('<huong_dan>', call(self.link, 'scene_info')['content'][-1]['text'])
        RT.maxFilePath, RT.maxFileName = 'D:\\', 'khac.max'
        out = call(self.link, 'run_maxscript', {'code': 'objects.count'})
        self.assertTrue(out['isError'])
        self.assertIn('khac.max', out['content'][0]['text'])

    def test_ask_yes_no_and_ten_minutes(self):
        call(self.link, 'scene_info')
        self.assertIn('không cho phép', call(self.link, 'build', BUILD, press('no'))['content'][0]['text'])
        self.assertEqual([], RT.nodes)
        self.assertFalse(call(self.link, 'build', BUILD, press('yes'))['isError'])
        self.assertFalse(call(self.link, 'build', BUILD, press('free'))['isError'])
        self.assertFalse(call(self.link, 'build', BUILD)['isError'])
        self.assertEqual(3, len(RT.nodes))
        self.assertTrue(call(self.link, 'run_maxscript', {'code': 'deleteFile "D:/a"', 'xoa': ['D:/a']}, press('no'))['isError'])

    def test_levels(self):
        call(self.link, 'scene_info')
        self.link.set_level('plan')
        self.assertIn('Chỉ xem', call(self.link, 'build', BUILD)['content'][0]['text'])
        self.assertFalse(call(self.link, 'run_maxscript', {'code': 'objects.count'})['isError'])
        self.link.set_level('acceptEdits')
        self.assertFalse(call(self.link, 'build', BUILD)['isError'])
        self.assertIn('không cho phép', call(self.link, 'run_maxscript', {'code': 'saveMaxFile "D:/a.max"', 'ghi_de': ['D:/a.max']}, press('no'))['content'][0]['text'])
        self.link.set_level('bypassPermissions')
        self.assertEqual('acceptEdits', self.link.level)

    def test_file_changed_while_asking(self):
        call(self.link, 'scene_info')

        def each():
            if main._state['asks']:
                RT.maxFileName = 'khac.max'
                press('yes')()
        self.assertIn('Chưa làm gì', call(self.link, 'build', BUILD, each)['content'][0]['text'])
        self.assertEqual([], RT.nodes)

    def test_hang_up_removes_question(self):
        call(self.link, 'scene_info')
        now, body = self.link.saved(), json.dumps({'jsonrpc': '2.0', 'id': 3, 'method': 'tools/call', 'params': {'name': 'build', 'arguments': BUILD}}).encode()
        sock = socket.create_connection(('127.0.0.1', now['port']))
        sock.sendall(('POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nAuthorization: Bearer %s\r\nMcp-Session-Id: s1\r\nContent-Length: %d\r\n\r\n' % (now['port'], now['key'], len(body))).encode() + body)
        pump(lambda: main._state['asks'])
        sock.close()
        pump(lambda: not main._state['asks'])
        self.assertEqual([], RT.nodes)

    def test_waits_only_so_long(self):
        call(self.link, 'scene_info')
        before, linking.WAIT = linking.WAIT, 0.2
        try:
            self.assertIn('chưa trả lời', call(self.link, 'build', BUILD)['content'][0]['text'])
        finally:
            linking.WAIT = before

    def test_escape_and_closing_mean_no(self):
        call(self.link, 'scene_info')

        def each():
            for ask in list(main._state['asks'].values()):
                ask.close()
        self.assertIn('không cho phép', call(self.link, 'build', BUILD, each)['content'][0]['text'])

    def test_other_window_holds_the_line(self):
        other = subprocess.Popen([shutil.which('node') or 'node', '-e', 'setTimeout(()=>{},60000)'])
        try:
            self.link._write(pid=other.pid)
            self.link.look()
            self.assertEqual(('elsewhere', None), (self.link.where, self.link.server))
            self.link.take()
            self.assertEqual('here', self.link.where)
        finally:
            other.kill()
            other.wait()

    def test_panel_words_and_toggle(self):
        shown = main._state['panel']
        self.assertIn('Đã nối', shown.where.text())
        main.toggle()
        self.assertFalse(shown.isVisible())
        main.toggle()
        self.assertTrue(shown.isVisible())
        shown.copy()
        self.assertIn('claude mcp add-json --scope user vgd-3dsmax', APP.clipboard().text())

    def test_waits_for_max_to_finish_opening(self):
        # Lúc 3ds Max đang mở, hoặc đang hiện hộp thoại hỏi, thì chưa chạy gì
        calls, real, wait = [], main.start, main.WAIT
        main.start, main.WAIT = lambda: calls.append(1), 20
        box = QtWidgets.QDialog()
        box.setModal(True)
        try:
            box.show()
            main.launch()
            idle(0.3)
            self.assertEqual([], calls)
            box.close()
            pump(lambda: calls)
            idle(0.1)
            self.assertEqual([1], calls)
        finally:
            box.close()
            main.start, main.WAIT = real, wait

    def test_package_has_no_key_and_bridge_works(self):
        target = claude_code.package(self.link.tools(), self.link.instructions())
        folder = tempfile.mkdtemp()
        with zipfile.ZipFile(target) as pack:
            self.assertFalse(any(self.link.saved()['key'].encode() in pack.read(n) for n in pack.namelist()))
            pack.extractall(folder)
        node = shutil.which('node')
        if not node:
            self.skipTest('máy không có Node')
        child = subprocess.Popen([node, os.path.join(folder, 'server', 'index.js')], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        lines = []
        threading.Thread(target=lambda: [lines.append(json.loads(row.decode('utf-8'))) for row in child.stdout], daemon=True).start()

        def ask(number, method, params):
            child.stdin.write((json.dumps({'jsonrpc': '2.0', 'id': number, 'method': method, 'params': params}) + '\n').encode())
            child.stdin.flush()
            pump(lambda: any(m.get('id') == number for m in lines))
            return next(m for m in lines if m.get('id') == number)['result']
        try:
            self.assertEqual('vgd-3dsmax', ask(1, 'initialize', {'protocolVersion': '2025-06-18'})['serverInfo']['name'])
            self.assertEqual(8, len(ask(2, 'tools/list', {})['tools']))
            self.assertIn('cảnh chưa lưu', ask(3, 'tools/call', {'name': 'scene_info', 'arguments': {}})['content'][0]['text'])
            self.link.turn_off()
            self.assertIn('chưa cho kết nối', ask(4, 'tools/call', {'name': 'scene_info', 'arguments': {}})['content'][0]['text'])
        finally:
            child.stdin.close()
            child.wait(10)
            child.stdout.close()

    @unittest.skipUnless(claude_code.program(), 'máy không có Claude Code')
    def test_real_claude_code_joins(self):
        home = tempfile.mkdtemp()
        before = {k: os.environ.get(k) for k in ('CLAUDE_CONFIG_DIR',)}
        os.environ['CLAUDE_CONFIG_DIR'] = home
        try:
            job = claude_code.Job(self.link)
            done = []

            def step():
                if not done:
                    got = job.step()
                    if got is not None:
                        done.append(got)
            pump(lambda: done, step, 60)
            self.assertTrue(done[0])
            shown = subprocess.Popen([claude_code.program(), 'mcp', 'get', 'vgd-3dsmax'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            pump(lambda: shown.poll() is not None, seconds=60)
            self.assertIn('Connected', shown.stdout.read().decode('utf-8', 'replace'))
            shown.stdout.close()
        finally:
            for name, value in before.items():
                os.environ.pop(name) if value is None else os.environ.__setitem__(name, value)


if __name__ == '__main__':
    unittest.main()
