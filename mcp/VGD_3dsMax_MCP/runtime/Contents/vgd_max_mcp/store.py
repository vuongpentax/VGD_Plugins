"""Cài đặt và dữ liệu trên máy: %LOCALAPPDATA%\\VGD_3dsMax_MCP. Khoá của đường nối nằm trong settings.json."""
import json
import os

FOLDER = 'VGD_3dsMax_MCP'


def root():
    base = os.environ.get('LOCALAPPDATA') or os.path.join(os.path.expanduser('~'), 'AppData', 'Local')
    return os.path.join(base, FOLDER)


def settings():
    try:
        with open(os.path.join(root(), 'settings.json'), encoding='utf-8') as f:
            found = json.load(f)
        return found if isinstance(found, dict) else {}
    except (OSError, ValueError):
        return {}


def save(changes):
    """Ghi qua tệp tạm rồi thay, để tắt máy giữa chừng không làm hỏng cài đặt."""
    os.makedirs(root(), exist_ok=True)
    now = settings()
    now.update(changes)
    target = os.path.join(root(), 'settings.json')
    draft = '%s.%d.tam' % (target, os.getpid())
    with open(draft, 'w', encoding='utf-8') as f:
        json.dump(now, f, ensure_ascii=False, indent=2)
    os.replace(draft, target)
    return now
