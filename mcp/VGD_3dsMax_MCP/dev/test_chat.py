"""Mở bong bóng VGD AI Chat từ 3ds Max (chat.py) và tệp báo cho nó biết cửa sổ này (ve.py). Bong bóng thật: mcp/VGD_AI_Chat_Panel/dev."""
import json
import os
import socket
import tempfile
import unittest

import fake_max

RT = fake_max.install()
DATA = os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
from vgd_max_mcp import chat, peer, scene, ve  # noqa: E402
from vgd_max_mcp.qt import QtWidgets  # noqa: E402

APP = QtWidgets.QApplication([])
FILE = os.path.join(DATA, 'VGD_3dsMax_MCP', 'noi_khung', '%d.json' % os.getpid())


class Chat(unittest.TestCase):
    def setUp(self):
        self.notes, self.opened = [], []
        chat.Chat._tell = lambda _, words: self.notes.append(words)
        chat.subprocess = self
        self.box = chat.Chat(scene.Tools(), None)
        self.addCleanup(self.box.shutdown)

    def Popen(self, line, cwd):
        self.opened.append((line, cwd))

    def install(self):
        os.makedirs(peer.folder(), exist_ok=True)
        open(chat.program(), 'w').close()
        self.addCleanup(os.remove, chat.program())

    def test_not_installed(self):
        self.box.start()
        self.box.toggle()
        self.assertEqual(([chat.NOT_INSTALLED], [], None), (self.notes, self.opened, self.box.link))
        self.assertFalse(os.path.exists(FILE), 'chưa cài thì không mở cổng nào')

    def test_file(self):
        self.install()
        self.box.start()
        with open(FILE, encoding='utf-8') as f:
            now = json.load(f)
        self.assertEqual((self.box.link.port, self.box.link.key), (now['port'], now['key']))
        RT.maxFilePath, RT.maxFileName = 'D:\\du an\\', 'phòng khách.max'
        self.box.link.look_at = 0
        self.box.tick()
        with open(FILE, encoding='utf-8') as f:
            self.assertEqual('D:/du an/phòng khách.max', json.load(f)['tep'])
        self.box.toggle()
        self.box.toggle()
        self.assertEqual([([chat.program(), 'max'], peer.folder())] * 2, self.opened)
        self.box.shutdown()
        self.assertFalse(os.path.exists(FILE))

    @unittest.skipUnless(os.name == 'nt', 'cần Windows')
    def test_only_the_bubble(self):
        """Có khoá đúng mà không phải chương trình bong bóng đã cài thì từ chối."""
        self.install()
        self.box.start()
        link = self.box.link
        body = json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': 'tools/list'}).encode()
        ask = b'POST /mcp HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nAuthorization: Bearer %s\r\nContent-Length: %d\r\n\r\n%s' % (link.port, link.key.encode(), len(body), body)
        with socket.create_connection(('127.0.0.1', link.port)) as client:
            client.settimeout(0.05)
            client.sendall(ask)
            got = b''
            for _ in range(200):
                self.box.tick()
                try:
                    got += client.recv(4096)
                except OSError:
                    pass
                if b'\r\n\r\n' in got:
                    break
        self.assertIn(b'403', got.split(b'\r\n')[0])


if __name__ == '__main__':
    unittest.main()
