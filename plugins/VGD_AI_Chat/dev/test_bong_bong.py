"""Bong bóng nổi trên cửa sổ Chromium nhúng (CEF) thật, cùng cách SketchUp làm hộp thoại: cắt hình tròn, bấm, kéo bằng chuột thật. Không có SketchUp thật.

python dev/test_bong_bong.py     (Windows, Python 3.9 có cefpython3 và pillow, Ruby trong PATH)
"""
import os
import pathlib
import subprocess
import sys
import tempfile
import threading

here = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent.parent.parent / 'mcp/VGD_AI_Chat_Panel/dev'))
import cua_so_that as cs  # noqa: E402

folder = tempfile.mkdtemp()
PIPE = subprocess.PIPE
shown = subprocess.Popen([sys.executable, str(here / 'bong_bong_cua_so.py'), folder], stdin=PIPE, stdout=PIPE, encoding='utf-8')
line = ''
while not line.startswith('CUA_SO'):
    line = shown.stdout.readline()
    if not line:
        sys.exit('Không mở được cửa sổ Chromium để thử')
main, view, dialog = [int(n) for n in line.split()[1:]]
area = cs.rect(view)
ruby = subprocess.Popen(['ruby', str(here / 'bong_bong_dieu_khien.rb'), str(area[2] - area[0]), str(area[3] - area[1]), str(shown.pid)], stdin=PIPE, stdout=PIPE, encoding='utf-8')


def carry(source, target, keep):
    for text in source:
        keep.append(text)
        target.write(text)
        target.flush()


# Trang gọi sang thì đưa cho Ruby, Ruby trả lời thì đưa cho trang
heard_page, heard_ruby = [], []
threading.Thread(target=carry, args=(shown.stdout, ruby.stdin, heard_page), daemon=True).start()
threading.Thread(target=carry, args=(ruby.stdout, shown.stdin, heard_ruby), daemon=True).start()
cs.check('trang báo sẵn sàng', bool(cs.wait(lambda: any('ready' in t for t in heard_page), 40)))
cs.ready(dialog, up=66)
cs.bubble(dialog, area, 'sketchup_bong_bong')
cs.check('Ruby còn chạy, không báo lỗi', ruby.poll() is None)
before = cs.rect(dialog)
cs.user32.SetWindowPos(cs.P(main), None, 60, 45, 0, 0, 0x0015)
cs.settle(dialog, lambda: None)
cs.check('dời cửa sổ chính thì bong bóng đi theo', cs.rect(dialog)[0] - before[0] == 30 and cs.rect(dialog)[1] - before[1] == 25, (before, cs.rect(dialog)))
ruby.kill()
shown.kill()
print('Hỏng %d: %s' % (len(cs.bad), cs.bad), flush=True)
os._exit(1 if cs.bad else 0)
