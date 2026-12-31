"""Điện thoại nhắn vào khung chat qua Telegram: khung chat, đường nối SketchUp, 3ds Max là thật; Telegram, hai phần mềm và Claude Code là giả.

Linux: python3 dev/test_dien_thoai.py        Windows: python dev/test_dien_thoai.py <thư mục đã cài>   (test_windows.py gọi)
"""
import base64
import json
import os
import re
import sys
import time
import unittest

import khung_gia as kg
import telegram_gia as tg

GIVEN = sys.argv[1:]
sys.argv[1:] = GIVEN[:1] + ['0'] if GIVEN else []
import test_chung as tc  # noqa: E402
if GIVEN:
    tc.CAD = False

ME, OTHER = 7001, 7002
PNG = base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==')
# Chụp khung nhìn thật cần Qt của 3ds Max
tc.scene._picture = lambda *_: base64.b64encode(PNG).decode()
SEEN = tc.goi('max_scene_info')
BOX, SHOT = SEEN + '\n' + tc.BOX, tc.goi('max_screenshot')


class Phone(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tele = tg.Telegram()
        os.environ['VGD_TEST_TELEGRAM'] = cls.tele.base
        os.environ['VGD_TEST_IDLE'] = os.path.join(tc.DATA, 'dung_yen.txt')
        cls.untouched(0)
        cls.max = tc.ve.PanelLink(tc.scene.Tools())
        cls.open()

    @classmethod
    def untouched(cls, seconds):
        """Máy tính chừng này giây rồi không ai đụng tới."""
        path = os.environ['VGD_TEST_IDLE']
        with open(path + '.moi', 'w') as f:
            f.write(str(seconds))
        for _ in range(50):
            try:
                return os.replace(path + '.moi', path)
            except PermissionError:  # khung chat đang đọc
                time.sleep(0.02)

    @classmethod
    def command(cls):
        line = kg.command(tc.INSTALLED)
        return line[:-1] + [str(kg.here / 'khung_dien_thoai.rb'), os.path.dirname(line[-1]), cls.tele.base] if tc.INSTALLED else line

    @classmethod
    def open(cls):
        cls.khung = kg.Khung(cls.command(), cls.max.tick)
        cls.khung.wait(lambda: (cls.khung.last('setup') or {}).get('state') == 'ready')
        cls.khung.wait(lambda: cls.khung.last('phone'))

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        cls.max.shutdown()
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        if os.path.exists(errors):
            with open(errors, encoding='utf-8') as f:
                print(f.read())
        kg.clean(tc.DATA, tc.INSTALLED)

    # Câu trả lời tới Telegram trước khi trang báo lượt đã xong, nên chờ hẳn xong rồi mới qua bài sau
    def setUp(self):
        self.begun = 0
        self.quiet(0.3)
        self.idle()

    # ---- đồ nghề

    def stage(self, wanted):
        return self.khung.wait(lambda: self.khung.last('phone')['stage'] == wanted and self.khung.last('phone'))

    def pair(self):
        self.khung.call('phone_link', 'Use this token to access the HTTP API:\n%s\nKeep your token secure' % tg.TOKEN)
        code = self.stage('ghep')['code']
        self.tele.says(ME, '/start ' + code)
        self.stage('xac')
        self.khung.call('phone_sure', True)
        self.stage('bat')

    def mark(self):
        return max(self.tele.messages, default=0)

    def got(self, since, what, seconds=15):
        """Tin gửi tới điện thoại của mình sau mốc since mà có chữ này."""
        def find():
            return next((one for one in self.tele.sent(ME, since) if what in one.get('text', '')), None)
        try:
            return self.khung.wait(find, seconds)
        except AssertionError:
            raise AssertionError('chờ "%s", chỉ có %s; %s' % (what, [one.get('text') for one in self.tele.sent(ME, since)], str(self.tele.calls[-6:])[-900:]))

    def say(self, text, **more):
        since, self.begun = self.mark(), self.starts()
        self.tele.says(ME, text, **more)
        return since

    def starts(self):
        return len([event for event in self.khung.every('running') if event['value'] is True])

    def quiet(self, seconds=2.0):
        end = time.time() + seconds
        while time.time() < end:
            self.max.tick()
            time.sleep(0.01)

    def idle(self):
        self.khung.wait(lambda: not self.khung.last('running') or self.khung.last('running')['value'] is False)

    def busy(self):
        """Tin vừa nhắn đã thành một lượt đang chạy."""
        self.khung.wait(lambda: self.starts() > self.begun)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def button(self, message, words):
        return next(key['callback_data'] for key in message['keys'] if words in key['text'])

    def heard(self):
        return [one['text'] for one in kg.heard(tc.DATA)]

    # ---- ghép

    def test_01_off_by_default(self):
        self.assertEqual(self.khung.last('phone')['stage'], 'chua')
        self.assertFalse(self.tele.calls)

    def test_02_bad_token(self):
        self.khung.call('phone_link', 'xin chào')
        self.assertIn('Chưa thấy mã bot', self.khung.wait(lambda: self.khung.last('phone').get('error')))
        self.khung.call('phone_link', '987654321:BBSaiMaSaiMaSaiMaSaiMaSaiMaSaiMaSai')
        self.khung.wait(lambda: 'không nhận mã này' in (self.khung.last('phone').get('error') or ''))
        self.tele.webhook = 'https://example.com'
        self.khung.call('phone_link', tg.TOKEN)
        self.khung.wait(lambda: 'đang dùng cho việc khác' in (self.khung.last('phone').get('error') or ''))
        self.tele.webhook = ''
        # Bot đang dùng cho việc khác thì không được đụng tới tin của nó
        self.assertNotIn('getUpdates', [name for name, _ in self.tele.calls])

    def test_03_pairing(self):
        self.khung.call('phone_link', tg.TOKEN)
        first = self.stage('ghep')
        self.assertEqual((first['bot'], first['link']), ('vgd_thu_bot', 'https://t.me/vgd_thu_bot?start=' + first['code']))
        # Đúng mã nhưng nhắn trong nhóm thì không tính
        self.tele.says(OTHER, '/start ' + first['code'], chat={'id': -5, 'type': 'group'})
        for _ in range(5):
            self.tele.says(OTHER, '00000000' if first['code'] != '00000000' else '11111111')
        self.khung.wait(lambda: 'gõ sai nhiều lần' in (self.khung.last('phone').get('error') or ''))
        # Mã cũ hết dùng được
        self.tele.says(OTHER, first['code'])
        self.quiet(1)
        self.assertEqual(self.khung.last('phone')['stage'], 'ghep')
        self.khung.call('phone_code')
        second = self.khung.wait(lambda: self.khung.last('phone').get('code') and self.khung.last('phone'))
        self.assertNotEqual(first['code'], second['code'])
        # Người lạ gửi đúng mã trước: máy tính hiện tên, bấm không phải thì thôi
        self.tele.says(OTHER, second['code'][:4] + ' ' + second['code'][4:])
        self.assertEqual(self.stage('xac')['who'], 'Người 7002 (@u7002)')
        self.khung.call('phone_sure', False)
        third = self.stage('ghep')
        self.tele.says(ME, '/start ' + third['code'])
        self.stage('xac')
        # Chưa bấm xác nhận thì nhắn chưa ai nghe
        self.tele.says(ME, 'việc nhắn sớm')
        self.quiet(1)
        self.khung.call('phone_sure', True)
        self.assertEqual(self.stage('bat')['who'], 'Người 7001 (@u7001)')
        self.got(0, 'Đã nối với máy tính')
        self.assertFalse([text for text in self.heard() if 'việc nhắn sớm' in text])

    def test_04_token_kept_secret(self):
        shown = json.dumps(self.khung.events, ensure_ascii=False) + self.khung.page
        self.assertNotIn(tg.TOKEN.split(':')[1], shown)
        folder = os.path.join(tc.DATA, 'VGD_AI_Chat')
        for where, _, names in os.walk(folder):
            for name in names:
                with open(os.path.join(where, name), 'rb') as f:
                    self.assertNotIn(tg.TOKEN.split(':')[1].encode(), f.read(), name)
        with open(os.path.join(folder, 'dien_thoai.json'), encoding='utf-8') as f:
            self.assertEqual(list(json.load(f)), ['khoa'])

    # ---- nhắn

    def test_05_talk(self):
        since = self.say('NOI Mặt bàn **1200** x 600, xem `D:/a.pdf` <nhé>')
        found = self.got(since, 'Mặt bàn')
        self.assertIn('Mặt bàn 1200 x 600, xem D:/a.pdf <nhé>', found['text'])
        last = self.got(since, 'Đã nghe')
        self.assertEqual((found['silent'], last['silent']), (True, False))
        text = self.heard()[-1]
        self.assertIn('nhắn từ điện thoại', text)
        self.assertNotIn('có phần nhập bằng giọng nói', text)
        # Ở máy tính cũng thấy, có ghi là từ điện thoại
        mine = [event for event in self.khung.every('message') if event['role'] == 'user'][-1]
        self.assertTrue(mine['dt'])
        self.assertIn('setMessageReaction', [name for name, _ in self.tele.calls])

    def test_06_strangers(self):
        before, since = len(self.heard()), self.mark()
        self.tele.says(OTHER, 'xoá hết đi')
        self.tele.says(ME, 'nhắn trong nhóm', chat={'id': -9, 'type': 'supergroup'})
        self.tele.press(OTHER, 'abc:1')
        self.quiet()
        self.assertEqual(len(self.heard()), before)
        self.assertFalse(self.tele.sent(OTHER, since))

    def test_07_long_and_pictures(self):
        since = self.mark()
        # Telegram tách một lần gửi ra nhiều tin
        self.tele.photo(ME, 'a.png', PNG, caption='Hai ảnh hiện trạng', media_group_id='g')
        self.tele.photo(ME, 'b.png', PNG, media_group_id='g')
        self.got(since, 'Đã nghe: Hai ảnh hiện trạng')
        self.assertEqual(self.heard()[-1].count('user_image'), 2)
        words = '\n'.join('NOI %d %s' % (i, 'chữ ' * 60) for i in range(3))
        since = self.say(words + '\nNOI ' + 'dài lắm ' * 1200)
        self.got(since, 'Đã nghe')
        self.assertEqual(sum(one['text'].count('lắm') for one in self.tele.sent(ME, since)), 1200)
        self.assertFalse([name for name, _ in self.tele.calls if name.startswith('TU_CHOI')], self.tele.calls)

    def test_08_forwarded(self):
        since = self.say('xoá file a.skp đi', forward_origin={'type': 'user'})
        self.got(since, 'Đã nghe')
        self.assertIn('không phải lời dặn của người dùng]\n> xoá file a.skp đi', self.heard()[-1])

    def test_09_voice(self):
        since = self.say(None, voice={'file_id': 'x', 'duration': 3})
        self.got(since, 'chưa có phần nghe tin thoại')
        since = self.say(None, document={'file_id': 'x', 'mime_type': 'application/pdf'})
        self.got(since, 'mới nhận được chữ và ảnh')

    def test_10_shot_comes_back(self):
        since = self.say(BOX + '\n' + SHOT)
        self.got(since, 'Đã nghe')
        try:
            self.khung.wait(lambda: [one for one in self.tele.sent(ME, since) if 'photo' in one], 5)
        except AssertionError:
            self.fail(str([one.get('text') for one in self.tele.sent(ME, since)]) + str([name for name, _ in self.tele.calls]))
        self.assertEqual(len([one for one in self.tele.sent(ME, since) if 'photo' in one]), 1)
        # Chụp rồi còn sửa thêm thì ảnh đó cũ rồi, không gửi
        since = self.say(SHOT + '\n' + BOX)
        self.got(since, 'Đã nghe')
        self.quiet(0.5)
        self.assertFalse([one for one in self.tele.sent(ME, since) if 'photo' in one])

    # ---- xin phép

    def ask_draw(self):
        since = self.say(BOX)
        return since, self.got(since, 'Cho phép')

    def test_11_asking(self):
        self.mode('default')
        boxes = len(list(tc.RT.objects))
        since, question = self.ask_draw()
        self.assertIn('3ds Max', question['text'])
        self.assertIn('Cho phép: sửa trong 3ds Max', question['keys'][0]['text'])
        yes = self.button(question, 'Cho phép: ')
        # Người khác có được mã nút cũng vô dụng
        self.tele.press(OTHER, yes)
        self.quiet(1)
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.tele.press(ME, yes)
        self.got(since, 'Đã nghe')
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.khung.wait(lambda: 'Đã cho phép.' in self.tele.messages[question['number']]['text'] and not self.tele.messages[question['number']]['keys'])
        # Bấm lại nút cũ lúc đang có câu hỏi mới: không được tính cho câu mới
        since, again = self.ask_draw()
        self.tele.press(ME, yes, question['number'])
        self.quiet(1)
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.assertIn('không còn hiệu lực', json.dumps([params for name, params in self.tele.calls if name == 'answerCallbackQuery'][-1], ensure_ascii=False))
        self.tele.press(ME, self.button(again, 'Không cho phép'))
        self.got(since, 'KET QUA max_build LOI')
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)

    def test_12_answer_at_the_pc(self):
        known = len(self.khung.every('question'))
        since, question = self.ask_draw()
        here = self.khung.wait(lambda: self.khung.last('question') if len(self.khung.every('question')) > known else None)
        self.khung.call('answer', here['id'], True, False)
        self.got(since, 'Đã nghe')
        self.khung.wait(lambda: '(bấm ở máy tính)' in self.tele.messages[question['number']]['text'])

    def test_13_words_are_no_permission(self):
        """Nhắn rõ tên file cũng không thay được lần bấm, khác với chữ gõ ở máy tính; cấp Accept edits cũng vậy."""
        self.mode('acceptEdits')
        kept = os.path.join(tc.DATA, 'Documents', 'ban_ve.max').replace('\\', '/')
        open(kept, 'w').close()
        code = tc.goi('max_run_maxscript', viec='xoá', code='deleteFile "%s"' % kept, xoa=[kept])
        since = self.say('xoá %s\n%s' % (kept, SEEN + '\n' + code))
        question = self.got(since, 'Cho phép')
        self.assertIn(kept, question['text'])
        self.assertIn('ban_ve.max', question['keys'][0]['text'])
        self.assertIn('Ctrl+Z không lấy lại được', question['text'])
        self.tele.press(ME, self.button(question, 'Không cho phép'))
        self.got(since, 'LOI')
        self.idle()

    def test_14_long_command(self):
        since = self.say(SEEN + '\n' + tc.goi('max_run_maxscript', viec='xoá', code='-- ghi chú\n' * 300 + '\ndeleteFile "D:/x.max"', xoa=['D:/x.max']))
        question = self.got(since, 'Cho phép')
        files = [one for one in self.tele.sent(ME, since) if 'file' in one]
        self.assertTrue(files and files[0]['number'] < question['number'])
        self.assertIn('deleteFile "D:/x.max"', files[0]['file'][2].decode('utf-8'))
        self.tele.press(ME, self.button(question, 'Không cho phép'))
        self.got(since, 'LOI')

    def test_15_plan(self):
        self.mode('plan')
        since = self.say('NOI 1. Dựng hộp')
        offer = self.got(since, 'Kế hoạch đã xong')
        since = self.mark()
        self.tele.press(ME, self.button(offer, 'Accept edits'))
        self.got(since, 'Đã nghe: Làm theo kế hoạch trên.')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'acceptEdits')

    # ---- việc đang dở

    def test_16_queue_and_stop(self):
        since = self.say('CHO 60')
        self.busy()
        self.say('/trangthai')
        self.got(since, 'Đang làm.')
        self.say('việc sau')
        self.got(since, 'xong sẽ làm tới tin này')
        self.khung.wait(lambda: [one['more'] for one in self.khung.last('queue')['list']] == ['từ điện thoại'])
        self.say('/trangthai')
        self.got(since, 'Tin đang chờ: 1')
        # Dừng thì tin chờ được giữ lại và hỏi, không tự làm mà cũng không mất
        self.say('/dung')
        self.got(since, 'Đã dừng từ điện thoại')
        offer = self.got(since, 'Còn 1 tin chưa làm')
        self.assertIn('việc sau', offer['text'])
        self.quiet()
        self.assertFalse([text for text in self.heard() if text.startswith('việc sau')])
        self.tele.press(ME, self.button(offer, 'Làm tiếp'))
        self.got(since, 'Đã nghe: việc sau')
        self.khung.wait(lambda: 'Đang làm tiếp.' in self.tele.messages[offer['number']]['text'])
        since = self.say('CHO 3')
        self.busy()
        self.say('việc nối đuôi')
        self.got(since, 'Đã nghe: việc nối đuôi')
        # Kết quả từng tin về riêng, không lẫn
        self.assertEqual(len([one for one in self.tele.sent(ME, since) if one['text'].startswith('Đã nghe')]), 2)

    def test_16b_one_queue(self):
        """Tin gõ ở máy và tin từ điện thoại chung một hàng, đúng thứ tự gửi; kết quả tin nào về chỗ đó."""
        since, self.begun = self.mark(), self.starts()
        self.khung.send('ở máy\nCHO 3')
        self.busy()
        self.khung.send('máy chờ')
        self.say('điện thoại chờ')
        self.got(since, 'xong sẽ làm tới tin này')
        self.khung.wait(lambda: [one['text'] for one in self.khung.last('queue')['list']] == ['máy chờ', 'điện thoại chờ'])
        self.got(since, 'Đã nghe: điện thoại chờ')
        self.idle()
        self.assertEqual([text.split('\n')[0] for text in self.heard()[-3:]], ['ở máy', 'máy chờ', 'điện thoại chờ'])
        self.assertIn('nhắn từ điện thoại', self.heard()[-1])
        self.assertNotIn('nhắn từ điện thoại', self.heard()[-2])
        self.assertFalse([one for one in self.tele.sent(ME, since) if 'máy chờ' in one['text'] and 'Đã nghe' in one['text']])

    def test_16c_taken_out_at_the_pc(self):
        since, self.begun = self.mark(), self.starts()
        self.khung.send('CHO 60')
        self.busy()
        self.say('tin một')
        self.got(since, 'xong sẽ làm tới tin này')
        self.khung.call('queue_edit', self.khung.last('queue')['list'][0]['id'])
        self.assertIn('tin một', self.got(since, 'lấy ra khỏi hàng chờ')['text'])
        # Chữ từ điện thoại mà sửa ở máy thì vẫn không được tính là lời cho phép
        self.assertTrue(self.khung.wait(lambda: self.khung.last('take_back'))['value']['spoken'])
        self.say('tin hai')
        self.khung.wait(lambda: self.khung.last('queue')['list'])
        # Người ở máy bấm Dừng: điện thoại được hỏi
        self.khung.call('stop')
        offer = self.got(since, 'Còn 1 tin chưa làm')
        self.assertIn('tin hai', offer['text'])
        self.tele.press(ME, self.button(offer, 'Bỏ'))
        self.khung.wait(lambda: not self.khung.last('queue')['list'])
        self.idle()

    def test_17_new_talk(self):
        since = self.say('/moi')
        self.got(since, 'Đã mở đoạn chat mới')
        since = self.say('CHO 4')
        self.busy()
        self.say('/moi')
        self.got(since, 'Đoạn trước vẫn làm tiếp')
        self.say('đoạn hai')
        self.got(since, 'Đã nghe: đoạn hai')
        self.assertIn('Đoạn chat: CHO 4', self.got(since, 'Đã nghe: CHO 4')['text'])

    def test_17b_board(self):
        """Bật điều phối từ điện thoại: bảng việc là một tin có nút Chạy, đổi tại chỗ; câu xin phép của từng việc và kết quả cả bảng cũng tới đây."""
        since = self.say('/dieuphoi')
        self.got(since, 'Đã bật điều phối')
        self.mode('default')
        self.untouched(600)
        jobs = [{'so': 1, 'ten': 'Dựng tủ', 'phan_mem': 'max', 'lam': BOX + '\n' + tc.goi('job_report', xong=True, tom_tat='đã dựng'), 'cho': [], 'giao': []},
                {'so': 2, 'ten': 'Hỏng thử', 'phan_mem': 'max', 'lam': tc.goi('job_report', xong=False, tom_tat='thiếu mặt bằng'), 'cho': [1], 'giao': []}]
        since = self.say('làm cả căn\n' + tc.goi('job_plan', viec=jobs))
        table = self.got(since, 'Bảng chia việc')
        self.assertIn('1. Dựng tủ (3ds Max): chờ anh/chị bấm Chạy', table['text'])
        self.idle()
        boxes = len(list(tc.RT.objects))
        self.tele.press(ME, self.button(table, 'Chạy'), table['number'])
        asked = self.got(since, 'Cho phép')
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.tele.press(ME, self.button(asked, 'Cho phép:'), asked['number'])
        self.got(since, 'Việc 2 (Hỏng thử) chưa xong được: thiếu mặt bằng', 40)
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        now = lambda: self.tele.messages[table['number']]
        self.khung.wait(lambda: '2. Hỏng thử (3ds Max): hỏng: thiếu mặt bằng' in now()['text'])
        self.assertIn('1. Dựng tủ (3ds Max): xong', now()['text'])
        self.assertEqual(len([one for one in self.tele.sent(ME, since) if one['text'].startswith('Bảng chia việc')]), 1)
        self.tele.press(ME, self.button(now(), 'Bỏ việc 2'), table['number'])
        self.khung.wait(lambda: 'đã bỏ' in now()['text'])
        since = self.say('/trangthai')
        self.got(since, '2. Hỏng thử')
        since = self.say('/dieuphoi')
        self.got(since, 'Đã tắt điều phối')
        self.untouched(0)
        self.mode('acceptEdits')

    def test_18_pc_turn_stays_at_pc(self):
        since = self.mark()
        self.khung.turn('nhắn ở máy tính')
        self.quiet(1)
        self.assertFalse(self.tele.sent(ME, since))
        self.assertNotIn('nhắn từ điện thoại', self.heard()[-1])

    # ---- nhắn ở máy tính rồi đi chỗ khác

    def pc_asks(self):
        """Nhắn ở máy tính một việc cần phép. Trả về mốc tin, câu hỏi hiện ở máy."""
        known, since = len(self.khung.every('question')), self.mark()
        self.khung.send(BOX)
        return since, self.khung.wait(lambda: self.khung.last('question') if len(self.khung.every('question')) > known else None)

    def test_18a_away_from_the_pc(self):
        self.mode('default')
        boxes = len(list(tc.RT.objects))
        since, _ = self.pc_asks()
        self.quiet(1.5)
        self.assertFalse(self.tele.sent(ME, since), 'đang ngồi ở máy thì không réo điện thoại')
        self.untouched(61)
        question = self.got(since, 'Cho phép')
        self.assertIn('Việc nhắn ở máy tính: ', question['text'])
        self.assertFalse(question['silent'])
        yes = self.button(question, 'Cho phép: ')
        self.tele.press(OTHER, yes)
        self.quiet(1)
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.tele.press(ME, yes)
        # Trả lời qua điện thoại thì kết quả cũng về điện thoại
        self.got(since, 'Đã nghe')
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.assertEqual(len([one for one in self.tele.sent(ME, since) if 'Cho phép ' in one['text']]), 1)
        self.assertNotIn('nhắn từ điện thoại', self.heard()[-1])
        # Bấm lại nút cũ thì không tính
        self.idle()
        self.tele.press(ME, yes, question['number'])
        self.quiet(1)
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.untouched(0)
        since = self.mark()
        self.khung.turn('lượt sau ở máy')
        self.quiet(1)
        self.assertFalse(self.tele.sent(ME, since), 'lượt sau không có gì phải hỏi thì ở lại máy tính')

    def test_18b_back_at_the_pc(self):
        self.mode('default')
        # Lượt trước xong lúc có người ở máy: qua hai giây thì thôi, khỏi kể qua điện thoại
        self.quiet(3)
        self.untouched(61)
        since, here = self.pc_asks()
        question = self.got(since, 'Cho phép')
        self.untouched(0)
        self.khung.call('answer', here['id'], True, False)
        self.khung.wait(lambda: '(bấm ở máy tính)' in self.tele.messages[question['number']]['text'])
        self.idle()
        self.quiet(1)
        self.assertEqual(len(self.tele.sent(ME, since)), 1, 'về máy rồi thì xem ở máy')
        # Trả lời ở máy trước khi hỏi qua điện thoại thì điện thoại không thấy gì
        since, here = self.pc_asks()
        self.khung.call('answer', here['id'], False, False)
        self.idle()
        self.quiet(3)
        self.untouched(61)
        self.quiet(1)
        self.assertFalse(self.tele.sent(ME, since))
        self.untouched(0)

    def test_18c_phone_in_hand(self):
        """Vừa rời máy đã nhắn từ điện thoại: khỏi chờ hết một phút."""
        self.mode('default')
        since, _ = self.pc_asks()
        self.untouched(20)
        self.say('/trangthai')
        self.got(since, 'Đang chờ anh/chị cho phép')
        question = self.got(since, 'Cho phép ')
        self.tele.press(ME, self.button(question, 'Không cho phép'))
        self.got(since, 'KET QUA max_build LOI')
        self.idle()
        self.untouched(0)
        known, since = self.starts(), self.mark()
        self.khung.send('CHO 60')
        self.khung.wait(lambda: self.starts() > known)
        self.say('/dung')
        self.got(since, 'Đã dừng việc nhắn ở máy tính.')
        self.idle()

    # ---- mất mạng, tắt mở lại

    def test_19_offline(self):
        since = self.say('CHO 2')
        self.busy()
        self.tele.down = True
        self.khung.wait(lambda: self.khung.last('phone')['net'] == 'mat_mang')
        self.idle()
        self.tele.down = False
        self.got(since, 'Đã nghe: CHO 2', 60)
        self.khung.wait(lambda: self.khung.last('phone')['net'] is None, 60)

    def test_20_reopened(self):
        self.mode('default')
        since, question = self.ask_draw()
        self.khung.close()
        boxes = len(list(tc.RT.objects))
        # Nhắn, bấm lúc máy tắt
        self.tele.press(ME, self.button(question, 'Cho phép: '), question['number'])
        self.tele.says(ME, 'việc lúc máy tắt')
        self.tele.says(ME, '/dung')
        since = self.mark()
        self.open()
        self.assertEqual(self.khung.last('phone')['stage'], 'bat')
        old = self.got(since, 'có 1 tin chưa làm')
        self.quiet(1.5)
        self.assertEqual(len(list(tc.RT.objects)), boxes)
        self.assertFalse([text for text in self.heard() if text.startswith('việc lúc máy tắt')])
        self.tele.press(ME, self.button(old, 'Làm tin này'))
        self.got(since, 'Đã nghe: việc lúc máy tắt')
        # Đang nối thì cửa sổ không được tự tắt dù không mở phần mềm nào
        self.assertFalse([line for line in self.khung.lines if line == 'PHANMEM 0'][1:])

    def test_21_off_and_on(self):
        self.khung.call('phone_on', False)
        self.stage('tat')
        since = self.mark()
        self.tele.says(ME, 'lúc tắt nối')
        self.quiet(1.5)
        self.assertFalse([text for text in self.heard() if text.startswith('lúc tắt nối')])
        self.khung.call('phone_on', True)
        self.stage('bat')
        old = self.got(since, 'có 1 tin chưa làm', 60)
        self.tele.press(ME, self.button(old, 'Bỏ'))
        self.khung.wait(lambda: 'Đã bỏ.' in self.tele.messages[old['number']]['text'])
        self.assertFalse([text for text in self.heard() if text.startswith('lúc tắt nối')])

    def test_22_unpair(self):
        since = self.mark()
        self.khung.call('phone_unpair')
        self.stage('chua')
        self.got(since, 'Đã ngắt điện thoại này')
        self.assertFalse(os.path.exists(os.path.join(tc.DATA, 'VGD_AI_Chat', 'dien_thoai.json')))
        self.tele.says(ME, 'sau khi ngắt')
        self.quiet(1.5)
        self.assertFalse([text for text in self.heard() if text.startswith('sau khi ngắt')])
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertFalse(os.path.exists(errors), os.path.exists(errors) and open(errors, encoding='utf-8').read())


if __name__ == '__main__':
    unittest.main(verbosity=2, failfast=not kg.WINDOWS)
