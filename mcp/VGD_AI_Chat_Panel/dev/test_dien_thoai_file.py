"""Lấy file, xem hạn mức, mở phần mềm, gõ lời thường, đều từ điện thoại. Khung chat là thật; Telegram, màn hình, ổ đĩa, 3ds Max và ba bot là giả.

Linux: python3 dev/test_dien_thoai_file.py        Windows: python dev/test_dien_thoai_file.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import sys
import time
import unittest

import test_dien_thoai as td
import test_dien_thoai_lenh as tl
from test_dien_thoai import ME, OTHER, kg, tc

HEAVY = 51_000_000
DISKS = os.path.join(tc.DATA, 'o_dia.json')
WORK = os.path.join(tc.DATA, 'Hồ sơ mẫu')


def slashes(path):
    return path.replace('\\', '/')


class Files(td.Phone):
    screen, done = tl.Orders.screen, staticmethod(tl.Orders.done)
    now, press, shows = tl.Orders.now, tl.Orders.press, tl.Orders.shows

    @classmethod
    def setUpClass(cls):
        os.environ['VGD_TEST_PYTHON'] = sys.executable
        os.environ['VGD_TEST_MAN_HINH'] = os.path.join(tc.DATA, 'man_hinh.json')
        os.environ['VGD_TEST_O_DIA'] = DISKS
        # Máy có CorelDRAW, Photoshop (thiet_ke_gia.rb)
        os.environ['VGD_TEST_COREL'] = os.environ['VGD_TEST_PS'] = os.path.join(tc.DATA, 'khong_dung.cdr')
        cls.screen()
        cls.disks()
        os.makedirs(os.path.join(WORK, 'Ảnh'), exist_ok=True)
        settings = os.path.join(tc.DATA, 'VGD_AI_Chat', 'settings.json')
        with open(settings, encoding='utf-8') as f:
            now = json.load(f)
        for kind in ('openai', 'google'):
            program = os.path.join(tc.DATA, kind + '.cmd')
            line = '"%s" "%s" %s' % (sys.executable, kg.here / 'hang_gia.py', kind)
            with open(program, 'w', encoding='mbcs' if kg.WINDOWS else 'utf-8') as f:
                f.write('@%s %%*\r\n' % line if kg.WINDOWS else '#!/bin/sh\nexec %s "$@"\n' % line)
            os.chmod(program, 0o755)
            now[kind] = slashes(program)
        now['folder'] = slashes(WORK)
        with open(settings, 'w', encoding='utf-8') as f:
            json.dump(now, f)
        super().setUpClass()

    def setUp(self):
        super().setUp()
        self.untouched(0)
        if self.khung.last('phone')['stage'] != 'bat':
            self.pair()

    # ---- đồ nghề

    @classmethod
    def disks(cls, disks=(), left=10**12):
        with open(DISKS + '.moi', 'w', encoding='utf-8') as f:
            json.dump({'o': disks, 'trong': left}, f)
        os.replace(DISKS + '.moi', DISKS)

    @staticmethod
    def make(name, size=2000, old=0):
        path = os.path.join(WORK, name)
        with open(path, 'wb') as f:
            f.write(name.encode())
            f.truncate(size)
        if old:
            os.utime(path, (time.time() - old,) * 2)
        return path

    def work(self, *made, said=''):
        """Một lượt trong đó bot làm ra các file này."""
        since = self.say('CHO 1.5\nNOI Xong. %s' % said)
        self.busy()
        paths = [self.make(*one) if isinstance(one, tuple) else self.make(one) for one in made]
        self.got(since, 'Xong.')
        self.idle()
        return since, paths

    def files(self, since):
        return [one for one in self.tele.sent(ME, since) if one.get('file')]

    def turns(self):
        return len(self.heard())

    # ---- file

    def test_01_made_and_sent(self):
        """Việc xong có file thì có nút; bấm mới gửi, đúng tên, đúng từng byte. Người lạ bấm không ăn thua."""
        self.make('cu.pdf', old=3600)
        since, (pdf, _) = self.work('Mặt bằng "A".pdf' if not kg.WINDOWS else 'Mặt bằng A.pdf', 'tu bep.skp')
        menu = self.got(since, 'Việc vừa xong có mấy file này')
        self.assertEqual(len(menu['keys']), 2, menu['keys'])
        self.assertNotIn('cu.pdf', menu['text'])
        self.assertIn('(file gốc)', menu['keys'][1]['text'])
        self.quiet(1)
        self.assertFalse(self.files(since), 'chưa bấm thì không gửi gì')
        self.tele.press(OTHER, menu['keys'][0]['callback_data'], menu['number'])
        self.quiet(1)
        self.assertFalse(self.files(since))
        self.press(menu, 'Mặt bằng')
        sent = self.khung.wait(lambda: self.files(since))[0]
        self.assertTrue(sent['file'][0].startswith('Mặt bằng') and sent['file'][0].endswith('.pdf'), sent['file'][0])
        with open(pdf, 'rb') as f:
            self.assertEqual(sent['file'][2], f.read())
        self.assertIn('lưu lúc ' + time.strftime('%H:%M', time.localtime(os.path.getmtime(pdf))), sent['text'])
        self.assertEqual(sent['to'], ME)

    def test_02_source_file(self):
        """File gốc thì hỏi lại: nhờ bot xuất ra, hoặc vẫn gửi."""
        since, (skp,) = self.work('bếp mẫu.skp')
        menu = self.got(since, 'Việc vừa xong có file này')
        self.press(menu, 'bếp mẫu.skp')
        self.shows(menu, 'là file gốc')
        self.assertFalse(self.files(since))
        # Lượt sau tính file ghi từ 2 giây trước lúc bắt đầu, chờ qua để file cũ không thành file mới của lượt đó
        self.quiet(2.5)
        self.press(menu, 'Nhờ bot xuất ảnh PNG')
        self.khung.wait(lambda: 'Xuất "%s" ra ảnh PNG để gửi khách' % slashes(skp) in self.heard()[-1])
        self.assertIn('không đè file nào', self.heard()[-1])
        self.idle()
        self.shows(menu, 'Việc vừa xong có file này')
        self.press(menu, 'bếp mẫu.skp')
        self.shows(menu, 'là file gốc')
        self.press(menu, 'Gửi file gốc')
        self.assertEqual(self.khung.wait(lambda: self.files(since))[0]['file'][0], 'bếp mẫu.skp')

    def test_03_all_and_words_in_a_file(self):
        """Gửi hết thì trừ file gốc. Bot có nhắc tới file cũ, file cài đặt thì cũng không lọt vào danh sách."""
        old = self.make('bảng giá riêng.xlsx', old=7200)
        secret = os.path.join(tc.DATA, 'VGD_AI_Chat', 'trộm.txt')
        with open(secret, 'w') as f:
            f.write('x')
        since, _ = self.work('một.pdf', os.path.join('Ảnh', 'hai.png'), 'ba.dwg', said='Xem `%s`, %s và D:/khong-co.pdf' % (slashes(old), slashes(secret)))
        menu = self.got(since, 'mấy file này')
        names = ' '.join(key['text'] for key in menu['keys'])
        self.assertNotIn('bảng giá riêng', names)
        self.assertNotIn('trộm', names)
        self.press(menu, 'Gửi hết 2 file, trừ file gốc')
        self.khung.wait(lambda: len(self.files(since)) == 2)
        self.quiet(0.5)
        self.assertEqual(sorted(one['file'][0] for one in self.files(since)), ['hai.png', 'một.pdf'])

    def test_04_find(self):
        """Lấy file bất kỳ trong thư mục dự án theo tên, gõ không dấu cũng được."""
        self.make('Báo giá cũ.pdf', old=86400)
        heard = self.turns()
        since = self.say('/gui bao gia cu')
        menu = self.got(since, 'File có "bao gia cu"')
        self.press(menu, 'Báo giá cũ.pdf')
        self.khung.wait(lambda: self.files(since))
        since = self.say('gửi file Báo giá cũ.pdf cho anh')
        self.got(since, 'File có "báo giá cũ.pdf"')
        since = self.say('/gui khong co dau')
        self.got(since, 'Không thấy file nào')
        since = self.say('/gui')
        self.got(since, 'Bấm để gửi về đây')
        self.assertEqual(self.turns(), heard, 'không câu nào tới bot')

    def test_05_heavy_goes_to_drive(self):
        """Quá 50 MB thì chép vào GUI KHACH trong Drive: file gốc còn nguyên, không đè file trùng tên, bấm lại thì không chép thêm."""
        disk = os.path.join(tc.DATA, 'G')
        drive = os.path.join(disk, 'My Drive')
        os.makedirs(os.path.join(drive, 'GUI KHACH'), exist_ok=True)
        with open(os.path.join(drive, 'GUI KHACH', 'nặng.pdf'), 'w') as f:
            f.write('bản khác của khách')
        self.disks([[slashes(disk), 'Google Drive']])
        since, (path,) = self.work(('nặng.pdf', HEAVY))
        menu = self.got(since, 'Việc vừa xong có file này')
        self.assertIn('qua Drive', menu['keys'][0]['text'])
        self.press(menu, 'nặng.pdf')
        told = self.got(since, 'Đã chép nặng (2).pdf')
        self.assertIn('Chưa chia sẻ cho ai', told['text'])
        self.assertIn('sẽ tự đẩy lên', told['text'])
        place = os.path.join(drive, 'GUI KHACH')
        self.assertEqual(sorted(os.listdir(place)), ['nặng (2).pdf', 'nặng.pdf'], 'không để lại tệp tạm')
        self.assertEqual(os.path.getsize(os.path.join(place, 'nặng (2).pdf')), HEAVY)
        self.assertEqual(os.path.getsize(path), HEAVY)
        with open(os.path.join(place, 'nặng.pdf')) as f:
            self.assertEqual(f.read(), 'bản khác của khách')
        self.press(menu, 'nặng.pdf')
        self.got(since, 'đã có sẵn đúng bản này')
        self.assertEqual(len(os.listdir(place)), 2)
        # Ổ đĩa gần đầy thì không chép
        self.disks([[slashes(disk), 'Google Drive']], left=HEAVY + 1000)
        since, _ = self.work(('nặng hai.pdf', HEAVY))
        self.press(self.got(since, 'Việc vừa xong có file này'), 'nặng hai.pdf')
        self.got(since, 'ổ đĩa chỉ còn trống')
        self.assertEqual(len(os.listdir(place)), 2)
        self.assertFalse(self.files(since))

    def test_06_which_drive(self):
        """Không chắc Drive ở đâu thì hỏi, chọn xong là chép luôn; chỉ chỗ bằng đường dẫn cũng được, và nhớ cho lần sau."""
        one, two = (os.path.join(tc.DATA, name, 'My Drive') for name in ('H', 'I'))
        for folder in (one, two):
            os.makedirs(folder, exist_ok=True)
        # Có tên giống mà không có dấu của Drive thì không tự chép vào
        self.disks([[slashes(os.path.dirname(one)), 'Data']])
        since, _ = self.work(('to.pdf', HEAVY))
        self.press(self.got(since, 'Việc vừa xong có file này'), 'to.pdf')
        ask = self.got(since, 'Chép file nặng vào đâu?')
        self.assertEqual(os.listdir(one), [])
        self.press(ask, slashes(one))
        self.got(since, 'Đã chép to.pdf')
        self.assertIn('không biết chắc', self.got(since, 'Đã chép to.pdf')['text'])
        self.assertEqual(os.listdir(os.path.join(one, 'GUI KHACH')), ['to.pdf'])
        self.khung.wait(lambda: self.khung.last('phone').get('thu_muc') == slashes(one) + '/GUI KHACH')
        since = self.say('/gui ' + slashes(two))
        self.got(since, 'Từ giờ file quá 50 MB sẽ được chép vào')
        since, _ = self.work(('to nữa.pdf', HEAVY))
        self.press(self.got(since, 'Việc vừa xong có file này'), 'to nữa.pdf')
        self.got(since, 'Đã chép to nữa.pdf')
        self.assertEqual(os.listdir(os.path.join(two, 'GUI KHACH')), ['to nữa.pdf'])

    def test_07_full_access_still_asks(self):
        """Toàn quyền cũng không tự gửi file nào."""
        since = self.say('/quyen')
        menu = self.got(since, 'Cấp độ quyền')
        self.press(menu, 'Toàn quyền')
        self.shows(menu, 'Bật Toàn quyền?')
        self.press(menu, 'Bật')
        self.khung.wait(lambda: self.khung.last('mode')['value'] == 'toanQuyen')
        since, _ = self.work('tự làm.pdf')
        self.got(since, 'Việc vừa xong có file này')
        self.quiet(1.5)
        self.assertFalse(self.files(since))
        self.mode('acceptEdits')

    # ---- hạn mức

    def test_10_quota(self):
        """Còn bao nhiêu phần trăm, giờ mở lại, số lấy lúc nào. ChatGPT hỏi luôn, Gemini chờ bấm. Không câu nào tới bot."""
        opens = int(time.time()) + 5400
        since = self.say('HET %d\nNOI rồi' % opens)
        self.got(since, 'Đã nghe')
        self.idle()
        heard = self.turns()
        since = self.say('còn bao nhiêu hạn mức?')
        menu = self.got(since, 'Hạn mức còn lại')
        self.assertIn('5 giờ: còn 0%, mở lại lúc ' + time.strftime('%H:%M', time.localtime(opens)), menu['text'])
        self.shows(menu, '5 giờ: còn 63%, mở lại lúc ')
        self.shows(menu, 'Tuần: còn 80%, mở lại lúc ')
        text = self.now(menu)['text']
        self.assertIn('Số lúc ' + time.strftime('%H:'), text)
        self.assertIn('Gemini\nChưa có số, bấm nút để hỏi', text)
        self.press(menu, 'Hỏi Gemini')
        self.shows(menu, 'Gemini Helium: 61% <left>, resets in 2h')
        self.assertEqual(self.turns(), heard)
        since = self.say('/trangthai')
        self.assertIn('Hạn mức Claude: 5 giờ còn 0%', self.got(since, 'Cấp độ quyền')['text'])

    # ---- mở phần mềm

    def test_11_open_everything(self):
        """/mo hiện đủ phần mềm có trên máy, kể cả đang tắt với bot; bấm mở là bật luôn và nói rõ. Phần mềm máy không có thì không hiện."""
        self.khung.wait(lambda: self.khung.last('craft'))
        self.make('mở thẳng.skp')
        known = [one for part in ('office', 'design', 'list') for one in self.khung.last('craft')[part]]
        self.assertGreaterEqual(len(known), 2)
        since = self.say('/mo')
        menu = self.got(since, 'Mở gì?')
        names = [key['text'] for key in menu['keys']]
        self.assertEqual(names[:2], ['Mở SketchUp', 'Mở 3ds Max'])
        self.assertNotIn('Mở AutoCAD', names)
        self.assertIn('mở thẳng.skp (Hồ sơ mẫu)', names)
        on = lambda: {app['name'] for part in ('office', 'design', 'list') for app in self.khung.last('craft')[part] if app['on']}
        self.assertFalse(on())
        for one in known:
            self.assertIn('Mở ' + one['name'], names)
        for name in ('CorelDRAW', 'Photoshop'):
            self.press(menu, 'Mở ' + name)
            self.shows(menu, 'Đang mở %s. Đã bật %s cho bot dùng' % (name, name))
        self.khung.wait(lambda: [one.get('chuong_trinh') for one in self.done('mo')][-2:] == ['CorelDRW.exe', 'Photoshop.exe'])
        self.khung.wait(lambda: on() == {'CorelDRAW', 'Photoshop'})
        since = self.say('/app')
        off = self.got(since, 'App bot được dùng')
        self.press(off, 'Tắt hết')
        self.shows(off, 'Đã tắt 2 app.')
        self.khung.wait(lambda: not on())
        # Bấm /mo xong thì tin thường vẫn tới bot
        since = self.say('còn nghe không')
        self.got(since, 'Đã nghe: còn nghe không')

    def test_12_plain_words(self):
        """Câu ngắn đúng y một lệnh thì khung chat tự làm; dài hơn, kèm ý khác, trả lời một tin thì vẫn tới bot."""
        heard, opened = self.turns(), len(self.done('mo'))
        since = self.say('mở SketchUp')
        self.got(since, 'Đang mở SketchUp')
        self.khung.wait(lambda: len(self.done('mo')) > opened)
        since = self.say('mo autocad')
        self.got(since, 'Máy này chưa cài AutoCAD')
        self.assertEqual(self.turns(), heard)
        since = self.say('mở SketchUp rồi dựng tủ')
        self.got(since, 'Đã nghe: mở SketchUp rồi dựng tủ')
        since = self.say('dừng')
        self.got(since, 'Đã nghe: dừng')
        self.idle()
        since = self.say('CHO 30')
        self.busy()
        self.say('Dừng lại')
        self.got(since, 'Đã dừng')
        self.idle()

    def test_13_shorten(self):
        since = self.say('/moi')
        self.got(since, 'đoạn chat mới')
        since = self.say('rút gọn')
        self.got(since, 'chưa có gì để rút gọn')
        since = self.say('đo tủ')
        self.got(since, 'Đã nghe: đo tủ')
        self.idle()
        since = self.say('/rutgon')
        self.got(since, 'Đang rút gọn')
        self.got(since, 'Đã rút gọn đoạn chat')

    def test_99_no_errors(self):
        errors = os.path.join(tc.DATA, 'VGD_AI_Chat', 'khung_loi.txt')
        self.assertFalse(os.path.exists(errors), os.path.exists(errors) and open(errors, encoding='utf-8').read())


# Chỉ mượn đồ nghề, không chạy lại bài của lớp kia
for name in dir(td.Phone):
    if name.startswith('test_') and name not in vars(Files):
        setattr(Files, name, None)

if __name__ == '__main__':
    unittest.main(defaultTest='Files', verbosity=2)
