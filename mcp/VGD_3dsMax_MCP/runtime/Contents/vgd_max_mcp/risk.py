"""Nhận ra đoạn MAXScript đụng tới file, chương trình khác, mạng, cài đặt; và đoạn nào chỉ đọc.

Chỉ xét phần code: chữ trong ngoặc kép và chú thích được bỏ ra. Hàm lạ thì coi như có sửa, thà hỏi thừa.
Bộ lọc này đỡ được lỗi vô ý, không phải hàng rào chống được mọi cách viết.
"""
import re

DELETE = 'xoá, đổi tên hoặc chép file'
WRITE = 'ghi file'
SAVE = 'lưu hoặc xuất file'
OVERWRITE = 'lưu đè lên file đang có'
DRAW = 'vẽ hoặc sửa cảnh'
RUN = 'chạy chương trình trên máy'
LOWLEVEL = 'gọi ra ngoài 3ds Max (.NET, Python, Windows)'
SCENE = 'mở, đóng cảnh hoặc hoàn tác'
LOAD = 'nạp code hoặc cảnh từ file khác'
INDIRECT = 'chạy code ghép từ chữ, hoặc cài lệnh chạy ngầm'
SETTINGS = 'đổi cài đặt 3ds Max'
MACHINE = 'xem thông tin máy'
UNKNOWN = 'chạy lệnh đã cài thêm, chưa rõ có đụng tới file không'
HEAVY = 'chạy việc nặng, 3ds Max có thể đứng nhiều phút'

FILES = (DELETE, WRITE, SAVE)
# Mã gửi cho khung VGD AI Chat (ve.py); bên đó có tên và luật riêng cho từng loại
IDS = {DELETE: 'xoa', WRITE: 'ghi', SAVE: 'luu', OVERWRITE: 'de', DRAW: 've', RUN: 'chay', LOWLEVEL: 'thap', SCENE: 'canh', LOAD: 'nap', INDIRECT: 'ngam',
       SETTINGS: 'cai', MACHINE: 'may', UNKNOWN: 'lenh', HEAVY: 'nang'}
# Những việc Ctrl+Z trong 3ds Max không lấy lại được
PERMANENT = (DELETE, WRITE, SAVE, OVERWRITE, SCENE, RUN, LOWLEVEL, INDIRECT, SETTINGS, UNKNOWN)

