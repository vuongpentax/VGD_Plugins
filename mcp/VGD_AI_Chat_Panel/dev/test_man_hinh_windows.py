"""Chụp cửa sổ, xem và bấm hộp thoại, bằng đúng chương trình cửa sổ đã cài, trên một phần mềm thử có cửa sổ thật. Chỉ chạy trên Windows.

    python dev/test_man_hinh_windows.py <thư mục đã cài>   (test_windows.py gọi)
"""
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest

from PIL import Image

PROGRAM = os.path.join(sys.argv.pop(1), 'VGD_AI_Chat.exe')
# Cửa sổ một màu, có nút mở hộp thoại; chờ lệnh trong tệp
WINDOW = r'''
param([string]$orders, [string]$color, [string]$title, [int]$left)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$form = New-Object Windows.Forms.Form
$form.Text = $title
$form.BackColor = [Drawing.Color]::FromName($color)
$form.StartPosition = 'Manual'
$form.Bounds = New-Object Drawing.Rectangle($left, 40, 500, 400)
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 100
$timer.add_Tick({
  if (-not (Test-Path $orders)) { return }
  $order = Get-Content $orders
  Remove-Item $orders
  if ($order -eq 'hoi') { $said = [Windows.Forms.MessageBox]::Show($form, 'Save changes?', 'Test box', 'YesNo'); Set-Content "$orders.ra" $said }
  if ($order -eq 'nho') { $form.WindowState = 'Minimized' }
  if ($order -eq 'tren') { $form.TopMost = $true }
})
$timer.Start()
[Windows.Forms.Application]::Run($form)
'''


class Screen(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.place = tempfile.mkdtemp()
        cls.script = os.path.join(cls.place, 'cua_so.ps1')
        with open(cls.script, 'w', encoding='utf-8-sig') as f:
            f.write(WINDOW)
        cls.windows = [cls.window('mot', 'Orange', 'Window one'), cls.window('hai', 'Blue', 'Window two')]
        end = time.time() + 60
        while len(cls.ask(cls, 'xem', ten=['powershell'])['cua_so']) < 2:
            assert time.time() < end, 'cửa sổ thử không lên'
            time.sleep(1)
        time.sleep(1)

    @classmethod
    def window(cls, name, color, title):
        return subprocess.Popen(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', cls.script, os.path.join(cls.place, name), color, title, '40'])

    @classmethod
    def tearDownClass(cls):
        for one in cls.windows:
            one.kill()

    def ask(self, work, **order):
        into, out = os.path.join(self.place, 'vào.json'), os.path.join(self.place, 'ra.json')
        with open(into, 'w', encoding='utf-8') as f:
            json.dump(dict(order, viec=work), f, ensure_ascii=False)
        if os.path.exists(out):
            os.remove(out)
        self.assertEqual(subprocess.run([PROGRAM, 'viec', into, out], timeout=30).returncode, 0) if isinstance(self, unittest.TestCase) else subprocess.run([PROGRAM, 'viec', into, out], timeout=30)
        with open(out, encoding='utf-8') as f:
            return json.load(f)

    def tell(self, name, order):
        path = os.path.join(self.place, name)
        with open(path + '.moi', 'w') as f:
            f.write(order)
        os.replace(path + '.moi', path)
        time.sleep(1.5)

    def look(self, number):
        return next(one for one in self.ask('xem', ten=['powershell'])['cua_so'] if one['pid'] == self.windows[number].pid)

    def shoot(self, number, **more):
        file = os.path.join(self.place, 'ảnh.jpg')
        said = self.ask('chup', pid=self.windows[number].pid, tep=file, rong=300, net=80, **more)
        self.assertNotIn('loi', said, said)
        with Image.open(file) as image:
            self.assertEqual(image.format, 'JPEG')
            self.assertLessEqual(max(image.size), 300)
            return image.convert('RGB').getpixel((image.width // 2, image.height - 40))

    def near(self, spot, color):
        self.assertLess(max(abs(a - b) for a, b in zip(spot, color)), 40, spot)

    def test_1_list(self):
        one = self.look(0)
        self.assertEqual((one['tua'], one['nho'], one['treo'], one['hop']), ('Window one', False, False, None))
        self.assertEqual(self.ask('xem', ten=['khong_co'])['cua_so'], [])

    def test_2_covered(self):
        """Cửa sổ bị cửa sổ khác che kín vẫn chụp được đúng nó."""
        self.tell('hai', 'tren')
        self.near(self.shoot(0), (255, 165, 0))
        self.near(self.shoot(1), (0, 0, 255))

    def test_3_minimized(self):
        self.tell('mot', 'nho')
        self.assertTrue(self.look(0)['nho'])
        self.assertIn('thu nhỏ', self.ask('chup', pid=self.windows[0].pid, tep=os.path.join(self.place, 'a.jpg'), rong=300, net=80)['loi'])
        self.near(self.shoot(0, mo_ra=True), (255, 165, 0))

    def test_4_dialog(self):
        self.tell('mot', 'hoi')
        box = self.look(0)['hop']
        self.assertEqual((box['tua'], box['chu']), ('Test box', 'Save changes?'))
        self.assertEqual(len(box['nut']), 2)
        no = box['nut'][1]
        self.assertEqual(self.ask('bam', hop=box['cua_so'], nut=no['cua_so']), {'con': False})
        self.assertIsNone(self.look(0)['hop'])
        with open(os.path.join(self.place, 'mot.ra')) as f:
            self.assertEqual(f.read().strip(), 'No')
        self.assertIn('không còn', self.ask('bam', hop=box['cua_so'], nut=no['cua_so'])['loi'])

    def test_5_wrong_orders(self):
        self.assertIn('loi', self.ask('mo', chuong_trinh='..\\la.exe'))
        self.assertIn('loi', self.ask('mo', chuong_trinh='khong_co_chuong_trinh_nay.exe'))
        self.assertIn('loi', self.ask('chup', pid=0, tep='x', rong=1, net=1))


if __name__ == '__main__':
    unittest.main(verbosity=2)
