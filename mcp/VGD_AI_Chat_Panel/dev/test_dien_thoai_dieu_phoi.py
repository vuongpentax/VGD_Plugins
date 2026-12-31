"""Bot điều phối và nhiều việc cùng lúc, điều khiển hết từ điện thoại: khung chat, phần nối Corel, Photoshop, 3ds Max là thật; Telegram, các phần mềm và Claude Code là giả.

Linux: python3 dev/test_dien_thoai_dieu_phoi.py        Windows: python dev/test_dien_thoai_dieu_phoi.py <thư mục đã cài>   (test_windows.py gọi). Cần Node cho Photoshop giả.
"""
import os
import unittest

import test_dien_thoai as td
from test_dien_thoai import ME, tc

COREL = tc.goi('corel_edit', cac_viec=[{'viec': 'khung', 'x': 0, 'y': 0, 'rong': 100, 'cao': 50, 'ten': 'bảng mẫu'}])
PS = tc.goi('ps_edit', cac_viec=[{'viec': 'khung', 'x': 0, 'y': 0, 'rong': 100, 'cao': 50, 'mau': '#336699', 'ten': 'nền mẫu'}])
REPORT = tc.goi('job_report', xong=True, tom_tat='đã làm')


def job(so, app, lam, ten, cho=()):
    return {'so': so, 'ten': ten, 'phan_mem': app, 'lam': lam + '\n' + REPORT, 'cho': list(cho), 'giao': []}


def plan(*jobs):
    return tc.goi('job_plan', viec=list(jobs))


PHOTO = job(1, 'ps', PS, 'Ghép ảnh nền')
SIGN = job(2, 'corel', COREL, 'Vẽ bảng hiệu')


