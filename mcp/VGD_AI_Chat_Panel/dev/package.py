# Đóng gói bong bóng VGD AI Chat chung cho SketchUp, 3ds Max, AutoCAD thành .zip (giải nén rồi chạy CAI_DAT.BAT, cài một lần cho cả ba). Từ gốc repo:
#   python mcp/VGD_AI_Chat_Panel/dev/package.py [yymmdd]
# Gói gồm khung chat, Ruby đi kèm, phần nghe và đọc tiếng Việt, hai phần nối và plugin SketchUp (khung/chat và tệp nạp).
# Ruby và WebView2 tải về một lần vào outputs/tai_ve, đúng mã SHA-256 ghi ở đây mới dùng. Cần 7-Zip (hoặc tar của Windows) để mở gói Ruby.
# Phiên bản là phiên bản của AI Chat, vì khung này chạy đúng mã chat đó. outputs/ không đưa vào git.
from pathlib import Path
import hashlib
import re
import shutil
import subprocess
import sys
import urllib.request
import zipfile

root = Path(__file__).resolve().parent.parent
repo = root.parents[1]
plugin = repo / 'plugins/VGD_AI_Chat'
out = root / 'outputs'

RUBY = ('https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-3.2.9-1/rubyinstaller-3.2.9-1-x64.7z',
        'd732a4d02236b623a18dedcfacc00dc0e09cf3a10b172d58255887693791d300')
WEBVIEW = ('https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/1.0.2903.40/microsoft.web.webview2.1.0.2903.40.nupkg',
           'ef128016dd1e51c59178c827ed5b8aa3322c57afa8675d930f8109505542ad74')
# Phần của Ruby mà khung chat không dùng. Mã chat gọi require tới phần nào ở đây thì gói không đóng được (used_parts)
UNUSED_LIBS = ('abbrev', 'benchmark', 'bigdecimal', 'bundler', 'bundled_gems', 'cgi', 'coverage', 'csv', 'debug', 'drb', 'English', 'erb', 'getoptlong', 'irb', 'kconv', 'logger',
               'mkmf', 'mutex_m', 'net', 'nkf', 'objspace', 'observer', 'open-uri', 'open3', 'openssl', 'optionparser', 'optparse', 'prism', 'pstore', 'racc', 'rdoc', 'readline', 'reline', 'resolv', 'resolv-replace',
               'rinda', 'ripper', 'ruby_vm', 'rubygems', 'syntax_suggest', 'un', 'uri')
# Bảng đổi mã chữ không có trên Windows nào (EUC-JP, chữ điện thoại Nhật, GB12345, máy Mac...). Bảng của Windows Nhật, Hàn, Trung thì giữ
UNUSED_TABLES = ('chinese', 'ebcdic', 'emoji', 'emoji_iso2022_kddi', 'emoji_sjis_docomo', 'emoji_sjis_kddi', 'emoji_sjis_softbank', 'gb18030', 'iso2022', 'japanese_euc', 'utf8_mac')
NATIVE = 'x64-mingw-ucrt'
UNUSED = {name for lib in UNUSED_LIBS for name in (lib, f'{lib}.rb', f'{NATIVE}/{lib}', f'{NATIVE}/{lib}.so')} | {f'{NATIVE}/enc/trans/{table}.so' for table in UNUSED_TABLES}
# Thư viện Windows chỉ phần đã bỏ mới cần
UNUSED_DLLS = ('libcrypto-3-x64.dll', 'libssl-3-x64.dll', 'libgcc_s_seh-1.dll')

def fail(message):
    print(f'LỖI: {message}')
    sys.exit(1)


def fetch(address, wanted):
    file = out / 'tai_ve' / address.rsplit('/', 1)[1]
    if not file.exists():
        file.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(address) as answer:
            file.write_bytes(answer.read())
    found = hashlib.sha256(file.read_bytes()).hexdigest()
    if found != wanted:
        fail(f'{file.name} tải về không đúng: {found}')
    return file


def unpack_ruby(target):
    """Chỉ lấy phần chạy: rubyw.exe, thư viện chuẩn, giấy phép."""
    pack = fetch(*RUBY)
    whole = out / 'tai_ve' / pack.stem
    if not whole.exists():
        tool = shutil.which('7z') or shutil.which('7zz')
        line = [tool, 'x', '-y', f'-o{out / "tai_ve"}', str(pack)] if tool else ['tar', '-xf', str(pack), '-C', str(out / 'tai_ve')]
        subprocess.run(line, check=True, stdout=subprocess.DEVNULL)
    for name in ('rubyw.exe', 'x64-ucrt-ruby320.dll'):
        copy(whole / 'bin' / name, target / 'bin' / name)
    dlls = target / 'bin/ruby_builtin_dlls'
    shutil.copytree(whole / 'bin/ruby_builtin_dlls', dlls, ignore=shutil.ignore_patterns(*UNUSED_DLLS))
    # Danh sách này còn ghi thư viện đã bỏ thì Windows không mở rubyw.exe
    manifest = dlls / 'ruby_builtin_dlls.manifest'
    listed = manifest.read_text(encoding='utf-8')
    for name in UNUSED_DLLS:
        if listed.count(f'<file name="{name}"/>') != 1:
            fail(f'{manifest.name} không ghi {name} như dự tính')
        listed = listed.replace(f'<file name="{name}"/>', '')
    manifest.write_text(listed, encoding='utf-8', newline='\n')
    library = whole / 'lib/ruby/3.2.0'
    skipped = {(library / name) for name in UNUSED}
    shutil.copytree(library, target / 'lib/ruby/3.2.0', ignore=lambda folder, names: [n for n in names if Path(folder) / n in skipped])
    return whole / 'LICENSE.txt'


