"""Chạy một đoạn MAXScript hay một tệp .ms: có giới hạn giờ và RAM, có chỗ dừng giữa chừng, lỗi thì chỉ đúng dòng, lấy về cả chữ in ra Listener.

MAXScript chạy trên luồng chính nên không ai ngắt được từ ngoài. Vì vậy mỗi vòng lặp viết dạng do ( ... ) hay collect ( ... ) được chêm một lời gọi
vgdCanh() ngay sau dấu ngoặc, cùng dòng, để số dòng không đổi. Hàm đó tự ném lỗi khi quá giờ, gần hết RAM hoặc người dùng bấm dừng.
Một lệnh nặng nằm trọn trong 3ds Max (TurboSmooth nhiều lần, boolean lớn) thì không có chỗ chêm, đành chờ nó xong.
"""
import codecs
import locale
import os
import re
import tempfile

import pymxs

from . import may, risk, store

rt = pymxs.runtime

SECONDS = 120
# Khung chat thôi chờ sau 330 giây
SECONDS_HEAVY = 300
KINDS = ('.ms', '.mcr', '.mse')
BIGGEST = 2000000
PRINTED = 3000
AROUND, WIDE = 2, 160
MARK = 'VGD_LOI|'
HEAD = 1  # số dòng đứng trước đoạn code trong lệnh gửi đi
LOOPS = re.compile(r'\b(?:do|collect)\s*\(', re.I)
# Định nghĩa được 3ds Max cất lại, chạy cả sau khi tắt máy mở lại: chêm vào là lần sau báo thiếu hàm
KEPT = re.compile(r'\b(?:macroScript|attributes|custAttributes|plugin|persistent|callbacks|registerTimeCallback|registerRedrawViewsCallback|NodeEventCallback)\b|(?<![\w.])when\b', re.I)
# Tệp cần biết mình nằm ở đâu thì phải chạy ngay chỗ của nó
PLACED = re.compile(r'\b(?:getSourceFileName|getThisScriptFilename|include|fileIn|scriptPath)\b', re.I)
PRINTS = re.compile(r'\b(?:print|format|show(?:Properties|Class|Interfaces?|Methods|Events)|apropos)\b', re.I)


class Failed(RuntimeError):
    pass


def stop_file():
    """Khung chat đặt tệp này khi người dùng bấm Dừng (links.rb, class Max)."""
    return os.path.join(store.root(), 'noi_khung', '%d.dung' % os.getpid())


# ---- chêm chỗ dừng

def guarded(code):
    view = risk.mask(code)
    if KEPT.search(view):
        return code
    out, last = [], 0
    for match in LOOPS.finditer(view):
        out += [code[last:match.end()], 'vgdCanh();']
        last = match.end()
    return ''.join(out) + code[last:]


def _arm(seconds):
    """Ngoài lúc đang chạy thì vgdCanh không làm gì: nút bấm trong hộp thoại của script còn gọi tới nó về sau."""
    return '''(
global vgdCanhBat = true, vgdCanhDau = timeStamp(), vgdCanhXem = 0, vgdCanhHan = %d, vgdCanhTep = %s, vgdCanhRam = %.1f, vgdCanh
fn vgdCanh = (
    if vgdCanhBat == true do (
        local luc = timeStamp()
        if luc < vgdCanhDau do luc += 86400000
        if luc - vgdCanhDau > vgdCanhHan do throw "VGD: lệnh chạy quá %d giây nên đã tự dừng"
        if luc > vgdCanhXem do (
            vgdCanhXem = luc + 500
            if doesFileExist vgdCanhTep do throw "VGD: người dùng bấm Dừng"
            local trong = (sysInfo.getSystemMemoryInfo())[3] as float
            if trong > 0 and trong < vgdCanhRam do throw "VGD: máy gần hết RAM nên đã tự dừng"
        )
    )
    ok
)
ok
)''' % (seconds * 1000, literal(stop_file()), may.floor(), seconds)


# ---- chạy

def run(code='', file=None, values=(), seconds=SECONDS):
    """Trả về chữ kết quả. file: tệp chạy trước, code chạy sau nó. values: vào mảng vgdThamSo."""
    source = read(file) if file else ''
    shown = PRINTS.search(risk.mask(code)) or file
    _clear_stop()
    log = _log_start() if shown else None
    try:
        rt.execute(_arm(seconds))
        found = _run_file(file, source, values) if file else None
        if code.strip():
            found = _tried('(\n%s\n)' % guarded(code), code, HEAD, '')
    except Failed as error:
        printed = _log_end(log)
        raise Failed('%s%s' % (error, printed and '\n' + printed))
    finally:
        _log_end(log)
        rt.execute('vgdCanhBat = false')
        _clear_stop()
    printed = _log_end(log)
    return 'Kết quả: %s%s' % (found, printed and '\n' + printed)


def _run_file(file, source, values):
    if values:
        rt.execute('global vgdThamSo = %s' % literal(list(values)))
    else:
        rt.execute('global vgdThamSo = #()')
    if source is None or (PLACED.search(risk.mask(source)) and _plain(file, source)):
        return _tried('(\nfileIn %s quiet:true\n)' % literal(file), source, 0, file)
    # Bản chép có BOM, để chữ tiếng Việt đọc đúng, và có chỗ dừng
    handle, copy = tempfile.mkstemp('.ms', 'vgd_')
    os.close(handle)
    try:
        with open(copy, 'w', encoding='utf-8-sig', newline='') as f:
            f.write(guarded(source))
        return _tried('(\nfileIn %s quiet:true\n)' % literal(copy), source, 0, file)
    finally:
        os.remove(copy)


