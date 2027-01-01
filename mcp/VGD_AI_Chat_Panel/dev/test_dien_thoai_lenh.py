"""Mở máy rồi đi: đổi quyền, model, app, mở file, xem cửa sổ, và gỡ lúc bot dừng, đều từ điện thoại. Khung chat, đường nối 3ds Max là thật; Telegram, màn hình, 3ds Max và Claude Code là giả.

Linux: python3 dev/test_dien_thoai_lenh.py        Windows: python dev/test_dien_thoai_lenh.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import sys
import time
import unittest

import test_dien_thoai as td
from test_dien_thoai import ME, OTHER, BOX, tc

BOXED = {'cua_so': 77, 'tua': 'Autodesk 3ds Max', 'chu': 'File <mẫu> đã đổi. Lưu không?', 'nut': [{'cua_so': 78, 'chu': 'Lưu'}, {'cua_so': 79, 'chu': 'Không lưu'}]}
RENDER = {'cua_so': 88, 'tua': 'Rendering', 'chu': '40%', 'nut': [{'cua_so': 89, 'chu': 'Cancel'}]}


class Orders(td.Phone):
    @classmethod
    def setUpClass(cls):
        os.environ['VGD_TEST_PYTHON'] = sys.executable
        os.environ['VGD_TEST_MAN_HINH'] = os.path.join(tc.DATA, 'man_hinh.json')
        cls.screen()
        super().setUpClass()

    def setUp(self):
        super().setUp()
        self.untouched(0)
        self.screen()
        if self.khung.last('phone')['stage'] != 'bat':
            self.pair()

    # ---- đồ nghề

    @classmethod
    def screen(cls, box=None, hung=False, windows=True, **more):
        one = {'ten': '3dsmax', 'pid': os.getpid(), 'tua': 'cảnh mẫu.max', 'nho': False, 'treo': hung, 'hop': box}
        path = os.environ['VGD_TEST_MAN_HINH']
        with open(path + '.moi', 'w', encoding='utf-8') as f:
            json.dump(dict({'cua_so': [one] if windows else []}, **more), f)
        for _ in range(50):
            try:
                return os.replace(path + '.moi', path)
            except PermissionError:
                time.sleep(0.02)

    @staticmethod
    def done(kind):
        """Các việc đã nhờ chương trình cửa sổ làm."""
        try:
            with open(os.environ['VGD_TEST_MAN_HINH'] + '.viec', encoding='utf-8') as f:
                return [one for one in map(json.loads, f) if one['viec'] == kind]
        except OSError:
            return []

    def now(self, one):
        return self.tele.messages[one['number']]

    def press(self, message, words):
        self.tele.press(ME, self.button(self.now(message), words), message['number'])

    def shows(self, message, words):
        try:
            return self.khung.wait(lambda: words in self.now(message)['text'], 10)
        except AssertionError:
            raise AssertionError('chờ "%s", chỉ có "%s"' % (words, self.now(message)['text']))

    # ---- lệnh

    def test_01_menu(self):
        """Lệnh có trong nút Menu của Telegram, bảng trạng thái có nút dẫn tới mọi thứ."""
        told = self.khung.wait(lambda: next((params for name, params in self.tele.calls if name == 'setMyCommands'), None))
        names = [one['command'] for one in told['commands']]
        self.assertEqual(names[:4], ['trangthai', 'chup', 'dung', 'quyen'])
        self.assertEqual(told['scope'], {'type': 'chat', 'chat_id': ME})
        for name in names:
            self.assertRegex(name, r'\A[a-z0-9_]{1,32}\Z')
        since = self.say('/trangthai')
        menu = self.got(since, 'Đang rảnh')
        self.press(menu, 'Model')
        self.got(since, 'Model của Claude')
        since = self.say('/lạ')
        self.got(since, '/trangthai')

    def test_02_full_access(self):
        """Toàn quyền bật được từ điện thoại ngay lần đầu, sau một lời cảnh báo; người lạ bấm không ăn thua. Bật rồi thì việc cần phép chạy luôn."""
        self.mode('default')
        since = self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.assertIn('Manual (đang dùng)', menu['text'])
        self.tele.press(OTHER, self.button(menu, 'Toàn quyền'), menu['number'])
        self.quiet(1)
        self.press(menu, 'Toàn quyền')
        self.shows(menu, 'Bật Toàn quyền?')
        self.assertEqual(self.khung.last('mode')['value'], 'default')
        self.press(menu, 'Thôi')
        self.shows(menu, 'Manual (đang dùng)')
        self.press(menu, 'Toàn quyền')
        self.shows(menu, 'Bật Toàn quyền?')
        self.press(menu, 'Bật')
        self.shows(menu, 'Toàn quyền (đang dùng)')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'toanQuyen')
        boxes = len(list(tc.RT.objects))
        since = self.say(BOX)
        self.got(since, 'KET QUA max_build OK')
        self.assertEqual(len(list(tc.RT.objects)), boxes + 1)
        self.assertFalse([one for one in self.tele.sent(ME, since) if one['keys']])
        self.idle()
        # Tắt rồi bật lại thì khỏi cảnh báo nữa
        since = self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.press(menu, 'Manual')
        self.shows(menu, 'Manual (đang dùng)')
        self.idle()

    def test_02b_old_copies(self):
        """File bị xoá ở Toàn quyền thì lấy lại được từ điện thoại."""
        path = os.path.join(tc.DATA, 'du_an', 'bản cũ.txt').replace('\\', '/')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('như cũ')
        since = self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.press(menu, 'Toàn quyền')
        self.khung.wait(lambda: 'Bật Toàn quyền?' in self.now(menu)['text'] or 'Toàn quyền (đang dùng)' in self.now(menu)['text'])
        if 'Bật Toàn quyền?' in self.now(menu)['text']:
            self.press(menu, 'Bật')
        self.shows(menu, 'Toàn quyền (đang dùng)')
        since = self.say(td.SEEN + '\n' + tc.goi('max_run_maxscript', code='deleteFile "%s"' % path, xoa=[path]))
        self.got(since, 'xoá 1 file')
        self.idle()
        # 3ds Max giả không xoá thật
        os.remove(path)
        since = self.say('/bancu')
        menu = self.got(since, 'Lấy lại bản cũ nào?')
        self.press(menu, 'bản cũ.txt')
        self.shows(menu, 'Đã lấy lại')
        with open(path, encoding='utf-8') as f:
            self.assertEqual(f.read(), 'như cũ')
        self.mode('acceptEdits')

    def test_03_level_while_working(self):
        """Đổi cấp lúc bot đang làm: lượt đang chạy giữ cấp cũ, muốn áp dụng liền thì có nút dừng rồi làm tiếp."""
        self.mode('default')
        since = self.say('CHO 60')
        self.busy()
        self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.press(menu, 'Accept edits')
        self.shows(menu, 'từ lượt sau sẽ là Accept edits')
        self.quiet(0.5)
        self.assertEqual(self.khung.last('mode')['value'], 'default')
        self.press(menu, 'Dừng, rồi làm tiếp')
        self.shows(menu, 'đang làm tiếp')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'acceptEdits')
        self.got(since, 'Đã nghe: Việc vừa rồi bị dừng giữa chừng')

    def test_04_model(self):
        since = self.say('/model')
        menu = self.got(since, 'Model của Claude')
        other = next(key for key in menu['keys'] if '•' not in key['text'] and not key['text'].endswith('...'))
        self.tele.press(ME, other['callback_data'], menu['number'])
        self.shows(menu, 'Đã đổi')
        self.assertTrue(any(key['text'].startswith('• ' + other['text']) for key in self.now(menu)['keys']), self.now(menu)['keys'])
        # Hãng khác chưa cài trên máy này: nói rõ là phải làm ở máy
        engine = next(key for key in self.now(menu)['keys'] if key['text'].endswith('...'))
        self.press(menu, engine['text'])
        self.khung.wait(lambda: 'Model của Claude' not in self.now(menu)['text'])

    def test_05_open(self):
        folder = os.path.join(tc.DATA, 'du_an')
        os.makedirs(folder, exist_ok=True)
        file = os.path.join(folder, 'Bếp nhà mẫu.max')
        with open(file, 'w') as f:
            f.write('x')
        since = self.say('/mo')
        menu = self.got(since, 'Mở gì?')
        self.press(menu, 'Mở SketchUp')
        self.shows(menu, 'Đang mở SketchUp')
        self.khung.wait(lambda: self.done('mo'))
        self.assertEqual(self.done('mo')[-1]['app'], 'su')
        since = self.say('/mo khong-co-file-nay')
        self.got(since, 'Không thấy file nào')

    def test_06_shot(self):
        since = self.say('/chup')
        self.got(since, '3ds Max: cảnh mẫu.max')
        self.assertTrue([one for one in self.tele.sent(ME, since) if one.get('kind') == 'image/jpeg'])
        # Không để lại tệp tạm. Lúc này có thể đang có một lần xem cửa sổ khác, nên chờ tới lúc sạch
        self.khung.wait(lambda: not [one for _, _, files in os.walk(os.path.join(tc.DATA, 'VGD_AI_Chat')) for one in files if one.startswith(('chup_', 'viec_'))])
        # Cửa sổ không chụp được thì nhờ chính 3ds Max vẽ khung nhìn
        self.screen(khong_chup='Màn hình đang khoá')
        since = self.say('/chup')
        self.got(since, 'Khung nhìn 3ds Max')
        self.screen(windows=False)
        since = self.say('/chup')
        self.got(since, 'Chưa thấy phần mềm nào đang mở')

    # ---- bot dừng thì báo

    def test_10_fails_while_away(self):
        """Nhắn ở máy rồi đi: hỏng thì điện thoại được báo liền, có nút thử lại đúng tin đó."""
        self.quiet(2.5)
        since, self.begun = self.mark(), self.starts()
        self.khung.send('việc ở máy\nCHO 1\nHONG Lỗi lạ XYZ')
        self.busy()
        self.untouched(90)
        offer = self.got(since, 'Việc chưa xong')
        self.assertIn('Lỗi lạ XYZ', ' '.join(one['text'] for one in self.tele.sent(ME, since)))
        self.assertEqual([key['text'] for key in offer['keys']], ['Thử lại', 'Làm tiếp', 'Bỏ qua'])
        self.press(offer, 'Thử lại')
        self.khung.wait(lambda: len([text for text in self.heard() if text.startswith('việc ở máy')]) == 2)
        # Tin gửi lại đi từ điện thoại nên kết quả cũng về đó
        self.khung.wait(lambda: len([one for one in self.tele.sent(ME, since) if 'Việc chưa xong' in one['text']]) == 2)

    def test_11_done_while_away(self):
        self.quiet(2.5)
        since, self.begun = self.mark(), self.starts()
        self.khung.send('CHO 1\nviệc êm')
        self.busy()
        self.untouched(90)
        self.got(since, 'Việc nhắn ở máy tính')
        self.got(since, 'Đã nghe: CHO 1')
        self.assertFalse([one for one in self.tele.sent(ME, since) if one['keys']])

    def test_12_quota(self):
        """Hết hạn mức: báo giờ mở lại, có nút hẹn và đổi model. Ở Toàn quyền thì tự hẹn, tự làm tiếp, và có nút thôi."""
        self.mode('acceptEdits')
        opens = int(time.time()) + 7200
        since = self.say('HET %d\nHONG Claude usage limit reached' % opens)
        offer = self.got(since, 'Việc chưa xong')
        clock = time.strftime('%H:%M', time.localtime(opens))
        self.assertIn('Tự làm tiếp lúc ' + clock, [key['text'] for key in offer['keys']])
        self.assertIn('Đổi model', [key['text'] for key in offer['keys']])
        self.press(offer, 'Bỏ qua')
        self.shows(offer, 'Đã bỏ qua')
        self.idle()
        since = self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.press(menu, 'Toàn quyền')
        self.khung.wait(lambda: 'Bật Toàn quyền?' in self.now(menu)['text'] or 'Toàn quyền (đang dùng)' in self.now(menu)['text'])
        if 'Bật Toàn quyền?' in self.now(menu)['text']:
            self.press(menu, 'Bật')
        self.shows(menu, 'Toàn quyền (đang dùng)')
        since = self.say('HET %d\nHONG Claude usage limit reached' % opens)
        later = self.got(since, 'Đang ở Toàn quyền nên sẽ tự làm tiếp')
        self.press(later, 'Đừng làm tiếp')
        self.shows(later, 'Đã thôi')
        self.assertFalse([one for one in self.tele.sent(ME, since) if 'Việc chưa xong' in one['text']])
        self.idle()
        # Máy chủ quá tải: vài phút sau tự làm tiếp (bài test rút còn 3 giây)
        since = self.say('HONG Overloaded')
        self.got(since, 'Đang ở Toàn quyền nên sẽ tự làm tiếp')
        self.got(since, 'Đã nghe: Việc vừa rồi bị dừng giữa chừng', 30)
        self.idle()
        self.mode('acceptEdits')

    def test_13_dialog_blocks(self):
        """Phần mềm hiện hộp thoại lúc bot đang làm: điện thoại thấy ảnh, lời trong hộp và đúng các nút của nó; bấm là hộp thoại đóng."""
        since = self.say('CHO 12')
        self.busy()
        self.screen(BOXED)
        offer = self.got(since, 'đang có hộp thoại chờ bấm')
        self.assertIn('File <mẫu> đã đổi. Lưu không?', offer['text'])
        self.assertEqual([key['text'] for key in offer['keys']], ['Bấm Lưu', 'Bấm Không lưu', 'Để yên'])
        self.khung.wait(lambda: [one for one in self.tele.sent(ME, since) if one.get('kind') == 'image/jpeg'])
        self.quiet(2)
        self.assertEqual(len([one for one in self.tele.sent(ME, since) if 'hộp thoại chờ bấm' in one['text']]), 1, 'một hộp thoại chỉ báo một lần')
        self.press(offer, 'Bấm Không lưu')
        self.got(since, 'hộp thoại đã đóng')
        self.assertEqual(self.done('bam')[-1], {'viec': 'bam', 'hop': 77, 'nut': 79})
        # Bảng tiến trình render thì không phải câu hỏi
        since = self.mark()
        self.screen(RENDER)
        self.quiet(3)
        self.assertFalse([one for one in self.tele.sent(ME, since) if 'hộp thoại' in one['text']])

    def test_14_someone_at_the_pc(self):
        """Có người ở máy và nhắn ở máy thì hộp thoại khỏi réo điện thoại."""
        self.quiet(2.5)
        since, self.begun = self.mark(), self.starts()
        self.khung.send('CHO 4')
        self.busy()
        self.screen(BOXED)
        self.idle()
        self.assertFalse(self.tele.sent(ME, since))

    def test_15_software_not_open(self):
        """Bot tự mở phần mềm rồi dừng: lúc phần mềm lên thì điện thoại được báo, bấm một nút là làm tiếp."""
        self.mode('acceptEdits')
        since = self.say(tc.goi('open_app', phan_mem='su'))
        self.got(since, 'Đã nghe')
        self.khung.wait(lambda: self.done('mo') and self.done('mo')[-1]['app'] == 'su')
        self.quiet(1)
        self.assertFalse([one for one in self.tele.sent(ME, since) if one['keys']])
        sketchup = tc.SketchUp(os.path.join(tc.DATA, 'tu.skp'), self.max.tick)
        try:
            offer = self.khung.wait(lambda: next((one for one in self.tele.sent(ME, since) if 'SketchUp mở xong' in one['text']), None))
            self.press(offer, 'Làm tiếp')
            self.khung.wait(lambda: 'SketchUp đã mở xong. Việc vừa rồi còn dở thì làm tiếp' in self.heard()[-1])
            self.idle()
        finally:
            sketchup.close()

    def newest_diary(self):
        return ((self.khung.last('diary') or {}).get('list') or [{}])[0]

    def test_16_diary(self):
        """Nhật ký màn hình: bật từ điện thoại, bot sửa gì thì chụp và ghi một dòng, xong lượt có video, gửi về Telegram khi bấm. Bot không biết gì về nó."""
        self.mode('acceptEdits')
        since = self.say('/nhatky')
        menu = self.got(since, 'Nhật ký màn hình')
        self.assertIn('Đang tắt', menu['text'])
        self.press(menu, 'Bật nhật ký')
        self.shows(menu, 'Đang bật')
        before = len(self.done('chup'))
        since = self.say('dựng tủ mẫu\n' + BOX + '\nCHO 1\n' + tc.BOX.replace('"x"', '"T\\u1ee7 d\\u01b0\\u1edbi"'))
        self.got(since, 'Đã nghe: dựng tủ mẫu')
        self.khung.wait(lambda: self.done('ghep'))
        film = self.done('ghep')[-1]
        self.assertEqual([one['duoi'] for one in film['anh']], ['Dựng hình: x', 'Dựng hình: Tủ dưới'], 'xem thì không ghi, sửa thì mỗi lần một dòng')
        self.assertRegex(film['anh'][0]['tren'], r'\A\d\d:\d\d:\d\d  ·  3ds Max  ·  ')
        self.assertEqual(film['anh'][1]['dem'], '2/2')
        self.assertEqual(len(self.done('chup')), before + 2)
        self.assertFalse([one for one in self.heard() if 'nhật ký' in one.lower()])
        # Việc ghép được ghi sổ lúc mới nhờ: phải chờ khung chat nhận video xong, bấm sớm thì bot bảo lát nữa bấm lại
        self.khung.wait(lambda: self.newest_diary().get('phim'))
        since = self.say('/nhatky')
        menu = self.got(since, 'Nhật ký màn hình')
        self.press(menu, 'dựng tủ mẫu')
        video = self.got(since, '2 bước, 3ds Max')
        self.assertEqual(video['kind'], 'video/mp4')
        place = os.path.join(tc.DATA, 'VGD_AI_Chat', 'nhat_ky')
        self.assertEqual(sorted(os.listdir(os.path.join(place, os.listdir(place)[0]))), ['buoc.json', 'nhat_ky.mp4'], 'ghép xong thì bỏ ảnh rời')
        self.khung.call('diary')
        self.khung.wait(lambda: (self.khung.last('diary') or {}).get('list'))
        self.assertIn('Dựng hình: Tủ dưới', self.khung.last('diary')['list'][0]['dong'][1])

    def test_16b_diary_troubles(self):
        """Chụp hỏng, máy thiếu bộ làm video: bot vẫn làm bình thường, từng dòng ghi lý do, ảnh còn để lật xem."""
        self.khung.call('diary_on', True)
        self.screen(khong_chup='Phần mềm đang bận hoặc treo', khong_ghep='Máy này thiếu bộ làm video của Windows (Media Foundation)')
        done = len(self.done('ghep'))
        since = self.say('dựng lúc không chụp được\n' + '\n'.join([BOX, tc.BOX]))
        self.got(since, 'Đã nghe: dựng lúc không chụp được')
        self.khung.wait(lambda: len(self.done('ghep')) > done)
        # Cửa sổ không chụp được thì 3ds Max tự vẽ khung nhìn một lần, lần sát sau thì ghi lý do
        film = self.done('ghep')[-1]
        self.assertTrue(film['anh'][0]['tep'] or film['anh'][0]['thieu'])
        self.khung.wait(lambda: self.newest_diary().get('loi'))
        since = self.say('/nhatky')
        menu = self.got(since, 'Nhật ký màn hình')
        self.press(menu, 'dựng lúc không chụp được')
        self.got(since, 'Máy này chưa làm được video')
        self.khung.wait(lambda: [one for one in self.tele.sent(ME, since) if one.get('file')])
        folder = max((os.path.join(root) for root, _, files in os.walk(os.path.join(tc.DATA, 'VGD_AI_Chat', 'nhat_ky')) if 'buoc.json' in files), key=os.path.getmtime)
        self.assertIn('xem_anh.html', os.listdir(folder))
        self.khung.call('diary_on', False)
        since = self.say(BOX)
        self.got(since, 'KET QUA max_build OK')
        self.idle()
        self.assertEqual(len(self.done('ghep')), done + 1, 'tắt rồi thì không ghi')

    def test_17_rooms(self):
        since = self.say('đoạn thứ nhất')
        self.got(since, 'Đã nghe: đoạn thứ nhất')
        self.say('CHO 6')
        self.busy()
        self.say('/moi')
        self.got(since, 'Đoạn trước vẫn làm tiếp')
        since = self.say('/doan')
        menu = self.got(since, 'Nói chuyện với đoạn nào?')
        self.assertEqual(len(menu['keys']), 2)
        self.press(menu, 'đang làm')
        self.shows(menu, 'Đang ở đoạn: ')
        self.got(since, 'Đã nghe: CHO 6')
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertFalse(os.path.exists(errors), os.path.exists(errors) and open(errors, encoding='utf-8').read())


# Chỉ mượn đồ nghề của Phone, không chạy lại các bài của nó
for name in dir(td.Phone):
    if name.startswith('test_') and name not in vars(Orders):
        setattr(Orders, name, None)

if __name__ == '__main__':
    unittest.main(defaultTest='Orders', verbosity=2)
