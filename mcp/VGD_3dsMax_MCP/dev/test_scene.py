"""Các công cụ dựng, sửa, xem cảnh, với 3ds Max giả. Chạy: python dev/test_scene.py"""
import base64
import ctypes
import os
import tempfile
import time
import unittest

import fake_max

RT = fake_max.install()
from vgd_max_mcp import risk, scene, store, true_color  # noqa: E402
from vgd_max_mcp.qt import QtGui  # noqa: E402

APP = QtGui.QGuiApplication([])


def said(result):
    return result['content'][0]['text']


class Tools(unittest.TestCase):
    def setUp(self):
        RT.__init__()
        self.tools = scene.Tools()

    def do(self, name, **args):
        plan = self.tools.plan(name, args)
        self.assertIsNone(plan.problem, plan.problem)
        return said(plan.run())

    def bad(self, name, **args):
        return self.tools.plan(name, args).problem or self.fail('phải báo sai')

    def test_build_uses_mm_and_low_corner(self):
        out = self.do('build', viec='tủ', mon=[{'ten': 'Hông', 'co': [18, 600, 2200], 'o': [0, 0, 100], 'lop': 'Tủ', 'vat_lieu': 'gỗ óc chó'}])
        box = RT.nodes[0]
        self.assertAlmostEqual(18 / 25.4, box.size[0])
        self.assertAlmostEqual(9 / 25.4, box.pos.x)
        self.assertAlmostEqual(100 / 25.4, box.pos.z)
        self.assertEqual(('Hông', 'Tủ', 'Gỗ óc chó'), (box.name, box.layer.name, box.material.name))
        self.assertIn('cỡ 18 x 600 x 2200 | góc nhỏ nhất (0, 0, 100)', out)
        self.assertIn('Đã tạo lớp Tủ.', out)

    def test_units_follow_scene(self):
        for kind, scale, one in [('#Millimeters', 1.0, 1.0), ('#centimeters', 1.0, 0.1), ('#meters', 1.0, 0.001), ('#inches', 2.0, 1 / 50.8)]:
            RT.units.SystemType, RT.units.SystemScale = kind, scale
            self.assertAlmostEqual(one, scene.Tools.unit())

    def test_many_places_are_instances_in_group(self):
        out = self.do('build', viec='đợt', nhom='Kệ', mon=[{'ten': 'Đợt', 'co': [800, 300, 18], 'o': [[0, 0, 0], [0, 0, 400]]}])
        self.assertEqual(['Đợt_001', 'Đợt_002', 'Kệ'], [n.name for n in RT.nodes])
        self.assertIn('Gom vào nhóm Kệ', out)
        self.assertEqual(1, len(RT.theHold.undo))

    def test_wrong_input_touches_nothing(self):
        for mon in ['x', [], [{'ten': 'A', 'co': [1, 2], 'o': [0, 0, 0]}], [{'ten': 'A', 'co': [1, 2, 0], 'o': [0, 0, 0]}], [{'co': [1, 2, 3], 'o': [0, 0, 0]}],
                    [{'ten': 'A', 'co': [1, 2, float('nan')], 'o': [0, 0, 0]}], [{'ten': 'A', 'co': [1, 2, 3], 'o': []}],
                    [{'ten': 'A', 'co': [1, 2, 3], 'o': [[0, 0, 0]] * 301}]]:
            self.assertIn('Chưa làm gì', self.bad('build', viec='x', mon=mon))
        self.assertEqual([], RT.nodes)

    def test_modify(self):
        self.do('build', viec='x', mon=[{'ten': 'A', 'co': [1000, 500, 100], 'o': [0, 0, 0]}])
        box = RT.nodes[0]
        self.do('modify', viec=[{'lam': 'dich', 'id': [box.handle], 'dich': [100, 0, 0]}, {'lam': 'xoay', 'id': [box.handle], 'goc': 90}])
        self.assertIn('cỡ 500 x 1000 x 100 | góc nhỏ nhất (350, -250, 0)', self.do('scene_info'))
        self.do('modify', viec=[{'lam': 'xoay', 'id': [box.handle], 'goc': 90, 'quanh': [0, 0, 0]}])
        self.assertAlmostEqual(-250 / 25.4, box.pos.x)
        self.assertAlmostEqual(600 / 25.4, box.pos.y)
        self.do('modify', viec=[{'lam': 'nhan_ban', 'id': [box.handle], 'dich': [0, 0, 200], 'so': 2}, {'lam': 'gan', 'id': [box.handle], 'ten': 'B'}])
        self.assertEqual(3, len(RT.nodes))
        self.assertAlmostEqual(400 / 25.4, RT.nodes[2].pos.z)
        self.assertIn('Không có món id', self.bad('modify', viec=[{'lam': 'xoa', 'id': [999]}]).replace('không có món', 'Không có món'))

    def test_failed_step_puts_scene_back(self):
        self.do('build', viec='x', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [0, 0, 0]}])
        number = RT.nodes[0].handle
        plan = self.tools.plan('modify', {'viec': [{'lam': 'xoa', 'id': [number]}, {'lam': 'an', 'id': [number]}]})
        with self.assertRaisesRegex(RuntimeError, 'huỷ cả lần sửa'):
            plan.run()
        self.assertEqual(1, len(RT.nodes))

    def test_group_parts_go_with_head(self):
        self.do('build', viec='x', nhom='G', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [[0, 0, 0], [50, 0, 0]]}])
        head = RT.nodes[-1].handle
        self.do('modify', viec=[{'lam': 'an', 'id': [head]}])
        self.assertTrue(all(n.isHidden for n in RT.nodes))
        self.do('modify', viec=[{'lam': 'xoa', 'id': [head]}])
        self.assertEqual([], RT.nodes)

    def test_script_kinds(self):
        self.assertEqual([], self.tools.plan('run_maxscript', {'code': 'objects.count'}).kinds)
        self.assertEqual([risk.DRAW], self.tools.plan('run_maxscript', {'code': 'sphere radius:10'}).kinds)
        self.assertIn('Khai đường dẫn', self.bad('run_maxscript', code='saveMaxFile "D:/a.max"'))
        self.assertIn('Bỏ undo', self.bad('run_maxscript', code='undo on (box())'))
        self.assertIn('VGD', self.bad('run_maxscript', code='x = "VGD_3dsMax_MCP"'))
        with tempfile.NamedTemporaryFile(suffix='.max') as old:
            plan = self.tools.plan('run_maxscript', {'code': 'saveMaxFile "%s"' % old.name.replace('\\', '/'), 'ghi_de': [old.name.replace('\\', '/')]})
            self.assertEqual([risk.SAVE, risk.OVERWRITE], plan.kinds)
            self.assertEqual([old.name.replace('\\', '/')], plan.files)

    def test_script_runs_in_one_undo_and_cancels_on_error(self):
        RT.on_execute = lambda code: RT.Box(1, 1, 1, RT.Point3(0, 0, 0)).name
        self.assertEqual('Kết quả: Box001', self.do('run_maxscript', code='box()'))
        self.assertEqual(1, len(RT.theHold.undo))

        def broken(_code):
            RT.Box(1, 1, 1, RT.Point3(0, 0, 0))
            raise RuntimeError('MAXScript exception raised.\n-- Unknown property')
        RT.on_execute = broken
        with self.assertRaisesRegex(RuntimeError, 'Unknown property'):
            self.tools.plan('run_maxscript', {'code': 'box()'}).run()
        self.assertEqual(1, len(RT.nodes))

    def test_undo_only_own_last_change(self):
        self.assertIn('Chưa có lần sửa', self.bad('undo_last'))
        self.do('build', viec='x', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [0, 0, 0]}])
        waiting = self.tools.plan('undo_last', {})
        RT.nodes[0].name = 'người dùng đổi'
        self.assertIn('thao tác khác', self.bad('undo_last'))
        self.assertRaises(scene.Bad, waiting.run)
        self.do('modify', viec=[{'lam': 'xoa', 'id': [RT.nodes[0].handle]}])
        self.assertIn('Đã lùi', self.do('undo_last'))
        self.assertEqual(['người dùng đổi'], [n.name for n in RT.nodes])

    def test_info_pages_and_filters(self):
        self.do('build', viec='x', mon=[{'ten': 'Ván', 'co': [10, 10, 10], 'o': [[i * 20, 0, 0] for i in range(50)], 'lop': 'Tủ'}, {'ten': 'Khác', 'co': [1, 1, 1], 'o': [0, 0, 0]}])
        out = self.do('scene_info')
        self.assertIn('Món 1 tới 40 trong 51', out)
        self.assertIn('Lớp: Tủ (50), 0 (1)', out)
        self.assertIn('1 mm = 0.03937007874 đơn vị', out)
        self.assertIn('Món 41 tới 51', self.do('scene_info', bat_dau=40))
        self.assertIn('trong 1 món khớp', self.do('scene_info', ten='khác'))
        self.assertIn('trong 50 món khớp', self.do('scene_info', lop='tủ', loai='box'))

    def test_backup_is_a_copy(self):
        os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
        self.assertEqual('', self.tools.backup())
        self.do('build', viec='x', mon=[{'ten': 'A', 'co': [10, 10, 10], 'o': [0, 0, 0]}])
        RT.maxFilePath, RT.maxFileName = 'D:\\Dự án\\', 'Bếp: 1.max'
        self.assertIn('Đã sao lưu', self.tools.backup())
        path, clear, new, quiet = RT.saved[0]
        self.assertEqual((False, False, True), (clear, new, quiet))
        self.assertTrue(os.path.isfile(path))

    def test_screenshot_gives_view_back(self):
        plan = self.tools.plan('screenshot', {'goc': 'tren', 'rong': 400})
        found = plan.run()['content'][0]
        image = QtGui.QImage.fromData(base64.b64decode(found['data']))
        self.assertEqual((400, 200), (image.width(), image.height()))
        self.assertEqual(['#view_top', '#view_persp_user', 'tm cũ'], RT.view_log)
        self.assertIn('Không có camera', self.bad('screenshot', camera='x'))


