"""Bản đóng gói trên Windows thật: đóng gói, giải nén vào thư mục tên lạ, chạy CAI_DAT.BAT, rồi chạy mọi bài test với bản vừa cài.

Chỉ dùng trên máy test (GitHub Actions), vì có cài vào thư mục người dùng: python mcp/VGD_AI_Chat_Panel/dev/test_windows.py
"""
import concurrent.futures
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
import zipfile

assert os.environ.get('GITHUB_ACTIONS') == 'true', 'chỉ chạy trên GitHub Actions'
here = Path(__file__).resolve().parent
repo = here.parents[2]
cad = repo / 'mcp/VGD_AutoCAD_MCP'
installed = Path(os.environ['LOCALAPPDATA']) / 'Programs/VGD_AI_Chat'
csc = Path(os.environ['WINDIR']) / 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
# Bản beta.29 đã gửi, để thử quay lại
OLD = 'f461e3db00fdf8e18173fcf8e014304c11c8c42c'
# App Craft thật, đúng bản người dùng đang có. Chỉ cài trên máy test, không kèm vào gói
CRAFT = {'gridcraft': ('0.20.0', '1c257edf62fad88e4bf0a737e22a635230b9181cb4452725c0aeb69c4e7e388d'), 'pdfcraft': ('0.23.2', '3cef8bbf778e67c9f923d23ab8d63ca394c1fc2314bdb51a83d9248154b62512'),
         'cadcraft': ('0.22.1', '6ceb264dd7d4161b9a0771c3a7e3fc20be126f97b14da967dccde00d6ea04746'), 'deckcraft': ('0.21.0', '3e8de91966d3a4bb2ba2088be6564ba12df9c2d2278bd374ab38ff8851971e54'),
         'filmcraft': ('0.21.1', 'a20b6717396d9cac5393b099df5d7d8067358a57dfed77cbbc69edc7eff36f67'), 'lightcraft': ('0.24.0', 'cd9ac4be1f4e5592d82caa10f980ea9be9436b5e3aeaecdaa53e53c68a079afb'),
         'photocraft': ('0.25.0', '6f893ff4bafd72846dca072de77ca591c735fa98b4657253c86a5a323b708ca9'), 'soundcraft': ('0.21.0', 'fa874765eec18bdb23ae71312e465bc4216fe7391daab25445352769f3a0dddb'),
         'vectorcraft': ('0.27.0', 'f95ae3787170aeffcdf2ecd8a204b68719fb14cb7e20461ac8eb8b988f6c2bc2'), 'wordcraft': ('0.22.0', 'c7bf247575257a006fc60ebdff803d18cdd74523a27685bc49160660453a9723')}
bad = []


def install_craft(place):
    """PdfCraft vào thư mục tự chọn, các app kia vào chỗ mặc định, để thử cả hai cách tìm."""
    def fetch(name):
        version = CRAFT[name][0]
        with urllib.request.urlopen(f'https://github.com/storytold/{name}/releases/download/v{version}/{name}-{version}-windows-x64.msi', timeout=120) as answer:
            (place / f'{name}.msi').write_bytes(answer.read())

    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(fetch, CRAFT))
    for name, (_, wanted) in CRAFT.items():
        file = place / f'{name}.msi'
        assert hashlib.sha256(file.read_bytes()).hexdigest() == wanted, name
        line = f'msiexec /i "{file}" /qn /norestart INSTALLDESKTOPSHORTCUT=0' + (f' INSTALLFOLDER="{Path(os.environ["SystemDrive"]) / "/Phần mềm" / "PdfCraft"}"' if name == 'pdfcraft' else '')
        done = subprocess.run(line, timeout=300)
        check(f'cài {name} thật', done.returncode in (0, 3010), done.returncode)
        # /mo trên điện thoại mở cửa sổ của app: chương trình cùng tên nằm cạnh bản chỉ chạy lệnh (craft.rb, window_program)
        homes = [Path(os.environ['SystemDrive']) / '/Phần mềm/PdfCraft', *(root / 'ArtCraft' / name for root in (Path(os.environ['ProgramFiles']), Path(os.environ['LOCALAPPDATA']) / 'Programs'))]
        check(f'{name} có cửa sổ để mở', any((home / f'{name}.exe').is_file() and (home / f'{name}-cli.exe').is_file() for home in homes), [str(path) for home in homes for path in home.glob('*.exe')])
        file.unlink()


def check(name, ok, detail=''):
    print(('đạt   ' if ok else 'HỎNG  ') + name + ('' if ok else f'  {detail}'), flush=True)
    if not ok:
        bad.append(name)


