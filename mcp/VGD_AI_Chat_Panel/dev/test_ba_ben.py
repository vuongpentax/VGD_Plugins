"""Ba khung chat cùng mở: SketchUp, 3ds Max, AutoCAD. Khung chat và các phần nối là thật; ba phần mềm và Claude Code là giả.

Linux:   python3 dev/test_ba_ben.py <Test.exe của phần nối AutoCAD, dựng bằng mcs>
Windows: python dev/test_ba_ben.py <thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>   (test_windows.py gọi)
"""
import json
import os
import queue
import subprocess
import sys
import threading
import time
import unittest

import khung_gia as kg

sys.path[:0] = [str(kg.repo / 'mcp/VGD_3dsMax_MCP/dev')]
FIRST, REST = os.path.abspath(sys.argv[1]), sys.argv[2:]
del sys.argv[1:]
INSTALLED, ACAD = (FIRST, int(REST[0])) if kg.WINDOWS else (None, os.getpid())
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
if not kg.WINDOWS:
    os.makedirs(os.path.join(DATA, 'VGD_AutoCAD_MCP'))
    os.environ['VGD_TEST_CAD'] = 'mono "%s" python3 "%s" khung' % (FIRST, kg.repo / 'mcp/VGD_AutoCAD_MCP')
    open(os.path.join(DATA, 'VGD_AutoCAD_MCP', 'VGD_AutoCAD_MCP.exe'), 'w').close()
import fake_max  # noqa: E402

RT = fake_max.install()
from vgd_max_mcp import link as linking, scene, ve  # noqa: E402

LINE = json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]})
BOX = json.dumps({'viec': 'x', 'mon': [{'ten': 'A', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}]})