def used_parts(folder):
    """Thư viện mà mã chat gọi tới nhưng đã bỏ khỏi gói. Lời gọi thụt vào đầu dòng là chỉ khi cần, đã có đường lui."""
    wanted = {name for path in folder.rglob('*.rb') for name in re.findall(r"^require '([^']+)'", path.read_text(encoding='utf-8'), re.M)}
    return sorted(name for name in wanted if name.split('/')[0] in UNUSED_LIBS)


def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)


def tree(source, target):
    shutil.copytree(source, target, ignore=shutil.ignore_patterns('__pycache__', 'dev', 'outputs'))


version = re.search(r"VERSION = '([^']+)'", (plugin / 'runtime/vgd_ai_chat/version.rb').read_text(encoding='utf-8')).group(1)
if version not in (root / 'README.md').read_text(encoding='utf-8'):
    fail(f'README.md chưa ghi {version}')
raw = (root / 'installer/CAI_DAT.BAT').read_bytes()
if not raw.isascii() or b'\r\n' not in raw or b'\n' in raw.replace(b'\r\n', b''):
    fail('CAI_DAT.BAT phải là chữ ASCII, xuống dòng kiểu Windows (CRLF)')
date = f'_{sys.argv[1]}' if len(sys.argv) > 1 else ''
target = out / f'VGD_AI_Chat_v{version}{date}.zip'
if target.exists():
    fail(f'Đã tồn tại, không ghi đè: {target}')

stage = out / f'goi_{version}'
if stage.exists():
    shutil.rmtree(stage)
panel = stage / 'tep_cai'
copy(root / 'installer/CAI_DAT.BAT', stage / 'CAI_DAT.BAT')
copy(plugin / 'runtime/vgd_ai_chat.rb', panel / 'sketchup/vgd_ai_chat.rb')
for name in ('Khung.cs', 'PhanMem.cs', 'ChupVung.cs', 'ThongBao.cs', 'ManHinh.cs', 'GhepPhim.cs', 'VGD_AI_Chat.ico'):
    copy(root / 'window' / name, panel / 'cua_so' / name)
tree(root / 'app', panel / 'khung/app')
tree(plugin / 'runtime/vgd_ai_chat', panel / 'khung/chat')
if used_parts(panel / 'khung'):
    fail(f"Mã chat cần phần Ruby đã bỏ khỏi gói: {used_parts(panel / 'khung')}")
ruby_license = unpack_ruby(panel / 'khung/ruby')
copy(ruby_license, panel / 'khung/giay_phep/Ruby_RubyInstaller.txt')
copy(root / 'app/office/GIAY_PHEP.txt', panel / 'khung/giay_phep/office-mcp.txt')
copy(root / 'app/design/GIAY_PHEP.txt', panel / 'khung/giay_phep/phan-mem-thiet-ke.txt')
# Dựng trên GitHub Actions (vgd-ai-chat-nghe.yml, vgd-ai-chat-doc.yml), nằm sẵn trong repo
for part in ('nghe', 'doc'):
    program = root / part / 'win' / f'VGD_{part}.exe'
    if not program.exists() or hashlib.sha256(program.read_bytes()).hexdigest() != (program.parent / 'SHA256SUMS').read_text(encoding='utf-8').split()[0]:
        fail(f'{part}/win/{program.name} thiếu hoặc không khớp SHA256SUMS')
    copy(program, panel / 'khung' / part / program.name)
    copy(root / part / 'GIAY_PHEP.txt', panel / f'khung/giay_phep/phan-{part}.txt')
copy(root / 'doc/win/GIAY_PHEP_THU_VIEN.txt', panel / 'khung/giay_phep/phan-doc-thu-vien.txt')
with zipfile.ZipFile(fetch(*WEBVIEW)) as pack:
    for name in ('lib/net462/Microsoft.Web.WebView2.Core.dll', 'lib/net462/Microsoft.Web.WebView2.WinForms.dll', 'build/native/x64/WebView2Loader.dll'):
        (panel / 'khung' / name.rsplit('/', 1)[1]).write_bytes(pack.read(name))
    for name in ('LICENSE.txt', 'NOTICE.txt'):
        (panel / 'khung/giay_phep' / f'WebView2_{name}').write_bytes(pack.read(name))
tree(repo / 'mcp/VGD_3dsMax_MCP/runtime', panel / '3dsmax')
autocad = repo / 'mcp/VGD_AutoCAD_MCP'
copy(autocad / 'CAI_DAT.BAT', panel / 'autocad/CAI_DAT.BAT')
for folder in ('src', 'VGD_AutoCAD_MCP.bundle'):
    tree(autocad / folder, panel / 'autocad' / folder)
copy(root / 'HUONG_DAN.md', stage / 'HUONG_DAN.txt')

files = sorted(path for path in stage.rglob('*') if path.is_file())
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as pack:
    for path in files:
        pack.write(path, path.relative_to(stage).as_posix())
longest = max(len(path.relative_to(stage).as_posix()) for path in files)
if longest > 140:
    fail(f'Có đường dẫn dài {longest} ký tự, giải nén trên Windows dễ hỏng')
data = target.read_bytes()
print(f'Đã tạo: {target}\nSố file: {len(files)}  Dung lượng: {len(data)} byte\nSHA-256: {hashlib.sha256(data).hexdigest()}')
