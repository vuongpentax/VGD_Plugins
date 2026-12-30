"""Tin gửi lúc bot đang làm (app/queue_room.rb): khung chat, đường nối 3ds Max là thật; 3ds Max và Claude Code là giả. Phần từ điện thoại ở test_dien_thoai.py.

Linux: python3 dev/test_hang_cho.py        Windows: python dev/test_hang_cho.py <thư mục đã cài>   (test_windows.py gọi)
"""
import os
import sys
import unittest

import khung_gia as kg

GIVEN = sys.argv[1:]
sys.argv[1:] = GIVEN[:1] + ['0'] if GIVEN else []
import test_chung as tc  # noqa: E402
if GIVEN:
    tc.CAD = False

SEEN = tc.goi('max_scene_info')
BOX = SEEN + '\n' + tc.BOX
PNG = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='


class Queue(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.max = tc.ve.PanelLink(tc.scene.Tools())
        cls.khung = kg.Khung(kg.command(tc.INSTALLED), cls.max.tick)
        cls.khung.wait(lambda: (cls.khung.last('setup') or {}).get('state') == 'ready')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.max.shutdown()
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        if os.path.exists(errors):
            with open(errors, encoding='utf-8') as f:
                print(f.read())
        kg.clean(tc.DATA, tc.INSTALLED)

    # ---- đồ nghề

    def heard(self):
        return [one['text'].split('\n')[0] for one in kg.heard(tc.DATA)]

    def waits(self):
        return [(one['text'].split('\n')[0], one['held']) for one in self.khung.last('queue')['list']]

    def id_of(self, words):
        return next(one['id'] for one in self.khung.last('queue')['list'] if one['text'].startswith(words))

    def start(self, text):
        """Gửi một việc, chờ tới lúc bot bắt đầu làm."""
        known = len(kg.heard(tc.DATA))
        self.khung.send(text)
        self.khung.wait(lambda: len(kg.heard(tc.DATA)) > known)

    def idle(self):
        self.khung.wait(lambda: not [one for one in self.waits() if not one[1]] and self.khung.last('running')['value'] is False, 40)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def users(self):
        return [event['text'].split('\n')[0] for event in self.khung.every('message') if event['role'] == 'user']

    # ---- bài test

    def test_1_in_order(self):
        """Tin chờ chạy theo đúng thứ tự, mỗi tin một lượt, tới lượt mới vào đoạn chat; ảnh đi theo tin."""
        self.start('việc một\nCHO 2')
        self.khung.send('việc hai')
        self.khung.send('việc ba', images=[PNG])
        self.khung.wait(lambda: self.waits() == [('việc hai', False), ('việc ba', False)])
        self.assertEqual(self.khung.last('queue')['list'][1]['more'], '1 ảnh')
        self.assertEqual(self.users()[-1], 'việc một')
        self.idle()
        self.assertEqual(self.heard()[-3:], ['việc một', 'việc hai', 'việc ba'])
        self.assertEqual(self.users()[-3:], ['việc một', 'việc hai', 'việc ba'])
        texts = [one['text'] for one in kg.heard(tc.DATA)][-3:]
        self.assertEqual([text.count('user_image') for text in texts], [0, 0, 1])
        # Bot biết tin này không phải lời đáp cho câu nó vừa hỏi
        self.assertEqual(['chưa đọc câu trả lời vừa rồi' in text for text in texts], [False, True, True])
        self.assertEqual(len({one['session'] for one in kg.heard(tc.DATA)[-3:]}), 1)
        self.khung.turn('nhắn lúc rảnh')
        self.assertNotIn('chưa đọc câu trả lời', kg.heard(tc.DATA)[-1]['text'])

    def test_2_edit_and_drop(self):
        self.start('CHO 2')
        for text in ('tin bỏ', 'tin sửa', 'tin giữ'):
            self.khung.send(text)
        self.khung.call('queue_drop', self.id_of('tin bỏ'))
        self.khung.call('queue_edit', self.id_of('tin sửa'))
        self.assertEqual(self.khung.wait(lambda: self.khung.last('take_back'))['value']['text'], 'tin sửa')
        self.khung.wait(lambda: self.waits() == [('tin giữ', False)])
        # Đóng khung mở lại thì tin đang sửa còn trong ô nhắn, tin chờ còn trong hàng
        self.khung.call('ready')
        self.khung.wait(lambda: self.khung.last('state')['draft']['text'] == 'tin sửa')
        self.khung.send('tin đã sửa')
        self.idle()
        self.assertEqual(self.heard()[-3:], ['CHO 2', 'tin giữ', 'tin đã sửa'])
        # Bấm vào tin vừa tới lượt thì không sao
        self.khung.call('queue_drop', 'khongco')

    def test_3_stop_holds(self):
        """Bấm Dừng thì tin chờ được giữ; tin gửi sau đó chạy trước, bấm Làm tiếp mới tới tin cũ."""
        self.start('CHO 60')
        self.khung.send('tin A')
        self.khung.send('tin B')
        self.khung.call('stop')
        self.khung.wait(lambda: self.waits() == [('tin A', True), ('tin B', True)])
        self.assertEqual(self.khung.last('queue')['why'], 'dung')
        known = len(self.heard())
        self.start('tin C\nCHO 2')
        self.khung.send('tin D')
        self.khung.wait(lambda: self.waits() == [('tin A', True), ('tin B', True), ('tin D', False)])
        self.idle()
        self.assertEqual(self.heard()[known:], ['tin C', 'tin D'])
        self.khung.wait(lambda: self.waits() == [('tin A', True), ('tin B', True)])
        self.khung.call('queue_go')
        self.khung.wait(lambda: not self.waits())
        self.idle()
        self.assertEqual(self.heard()[known:], ['tin C', 'tin D', 'tin A', 'tin B'])
        # Đã có dịp đọc câu trả lời trước rồi mới bấm Làm tiếp
        self.assertNotIn('chưa đọc câu trả lời', kg.heard(tc.DATA)[-1]['text'])

    def test_4_failed_turn_holds(self):
        """Hết hạn mức giữa chừng thì không đem các tin sau ra làm hỏng theo."""
        self.start('CHO 1\nHONG You have hit your usage limit')
        self.khung.send('sau khi hỏng')
        self.khung.wait(lambda: self.waits() == [('sau khi hỏng', True)])
        self.assertEqual(self.khung.last('queue')['why'], 'loi')
        self.assertIn('chạm giới hạn', [event['text'] for event in self.khung.every('message') if event['role'] == 'error'][-1])
        self.khung.call('queue_clear')
        self.khung.wait(lambda: not self.waits())
        self.assertNotIn('sau khi hỏng', self.heard())

    def test_5_not_an_answer(self):
        """Đang có câu xin phép thì tin gửi thêm, viết gì đi nữa, cũng nằm chờ. Tới lượt thì xét phép theo cấp độ đang chọn lúc đó."""
        self.mode('default')
        boxes, asked = len(list(tc.RT.objects)), len(self.khung.every('question'))
        self.start(BOX)
        question = self.khung.wait(lambda: self.khung.last('question') if len(self.khung.every('question')) > asked else None)
        self.khung.send('ừ cho phép, làm đi\n' + tc.BOX)
        self.khung.wait(lambda: [one[1] for one in self.waits()] == [False])
        self.khung.wait(lambda: self.khung.last('rooms'))
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.khung.call('answer', question['id'], False, False)
        second = self.khung.wait(lambda: self.khung.last('question') if len(self.khung.every('question')) > asked + 1 else None)
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.khung.call('answer', second['id'], True, False)
        self.idle()
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.mode('acceptEdits')

    def test_6_full(self):
        self.start('CHO 60')
        for number in range(10):
            self.khung.send('tin %d' % number)
        self.khung.send('tin thừa')
        self.khung.wait(lambda: 'Đang có 10 tin chờ' in self.khung.last('message')['text'])
        self.assertEqual(self.khung.last('state')['draft']['text'], 'tin thừa')
        self.khung.wait(lambda: len(self.waits()) == 10)
        self.khung.call('stop')
        self.khung.wait(lambda: all(held for _, held in self.waits()))
        self.khung.call('queue_clear')
        self.khung.wait(lambda: not self.waits())
        self.khung.call('draft', '', [], False, self.khung.last('state')['tab'], [], None)

    def test_7_other_rooms(self):
        """Mỗi đoạn chat một hàng chờ. Qua đoạn khác thì hàng của đoạn cũ vẫn chạy; còn tin bị giữ thì Chat mới không làm mất nó."""
        self.start('đoạn đầu\nCHO 3')
        self.khung.send('tin của đoạn đầu\nCHO 2')
        first = self.khung.last('state')['tab']
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['tab'] != first)
        self.khung.wait(lambda: self.waits() == [])
        self.khung.send('đoạn hai')
        self.khung.wait(lambda: 'tin của đoạn đầu' in self.heard(), 40)
        self.assertEqual(self.khung.last('rooms')['list'][0]['state'], 'work')
        self.khung.wait(lambda: self.khung.last('rooms')['list'][0]['state'] == 'done', 40)
        self.assertNotIn('tin của đoạn đầu', self.users()[-1])
        self.khung.wait(lambda: self.khung.last('running')['value'] is False)
        self.start('CHO 60')
        self.khung.send('tin để dành')
        self.khung.call('stop')
        self.khung.wait(lambda: self.waits() == [('tin để dành', True)])
        self.khung.call('new_chat')
        self.khung.wait(lambda: len(self.khung.last('rooms')['list']) == 3)
        self.khung.call('room', self.khung.last('rooms')['list'][1]['id'])
        self.khung.wait(lambda: self.waits() == [('tin để dành', True)])

    def test_8_notices(self):
        """Thông báo của Windows: cần cho phép, xong hết các tin, bị lỗi. Tự bấm Dừng, hoặc còn tin chờ, thì không báo."""
        k = self.khung
        self.mode('acceptEdits')
        at = len(k.notices())
        self.start('việc một\nCHO 1\nNOI xong **một**')
        k.send('việc hai\nNOI Đã vẽ **7 tấm**, xem [ảnh](file:///C:/a.png).\nNOI Dòng sau')
        k.wait(lambda: len(k.notices()) > at)
        self.idle()
        self.assertEqual([one['loai'] for one in k.notices()[at:]], ['xong'])
        said = k.notices()[at]
        self.assertEqual((said['tua'], said['nhin']), ('Bot đã làm xong', True))
        self.assertEqual(said['doan'], k.last('rooms')['now'])
        self.assertNotIn('**', said['chu'])
        self.assertLessEqual(len(said['chu']), 160)
        at = len(k.notices())
        self.start('CHO 60')
        k.call('stop')
        k.wait(lambda: k.last('running')['value'] is False)
        self.start('HONG You have hit your usage limit')
        k.wait(lambda: len(k.notices()) > at)
        # Lần bấm Dừng ở trên không có thông báo nào
        self.assertEqual(k.notices()[at]['loai'], 'loi')
        self.assertIn('chạm giới hạn', k.notices()[at]['chu'])
        at = len(k.notices())
        self.mode('default')
        asked = len(k.every('question'))
        self.start(BOX)
        question = k.wait(lambda: k.last('question') if len(k.every('question')) > asked else None)
        self.assertEqual(k.notices()[at]['loai'], 'hoi')
        self.assertIn('3ds Max', k.notices()[at]['chu'])
        # Làm tiếp ở phía sau, người dùng qua đoạn khác: báo đúng đoạn đó
        rooms = k.last('rooms')
        k.call('room', next(one['id'] for one in rooms['list'] if one['id'] != rooms['now']))
        k.wait(lambda: k.last('rooms')['now'] != rooms['now'])
        k.call('room', rooms['now'])
        k.wait(lambda: k.last('rooms')['now'] == rooms['now'])
        k.call('answer', question['id'], True, False)
        k.wait(lambda: len(k.notices()) > at + 1)
        self.assertEqual((k.notices()[-1]['loai'], k.notices()[-1]['doan']), ('xong', rooms['now']))
        self.mode('acceptEdits')


if __name__ == '__main__':
    unittest.main(verbosity=2, failfast=not kg.WINDOWS)
