"""Cấp Toàn quyền từ đầu tới cuối: khung chat, đường nối SketchUp và 3ds Max là thật; hai phần mềm và Claude Code là giả. Cả bài không có ai bấm nút nào.

Linux: python3 dev/test_toan_quyen.py        Windows: python dev/test_toan_quyen.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import sys
import unittest

import khung_gia as kg

GIVEN = sys.argv[1:]
sys.argv[1:] = GIVEN[:1] + ['0'] if GIVEN else []
import test_chung as tc  # noqa: E402
if GIVEN:
    tc.CAD = False
import test_dieu_phoi as dp  # noqa: E402

goi = tc.goi


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


class FullAccess(unittest.TestCase):
    mode, programs = dp.Coordinator.mode, classmethod(dp.Coordinator.programs.__func__)

    @classmethod
    def setUpClass(cls):
        # Người dùng đã đồng ý một lần ở hộp cảnh báo
        place = os.path.join(tc.DATA, 'VGD_AI_Chat', 'settings.json')
        with open(place, encoding='utf-8') as f:
            settings = json.load(f)
        with open(place, 'w', encoding='utf-8') as f:
            json.dump(dict(settings, allow_full=True), f)
        dp.Coordinator.setUpClass.__func__(cls)
        cls.mode(cls, 'toanQuyen')

    @classmethod
    def tearDownClass(cls):
        dp.Coordinator.tearDownClass.__func__(cls)

    def files(self, name, count=10):
        found = ['%s/%s %d.txt' % (self.folder, name, number) for number in range(count)]
        for number, path in enumerate(found):
            with open(path, 'w', encoding='utf-8') as f:
                f.write('cũ %d' % number)
        return found

    def told(self, words, role='note'):
        return self.khung.wait(lambda: next((one['text'] for one in self.khung.every('message') if one['role'] == role and words in one['text']), None))

    def kept(self):
        known = len(self.khung.every('kept'))
        self.khung.call('kept')
        return self.khung.wait(lambda: len(self.khung.every('kept')) > known and self.khung.last('kept'))

    def test_1_ten_files(self):
        """Đúng ca người dùng kể: 10 file lưu đè liên tiếp, đang ngủ, không ai bấm."""
        k = self.khung
        files = self.files('bản vẽ')
        said, asked = k.turn('lưu đè hết\n' + dp.SEE_SU + '\n' + '\n'.join(goi('run_ruby', code="File.write('%s', 'mới')" % path) for path in files))
        self.assertEqual(asked, [])
        self.assertEqual([read(path) for path in files], ['mới'] * 10, said)
        self.told('đã đè 10 file')
        got = kg.heard(tc.DATA)[-1]
        self.assertEqual(got['mode'], 'bypassPermissions')
        self.assertIn('Có thể không có ai ở máy', got['text'])
        rows = self.kept()['list']
        self.assertEqual(sorted(os.path.basename(row['goc']) for row in rows), sorted(map(os.path.basename, files)))
        row = next(row for row in rows if row['goc'].endswith('bản vẽ 3.txt'))
        k.call('kept_back', row['id'])
        k.wait(lambda: 'Đã lấy lại' in (k.last('kept')['said'] or ''))
        self.assertEqual(read(files[3]), 'cũ 3')

    def test_2_max(self):
        """3ds Max: xoá, lưu đè cũng vậy; hộp thoại thì không cho mở."""
        old = self.files('canh', 2)
        said, asked = self.khung.turn('dọn\n' + '\n'.join([dp.SEE_MAX, goi('max_run_maxscript', code='deleteFile "%s"' % old[0], xoa=[old[0]]), goi('max_run_maxscript', code='saveMaxFile "%s" quiet:true' % old[1], ghi_de=[old[1]]),
                                                          goi('max_run_maxscript', code='messageBox "xong"'), goi('max_run_maxscript', code='d = "%s/"; deleteFile (d + "a.max")' % self.folder, xoa=[self.folder + '/a.max']), tc.BOX]))
        self.assertEqual(asked, [])
        self.assertIn('không được mở hộp thoại', said[3])
        self.assertIn('ghi thẳng đường dẫn đầy đủ', said[4])
        self.assertIn('OK', said[5])
        kept = [os.path.basename(row['goc']) for row in self.kept()['list'][:4]]
        self.assertTrue({'canh 0.txt', 'canh 1.txt'} <= set(kept), kept)

    def test_3_board(self):
        """Bot điều phối: bảng tự chạy, hai phần mềm nối nhau tới xong, cuối bảng kể đã đè gì."""
        k = self.khung
        k.call('boss', True)
        k.wait(lambda: (k.last('board') or {}).get('on'))
        old = self.files('hồ sơ', 3)
        write = '\n'.join(goi('run_ruby', code="File.write('%s', 'mới')" % path) for path in old)
        before = len(k.every('question'))
        k.send('làm hết\n' + dp.plan(dp.job(1, 'su', dp.SEE_SU + '\n' + write + '\n' + dp.report('2400'), giao=dp.LONG), dp.job(2, 'max', '\n'.join([dp.SEE_MAX, tc.BOX, goi('job_report', xong=False, tom_tat='', hoi='Màu chi?'), dp.report()]), cho=[1])))
        k.wait(lambda: {one['so']: one['state'] for one in k.last('board')['list']} == {1: 'xong', 2: 'xong'}, 60)
        k.wait(lambda: not k.last('board')['running'])
        self.assertEqual(len(k.every('question')), before)
        self.assertEqual([read(path) for path in old], ['mới'] * 3)
        self.assertIn('Xong cả bảng', self.told('đã đè 3 file', 'assistant'))
        self.assertIn('tự chọn số hợp lý nhất', [one for one in kg.heard(tc.DATA) if one['text'].startswith('Việc 2')][-1]['text'])

    def test_4_off(self):
        """Tắt cấp này thì hỏi lại như cũ."""
        self.khung.call('new_chat')
        self.mode('acceptEdits')
        old = self.files('sau', 1)[0]
        _, asked = self.khung.turn('x\n' + dp.SEE_SU + '\n' + goi('run_ruby', code="File.write('%s', 'mới')" % old, ghi_de=[old]), False)
        self.assertEqual((len(asked), read(old)), (1, 'cũ 0'))


if __name__ == '__main__':
    unittest.main()