class SketchUp(kg.Khung):
    """Nói chuyện với sketchup_gia.rb bằng cùng một kiểu như hai khung kia."""

    def __init__(self, file, pump):
        self.pump, self.events, self.over = pump, [], False
        self.process = subprocess.Popen(['ruby', str(kg.here / 'sketchup_gia.rb'), file], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.answers = queue.Queue()
        threading.Thread(target=self._read, daemon=True).start()
        self.pid = self.answers.get(timeout=30)
        self.call('ready')
        self.wait(lambda: self.last('state'))

    def _read(self):
        for line in self.process.stdout:
            self.answers.put(json.loads(line.decode('utf-8')))

    def order(self, *words):
        self.process.stdin.write((json.dumps(words, ensure_ascii=False) + '\n').encode('utf-8'))
        self.process.stdin.flush()
        end = time.time() + 30
        while self.answers.empty():
            self.pump()
            time.sleep(0.002)
            assert time.time() < end and self.process.poll() is None, 'SketchUp giả không trả lời'
        return self.answers.get()

    def call(self, name, *args):
        self.order('goi', name, *args)

    def wait(self, what, seconds=25):
        def look():
            self.events += self.order('tin', len(self.events))
            return what()
        return super(SketchUp, self).wait(look, seconds)

    def close(self):
        if self.process.poll() is None:
            self.order('tat')
            self.process.stdin.close()
            self.process.wait(15)


class Three(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tools = scene.Tools()
        cls.link, cls.outer = ve.PanelLink(tools), linking.Link(tools)
        cls.outer.turn_on()
        cls.outer.set_level('acceptEdits')
        cls.folder = os.path.join(DATA, 'du_an')
        os.makedirs(cls.folder, exist_ok=True)
        cls.skp = os.path.join(cls.folder, 'tu_bep.skp').replace('\\', '/')
        open(cls.skp, 'w').close()
        cls.su = SketchUp(cls.skp, cls.pump)
        cls.ready(cls.su)
        cls.su.turn('đoạn này bắt đầu ở SketchUp')
        cls.max = kg.Khung(kg.command('max', INSTALLED), ve.env(cls.link), cls.pump)
        cls.cad = kg.Khung(kg.command('cad', INSTALLED), dict(os.environ, VGD_KHUNG=json.dumps({'pid': ACAD})), cls.pump)
        cls.ready(cls.max)
        cls.ready(cls.cad)

    @classmethod
    def pump(cls):
        cls.link.tick()
        cls.outer.tick()

    @staticmethod
    def ready(side):
        side.wait(lambda: side.last('setup') and side.last('setup')['state'] == 'ready')

    @classmethod
    def tearDownClass(cls):
        for side in (cls.max, cls.cad, cls.su):
            side.close()
        cls.link.shutdown()
        cls.outer.shutdown()
        kg.clean(DATA, INSTALLED)

    def shows(self, side, words):
        """Khung đang hiện đoạn chat có tin này."""
        side.wait(lambda: any(words in m['text'] for m in side.last('state')['log']))

    def test_1_one_talk(self):
        self.shows(self.max, 'bắt đầu ở SketchUp')
        self.shows(self.cad, 'bắt đầu ở SketchUp')
        self.max.turn('nói tiếp ở 3ds Max')
        self.shows(self.cad, 'nói tiếp ở 3ds Max')
        self.cad.turn('nói tiếp ở AutoCAD')
        self.shows(self.max, 'nói tiếp ở AutoCAD')
        # Đoạn của file .skp này nên SketchUp thấy luôn, khỏi bấm gì
        self.shows(self.su, 'nói tiếp ở AutoCAD')
        self.su.turn('quay lại SketchUp')
        got = kg.heard(DATA)
        self.assertEqual(len(got), 4)
        self.assertEqual(len({g['session'] for g in got}), 1, 'phải là một cuộc trò chuyện, bot nhớ hết')
        self.assertEqual([g['resumed'] for g in got], [False, True, True, True])
        self.assertEqual({os.path.realpath(g['cwd']) for g in got}, {os.path.realpath(self.folder)})
        self.assertEqual([next(w for w in ('SketchUp', '3ds Max', 'AutoCAD') if 'trong %s.' % w in g['guide']) for g in got], ['SketchUp', '3ds Max', 'AutoCAD', 'SketchUp'])

    def test_2_one_at_a_time(self):
        self.max.send('CHO 60')
        self.max.wait(lambda: (self.max.last('running') or {}).get('value') is True)
        count = len(kg.heard(DATA))
        for side in (self.cad, self.su):
            side.wait(lambda: (side.last('apps') or {}).get('busy', None) and side.last('apps')['busy']['name'] == '3ds Max')
            side.send('chen ngang')
        time.sleep(1)
        self.assertLessEqual(len(kg.heard(DATA)), max(count, 5))
        self.assertFalse([g for g in kg.heard(DATA) if 'chen ngang' in g['text']])
        self.cad.call('apps_stop')
        self.max.wait(lambda: self.max.last('running')['value'] is False)
        self.assertEqual(self.max.last('message')['text'], 'Đã dừng theo lời nhờ từ khung chat trong AutoCAD.')
        self.cad.wait(lambda: self.cad.last('apps')['busy'] is None)
        self.cad.turn('giờ thì được')

    def test_3_work_in_max_from_cad(self):
        said, _ = self.cad.turn('GOI DANH_SACH')
        self.assertNotIn('max_build', said[0], 'chưa bật Dùng 3ds Max thì chưa có công cụ')
        self.cad.call('link_on', 'max', True)
        before = len(list(RT.objects))
        said, asked = self.cad.turn('dựng bên 3ds Max giúp anh\nGOI max_scene_info\nGOI max_build ' + BOX)
        self.assertEqual((asked, len(list(RT.objects))), ([], before + 1), said)

    def test_4_work_in_sketchup_from_max(self):
        said, _ = self.max.turn('GOI DANH_SACH')
        self.assertNotIn('model_info', said[0])
        kept = os.path.join(DATA, 'VGD_AI_Chat', 'settings.json')
        self.su.call('outside_on', True)
        self.su.wait(lambda: json.loads(kg.Path(kept).read_text(encoding='utf-8')).get('outside', {}).get('on'))
        self.max.call('link_on', 'su', True)
        said, _ = self.max.turn('GOI DANH_SACH\nGOI model_info')
        self.assertIn(' model_info ', said[0] + ' ')
        self.assertIn('su_windows', said[0])
        self.assertIn('OK', said[1])
        self.assertIn('tu_bep.skp', said[1])

    @unittest.skipUnless(kg.WINDOWS, 'cần cửa sổ AutoCAD giả trên Windows')
    def test_5_work_in_cad_from_max(self):
        with open(os.path.join(DATA, 'VGD_AutoCAD_MCP', 'cai_dat.json'), 'w', encoding='utf-8') as f:
            json.dump({'on': True, 'level': 'acceptEdits'}, f)
        self.max.call('link_on', 'cad', True)
        # Danh sách công cụ về sau vài giây, vì phải mở chương trình của phần nối
        self.max.wait(lambda: os.path.exists(os.path.join(DATA, 'VGD_AI_Chat', 'noi_cad.json')))
        said, _ = self.max.turn('GOI cad_info\nGOI cad_draw ' + LINE)
        self.assertIn('Đã vẽ', said[1])
        said, _ = self.cad.turn('GOI cad_info\nGOI cad_read_objects')
        self.assertIn('trong 1:', said[1])

    def test_6_new_talk_and_back(self):
        self.max.call('new_chat')
        self.max.wait(lambda: self.max.last('state')['log'] == [])
        self.max.turn('đoạn mới mở ở 3ds Max')
        self.shows(self.cad, 'đoạn mới mở ở 3ds Max')
        self.shows(self.su, 'đoạn mới mở ở 3ds Max')


if __name__ == '__main__':
    unittest.main(verbosity=2)