RULES = [(kind, re.compile(pattern, re.I | re.X)) for kind, pattern in [
    (DELETE, r'\b(?:deleteFile|renameFile|copyFile|removeDir)\b'),
    (WRITE, r'''\b(?:createFile|openLog|makeDir|setINISetting|delINISetting|setFileAttribute|encryptFile|fopen|setAppData\w*File
                |rendSaveFile|rendOutputFilename|outputFile|gammaIn|saveRenderPreset\w*|convertPathToRelativeTo\w*To)\b | \brenderPresets\s*\.\s*Save\w*'''),
    # save bm: lưu ảnh; openFile có mode: khác r thì là ghi
    (SAVE, r'''\b(?:saveMaxFile|saveNodes|saveMaterialLibrary|saveTempMaterialLibrary|exportFile|checkForSave|autosave|saveAnimation|savePreset\w*)\b
               | (?<![\w.:$#])save\s+(?!:)[\w($] | \bLoadSaveAnimation\s*\.\s*save\w* | \bATSOps\b | \bmxsZip\w*'''),
    (RUN, r'\b(?:DOSCommand|HiddenDOSCommand|shellLaunch)\b'),
    (LOWLEVEL, r'''\b(?:dotNet\w*|createOLEObject|registerOLEInterface|releaseOLEObject|UIAccessor|DialogMonitorOPS|loadDllsFromDir|windows)\b
                   | \bpython\b | \bcsharp\w*'''),
    (SCENE, r'''\b(?:loadMaxFile|resetMaxFile|quitMax|fetchMaxFile|holdMaxFile|clearUndoBuffer|theHold)\b
                | (?<![\w.])max\s+(?:file|quit|reset|undo|redo|hold|fetch|save\w*)\b'''),
    (LOAD, r'\b(?:fileIn|include|importFile|mergeMAXFile|macros|encryptScript|loadMaterialLibrary|loadTempMaterialLibrary|xrefs|objXRefMgr|objXRefs)\b | \bapplyOSLMap'),
    (INDIRECT, r'\b(?:execute|readExpr|globalVars|registerTimeCallback|registerRedrawViewsCallback|NodeEventCallback|callbacks|macroScript|persistent|custAttributes)\b | (?<![\w.])when\b'),
    (SETTINGS, r'''\b(?:preferences|pathConfig|menuMan|actionMan|cui|colorMan|setDir|setSysCur|MaxOps\s*\.\s*set\w*|preferences\w*|systemTools\s*\.\s*set\w*|securityTools|sceneScriptSecurity\w*|SafeScene\w*)\b
                   | (?<![\w.])max\s+(?:preferences|customize|configure|unit)\w* | \bunits\s*\.\s*(?:System|Display)\w*\s*='''),
    (MACHINE, r'\b(?:sysInfo|systemTools\s*\.\s*getEnv\w*)\b'),
]]
OPEN_FILE = re.compile(r'\bopenFile\b', re.I)
OPEN_READ = re.compile(r'\bopenFile\b(?![^\n;]*\bmode\s*:)', re.I)
OPEN_MODE_R = re.compile(r'\bopenFile\b[^\n;]*\bmode\s*:\s*@?"r[tb]?"', re.I)
UNDO = re.compile(r'\b(?:with\s+)?undo\b(?=\s*(?:"|label|on\b|off\b|\())', re.I)

KEYWORDS = set('''and as at by case catch collect continue do else exit for from if in local not of or return then to try where while with on off
true false undefined unsupplied ok pi e coordsys world animate global fn function mapped'''.split())
# Hàm và biến có sẵn biết chắc là chỉ đọc
READS = set('''
abs acos asin atan atan2 ceil cos cosh exp floor log log10 mod pow sin sinh sqrt tan tanh amax amin random degtorad radtodeg bit
append appendifunique finditem sort qsort join deleteitem insertitem makeuniquearray array bitarray
print format tostring string stringstream substring replace findstring filterstring matchpattern toupper tolower trimleft trimright substitutestring classof superclassof iskindof isproperty hasproperty getpropnames getproperty getsubanimnames
float integer double integer64 name point2 point3 point4 ray box2 quat angleaxis eulerangles matrix3 color
length distance dot cross normalize inverse transpose coerce isvalidnode isdeleted isvalidobj
objects geometry lights cameras helpers shapes systems spacewarps selection rootnode rootscene scenematerials meditmaterials currentmateriallibrary
layermanager getnodebyname getnodesbyname getuservar getuserprop getuserpropbuffer nodelocalboundingbox nodegetboundingbox
getclassinstances getclassname getanimbyhandle gethandlebyanim isgrouphead isgroupmember isopengrouphead isopengroupmember
maxversion maxfilepath maxfilename getsaverequired currenttime animationrange framerate slidertime renderwidth renderheight renderers units viewport
snapshotasmesh getnumverts getnumfaces getvert getface getfacenormal getfacematid meshop polyop
getknotpoint numknots numsplines curvelength isclosed getmtl refs
doesfileexist getfiles getdirectories getfilenamepath getfilenamefile getfilenametype filenamefrompath getfilesize getfilemoddate getdir openfile close eof readline readvalue seek skiptostring
showproperties showclass showinterfaces showmethods apropos superclasses geometryclass light camera shape helper modifier material texturemap node
intersectray intersectrayex timestamp gettime classes getcurrentexception hidebyname numberkeys getkeytime
'''.split())
# Dùng hàm bên trong thì chỉ hàm lấy số liệu mới tính là đọc
STRUCTS = set('layermanager meshop polyop units viewport refs maxops renderers instancemgr bit'.split())
READ_METHOD = re.compile(r'^(?:get\w*|is\w*|has\w*|num\w*|count|current|name|formatvalue|decodevalue|systemtype|systemscale|displaytype|dependents|dependson|production|activeshade|and|or|xor|shift|flip)$', re.I)


