# Đóng gói bong bóng VGD AI Chat chung cho SketchUp, 3ds Max, AutoCAD thành .zip (giải nén rồi chạy CAI_DAT.BAT, cài một lần cho cả ba). Từ gốc repo:
#   python mcp/VGD_AI_Chat_Panel/dev/package.py [yymmdd]
# Gói gồm khung chat, Ruby đi kèm, hai phần nối, plugin SketchUp (khung/chat và tệp nạp), và .rbz cho ai muốn cài tay nếu đã đóng (plugins/VGD_AI_Chat/dev/package.py).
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
# Phần của Ruby mà khung chat không dùng
UNUSED = ('bundler', 'rdoc', 'irb', 'reline', 'racc', 'syntax_suggest', 'ruby_vm', 'rubygems', 'drb', 'prism', 'bundled_gems.rb', 'bundler.rb', 'rdoc.rb', 'irb.rb', 'mkmf.rb', 'debug.rb',
          'x64-mingw-ucrt/ripper.so', 'x64-mingw-ucrt/racc', 'x64-mingw-ucrt/objspace.so')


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
    shutil.copytree(whole / 'bin/ruby_builtin_dlls', target / 'bin/ruby_builtin_dlls')
    library = whole / 'lib/ruby/3.2.0'
    skipped = {(library / name) for name in UNUSED}
    shutil.copytree(library, target / 'lib/ruby/3.2.0', ignore=lambda folder, names: [n for n in names if Path(folder) / n in skipped])
    return whole / 'LICENSE.txt'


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
copy(root / 'window/Khung.cs', panel / 'cua_so/Khung.cs')
tree(root / 'app', panel / 'khung/app')
tree(plugin / 'runtime/vgd_ai_chat', panel / 'khung/chat')
ruby_license = unpack_ruby(panel / 'khung/ruby')
copy(ruby_license, panel / 'khung/giay_phep/Ruby_RubyInstaller.txt')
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
rbz = plugin / f'outputs/local_release_{version}/VGD_AI_Chat_v{version}.rbz'
if rbz.exists():
    copy(rbz, stage / 'Cai_tay_SketchUp' / rbz.name)
elif date:
    fail(f'Chưa có {rbz.name}, đóng gói plugin trước')

files = sorted(path for path in stage.rglob('*') if path.is_file())
with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as pack:
    for path in files:
        pack.write(path, path.relative_to(stage).as_posix())
longest = max(len(path.relative_to(stage).as_posix()) for path in files)
if longest > 140:
    fail(f'Có đường dẫn dài {longest} ký tự, giải nén trên Windows dễ hỏng')
data = target.read_bytes()
print(f'Đã tạo: {target}\nSố file: {len(files)}  Dung lượng: {len(data)} byte\nSHA-256: {hashlib.sha256(data).hexdigest()}')