def parts(png):
    """Tên các phần trong tệp PNG."""
    at, found = 8, []
    while at < len(png):
        found.append(png[at + 4:at + 8])
        at += 12 + int.from_bytes(png[at:at + 4], 'big')
    return found


def seen(png):
    """Màu người dùng thấy: trình duyệt đổi màu theo gamma, bảng màu ghi kèm trong tệp rồi mới vẽ."""
    image = QtGui.QImage.fromData(png)
    if hasattr(QtGui, 'QColorSpace') and image.colorSpace().isValid():
        image.convertToColorSpace(QtGui.QColorSpace(QtGui.QColorSpace.SRgb))
    colors = [image.pixelColor(i * fake_max.BAND + 10, 250) for i in range(len(RT.colors))]
    return [(c.red(), c.green(), c.blue(), c.alpha()) for c in colors]


class Picture(unittest.TestCase):
    """Ảnh ghi chú và ảnh gửi bot phải cùng màu với khung nhìn trên màn hình."""

    def setUp(self):
        os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
        RT.__init__()
        self.addCleanup(setattr, true_color, 'screen', true_color.screen)
        self.windows, self.screen = [], lambda: fake_max.bands(RT.colors)
        true_color.screen = lambda window: self.windows.append(window) or self.screen()

    @staticmethod
    def covered(part, color):
        """Màn hình có một cửa sổ một màu che bên trái, hết chừng này phần khung nhìn."""
        image = fake_max.bands(RT.colors)
        for y in range(image.height()):
            for x in range(int(image.width() * part)):
                image.setPixelColor(x, y, QtGui.QColor(*color))
        return image

    def look(self, name, within=2):
        png = base64.b64decode(scene._picture(1800))
        for real, shown in zip(RT.colors, seen(png)):
            self.assertLessEqual(max(abs(a - b) for a, b in zip(real + (255,), shown)), within, '%s: %s ra %s' % (name, real, shown))
        self.assertFalse({b'gAMA', b'iCCP', b'cHRM', b'sRGB'} & set(parts(png)), name)

    def test_gamma_on_save(self):
        for setting in (1.0, 2.2):
            RT.save_gamma = setting
            self.look(setting)

    def test_tag_in_file(self):
        """Điểm ảnh đúng mà tệp ghi kèm gamma sai thì trình duyệt vẫn vẽ ra sáng lóa."""
        RT.tag = 2.2
        self.look('gamma ghi kèm')

    def test_machine_of_the_report(self):
        """Lỗi báo ngày 30/12/2026: xám 128 ra 240, 96 ra 233, đen vẫn đen, tức bị làm sáng ba lần, mà getPixels không thấy chi lạ."""
        RT.tag, RT.dib_steps, RT.deaf = 2.2, 1, True
        self.look('máy báo lỗi', 3)

    def test_way_is_found_and_kept(self):
        """Dò ra cách chụp đúng màu thì nhớ, lần sau màn hình không so được vẫn dùng."""
        RT.save_gamma = 2.2
        self.look('dò')
        self.assertEqual([77], self.windows)
        self.assertEqual([False, 1.0, 1.0], store.settings()['anh_khung_nhin'])
        self.screen = lambda: None
        self.look('nhớ')
        # Đổi Preferences thì dò lại
        RT.deaf, self.screen = True, lambda: fake_max.bands(RT.colors)
        self.look('dò lại', 3)

    def test_refused_way_is_skipped(self):
        RT.save_gamma, save = 2.2, RT.save

        def picky(shot, gamma=None):
            if gamma == 1.0:
                raise RuntimeError('không nhận gamma')
            save(shot, **({'gamma': gamma} if gamma else {}))
        RT.save = picky
        self.addCleanup(delattr, RT, 'save')
        self.look('từ chối một cách', 3)

    def test_other_windows_on_top(self):
        RT.dib_steps, RT.deaf = 1, True
        for part, color in ((0.5, (247, 247, 245)), (0.6, (40, 40, 40))):
            store.save({'anh_khung_nhin': None})
            self.screen = lambda: self.covered(part, color)
            self.look((part, color), 3)
            self.assertAlmostEqual(2.2, store.settings()['anh_khung_nhin'][2], delta=0.1)

    def test_hidden_view_teaches_nothing(self):
        """Bị che kín, hay khung nhìn trơn một màu dưới cửa sổ khác: không được đoán bừa rồi nhớ."""
        for name, colors, screen in (('che kín', RT.colors, self.covered(1, (250, 250, 250))), ('màn hình đen', RT.colors, self.covered(1, (0, 0, 0))),
                                     ('trơn', [(90, 90, 90)], self.covered(1, (247, 247, 247))), ('cảnh khác', RT.colors, fake_max.bands(RT.colors[5:] + RT.colors[:5]))):
            RT.colors, self.screen = colors, lambda: screen
            self.look(name)
            self.assertNotIn('anh_khung_nhin', store.settings(), name)

    def test_bot_gets_same_picture(self):
        """Chụp góc khác: so màu trước khi đổi góc, ảnh bot nhận cũng đúng màu."""
        RT.tag, RT.dib_steps, RT.deaf = 2.2, 1, True
        self.screen = lambda: self.assertEqual([], RT.view_log) or fake_max.bands(RT.colors)
        found = scene.Tools().plan('screenshot', {'goc': 'tren', 'rong': 1600}).run()['content'][0]
        self.assertLessEqual(abs(seen(base64.b64decode(found['data']))[1][0] - 128), 3)

    @unittest.skipUnless(os.name == 'nt', 'cần Windows')
    def test_real_screen(self):
        """Đọc đúng điểm ảnh của một cửa sổ thật, cửa sổ đã đóng thì thôi."""
        self.doCleanups()
        user, gdi = ctypes.WinDLL('user32'), ctypes.WinDLL('gdi32')
        user.CreateWindowExW.restype = user.GetDC.restype = gdi.CreateSolidBrush.restype = ctypes.c_void_p
        # STATIC không viền, hiện trên cùng
        window = user.CreateWindowExW(8, 'STATIC', None, 0x90000000, 60, 40, 300, 200, None, None, None, None)
        self.assertTrue(window)
        try:
            user.UpdateWindow(ctypes.c_void_p(window))
            paper = ctypes.c_void_p(user.GetDC(ctypes.c_void_p(window)))
            for i, (r, g, b) in enumerate(RT.colors):
                user.FillRect(paper, (ctypes.c_long * 4)(i * 20, 0, i * 20 + 20, 200), ctypes.c_void_p(gdi.CreateSolidBrush(r | g << 8 | b << 16)))
            gdi.GdiFlush()
            time.sleep(0.5)
            image = true_color.screen(window)
            self.assertEqual((300, 200), (image.width(), image.height()))
            self.assertEqual(RT.colors, [true_color._rgb(image.pixel(i * 20 + 10, 100)) for i in range(len(RT.colors))])
        finally:
            user.DestroyWindow(ctypes.c_void_p(window))
        self.assertIsNone(true_color.screen(window))

    def test_alpha(self):
        RT.alpha = 40
        self.look('trong suốt')


if __name__ == '__main__':
    unittest.main()
