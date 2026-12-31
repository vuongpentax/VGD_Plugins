"""Bong bóng chung, SketchUp, 3ds Max và AutoCAD cùng mở. Phần chat và đường nối của cả ba bên là thật; ba phần mềm và Claude Code là giả.

Linux:   python3 dev/test_chung.py <Test.exe của phần nối AutoCAD, dựng bằng mcs>
Windows: python dev/test_chung.py [<thư mục đã cài> <số tiến trình của cửa sổ AutoCAD giả>]   (test_windows.py gọi). Không có hai số này thì chạy từ mã nguồn, bỏ phần AutoCAD
VGD_TEST_CRAFT: có thì thử thêm với mười app Craft thật. Linux: thư mục chứa <app>-cli của từng app. Windows: ghi gì cũng được, các app đã cài trên máy
"""
import hashlib
import json
import os
import queue
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import urllib.request
import wave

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
CRAFT = os.environ.get('VGD_TEST_CRAFT')
KITS = ('cadcraft', 'deckcraft', 'filmcraft', 'lightcraft', 'photocraft', 'soundcraft', 'vectorcraft', 'wordcraft')
if CRAFT and not kg.WINDOWS:
    for name in ('GridCraft', 'PdfCraft', 'CADCraft', 'DeckCraft', 'FilmCraft', 'LightCraft', 'PhotoCraft', 'SoundCraft', 'VectorCraft', 'WordCraft'):
        home = os.path.join(DATA, 'Programs', 'ArtCraft', name)
        os.makedirs(home)
        os.symlink(os.path.join(CRAFT, name.lower() + '-cli'), os.path.join(home, name.lower() + '-cli.exe'))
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


class SketchUp:
    """Nói chuyện với sketchup_gia.rb: model của nó, và người dùng bấm trong SketchUp."""

    def __init__(self, file, pump):
        self.pump = pump
        self.process = subprocess.Popen(['ruby', str(kg.here / 'sketchup_gia.rb'), file] + ([] if INSTALLED else ['moi']), stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.answers = queue.Queue()
        threading.Thread(target=self._read, daemon=True).start()
        self.pid = self.answers.get(timeout=30)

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

    def close(self):
        if self.process.poll() is None:
            self.order('tat')
            self.process.stdin.close()
            self.process.wait(15)


def keep_chat(data, name, chat):
    """Một đoạn chat có sẵn trên máy, do khung chat riêng trong SketchUp của các bản trước để lại."""
    folder = os.path.join(data, 'VGD_AI_Chat', 'chats')
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, name + '.json'), 'w', encoding='utf-8') as f:
        json.dump(chat, f, ensure_ascii=False)


def of_file(path):
    return hashlib.md5(path.lower().encode('utf-8')).hexdigest()


