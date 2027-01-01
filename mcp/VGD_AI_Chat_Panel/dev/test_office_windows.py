"""Phần nối Office với lớp COM thật của Windows và Ruby trong gói cài: python dev/test_office_windows.py <thư mục đã cài>

Excel giả (ExcelGia.cs) đăng ký tên Excel.Application cho riêng người dùng này, nên chỉ chạy trên máy test không có Office.
Còn so tên lệnh COM mà app/office gọi với danh sách của Microsoft, vì máy test không có Office để gọi thử.
"""
import http.server
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request
import winreg
import zipfile

assert os.environ.get('GITHUB_ACTIONS') == 'true', 'chỉ chạy trên GitHub Actions'
here = Path(__file__).resolve().parent
installed = Path(sys.argv[1])
CLSID = '{6B0C2B0E-6E0B-4E53-9B52-0D2B6E1F7A10}'
csc = Path(os.environ['WINDIR']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
bad = []


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else f'  {detail}'), flush=True)
    if not ok:
        bad.append(name)


class Link:
    """Chạy noi.rb đúng như office.rb chạy: rubyw trong gói, kết quả ghi ra tệp."""
    def __init__(self, place, app):
        self.out = place / f'ra_{time.time_ns()}.txt'
        self.file = open(self.out, 'wb')
        self.process = subprocess.Popen([installed / 'ruby/bin/rubyw.exe', '--disable=gems', installed / 'app/office/noi.rb', app], stdin=subprocess.PIPE, stdout=self.file, stderr=self.file)
        self.last = 0

    def call(self, name, args, **meta):
        self.last += 1
        message = {'jsonrpc': '2.0', 'id': self.last, 'method': 'tools/call', 'params': {'name': name, 'arguments': args, '_meta': meta}}
        self.process.stdin.write((json.dumps(message, ensure_ascii=False) + '\n').encode('utf-8'))
        self.process.stdin.flush()
        finish = time.time() + 30
        while time.time() < finish:
            for line in self.out.read_bytes().split(b'\n'):
                if line.startswith(b'{') and json.loads(line).get('id') == self.last:
                    result = json.loads(line)['result']
                    return result['content'][0]['text'], result['isError'], result['_meta'].get('sao')
            time.sleep(.05)
        return 'quá giờ: ' + self.out.read_text(encoding='utf-8', errors='replace')[:1500], True, None

    def close(self):
        self.process.stdin.close()
        self.process.wait(10)
        self.file.close()


class ArchicadGia(http.server.BaseHTTPRequestHandler):
    ANSWERS = {'API.IsAlive': {'isAlive': True}, 'API.GetProductInfo': {'version': 27, 'buildNumber': 5003, 'languageCode': 'INT'}, 'API.IsAddOnCommandAvailable': {'available': False}}

    def do_POST(self):
        asked = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        body = json.dumps({'succeeded': True, 'result': self.ANSWERS[asked['command']]}).encode()
        self.send_response(200)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


def names(app):
    """Tên lệnh COM có trong bộ khai báo của Microsoft; chỉ đọc chữ trong tệp, không nạp nó."""
    package = f'microsoft.office.interop.{app}'
    with urllib.request.urlopen(f'https://api.nuget.org/v3-flatcontainer/{package}/index.json', timeout=60) as answer:
        version = [one for one in json.load(answer)['versions'] if '-' not in one][-1]
    with urllib.request.urlopen(f'https://api.nuget.org/v3-flatcontainer/{package}/{version}/{package}.{version}.nupkg', timeout=120) as answer, zipfile.ZipFile(io.BytesIO(answer.read())) as pack:
        return b'\0'.join(pack.read(name) for name in pack.namelist() if name.lower().endswith('.dll'))


