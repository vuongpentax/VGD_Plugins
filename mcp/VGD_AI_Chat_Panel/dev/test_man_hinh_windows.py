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

import khung_gia as kg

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
  if ($order -eq 'bang') {
    $script:panel = New-Object Windows.Forms.Form
    $panel.Text = 'Script panel'
    $script:count = 0
    $go = New-Object Windows.Forms.Button; $go.Text = '&Build'; $go.add_Click({ $script:count++; Set-Content "$orders.bam" $script:count })
    $tick = New-Object Windows.Forms.CheckBox; $tick.Text = 'Smooth'; $tick.Top = 40; $tick.Checked = $true
    $words = New-Object Windows.Forms.Label; $words.Text = 'Pick a size'; $words.Top = 80
    $panel.Controls.AddRange(@($go, $tick, $words))
    $panel.BackColor = 'Green'
    $panel.Show($form)
  }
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
        self.assertEqual(subprocess.run([PROGRAM, 'viec', into, out], timeout=300).returncode, 0) if isinstance(self, unittest.TestCase) else subprocess.run([PROGRAM, 'viec', into, out], timeout=300)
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
        self.assertLess(max(abs(int(a) - b) for a, b in zip(spot, color)), 40, spot)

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

    def test_4b_script_panel(self):
        """Cửa sổ của script nằm bên cạnh, không chặn cửa sổ chính: bot xem chữ, nút, chụp riêng nó, bấm đúng một lần."""
        self.tell('mot', 'bang')
        said = self.ask('hop', pid=self.windows[0].pid)
        self.assertFalse(said['chan'])
        panel, main = said['cua_so'][0], said['cua_so'][-1]
        self.assertEqual((panel['tua'], main['tua'], panel['chu']), ('Script panel', 'Window one', 'Pick a size'))
        # Windows.Forms tự vẽ ô chọn nên không báo được đang bật hay tắt cho chắc, chỉ xét tên
        self.assertEqual(sorted(one['chu'] for one in panel['nut']), ['Build', 'Smooth'])
        file = os.path.join(self.place, 'bảng.jpg')
        self.assertNotIn('loi', self.ask('chup', cua_so=panel['cua_so'], tep=file, rong=300, net=90))
        with Image.open(file) as image:
            self.near(image.convert('RGB').getpixel((image.width - 40, image.height - 40)), (0, 128, 0))
        build = next(one for one in panel['nut'] if one['chu'] == 'Build')
        self.assertEqual(self.ask('bam', hop=panel['cua_so'], nut=build['cua_so'], mot_lan=True), {'con': True})
        with open(os.path.join(self.place, 'mot.bam')) as f:
            self.assertEqual(f.read().strip(), '1')
        self.assertIn('loi', self.ask('chup', cua_so=1, tep=file, rong=300, net=90))

    def test_5_wrong_orders(self):
        self.assertIn('loi', self.ask('mo', chuong_trinh='..\\la.exe'))
        self.assertIn('loi', self.ask('mo', chuong_trinh='khong_co_chuong_trinh_nay.exe'))
        self.assertIn('loi', self.ask('chup', pid=0, tep='x', rong=1, net=1))

    def test_5b_installed(self):
        """Phần mềm nào có trên máy; mở app bằng đường dẫn đầy đủ (app Craft)."""
        # test_windows.py dựng sẵn SketchUp 2026 và 3ds Max 2025 giả trong Program Files
        there = self.ask('cai')['co']
        self.assertIn('su', there)
        self.assertIn('max', there)
        self.assertNotIn('cad', there)
        folder = os.path.join(self.place, 'App có dấu')
        os.makedirs(folder)
        sign = os.path.join(self.place, 'da_mo.txt')
        source = os.path.join(self.place, 'mo.cs')
        with open(source, 'w', encoding='utf-8-sig') as f:
            f.write('class P { static void Main() { System.IO.File.WriteAllText(@"%s", System.Environment.CurrentDirectory); } }' % sign)
        program = os.path.join(folder, 'thu.exe')
        subprocess.run([os.path.join(os.environ['WINDIR'], 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'), '/nologo', '/target:winexe', '/out:' + program, source], check=True)
        self.assertEqual(self.ask('mo', tep=program.replace('\\', '/')), {'mo': True})
        end = time.time() + 20
        while not os.path.exists(sign) and time.time() < end:
            time.sleep(0.2)
        time.sleep(0.3)
        with open(sign, encoding='utf-8') as f:
            self.assertEqual(os.path.normcase(f.read()), os.path.normcase(folder))
        for wrong in (os.path.join(folder, 'khong_co.exe'), source, 'thu.exe'):
            self.assertIn('loi', self.ask('mo', tep=wrong))

    def test_6_film(self):
        """Ghép ảnh thành video bằng Media Foundation thật: đúng số giây, đúng cỡ, hình không lộn ngược, thiếu ảnh vẫn ghép được."""
        frames = []
        for number, (top, bottom) in enumerate([((200, 30, 30), (30, 30, 200)), ((30, 160, 30), (200, 200, 30))]):
            file = os.path.join(self.place, 'khung %d.jpg' % number)
            image = Image.new('RGB', (1600, 816), top)
            image.paste(bottom, (0, 408, 1600, 816))
            image.save(file, quality=90)
            frames.append({'tep': file, 'tren': '02:10:0%d  ·  SketchUp  ·  tủ bếp.skp' % number, 'duoi': 'Dựng hình: Tủ dưới', 'dem': '%d/3' % (number + 1), 'thieu': ''})
        frames.append({'tep': '', 'tren': '02:10:03  ·  3ds Max', 'duoi': 'Chạy lệnh', 'dem': '3/3', 'thieu': 'Không có ảnh bước này: Phần mềm đang bận hoặc treo'})
        film = os.path.join(self.place, 'phim thử.mp4')
        started = time.time()
        said = self.ask('ghep', tep=film, giay=1.5, to_da=45 * 1024 ** 2, anh=frames)
        print('ghép 3 bước hết %.1f giây: %s' % (time.time() - started, said), flush=True)
        self.assertNotIn('loi', said, said)
        self.assertEqual(said['giay'], 4.5)
        self.assertEqual(said['co'], os.path.getsize(film))
        import cv2
        video = cv2.VideoCapture(film)
        self.assertEqual((video.get(cv2.CAP_PROP_FRAME_WIDTH), video.get(cv2.CAP_PROP_FRAME_HEIGHT)), (1600, 900))
        self.assertAlmostEqual(video.get(cv2.CAP_PROP_FRAME_COUNT), 18, delta=1)
        pictures = []
        while True:
            ok, picture = video.read()
            if not ok:
                break
            pictures.append(picture[:, :, ::-1])
        self.near(pictures[2][100, 800], (200, 30, 30))
        self.near(pictures[2][700, 800], (30, 30, 200))
        self.near(pictures[8][100, 800], (30, 160, 30))
        for number in (2, 8, 14):
            path = os.path.join(self.place, 'xem%d.png' % number)
            Image.fromarray(pictures[number]).save(path)
            kg.picture('nhat_ky_%d' % number, path)
        # Dài: 300 bước, ảnh thật cỡ thật, để biết ghép hết bao lâu và nặng chừng nào
        started = time.time()
        said = self.ask('ghep', tep=film + '.dai.mp4', giay=1.5, to_da=45 * 1024 ** 2, anh=frames * 100)
        print('ghép 300 bước hết %.1f giây: %s' % (time.time() - started, said), flush=True)
        self.assertLess(said['co'], 45 * 1024 ** 2)


if __name__ == '__main__':
    unittest.main(verbosity=2)