def mask(code):
    """Code cùng độ dài, chữ trong ngoặc kép và chú thích thành khoảng trắng, để tìm đúng chỗ mà chêm vào."""
    kept = split_code(code)[2]
    return ''.join(c if c == '\n' or i in kept else ' ' for i, c in enumerate(code))


# Hộp thoại đứng chờ, hoặc chờ bấm chuột trong khung nhìn
WAITS = re.compile(r'''\b(?:messageBox|queryBox|yesNoCancelBox|getOpenFileName|getSaveFileName|getSavePath|getMAXOpenFileName|getMAXSaveFileName|pickPoint|pickObject|createDialog
                       |MouseTrack|trackMouse)\b''', re.I | re.X)


def waits(code):
    """Lệnh có chỗ đứng chờ người dùng bấm."""
    return bool(WAITS.search(split_code(code)[0]))


def split_code(code):
    """Trả về (code đã thay chữ trong ngoặc kép bằng "" và bỏ chú thích, danh sách các đoạn chữ, chỗ của từng ký tự được giữ)."""
    out, strings, kept, i, n = [], [], set(), 0, len(code)
    while i < n:
        c = code[i]
        if code.startswith('--', i):
            end = code.find('\n', i)
            i = n if end < 0 else end
        elif code.startswith('/*', i):
            end = code.find('*/', i + 2)
            i = n if end < 0 else end + 2
            out.append(' ')
        elif c == '"' or code.startswith('@"', i):
            raw = c == '@'
            i += 2 if raw else 1
            start = i
            while i < n and code[i] != '"':
                i += 2 if code[i] == '\\' and not raw else 1
            text = code[start:i]
            strings.append(text if raw else re.sub(r'\\(.)', _unescape, text, flags=re.S))
            out.append('""')
            i += 1
        elif c == "'":  # tên trong ngoặc đơn: $'Tủ áo'
            end = code.find("'", i + 1)
            end = n if end < 0 else end
            out.append('_')
            i = end + 1
        else:
            out.append(c)
            kept.add(i)
            i += 1
    return ''.join(out), strings, kept


def _unescape(match):
    return {'n': '\n', 't': '\t', 'r': '\r'}.get(match.group(1), match.group(1))


def kinds(code):
    """Các loại việc cần hỏi; rỗng là không có gì ngoài vẽ và đọc."""
    view = split_code(code)[0]
    found = [kind for kind, pattern in RULES if pattern.search(view)]
    if WRITE not in found and OPEN_FILE.search(view):
        plain = _without_comments(code)
        if len(OPEN_FILE.findall(view)) != len(OPEN_READ.findall(view)) + len(OPEN_MODE_R.findall(plain)):
            found.append(WRITE)
    return found


def _without_comments(code):
    return re.sub(r'/\*.*?\*/|--[^\n]*', ' ', code, flags=re.S)


def writes_undo(code):
    return bool(UNDO.search(split_code(code)[0]))


def paths(code):
    """Tên file viết thẳng trong code, để câu hỏi nói rõ đụng tới file nào."""
    return _written(code)[:8]


def named(code):
    """Mọi tên file viết thẳng trong code, không bỏ bớt."""
    return _written(code)


def _written(code):
    return list(dict.fromkeys(s for s in split_code(code)[1] if len(s) < 260 and re.search(r'[^\s.]\.[A-Za-z0-9]{2,6}$', s)))


def _plain(path):
    return re.sub(r'/+', '/', path.replace('\\', '/')).lower()