def run(name, *line, seconds=400):
    print(f'--- {name}', flush=True)
    try:
        check(name, subprocess.run([sys.executable, *map(str, line)], timeout=seconds).returncode == 0)
    except subprocess.TimeoutExpired:
        check(name, False, 'quá giờ')


with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
    place = Path(place)
    check('đóng gói', subprocess.run([sys.executable, here / 'package.py']).returncode == 0)
    pack = next((here.parent / 'outputs').glob('VGD_AI_Chat_v*.zip'))
    odd = place / 'Tải về (1) & 100%'
    with zipfile.ZipFile(pack) as files:
        files.extractall(odd)
    # Dấu "tải từ mạng" mà Windows gắn cho mọi tệp giải nén từ gói tải về
    for path in odd.rglob('*'):
        if path.is_file():
            Path(str(path) + ':Zone.Identifier').write_text('[ZoneTransfer]\nZoneId=3\n')
    # SketchUp: 2021 cũ quá; 2022 đã có bản trước, plugin khác và VGD Claude Chat; 2026 mới cài chưa mở lần nào
    users, programs = Path(os.environ['APPDATA']) / 'SketchUp', Path(os.environ['ProgramFiles'])
    plugins = {year: users / f'SketchUp {year}/SketchUp/Plugins' for year in (2021, 2022, 2024, 2026)}
    for year in (2021, 2022, 2024):
        plugins[year].mkdir(parents=True)
    kept = {plugins[2022] / 'plugin_khac.rb': 'khác', plugins[2022] / 'plugin_khac/a.rb': 'a', plugins[2022] / 'vgd_claude_chat.rb': '# cũ', plugins[2022] / 'vgd_ai_chat_khac/b.rb': 'b',
            users.parent / 'SketchUp/SketchUp 2022/SketchUp/PrivatePreferences.json': '{}', Path(os.environ['LOCALAPPDATA']) / 'VGD_AI_Chat/chats/cu.json': '{}'}
    stale = plugins[2022] / 'vgd_ai_chat/tep_ban_cu.rb'
    for path, text in [*kept.items(), (stale, 'cũ'), (plugins[2022] / 'vgd_ai_chat.rb', '# cũ'),
                       (programs / 'SketchUp/SketchUp 2026/SketchUp/SketchUp.exe', ''), (programs / 'Autodesk/3ds Max 2025/3dsmax.exe', '')]:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding='utf-8')
    def same(folder, runtime=repo / 'plugins/VGD_AI_Chat/runtime'):
        """Trong Plugins đúng bộ tệp của plugin, không thừa không thiếu."""
        found = {path.relative_to(folder).as_posix(): path.read_bytes() for path in (folder / 'vgd_ai_chat').rglob('*') if path.is_file()}
        found['vgd_ai_chat.rb'] = (folder / 'vgd_ai_chat.rb').read_bytes()
        return found == {path.relative_to(runtime).as_posix(): path.read_bytes() for path in runtime.rglob('*') if path.is_file() and '__pycache__' not in path.parts}

    def install(*more, cwd=odd):
        done = subprocess.run(['cmd', '/d', '/c', 'CAI_DAT.BAT', *more], cwd=cwd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
        said = done.stdout.decode('utf-8', 'replace')
        print(said, flush=True)
        return done.returncode, said

    # Đang mở SketchUp: báo rồi dừng, chưa đụng tệp nào, không tự tắt nó
    (place / 'cho.cs').write_text('class P { static void Main() { System.Threading.Thread.Sleep(8000); } }')
    subprocess.run([csc, '/nologo', f'/out:{place / "SketchUp.exe"}', place / 'cho.cs'], check=True)
    opened = subprocess.Popen([place / 'SketchUp.exe'])
    code, said = install('/im')
    check('SketchUp đang mở thì báo rồi dừng', code == 2 and 'dang mo SketchUp.' in said and stale.exists() and not installed.exists(), code)
    check('không tự tắt SketchUp', opened.poll() is None)
    code, said = install()
    check('đóng SketchUp xong bấm phím thì cài tiếp', code == 0 and opened.poll() is not None and 'DA CAI XONG' in said, code)
    links = ("$l = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'VGD AI Chat.lnk')); $l.TargetPath + '|' + $l.Arguments",
             "$from, $to = 'Desktop', 'Startup' | ForEach-Object { Join-Path ([Environment]::GetFolderPath($_)) 'VGD AI Chat.lnk' }; ")
    for again in range(2):
        # Lần sau cài đè lúc bong bóng đang chạy: nó phải tự tắt để thay được tệp
        bubble = subprocess.Popen([installed / 'VGD_AI_Chat.exe'])
        time.sleep(8)
        # Người dùng tự chép biểu tượng vào Startup từ bản trước: cài đè thì nó thành kiểu thu gọn sẵn
        if again:
            subprocess.run(['powershell', '-NoProfile', '-Command', links[1] + 'Copy-Item -LiteralPath $from -Destination $to'])
        code, said = install('/im')
        found = subprocess.run(['powershell', '-NoProfile', '-Command', links[0]], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace').strip()
        check('chỉ ai đã để trong Startup mới có biểu tượng ở đó', found.lower() == (f'{installed / "VGD_AI_Chat.exe"}|cung_windows'.lower() if again else '|'), found)
        check(f'CAI_DAT.BAT cài đè lần {again + 1}', code == 0 and (installed / 'VGD_AI_Chat.exe').exists(), code)
        check('bong bóng đang chạy thì tự tắt trước khi cài', bubble.poll() == 0)
        icon = subprocess.run(['powershell', '-NoProfile', '-Command', "$f = Join-Path ([Environment]::GetFolderPath('Desktop')) 'VGD AI Chat.lnk'; $l = (New-Object -ComObject WScript.Shell).CreateShortcut($f); if (Test-Path -LiteralPath $f) { $l.TargetPath + '|' + $l.Arguments }"], stdout=subprocess.PIPE).stdout.decode('utf-8', 'replace').strip()
        check('có biểu tượng ngoài màn hình, trỏ đúng chương trình', icon.lower() == f'{installed / "VGD_AI_Chat.exe"}|desktop'.lower(), icon)
        check('mọi bản SketchUp từ 2022 có đúng bộ tệp', all(same(plugins[year]) for year in (2022, 2024, 2026)))
    # Chỉ thử phần màn hình, cho nhanh (việc riêng trong vgd-ai-chat-panel-tests.yml)
    if os.environ.get('VGD_CHI_MAN_HINH'):
        run('chụp cửa sổ, bấm hộp thoại, ghép video', here / 'test_man_hinh_windows.py', installed, seconds=300)
        run('điều khiển từ điện thoại, nhật ký', here / 'test_dien_thoai_lenh.py', installed)
        run('gửi file, hạn mức, mở phần mềm từ điện thoại', here / 'test_dien_thoai_file.py', installed)
        sys.exit(1 if bad else 0)
    # Bản đang dùng chỉ nhận gói cập nhật dưới 24 MB (app/cap_nhat/ban.rb)
    check('bộ cài dưới 20 MB', pack.stat().st_size < 20_000_000, pack.stat().st_size)
    check('gói chỉ có một tệp cài và hướng dẫn', sorted(path.name for path in odd.iterdir()) == ['CAI_DAT.BAT', 'HUONG_DAN.txt', 'tep_cai'], list(odd.iterdir()))
    # Ruby trong gói đã bỏ bớt: mọi phần mã gọi tới phải mở được, chữ của Windows các nước vẫn đổi được (Ruby không có sẵn bảng CP1258)
    libs = sorted({name for path in [*(installed / 'app').rglob('*.rb'), *(installed / 'chat').rglob('*.rb')] for name in re.findall(r"^\s*require '([^']+)'", path.read_text(encoding='utf-8'), re.M)} - {'ripper'})
    result = place / 'thu_vien.txt'
    (place / 'thu_vien.rb').write_text(f'''# encoding: UTF-8
bad = []
try = ->(name, &work) {{ begin; work.call; rescue Exception => e; bad << "#{{name}}: #{{e.message}}"; end }}
{libs}.each {{ |name| try.call(name) {{ require name }} }}
[437, 850, 874, 932, 936, 949, 950, *1250..1257].each {{ |page| try.call("CP#{{page}}") {{ 'a'.encode('UTF-16LE').encode("CP#{{page}}").encode('UTF-8') == 'a' or raise 'sai' }} }}
try.call('tiếng Việt') {{ ["Đ\u1ea1".unicode_normalize(:nfd).unicode_normalize(:nfc), 'Đà'.encode('UTF-16LE').encode('UTF-8')] == ["Đ\u1ea1", 'Đà'] or raise 'sai' }}
try.call('yaml, json, nén, khoá') {{ [YAML.safe_load("a: 1.5"), JSON.parse('{{"a":1.5}}'), Zlib.inflate(Zlib.deflate('a')), SecureRandom.hex(4).size] == [{{ 'a' => 1.5 }}, {{ 'a' => 1.5 }}, 'a', 8] or raise 'sai' }}
File.write({str(result)!r}, bad.empty? ? 'xong' : bad.join("\n"), encoding: 'UTF-8')
''', encoding='utf-8')
    subprocess.run([installed / 'ruby/bin/rubyw.exe', '--disable=gems', place / 'thu_vien.rb'], timeout=60)
    said = result.read_text(encoding='utf-8') if result.exists() else 'không chạy'
    check(f'Ruby trong gói mở đủ {len(libs)} phần mã cần', len(libs) > 8 and said == 'xong', said)
    # Quay lại bản cũ: chạy CAI_DAT.BAT của gói beta.29 đè lên bản này, rồi cài lại bản này. Gói cũ đóng bằng đúng mã cũ, vì Ruby trong hai gói khác nhau
    code_old, pack_old = place / 'ma_cu', place / 'ban_cu'
    subprocess.run(['git', '-C', str(repo), 'fetch', '--depth', '1', 'origin', OLD], check=True)
    subprocess.run(['git', '-C', str(repo), 'worktree', 'add', '--detach', str(code_old), OLD], check=True)
    panel, chat = code_old / 'mcp/VGD_AI_Chat_Panel', code_old / 'plugins/VGD_AI_Chat/runtime'
    shutil.copytree(here.parent / 'outputs/tai_ve', panel / 'outputs/tai_ve')
    check('đóng gói lại bản cũ', subprocess.run([sys.executable, panel / 'dev/package.py']).returncode == 0)
    with zipfile.ZipFile(next((panel / 'outputs').glob('VGD_AI_Chat_v*.zip'))) as files:
        files.extractall(pack_old)
    code, said = install('/im', cwd=pack_old)
    check('chạy gói cũ thì về đúng bản cũ', code == 0 and all(same(plugins[year], chat) for year in (2022, 2024, 2026)) and (installed / 'app/panel.rb').read_bytes() == (panel / 'app/panel.rb').read_bytes(), code)
    bubble = subprocess.Popen([installed / 'VGD_AI_Chat.exe'])
    time.sleep(8)
    errors = Path(os.environ['LOCALAPPDATA']) / 'VGD_AI_Chat/khung_loi.txt'
    check('bản cũ chạy được với dữ liệu của bản mới', bubble.poll() is None and not errors.exists(), errors.read_text(encoding='utf-8') if errors.exists() else bubble.poll())
    code, said = install('/im')
    check('rồi cài lại bản mới', code == 0 and bubble.poll() == 0 and all(same(plugins[year]) for year in (2022, 2024, 2026)), code)
    subprocess.run(['git', '-C', str(repo), 'worktree', 'remove', '--force', str(code_old)])
    check('không cài vào SketchUp 2021, không đụng tệp khác', not list(plugins[2021].iterdir()) and all(path.read_text(encoding='utf-8') == text for path, text in kept.items()))
    check('báo rõ đã cài cho bản nào', all(text in said for text in ('- SketchUp: xong, ban 2022, 2024, 2026.', '- 3ds Max: xong, ban 2025.', '- AutoCAD: khong thay', 'CAN GO BAN CU: SketchUp 2022 con VGD Claude Chat')), said)
    # Một bản SketchUp không ghi được: báo bản đó, phần khác vẫn cài
    shutil.rmtree(plugins[2024])
    plugins[2024].write_text('không phải thư mục')
    (plugins[2022] / 'vgd_ai_chat.rb').unlink()
    for path in (programs / 'Autodesk/AutoCAD 2024/acad.exe', programs / 'Autodesk/AutoCAD LT 2025/acadlt.exe'):
        path.parent.mkdir(parents=True)
        path.write_text('')
    (programs / 'Autodesk/3ds Max 2025/3dsmax.exe').unlink()
    code, said = install('/im')
    check('một bản hỏng thì bản khác vẫn cài', code == 1 and 'CHUA CAI DUOC ban 2024' in said and 'xong, ban 2022, 2026.' in said and '- Bong bong chat: xong.' in said and '- 3ds Max: khong thay' in said and '- AutoCAD: xong, ban 2024, LT 2025.' in said and same(plugins[2022]), code)
    check('bỏ dấu tải từ mạng', not os.path.exists(str(installed / 'Microsoft.Web.WebView2.Core.dll') + ':Zone.Identifier'))
    addins = Path(os.environ['APPDATA']) / 'Autodesk/ApplicationPlugins'
    check('cài phần nối 3ds Max', (addins / 'VGD_3dsMax_MCP/Contents/vgd_max_mcp/chat.py').exists())
    check('cài phần nối AutoCAD', (addins / 'VGD_AutoCAD_MCP.bundle/Contents/vgd_mcp.lsp').exists() and (Path(os.environ['LOCALAPPDATA']) / 'VGD_AutoCAD_MCP/VGD_AutoCAD_MCP.exe').exists())
    (place / 'thieu').mkdir()
    shutil.copy(odd / 'CAI_DAT.BAT', place / 'thieu')
    check('chưa giải nén thì báo', install('/im', cwd=place / 'thieu')[0] == 1)

    refs = 'System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll,System.IO.Compression.dll'
    # Tên acad.exe để phần nối nhận là AutoCAD
    fake = place / 'acad.exe'
    built = subprocess.run([csc, '/nologo', '/langversion:5', '/codepage:65001', '/main:VGD.AutoCad.Tests', f'/out:{fake}', f'/r:{refs}', f'/resource:{cad / "src/huong_dan.md"},huong_dan.md', cad / 'src/*.cs', cad / 'dev/Test.cs'])
    check('dựng AutoCAD giả', built.returncode == 0)

    def acad():
        started = subprocess.Popen([fake, sys.executable, cad, 'cua-so'])
        time.sleep(3)
        return started

    run('mở cùng Windows', here / 'test_mo_cung_windows.py', installed, seconds=400)
    run('thông báo của Windows', here / 'test_thong_bao.py', installed)
    run('phần nối Office với COM thật của Windows', here / 'test_office_windows.py', installed, seconds=300)
    # Điện thoại: WinHTTP, khoá dữ liệu của Windows thật; Telegram giả, trừ một lần hỏi máy chủ thật bằng mã bịa
    sys.path.insert(0, str(here))
    import telegram_gia
    telegram = telegram_gia.Telegram()
    telegram.files['a.png'] = b'x' * 200_000
    result = place / 'dien_thoai.txt'
    start = time.time()
    subprocess.run([installed / 'ruby/bin/rubyw.exe', '--disable=gems', here / 'test_dien_thoai_windows.rb', installed / 'app', telegram.base, telegram_gia.TOKEN, result], timeout=120)
    said = result.read_text(encoding='utf-8') if result.exists() else 'không chạy'
    check('điện thoại: gọi mạng, khoá mã bot bằng Windows', said == 'xong' and time.time() - start < 100, said)
    run('điện thoại nhắn vào khung chat', here / 'test_dien_thoai.py', installed, seconds=500)
    run('báo có bản mới, nút Cập nhật', here / 'test_cap_nhat.py', installed)
    run('tin gửi lúc bot đang làm', here / 'test_hang_cho.py', installed)
    run('bot điều phối', here / 'test_dieu_phoi.py', installed)
    run('Toàn quyền', here / 'test_toan_quyen.py', installed)
    run('bot điều phối từ điện thoại', here / 'test_dien_thoai_dieu_phoi.py', installed, seconds=400)
    run('rút gọn đoạn chat dài', here / 'test_rut_gon.py', installed)
    run('nói thay vì gõ, đọc trả lời, xoá đoạn cũ', here / 'test_giong_noi.py', installed)
    # Chương trình nghe, đọc thật với gói tiếng Việt tải thật
    os.environ['VGD_NGHE_THAT'] = str(installed)
    check('nghe và đọc thật', subprocess.run(['ruby', here / 'test_nghe.rb'], timeout=300).returncode == 0)
    install_craft(place)
    os.environ['VGD_TEST_CRAFT'] = 'co'
    window = acad()
    run('bong bóng với cả ba phần mềm', here / 'test_chung.py', installed, window.pid, seconds=700)
    window.kill()
    # Hai bản SketchUp giả ở đúng chỗ của bản thật: tên cửa sổ là đường dẫn của nó
    (place / 'su.cs').write_text('class P { [System.STAThread] static void Main() { string me = System.Reflection.Assembly.GetExecutingAssembly().Location; System.Windows.Forms.Application.Run(new System.Windows.Forms.Form { Text = me, Width = 700, Height = 400, Icon = System.Drawing.SystemIcons.Shield }); } }')
    for path in (programs / 'SketchUp/SketchUp 2026/SketchUp/SketchUp.exe', programs / 'SketchUp/SketchUp 2024/SketchUp.exe'):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.unlink(missing_ok=True)
        subprocess.run([csc, '/nologo', '/target:winexe', f'/win32icon:{here.parent / "window/VGD_AI_Chat.ico"}', '/r:System.Windows.Forms.dll,System.Drawing.dll', f'/out:{path}', place / 'su.cs'], check=True)
    window = acad()
    run('cửa sổ bong bóng', here / 'test_cua_so.py', installed, window.pid, seconds=700)
    window.kill()

print(f'Hỏng {len(bad)}: {bad}')
sys.exit(1 if bad else 0)
