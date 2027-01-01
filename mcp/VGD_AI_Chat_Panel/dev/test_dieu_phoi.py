"""Bot điều phối (app/jobs.rb, app/jobs_room.rb): khung chat, đường nối SketchUp và 3ds Max là thật; hai phần mềm và Claude Code là giả. Từ điện thoại thì ở test_dien_thoai.py.

Linux: python3 dev/test_dieu_phoi.py        Windows: python dev/test_dieu_phoi.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import sys
import time
import unittest

import khung_gia as kg

GIVEN = sys.argv[1:]
sys.argv[1:] = GIVEN[:1] + ['0'] if GIVEN else []
import test_chung as tc  # noqa: E402
if GIVEN:
    tc.CAD = False

goi = tc.goi
SEE_MAX, SEE_SU = goi('max_scene_info'), goi('model_info')
LONG = [{'ten': 'Dài tủ', 'don_vi': 'mm'}]


def job(so, app, lam, cho=(), giao=(), file='', ten=None):
    return {'so': so, 'ten': ten or 'Việc %d' % so, 'phan_mem': app, 'lam': lam, 'cho': list(cho), 'giao': list(giao), 'file': file}


def plan(*jobs, **more):
    return goi('job_plan', viec=list(jobs), **more)


def report(value=None, **more):
    return goi('job_report', **dict({'xong': True, 'tom_tat': 'đã làm', 'phieu': [{'ten': 'Dài tủ', 'gia_tri': value, 'don_vi': 'mm', 'mon': 'Tủ dưới'}] if value else []}, **more))


class Coordinator(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.max = tc.ve.PanelLink(tc.scene.Tools())
        cls.folder = os.path.join(tc.DATA, 'du_an').replace('\\', '/')
        os.makedirs(cls.folder, exist_ok=True)
        cls.skp = cls.folder + '/tu_bep.skp'
        open(cls.skp, 'w').close()
        cls.su = tc.SketchUp(cls.skp, cls.max.tick)
        cls.khung = kg.Khung(kg.command(tc.INSTALLED), cls.max.tick)
        cls.khung.wait(lambda: (cls.khung.last('setup') or {}).get('state') == 'ready')
        cls.khung.wait(lambda: cls.programs()['su']['state'] != 'dong' and cls.programs()['max']['state'] != 'dong')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.su.close()
        cls.max.shutdown()
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        cls.errors = open(errors, encoding='utf-8').read() if os.path.exists(errors) else ''
        kg.clean(tc.DATA, tc.INSTALLED)
        assert not cls.errors, cls.errors

    # ---- đồ nghề

    @classmethod
    def programs(cls):
        found = cls.khung.last('programs')
        return {row['id']: row for row in found['list']} if found else {'su': {'state': 'dong'}, 'max': {'state': 'dong'}}

    def setUp(self):
        """Mỗi bài một đoạn chat mới, bật điều phối."""
        k = self.khung
        self.mode('acceptEdits')
        k.wait(lambda: self.board_or_none() is not None)
        if k.last('state')['log']:
            k.call('new_chat')
            k.wait(lambda: not k.last('state')['log'])
        k.call('boss', True)
        k.wait(lambda: self.board()['on'])
        self.home = k.last('rooms')['now']

    def board_or_none(self):
        return self.khung.last('board')

    def board(self):
        return self.khung.last('board')

    def states(self):
        return {one['so']: one['state'] for one in self.board()['list']}

    def said(self, so):
        return next(one['said'] for one in self.board()['list'] if one['so'] == so)

    def until(self, seconds=40, **wanted):
        wanted = {int(key[1:]): value for key, value in wanted.items()}
        self.khung.wait(lambda: self.states() == wanted, seconds)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def go(self):
        self.khung.call('board_go', self.board()['dau'])

    def heard(self, start):
        """Tin cuối mà bot của một việc nhận, theo dòng đầu."""
        return [one for one in kg.heard(tc.DATA) if one['text'].startswith(start)]

    def boxes(self):
        return len(list(tc.RT.objects))

    # ---- bài test

    def test_1_chain(self):
        """Đưa bảng, chưa bấm Chạy thì không làm; bấm rồi thì chạy đúng thứ tự, số liệu qua thẳng việc sau, bot điều phối không tốn thêm lượt nào."""
        k = self.khung
        before = self.boxes()
        said, asked = k.turn('làm cả căn\n' + plan(job(1, 'su', '\n'.join([SEE_SU, report('2400')]), giao=LONG, ten='Đo tủ'), job(2, 'max', '\n'.join([SEE_MAX, tc.BOX, report()]), cho=[1], ten='Dựng tủ')))
        self.assertIn('Người dùng đang thấy bảng này', said[0])
        got = kg.heard(tc.DATA)[-1]
        self.assertEqual(got['mode'], 'default')
        self.assertIn('Đang bật điều phối', got['text'])
        self.assertIn('Điều phối. Chỉ xem và chia việc', got['text'])
        self.assertIn('job_plan', got['tools'])
        self.assertIn('Bot điều phối', got['guide'])
        self.assertEqual(self.states(), {1: 'moi', 2: 'moi'})
        self.assertTrue(self.board()['draft'])
        time.sleep(1.5)
        self.assertEqual((self.states(), self.boxes()), ({1: 'moi', 2: 'moi'}, before))
        k.call('board_go', 'cu')
        time.sleep(0.5)
        self.assertEqual(self.states(), {1: 'moi', 2: 'moi'})
        turns, notices = len(kg.heard(tc.DATA)), len(k.notices())
        self.go()
        self.until(_1='xong', _2='xong')
        k.wait(lambda: self.board()['running'] is False)
        self.assertEqual(self.boxes(), before + 1)
        self.assertEqual(len(kg.heard(tc.DATA)), turns + 2)
        second = self.heard('Việc 2: Dựng tủ')[-1]['text']
        self.assertIn('Từ việc 1 (Đo tủ):\n- Dài tủ: 2400 mm (tu_bep.skp, Tủ dưới)', second)
        self.assertIn('không phải lời cho phép xoá', second)
        self.assertIn('Chỉ làm phần của việc 2 trong 3ds Max', second)
        # Mỗi bot chỉ có công cụ của phần mềm mình
        self.assertNotIn('max_build', self.heard('Việc 1: Đo tủ')[-1]['tools'])
        self.assertNotIn('job_plan', self.heard('Việc 1: Đo tủ')[-1]['tools'])
        k.wait(lambda: 'Xong cả bảng, 2 việc.' in k.said()[-1])
        # Một thông báo cho cả bảng, không báo từng việc
        self.assertEqual([one['loai'] for one in k.notices()[notices:]], ['xong'])
        self.assertEqual(k.last('rooms')['now'], self.home)
        self.assertEqual(k.last('rooms')['list'], [])
        log = [line['role'] for line in self.reload()['log']]
        self.assertEqual((log.count('board'), log[-1]), (1, 'board'))

    def reload(self):
        k = self.khung
        k.events.append({'type': 'dau'})
        at = len(k.events)
        k.call('ready')
        return k.wait(lambda: next((event for event in k.events[at:] if event['type'] == 'state'), None))

    def test_2_only_looks(self):
        """Đang điều phối thì chính nó không sửa được gì, không phải kế hoạch chờ bấm; tắt đi thì làm như thường."""
        k = self.khung
        before = self.boxes()
        said, asked = k.turn('\n'.join(['tự làm luôn', tc.BOX, SEE_MAX, 'GOI DANH_SACH']))
        self.assertEqual((self.boxes(), asked), (before, []))
        self.assertIn('LOI', said[0])
        self.assertIn('max_scene_info OK', said[1])
        self.assertNotIn(' max_build', said[2])
        self.assertIn('max_run_maxscript', said[2])
        self.assertFalse(k.last('mode').get('planned'))
        said, _ = k.turn(plan(job(1, 'excel', 'x')))
        self.assertIn('bật ở nút App', said[0])
        k.call('boss', False)
        k.wait(lambda: not self.board()['on'])
        k.turn('làm đi\n' + SEE_MAX + '\n' + tc.BOX)
        self.assertEqual(self.boxes(), before + 1)
        self.assertNotIn('Đang bật điều phối', kg.heard(tc.DATA)[-1]['text'])

    def test_3_failure_and_question(self):
        """Phiếu thiếu số thì trả lại; không nộp thì nhắc một lần; hỏng một việc thì việc không dính vẫn làm; bot hỏi thì chờ trả lời ở đoạn của nó."""
        k = self.khung
        k.turn(plan(job(1, 'su', '\n'.join([SEE_SU, report()]), giao=LONG), job(2, 'max', report(), cho=[1]), job(3, 'max', report(xong=False, hoi='Tủ mấy cánh?'))))
        notices = len(k.notices())
        self.go()
        self.until(_1='hong', _2='cho', _3='hoi')
        self.assertIn('không nộp phiếu', self.said(1))
        self.assertIn('đứng lại vì việc 1', self.said(2))
        self.assertIn('Tủ mấy cánh?', self.said(3))
        self.assertEqual(len(self.heard('Chưa thấy phiếu của việc này')), 1)
        self.assertEqual(sorted(one['loai'] for one in k.notices()[notices:]), ['hoi', 'loi'])
        # Bấm vào dòng đó để trả lời thẳng cho bot
        k.call('board_open', 3)
        k.wait(lambda: k.last('rooms')['now'] != self.home)
        self.assertEqual(len(k.last('rooms')['list']), 2)
        self.assertTrue(k.last('state')['log'][0].get('dp'))
        k.turn('bốn cánh\n' + report())
        # Tắt ô đang xem: về lại bảng
        k.call('room_close', k.last('rooms')['now'])
        k.wait(lambda: k.last('rooms')['now'] == self.home)
        k.wait(lambda: self.states()[3] == 'xong')
        # Sửa lời giao của việc hỏng, việc xong rồi thì giữ nguyên
        said, _ = k.turn('sửa việc 1\n' + plan(job(1, 'su', '\n'.join([SEE_SU, report('900')]), giao=LONG), job(2, 'max', report(), cho=[1])))
        self.assertEqual(self.states(), {1: 'moi', 2: 'cho', 3: 'xong'}, said)
        self.go()
        self.until(_1='xong', _2='xong', _3='xong')
        self.assertIn('- Dài tủ: 900 mm', self.heard('Việc 2')[-1]['text'])

    def test_4_permission(self):
        """Lời giao của bot điều phối không phải lời cho phép: xoá file vẫn hỏi, câu hỏi nằm ở đoạn của việc đó, bảng báo đang chờ."""
        k = self.khung
        old = self.folder + '/ban_cu.txt'
        open(old, 'w').close()
        erase = goi('run_ruby', code="File.delete('%s')" % old, xoa=[old])
        k.turn('xoá giúp ban_cu.txt\n' + plan(job(1, 'su', '\n'.join(['Xoá file ' + old, SEE_SU, erase, report()]))))
        asked = len(k.every('question'))
        self.go()
        self.until(_1='phep')
        self.assertEqual(len(k.every('question')), asked)
        self.assertTrue(os.path.exists(old))
        self.assertEqual(k.notices()[-1]['loai'], 'hoi')
        k.call('room', k.notices()[-1]['doan'])
        question = k.wait(lambda: k.last('question') if len(k.every('question')) > asked else None)
        self.assertIn('xoá', question['title'])
        k.call('answer', question['id'], False, False)
        k.wait(lambda: k.last('running')['value'] is False and k.last('rooms')['now'] != self.home)
        self.assertTrue(os.path.exists(old))
        k.call('room', self.home)
        self.until(_1='xong')

    def test_5_stop_and_resume(self):
        """Dừng hết, rồi Chạy tiếp: làm nốt trong đoạn chat cũ. Nhắn thêm cho việc đang làm qua job_tell."""
        k = self.khung
        k.turn(plan(job(1, 'su', 'CHO 60'), job(2, 'max', '\n'.join(['CHO 3', report()]))))
        self.go()
        self.until(_1='lam', _2='lam')
        said, _ = k.turn(goi('job_tell', so=2, loi='đổi màu trắng\n' + report()) + '\n' + goi('job_stop', so=1))
        self.assertIn('Đã chuyển lời', said[0])
        self.assertIn('Đã dừng việc 1', said[1])
        self.until(_1='dung', _2='xong')
        self.assertIn('Chỉ làm phần của việc 2', self.heard('đổi màu trắng')[-1]['text'])
        k.wait(lambda: not self.board()['running'])
        k.turn(plan(job(1, 'su', 'CHO 60'), job(2, 'max', '\n'.join(['CHO 3', report()])), job(3, 'max', 'CHO 60')))
        self.assertEqual(self.states(), {1: 'dung', 2: 'xong', 3: 'moi'})
        self.go()
        self.until(_1='lam', _2='xong', _3='lam')
        k.wait(lambda: len(self.heard('Việc này đang làm dở thì bị dừng')) == 1)
        k.call('board_stop')
        self.until(_1='dung', _2='xong', _3='dung')
        self.assertFalse(self.board()['running'])
        time.sleep(1)
        self.assertEqual(self.states(), {1: 'dung', 2: 'xong', 3: 'dung'})
        k.call('board_skip', 1)
        k.call('board_skip', 3)
        self.until(_1='bo', _2='xong', _3='bo')

    def test_6_measured_again(self):
        """File nguồn bị sửa sau khi nộp phiếu: đo lại rồi mới làm việc sau. Bot khác cùng cửa sổ thì chờ."""
        k = self.khung
        k.turn(plan(job(1, 'su', '\n'.join([SEE_SU, report('2400')]), giao=LONG), job(2, 'max', '\n'.join(['CHO 5', report()])), job(3, 'max', '\n'.join([SEE_MAX, report()]), cho=[1])))
        self.go()
        self.until(_1='xong', _2='lam', _3='cho')
        time.sleep(2.5)
        # Người dùng tự vẽ thêm trong SketchUp
        self.su.order('them', 'Kệ')
        k.wait(lambda: self.heard('File vừa bị sửa'), 40)
        # Bot giả không nộp lại: được nhắc rồi báo hỏng, việc 3 không làm theo số cũ
        k.wait(lambda: self.states()[1] == 'hong', 40)
        self.assertEqual(self.states()[3], 'cho')
        k.call('board_stop')

    def test_7_not_open(self):
        """Phần mềm chưa mở thì chờ, và nhờ cửa sổ mở giúp một lần. Hết hạn mức thì cả bảng dừng, việc đã xong còn nguyên."""
        k = self.khung
        opened = len(k.every('open_app'))
        k.turn(plan(job(1, 'cad', report()), job(2, 'su', 'HONG You have hit your usage limit'), job(3, 'max', report(), cho=[2])))
        self.go()
        k.wait(lambda: 'chờ AutoCAD mở' in self.said(1))
        k.wait(lambda: not self.board()['running'], 40)
        self.assertEqual([one['id'] for one in k.every('open_app')[opened:]], ['cad'])
        self.assertEqual(self.states(), {1: 'cho', 2: 'cho', 3: 'cho'})
        self.assertIn('Bảng việc tạm dừng', [e['text'] for e in k.every('message') if e['role'] == 'note'][-1])
        self.assertTrue(self.board()['can'])

    def test_8_restart(self):
        """Tắt bong bóng lúc đang chạy, mở lại: bảng còn, việc dở ghi là đã dừng, không tự chạy; bấm Chạy tiếp mới làm."""
        k = self.khung
        k.turn(plan(job(1, 'max', report()), job(2, 'su', '\n'.join([SEE_SU, 'CHO 60'])), ))
        self.go()
        self.until(_1='xong', _2='lam')
        k.close()
        type(self).khung = k = kg.Khung(kg.command(tc.INSTALLED), self.max.tick)
        k.wait(lambda: k.last('board') and k.last('board')['list'])
        self.assertEqual(self.states(), {1: 'xong', 2: 'dung'})
        self.assertFalse(self.board()['running'])
        k.wait(lambda: (k.last('setup') or {}).get('state') == 'ready')
        # Xem lại đoạn chat của việc đã xong từ lần trước
        self.home = k.last('rooms')['now']
        k.call('board_open', 1)
        k.wait(lambda: k.last('rooms')['now'] != self.home)
        self.assertTrue(k.last('state')['log'][0]['text'].startswith('Việc 1'))
        k.call('room', self.home)
        k.wait(lambda: k.last('rooms')['now'] == self.home)
        turns = len(self.heard('Việc này đang làm dở'))
        self.go()
        k.wait(lambda: len(self.heard('Việc này đang làm dở')) == turns + 1)
        self.assertTrue(kg.heard(tc.DATA)[-1]['resumed'])


if __name__ == '__main__':
    unittest.main(verbosity=2, failfast=not kg.WINDOWS)
