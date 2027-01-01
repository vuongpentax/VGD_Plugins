"""Các công cụ dựng, sửa, xem cảnh, với 3ds Max giả. Chạy: python dev/test_scene.py"""
import base64
import ctypes
import os
import re
import tempfile
import time
import unittest

import fake_max

RT = fake_max.install()
from vgd_max_mcp import chay, may, risk, scene, store, true_color  # noqa: E402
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
        self.assertEqual([], RT.zooms)  # cảnh trống thì không có gì để phóng
        self.assertIn('Không có camera', self.bad('screenshot', camera='x'))


def copied(code):
    """Tệp mà 3ds Max được bảo chạy."""
    return re.search(r'fileIn "(.*?)" quiet', code).group(1).replace('\\\\', '\\')


class Script(unittest.TestCase):
    """Chạy MAXScript: chỉ đúng dòng lỗi, lấy chữ in ra, chạy tệp .ms, tự dừng khi quá sức máy."""

    def setUp(self):
        os.environ['LOCALAPPDATA'] = tempfile.mkdtemp()
        RT.__init__()
        self.tools = scene.Tools()

    def plan(self, **args):
        found = self.tools.plan('run_maxscript', args)
        self.assertIsNone(found.problem, found.problem)
        return found

    def fails(self, **args):
        with self.assertRaises(RuntimeError) as caught:
            self.plan(**args).run()
        return str(caught.exception)

    def script(self, words, name='tủ.ms', encoding='utf-8'):
        path = os.path.join(tempfile.mkdtemp(), name)
        with open(path, 'w', encoding=encoding, newline='') as f:
            f.write(words)
        return path

    def test_running_error_shows_line_and_code(self):
        # Dòng trong 3ds Max tính cả một dòng khung chat thêm phía trước
        RT.on_execute = lambda code: 'VGD_LOI|4|undefined|-- Unknown property: "chieuCao" in $Box|stack'
        said = self.fails(code='b = box()\nb.width = 5\nb.chieuCao = 3\nb.pos = [0,0,0]')
        self.assertIn('Unknown property', said)
        self.assertIn(' 2| b.width = 5\n>3| b.chieuCao = 3\n 4| b.pos', said)

    def test_line_from_stack_when_not_told(self):
        RT.on_execute = lambda code: 'VGD_LOI|undefined|undefined|-- Lỗi|>> MAXScript Rollout: filename: ; position: 20; line: 3'
        self.assertIn('>2| hai', self.fails(code='box()\nhai\nba'))

    def test_syntax_error_shows_line(self):
        def broken(_code):
            raise RuntimeError('Compile error: Syntax error: at ), expected <factor>\n  In line: for i = 1 to 3 do (vgdCanh(); box) )')
        RT.on_execute = broken
        said = self.fails(code='a = 1\nfor i = 1 to 3 do ( box) )\nb = 2')
        self.assertIn('Syntax error', said)
        self.assertNotIn('vgdCanh', said)
        RT.on_execute = lambda _code: (_ for _ in ()).throw(RuntimeError('Compile error: Syntax error\n  In line: b = = 2'))
        self.assertIn('>2| b = = 2', self.fails(code='a = 1\nb = = 2'))

    def test_syntax_line_found_through_guard(self):
        RT.on_execute = lambda _code: (_ for _ in ()).throw(RuntimeError('Compile error: x\n  In line: for i = 1 to 3 do (vgdCanh(); box'))
        self.assertIn('>2|   for i = 1 to 3 do ( box', self.fails(code='a = 1\n  for i = 1 to 3 do ( box'))

    def test_printed_words_come_back(self):
        RT.printed = 'xin chào\n5'
        self.assertEqual('Kết quả: OK\nIn ra:\nxin chào\n5', said(self.plan(code='print "xin chào"; print 5').run()))
        self.assertFalse(os.path.exists(RT.logs[0]))
        self.assertEqual('Kết quả: OK', said(self.plan(code='objects.count').run()))
        self.assertEqual(1, len(RT.logs))
        RT.printed = 'x' * 5000
        self.assertIn('[2000 ký tự đầu bị bỏ bớt]', said(self.plan(code='format "%" 1').run()))

    def test_loops_get_a_stop(self):
        for code, wanted in [('for i = 1 to 9 do (\nbox()\n)', 'for i = 1 to 9 do (vgdCanh();\nbox()\n)'), ('for o in x collect (o.name)', 'for o in x collect (vgdCanh();o.name)'),
                             ('while a do\n( b )', 'while a do\n(vgdCanh(); b )'), ('print "do (" -- do (\nx', 'print "do (" -- do (\nx'), ('for i in x do box()', 'for i in x do box()'),
                             ('macroScript A category:"b" (for i in x do (y))', 'macroScript A category:"b" (for i in x do (y))')]:
            self.assertEqual(wanted, chay.guarded(code))
        self.plan(code='for i = 1 to 9 do (box())').run()
        self.assertTrue(any('do (vgdCanh();box())' in code for code in RT.scripts))
        self.assertEqual('vgdCanhBat = false', [code for code in RT.scripts if 'GetTriMesh' not in code][-1])
        arm = next(code for code in RT.scripts if 'fn vgdCanh' in code)
        self.assertIn('vgdCanhHan = 120000', arm)
        self.assertIn('.dung"', arm)

    def test_old_stop_does_not_stop_the_next(self):
        os.makedirs(os.path.dirname(chay.stop_file()))
        open(chay.stop_file(), 'w').close()
        RT.on_execute = lambda _code: self.assertFalse(os.path.exists(chay.stop_file())) or 'OK'
        self.plan(code='box()').run()

    def test_file_is_read_before_asking(self):
        path = self.script('for i = 1 to 3 do (\nbox()\n)')
        plan = self.plan(tep=path, tham_so=['500', 'gỗ "sồi"'])
        self.assertEqual(([risk.DRAW], False), (plan.kinds, plan.waits))
        self.assertIn('box()', plan.detail)
        seen = []
        RT.on_execute = lambda code: seen.append(chay._bytes(copied(code))) or 'OK'
        plan.run()
        self.assertTrue(seen[0].startswith(b'\xef\xbb\xbf'))
        self.assertIn(b'do (vgdCanh();', seen[0])
        self.assertIn('global vgdThamSo = #(500, "gỗ \\"sồi\\"")', RT.scripts)
        # Đổi nội dung thì vé cũ hết dùng được
        with open(path, 'a') as f:
            f.write('\ndeleteFile "D:/a.txt"')
        self.assertIn('Khai đường dẫn', self.tools.plan('run_maxscript', {'tep': path}).problem)
        changed = self.plan(tep=path, xoa=['D:/a.txt'])
        self.assertIn(risk.DELETE, changed.kinds)
        self.assertNotEqual(plan.stamp, changed.stamp)

    def test_file_error_names_file_and_line(self):
        path = self.script('a = 1\nb.x = 2\n', 'ghế.ms')
        RT.on_execute = lambda code: 'VGD_LOI|2|%s|-- Unknown property|' % copied(code)
        found = self.fails(tep=path)
        self.assertIn('trong ghế.ms', found)
        self.assertIn('>2| b.x = 2', found)
        RT.on_execute = lambda code: 'VGD_LOI|7|C:\\Scripts\\khac.ms|-- Lỗi|'
        self.assertIn('trong khac.ms: -- Lỗi\nDòng 7.', self.fails(tep=path))

    def test_file_that_needs_its_place_runs_there(self):
        path = self.script('include "b.ms"')
        self.plan(tep=path).run()
        self.assertTrue(any(chay.literal(path) in code for code in RT.scripts))

    def test_locked_file_and_wrong_paths(self):
        plan = self.plan(tep=self.script('x', 'khoa.mse'))
        self.assertIn(risk.UNKNOWN, plan.kinds)
        self.assertFalse(plan.clear)
        for path in ['a.ms', self.script('x', 'a.txt'), os.path.join(tempfile.mkdtemp(), 'mất.ms')]:
            self.assertIn('Chưa làm gì', self.tools.plan('run_maxscript', {'tep': path}).problem)
        self.assertIn('VGD', self.tools.plan('run_maxscript', {'tep': self.script('x = "VGD_3dsMax_MCP"')}).problem)
        self.assertTrue(self.plan(tep=self.script('messageBox "x"')).waits)

    def test_too_heavy_is_put_back(self):
        def heavy(_code):
            RT.Box(1, 1, 1, RT.Point3(0, 0, 0)).faces = 6000000
            return 'OK'
        RT.on_execute = heavy
        found = self.fails(code='box()')
        self.assertIn('6.000.000 mặt', found)
        self.assertIn('Đã huỷ cả lần sửa này', found)
        self.assertEqual([], RT.nodes)
        plan = self.plan(code='box()', vuot_nguong=True)
        self.assertIn(risk.HEAVY, plan.kinds)
        plan.run()
        self.assertEqual(1, len(RT.nodes))
        self.assertTrue(any('vgdCanhHan = 300000' in code for code in RT.scripts))


    def test_untouched_scene_is_not_counted_twice(self):
        RT.on_execute = lambda _code: RT.Box(1, 1, 1, RT.Point3(0, 0, 0)).name
        count = lambda: sum('GetTriMeshFaceCount' in code for code in RT.scripts)
        self.plan(code='box()').run()
        self.assertEqual(2, count())
        self.plan(code='box()').run()
        self.assertEqual(3, count())
        RT.nodes[0].name = 'người dùng đổi'
        self.plan(code='box()').run()
        self.assertEqual(5, count())


