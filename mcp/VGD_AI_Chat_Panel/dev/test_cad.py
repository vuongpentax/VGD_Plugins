"""Khung chat trong AutoCAD: chương trình khung chat thật, phần nối AutoCAD thật chạy với AutoCAD giả, Claude Code giả.

Chạy trên Linux: python3 dev/test_cad.py <Test.exe của phần nối AutoCAD, dựng bằng mcs> (xem mcp/VGD_AutoCAD_MCP/CLAUDE.md). Trên Windows test_windows.py lo phần này với cửa sổ thật.
"""
import json
import os
import shutil
import sys
import tempfile
import unittest

import khung_gia as kg

DATA = tempfile.mkdtemp()
kg.prepare(DATA)
CAD = kg.repo / 'mcp/VGD_AutoCAD_MCP'
os.environ['VGD_TEST_CAD'] = 'mono "%s" python3 "%s" khung' % (os.path.abspath(sys.argv.pop(1)), CAD)
os.makedirs(os.path.join(DATA, 'VGD_AutoCAD_MCP'))
open(os.path.join(DATA, 'VGD_AutoCAD_MCP', 'VGD_AutoCAD_MCP.exe'), 'w').close()

LINE = 'GOI cad_draw ' + json.dumps({'hinh': [{'loai': 'line', 'diem': [[0, 0], [100, 0]]}]})


class Cad(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.khung = kg.Khung(kg.command('cad'), dict(os.environ, VGD_KHUNG=json.dumps({'pid': os.getpid()})))
        cls.khung.wait(lambda: cls.khung.last('setup') and cls.khung.last('setup')['state'] == 'ready')

    @classmethod
    def tearDownClass(cls):
        cls.khung.close()
        shutil.rmtree(DATA, ignore_errors=True)

    def mode(self, name):
        self.khung.call('pick_mode', name)
        self.khung.wait(lambda: self.khung.last('mode')['value'] == name)

    def count(self):
        said, _ = self.khung.turn('GOI cad_read_objects')
        return 0 if 'Không có đối tượng' in said[0] else int(said[0].split(' trong ')[1].split(':')[0])

    def test_1_look(self):
        self.khung.wait(lambda: self.khung.last('file') and self.khung.last('file')['file'].endswith('Mặt bằng.dwg'))
        self.assertEqual(self.khung.last('state')['app'], 'cad')
        self.assertEqual([x['id'] for x in self.khung.last('links')['list']], ['su', 'max'])
        said, asked = self.khung.turn('GOI DANH_SACH\nGOI cad_info')
        tools = said[0].split()[2:]
        self.assertTrue({'cad_draw', 'cad_modify', 'cad_run_lisp', 'cad_undo_last'} <= set(tools), tools)
        self.assertNotIn('cad_windows', tools)
        self.assertIn('OK', said[1])
        self.assertEqual(asked, [])
        self.assertIn('khung nhỏ nằm trong AutoCAD', kg.heard(DATA)[-1]['guide'])

    def test_2_levels(self):
        self.mode('acceptEdits')
        _, asked = self.khung.turn(LINE)
        self.assertEqual((asked, self.count()), ([], 1))
        self.mode('default')
        said, asked = self.khung.turn(LINE, answer=False)
        self.assertEqual([q['title'] for q in asked], ['Cho phép sửa trong AutoCAD?'])
        self.assertIn('LOI', said[0])
        self.assertEqual(self.count(), 1)
        self.mode('plan')
        said, asked = self.khung.turn(LINE)
        self.assertEqual((asked, self.count()), ([], 1))
        self.mode('acceptEdits')

    def test_3_undo_turn(self):
        before = self.count()
        self.khung.turn(LINE + '\n' + LINE + '\n' + LINE)
        self.assertEqual(self.khung.last('undo')['ready'], True)
        self.khung.call('undo_turn')
        self.khung.wait(lambda: '(3 bước)' in self.khung.last('message')['text'])
        self.assertEqual(self.count(), before)

    def test_4_files(self):
        old = 'D:/khong co/cu.dwg'
        code = 'GOI cad_run_lisp ' + json.dumps({'code': '(vl-file-delete "%s")' % old, 'xoa': [old]})
        _, asked = self.khung.turn(code, answer=False)
        self.assertEqual([(q['title'], q['files'], q['permanent']) for q in asked], [('Cho phép xoá, đổi tên hoặc chép file?', [old], True)])
        sneaky = 'GOI cad_run_lisp ' + json.dumps({'code': '(vl-file-delete "%s") (vl-file-delete (strcat "D:/a" ".dwg"))' % old, 'xoa': [old]})
        _, asked = self.khung.turn('xoá file %s đi\n%s' % (old, sneaky), answer=False)
        self.assertEqual(len(asked), 1)

    def test_5_new_chat(self):
        self.khung.call('new_chat')
        self.khung.wait(lambda: self.khung.last('state')['log'] == [])
        said, _ = self.khung.turn(LINE)
        self.assertIn('Gọi cad_info trước', said[0])


if __name__ == '__main__':
    unittest.main(verbosity=2)
