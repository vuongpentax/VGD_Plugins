"""Khung chat trong 3ds Max: chương trình khung chat thật, phần nối 3ds Max thật, 3ds Max và Claude Code là giả.

Chạy: python dev/test_max.py [thư mục đã cài]. Trên Windows dùng Ruby đi kèm khi có thư mục đã cài, không thì Ruby của máy.
"""
import json
import os
import shutil
import sys
import tempfile
import time
import unittest

import khung_gia as kg

INSTALLED = sys.argv.pop(1) if len(sys.argv) > 1 and os.path.isdir(sys.argv[1]) else None
sys.path[:0] = [str(kg.repo / 'mcp/VGD_3dsMax_MCP/dev')]
DATA = tempfile.mkdtemp()
kg.prepare(DATA)
import fake_max  # noqa: E402

RT = fake_max.install()
from vgd_max_mcp import scene, ve  # noqa: E402

BUILD = 'GOI max_build ' + json.dumps({'viec': 'x', 'mon': [{'ten': 'A', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}]})


class Max(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.link = ve.PanelLink(scene.Tools())
        cls.khung = kg.Khung(kg.command('max', INSTALLED), ve.env(cls.link), cls.link.tick)
        cls.folder = os.path.join(DATA, 'du_an')
        os.makedirs(cls.folder)
        cls.khung.wait(lambda: cls.khung.last('setup') and cls.khung.last('setup')['state'] == 'ready')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.link.shutdown()
        shutil.rmtree(DATA, ignore_errors=True)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def log(self, at):
        """Tin thứ at trong lần khung chat hiện lại cả đoạn gần nhất."""
        log = self.khung.last('state')['log']
        return log[at]['text'] if len(log) >= (-at if at < 0 else at + 1) else ''

    def nodes(self):
        return len(list(RT.objects))

    def test_01_page(self):
        k = self.khung
        self.assertIn('window.sketchup = new Proxy', k.page)
        self.assertEqual(k.last('state')['app'], 'max')
        self.assertNotIn('outside', [e['type'] for e in k.events])
        self.assertEqual([x['id'] for x in k.last('links')['list']], ['su', 'cad'])
        self.assertEqual(k.ask('GET', '/?k=sai')[0], 401)
        self.assertEqual(k.ask('GET', '/')[0], 401)
        self.assertEqual(k.ask('POST', '/goi', {'ten': 'ready'}, {'X-VGD': 'sai'})[0], 401)
        self.assertEqual(k.ask('POST', '/goi', {'ten': 'ready'}, {'Origin': 'http://evil.example'})[0], 403)
        self.assertEqual(k.ask('GET', '/files.js')[0], 200)
        for bad in ('/../store.rb', '/..%2fstore.rb', '/khong-co.js'):
            self.assertEqual(k.ask('GET', bad)[0], 404)

    def test_02_first_turn(self):
        self.mode('acceptEdits')
        said, asked = self.khung.turn('xem cảnh\nGOI DANH_SACH\nGOI max_scene_info')
        tools = said[0].split()[2:]
        self.assertIn('max_build', tools)
        self.assertIn('user_file', tools)
        self.assertNotIn('run_ruby', tools)
        self.assertTrue(said[1].startswith('KET QUA max_scene_info OK'), said)
        self.assertNotIn('huong_dan', said[1])
        self.assertEqual(asked, [])
        got = kg.heard(DATA)[-1]
        self.assertIn('khung nhỏ nằm trong 3ds Max', got['guide'])
        self.assertIn('[3ds Max: file chưa lưu. Cấp độ quyền: Accept edits', got['text'])
        self.assertFalse(got['env'], 'khoá của phần nối không được lọt sang chương trình của hãng')
        self.assertIn('mcp__sketchup__max_build', got['tools'])
        self.assertNotIn('run_ruby', got['tools'])

    def test_03_levels(self):
        before = self.nodes()
        said, asked = self.khung.turn(BUILD)
        self.assertIn('OK', said[0])
        self.assertEqual((asked, self.nodes()), ([], before + 1))
        self.mode('default')
        said, asked = self.khung.turn(BUILD, answer=False)
        self.assertEqual([q['title'] for q in asked], ['Cho phép sửa trong 3ds Max?'])
        self.assertIn('LOI', said[0])
        self.assertEqual(self.nodes(), before + 1)
        said, asked = self.khung.turn(BUILD, answer=True)
        self.assertEqual((len(asked), self.nodes()), (1, before + 2))
        self.mode('plan')
        said, asked = self.khung.turn(BUILD)
        self.assertIn('Plan', said[0])
        self.assertEqual((asked, self.nodes()), ([], before + 2))
        self.mode('acceptEdits')

    def test_04_undo_turn(self):
        before = self.nodes()
        self.khung.turn('hai lần\n%s\n%s' % (BUILD, BUILD))
        self.assertEqual(self.nodes(), before + 2)
        self.khung.wait(lambda: self.khung.last('undo')['ready'])
        self.khung.call('undo_turn')
        self.khung.wait(lambda: 'Đã hoàn tác cả lượt vừa rồi (2 bước)' in (self.khung.last('message') or {}).get('text', ''))
        self.assertEqual(self.nodes(), before)
        self.khung.turn(BUILD)
        node = list(RT.objects)[-1]
        node.name = 'người dùng đổi'
        self.khung.call('undo_turn')
        self.khung.wait(lambda: 'Chưa lùi được' in self.khung.last('message')['text'])
        self.assertEqual(self.nodes(), before + 1)

    def test_05_files(self):
        old = os.path.join(self.folder, 'cu.fbx').replace('\\', '/')
        with open(old, 'w') as f:
            f.write('x')
        code = 'GOI max_run_maxscript ' + json.dumps({'code': 'deleteFile "%s"' % old, 'xoa': [old]})
        for level in ('acceptEdits', 'auto', 'bypassPermissions'):
            if level == 'bypassPermissions':
                kept = os.path.join(DATA, 'VGD_AI_Chat', 'settings.json')
                with open(kept, encoding='utf-8') as f:
                    now = json.load(f)
                with open(kept, 'w', encoding='utf-8') as f:
                    json.dump(dict(now, allow_bypass=True), f)
            self.mode(level)
            said, asked = self.khung.turn(code, answer=False)
            self.assertEqual([(q['title'], q['files'], q['permanent']) for q in asked], [('Cho phép xoá, đổi tên hoặc chép file?', [old], True)], level)
            self.assertIn('LOI', said[0])
        self.mode('acceptEdits')
        said, asked = self.khung.turn('xoá file %s đi\n%s' % (old, code))
        self.assertEqual(asked, [])
        self.assertIn('Xoá', ' '.join(said))
        lost = 'GOI max_run_maxscript ' + json.dumps({'code': 'deleteFile "%s"; deleteFile "C:/khac/quan_trong.dwg"' % old, 'xoa': [old]})
        said, asked = self.khung.turn('xoá file %s đi\n%s' % (old, lost), answer=False)
        self.assertEqual(len(asked), 1, 'có đường dẫn chưa khai thì phải hỏi, dù tin nhắn có nhờ')

    def test_06_shared(self):
        with open(os.path.join(DATA, 'VGD_AI_Chat', 'doan_chung.json'), encoding='utf-8') as f:
            mark = json.load(f)
        self.assertEqual(mark['app'], 'max')
        file = os.path.join(DATA, 'VGD_AI_Chat', 'chats', mark['tep'])
        with open(file, encoding='utf-8') as f:
            data = json.load(f)
        self.assertEqual(data['app'], 'max')
        self.assertTrue(all(m.get('app') == 'max' for m in data['log'] if m['role'] == 'user'))
        got = kg.heard(DATA)
        self.assertEqual(len({g['session'] for g in got}), 1, 'cả buổi là một cuộc trò chuyện')
        self.assertEqual(len({g['cwd'] for g in got}), 1)
        # SketchUp ghi thêm vào đoạn này
        data['log'] += [{'role': 'user', 'text': 'nhắn ở su'}, {'role': 'assistant', 'text': 'ừ'}]
        with open(file, 'w', encoding='utf-8') as f:
            json.dump(dict(data, app='su'), f)
        self.khung.wait(lambda: self.log(-2) == 'nhắn ở su')
        other = os.path.join(os.path.dirname(file), 'a' * 32 + '.json')
        with open(other, 'w', encoding='utf-8') as f:
            json.dump({'id': 'zz', 'sessions': {}, 'log': [{'role': 'user', 'text': 'đoạn của tủ bếp'}], 'old': [], 'ten': 'tu_bep.skp', 'app': 'su'}, f)
        with open(os.path.join(DATA, 'VGD_AI_Chat', 'doan_chung.json'), 'w', encoding='utf-8') as f:
            json.dump({'tep': 'a' * 32 + '.json', 'app': 'su', 'ten': 'tu_bep.skp', 'at': 1}, f)
        self.khung.wait(lambda: self.log(0) == 'đoạn của tủ bếp')
        old = self.khung.last('state')['old']
        self.assertEqual(old[0]['title'][:8], 'xem cảnh')
        self.khung.call('open_old', 0)
        self.khung.wait(lambda: self.log(0).startswith('xem cảnh'))
        with open(os.path.join(DATA, 'VGD_AI_Chat', 'doan_chung.json'), encoding='utf-8') as f:
            self.assertEqual(json.load(f)['tep'], mark['tep'])

    def test_07_one_at_a_time(self):
        folder = os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay')
        busy = os.path.join(folder, '%d.json' % os.getpid())
        with open(busy, 'w', encoding='utf-8') as f:
            json.dump({'pid': os.getpid(), 'app': 'su', 'id': 'q', 'ten': 'tu.skp', 'state': 'work', 'at': int(time.time())}, f)
        self.khung.wait(lambda: self.khung.last('apps')['busy'] == {'name': 'SketchUp', 'state': 'work', 'file': 'tu.skp'})
        count = len(kg.heard(DATA))
        self.khung.send('chen vào')
        self.khung.wait(lambda: 'SketchUp' in self.khung.last('message')['text'])
        self.assertEqual(len(kg.heard(DATA)), count)
        self.khung.call('apps_stop')
        self.khung.wait(lambda: os.path.exists(os.path.join(folder, '%d.dung' % os.getpid())))
        os.remove(busy)
        self.khung.wait(lambda: self.khung.last('apps')['busy'] is None)

    def test_08_stop(self):
        start = len(self.khung.events)
        self.khung.send('CHO 30')
        self.khung.wait(lambda: any(e['type'] == 'running' and e['value'] for e in self.khung.events[start:]))
        self.assertEqual(len(os.listdir(os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay'))) >= 1, True)
        self.khung.call('stop')
        self.khung.wait(lambda: self.khung.last('message')['text'] == 'Đã dừng.')
        self.assertEqual([n for n in os.listdir(os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay')) if n.endswith('.json')], [])

    def test_09_file_name(self):
        RT.maxFilePath, RT.maxFileName = self.folder + os.sep, 'phong khach.max'
        self.khung.wait(lambda: self.khung.last('file') and self.khung.last('file')['file'] == 'phong khach.max')

    def test_10_theme(self):
        self.khung.call('theme', 'dark')

        def kept():
            with open(os.path.join(DATA, 'VGD_AI_Chat', 'settings.json'), encoding='utf-8') as f:
                return json.load(f).get('giao_dien')
        self.khung.wait(lambda: kept() == 'dark')

    def test_99_quit(self):
        self.khung.close()
        self.assertEqual(self.khung.process.returncode, 0)
        self.assertEqual([n for n in os.listdir(os.path.join(DATA, 'VGD_AI_Chat')) if n.startswith('run_')], [])


if __name__ == '__main__':
    unittest.main(verbosity=2)
