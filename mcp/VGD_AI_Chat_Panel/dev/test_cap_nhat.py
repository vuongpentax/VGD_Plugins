"""Báo có bản mới và nút Cập nhật, ở trang và trên Telegram, bằng khung chat thật; GitHub, Telegram, trình cài, 3ds Max và Claude Code là giả. Việc cài thật: test_cap_nhat_windows.py, test_cap_nhat.rb.

Linux: python3 dev/test_cap_nhat.py        Windows: python dev/test_cap_nhat.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import re
import sys
import time
import unittest

import github_gia
import khung_gia as kg
import test_dien_thoai as td
from test_dien_thoai import ME, OTHER, tc

VERSION = re.search(r"VERSION = '([^']+)'", (kg.repo / 'plugins/VGD_AI_Chat/runtime/vgd_ai_chat/version.rb').read_text(encoding='utf-8')).group(1)
NEW, NEWER = '9.0.0-beta.1', '9.0.0-beta.2'


class Updates(td.Phone):
    @classmethod
    def setUpClass(cls):
        cls.hub = github_gia.GitHub()
        os.environ['VGD_TEST_GITHUB'] = cls.hub.base
        os.environ['VGD_TEST_CAP_NHAT'] = os.path.join(tc.DATA, 'viec_giao.jsonl')
        if tc.INSTALLED:
            os.environ['VGD_TEST_APP'] = os.path.join(tc.INSTALLED, 'app').replace('\\', '/')
        cls.folder = os.path.join(tc.DATA, 'VGD_AI_Chat', 'cap_nhat')
        super().setUpClass()

    # ---- đồ nghề

    @property
    def now(self):
        return self.khung.last('update')

    def at(self, stage, seconds=20):
        try:
            return self.khung.wait(lambda: self.now['stage'] == stage and self.now, seconds)
        except AssertionError:
            raise AssertionError('chờ %s, đang là %s' % (stage, self.now))

    @staticmethod
    def orders():
        try:
            with open(os.environ['VGD_TEST_CAP_NHAT'], encoding='utf-8') as f:
                return [json.loads(line) for line in f]
        except OSError:
            return []

    @classmethod
    def running(cls, *names):
        with open(os.environ['VGD_TEST_CAP_NHAT'] + '.dang_mo', 'w') as f:
            f.write('\n'.join(names))

    def result(self, **more):
        """Trình cài ghi kết quả."""
        with open(os.path.join(self.folder, 'ket_qua.moi'), 'w', encoding='utf-8') as f:
            json.dump(more, f)
        os.replace(os.path.join(self.folder, 'ket_qua.moi'), os.path.join(self.folder, 'ket_qua.json'))

    def reopen(self):
        self.khung.close()
        self.open()
        self.khung.wait(lambda: self.now)

    def settings(self, **more):
        path = os.path.join(tc.DATA, 'VGD_AI_Chat', 'settings.json')
        with open(path, encoding='utf-8') as f:
            found = json.load(f)
        if more:
            with open(path, 'w', encoding='utf-8') as f:
                json.dump(dict(found, **more), f)
        return found

    def connected(self):
        """Vừa mở lại thì lần hỏi của khung chat trước còn treo bên Telegram; lệnh nhắn lúc đó là tin tồn nên bị bỏ."""
        end = time.time() + 45
        while time.time() < end:
            since = self.mark()
            self.tele.says(ME, '/trogiup')
            self.quiet(1.5)
            if self.tele.sent(ME, since):
                return
        self.fail('khung chat không nghe Telegram')

    def quits(self):
        return self.khung.wait(lambda: 'TAT' in self.khung.lines, 30)

    # ---- bài

    def test_01_nothing_new(self):
        self.at('moi')
        self.assertEqual((self.now['now'], self.now['new'], self.now['trial']), (VERSION, None, '-' in VERSION))
        path, heads = self.hub.asked[0]
        self.assertEqual(path, '/repos/vuongpentax/VGD_Plugins/releases?per_page=100')
        # Không gửi gì của người dùng
        self.assertLessEqual({name.lower() for name in heads}, {'host', 'user-agent', 'accept', 'accept-encoding', 'connection'})
        self.assertNotIn('Authorization', heads)
        self.assertFalse([one for one in self.khung.notices() if one['loai'] == 'moi'])

    def test_02_offline(self):
        self.hub.code = 403
        self.khung.call('update_check')
        self.assertIn('GitHub đang bận', self.khung.wait(lambda: self.now['error']))
        self.hub.code = 200
        self.khung.call('update_check')
        self.assertIsNone(self.at('moi')['error'])

    def test_03_new_version_told_once(self):
        self.pair()
        self.hub.publish(NEW)
        since = self.mark()
        self.reopen()
        self.assertEqual(self.at('co')['new']['version'], NEW)
        self.assertEqual(self.now['new']['notes'], ['Thêm cái mới', 'Sửa cái cũ'])
        told = self.khung.wait(lambda: [one for one in self.khung.notices() if one['loai'] == 'moi'])
        self.assertIn(NEW, told[0]['tua'])
        offer = self.got(since, 'có bản ' + NEW)
        self.assertEqual([key['text'] for key in offer['keys']], ['Cập nhật', 'Để sau'])
        # Mở lại thì trang vẫn nhắc, nhưng không réo thông báo với Telegram nữa
        since = self.mark()
        self.reopen()
        self.at('co')
        self.quiet(1.5)
        self.assertFalse([one for one in self.khung.notices() if one['loai'] == 'moi'] + self.tele.sent(ME, since))
        # Chưa ai bấm thì không tải, không cài gì
        self.assertFalse(self.orders())
        self.assertFalse([path for path, _ in self.hub.asked if 'download' in path])

    def test_04_later(self):
        self.khung.call('update_later')
        self.khung.wait(lambda: self.now['quiet'])
        self.reopen()
        self.assertTrue(self.at('co')['quiet'])
        # Bản khác nữa thì lại nhắc
        self.hub.publish(NEWER)
        self.khung.call('update_check')
        self.khung.wait(lambda: self.now['new']['version'] == NEWER and not self.now['quiet'])

    def test_05_wrong_file_is_refused(self):
        name = next(name for name in self.hub.files if NEWER in name)
        good, self.hub.files[name] = self.hub.files[name], github_gia.small_pack(NEWER) + b'x'
        self.khung.call('update_go')
        self.assertIn('không khớp mã kiểm tra', self.khung.wait(lambda: self.now['error']))
        self.assertEqual(self.now['stage'], 'co')
        self.assertFalse(self.orders())
        self.hub.files[name] = good

    def test_06_waits_for_the_bot(self):
        """Bot đang làm dở thì chờ, bỏ được; không cắt ngang."""
        self.khung.send('CHO 5')
        self.khung.wait(lambda: self.khung.last('running') and self.khung.last('running')['value'])
        self.khung.call('update_go')
        self.at('hen')
        self.assertTrue(self.khung.last('running')['value'])
        self.khung.call('update_cancel')
        self.at('co')
        self.idle()
        self.quiet(4)
        self.assertFalse(self.orders())

    def test_07_installer_blocked(self):
        mark = os.environ['VGD_TEST_CAP_NHAT'] + '.chan'
        open(mark, 'w').close()
        self.khung.call('update_go')
        self.assertIn('Chưa mở được trình cài', self.khung.wait(lambda: self.now['error']))
        self.assertNotIn('TAT', self.khung.lines)
        os.remove(mark)
        os.remove(os.environ['VGD_TEST_CAP_NHAT'])

    def test_08_update_from_the_page(self):
        self.khung.call('draft', 'đang gõ dở', [], False, self.khung.last('state')['tab'], [], None)
        self.khung.call('update_go')
        self.at('cai')
        self.quits()
        order = self.orders()[-1]
        self.assertEqual((order['tu'], order['len'], order['boi'], order['mo'], order['goi']), (VERSION, NEWER, 'may', 'desktop', 'goi_' + NEWER))
        self.assertIn(self.khung.process.pid, order['pid'])
        self.assertEqual(order['tep'], ['CAI_DAT.BAT', 'tep_cai'])
        self.assertEqual(order['nhap']['text'], 'đang gõ dở')
        # Trình cài mở khung chat mới, chờ nó báo sống rồi ghi kết quả
        self.khung.close()
        self.open()
        self.khung.call('update_page')
        alive = os.path.join(self.folder, 'song.json')
        self.khung.wait(lambda: os.path.exists(alive))
        with open(alive, encoding='utf-8') as f:
            self.assertEqual(json.load(f), {'ban': VERSION})
        os.remove(os.path.join(self.folder, 'viec.json'))
        self.result(xong=True, tu=VERSION, len=NEWER, boi='may', cho=['su'], nhap=order['nhap'])
        done = self.khung.wait(lambda: self.now['done'])
        self.assertTrue(done['ok'])
        self.assertIn('SketchUp đang mở', done['text'])
        self.assertEqual(self.khung.wait(lambda: self.khung.last('take_back'))['value']['text'], 'đang gõ dở')
        self.khung.call('update_seen')
        self.khung.wait(lambda: not self.now['done'])
        self.khung.call('draft', '', [], False, self.khung.last('state')['tab'], [], None)

    def test_09_update_from_the_phone(self):
        self.connected()
        since = self.say('/capnhat')
        offer = self.got(since, 'có bản ' + NEWER)
        self.assertIn('Đang dùng ' + VERSION, offer['text'])
        self.tele.press(OTHER, self.button(offer, 'Cập nhật'), offer['number'])
        self.quiet(1)
        self.assertEqual(self.now['stage'], 'co')
        count = len(self.orders())
        self.tele.press(ME, self.button(offer, 'Cập nhật'), offer['number'])
        self.got(since, 'Đang cài ' + NEWER)
        self.quits()
        order = self.khung.wait(lambda: self.orders()[count:])[0]
        # Không ai ở máy: mở lại thu gọn, không giành con trỏ
        self.assertEqual((order['boi'], order['mo']), ('dt', 'cung_windows'))
        since = self.mark()
        self.khung.close()
        os.remove(os.path.join(self.folder, 'viec.json'))
        self.result(xong=False, tu=VERSION, len=NEWER, boi='dt', cho=[], ly_do='bộ cài báo lỗi')
        self.open()
        self.got(since, 'Chưa cập nhật được: bộ cài báo lỗi')
        self.assertFalse(self.khung.wait(lambda: self.now['done'])['ok'])

    def test_10_phone_waits_and_tells(self):
        self.connected()
        self.khung.send('CHO 6')
        self.khung.wait(lambda: self.khung.last('running') and self.khung.last('running')['value'])
        since = self.mark()
        self.tele.says(ME, '/capnhat')
        offer = self.got(since, 'có bản ' + NEWER)
        self.tele.press(ME, self.button(offer, 'Cập nhật'), offer['number'])
        self.got(since, 'Bot đang làm dở')
        self.khung.call('update_cancel')
        self.at('co')
        self.idle()

    def test_11_part_waits_for_the_program(self):
        """SketchUp mở lúc cập nhật: phần của nó chờ tới khi đóng, rồi tự thay."""
        self.khung.close()
        pack = os.path.join(self.folder, 'goi_' + VERSION)
        for name, text in {'tep_cai/khung/chat/version.rb': "VERSION = '%s'" % VERSION, 'CAI_DAT.BAT': ''}.items():
            os.makedirs(os.path.dirname(os.path.join(pack, name)), exist_ok=True)
            with open(os.path.join(pack, name), 'w') as f:
                f.write(text)
        with open(os.path.join(self.folder, 'cho.json'), 'w') as f:
            json.dump({'ban': VERSION, 'phan': ['su']}, f)
        self.running('SketchUp.exe')
        count = len(self.orders())
        self.open()
        self.khung.wait(lambda: self.now['waiting'] == ['SketchUp'])
        self.quiet(3)
        self.assertEqual(len(self.orders()), count)
        self.running('sketchup_webhelper.exe')
        order = self.khung.wait(lambda: self.orders()[count:])[0]
        self.assertEqual((order['phan'], order['goi']), (['su'], 'goi_' + VERSION))
        self.assertNotIn('TAT', self.khung.lines)
        os.remove(os.path.join(self.folder, 'viec.json'))
        self.result(xong=True, tu=VERSION, len=VERSION, phan=['su'], cho=[])
        self.assertIn('SketchUp cũng lên', self.khung.wait(lambda: self.now['done'])['text'])
        self.assertEqual(self.now['waiting'], [])
        self.khung.wait(lambda: not os.path.exists(pack) and not os.path.exists(os.path.join(self.folder, 'cho.json')))
        self.quiet(3)
        self.assertEqual(len(self.orders()), count + 1)

    def test_12_trial_switch(self):
        self.khung.call('update_trial', False)
        self.khung.wait(lambda: not self.now['trial'] and self.now['stage'] == 'moi')
        self.hub.publish('9.0.0', trial=False)
        self.khung.call('update_check')
        self.assertEqual(self.khung.wait(lambda: self.now['new'])['version'], '9.0.0')
        self.assertFalse(self.now['new']['trial'])

    def test_13_the_bot_cannot_reach_it(self):
        """Không công cụ nào của bot dẫn tới phần cập nhật."""
        tools = [path.read_text(encoding='utf-8') for path in (kg.repo / 'mcp/VGD_AI_Chat_Panel/app').rglob('*.rb') if path.name in ('panel_tools.rb', 'apps.rb', 'craft.rb', 'craft_kits.rb', 'office.rb', 'design.rb')]
        self.assertFalse([1 for text in tools if 'updater' in text or 'cap_nhat' in text])


# Chỉ mượn đồ nghề của Phone, không chạy lại các bài của nó
for name in dir(td.Phone):
    if name.startswith('test_') and name not in vars(Updates):
        setattr(Updates, name, None)

if __name__ == '__main__':
    unittest.main(defaultTest='Updates', verbosity=2)