class More(unittest.TestCase):
    """Lưới, modifier, số mặt, lệnh đã cài, chụp kiểu lưới."""
    setUp, plan = Script.setUp, Script.plan

    def do(self, name, **args):
        plan = self.tools.plan(name, args)
        self.assertIsNone(plan.problem, plan.problem)
        return plan.run()

    def bad(self, name, **args):
        return self.tools.plan(name, args).problem or self.fail('phải báo sai')

    def box(self):
        self.do('build', viec='x', mon=[{'ten': 'Ghế', 'co': [254, 254, 254], 'o': [0, 0, 0]}])
        return RT.nodes[0]

    def test_ids_go_round(self):
        """Lỗi báo ngày 31/12/2026: scene_info vừa đưa id mà modify nói không có."""
        box = self.box()
        number = int(re.search(r'id (\d+) \|', said(self.do('scene_info'))).group(1))
        self.assertNotEqual(number, RT.getHandleByAnim(box))
        self.do('modify', viec=[{'lam': 'xoa', 'id': [number]}])
        self.assertEqual([], RT.nodes)

    def test_modifier(self):
        box = self.box()
        found = said(self.do('modify', viec=[{'lam': 'modifier', 'id': [box.handle], 'modifier': 'TurboSmooth', 'thong_so': {'iterations': 2}},
                                             {'lam': 'modifier', 'id': [box.handle], 'modifier': 'Shell', 'thong_so': {'outerAmount': '25.4 mm'}}]))
        self.assertEqual(['Shell', 'TurboSmooth'], [m.kind for m in box.modifiers])
        self.assertAlmostEqual(1.0, box.modifiers[0].outerAmount)
        self.assertIn('192 mặt, 8 đỉnh | modifier từ trên xuống: Shell, TurboSmooth', found)
        self.do('modify', viec=[{'lam': 'modifier', 'id': [box.handle], 'modifier': 'TurboSmooth', 'thong_so': {'iterations': 1}}])
        self.assertEqual((2, 1), (len(box.modifiers), box.modifiers[1].iterations))
        self.do('modify', viec=[{'lam': 'bo_modifier', 'id': [box.handle], 'modifier': 'Shell'}])
        self.assertEqual(['TurboSmooth'], [m.kind for m in box.modifiers])
        for name in ['Khong_Co', 'Box', 'a; b', '']:
            self.assertIn('Chưa làm gì', self.bad('modify', viec=[{'lam': 'modifier', 'id': [box.handle], 'modifier': name}]))
        with self.assertRaisesRegex(RuntimeError, 'Có: iterations'):
            self.do('modify', viec=[{'lam': 'modifier', 'id': [box.handle], 'modifier': 'TurboSmooth', 'thong_so': {'sai': 1}}])
        with self.assertRaisesRegex(RuntimeError, 'quá mức'):
            self.do('modify', viec=[{'lam': 'modifier', 'id': [box.handle], 'modifier': 'TurboSmooth', 'thong_so': {'iterations': 12}}])

    def test_mesh(self):
        found = said(self.do('build', viec='nêm', mon=[{'ten': 'Nêm', 'dinh': [[0, 0, 0], [254, 0, 0], [0, 254, 0]], 'mat': [[1, 2, 3]], 'o': [25.4, 0, 0]}]))
        self.assertIn('Đã dựng 1 khối', found)
        self.assertIn('[10, 0, 0]', RT.mesh)
        self.assertIn('#(1, 2, 3)', RT.mesh)
        self.assertEqual(('Nêm', 1.0), (RT.nodes[0].name, round(RT.nodes[0].pos.x, 6)))
        for face in [[1, 2], [1, 2, 4], [0, 1, 2], [1, 1, 2], 'x']:
            self.assertIn('mặt 1', self.bad('build', viec='x', mon=[{'ten': 'A', 'dinh': [[0, 0, 0]] * 3, 'mat': [face]}]))

    def test_scene_weight(self):
        box = self.box()
        box.faces = 1234567
        found = said(self.do('scene_info'))
        self.assertIn('Cả cảnh 1.234.567 mặt tam giác, 8 đỉnh. Nặng nhất: Ghế (%d) 1.234.567' % box.handle, found)
        self.assertEqual(os.name == 'nt', 'RAM: 3ds Max đang dùng' in found)
        if os.name == 'nt':
            used, free, total = may.memory()
            self.assertTrue(0 < used < total and 0 < free < total)

    def test_shaded_shot_of_items(self):
        box = self.box()
        self.do('screenshot', mon=[box.handle], luoi='canh')
        self.assertEqual([((0.0, 0.0, 0.0), (10.0, 10.0, 10.0))], [tuple(tuple(round(v, 6) for v in p) for p in zoom) for zoom in RT.zooms])
        self.assertEqual(['#smoothhighlights', True, '#smoothhighlights', False], RT.view_log[:4])
        self.assertEqual((['#smoothhighlights', False], 'tm cũ'), (RT.level, RT.view[1]))
        self.assertIn('Không có món', self.bad('screenshot', mon=[999]).replace('không có món', 'Không có món'))
        # Đang nhìn qua camera thì phóng tới món không được kéo camera đi
        camera = RT.view[2] = fake_max.Node(RT, 'Physical', name='Cam')
        RT.view_log[:] = []
        self.do('screenshot', mon=[box.handle])
        self.assertEqual(['#view_persp_user', camera], [v for v in RT.view_log if v in ('#view_persp_user', camera)])

    def test_flat_view_zoom_comes_back(self):
        self.box()
        RT.view[0] = '#view_top'
        self.do('screenshot', goc='truoc')
        self.assertEqual(((0.0, 100.0, 500.0), (200.0, 0.0, 500.0)), RT.zooms[-1])

    def test_macro(self):
        RT.macro_list = '12 "Trai_San" "VGD" "VGD" "C:\\\\m\\\\San.mcr" "" 0\n13 "Xuat" "Batch Exporter" "Batch Exporter" "C:/m/xuat.mcr" "" 0\nrác\n'
        self.assertIn('Có 2 lệnh đã cài. Nhóm: Batch Exporter (1), VGD (1)', said(self.do('macro')))
        self.assertIn('12: Trai_San, nhóm VGD (San.mcr)', said(self.do('macro', tim='vgd san')))
        self.assertIn('Không có lệnh', self.bad('macro', chay=99))
        waiting = []
        self.tools.later = waiting.append
        plan = self.tools.plan('macro', {'chay': 13})
        self.assertEqual([risk.UNKNOWN], plan.kinds)
        plan.run()
        self.assertEqual([], RT.ran)  # trả lời bot trước rồi mới chạy
        waiting[0]()
        self.assertEqual([13], RT.ran)
        self.assertIn('Xuat, nhóm Batch Exporter (xuat.mcr), đã xong', said(self.do('macro')))

    def test_render(self):
        def render(**how):
            self.how = dict(how, luot=RT.renderers.current.progressive_passLimit)
            return RT._dib(False)
        RT.render = render
        self.addCleanup(delattr, RT, 'render')
        RT.renderers.current = RT.Modifier('Corona', progressive_passLimit=0)
        plan = self.tools.plan('screenshot', {'anh': 'render', 'rong': 400})
        self.assertEqual([risk.HEAVY], plan.kinds)
        image = QtGui.QImage.fromData(base64.b64decode(plan.run()['content'][0]['data']))
        self.assertEqual(400, image.width())
        self.assertEqual((400, 200, 10), (self.how['outputwidth'], self.how['outputheight'], self.how['luot']))
        self.assertEqual(0, RT.renderers.current.progressive_passLimit)
        RT.on_execute = lambda _code: RT._dib(False)
        self.assertEqual([], self.tools.plan('screenshot', {'anh': 'vfb'}).kinds)
        self.assertEqual('image', self.do('screenshot', anh='vfb')['content'][0]['type'])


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
