"""Bộ lọc MAXScript: việc nào phải hỏi, việc nào chỉ đọc. Chạy: python dev/test_risk.py"""
import unittest

import fake_max

fake_max.install()
from vgd_max_mcp import risk  # noqa: E402


class Kinds(unittest.TestCase):
    def test_files_and_outside(self):
        for code, kind in [
            ('deleteFile @"D:\\a.txt"', risk.DELETE), ('renamefile "a" "b"', risk.DELETE), ('f = createFile "a.txt"', risk.WRITE),
            ('saveMaxFile "a.max"', risk.SAVE), ('save bm', risk.SAVE), ('save (getThing())', risk.SAVE), ('exportFile "a.fbx" #noPrompt', risk.SAVE),
            ('render outputFile:"D:/a.png"', risk.WRITE), ('rendOutputFilename = "a.png"', risk.WRITE),
            ('openFile "a.txt" mode:"wt"', risk.WRITE), ('openFile "a.txt" mode:m', risk.WRITE),
            ('DOSCommand "del a"', risk.RUN), ('ShellLaunch "a.exe" ""', risk.RUN), ('dotNetClass "System.IO.File"', risk.LOWLEVEL),
            ('python.execute "x"', risk.LOWLEVEL), ('loadMaxFile "a.max"', risk.SCENE), ('max file save', risk.SCENE), ('MAX  undo', risk.SCENE),
            ('resetMaxFile #noPrompt', risk.SCENE), ('fileIn "a.ms"', risk.LOAD), ('mergeMAXFile "a.max"', risk.LOAD), ('execute "1+1"', risk.INDIRECT),
            ('callbacks.addScript #x "y"', risk.INDIRECT), ('units.SystemType = #meters', risk.SETTINGS), ('max preferences', risk.SETTINGS), ('sysInfo.username', risk.MACHINE),
        ]:
            with self.subTest(code=code):
                self.assertIn(kind, risk.kinds(code))

    def test_words_in_text_and_comments_do_not_count(self):
        for code in ['b.name = "deleteFile"', 'box() -- saveMaxFile "a"', '/* DOSCommand "x" */ sphere()', "$'save me'.pos", 'openFile "a.txt"', 'openFile "a.txt" mode:"r"',
                     'b.max.z', 'select $save_01']:
            with self.subTest(code=code):
                self.assertEqual([], risk.kinds(code))

    def test_reads_only(self):
        for code in ['objects.count', 'local a = 0\nfor o in objects do a += 1\na', 'for o in geometry where classOf o == Box collect o.name', '$Tu_ao.pos', '$.width * 2',
                     'units.SystemType', 'getNodeByName "Tủ"', 'local n = getNodeByName "Tủ", p = n.pos\np.x', 'LayerManager.count', '(for i = 1 to 3 collect i).count',
                     'polyop.getNumFaces $', 'if selection.count > 0 then selection[1].name else "không"', 'local o = $\no.max.z - o.min.z',
                     'format "%" 3']:
            with self.subTest(code=code):
                self.assertTrue(risk.reads_only(code))

    def test_changes(self):
        for code in ['box()', 'Box length:10', '$.pos = [0,0,0]', '$.pos.x += 5', 'delete $', 'move $ [1,0,0]', 'a = 3', 'sliderTime = 10', 'local a = $\na.width = 5',
                     'addModifier $ (Bend())', 'polyop.setVert $ 1 [0,0,0]', 'units.setSomething 3', 'for o in objects do hide o', '$.setmaterial 3', 'local a = #(1)\na[1] = 5',
                     'local x = $\nx.convertToMesh()', 'lamGiDo $', 'LayerManager.newLayer()', 'render()', 'local f = move\nf $ [1,0,0]', 'global a', 'classOf $ == Box()', 'a == Box length:3',
                     'animate on $.pos', 'on x do y', 'local s = $\nfor i in s do i.material = m']:
            with self.subTest(code=code):
                self.assertFalse(risk.reads_only(code) and not risk.kinds(code))

    def test_undo_and_paths(self):
        for code in ['undo "x" on (box())', 'with undo off (box())', 'undo off (box())', 'undo on box()']:
            self.assertTrue(risk.writes_undo(code), code)
        self.assertFalse(risk.writes_undo('b.name = "undo on"'))
        self.assertEqual(['D:\\Dự án\\a.max', 'C:/b.txt'], risk.paths('saveMaxFile @"D:\\Dự án\\a.max"; deleteFile "C:/b.txt"; print "abc"'))

    def test_clear(self):
        """Tin nhắn đã nhờ rồi thì khung chat khỏi hỏi lại, nên phải chắc lệnh chỉ đụng đúng file đã khai."""
        old, new = 'D:/Dự án/a.max', 'D:/Dự án/b.max'
        for code, files in [('deleteFile "D:/Dự án/a.max"', [old]), ('deleteFile @"D:\\Dự án\\a.max"', [old]), ('deleteFile ("D:/Dự án/a.max")', [old]), ('renameFile "D:/Dự án/a.max" "D:/Dự án/b.max"', [old, new]),
                            ('saveMaxFile (maxFilePath + maxFileName)', [old]), ('saveMaxFile "D:/Dự án/a.max" quiet:true', [old]), ('exportFile "D:/Dự án/a.max" #noPrompt', [old])]:
            self.assertTrue(risk.clear(code, files, old), code)
        for code, files in [('deleteFile (d + "a.max")', [old]), ('deleteFile ("D:/Dự án/a.max" + s)', [old]), ('deleteFile "D:/Dự án/a.max"; deleteFile f', [old]), ('f = deleteFile; f "D:/Dự án/a.max"', [old]),
                            ('saveMaxFile x', [old]), ('renameFile "D:/Dự án/a.max" y', [old]), ('deleteFile "D:/Dự án/a.max"', [new]), ('for f in getFiles "D:/*" do deleteFile f', [old]),
                            ('f = openFile "D:/Dự án/a.max" mode:"w"', [old])]:
            self.assertFalse(risk.clear(code, files, old), code)

    def test_mask_keeps_places(self):
        code = 'a = "do (" -- do (\n$\'x\'.pos /* ( */ do (b)'
        view = risk.mask(code)
        self.assertEqual((len(code), code.index('do (b)')), (len(view), view.index('do (')))
        self.assertEqual(1, view.count('('))

    def test_waits(self):
        for code in ['messageBox "x"', 'p = pickPoint()', 'createDialog r']:
            self.assertTrue(risk.waits(code), code)
        self.assertFalse(risk.waits('b.name = "messageBox"'))

    def test_vague(self):
        """Cấp Toàn quyền của khung chat: đường dẫn ghép thì từ chối, viết thẳng thì cất bản cũ của mọi file có tên trong lệnh."""
        for code in ['deleteFile (d + "a.max")', 'saveMaxFile x', 'for f in getFiles "D:/*" do deleteFile f']:
            self.assertTrue(risk.vague(code), code)
        many = ['D:/%d.max' % number for number in range(10)]
        code = '; '.join('deleteFile "%s"' % path for path in many)
        self.assertEqual((risk.vague(code), risk.named(code)), (False, many))


if __name__ == '__main__':
    unittest.main()
