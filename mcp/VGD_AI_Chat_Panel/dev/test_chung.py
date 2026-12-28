"""Bong bóng chung, SketchUp, 3ds Max và AutoCAD cùng mở. Phần chat và đường nối của cả ba bên là thật; ba phần mềm và Claude Code là giả.

Linux:   python3 dev/test_chung.py <Test.exe của phần nối AutoCAD, dựng bằng mcs>
Windows: python dev/test_chung.py [<thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>]   (test_windows.py gọi). Không có hai số này thì chạy từ mã nguồn, bỏ phần AutoCAD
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
GIVEN = sys.argv[1:]
del sys.argv[1:]
INSTALLED = GIVEN[0] if kg.WINDOWS and GIVEN else None
CAD = bool(GIVEN)
ACAD = int(GIVEN[1]) if INSTALLED else 11
DATA = kg.place(INSTALLED)
kg.prepare(DATA)
if not INSTALLED:
    kg.pretend_installed(DATA)
if CAD and not INSTALLED:
    os.makedirs(os.path.join(DATA, 'VGD_AutoCAD_MCP'))
    os.environ['VGD_TEST_CAD'] = 'mono "%s" python3 "%s" khung' % (os.path.abspath(GIVEN[0]), kg.repo / 'mcp/VGD_AutoCAD_MCP')
    open(os.path.join(DATA, 'VGD_AutoCAD_MCP', 'VGD_AutoCAD_MCP.exe'), 'w').close()
import fake_max  # noqa: E402

RT = fake_max.install()
from vgd_max_mcp import peer, scene, ve  # noqa: E402

if not INSTALLED:
    peer.panel = lambda *_: True


def goi(tool, **args):
    return 'GOI %s %s' % (tool, json.dumps(args))


BOX = goi('max_build', viec='x', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}])
LINE = goi('cad_draw', hinh=[{'loai': 'line', 'diem': [[0, 0], [100, 0]]}])


def group(name):
    return goi('run_ruby', code="m = Sketchup.active_model; m.start_operation('x', true); m.entities.add_item('%s'); m.commit_operation" % name)


class SketchUp(kg.Khung):
    """Nói chuyện với sketchup_gia.rb: khung chat riêng của nó, và model."""

    def __init__(self, file, pump):
        self.pump, self.events, self.over = pump, [], False
        self.process = subprocess.Popen(['ruby', str(kg.here / 'sketchup_gia.rb'), file] + ([] if INSTALLED else ['moi']), stdin=subprocess.PIPE, stdout=subprocess.PIPE)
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


class Shared(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.max = ve.PanelLink(scene.Tools())
        cls.folder = os.path.join(DATA, 'du_an').replace('\\', '/')
        os.makedirs(cls.folder, exist_ok=True)
        cls.skp = cls.folder + '/tu_bep.skp'
        open(cls.skp, 'w').close()
        cls.su = SketchUp(cls.skp, cls.max.tick)
        cls.khung = kg.Khung(kg.command(INSTALLED), cls.max.tick)
        for side in (cls.su, cls.khung):
            side.wait(lambda: side.last('setup') and side.last('setup')['state'] == 'ready')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.su.close()
        cls.max.shutdown()
        kg.clean(DATA, INSTALLED)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def programs(self):
        found = self.khung.last('programs')
        return {row['id']: row for row in found['list']} if found else {}

    def boxes(self):
        return len(list(RT.objects))

    def groups(self):
        return self.su.order('mon')

    def lines(self):
        """Số đường trong bản vẽ AutoCAD, hỏi qua chính bong bóng."""
        said, _ = self.khung.turn('GOI cad_read_objects')
        return 0 if 'Không có đối tượng' in said[0] else int(said[0].split(' trong ')[1].split(':')[0])

    def log(self, at):
        log = self.khung.last('state')['log']
        return log[at]['text'] if len(log) >= (-at if at < 0 else at + 1) else ''

    def test_01_page(self):
        k = self.khung
        self.assertIn('window.sketchup = new Proxy', k.page)
        self.assertEqual(k.last('state')['app'], 'chung')
        self.assertNotIn('outside', [e['type'] for e in k.events])
        self.assertEqual(k.ask('GET', '/?k=sai')[0], 401)
        self.assertEqual(k.ask('GET', '/')[0], 401)
        self.assertEqual(k.ask('POST', '/goi', {'ten': 'ready'}, {'X-VGD': 'sai'})[0], 401)
        self.assertEqual(k.ask('POST', '/goi', {'ten': 'ready'}, {'Origin': 'http://evil.example'})[0], 403)
        self.assertEqual(k.ask('GET', '/files.js')[0], 200)
        for bad in ('/../store.rb', '/..%2fstore.rb', '/khong-co.js'):
            self.assertEqual(k.ask('GET', bad)[0], 404)

    def test_02_programs(self):
        """Ghi rõ phần mềm nào đang mở file nào; báo cho cửa sổ biết còn phần mềm mở."""
        self.khung.wait(lambda: self.programs().get('su', {}).get('file') == 'tu_bep.skp')
        self.khung.wait(lambda: self.programs()['max']['file'] == 'cảnh chưa lưu')
        RT.maxFilePath, RT.maxFileName = self.folder + '/', 'phong khach.max'
        self.khung.wait(lambda: self.programs()['max']['file'] == 'phong khach.max')
        # Đèn vàng: file nào còn thay đổi chưa lưu
        before, RT.dirty = RT.dirty, True
        self.khung.wait(lambda: self.programs()['max']['unsaved'] == ['phong khach.max'])
        RT.dirty = False
        self.khung.wait(lambda: self.programs()['max']['unsaved'] == [])
        RT.dirty = before
        if CAD:
            self.khung.wait(lambda: self.programs()['cad']['state'] != 'dong')
        count = 3 if CAD else 2
        self.khung.wait(lambda: 'PHANMEM %d' % count in self.khung.lines)

    def test_03_first_turn(self):
        self.mode('acceptEdits')
        said, asked = self.khung.turn('xem hết\nGOI DANH_SACH\nGOI model_info\nGOI max_scene_info' + ('\nGOI cad_info' if CAD else '') + '\nGOI windows')
        tools = said[0].split()[2:]
        for name in ['model_info', 'build', 'run_ruby', 'su_read_more', 'max_build', 'user_file', 'windows'] + (['cad_draw'] if CAD else []):
            self.assertIn(name, tools)
        self.assertEqual(len(tools), len(set(tools)))
        self.assertNotIn('cad_windows', tools)
        self.assertTrue(all(' OK' in line for line in said[1:-1]), said)
        self.assertIn('SketchUp đang mở: tu_bep.skp', said[1])
        self.assertIn('đang mở: phong khach.max', said[2])
        self.assertIn('Đang mở %d cửa sổ' % (3 if CAD else 2), said[-2])
        self.assertNotIn('huong_dan', ''.join(said))
        self.assertEqual(asked, [])
        got = kg.heard(DATA)[-1]
        self.assertIn('bong bóng nổi trên màn hình', got['guide'])
        self.assertIn('thì hỏi một câu ngắn', got['guide'])
        self.assertNotIn('{{', got['guide'])
        self.assertIn('[Nhắn ở bong bóng chung. SketchUp: %s đang chọn 0 đối tượng; 3ds Max: %s/phong khach.max; AutoCAD: ' % (self.skp, self.folder), got['text'])
        steps = [e['text'] for e in self.khung.every('message') if e['role'] == 'steps']
        self.assertIn('SketchUp (tu_bep.skp): đang xem model', ''.join(steps))
        self.assertIn('3ds Max (phong khach.max)', ''.join(steps))

    def test_04_across(self):
        """Một tin làm ở cả ba phần mềm, không phải bật công tắc nào."""
        before = self.boxes()
        said, asked = self.khung.turn('\n'.join(['làm cả ba', group('Tủ'), BOX] + ([LINE] if CAD else [])))
        self.assertEqual((self.groups(), self.boxes(), asked), (['Tủ'], before + 1, []), said)
        if CAD:
            self.assertIn('Đã vẽ 1 hình', said[2])

    def test_05_asking(self):
        """Câu hỏi của cả ba phần mềm hiện trong bong bóng, ghi rõ phần mềm và file."""
        self.mode('default')
        job = '\n'.join(['thử', group('Kệ'), BOX] + ([LINE] if CAD else []))
        before = self.boxes()
        said, asked = self.khung.turn(job, answer=False)
        self.assertEqual([(q['place']['app'], q['place']['file']) for q in asked[:2]], [('SketchUp', 'tu_bep.skp'), ('3ds Max', 'phong khach.max')])
        self.assertEqual([q['title'] for q in asked[:2]], ['Cho phép vẽ hoặc sửa model?', 'Cho phép sửa trong 3ds Max?'])
        self.assertEqual(len(asked), 3 if CAD else 2)
        self.assertTrue(all('LOI' in line for line in said[:-1]), said)
        self.assertEqual((self.groups(), self.boxes()), (['Tủ'], before))
        self.assertIn('HIEN', self.khung.lines)
        said, asked = self.khung.turn(job, answer=True)
        self.assertEqual((self.groups(), self.boxes(), len(asked)), (['Tủ', 'Kệ'], before + 1, 3 if CAD else 2), said)
        self.mode('plan')
        said, asked = self.khung.turn(job)
        self.assertEqual((asked, self.groups(), self.boxes()), ([], ['Tủ', 'Kệ'], before + 1), said)
        self.mode('acceptEdits')

    def test_06_for_this_turn(self):
        """Cho phép hết lượt ở SketchUp thì không tính cho 3ds Max."""
        self.mode('default')
        start, seen = len(self.khung.events), []
        self.khung.send('\n'.join(['x', group('B1'), group('B2'), BOX]))

        def over():
            for event in self.khung.events[start:]:
                if event['type'] == 'question' and event['id'] not in [q['id'] for q in seen]:
                    seen.append(event)
                    self.khung.call('answer', event['id'], True, True)
            running = [e['value'] for e in self.khung.events[start:] if e['type'] == 'running']
            return True in running and running[-1] is False
        self.khung.wait(over, 40)
        self.assertEqual([q['place']['app'] for q in seen], ['SketchUp', '3ds Max'])
        self.assertEqual(self.groups()[-2:], ['B1', 'B2'])
        self.mode('acceptEdits')

    def test_07_undo_turn(self):
        """Một nút lùi phần bot làm ở mọi phần mềm."""
        lines = self.lines() if CAD else 0
        before = self.groups(), self.boxes()
        self.khung.turn('\n'.join(['x', group('C1'), group('C2'), BOX, BOX] + ([LINE] if CAD else [])))
        self.assertEqual((len(self.groups()), self.boxes()), (len(before[0]) + 2, before[1] + 2))
        self.khung.wait(lambda: self.khung.last('undo')['ready'])
        self.khung.call('undo_turn')
        self.khung.wait(lambda: 'Đã hoàn tác cả lượt vừa rồi' in self.khung.last('message')['text'])
        self.assertIn('SketchUp 2 bước', self.khung.last('message')['text'])
        self.assertIn('3ds Max 2 bước', self.khung.last('message')['text'])
        self.assertEqual((self.groups(), self.boxes()), before)
        if CAD:
            self.assertEqual(self.lines(), lines)
        self.khung.turn(BOX)
        list(RT.objects)[-1].name = 'người dùng đổi'
        self.khung.call('undo_turn')
        self.khung.wait(lambda: 'Chưa lùi được' in self.khung.last('message')['text'])
        self.assertEqual(self.boxes(), before[1] + 1)

    def test_08_user_edits(self):
        self.khung.turn(group('D'))
        later = time.time() + 1  # SketchUp ghi nhớ model ngay sau khi lượt xong
        self.khung.wait(lambda: time.time() > later)
        self.su.order('them', 'tự vẽ')
        said, _ = self.khung.turn('GOI model_info')
        self.assertIn('OK', said[0])
        self.assertIn('Người dùng vừa tự sửa: thêm', said[0])

    def test_09_files(self):
        old = self.folder + '/cu.fbx'
        with open(old, 'w') as f:
            f.write('x')
        code = goi('max_run_maxscript', code='deleteFile "%s"' % old, xoa=[old])
        ruby = goi('run_ruby', code='File.delete("%s")' % old, xoa=[old])
        for level in ('acceptEdits', 'auto'):
            self.mode(level)
            said, asked = self.khung.turn(code + '\n' + ruby, answer=False)
            self.assertEqual([(q['title'], q['files'], q['permanent']) for q in asked], [('Cho phép xoá, đổi tên hoặc chép file?', [old], True)] * 2, level)
            self.assertIn('LOI', said[0])
        self.mode('acceptEdits')
        said, asked = self.khung.turn('xoá file %s đi\n%s' % (old, ruby))
        self.assertEqual((asked, os.path.exists(old)), ([], False), said)
        self.assertIn('theo tin nhắn vừa gửi', ' '.join(said))
        lost = goi('max_run_maxscript', code='deleteFile "%s"; deleteFile "C:/khac/quan_trong.dwg"' % old, xoa=[old])
        said, asked = self.khung.turn('xoá file %s đi\n%s' % (old, lost), answer=False)
        self.assertEqual(len(asked), 1, 'có đường dẫn chưa khai thì phải hỏi, dù tin nhắn có nhờ')

    def test_10_two_windows(self):
        """Hai cửa sổ SketchUp: chưa chọn rõ thì không làm, bot phải chọn đúng file."""
        name = self.folder + '/phong_ngu.skp'
        open(name, 'w').close()
        other = SketchUp(name, self.max.tick)
        try:
            self.khung.wait(lambda: self.programs()['su']['count'] == 2)
            said, _ = self.khung.turn(group('E'))
            self.assertIn('Gọi windows với chon', said[0])
            self.assertIn('hỏi họ', said[0])
            self.assertEqual(other.order('mon'), [])
            said, _ = self.khung.turn('\n'.join([goi('windows', chon='phong_ngu'), group('E'), 'GOI model_info', group('E')]))
            self.assertIn('Đã chọn cửa sổ SketchUp đang mở phong_ngu.skp', said[0])
            self.assertIn('Gọi model_info', said[1], 'qua cửa sổ khác thì phải xem model đã')
            self.assertEqual((other.order('mon'), 'E' in self.groups()), (['E'], False), said)
            said, _ = self.khung.turn(goi('windows', chon='khong co'))
            self.assertIn('Chưa chọn được', said[0])
        finally:
            other.close()
        self.khung.wait(lambda: self.programs()['su']['count'] == 1)
        said, _ = self.khung.turn('GOI model_info')
        self.assertIn('tu_bep.skp', said[0])

    def test_11_one_talk(self):
        """Khung chat riêng của SketchUp và bong bóng nối tiếp nhau được, mỗi lúc một bên chạy."""
        self.khung.turn('nói ở bong bóng')
        self.su.wait(lambda: self.su.last('apps')['offer'])
        self.su.call('join')
        self.su.wait(lambda: any('nói ở bong bóng' in m['text'] for m in self.su.last('state')['log']))
        self.su.turn('nói tiếp trong SketchUp')
        self.khung.wait(lambda: self.log(-2) == 'nói tiếp trong SketchUp')
        got = kg.heard(DATA)[-2:]
        self.assertEqual((got[0]['session'], got[1]['resumed']), (got[1]['session'], True), 'phải là một cuộc trò chuyện')
        self.khung.send('CHO 60')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.su.wait(lambda: self.su.last('apps')['busy'] and self.su.last('apps')['busy']['name'] == 'bong bóng chung')
        count = len(kg.heard(DATA))
        self.su.send('chen ngang')
        time.sleep(0.5)
        self.assertFalse([g for g in kg.heard(DATA)[count:] if 'chen ngang' in g['text']])
        self.su.call('apps_stop')
        self.khung.wait(lambda: self.khung.last('running')['value'] is False)
        self.assertEqual(self.khung.last('message')['text'], 'Đã dừng theo lời nhờ từ khung chat trong SketchUp.')

    def test_12_new_talk(self):
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        said, _ = self.khung.turn(group('F') + '\n' + BOX + ('\n' + LINE if CAD else ''))
        self.assertIn('Gọi model_info', said[0])
        self.assertIn('Gọi scene_info', said[1])
        if CAD:
            self.assertIn('Gọi cad_info trước', said[2])
        old = self.khung.last('state')['old']
        self.assertTrue(any(row['title'].startswith('xem hết') for row in old), old)

    def test_12b_notes(self):
        """Ghi chú lên khung nhìn: cả ba phần mềm chụp được, biết món dưới chỗ chấm, bot làm xong số nào báo số đó."""
        RT.nodes.clear()
        RT.Box(400, 400, 100, fake_max.Point3(0, 0, 0)).name = 'Bục gỗ'
        found = {}
        for app, spot in (('su', (0.1, 0.5)), ('max', (0.2, 0.5))) + ((('cad', (0.0, 1.0)),) if CAD else ()):
            window = self.programs()[app]['windows'][0]
            before = len(self.khung.every('note_view'))
            self.khung.call('note_view', app, window['pid'])
            self.khung.wait(lambda: len(self.khung.every('note_view')) > before)
            shot = self.khung.last('note_view')
            self.assertNotIn('error', shot, app)
            self.assertTrue(shot['src'].startswith('data:image/') and window['name'] in shot['ten'], shot['ten'])
            if app == 'cad' and INSTALLED:
                # Cửa sổ AutoCAD giả không có khung vẽ đúng cỡ nên chỉ có ảnh
                found[app] = (shot, {'cho': '', 'tai': ''})
                continue
            before = len(self.khung.every('note_spot'))
            self.khung.call('note_spot', shot['id'], 7, *spot)
            self.khung.wait(lambda: len(self.khung.every('note_spot')) > before)
            found[app] = (shot, self.khung.last('note_spot'))
        self.assertEqual((found['su'][1]['cho'], found['max'][1]['cho']), ('Tủ dưới', 'Bục gỗ'))
        self.assertIn('chỗ chấm 254, 635, 0 mm', found['su'][1]['tai'])
        if CAD:
            self.assertIn('toạ độ 0, 0' if not INSTALLED else '', found['cad'][1]['tai'])
        self.khung.call('note_view', 'su', 1)
        self.khung.wait(lambda: self.khung.last('note_view').get('error') == 'Cửa sổ đó vừa đóng.')
        shots = [found[app][0] for app in found]
        notes = [{'nguon': shot['ten'], 'app': app, 'pins': [{'x': 0.5, 'y': 0.5, 'chu': 'sửa chỗ ni ở ' + app, 'cho': spot['cho'], 'tai': spot['tai']}]} for app, (shot, spot) in found.items()]
        images = [shot['src'] for shot in shots]
        self.khung.turn('làm theo ghi chú\n' + goi('note_done', so=2, xong=True, tra_loi='Đã sửa bục'), None, images, notes, images)
        heard = kg.heard(DATA)[-1]['text']
        for line in ('Ghi chú 1: sửa chỗ ni ở su | SketchUp, món Tủ dưới', 'Ghi chú 2: sửa chỗ ni ở max | 3ds Max, món Bục gỗ'):
            self.assertIn(line, heard)
        state = self.khung.last('note_state')
        self.assertEqual((state['n'], state['xong'], state['dap']), (2, True, 'Đã sửa bục'))
        sent = next(e for e in reversed(self.khung.events) if e['type'] == 'message' and e.get('gc'))
        self.assertEqual((state['gc'], len(sent['gui']), sent['loi'].split('\n')[0]), (sent['gc'], len(found), 'làm theo ghi chú'))

    def test_12c_teach(self):
        """Dạy bot trong bong bóng chung: đề xuất không chặn lượt, lưu rồi tin sau mới có; file .md xem trước rồi mới thêm."""
        self.khung.turn('xong tủ\n' + goi('suggest_experience', noi_dung='Tủ âm tường trừ 20 mm mỗi bên', viec='Tủ áo'), None)
        notes = self.khung.last('notes')
        self.assertEqual(([n['text'] for n in notes['offers']], notes['list']), (['Tủ âm tường trừ 20 mm mỗi bên'], []))
        self.khung.turn('tiếp', None)
        self.assertNotIn('<kinh_nghiem>', kg.heard(DATA)[-1]['text'])
        self.khung.call('offer_take', notes['offers'][0]['id'], notes['offers'][0]['text'], 'Tủ áo')
        self.khung.wait(lambda: self.khung.last('notes')['list'])
        self.khung.call('teach', 'rules', [['của tôi.md', '# Của tôi\n- Ván 18 mm\n- Gọi tôi là anh']])
        self.khung.wait(lambda: self.khung.last('taught'))
        self.khung.call('teach_add', 'rules', [[0, ''], [1, '']])
        self.khung.wait(lambda: self.khung.last('taught_done'))
        self.khung.call('teach', 'skills', [['Tủ bếp.md', '# Tủ bếp\n> Dùng khi: dựng tủ bếp\n\nHông trước']])
        self.khung.wait(lambda: self.khung.last('taught')['kind'] == 'skills')
        self.khung.call('teach_add', 'skills', [[0, '']])
        self.khung.wait(lambda: self.khung.last('skills') and [s['name'] for s in self.khung.last('skills')['list']] == ['tu-bep'])
        self.khung.turn('dựng tủ', None)
        heard = kg.heard(DATA)[-1]
        for line in ('- [Tủ áo] Tủ âm tường trừ 20 mm mỗi bên', '1. Ván 18 mm\n2. Gọi tôi là anh'):
            self.assertIn(line, heard['text'])
        self.assertNotIn('Quy chuẩn chung VGD', heard['guide'])
        self.assertTrue(os.path.isfile(os.path.join(DATA, 'VGD_AI_Chat', 'skills', 'skills', 'tu-bep', 'SKILL.md')))
        self.khung.call('skill_delete', 'tu-bep')
        for rule in self.khung.last('rules')['list']:
            self.khung.call('rule_delete', rule['id'])

    def test_13_stop_and_theme(self):
        self.khung.send('CHO 30')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.khung.call('stop')
        self.khung.wait(lambda: self.khung.last('message')['text'] == 'Đã dừng.')
        self.assertEqual([n for n in os.listdir(os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay')) if n.endswith('.json')], [])
        self.khung.call('theme', 'dark')

        def kept():
            with open(os.path.join(DATA, 'VGD_AI_Chat', 'settings.json'), encoding='utf-8') as f:
                return json.load(f).get('giao_dien')
        self.khung.wait(lambda: kept() == 'dark')

    def test_98_closing(self):
        """Phần mềm đóng thì bong bóng biết, không gửi việc đi đâu nữa."""
        self.su.close()
        self.max.shutdown()
        self.khung.wait(lambda: self.programs()['su']['state'] == self.programs()['max']['state'] == 'dong')
        said, _ = self.khung.turn('GOI DANH_SACH\nGOI model_info')
        self.assertNotIn('model_info', said[0])
        self.assertIn('chưa mở', said[1])
        self.assertIn('SketchUp: chưa mở; 3ds Max: chưa mở', kg.heard(DATA)[-1]['text'])
        self.khung.wait(lambda: self.khung.lines[-1] == 'PHANMEM %d' % (1 if CAD else 0))

    def test_99_quit(self):
        """Bấm tắt hẳn bong bóng lúc đang làm dở: báo cho cửa sổ đóng, việc đang làm dừng theo."""
        self.khung.send('CHO 30')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.khung.call('quit_bubble')
        self.khung.wait(lambda: self.khung.lines[-1] == 'TAT')
        self.khung.close()
        self.assertEqual(self.khung.process.returncode, 0)
        self.assertFalse(os.path.exists(os.path.join(DATA, 'VGD_AI_Chat', 'run_%d' % self.khung.process.pid)))
        log = os.path.join(DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertFalse(os.path.exists(log), os.path.exists(log) and open(log, encoding='utf-8').read()[:2000])


if __name__ == '__main__':
    unittest.main(verbosity=2)