def _plain(file, source):
    """3ds Max tự đọc đúng tệp này: toàn chữ không dấu, hoặc có BOM."""
    with open(file, 'rb') as f:
        head = f.read(3)
    return all(ord(c) < 128 for c in source) or head.startswith((codecs.BOM_UTF8, codecs.BOM_UTF16_LE, codecs.BOM_UTF16_BE))


def _tried(inner, source, before, file):
    """inner bắt đầu bằng "(" và xuống dòng. Lỗi lúc chạy được bắt ngay trong MAXScript, vì chỉ ở đó mới hỏi được số dòng."""
    code = '''(local vgdKetQua; try (vgdKetQua = %s) catch (vgdKetQua = "%s" + (getErrorSourceFileLine() as string) + "|" + (getErrorSourceFileName() as string) + "|" + (getCurrentException() as string) + "|" + (getCurrentExceptionStackTrace() as string))
with printAllElements on (vgdKetQua as string))''' % (inner, MARK)
    try:
        found = str(rt.execute(code))
    except RuntimeError as error:  # sai cú pháp: chưa chạy dòng nào
        raise Failed(_words(str(error), source, _line_in_text(str(error), source, before), file))
    if found.startswith(MARK):
        line, name, rest = (found[len(MARK):] + '||').split('|', 2)
        message, _, stack = rest.partition('|')
        number = int(line) if line.isdigit() else 0
        if not number:
            told = re.search(r'\bline:\s*(\d+)', stack)
            number = int(told.group(1)) if told else 0
        if name.lower().endswith(KINDS) and re.split(r'[\\/]', name)[-1].lower() not in inner.lower():  # lỗi nằm trong script khác mà lệnh này gọi tới
            raise Failed(_words(message, None, [number] if number else [], name))
        raise Failed(_words(message, source, [number - before] if number else _line_in_text(message, source, before), file))
    return found


def _line_in_text(message, source, before):
    """Lỗi cú pháp kèm "In line: ..." là nguyên dòng bị lỗi, hoặc "line: 5"."""
    told = re.search(r'\bIn line:\s*(.+)', message)
    if told and source:
        # Dòng có thể có chỗ dừng đã chêm
        wanted = told.group(1).replace('vgdCanh();', '').strip()
        found = [i + 1 for i, row in enumerate(source.split('\n')) if wanted and row.strip() == wanted]
        if found:
            return found
    told = re.search(r'(?<!In )\bline:\s*(\d+)', message)
    return [int(told.group(1)) - before] if told else []


def _words(message, source, lines, file):
    message = re.sub(r'vgdCanh\(\);', '', message).strip().strip('|').strip()
    out = ['MAXScript báo lỗi%s: %s' % (' trong %s' % re.split(r'[\\/]', file)[-1] if file else '', message)]
    rows = (source or '').split('\n')
    lines = [n for n in lines if 1 <= n <= len(rows)] if source else lines
    if len(lines) > 1:
        out.append('Có thể ở một trong các dòng %s.' % ', '.join(str(n) for n in lines[:6]))
    elif lines:
        out.append('Dòng %d%s' % (lines[0], ':' if source else '.'))
        if source:
            for n in range(max(1, lines[0] - AROUND), min(len(rows), lines[0] + AROUND) + 1):
                out.append('%s%d| %s' % ('>' if n == lines[0] else ' ', n, rows[n - 1].rstrip()[:WIDE]))
    return '\n'.join(out)


# ---- chữ in ra Listener

def _log_start():
    handle, path = tempfile.mkstemp('.txt', 'vgd_in_')
    os.close(handle)
    try:
        rt.openLog(path, mode='w', outputOnly=True)
    except RuntimeError:
        os.remove(path)
        return None
    return [path]


def _log_end(log):
    """Gọi lần nữa thì trả lại đúng chữ đó."""
    if not log:
        return ''
    if len(log) == 1:
        try:
            rt.closeLog()
            log.append(decode(_bytes(log[0]))[0].replace('\r\n', '\n').strip())
        except (OSError, RuntimeError):
            log.append('')
        try:
            os.remove(log[0])
        except OSError:
            pass
    said = log[1]
    if len(said) > PRINTED:
        said = '[%d ký tự đầu bị bỏ bớt]\n%s' % (len(said) - PRINTED, said[-PRINTED:])
    return said and 'In ra:\n%s' % said


# ---- lặt vặt

def _bytes(path):
    with open(path, 'rb') as f:
        return f.read(BIGGEST + 1)


def read(path):
    """Chữ trong tệp script; None là tệp mã hoá, không đọc được."""
    if os.path.splitext(path)[1].lower() == '.mse':
        return None
    return decode(_bytes(path))[0].replace('\r\n', '\n').replace('\r', '\n')


def decode(data):
    for mark, name in ((codecs.BOM_UTF8, 'utf-8-sig'), (codecs.BOM_UTF16_LE, 'utf-16'), (codecs.BOM_UTF16_BE, 'utf-16')):
        if data.startswith(mark):
            return data.decode(name, 'replace'), name
    try:
        return data.decode('utf-8'), 'utf-8'
    except UnicodeDecodeError:
        name = locale.getpreferredencoding(False)
        return data.decode(name, 'replace'), name


def literal(value):
    """Viết một giá trị thành MAXScript."""
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, (int, float)):
        return repr(value)
    if isinstance(value, (list, tuple)):
        return '#(%s)' % ', '.join(literal(v) for v in value)
    said = str(value)
    if re.match(r'^-?\d+(?:\.\d+)?$', said):
        return said
    for old, new in (('\\', '\\\\'), ('"', '\\"'), ('\n', '\\n'), ('\r', '\\r'), ('\t', '\\t')):
        said = said.replace(old, new)
    return '"%s"' % said


def _clear_stop():
    try:
        os.remove(stop_file())
    except OSError:
        pass
