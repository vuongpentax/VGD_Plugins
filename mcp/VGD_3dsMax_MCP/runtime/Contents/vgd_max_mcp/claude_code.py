"""Nối vào Claude Code và app Claude. Chỉ chạy khi người dùng bấm."""
import json
import os
import subprocess
import zipfile

from . import NAME, TITLE, VERSION, store

# Claude Code tự bỏ một lần gọi HTTP sau 60 giây nếu không ghi mức khác, không đủ cho người dùng đọc rồi bấm
PATIENCE = 360000


def program():
    folders = [os.path.join(os.path.expanduser('~'), '.local', 'bin')] + os.environ.get('PATH', '').split(os.pathsep)
    names = ['claude.exe', 'claude.cmd'] if os.name == 'nt' else ['claude']
    files = [os.path.join(folder, name) for folder in folders if folder for name in names]
    return next((f for f in files if os.path.isfile(f)), None)


def server(link):
    now = link.saved()
    return {'type': 'http', 'url': 'http://127.0.0.1:%s/mcp' % now.get('port'),
            'headers': {'Authorization': 'Bearer %s' % now.get('key')}, 'timeout': PATIENCE}


def command(link):
    """Để người dùng chép rồi tự chạy. Dấu nháy viết theo Command Prompt của Windows."""
    return 'claude mcp add-json --scope user %s "%s"' % (NAME, json.dumps(server(link)).replace('"', '\\"'))


class Job(object):
    """Bỏ mục cũ rồi thêm lại, vì trùng tên thì Claude Code không nhận. Không giữ chữ nó in ra, phòng có khoá trong đó."""

    def __init__(self, link, add=True):
        found = program()
        if not found:
            raise OSError('Máy này chưa có Claude Code. Cài xong rồi bấm lại.')
        self.add = add
        remove = ['mcp', 'remove', '--scope', 'user', NAME]
        self.steps = [self._line(found, remove, None)] + ([self._line(found, None, command(link))] if add else [])
        self.process = None

    @staticmethod
    def _line(found, args, ready):
        if os.name != 'nt':
            return [found] + (args or ['mcp', 'add-json', '--scope', 'user', NAME, _json_of(ready)])
        rest = ready[len('claude '):] if ready else ' '.join(args)
        # .cmd phải chạy qua cmd.exe; chuỗi này tự ghép nên không đưa danh sách, để khỏi bị thêm dấu nháy
        return 'cmd.exe /d /s /c ""%s" %s"' % (found, rest)

    def step(self):
        """None là đang chạy, True, False là xong."""
        if self.process is not None and self.process.poll() is None:
            return None
        if not self.steps:
            # Gỡ một mục chưa có cũng coi như xong
            return self.process.returncode == 0 or not self.add
        hidden = {'creationflags': 0x08000000} if os.name == 'nt' else {}
        self.process = subprocess.Popen(self.steps.pop(0), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, **hidden)
        return None


def _json_of(ready):
    return ready.split(NAME + ' "', 1)[1][:-1].replace('\\"', '"')


def package(tools, instructions):
    """Gói cài cho app Claude (.mcpb là tệp zip). Không chứa khoá: cầu nối tự đọc cài đặt trên máy này mỗi lần gọi."""
    folder = os.path.join(store.root(), 'app_claude')
    os.makedirs(folder, exist_ok=True)
    target = os.path.join(folder, 'VGD_3dsMax_%s.mcpb' % VERSION)
    manifest = {
        'manifest_version': '0.3', 'name': NAME, 'display_name': TITLE, 'version': VERSION,
        'description': 'Xem, dựng và sửa cảnh trong 3ds Max đang mở trên máy này.', 'author': {'name': 'VGD'},
        'server': {'type': 'node', 'entry_point': 'server/index.js',
                   'mcp_config': {'command': 'node', 'args': ['${__dirname}/server/index.js'], 'env': {}}},
        'tools': [{'name': t['name'], 'description': t['description']} for t in tools], 'tools_generated': True,
        'compatibility': {'platforms': ['win32'], 'runtimes': {'node': '>=16.0.0'}}}
    with open(os.path.join(os.path.dirname(__file__), 'bridge.js'), encoding='utf-8') as f:
        bridge = f.read()
    with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED) as pack:
        pack.writestr('manifest.json', json.dumps(manifest, ensure_ascii=False, indent=2))
        pack.writestr('server/index.js', bridge)
        pack.writestr('server/tools.json', json.dumps({'version': VERSION, 'instructions': instructions, 'tools': tools}, ensure_ascii=False))
    return target
