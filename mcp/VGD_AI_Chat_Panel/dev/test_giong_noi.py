"""Nói thay vì gõ, ở khung chat và tin thoại Telegram; bot đọc trả lời; và nút xoá tất cả đoạn chat cũ. Khung chat là thật; Telegram, chương trình nghe, đọc (nghe_gia.py, doc_gia.py) và Claude Code là giả.

Linux: python3 dev/test_giong_noi.py        Windows: python dev/test_giong_noi.py <thư mục đã cài>   (test_windows.py gọi)
"""
import base64
import gzip
import hashlib
import http.server
import json
import os
import sys
import threading
import time
import unittest

import test_dien_thoai as td
from test_dien_thoai import ME, kg, tc

PACK = gzip.compress(b'goi gia', mtime=0)
CHATS = os.path.join(tc.DATA, 'VGD_AI_Chat', 'chats')


class Pack(http.server.BaseHTTPRequestHandler):
    """Máy chủ giả giữ gói tiếng Việt."""
    asked, down = [], False

    def do_GET(self):
        self.asked.append(self.path)
        body = b'' if self.down else PACK
        self.send_response(503 if self.down else 200)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


class Voice(td.Phone):
    @classmethod
    def setUpClass(cls):
        server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Pack)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        os.environ['VGD_TEST_NGHE'] = 'http://127.0.0.1:%d' % server.server_port
        os.environ['VGD_TEST_NGHE_SHA'] = hashlib.sha256(PACK).hexdigest()
        os.environ['VGD_TEST_PYTHON'] = sys.executable
        os.environ['VGD_TEST_DOC'] = os.path.join(tc.DATA, 'da_doc.jsonl')
        settings = os.path.join(tc.DATA, 'VGD_AI_Chat', 'settings.json')
        with open(settings, encoding='utf-8') as f:
            now = json.load(f)
        with open(settings, 'w', encoding='utf-8') as f:
            json.dump(dict(now, allow_full=True), f)
        super().setUpClass()

    def setUp(self):
        super().setUp()
        if self.khung.last('phone')['stage'] != 'bat':
            self.pair()

    # ---- đồ nghề

    def speak(self, words, **more):
        """Gửi tin thoại mà máy sẽ nghe ra chữ này."""
        name = 'thoai_%d.oga' % len(self.tele.files)
        self.tele.files[name] = b'OggS' + words.encode()
        return self.say(None, voice={'file_id': name, 'duration': 4, 'mime_type': 'audio/ogg', 'file_size': 9000}, **more)

    def talk(self, words, number='7'):
        """Thu trong khung chat rồi bấm Nói xong."""
        self.khung.events = [one for one in self.khung.events if one['type'] != 'voice']
        self.khung.call('voice_sound', number, base64.b64encode(words.encode()).decode())
        return self.khung.wait(lambda: self.khung.last('voice'))

    def turns(self):
        return len(self.heard())

    def press(self, message, words):
        self.tele.press(ME, self.button(self.tele.messages[message['number']], words), message['number'])

    def shows(self, message, words):
        self.khung.wait(lambda: words in self.tele.messages[message['number']]['text'])

    # ---- khung chat

    def test_01_asks_before_the_download(self):
        self.khung.call('voice', False)
        asked = self.khung.wait(lambda: self.khung.last('voice'))
        self.assertEqual((asked['state'], asked['mb']), ('xin', 39))
        self.assertFalse(Pack.asked, 'chưa đồng ý thì chưa tải')
        Pack.down = True
        self.khung.call('voice', True)
        self.khung.wait(lambda: self.khung.last('voice')['state'] == 'hong')
        self.assertIn('Chưa tải được gói tiếng Việt', self.khung.last('voice')['chu'])
        Pack.down = False
        self.khung.call('voice', True)
        self.khung.wait(lambda: self.khung.last('voice')['state'] == 'thu')
        asked = len(Pack.asked)
        self.khung.call('voice', False)
        self.quiet(0.5)
        self.assertEqual((self.khung.last('voice')['state'], len(Pack.asked)), ('thu', asked), 'tải một lần thôi')

    def test_02_words_and_numbers(self):
        before = self.turns()
        said = self.talk('NOI:mở sờ két up vẽ tủ cao 2400 rộng 126600')
        self.assertEqual((said['state'], said['id'], said['chu'], said['so']), ('xong', '7', 'Mở SketchUp vẽ tủ cao 2400 rộng 126600', ['2400', '126600']))
        self.assertEqual(self.talk('im lặng')['chu'], '')
        self.assertIn('tệp bị hỏng', self.talk('HONG:')['chu'])
        self.quiet(0.5)
        self.assertEqual(self.turns(), before, 'không bao giờ tự gửi')
        left = [name for run in os.listdir(os.path.join(tc.DATA, 'VGD_AI_Chat')) if run.startswith('run_') for name in os.listdir(os.path.join(tc.DATA, 'VGD_AI_Chat', run)) if name.startswith('nghe_')]
        self.assertFalse(left, 'nghe xong thì xoá tệp tiếng')

    # ---- Telegram

    def test_10_no_numbers_goes_straight(self):
        since = self.speak('NOI:trong ba đê mác đổi sàn sang gỗ sồi')
        self.got(since, 'Nghe được: Trong 3ds Max đổi sàn sang gỗ sồi')
        self.got(since, 'Đã nghe: ')
        self.idle()
        self.assertIn('Trong 3ds Max đổi sàn sang gỗ sồi', self.heard()[-1])

    def test_11_numbers_wait_for_a_yes_even_in_full_access(self):
        self.khung.call('pick_mode', 'toanQuyen')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'toanQuyen')
        before = self.turns()
        since = self.speak('NOI:vẽ tủ cao 2400 rộng 126600')
        ask = self.got(since, 'Soi lại số giúp')
        self.assertIn('Vẽ tủ cao 2400 rộng 126600', ask['text'])
        self.quiet(1.5)
        self.assertEqual(self.turns(), before, 'chưa bấm thì chưa làm')
        self.press(ask, 'Đúng, làm đi')
        self.got(since, 'Đã nghe: ')
        self.shows(ask, 'Đúng, đang làm')
        self.idle()
        self.assertEqual(self.turns(), before + 1)
        self.mode('acceptEdits')

    def test_12_fixed_by_typing(self):
        before = self.turns()
        since = self.speak('NOI:vẽ tủ cao 2400 rộng 126600')
        ask = self.got(since, 'Soi lại số giúp')
        self.quiet(0.3)
        self.say('rộng 1200, sâu 600')
        self.shows(ask, 'Đã nhận lời sửa')
        self.got(since, 'Đã nghe: ')
        self.idle()
        self.assertIn('Vẽ tủ cao 2400 rộng 126600', self.heard()[-1])
        self.assertIn('sửa: rộng 1200, sâu 600]', self.heard()[-1])
        self.assertEqual(self.turns(), before + 1)
        self.assertFalse(self.tele.messages[ask['number']]['keys'])

    def test_13_fixed_by_speaking_then_yes(self):
        before = self.turns()
        since = self.speak('NOI:vẽ tủ rộng 126600')
        first = self.got(since, 'Soi lại số giúp')
        since = self.speak('NOI:không phải, rộng một nghìn hai')
        second = self.got(since, 'một nghìn hai')
        self.assertIn('Vẽ tủ rộng 126600', second['text'])
        self.shows(first, 'Gộp vào tin dưới')
        self.quiet(0.5)
        self.assertEqual(self.turns(), before)
        self.say('đúng rồi')
        self.got(since, 'Đã nghe: ')
        self.idle()
        self.assertEqual(self.turns(), before + 1)
        self.assertIn('Không phải, rộng một nghìn hai', self.heard()[-1])

    def test_14_deleting_and_dropping(self):
        before = self.turns()
        since = self.speak('NOI:xoá hết mấy cái ghế')
        self.press(self.got(since, 'Có lời xoá hoặc đè'), 'Bỏ')
        since = self.speak('NOI:vẽ tủ cao 2400')
        ask = self.got(since, 'Soi lại số giúp')
        self.quiet(0.3)
        self.say('sai rồi')
        self.shows(ask, 'Đã bỏ')
        self.quiet(1.5)
        self.assertEqual(self.turns(), before)

    def test_15_short_orders(self):
        before = self.turns()
        since = self.speak('NOI:Bot đang làm gì?')
        self.got(since, 'Nghe được: Bot đang làm gì?')
        self.got(since, 'Đang rảnh')
        since = self.speak('NOI:vẽ tủ cao 2400')
        ask = self.got(since, 'Soi lại số giúp')
        self.quiet(0.3)
        self.say('/dung')
        self.shows(ask, 'Đã bỏ')
        self.quiet(1)
        self.assertEqual(self.turns(), before)

    def test_16_forwarded_is_not_an_order(self):
        since = self.speak('NOI:đổi sàn sang gỗ', forward_origin={'type': 'user'})
        self.got(since, 'Đã nghe: ')
        self.idle()
        self.assertIn('[Tin chuyển tiếp từ người khác', self.heard()[-1])

    def test_17_what_cannot_be_heard(self):
        since = self.speak('HONG:')
        self.got(since, 'tệp bị hỏng')
        since = self.speak('im lặng')
        self.got(since, 'Không nghe ra lời nào')
        since = self.say(None, voice={'file_id': 'mat', 'duration': 4})
        self.got(since, 'Không tải được tin thoại')
        since = self.say(None, voice={'file_id': 'x', 'duration': 900})
        self.got(since, 'dài quá 10 phút')
        since = self.say(None, video_note={'file_id': 'x', 'duration': 3})
        self.got(since, 'Chỉ nghe được tin thoại của Telegram')

    # ---- đọc thành tiếng

    def spoken(self):
        """[giọng, lời] mà chương trình đọc đã được nhờ."""
        try:
            with open(os.environ['VGD_TEST_DOC'], encoding='utf-8') as f:
                return [json.loads(line) for line in f]
        except OSError:
            return []

    def test_20_off_until_the_voice_is_there(self):
        now = self.khung.last('read_set')
        self.assertEqual((now['able'], now['on'], now['stage'], now['mb'], now['voice'], len(now['voices'])), (True, False, 'chua', 97, 'Ngọc Trân', 6))
        self.khung.turn('CHO 0.1\nmột')
        self.quiet(0.5)
        self.assertFalse(self.spoken())
        asked = len(Pack.asked)
        self.khung.call('read_on', True, False)
        self.quiet(0.5)
        self.assertEqual(len(Pack.asked), asked, 'chưa đồng ý thì chưa tải')
        Pack.down = True
        self.khung.call('read_on', True, True)
        self.khung.wait(lambda: 'Chưa tải được giọng đọc' in (self.khung.last('read_set')['error'] or ''))
        Pack.down = False
        self.khung.call('read_on', True, True)
        self.khung.wait(lambda: self.khung.last('read_set')['stage'] == 'san' and self.khung.last('read_set')['on'])
        self.khung.wait(lambda: self.khung.last('read'))
        self.assertIn('Dạ, em đọc bằng giọng này', self.spoken()[-1][1])

    def test_21_reads_the_answer(self):
        since = len(self.khung.events)
        self.khung.turn('x\nNOI Em xem đã.\nCUOI Xong **tủ**, cao 2400 mm.')
        self.khung.wait(lambda: self.spoken()[-1] == ['Ngọc Trân', 'Xong tủ, cao 2400 mi li mét.'])
        self.khung.wait(lambda: [one for one in self.khung.events[since:] if one['type'] == 'read'])
        read = self.khung.last('read')
        self.assertIs(read['first'], True)
        self.assertEqual(base64.b64decode(read['sound'])[:4], b'RIFF')
        self.khung.call('read_voice', 'Quang Sơn')
        self.khung.wait(lambda: self.spoken()[-1][0] == 'Quang Sơn')
        self.khung.call('read_voice', 'giọng lạ')
        self.quiet(0.3)
        self.assertEqual(self.khung.last('read_set')['voice'], 'Quang Sơn')

    def test_22_long_answer_in_parts_and_stop(self):
        count = len(self.spoken())
        self.khung.turn('x\nCUOI ' + 'Câu này khá dài để thử cho biết. ' * 40)
        self.khung.wait(lambda: self.spoken()[-1][1].endswith('Phần còn lại xem trong khung chat.'))
        self.assertGreater(len(self.spoken()) - count, 2)
        self.quiet(0.5)
        count = len(self.spoken())
        self.khung.turn('x\nCUOI ' + 'Câu này khá dài để thử cho biết. ' * 40)
        self.khung.call('read_stop')
        self.quiet(1)
        self.assertLess(len(self.spoken()) - count, 3, 'bấm dừng thì thôi làm các đoạn sau')

    def test_23_mute_stays_and_phone_is_silent(self):
        count = len(self.spoken())
        since = self.say('nhắn từ điện thoại')
        self.got(since, 'Đã nghe: nhắn từ điện thoại')
        self.idle()
        self.quiet(0.5)
        self.assertEqual(len(self.spoken()), count, 'việc từ điện thoại thì không đọc ở máy')
        self.khung.call('read_on', False)
        self.khung.wait(lambda: self.khung.last('read_set')['on'] is False)
        self.khung.turn('một')
        self.quiet(0.5)
        self.assertEqual(len(self.spoken()), count)
        self.khung.call('read_on', True)
        self.khung.wait(lambda: self.khung.last('read_set')['on'] is True)
        self.khung.turn('x\nHONG lỗi thử')
        self.quiet(0.5)
        self.assertEqual(len(self.spoken()), count, 'lượt hỏng thì không đọc')

    # ---- xoá tất cả đoạn chat cũ

    def write(self, name, **data):
        with open(os.path.join(CHATS, name + '.json'), 'w', encoding='utf-8') as f:
            json.dump(dict({'id': name, 'sessions': {}, 'log': [{'role': 'user', 'text': 'việc ' + name}], 'old': []}, **data), f)

    def test_30_clears_everything_old(self):
        since = self.say('đoạn đang mở')
        self.got(since, 'Đã nghe: đoạn đang mở')
        self.idle()
        here = {name for name in os.listdir(CHATS)}
        for i in range(70):
            self.write('cu%d' % i)
        self.write('cu_co_cat', old=[{'at': '1', 'log': [{'role': 'user', 'text': 'a'}]}, {'at': '2', 'log': [{'role': 'user', 'text': 'b'}]}])
        self.write('dangchay')
        with open(os.path.join(CHATS, 'chiduong.json'), 'w') as f:
            json.dump({'chuyen': 'dangchay.json'}, f)
        # Chương trình khác đang trả lời trong đoạn đó: mượn số tiến trình của chính bài test
        others = os.path.join(tc.DATA, 'VGD_AI_Chat', 'dang_chay')
        os.makedirs(others, exist_ok=True)
        with open(os.path.join(others, '%d.json' % os.getpid()), 'w') as f:
            json.dump({'pid': os.getpid(), 'app': 'su', 'id': 'x', 'tep': 'dangchay.json', 'ten': 'x', 'state': 'work', 'at': int(time.time())}, f)
        kept = os.path.join(tc.DATA, 'VGD_AI_Chat', 'sao_luu')
        os.makedirs(kept, exist_ok=True)
        open(os.path.join(kept, 'ban_cu.skp'), 'w').close()
        self.khung.call('clear_old', False)
        ask = self.khung.wait(lambda: self.khung.last('clear_old'))
        self.assertGreaterEqual(ask['count'], 73)
        self.assertEqual(ask['busy'], 1)
        self.assertTrue(os.path.exists(os.path.join(CHATS, 'cu1.json')), 'mới hỏi thì chưa xoá')
        self.khung.call('clear_old', True)
        self.khung.wait(lambda: 'Đã xoá %d đoạn chat cũ. Giữ lại 1 đoạn đang làm dở.' % ask['count'] in [one['text'] for one in self.khung.every('message')])
        left = set(os.listdir(CHATS))
        self.assertTrue({'dangchay.json', 'chiduong.json'} <= left, left)
        self.assertEqual(len(left), 3, left)
        self.assertTrue(left - {'dangchay.json', 'chiduong.json'} <= here)
        self.assertTrue(os.path.exists(os.path.join(kept, 'ban_cu.skp')))
        state = self.khung.last('state')
        self.assertEqual([one['title'] for one in state['old']], ['việc dangchay'])
        self.assertIn('đoạn đang mở', json.dumps(state['log'], ensure_ascii=False))
        os.remove(os.path.join(others, '%d.json' % os.getpid()))
        self.khung.call('clear_old', True)
        self.khung.wait(lambda: self.khung.last('state')['old'] == [])

    def test_31_keeps_what_is_running(self):
        """Đoạn đang chạy ở ô khác thì giữ, ô rảnh thì đóng rồi xoá."""
        since = self.say('đoạn rảnh')
        self.got(since, 'Đã nghe: đoạn rảnh')
        self.idle()
        self.khung.call('send', 'CHO 6\nNOI chạy xong', [], False, self.khung.last('state')['tab'], [], [], None, None)
        self.busy()
        running = self.khung.last('rooms')['now']
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('rooms')['now'] != running)
        self.khung.call('clear_old', False)
        self.khung.wait(lambda: self.khung.last('clear_old')['busy'] == 1)
        self.khung.call('clear_old', True)
        self.quiet(1)
        self.assertEqual([room['id'] for room in self.khung.last('rooms')['list'] if room['id'] == running], [running])
        self.khung.call('room', running)
        self.khung.wait(lambda: 'chạy xong' in self.khung.said()[-1:] or 'chạy xong' in json.dumps(self.khung.last('state')['log'], ensure_ascii=False))

    def test_99_no_errors(self):
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertFalse(os.path.exists(errors), os.path.exists(errors) and open(errors, encoding='utf-8').read())


# Chỉ mượn đồ nghề của Phone, không chạy lại các bài của nó
for name in dir(td.Phone):
    if name.startswith('test_') and name not in vars(Voice):
        setattr(Voice, name, None)

if __name__ == '__main__':
    unittest.main(defaultTest='Voice', verbosity=2)