def talk(*texts):
    return [{'role': role, 'text': text} for role, text in zip(['user', 'assistant'] * 9, texts)]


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
        cls.khung.wait(lambda: cls.khung.last('setup') and cls.khung.last('setup')['state'] == 'ready')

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

    def test_11b_pins(self):
        """Comment ghim trên model: bấm trong SketchUp, gõ và quản lý ở bong bóng."""
        self.khung.wait(lambda: self.khung.last('pins') and self.khung.last('pins')['file'] == 'tu_bep.skp')
        self.khung.call('pins_open', True)
        self.khung.wait(lambda: self.khung.last('pins')['tool'])
        self.assertTrue(self.su.order('cong_cu'))
        up = self.khung.lines.count('LEN')
        self.su.order('cham', 'Cánh trái')
        self.khung.wait(lambda: (self.khung.last('pins')['draft'] or {}).get('place') == 'Cánh trái')
        self.khung.wait(lambda: self.khung.lines.count('LEN') == up + 1)
        self.khung.call('pin_add', 'dày 18')
        row = self.khung.wait(lambda: self.khung.last('pins')['list'])[0]
        self.assertEqual((row['text'], row['mine'], self.su.order('comment')), ('dày 18', True, [['dày 18', False]]))
        self.khung.wait(lambda: self.khung.last('pins')['waiting'] == 1)
        self.su.order('bam', 0)
        self.khung.wait(lambda: self.khung.last('pin_focus') and self.khung.last('pin_focus')['uid'] == row['uid'])
        self.khung.turn('GOI model_info')
        self.assertIn('1 comment chưa xong', kg.heard(DATA)[-1]['text'])
        said, _ = self.khung.turn('GOI read_pins')
        self.assertIn('dày 18', said[0])
        self.khung.call('pin_done', row['uid'], True)
        self.khung.wait(lambda: self.su.order('comment') == [['dày 18', True]])
        self.khung.call('pins_open', False)
        self.khung.wait(lambda: not self.su.order('cong_cu'))
        self.khung.wait(lambda: self.khung.last('pins')['waiting'] == 0)

    def outside(self, name, **args):
        """Claude bên ngoài gọi vào SketchUp. Trả về danh sách sẽ có câu trả lời."""
        with open(os.path.join(DATA, 'VGD_AI_Chat', 'settings.json'), encoding='utf-8') as f:
            saved = json.load(f)['outside']
        body = json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': 'tools/call', 'params': {'name': name, 'arguments': args}}).encode()
        request = urllib.request.Request('http://127.0.0.1:%d/mcp' % saved['port'], body, {'Authorization': 'Bearer ' + saved['key'], 'Content-Type': 'application/json', 'Mcp-Session-Id': 'ngoai'})
        got = []
        threading.Thread(target=lambda: got.append(urllib.request.build_opener(urllib.request.ProxyHandler({})).open(request, timeout=40).read().decode('utf-8')), daemon=True).start()
        return got

    def test_11c_outside(self):
        """Claude bên ngoài: bật ở bong bóng, câu hỏi hiện ở bong bóng, hoàn tác ở bong bóng."""
        self.khung.call('outside', True)
        self.khung.wait(lambda: self.khung.last('outside') and self.khung.last('outside')['open'] and not self.khung.last('outside')['on'])
        self.khung.call('outside_on', True)
        self.khung.wait(lambda: self.khung.last('outside')['where'] == 'here')
        self.assertEqual(self.khung.last('outside')['file'], 'tu_bep.skp')
        self.khung.call('outside_copy')
        self.assertIn('claude mcp add-json', self.khung.wait(lambda: self.khung.last('copy'))['text'])
        self.khung.call('outside', False)
        got = self.outside('model_info')
        self.khung.wait(lambda: got)
        before, shown = self.groups(), self.khung.lines.count('HIEN')
        code = "m = Sketchup.active_model; m.start_operation('x', true); m.entities.add_item('Ngoài'); m.commit_operation"
        got = self.outside('run_ruby', code=code)
        ask = self.khung.wait(lambda: self.khung.last('outside')['asks'])[0]
        self.khung.wait(lambda: self.khung.lines.count('HIEN') > shown)
        self.assertEqual((ask['model'], self.groups()), ('tu_bep.skp', before))
        self.khung.call('outside_answer', ask['id'], True, False)
        self.khung.wait(lambda: got)
        self.assertEqual(self.groups(), before + ['Ngoài'], got)
        self.khung.wait(lambda: self.khung.last('outside')['asks'] == [])
        self.khung.call('outside', True)
        self.khung.wait(lambda: self.khung.last('outside')['undo'])
        self.khung.call('outside_undo')
        self.khung.wait(lambda: self.groups() == before)
        self.khung.call('outside_on', False)
        self.khung.wait(lambda: not self.khung.last('outside')['on'])
        self.khung.call('outside', False)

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

    def test_12d_craft_none(self):
        """Máy không có app Craft thì không có nút, bot không nghe nhắc tới."""
        if CRAFT:
            self.skipTest('máy này có app Craft')
        self.khung.call('craft')
        self.khung.wait(lambda: self.khung.last('craft'))
        self.assertEqual(self.khung.last('craft')['list'], [])
        self.khung.call('craft_on', 'grid', True)
        said, _ = self.khung.turn('GOI DANH_SACH')
        self.assertNotIn('grid_open', said[0])
        self.assertNotIn('App Craft', kg.heard(DATA)[-1]['text'])

    def setting(self, **values):
        file = os.path.join(DATA, 'VGD_AI_Chat', 'settings.json')
        with open(file, encoding='utf-8') as f:
            kept = json.load(f)
        with open(file, 'w', encoding='utf-8') as f:
            json.dump({**kept, **values}, f)

    @unittest.skipUnless(CRAFT, 'chưa có app Craft thật')
    def test_12e_craft(self):
        """GridCraft, PdfCraft thật: tắt sẵn, bật từng app, chỉ đụng thư mục đã chọn, lưu đè thì hỏi và cất bản cũ."""
        k = self.khung
        room = kg.here.parent / 'outputs' / ('Hồ sơ thử %d' % os.getpid())
        room.mkdir(parents=True)
        outside = room.parent / ('ngoai_%d.csv' % os.getpid())
        outside.write_text('bi mat,1', encoding='utf-8')
        folder = str(room).replace('\\', '/')
        two = lambda: k.last('craft')['list'][:2]
        try:
            self.mode('acceptEdits')
            k.call('craft')
            k.wait(lambda: k.last('craft') and k.last('craft')['list'])
            self.assertEqual([(a['id'], a['on']) for a in k.last('craft')['list']], [(name, False) for name in ('grid', 'pdf', *KITS)])
            said, _ = k.turn('GOI DANH_SACH')
            self.assertNotIn('grid_', said[0])
            self.assertIn('nhưng đang tắt: GridCraft, PdfCraft', kg.heard(DATA)[-1]['text'])
            # Thư mục sai thì bật cũng chưa dùng được
            self.setting(thu_muc_craft=os.path.dirname(DATA) if not INSTALLED else os.environ['USERPROFILE'], noi={'grid': True})
            k.call('craft')
            k.wait(lambda: 'chọn thư mục con' in str(k.last('craft')['list'][0]['problem']) or 'thư mục của' in str(k.last('craft')['list'][0]['problem']))
            self.setting(thu_muc_craft=folder, noi={})
            k.call('craft_on', 'grid', True)
            k.wait(lambda: [a['on'] and not a['problem'] for a in two()] == [True, False])
            said, asked = k.turn('\n'.join([
                'lập bảng', 'GOI DANH_SACH', goi('grid_open'),
                goi('grid_write', vung='A1', hang=[['Phòng', 'Dài', 'Rộng', 'Diện tích'], ['Khách', '5200', '3800', '=B2*C2/1000000'], ['Ngủ', '4000', '3500', '=B3*C3/1000000']]),
                goi('grid_write', vung='F1', hang=[['01.02']], chu=True), goi('grid_format', vung='A1:D1', dam=True, mau_nen='#DDDDDD', vien='all'),
                goi('grid_commands', tim='sort'), goi('grid_command', lenh='data.sort', tham_so=json.dumps({'range': 'A1:D3', 'header': True, 'keys': [{'column': 'B'}]})),
                goi('grid_read'), goi('grid_save'), goi('grid_save', duong_dan='Bảng khối lượng.xlsx'), goi('grid_save', duong_dan='bang.pdf'),
                goi('grid_write', vung='A5', hang=[['thêm']]), goi('grid_save')]))
            self.assertIn('grid_write', said[0])
            self.assertNotIn('pdf_open', said[0])
            self.assertNotIn('craft_open', said[0])
            text = '\n'.join(said)
            self.assertIn('19.76', text)
            self.assertIn('"01.02"', text)
            self.assertIn('[["Phòng","Dài","Rộng","Diện tích",null,"01.02"],["Ngủ"', text)
            self.assertIn('"id":"data.sort"', text)
            self.assertIn('chưa lưu lần nào', text)
            self.assertIn('mất chữ tiếng Việt', text)
            self.assertEqual([p.name for p in room.iterdir()], ['Bảng khối lượng.xlsx'])
            # File bot vừa tạo trong lượt này thì lưu tiếp khỏi hỏi
            self.assertEqual(asked, [], said)
            self.assertIn('App Craft đang bật: GridCraft (công cụ grid_*), chỉ dùng file trong %s' % folder, kg.heard(DATA)[-1]['text'])
            self.assertIn('GridCraft: đang làm', ''.join(e['text'] for e in k.every('message') if e['role'] == 'steps'))

            # Lượt sau: lưu đè phải hỏi, từ chối thì file y nguyên; cho thì cất bản cũ
            book = room / 'Bảng khối lượng.xlsx'
            old = book.read_bytes()
            said, asked = k.turn('\n'.join(['sửa', goi('grid_write', vung='A6', hang=[['nữa']]), goi('grid_save')]), False)
            self.assertEqual(([q['title'] for q in asked], [q['place'] for q in asked]), (['Cho phép lưu đè lên file đang có?'], [{'app': 'GridCraft', 'file': 'Bảng khối lượng.xlsx'}]), said)
            self.assertIn('Bảng khối lượng.xlsx', asked[0]['files'][0])
            self.assertEqual(book.read_bytes(), old)
            said, asked = k.turn('sửa\n' + goi('grid_save', duong_dan=str(book)), True)
            self.assertEqual(len(asked), 1, said)
            self.assertNotEqual(book.read_bytes(), old)
            store = kg.Path(DATA) / 'VGD_AI_Chat/sao_luu/App Craft'
            self.assertEqual([p.read_bytes() == old for p in store.iterdir()], [True])
            self.assertIn('Bản cũ cất ở', '\n'.join(said))

            # Ngoài thư mục, lệnh cấm: từ chối ngay, không hỏi
            said, asked = k.turn('\n'.join([
                'thử', goi('grid_open', duong_dan=str(outside)), goi('grid_open', duong_dan='../' + outside.name), goi('grid_save', duong_dan='../ra.xlsx'),
                goi('grid_command', lenh='insert.picture', tham_so=json.dumps({'path': str(outside)})), goi('grid_command', lenh='data.fromTextCsv', tham_so=json.dumps({'path': '../' + outside.name})),
                goi('grid_command', lenh='file.save', tham_so=json.dumps({'path': str(outside)})), goi('grid_command', lenh='macro.run', tham_so='{"name":"a"}'),
                goi('grid_command', lenh='python.set', tham_so='{"code":"1"}'), goi('grid_command', lenh='home.bold', tham_so=json.dumps({'path': str(outside)})), goi('grid_save', duong_dan='a.exe'),
                goi('grid_save', duong_dan='b.xlsx:an.xlsx'), 'GOI pdf_open {"duong_dan": "a.pdf"}']))
            self.assertEqual(asked, [])
            self.assertEqual('\n'.join(said).count('nằm ngoài'), 5, said)
            self.assertNotIn('bi mat', '\n'.join(said))
            self.assertEqual(outside.read_text(encoding='utf-8'), 'bi mat,1')
            self.assertFalse((room.parent / 'ra.xlsx').exists())
            self.assertEqual([p.name for p in room.iterdir()], [book.name])

            # PDF: tạo từ ảnh, gộp, tách, xoay, xem, lưu
            from PIL import Image
            for name in ('a.png', 'b.png'):
                Image.new('RGB', (300, 200), 'white').save(room / name)
            k.call('craft_on', 'pdf', True)
            k.wait(lambda: all(a['on'] and not a['problem'] for a in two()))
            said, asked = k.turn('\n'.join([
                'làm pdf', goi('pdf_combine', cac_file=['a.png', 'b.png'], ra='Hồ sơ/Gộp.pdf'), goi('pdf_open', duong_dan='Hồ sơ/Gộp.pdf'), goi('pdf_tools', tim='rotate'), goi('pdf_tools', ten='page_rotate'),
                goi('pdf_run', ten='page_rotate', tham_so='{"doc": 1, "pages": [1], "degrees": 90}'), goi('pdf_view', doc=1, trang=1), goi('pdf_save', doc=1, duong_dan='Hồ sơ/Xoay.pdf'),
                goi('pdf_split', doc=1, moi=1, thu_muc='Tách'), goi('pdf_split', doc=1, moi=1, thu_muc='Tách'), goi('pdf_run', ten='doc_export_images', tham_so='{"doc": 1, "folder": "Ảnh", "dpi": 50}'),
                goi('pdf_run', ten='js_run', tham_so='{"doc": 1, "script": "1"}'), goi('pdf_run', ten='doc_print', tham_so='{"doc": 1}'), goi('pdf_run', ten='page_rotate', tham_so=json.dumps({'doc': 1, 'path': str(outside)})),
                goi('pdf_run', ten='page_insert_file', tham_so=json.dumps({'doc': 1, 'path': str(outside), 'at': 1})), goi('pdf_info', doc=1), goi('pdf_close', doc=1)]))
            text = '\n'.join(said)
            self.assertEqual(asked, [], said)
            self.assertEqual(sorted(p.relative_to(room).as_posix() for p in room.rglob('*') if p.is_file() and p.suffix != '.xlsx'),
                             ['Hồ sơ/Gộp.pdf', 'Hồ sơ/Xoay.pdf', 'Tách/Xoay-part1.pdf', 'Tách/Xoay-part2.pdf', 'a.png', 'b.png', 'Ảnh/Xoay_page_1.png', 'Ảnh/Xoay_page_2.png'], said)
            self.assertIn('đã có file. Đặt tên thư mục mới', text)
            self.assertEqual(text.count('không dùng được ở đây'), 2, said)
            said, asked = k.turn('gộp\n' + goi('pdf_combine', cac_file=['b.png', 'a.png'], ra='Hồ sơ/Gộp.pdf'), False)
            self.assertEqual([q['title'] for q in asked], ['Cho phép lưu đè lên file đang có?'], said)

            # Cấp Plan chỉ xem, Manual thì lần sửa nào cũng hỏi
            self.mode('plan')
            said, asked = k.turn('xem\n' + goi('grid_read', vung='A1') + '\n' + goi('grid_write', vung='A9', hang=[['x']]), True)
            self.assertIn('Đang ở cấp Plan: chỉ xem GridCraft', '\n'.join(said))
            self.assertEqual(asked, [])
            self.mode('default')
            said, asked = k.turn('ghi\n' + goi('grid_write', vung='A9', hang=[['x']]), True)
            self.assertEqual([q['title'] for q in asked], ['Cho phép sửa bảng tính trong GridCraft?'], said)
            for name in ('grid', 'pdf'):
                k.call('craft_on', name, False)
            k.wait(lambda: not any(a['on'] for a in k.last('craft')['list']))
        finally:
            self.setting(noi={}, thu_muc_craft='')
            kg.shutil.rmtree(room, ignore_errors=True)
            outside.unlink()

    @unittest.skipUnless(CRAFT, 'chưa có app Craft thật')
    def test_12f_kits(self):
        """Tám app Craft còn lại, đều là app thật: mở, sửa, xem, lưu, rào thư mục, lưu đè phải hỏi."""
        k = self.khung
        room = kg.here.parent / 'outputs' / ('Hồ sơ Craft %d' % os.getpid())
        room.mkdir(parents=True)
        outside = room.parent / ('ngoai_%d.png' % os.getpid())
        from PIL import Image
        Image.new('RGB', (320, 200), '#336699').save(outside)
        Image.new('RGB', (320, 200), '#336699').save(room / 'ảnh gốc.png')
        with wave.open(str(room / 'tiếng.wav'), 'wb') as sound:
            sound.setnchannels(1), sound.setsampwidth(2), sound.setframerate(48000)
            sound.writeframes(b'\x00\x10\x00\xf0' * 24000)

        def run(app, *steps):
            return goi('craft_run', app=app, cac_lenh=[{'lenh': name, 'tham_so': json.dumps(given)} for name, given in steps])

        def work(app, *lines, answer=None):
            said, asked = k.turn('\n'.join([app, *lines]), answer)
            for line in said:
                self.assertNotIn('Traceback', line)
            return '\n'.join(said), asked

        try:
            self.mode('acceptEdits')
            self.setting(thu_muc_craft=str(room).replace('\\', '/'), noi={name: True for name in KITS})
            k.call('craft')
            k.wait(lambda: sum(a['on'] and not a['problem'] for a in k.last('craft')['list']) == 8)
            text, _ = work('kể', 'GOI DANH_SACH')
            self.assertEqual(text.count('craft_'), 6, text)
            self.assertIn('WordCraft (công cụ craft_*, app wordcraft)', kg.heard(DATA)[-1]['text'])
            save = lambda app, *names: [goi('craft_save', app=app, duong_dan=name) for name in names]
            jobs = {
                'cadcraft': ([goi('craft_open', app='cadcraft'), run('cadcraft', ('layer.new', {'name': 'Tường', 'current': True}), ('style', {'name': 'VGD', 'font': 'Arial', 'current': True}), ('pline', {'points': [[0, 0], [4000, 0], [4000, 3000]], 'closed': True}),
                                                                   ('text', {'at': [500, 500], 'text': 'Phòng ngủ Đẹp', 'height': 200})), goi('craft_look', app='cadcraft'), goi('craft_view', app='cadcraft')], ['bản vẽ.dwg', 'bản vẽ.dxf', 'bản vẽ.pdf'], ['Tường']),
                'deckcraft': ([goi('craft_open', app='deckcraft'), run('deckcraft', ('slide.new', {'title': 'Phòng khách'}), ('insert.picture', {'path': 'ảnh gốc.png'})), goi('craft_look', app='deckcraft', so=1), goi('craft_view', app='deckcraft', so='1')], ['trình bày.pptx', 'trình bày.pdf'], ['Phòng khách']),
                'wordcraft': ([goi('craft_open', app='wordcraft'), run('wordcraft', ('text.insert', {'text': 'Hồ sơ thiết kế Đẹp'}), ('para.heading1', {})), run('wordcraft', ('insert_table', {'values': [['Tên', 'Số'], ['Cửa', '2']], 'header': True})),
                               goi('craft_look', app='wordcraft'), goi('craft_view', app='wordcraft', so='1')], ['hồ sơ.docx', 'hồ sơ.pdf'], ['Hồ sơ thiết kế Đẹp', 'Cửa']),
                'vectorcraft': ([goi('craft_open', app='vectorcraft', tham_so='{"width": 400, "height": 200}'), run('vectorcraft', ('shape.rectangle', {'x': 20, 'y': 20, 'width': 300, 'height': 80}), ('text.create', {'x': 40, 'y': 70, 'text': 'Bảng hiệu', 'size': 28})),
                                 goi('craft_look', app='vectorcraft', chi_tiet=True), goi('craft_view', app='vectorcraft')], ['bảng hiệu.svg', 'bảng hiệu.pdf', 'bảng hiệu.png'], ['Bảng hiệu']),
                'photocraft': ([goi('craft_open', app='photocraft', tham_so='{"width": 400, "height": 300}'), run('photocraft', ('doc_place', {'path': 'ảnh gốc.png'})), run('photocraft', ('type.create', {'x': 40, 'y': 150, 'text': 'Ảnh Đẹp', 'size': 40})),
                                goi('craft_look', app='photocraft'), goi('craft_view', app='photocraft')], ['ghép.psd', 'ghép.jpg'], ['Ảnh Đẹp']),
                'lightcraft': ([goi('craft_open', app='lightcraft', duong_dan='ảnh gốc.png'), run('lightcraft', ('develop.set', {'control': 'light.exposure', 'value': 0.8})), goi('craft_look', app='lightcraft'), goi('craft_view', app='lightcraft')], ['sáng.jpg', 'sáng.tif'], ['0.8']),
                'soundcraft': ([goi('craft_open', app='soundcraft', duong_dan='tiếng.wav'), run('soundcraft', ('track.new', {'kind': 'audio', 'name': 'Nhạc'})), goi('craft_look', app='soundcraft', chi_tiet=True)], ['âm.scraft', 'âm.flac'], ['Nhạc']),
                'filmcraft': ([goi('craft_open', app='filmcraft'), run('filmcraft', ('file.newSequence', {'name': 'Phim', 'width': 320, 'height': 200, 'fps': 25}), ('file.import', {'paths': ['ảnh gốc.png', 'tiếng.wav']})),
                               run('filmcraft', ('graphics.newText', {'text': 'Phim Đẹp', 'seconds': 1, 'size': 40})), goi('craft_look', app='filmcraft', chi_tiet=True), goi('craft_view', app='filmcraft', so='0.5')], ['phim.fcproj', 'phim.mp4'], ['Phim Đẹp']),
            }
            self.assertEqual(sorted(jobs), sorted(KITS))
            for app, (lines, files, words) in jobs.items():
                with self.subTest(app):
                    text, asked = work(app, *lines, *save(app, *files))
                    self.assertEqual(asked, [], text)
                    self.assertEqual([name for name in files if not (room / name).is_file() or (room / name).stat().st_size < 100], [], text)
                    for word in words:
                        self.assertIn(word, text)
                    # File có từ lượt trước: lưu đè phải hỏi, không cho thì y nguyên, cho thì cất bản cũ
                    first = room / files[1 if app in ('filmcraft', 'soundcraft', 'lightcraft') else 0]
                    first.write_bytes(first.read_bytes() + b' ')
                    old = first.read_bytes()
                    text, asked = work(app, *save(app, first.name), answer=False)
                    self.assertEqual([(q['title'], q['place']['file']) for q in asked], [('Cho phép lưu đè lên file đang có?', first.name)], text)
                    self.assertEqual(first.read_bytes(), old)
                    text, asked = work(app, *save(app, first.name), answer=True)
                    self.assertEqual(len(asked), 1, text)
                    self.assertNotEqual(first.read_bytes(), old, text)
                    self.assertIn('Bản cũ cất ở', text)
                    # Ra ngoài thư mục, lệnh cấm, app đang tắt
                    before = sorted(p.name for p in room.rglob('*'))
                    text, asked = work(app, goi('craft_open', app=app, duong_dan=str(outside)), goi('craft_save', app=app, duong_dan='../' + files[0]), goi('craft_save', app=app, duong_dan='x.exe'), run(app, ('script.run', {'path': 'a'})), goi('craft_open', app='grid'))
                    self.assertEqual((asked, text.count('nằm ngoài'), text.count('không dùng được ở đây'), text.count('Tham số app chưa đúng')), ([], 2, 1, 1), text)
                    self.assertEqual(sorted(p.name for p in room.rglob('*')), before)
            self.assertIn('App Craft: đang làm', ''.join(e['text'] for e in k.every('message') if e['role'] == 'steps'))
            text, _ = work('lùi', goi('craft_commands', app='deckcraft', tim='table insert'), goi('craft_commands', app='vectorcraft'))
            self.assertIn('insert.table', text)
            self.assertIn('"nhom"', text)
            self.mode('plan')
            text, asked = work('xem', goi('craft_look', app='wordcraft'), run('wordcraft', ('text.insert', {'text': 'x'})), answer=True)
            self.assertIn('Đang ở cấp Plan: chỉ xem WordCraft', text)
            self.assertEqual(asked, [])
        finally:
            self.mode('acceptEdits')
            self.setting(noi={}, thu_muc_craft='')
            k.call('craft')
            kg.shutil.rmtree(room, ignore_errors=True)
            outside.unlink()

    def test_13_stop_and_theme(self):
        self.khung.send('CHO 30')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.khung.call('stop')
        self.khung.wait(lambda: self.khung.last('message')['text'] == 'Đã dừng.')
        self.assertEqual([n for n in os.listdir(os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay')) if n.endswith('.json')], [])
        self.khung.call('theme', 'dark')

        def kept():
            try:
                with open(os.path.join(DATA, 'VGD_AI_Chat', 'settings.json'), encoding='utf-8') as f:
                    return json.load(f).get('giao_dien')
            except PermissionError:  # Windows: đúng lúc khung chat đang thay tệp này
                return None
        self.khung.wait(lambda: kept() == 'dark')

    def test_14_places(self):
        """File bot nhắc tới: hỏi có thật không; việc trang gọi mà hỏng thì khung chat vẫn chạy."""
        file = os.path.join(DATA, 'Bang ke (tang 1).txt').replace('\\', '/')
        with open(file, 'w') as f:
            f.write('a')
        self.khung.call('places', [file, 'file:///%s' % file.lstrip('/'), 'D:/khong co/a.pdf'])
        found = self.khung.wait(lambda: self.khung.last('places'))['list']
        self.assertEqual([file, 'file:///%s' % file.lstrip('/')], sorted(found, key=len))
        self.assertTrue(all(one['path'] == file and one['opens'] for one in found.values()))
        self.khung.call('places', 5)
        self.khung.call('note_spot', 'x')
        self.khung.call('places', [file])
        self.khung.wait(lambda: len([e for e in self.khung.events if e['type'] == 'places']) == 2)
        # Lỗi vừa cố ý gây ra
        log = os.path.join(DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertIn('NoMethodError', open(log, encoding='utf-8').read())
        os.remove(log)

    # ---- nhiều đoạn chat cùng làm (app/rooms.rb)

    def rooms(self):
        """[tên, trạng thái, đang hiện] của từng đoạn trên hàng đoạn chat."""
        found = self.khung.last('rooms')
        return [(row['title'], row['state'], row['id'] == found['now']) for row in found['list']] if found else []

    def go(self, title):
        found = next(row for row in self.khung.last('rooms')['list'] if row['title'].startswith(title))
        self.khung.call('room', found['id'])
        self.khung.wait(lambda: self.khung.last('rooms')['now'] == found['id'] and self.khung.last('state')['tab'] != None)

    def fresh(self):
        """Bấm Chat mới lúc đang làm: thêm một đoạn trống."""
        before = self.khung.last('state')['tab']
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['tab'] != before and self.khung.last('state')['log'] == [])
        return self.khung.last('state')['tab']

    def test_15_rooms(self):
        """Đang làm mà mở chat mới thì đoạn cũ làm tiếp phía sau; hai đoạn cần một cửa sổ thì đoạn sau chờ."""
        self.mode('acceptEdits')
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        self.assertEqual(self.rooms(), [])
        first = self.khung.last('state')['tab']
        boxes, groups = self.boxes(), self.groups()
        self.khung.send('việc một\nGOI max_scene_info\n%s\nCHO 6' % BOX)
        self.khung.wait(lambda: self.boxes() == boxes + 1)
        second = self.fresh()
        self.assertEqual(self.rooms(), [('việc một', 'work', False), ('Chat mới', '', True)])
        said, _ = self.khung.turn('việc hai\nGOI model_info\n' + group('G2'))
        self.assertEqual(self.groups(), groups + ['G2'], said)
        self.assertEqual(self.rooms(), [('việc một', 'work', False), ('việc hai', '', True)])
        self.assertNotIn('việc một', ' '.join(said))
        # 3ds Max đang do đoạn một giữ tới hết lượt
        self.khung.send('việc ba\nGOI max_scene_info\n%s' % BOX)
        self.khung.wait(lambda: 'Chờ đoạn chat khác làm xong trong 3ds Max' in self.khung.last('activity')['text'])
        self.assertEqual(self.boxes(), boxes + 1)
        self.khung.wait(lambda: self.rooms()[0][1] == 'done')
        self.khung.wait(lambda: self.boxes() == boxes + 2)
        self.khung.wait(lambda: self.khung.last('running')['value'] is False)
        # Chữ đang gõ ở lại đúng đoạn, kể cả khi trang gửi trễ
        self.go('việc một')
        self.assertEqual(self.khung.last('state')['tab'], first)
        self.khung.call('draft', 'chữ của đoạn hai', [], False, second, [], None)
        self.assertEqual(self.rooms()[0], ('việc một', '', True))
        self.assertIn('Đã nghe: ', self.log(-1))
        self.assertFalse(any('việc hai' in m['text'] for m in self.khung.last('state')['log']))
        self.go('việc hai')
        self.assertEqual(self.khung.last('state')['draft']['text'], 'chữ của đoạn hai')
        self.khung.call('draft', '', [], False, second, [], None)
        # Mỗi đoạn mở một chương trình nối với AutoCAD, còn sống cùng lúc
        if CAD:
            for name in ('việc hai', 'việc một', 'việc hai'):
                self.go(name)
                said, _ = self.khung.turn('GOI cad_info\n' + LINE)
                self.assertIn('Đã vẽ 1 hình', ' '.join(said), name)
        # Hai đoạn là hai cuộc trò chuyện
        one, two, three = [next(g['session'] for g in reversed(kg.heard(DATA)) if name in g['text'].splitlines()) for name in ('việc một', 'việc hai', 'việc ba')]
        self.assertTrue(one != two == three, (one, two, three))

    def test_16_rooms_asking(self):
        """Đoạn phía sau xin phép thì hàng đoạn chat báo, qua đó mới thấy ô xin phép; dừng một đoạn không đụng đoạn kia."""
        self.mode('default')
        boxes = self.boxes()
        self.khung.send('CHO 1.5\n%s' % BOX)
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.go('việc một')
        questions = len(self.khung.every('question'))
        self.khung.wait(lambda: self.rooms()[1][1] == 'ask')
        self.assertEqual(len(self.khung.every('question')), questions)
        self.khung.send('CHO 30')
        self.khung.wait(lambda: self.rooms()[0][1] == 'work')
        self.go('việc hai')
        self.khung.wait(lambda: len(self.khung.every('question')) > questions)
        self.khung.call('answer', self.khung.last('question')['id'], True, False)
        self.khung.wait(lambda: self.boxes() == boxes + 1)
        self.khung.wait(lambda: self.rooms()[1][1] == '')
        self.assertEqual(self.rooms()[0][1], 'work')
        # Mở đoạn cũ trong lúc làm thì cũng ra ô riêng; đủ số thì nói
        for _ in range(2):
            self.khung.send('CHO 30')
            self.khung.wait(lambda: self.khung.last('running')['value'] is True)
            self.fresh()
        self.khung.send('CHO 30')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.khung.call('new_chat')
        self.khung.wait(lambda: 'Đang mở 4 đoạn chat rồi' in self.khung.last('message')['text'])
        self.khung.call('stop')
        self.khung.wait(lambda: self.khung.last('message')['text'] == 'Đã dừng.')
        self.assertEqual([state for _, state, _ in self.rooms()], ['work', 'work', 'work', ''])
        # Chương trình khác nhờ dừng (shared.rb) thì dừng hết
        running = os.path.join(DATA, 'VGD_AI_Chat', 'dang_chay', '%d' % self.khung.process.pid)
        with open(running + '.json', encoding='utf-8') as f:
            number = json.load(f)['id']
        with open(running + '.dung', 'w', encoding='utf-8') as f:
            json.dump({'id': number, 'app': 'su'}, f)
        self.khung.wait(lambda: not any(state == 'work' for _, state, _ in self.rooms()))

    def test_17_rooms_closing(self):
        """Bỏ một đoạn thì các đoạn khác còn nguyên, đoạn bị bỏ mở lại được trong danh sách cũ."""
        while self.rooms():
            before = len(self.rooms())
            self.khung.call('room_close', next(row['id'] for row in self.khung.last('rooms')['list'] if not row['title'].startswith('việc hai')))
            self.pump_rooms(before)
        self.assertTrue(any('việc hai' in m['text'] for m in self.khung.last('state')['log']))
        old = self.khung.last('state')['old']
        at = next(i for i, row in enumerate(old) if row['title'].startswith('việc một'))
        # Đang làm mà mở đoạn cũ thì nó ra ô riêng, đoạn đang làm vẫn chạy
        self.khung.send('CHO 2')
        self.khung.wait(lambda: self.khung.last('running')['value'] is True)
        self.khung.call('open_old', at)
        self.khung.wait(lambda: len(self.rooms()) == 2 and self.log(0).startswith('việc một'))
        self.assertEqual([state for _, state, _ in self.rooms()], ['work', ''])
        self.khung.wait(lambda: self.rooms()[0][1] == 'done')
        self.khung.call('room_close', self.khung.last('rooms')['list'][0]['id'])
        self.pump_rooms(2)
        self.mode('acceptEdits')

    def pump_rooms(self, before):
        self.khung.wait(lambda: len(self.rooms()) < before)

    def test_97_parts(self):
        """Hướng dẫn chỉ gửi phần của phần mềm đang mở. Mở thêm giữa chừng thì gửi thêm đúng phần đó, đã gửi rồi thì giữ tới hết cuộc trò chuyện."""
        k = self.khung
        type(self).max.shutdown()
        k.wait(lambda: self.programs()['max']['state'] == 'dong')
        k.call('new_chat')
        k.wait(lambda: k.last('state')['log'] == [])
        said, _ = k.turn('chưa mở Max\nGOI DANH_SACH')
        tools = said[0].split()[2:]
        self.assertTrue('build' in tools and not [name for name in tools if name.startswith('max_')], tools)
        first = kg.heard(DATA)[-1]
        self.assertIn('Cách làm việc trong SketchUp', first['guide'])
        self.assertNotIn('Cách làm việc trong 3ds Max', first['guide'])
        self.assertNotIn('App Craft', first['guide'])
        k.turn('vẫn chưa mở')
        self.assertEqual(kg.heard(DATA)[-1]['guide'], first['guide'], 'không đổi thì hãng đọc lại được phần đã nhớ')
        self.assertNotIn('huong_dan', kg.heard(DATA)[-1]['text'])

        type(self).max = ve.PanelLink(scene.Tools())
        k.pump = type(self).max.tick
        k.wait(lambda: self.programs()['max']['state'] != 'dong')
        said, _ = k.turn('vừa mở Max\nGOI max_scene_info')
        self.assertIn(' OK', said[0])
        got = kg.heard(DATA)[-1]
        self.assertIn('Từ tin này có thêm:\nCách làm việc trong 3ds Max', got['text'])
        self.assertEqual(got['text'].count('Cách làm việc trong'), 1)
        k.turn('nữa')
        self.assertNotIn('huong_dan', kg.heard(DATA)[-1]['text'])

        k.pump = lambda: None
        type(self).max.shutdown()
        k.wait(lambda: self.programs()['max']['state'] == 'dong')
        guide = kg.heard(DATA)[-1]['guide']
        said, _ = k.turn('đóng Max rồi\nGOI DANH_SACH\nGOI max_scene_info')
        self.assertIn('max_build', said[0], 'bỏ công cụ ra giữa chừng thì hãng phải đọc lại từ đầu')
        self.assertIn('3ds Max chưa mở', said[1])
        self.assertEqual(kg.heard(DATA)[-1]['guide'], guide)
        type(self).max = ve.PanelLink(scene.Tools())
        k.pump = type(self).max.tick
        k.wait(lambda: self.programs()['max']['state'] != 'dong')

    def test_98_closing(self):
        """Phần mềm đóng thì bong bóng biết, không gửi việc đi đâu nữa."""
        self.su.close()
        self.max.shutdown()
        self.khung.wait(lambda: self.programs()['su']['state'] == self.programs()['max']['state'] == 'dong')
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        said, _ = self.khung.turn('GOI DANH_SACH\nGOI model_info')
        self.assertNotIn('model_info', said[0])
        self.assertIn('chưa mở', said[1])
        self.assertIn('SketchUp: chưa mở; 3ds Max: chưa mở', kg.heard(DATA)[-1]['text'])
        self.khung.wait(lambda: [line for line in self.khung.lines if line.startswith('PHANMEM')][-1] == 'PHANMEM %d' % (1 if CAD else 0))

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


@unittest.skipIf(INSTALLED, 'cần chỉ một cửa sổ phần mềm đang mở, để bong bóng biết đang dùng file nào')
class WithFiles(unittest.TestCase):
    """Chỉ mở SketchUp. Đoạn chat theo từng file."""
    programs, log = Shared.programs, Shared.log

    @classmethod
    def setUpClass(cls):
        os.environ.pop('VGD_TEST_CAD', None)
        cls.data = tempfile.mkdtemp()
        kg.prepare(cls.data)
        kg.pretend_installed(cls.data)
        cls.folder = os.path.join(cls.data, 'du_an').replace('\\', '/')
        os.makedirs(cls.folder)
        cls.skp = cls.folder + '/tu_bep.skp'
        cls.su = SketchUp(cls.skp, lambda: None)
        cls.khung = kg.Khung(kg.command())
        cls.khung.wait(lambda: cls.khung.last('setup') and cls.khung.last('setup')['state'] == 'ready')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.su.close()
        kg.clean(cls.data)

    def titles(self):
        return [(row['title'], row.get('cua')) for row in self.khung.last('state')['old']]

    def test_1_chats_of_a_file(self):
        """Đoạn chat của từng file SketchUp từ khung riêng cũ còn đủ: mời mở khi dùng file đó, kể cả mấy đoạn đã cất."""
        skp = self.folder + '/phong_khach.skp'
        keep_chat(self.data, of_file(skp), {'id': 'aa11', 'sessions': {}, 'log': talk('làm kệ tivi', 'đã làm kệ'), 'ten': 'phong_khach.skp',
                                 'old': [{'id': 'bb22', 'sessions': {}, 'log': talk('vẽ vách', 'đã vẽ vách'), 'at': '01/12/2026 08:00'}]})
        # Bấm Chat mới rồi đóng SketchUp: tệp chỉ còn đoạn đã cất
        empty = self.folder + '/bep_cu.skp'
        keep_chat(self.data, of_file(empty), {'id': 'cc33', 'sessions': {}, 'log': [], 'old': [{'id': 'dd44', 'sessions': {}, 'log': talk('tủ bếp chữ L', 'xong'), 'at': '02/12/2026 08:00'}]})
        self.khung.turn('nói về tủ bếp')
        self.khung.wait(lambda: not self.khung.last('apps')['offer'])
        self.su.order('mo', skp)
        self.khung.wait(lambda: (self.khung.last('apps')['offer'] or {}) == {'file': 'phong_khach.skp', 'title': 'làm kệ tivi'})
        self.khung.call('ready')
        self.khung.wait(lambda: self.titles()[:2] == [('làm kệ tivi', 'phong_khach.skp'), ('vẽ vách', 'phong_khach.skp')])
        self.assertTrue(any(title.startswith('tủ bếp chữ L') and not mine for title, mine in self.titles()), self.titles())
        self.khung.call('join')
        self.khung.wait(lambda: self.log(-1) == 'đã làm kệ')
        self.khung.wait(lambda: not self.khung.last('apps')['offer'])
        self.khung.turn('làm tiếp kệ')
        with open(os.path.join(self.data, 'VGD_AI_Chat', 'chats', of_file(skp) + '.json'), encoding='utf-8') as f:
            kept = json.load(f)
        self.assertEqual(([m['text'] for m in kept['log'] if m['role'] == 'user'], len(kept['old'])), (['làm kệ tivi', 'làm tiếp kệ'], 1))
        # Đoạn đã cất trong chính tệp đó
        self.khung.call('open_old', self.titles().index(('vẽ vách', 'phong_khach.skp')))
        self.khung.wait(lambda: self.log(-1) == 'đã vẽ vách')
        # Chat mới thì đoạn của file để yên ở file đó
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        mine = [title for title, whose in self.titles() if whose]
        self.assertEqual(sorted(mine), ['làm kệ tivi', 'vẽ vách'])
        # Xoá một đoạn thì đoạn kia cùng file còn nguyên
        self.khung.call('delete_old', self.titles().index(('vẽ vách', 'phong_khach.skp')))
        self.khung.wait(lambda: [title for title, whose in self.titles() if whose] == ['làm kệ tivi'])
        # Tệp chỉ còn đoạn đã cất cũng mở được
        self.khung.call('open_old', next(i for i, (title, _) in enumerate(self.titles()) if title.startswith('tủ bếp chữ L')))
        self.khung.wait(lambda: self.log(-1) == 'xong')
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        self.khung.call('open_old', next(i for i, (title, _) in enumerate(self.titles()) if title.startswith('nói về tủ bếp')))
        self.khung.wait(lambda: self.khung.last('state')['log'])
        self.su.order('mo', self.skp)

    def test_2_first_save(self):
        """Nhắn lúc model chưa lưu, lưu xong thì đoạn chat đi theo file đó."""
        self.su.order('mo', '')
        self.khung.wait(lambda: self.programs()['su']['file'] == 'model chưa lưu')
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        self.khung.turn('phác thử')
        self.su.order('luu', self.folder + '/vua luu.skp')

        def follows():
            for name in os.listdir(os.path.join(self.data, 'VGD_AI_Chat', 'chats')):
                try:
                    with open(os.path.join(self.data, 'VGD_AI_Chat', 'chats', name), encoding='utf-8') as f:
                        chat = json.load(f)
                except (OSError, ValueError):
                    continue
                if any(m['text'].startswith('phác thử') for m in chat['log']):
                    return any(path.endswith('/vua luu.skp') for path in chat.get('cac_tep', []))
        self.khung.wait(follows)
        self.su.order('mo', self.skp)
        self.khung.wait(lambda: self.programs()['su']['file'] == 'tu_bep.skp')


if __name__ == '__main__':
    unittest.main(verbosity=2)
