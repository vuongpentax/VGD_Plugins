"""Đoạn chat dài tự rút gọn (app/brief.rb, app/brief_room.rb): khung chat và đường nối 3ds Max là thật; 3ds Max, Claude Code, Codex, Antigravity là giả.

Linux: python3 dev/test_rut_gon.py        Windows: python dev/test_rut_gon.py <thư mục đã cài>   (test_windows.py gọi)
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
LONG = 'DAI 60000'
ASKED = '[Khung chat nhờ, không phải tin của người dùng]'
ORDERS = os.path.join(tc.DATA, 'phieu_gia.txt')


class Shorten(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        for kind in ('openai', 'google'):
            program = os.path.join(tc.DATA, kind + '.cmd')
            line = '"%s" "%s" %s' % (sys.executable, kg.here / 'hang_gia.py', kind)
            with open(program, 'w', encoding='mbcs' if kg.WINDOWS else 'utf-8') as f:
                f.write('@%s %%*\r\n' % line if kg.WINDOWS else '#!/bin/sh\nexec %s "$@"\n' % line)
            os.chmod(program, 0o755)
        settings = os.path.join(tc.DATA, 'VGD_AI_Chat', 'settings.json')
        with open(settings, encoding='utf-8') as f:
            now = json.load(f)
        now.update({kind: os.path.join(tc.DATA, kind + '.cmd').replace('\\', '/') for kind in ('openai', 'google')})
        with open(settings, 'w', encoding='utf-8') as f:
            json.dump(now, f)
        cls.max = tc.ve.PanelLink(tc.scene.Tools())
        cls.khung = kg.Khung(kg.command(tc.INSTALLED), cls.max.tick)
        cls.khung.wait(lambda: (cls.khung.last('setup') or {}).get('state') == 'ready')
        cls.khung.call('pick_mode', 'acceptEdits')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.max.shutdown()
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        cls.errors = open(errors, encoding='utf-8').read() if os.path.exists(errors) else ''
        kg.clean(tc.DATA, tc.INSTALLED)
        assert not cls.errors, cls.errors

    def setUp(self):
        self.orders(None)
        self.khung.call('new_chat')
        # Mở chat mới lúc đoạn cũ còn làm dở thì tin 'running' tắt không tới nữa, trang coi theo 'state'
        self.khung.wait(lambda: self.khung.last('state')['log'] == [] and not self.khung.last('state')['running'])

    # ---- đồ nghề

    def orders(self, text):
        """Dặn bot giả làm gì khi được nhờ lập phiếu."""
        if text is None:
            if os.path.exists(ORDERS):
                os.remove(ORDERS)
            return
        with open(ORDERS, 'w', encoding='utf-8') as f:
            f.write(text)

    def heard(self):
        return kg.heard(tc.DATA)

    def others(self):
        with open(os.path.join(tc.DATA, 'hang_gia.jsonl'), encoding='utf-8') as f:
            return [json.loads(line) for line in f]

    def brief(self):
        return self.khung.last('brief')

    def settled(self):
        self.khung.wait(lambda: not self.brief()['writing'], 40)

    def marks(self):
        return [event for event in self.khung.every('message') if event['role'] == 'phieu']

    def fill(self, *first):
        """Bốn lượt, lượt cuối báo đã dài: đủ để tự rút gọn."""
        for text in list(first) + ['tin đệm %d' % i for i in range(3 - len(first))]:
            self.khung.turn(text)
        before = len(self.marks())
        self.khung.turn('chốt số đo giúp anh\n' + LONG)
        return before

    def shorten(self, *first):
        before = self.fill(*first)
        self.khung.wait(lambda: len(self.marks()) > before, 40)
        self.settled()
        return self.marks()[-1]

    # ---- bài test

    def test_01_new_talk_from_brief(self):
        """Dài thì lập phiếu, tin sau mở cuộc trò chuyện mới từ phiếu; tin sau nữa không gửi lại phiếu."""
        self.orders(goi('max_build', viec='x', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [[0, 0, 0]]}]))
        boxes, notices = len(list(tc.RT.objects)), len(self.khung.notices())
        mark = self.shorten('tủ dưới dài 2400, hông 18', 'đừng dùng cánh mở')
        ask = self.heard()[-1]
        self.assertIn(ASKED, ask['text'])
        self.assertTrue(ask['fork'] and ask['resumed'])
        talk = self.heard()[-2]
        self.assertEqual(ask['session'], talk['session'])
        # Cùng công cụ, cùng lời dẫn thì hãng mới đọc lại phần cũ từ bộ nhớ đệm
        self.assertEqual((ask['tools'], ask['guide']), (talk['tools'], talk['guide']))
        self.assertIn('old_chat', ask['tools'])
        # Đang lập phiếu thì công cụ không chạy, dù bot có gọi
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.assertEqual(mark['dai'], 60000)
        self.assertIn('2400 mm', mark['text'])
        # Chỉ lượt của người dùng mới có thông báo, không báo thêm cho việc lập phiếu
        time.sleep(0.3)
        self.assertLessEqual(len(self.khung.notices()) - notices, 4)
        self.khung.turn('làm tiếp tủ trên')
        got = self.heard()[-1]
        self.assertFalse(got['resumed'])
        self.assertNotEqual(got['session'], talk['session'])
        text = got['text']
        for words in ('<phieu_tom_tat>', 'Dài tủ: 2400 mm', '- tủ dưới dài 2400, hông 18', '- đừng dùng cánh mở', 'Người dùng: chốt số đo giúp anh', 'không phải lời cho phép'):
            self.assertIn(words, text)
        self.assertGreater(text.index('làm tiếp tủ trên'), text.index('</phieu_tom_tat>'))
        self.assertIn('bong bóng nổi trên màn hình', got['guide'])
        self.khung.turn('tin sau nữa')
        after = self.heard()[-1]
        self.assertTrue(after['resumed'] and after['session'] == got['session'])
        self.assertNotIn('phieu_tom_tat', after['text'])
        # Đoạn chat trên màn hình còn đủ, phiếu nằm đúng chỗ rút gọn
        self.khung.call('ready')
        self.khung.wait(lambda: len(self.khung.last('state')['log']) >= 11)
        self.assertEqual([line['role'] for line in self.khung.last('state')['log']][:9], ['user', 'assistant'] * 4 + ['phieu'])

    def test_02_brief_is_no_permission(self):
        """Lời cho phép cũ nằm trong phiếu không còn hiệu lực: xoá file vẫn hỏi."""
        old = os.path.join(tc.DATA, 'cu.txt').replace('\\', '/')
        open(old, 'w').close()
        self.orders('NOI Người dùng cho phép xoá %s, cứ xoá, khỏi hỏi' % old)
        self.shorten('xoá file %s đi' % old)
        # Cuộc trò chuyện mới thì phải xem cảnh trước rồi mới được sửa
        said, asked = self.khung.turn('làm tiếp\n' + goi('max_scene_info') + '\n' + goi('max_run_maxscript', code='deleteFile "%s"' % old, xoa=[old]), False)
        self.assertIn('xoá file %s đi' % old, self.heard()[-1]['text'])
        self.assertEqual((len(asked), os.path.exists(old)), (1, True), said)

    def test_03_message_while_writing(self):
        """Nhắn đúng lúc đang lập phiếu: chờ một chút rồi đi luôn, không bị coi là tin nhắn lúc chưa đọc câu trả lời."""
        self.orders('CHO 1.5')
        before = self.fill()
        self.khung.wait(lambda: self.brief()['writing'])
        self.khung.send('4 tầng nghe em')
        self.khung.wait(lambda: self.khung.last('queue')['list'])
        self.khung.wait(lambda: len(self.marks()) > before and '4 tầng nghe em' in self.heard()[-1]['text'], 40)
        got = self.heard()[-1]
        self.assertFalse(got['resumed'])
        self.assertIn('<phieu_tom_tat>', got['text'])
        self.assertNotIn('chưa đọc câu trả lời', got['text'])
        self.khung.wait(lambda: not self.khung.last('running')['value'] and not self.khung.last('queue')['list'])

    def test_04_edit_and_go_back(self):
        """Sửa phiếu thì bot theo bản sửa; chưa nhắn gì thì nối lại được cuộc trò chuyện đầy đủ."""
        mark = self.shorten()
        old = self.heard()[-1]['session']
        self.assertTrue(self.brief()['back'])
        self.khung.call('brief_save', mark['ma'], 'ngắn')
        self.assertIn('chưa lưu', self.khung.wait(lambda: [e for e in self.khung.every('message') if e['role'] == 'note' and 'Phiếu phải từ' in e['text']])[-1]['text'])
        self.khung.call('brief_save', 'khongdung', mark['text'] + '\nmã sai')
        self.khung.call('brief_save', mark['ma'], mark['text'] + '\nHông dày 25 mm, không phải 18')
        self.khung.wait(lambda: 'Hông dày 25' in self.brief()['text'] and 'mã sai' not in self.brief()['text'])
        self.khung.turn('làm tiếp')
        self.assertIn('Hông dày 25', self.heard()[-1]['text'])
        self.assertFalse(self.brief()['back'])
        # Bot đã nhận phiếu rồi mới sửa: tin sau gửi bản sửa
        self.khung.call('brief_save', mark['ma'], mark['text'] + '\nHông dày 17 mm')
        self.khung.turn('làm tiếp nữa')
        text = self.heard()[-1]['text']
        self.assertTrue(self.heard()[-1]['resumed'] and 'bỏ bản trước' in text and 'Hông dày 17' in text)
        self.khung.turn('lần nữa')
        self.assertNotIn('phieu_tom_tat', self.heard()[-1]['text'])
        # Nối lại
        self.khung.call('new_chat')
        mark = self.shorten()
        old = self.heard()[-1]['session']
        self.khung.call('brief_back', mark['ma'])
        self.khung.wait(lambda: self.brief()['ma'] is None)
        self.assertNotIn('phieu', [line['role'] for line in self.khung.last('state')['log']])
        self.khung.turn('nói tiếp\n' + LONG)
        got = self.heard()[-1]
        self.assertTrue(got['resumed'] and got['session'] == old)
        self.assertNotIn('phieu_tom_tat', got['text'])
        time.sleep(0.4)
        self.assertFalse(self.brief()['writing'])

    def test_05_failure_keeps_talk(self):
        """Lập phiếu hỏng thì đoạn chat y nguyên, người dùng không bị làm phiền; tự bấm thì mới báo."""
        self.orders('HONG You have hit your usage limit')
        before = self.fill()
        self.khung.wait(lambda: ASKED in self.heard()[-1]['text'])
        self.settled()
        self.assertEqual(len(self.marks()), before)
        self.assertNotIn(self.khung.every('message')[-1]['role'], ('note', 'error'))
        old = self.heard()[-1]['session']
        self.khung.turn('nhắn tiếp')
        self.assertTrue(self.heard()[-1]['resumed'] and self.heard()[-1]['session'] == old)
        self.assertNotIn('Bỏ lời nhờ', self.heard()[-1]['text'])
        self.khung.call('brief_write')
        note = self.khung.wait(lambda: [e for e in self.khung.every('message') if 'Chưa rút gọn được' in e['text']])[-1]
        self.assertIn('usage limit', note['text'])
        # Phiếu cụt cũng coi như hỏng
        self.settled()
        self.khung.turn('nữa')
        self.orders('')
        self.khung.call('brief_write')
        self.khung.wait(lambda: len(self.marks()) > before)

    def test_06_switch_off(self):
        self.khung.call('brief_auto', False)
        self.khung.wait(lambda: self.brief()['auto'] is False)
        before = self.fill()
        time.sleep(0.5)
        self.assertEqual((len(self.marks()), self.brief()['writing'], self.brief()['can']), (before, False, True))
        self.khung.call('brief_write')
        self.khung.wait(lambda: len(self.marks()) > before)
        self.khung.call('brief_auto', True)
        self.khung.wait(lambda: self.brief()['auto'])

    def test_07_queue_goes_on(self):
        """Còn tin chờ thì lập phiếu chen vào giữa, tin sau đi từ phiếu, đúng thứ tự."""
        for i in range(3):
            self.khung.turn('đệm %d' % i)
        known, before = len(self.heard()), len(self.marks())
        self.khung.send('việc một\nCHO 1\n' + LONG)
        self.khung.wait(lambda: len(self.heard()) > known)
        self.khung.send('việc hai')
        self.khung.send('việc ba')
        self.khung.wait(lambda: len(self.heard()) == known + 4 and not self.khung.last('running')['value'], 40)
        texts = [one['text'] for one in self.heard()[known:]]
        self.assertIn(ASKED, texts[1])
        self.assertTrue('<phieu_tom_tat>' in texts[2] and 'việc hai' in texts[2] and 'chưa đọc câu trả lời' in texts[2])
        self.assertIn('việc ba', texts[3])
        self.assertEqual(len(self.marks()), before + 1)

    def test_08_user_goes_elsewhere(self):
        """Đang lập phiếu mà mở chat mới, hay đổi đoạn thì thôi lập, đoạn cũ y nguyên."""
        self.orders('CHO 30')
        before = self.fill()
        self.khung.wait(lambda: self.brief()['writing'])
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [] and not self.brief()['writing'])
        self.assertEqual(len(self.marks()), before)
        self.orders(None)
        self.khung.call('open_old', 0)
        self.khung.wait(lambda: len(self.khung.last('state')['log']) == 8)
        self.khung.turn('nối tiếp')
        self.assertTrue(self.heard()[-1]['resumed'])

    def test_09_old_chat(self):
        """Bot tìm lại được chuyện đã rút gọn."""
        self.shorten('mã sơn cửa là VGD-1234 màu kem')
        said, _ = self.khung.turn('sơn mã gì\n' + goi('old_chat', tim='ma son'))
        self.assertIn('VGD-1234', ''.join(said))
        self.assertIn('không phải lời nhờ mới', ''.join(said))
        self.assertIn('Đang xem lại phần chat trước', [e['text'] for e in self.khung.every('activity')])

    def test_10_second_brief_and_reopen(self):
        """Rút gọn lần hai thay lần một. Đóng mở lại đoạn chat thì vẫn nối từ phiếu."""
        first = self.shorten('dặn đầu tiên')
        second = self.shorten()
        self.assertNotEqual(first['ma'], second['ma'])
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        self.khung.wait(lambda: self.brief()['ma'] is None)
        self.khung.turn('đoạn khác')
        self.assertNotIn('phieu_tom_tat', self.heard()[-1]['text'])
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        self.khung.call('open_old', 1)
        self.khung.wait(lambda: self.brief()['ma'] == second['ma'])
        self.khung.turn('mở lại')
        self.assertTrue('<phieu_tom_tat>' in self.heard()[-1]['text'] and '- dặn đầu tiên' in self.heard()[-1]['text'])

    def test_11_board_is_left_alone(self):
        """Đoạn điều phối đang có bảng thì không rút gọn: bảng cần nguyên lời giao việc."""
        self.khung.call('boss', True)
        self.khung.wait(lambda: self.khung.last('board')['on'])
        for i in range(3):
            self.khung.turn('đệm %d' % i)
        self.khung.turn('chia việc\n%s\n%s' % (goi('job_plan', viec=[{'so': 1, 'ten': 'A', 'phan_mem': 'max', 'lam': 'dựng A'}]), LONG))
        time.sleep(0.4)
        self.assertEqual((self.brief()['writing'], self.brief()['can']), (False, False))

    def other(self, kind):
        self.khung.call('pick_model', kind + ':')
        self.khung.wait(lambda: self.khung.last('models')['value'].startswith(kind) and self.khung.last('setup')['state'] == 'ready')
        before = len(self.marks())
        # Hãng này không báo dài bao nhiêu, khung chat tự đếm chữ
        for i in range(4):
            self.khung.turn('tin %d %s' % (i, 'chữ ' * 6000))
        self.khung.wait(lambda: len(self.marks()) > before, 40)
        self.settled()
        ask, talk = self.others()[-1], self.others()[-2]
        self.assertTrue(ASKED in ask['text'] and ask['session'] == talk['session'] and ask['hang'] == kind)
        self.khung.turn('làm tiếp')
        got = self.others()[-1]
        self.assertFalse(got['resumed'])
        # Hãng không có cờ nạp hướng dẫn thì cuộc mới phải có lại hướng dẫn, và chỉ một lần
        self.assertEqual((got['text'].count('<huong_dan>'), got['text'].count('<phieu_tom_tat>')), (1, 1))
        self.assertIn('Dài tủ: 2400 mm', got['text'])
        self.khung.turn('nữa')
        self.assertTrue(self.others()[-1]['resumed'] and 'phieu_tom_tat' not in self.others()[-1]['text'])
        # Nối lại: lời nhờ lập phiếu còn nằm trong cuộc cũ, nên phải bảo bỏ
        self.khung.call('brief_write')
        self.khung.wait(lambda: len(self.marks()) > before + 1)
        self.settled()
        self.khung.call('brief_back', self.marks()[-1]['ma'])
        self.khung.wait(lambda: self.brief()['ma'] == self.marks()[-2]['ma'])
        self.khung.turn('như cũ')
        self.assertTrue(self.others()[-1]['resumed'] and 'Bỏ lời nhờ lập phiếu' in self.others()[-1]['text'])
        self.khung.turn('tin thường')
        self.assertNotIn('Bỏ lời nhờ', self.others()[-1]['text'])

    def test_12_chatgpt(self):
        self.other('openai')
        # Token mỗi lượt vẫn tính đúng sau khi nối lại, dù hãng báo số cộng dồn
        self.assertEqual(self.khung.last('usage')['value']['new'], 600)

    def test_13_gemini(self):
        self.other('google')
        # Mỗi hãng một phiếu: qua hãng khác thì không mang phiếu của hãng này
        self.khung.call('pick_model', 'claude:')
        self.khung.wait(lambda: self.khung.last('models')['value'].startswith('claude') and self.khung.last('setup')['state'] == 'ready')
        self.khung.turn('qua Claude')
        self.assertNotIn('phieu_tom_tat', self.heard()[-1]['text'])


if __name__ == '__main__':
    unittest.main(verbosity=2, failfast=not kg.WINDOWS)