# Có sau bản khai báo này: Formula2 (Excel 365, 2021), AutoSaveOn
NEWER = {'Formula2', 'AutoSaveOn'}
OURS = {'Hash', 'String', 'Integer', 'Float', 'Time', 'File', 'Dir', 'FileUtils', 'Com', 'No', 'WIN32OLE', 'WIN32OLERuntimeError', 'REQUEST'}

with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
    place = Path(place)
    for app in ('excel', 'word', 'powerpoint'):
        code = '\n'.join((here.parent / 'app/office' / name).read_text(encoding='utf-8') for name in ('com.rb', {'powerpoint': 'ppt'}.get(app, app) + '.rb'))
        code = re.sub(r'^\s*#.*$', '', code, flags=re.M)
        used = set(re.findall(r'\.([A-Z][A-Za-z0-9]+)', code)) | set(re.findall(r"'([A-Z][A-Za-z]+)' =>", code)) - OURS
        data = names(app)
        missing = sorted(name for name in used - OURS - NEWER if not any(b'\0' + mark + name.encode() + b'\0' in data for mark in (b'', b'get_', b'set_')))
        check(f'{app}: {len(used)} tên lệnh đều có trong Office', len(used) > 30 and not missing, missing)

    exe, book, room = place / 'ExcelGia.exe', place / 'Hồ sơ/Bảng giá.xlsx', place / 'Bản cũ'
    book.parent.mkdir()
    room.mkdir()
    subprocess.run([csc, '/nologo', '/codepage:65001', '/platform:x64', '/target:winexe', '/r:System.Windows.Forms.dll', f'/out:{exe}', here / 'ExcelGia.cs'], check=True)
    classes = 'Software\\Classes\\'
    for key, value in ((f'Excel.Application\\CLSID', CLSID), (f'CLSID\\{CLSID}', 'Excel giả'), (f'CLSID\\{CLSID}\\LocalServer32', f'"{exe}"'), (f'CLSID\\{CLSID}\\ProgID', 'Excel.Application')):
        with winreg.CreateKey(winreg.HKEY_CURRENT_USER, classes + key) as opened:
            winreg.SetValueEx(opened, '', 0, winreg.REG_SZ, value)
    link = Link(place, 'excel')
    said, wrong, _ = link.call('excel_info', {})
    check('Excel chưa mở thì nói chưa mở', wrong and 'office_open' in said, said)
    excel = subprocess.Popen([exe, book])
    time.sleep(3)
    said, wrong, _ = link.call('excel_info', {})
    check('nối được, chờ qua lúc bận, tiếng Việt còn nguyên', not wrong and 'Hồ sơ/Bảng giá.xlsx' in said and '"ten":"Bảng giá"' in said, said)
    rows = [['Món ₫', 'Giá', 'Ngày', 'Mã'], ['Tủ bếp', '1250000.5', '2026-12-30', '01.02'], ['', True, '=1/0', 7]]
    said, wrong, copy = link.call('excel_write', {'vung': 'A1', 'hang': rows}, luot='1', kho=str(room).replace('\\', '/'))
    check('ghi bảng, ô lỗi thì kể ra', not wrong and json.loads(said).get('o_loi') == ['C3: #DIV/0!'], said)
    check('cất bản cũ, tên có dấu', copy and Path(copy).read_text(encoding='utf-8') == 'bản cũ' and 'Bảng giá_' in copy, copy)
    said, wrong, _ = link.call('excel_read', {})
    check('đọc lại đúng số, ngày, chữ, ô trống, ô lỗi', not wrong and json.loads(said)['hang'] == [['Món ₫', 'Giá', 'Ngày', 'Mã'], ['Tủ bếp', 1250000.5, '2026-12-30', '01.02'], [None, True, '#DIV/0!', 7]], said)
    said, wrong, _ = link.call('excel_edit', {'cac_viec': [{'viec': 'them_sheet', 'ten': 'Tổng'}]}, luot='1', kho=str(room))
    check('tham số theo tên tới nơi', not wrong and 'sheet Tổng' in said, said)
    said, wrong, _ = link.call('excel_read', {'vung': '???'})
    check('vùng sai thì báo dễ hiểu', wrong and 'không đúng' in said, said)
    excel.kill()
    excel.wait()
    said, wrong, _ = link.call('excel_info', {})
    check('Excel vừa đóng thì nói chưa mở, không đứng', wrong and 'office_open' in said, said)
    link.close()
    # Chưa mở thì Windows tự chạy Excel lên
    link = Link(place, 'excel')
    said, wrong, _ = link.call('office_open', {'duong_dan': str(book).replace('\\', '/')})
    check('tự mở Excel với file được nhờ', not wrong and 'Bảng giá.xlsx' in said, said)
    link.close()
    check('đóng là chương trình con tự thoát', link.process.returncode == 0, link.process.returncode)
    subprocess.run(['taskkill', '/f', '/im', 'ExcelGia.exe'], stdout=subprocess.DEVNULL)
    for key in (f'CLSID\\{CLSID}\\LocalServer32', f'CLSID\\{CLSID}\\ProgID', f'CLSID\\{CLSID}', 'Excel.Application\\CLSID', 'Excel.Application'):
        winreg.DeleteKey(winreg.HKEY_CURRENT_USER, classes + key)

    # Phần mềm thiết kế: máy test không cài, nên chỉ thử phần hỏi Windows (registry, tiến trình đang chạy, tiêu đề cửa sổ)
    link = Link(place, 'corel')
    said, wrong, _ = link.call('corel_info', {})
    check('CorelDRAW không có trên máy thì nói chưa mở', wrong and said.startswith('CorelDRAW chưa mở'), said)
    said, wrong, _ = link.call('app_open', {})
    check('mở CorelDRAW không được thì nói không nối được', wrong and 'Không nối được với CorelDRAW' in said, said)
    link.close()
    # Archicad: Ruby trong gói gọi được cổng trong máy, và báo nhanh khi không có cổng nào nghe
    link = Link(place, 'arch')
    begun = time.time()
    said, wrong, _ = link.call('arch_info', {})
    check('Archicad không mở thì nói liền', wrong and said.startswith('Archicad chưa mở') and time.time() - begun < 10, (said, time.time() - begun))
    server = http.server.HTTPServer(('127.0.0.1', 19727), ArchicadGia)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    said, wrong, _ = link.call('arch_info', {})
    check('Archicad: hỏi được qua cổng, chưa có Tapir thì chỉ cách cài', not wrong and 'Archicad 27' in said and 'TapirInstaller_Win.exe' in said, said)
    server.shutdown()
    link.close()
    code = place / 'cua_so.rb'
    code.write_text('''require 'fiddle'
app = ARGV[0].tr('\\\\', '/')
%w[chat/win_window.rb].each { |one| require File.join(app, one) }
module VGD; module AiChat; module Links; Cad = Class.new; end; module Craft; def self.method_missing(*); {}; end; end; end; end
module FileUtils; end
require File.join(app, 'app/office.rb')
require File.join(app, 'app/design.rb')
File.write(ARGV[1], [VGD::AiChat::DesignApps.windows_of('charmap.exe'), VGD::AiChat::DesignApps.windows_of('khong_co.exe')].inspect)
''', encoding='utf-8')
    shown = subprocess.Popen(['charmap.exe'])
    time.sleep(3)
    subprocess.run([installed / 'ruby/bin/rubyw.exe', '--disable=gems', code, installed, place / 'cua_so.txt'], timeout=60)
    shown.kill()
    said = (place / 'cua_so.txt').read_text(encoding='utf-8') if (place / 'cua_so.txt').exists() else 'không chạy'
    check('tìm cửa sổ theo tên chương trình', said == '[["Character Map"], nil]', said)

print(f'Hỏng {len(bad)}: {bad}')
sys.exit(1 if bad else 0)