class Board(td.Phone):
    @classmethod
    def setUpClass(cls):
        folder = os.path.join(tc.DATA, 'du_an')
        os.makedirs(folder, exist_ok=True)
        for name, file in (('COREL', 'bang.cdr'), ('PS', 'nen.psd')):
            path = os.path.join(folder, file)
            with open(path, 'w') as f:
                f.write('bản đầu')
            os.environ['VGD_TEST_' + name] = path
        super().setUpClass()

    @classmethod
    def open(cls):
        super().open()
        for app in ('corel', 'ps'):
            cls.khung.call('craft_on', app, True)
        cls.khung.wait(lambda: sum(one['on'] for one in (cls.khung.last('craft') or {'design': []})['design']) == 2)

    def setUp(self):
        """Mỗi bài một đoạn chat mới, bật điều phối, cấp độ hỏi trước mỗi lần sửa."""
        super().setUp()
        if self.khung.last('phone')['stage'] != 'bat':
            self.pair()
        self.untouched(0)
        self.khung.call('board_stop')
        self.khung.call('new_chat')
        self.khung.wait(lambda: not self.khung.last('state')['log'])
        self.mode('default')
        self.khung.call('boss', True)
        self.khung.wait(lambda: (self.khung.last('board') or {}).get('on'))
        self.home = self.khung.last('rooms')['now']

    # ---- đồ nghề

    def states(self):
        return {one['so']: one['state'] for one in self.khung.last('board')['list']}

    def until(self, *wanted, seconds=40):
        self.khung.wait(lambda: tuple(self.states().values()) == wanted, seconds)

    def questions(self, since):
        return [one for one in self.tele.sent(ME, since) if one.get('text', '').startswith('Cho phép ')]

    def message(self, one):
        return self.tele.messages[one['number']]

    def press(self, message, words):
        self.tele.press(ME, self.button(self.message(message), words), message['number'])

    def toast(self):
        return [params['text'] for name, params in self.tele.calls if name == 'answerCallbackQuery'][-1]

    # ---- bài test

    def test_1_two_at_once(self):
        """Đúng chuyện người dùng gặp: Photoshop và Corel chạy song song, câu xin phép của cả hai tới điện thoại, ghi rõ việc nào, bấm cái nào trúng cái đó."""
        since = self.say('làm bảng hiệu\n' + plan(PHOTO, SIGN))
        table = self.got(since, 'Bảng chia việc')
        self.idle()
        self.press(table, 'Chạy')
        self.khung.wait(lambda: len(self.questions(since)) == 2, 30)
        photo = self.got(since, 'file Photoshop đang mở')
        sign = self.got(since, 'file CorelDRAW đang mở')
        self.assertIn('Việc 1: Ghép ảnh nền', photo['text'])
        self.assertIn('Việc 2: Vẽ bảng hiệu', sign['text'])
        self.assertIn('CorelDRAW', sign['keys'][0]['text'])
        self.until('phep', 'phep')
        # Xem đoạn chat của từng việc ngay từ bảng, việc khác vẫn chạy
        self.khung.wait(lambda: any(key['text'] == 'Chat 2' for key in self.message(table)['keys']))
        self.press(table, 'Chat 2')
        talk = self.got(since, 'Đoạn chat việc 2 (vẽ bảng hiệu)')
        self.assertIn('Giao: Việc 2: Vẽ bảng hiệu', talk['text'])
        self.assertTrue(talk['silent'])
        self.press(sign, 'Cho phép: ')
        self.until('phep', 'xong')
        self.press(photo, 'Không cho phép')
        self.until('xong', 'xong')
        self.assertIn('Đã cho phép.', self.message(sign)['text'])
        self.assertIn('Đã không cho phép.', self.message(photo)['text'])
        self.got(since, 'Xong cả bảng, 2 việc.')
        self.press(table, 'Chat 1')
        self.assertIn('Bot: ', self.got(since, 'Đoạn chat việc 1 (ghép ảnh nền): xong')['text'])

    def test_2_added_while_running(self):
        """Đang làm việc đầu thì nhắn thêm việc nữa: bảng mới tới thành tin mới, có nút Chạy, không phải ra máy bấm."""
        since = self.say('ghép ảnh\n' + plan(PHOTO))
        first = self.got(since, 'Bảng chia việc')
        self.idle()
        self.press(first, 'Chạy')
        photo = self.got(since, 'file Photoshop đang mở')
        since = self.say('thêm bảng hiệu\n' + plan(PHOTO, SIGN))
        table = self.got(since, 'Bảng chia việc')
        self.idle()
        self.assertFalse(table['silent'])
        self.assertIn('2. Vẽ bảng hiệu (CorelDRAW): chờ anh/chị bấm Chạy', self.message(table)['text'])
        self.khung.wait(lambda: not self.message(first)['keys'])
        # Bấm nút ở bảng cũ thì không tính
        self.tele.press(ME, first['keys'][0]['callback_data'], first['number'])
        self.quiet(1)
        self.assertEqual(self.states(), {1: 'phep', 2: 'moi'})
        self.press(table, 'Chạy')
        sign = self.got(since, 'file CorelDRAW đang mở')
        self.press(sign, 'Cho phép: ')
        self.until('phep', 'xong')
        self.press(photo, 'Cho phép: ')
        self.until('xong', 'xong')

    def test_3_planned_at_the_pc(self):
        """Chia việc ở máy tính rồi đi chỗ khác: bảng và nút Chạy qua điện thoại. Đang ngồi ở máy thì điện thoại im."""
        since = self.mark()
        self.khung.turn('làm bảng hiệu\n' + plan(PHOTO, SIGN))
        self.quiet(1.5)
        self.assertFalse(self.tele.sent(ME, since))
        self.untouched(61)
        table = self.got(since, 'Bảng chia việc')
        self.press(table, 'Chạy')
        self.khung.wait(lambda: len(self.questions(since)) == 2, 30)
        # Về máy bấm một câu: nút trên điện thoại hết hiệu lực, câu kia vẫn bấm được ở điện thoại
        self.untouched(0)
        photo, sign = self.got(since, 'file Photoshop đang mở'), self.got(since, 'file CorelDRAW đang mở')
        old = photo['keys'][0]['callback_data']
        known = len(self.khung.every('question'))
        self.khung.call('board_open', 1)
        here = self.khung.wait(lambda: self.khung.last('question') if len(self.khung.every('question')) > known else None)
        self.khung.call('answer', here['id'], True, False)
        self.khung.wait(lambda: 'Đã cho phép (bấm ở máy tính).' in self.message(photo)['text'] and not self.message(photo)['keys'])
        self.khung.call('room', self.home)
        self.until('xong', 'phep')
        self.tele.press(ME, old, photo['number'])
        self.quiet(1)
        self.assertIn('không còn hiệu lực', self.toast())
        self.assertEqual(self.states(), {1: 'xong', 2: 'phep'})
        self.press(sign, 'Cho phép: ')
        self.until('xong', 'xong')

    def test_4_plan_mode(self):
        """Cấp độ Plan thì điện thoại có hai nút chạy, chọn luôn cấp độ, như lúc duyệt kế hoạch thường."""
        self.mode('plan')
        since = self.say('làm bảng hiệu\n' + plan(SIGN))
        table = self.got(since, 'Bảng chia việc')
        self.idle()
        self.press(table, 'hỏi từng bước (Manual)')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'default')
        self.press(self.got(since, 'file CorelDRAW đang mở'), 'Cho phép: ')
        self.until('xong')
        since = self.say('/moi')
        self.got(since, 'Đã mở đoạn chat mới')
        self.mode('plan')
        since = self.say('/dieuphoi')
        self.got(since, 'Đã bật điều phối')
        since = self.say('làm bảng hiệu\n' + plan(SIGN))
        table = self.got(since, 'Bảng chia việc')
        self.idle()
        self.press(table, 'tự sửa (Accept edits)')
        self.until('xong')
        self.assertFalse(self.questions(since))

    def test_5_stop_and_go_on(self):
        """/dung dừng cả bảng, kể cả lúc bot điều phối đang rảnh; Chạy tiếp ngay trên điện thoại. /trangthai đưa bảng xuống dưới cùng."""
        since = self.say('làm bảng hiệu\n' + plan(PHOTO, SIGN))
        table = self.got(since, 'Bảng chia việc')
        self.idle()
        self.press(table, 'Chạy')
        self.khung.wait(lambda: len(self.questions(since)) == 2, 30)
        asked = self.questions(since)
        self.say('/dung')
        self.got(since, 'Đã dừng')
        self.until('dung', 'dung')
        self.khung.wait(lambda: not any(self.message(one)['keys'] for one in asked))
        since = self.say('/trangthai')
        table = self.got(since, 'Bảng chia việc')
        self.press(table, 'Chạy tiếp')
        self.until('lam', 'lam')

    def test_6_two_plain_chats(self):
        """Không qua điều phối: hai đoạn chat nhắn từ điện thoại cùng chờ cho phép."""
        self.khung.call('boss', False)
        self.khung.wait(lambda: not self.khung.last('board')['on'])
        since = self.say('ghép ảnh\n' + PS)
        photo = self.got(since, 'file Photoshop đang mở')
        self.say('/moi')
        self.got(since, 'Đoạn trước vẫn làm tiếp')
        self.say('vẽ bảng\n' + COREL)
        sign = self.got(since, 'file CorelDRAW đang mở')
        self.assertIn('Đoạn chat: ', self.message(photo)['text'])
        self.press(photo, 'Cho phép: ')
        self.got(since, 'KET QUA ps_edit')
        self.assertTrue(self.message(sign)['keys'])
        self.press(sign, 'Cho phép: ')
        self.got(since, 'KET QUA corel_edit')


    def test_7_nobody_answers_at_the_pc(self):
        """Máy có người đụng tới mà bảng, câu hỏi để lâu không ai bấm: cũng tới điện thoại, đừng nằm chờ mãi ở máy."""
        since = self.mark()
        self.khung.turn('làm bảng hiệu\n' + plan(PHOTO))
        self.got(since, 'Bảng chia việc')
        since = self.mark()
        self.khung.call('board_go', self.khung.last('board')['dau'])
        self.until('phep')
        self.quiet(1.5)
        self.assertFalse(self.questions(since), 'vừa bấm ở máy thì chờ đã')
        photo = self.got(since, 'file Photoshop đang mở')
        # Trả lời ở điện thoại rồi thì việc sau hỏi thẳng qua đó
        self.press(photo, 'Cho phép: ')
        self.until('xong')


# Chỉ mượn đồ nghề của Phone, không chạy lại các bài của nó
for name in dir(td.Phone):
    if name.startswith('test_') and name not in vars(Board):
        setattr(Board, name, None)

if __name__ == '__main__':
    unittest.main(defaultTest='Board', verbosity=2)