# Lời gọi viết thẳng đường dẫn; "" là chỗ của một chuỗi sau split_code. Đường dẫn ghép hay nằm trong biến thì không biết chắc là file nào
_TEXT = r'\s*\(?\s*""\s*\)?(?!\s*[+.\[])'
SURE = re.compile(r'''\b(?: (?:deleteFile|createFile|makeDir|exportFile|saveMaxFile|removeDir)%s | (?:renameFile|copyFile)%s%s
                       | saveMaxFile\s*\(\s*maxFilePath\s*\+\s*maxFileName\s*\) )''' % (_TEXT, _TEXT, _TEXT), re.I | re.X)


def vague(code):
    """Có việc với file mà đường dẫn ghép hoặc nằm trong biến, nên không biết là file nào."""
    return bool(set(kinds(SURE.sub(' ', split_code(code)[0]))) & set(FILES))


def clear(code, declared, opened):
    """Trong code chỉ có đúng những đường dẫn đã khai, nên biết chắc lệnh đụng tới file nào. opened: file đang mở, lưu nó thì không cần viết đường dẫn."""
    if vague(code):
        return False
    written, wanted = {_plain(p) for p in _written(code)}, {_plain(p) for p in declared}
    if not written and opened and set(kinds(code)) & set(FILES) == {SAVE}:
        return wanted == {_plain(opened)}
    return written == wanted


FILE_CALLS = re.compile(r'\b(?:deleteFile|renameFile|copyFile|saveMaxFile|exportFile|saveNodes)\b', re.I)


def only_files(code):
    """Ngoài việc với file ra thì lệnh không làm gì khác."""
    return reads_only(FILE_CALLS.sub('doesFileExist', split_code(code)[0]))


ASSIGN = re.compile(r'(?<![=<>!:])(?:[-+*/]?=)(?![=])')


def _compared(view, match):
    """Tên loại đứng một mình sau dấu so sánh: classOf o == Box."""
    return bool(re.search(r'[=!]=\s*$', view[:match.start()]) and re.match(r'\s*(?:$|[;)\]]|(?:and|or|do|then|collect)\b)', view[match.end():], re.I | re.M))


def reads_only(code):
    view = split_code(code)[0]
    if kinds(code):
        return False
    declared = {n.lower() for n in re.findall(r'\bfor\s+([A-Za-z_]\w*)', view, re.I)}
    for names in re.findall(r'\blocal\s+([^\n;()]+)', view, re.I):
        # local a = 1, b, c = 2
        declared |= {m.lower() for m in re.findall(r'(?:^|,)\s*([A-Za-z_]\w*)', names)}
    for match in ASSIGN.finditer(view):
        left = re.search(r'([$\w.\])]+)\s*$', view[:match.start()])
        name = left.group(1).lower() if left else ''
        if not re.match(r'^[a-z_]\w*$', name) or name not in declared:
            return False
    # Gọi một hàm được giữ trong thuộc tính hay phương thức: chỉ cho hàm lấy số liệu
    previous = ''
    for match in re.finditer(r'([#$])?(\.\s*)?([A-Za-z_]\w*)(\s*:(?!:))?', view):
        literal, dot, word, label = match.groups()
        word = word.lower()
        if (literal and not dot) or label or (not dot and _compared(view, match)):
            pass
        elif dot:
            called = re.match(r'\s*\(|[ \t]+(?:["\w$#\[@(-])', view[match.end():]) and not re.match(r'[ \t]+(?:%s)\b' % '|'.join(KEYWORDS), view[match.end():], re.I)
            called = called and not re.match(r'[ \t]+-\s', view[match.end():])
            if (called or previous in STRUCTS) and not READ_METHOD.match(word):
                return False
        elif word not in KEYWORDS and word not in READS and word not in declared:
            return False
        elif word in ('global', 'mapped', 'animate', 'at'):
            return False
        previous = word
    return True
