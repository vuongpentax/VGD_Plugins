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

    def test_notes(self):
        """Chấm ghi chú: chụp khung nhìn một lần, chấm lúc nào cũng ra đúng món dưới chỗ đó."""
        self.install()
        self.box.start()
        link = self.box.link
        low = RT.Box(20, 20, 10, fake_max.Point3(50, 50, 0))
        high = RT.Box(20, 20, 10, fake_max.Point3(50, 50, 30))
        hidden = RT.Box(20, 20, 10, fake_max.Point3(50, 50, 60))
        hidden.isHidden = True
        low.name, high.name = 'thùng', 'mặt đá'
        RT.group([high], 'Tủ bếp')
        self.addCleanup(RT.nodes.clear)
        puts = RT.theHold.puts
        view = link.look_for('vgd/goc_nhin', {})
        self.assertEqual((False, 'image/png'), (view['isError'], view['kieu']))
        look = json.loads(json.dumps(view['goc']))
        spot = link.look_for('vgd/cho', {'goc': look, 'x': 0.25, 'y': 0.5})
        self.assertEqual('Tủ bếp › mặt đá', spot['cho'])
        self.assertIn('Tủ bếp > mặt đá (mã %d), chỗ chấm 1270, 1270, 1016 mm' % high.handle, spot['tai'])
        self.assertEqual('chỗ trống', link.look_for('vgd/cho', {'goc': look, 'x': 0.9, 'y': 0.1})['cho'])
        self.assertEqual(puts, RT.theHold.puts, 'chỉ xem, không đụng cảnh')
        old, RT.maxFileName = RT.maxFileName, 'cảnh khác.max'
        self.assertNotIn('cho', link.look_for('vgd/cho', {'goc': look, 'x': 0.25, 'y': 0.5}))
        RT.maxFileName = old
        self.assertNotIn('cho', link.look_for('vgd/cho', {'goc': None, 'x': 0.25, 'y': 0.5}))
        RT.getViewSize, keep = None, RT.getViewSize
        self.addCleanup(setattr, RT, 'getViewSize', keep)
        self.assertTrue(link.look_for('vgd/goc_nhin', {})['isError'])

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
