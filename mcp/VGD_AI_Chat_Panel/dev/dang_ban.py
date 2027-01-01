# Soạn một bản để đăng lên GitHub Release: soi gói, soạn tên, tag, lời phát hành, in đường dẫn mở sẵn trang tạo Release. Không đăng gì.
#   python mcp/VGD_AI_Chat_Panel/dev/dang_ban.py <gói.zip> [tệp tên riêng, mỗi dòng một tên] [--loi <tệp>]
# Tệp tên riêng (tên công trình, khách) để ngoài repo. --loi ghi lời phát hành ra tệp, dùng trong .github/workflows/vgd-ai-chat-release.yml.
from pathlib import Path
from urllib.parse import quote, unquote
import hashlib
import re
import sys
import zipfile

REPO = 'vuongpentax/VGD_Plugins'
plugin = Path(__file__).resolve().parents[3] / 'plugins/VGD_AI_Chat'
# Thứ chỉ có trên máy của ai đó. Đường dẫn mẫu trong lời dẫn dùng tên Ten, An, <...> thì không tính. runner, runneradmin là máy dựng của GitHub, có trong VGD_nghe.exe, VGD_doc.exe
PRIVATE = {
    'đường dẫn riêng': rb'(?i)[a-z]:[\\/]+users[\\/]+(?!(?:public|default|runneradmin|an|ten|user|name)\b|[<%.*\[(\\{#$])[\w.-]+|/home/(?!runner\b)[a-z][\w-]*/|/mnt/[a-z]|/Users/[a-z]\w+/',
    'địa chỉ mail': rb'(?i)\b[\w.+-]+@(?:gmail|yahoo|outlook|hotmail|icloud)\.com\b',
    'khoá': rb'\b(?:ghp_|github_pat_|sk-ant-|sk-proj-|AIza)[\w-]{20,}|\b\d{8,10}:AA[\w-]{30,}',
}


def fail(message):
    print(f'LỖI: {message}')
    sys.exit(1)


def look(pack, names):
    """Mọi chỗ có thứ riêng trong phần của VGD. Ruby và WebView2 tải từ hãng, đã kiểm SHA-256, chỉ soi tên riêng."""
    found = []
    for name in pack.namelist():
        data = pack.read(name)
        ours = not re.search(r'khung/(ruby|giay_phep)/|WebView2', name)
        for kind, pattern in PRIVATE.items() if ours else ():
            found += [f'{name}: {kind}: {hit.group().decode("utf-8", "replace")}' for hit in re.finditer(pattern, data)]
        low = data.decode('utf-8', 'ignore').lower() if ours else ''
        found += [f'{name}: tên riêng: {one}' for one in names if one.lower() in low or one.lower() in name.lower()]
    return found


def words_for(version, sha):
    """Mục của đúng bản này trong RELEASE_NOTES. Khung chat đọc các gạch đầu dòng và dòng SHA-256 ở đây (app/cap_nhat/ban.rb)."""
    notes = (plugin / f'RELEASE_NOTES_v{version.split("-")[0]}.md').read_text(encoding='utf-8')
    if '-beta.' in version:
        number = re.escape(version.split('-')[1])
        part = re.search(rf'^[^\n]*\({number}\):\n\n((?:- .+\n)+)', notes, re.M)
        if not part:
            fail(f'RELEASE_NOTES chưa có mục ({version.split("-")[1]})')
        changes = part.group(1).strip()
        head = 'Bản thử (beta), có thể còn lỗi. Khung chat AI cho SketchUp, 3ds Max, AutoCAD trên Windows.'
    else:
        changes = '\n'.join(line for line in notes.splitlines() if line.startswith('- '))
        head = 'Khung chat AI cho SketchUp, 3ds Max, AutoCAD trên Windows.'
    return f'''{head}

Có gì mới:

{changes}

Đang dùng bản có nút Cập nhật thì bấm Cập nhật trong khung chat. Cài lần đầu: tải tệp zip bên dưới, giải nén, đóng SketchUp, 3ds Max, AutoCAD rồi bấm đúp CAI_DAT.BAT.

SHA-256: {sha}
'''


def main():
    given = sys.argv[1:]
    output = Path(given.pop(given.index('--loi') + 1)) if '--loi' in given else None
    given = [one for one in given if one != '--loi']
    if not given:
        fail('thiếu gói zip')
    package = Path(given[0])
    names = [line.strip() for line in Path(given[1]).read_text(encoding='utf-8').splitlines() if line.strip()] if len(given) > 1 else []
    named = re.fullmatch(r'VGD_AI_Chat_v(\d+\.\d+\.\d+(?:-beta\.\d+)?)(_\d{6})?\.zip', package.name)
    if not named:
        fail(f'Tên gói sai mẫu: {package.name}')
    version = named.group(1)
    with zipfile.ZipFile(package) as pack:
        inside = pack.read('tep_cai/khung/chat/version.rb').decode('utf-8')
        if f"VERSION = '{version}'" not in inside:
            fail('Số phiên bản trong gói khác tên gói')
        found = look(pack, names)
    sha = hashlib.sha256(package.read_bytes()).hexdigest()
    words = words_for(version, sha)
    found += [f'lời phát hành: tên riêng: {one}' for one in names if one.lower() in words.lower()]
    if found:
        fail('Có thứ riêng, chưa đăng được:\n' + '\n'.join(sorted(set(found))))

    tag, title, trial = f'vgd-ai-chat-v{version}', f'VGD AI Chat {version}' + (' (bản thử)' if '-beta.' in version else ''), '-beta.' in version
    # Bản thử nằm ở nhánh làm việc thì gắn tag vào nhánh đó, khỏi đưa mã chưa chốt lên main
    head = (plugin.parents[1] / '.git/HEAD').read_text().strip()
    target = head.split('refs/heads/')[-1] if trial and 'refs/heads/' in head else 'main'
    link = f'https://github.com/{REPO}/releases/new?tag={tag}&target={quote(target, safe="")}&title={quote(title)}&body={quote(words)}' + ('&prerelease=1' if trial else '')
    if unquote(link.split('&body=')[1].split('&prerelease')[0]) != words or len(link) > 8000:
        fail(f'Đường dẫn dài {len(link)} ký tự hoặc giải mã không đúng: rút gọn mục trong RELEASE_NOTES')
    if output:
        output.write_text(words, encoding='utf-8')
    print(f'Tên bản: {title}\nTag: {tag} (gắn vào {target})\nBản thử: {"có" if trial else "không"}\nTệp kèm: {package.name}, {package.stat().st_size} byte\nĐã soi {len(names)} tên riêng, không thấy gì lẫn vào.\n\n{words}\n{len(link)} ký tự:\n{link}')


main()
