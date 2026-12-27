"""AutoLISP giả: đủ để chạy thật vgd_mcp.lsp và code do chương trình nối sinh ra, trên một bản vẽ giả. Không thay được AutoCAD thật.

Chỉ có những hàm AutoLISP có thật mà phần nối dùng; gọi hàm khác thì báo lỗi, để lộ ra chỗ gõ sai tên hàm.
Chạy: python autolisp_gia.py <vgd_mcp.lsp>, rồi mỗi dòng ở stdin là một dòng gõ vào dòng lệnh AutoCAD.
"""
import copy
import functools
import math
import os
import sys


class Sym(str):
    def __repr__(self):
        return str(self)


class LispError(Exception):
    pass


class Exit(Exception):
    pass


class Pair(object):
    """Cặp có dấu chấm mà phần đuôi không phải danh sách."""

    def __init__(self, car, cdr):
        self.car, self.cdr = car, cdr

    def __eq__(self, other):
        return isinstance(other, Pair) and (self.car, self.cdr) == (other.car, other.cdr)


class Caught(object):
    def __init__(self, message):
        self.message = message


class Ename(object):
    def __init__(self, ent):
        self.ent = ent


class Fun(object):
    def __init__(self, params, local, body):
        self.params, self.local, self.body = params, local, body


T = Sym('T')


def read(text):
    """Đọc biểu thức đầu tiên, như (read ...) của AutoLISP: phần sau bỏ qua, tên dài quá 2305 ký tự thì lỗi."""
    pos = [0]

    def skip():
        while pos[0] < len(text):
            if text[pos[0]].isspace():
                pos[0] += 1
            elif text[pos[0]] == ';':
                end = text.find('\n', pos[0])
                pos[0] = len(text) if end < 0 else end
            else:
                return

    def one():
        skip()
        if pos[0] >= len(text):
            raise LispError('malformed list on input')
        c = text[pos[0]]
        if c == "'":
            pos[0] += 1
            return [Sym('QUOTE'), one()]
        if c == '"':
            out, i = [], pos[0] + 1
            while text[i:i + 1] != '"':
                if i >= len(text):
                    raise LispError('malformed string on input')
                if text[i] == '\\':
                    i += 1
                    out.append({'n': '\n', 't': '\t', 'r': '\r', 'e': '\x1b'}.get(text[i], text[i]))
                else:
                    out.append(text[i])
                i += 1
            if len(out) > 2305:
                raise LispError('string too long on input')
            pos[0] = i + 1
            return ''.join(out)
        if c == '(':
            pos[0] += 1
            items = []
            while True:
                skip()
                if pos[0] >= len(text):
                    raise LispError('malformed list on input')
                if text[pos[0]] == ')':
                    pos[0] += 1
                    return items or None
                if text[pos[0]] == '.' and text[pos[0] + 1:pos[0] + 2].isspace():
                    pos[0] += 1
                    tail = one()
                    skip()
                    if text[pos[0]] != ')':
                        raise LispError('extra cdrs in dotted pair on input')
                    pos[0] += 1
                    for item in reversed(items):
                        tail = cons(item, tail)
                    return tail
                items.append(one())
        if c == ')':
            raise LispError('extra right paren on input')
        start = pos[0]
        while pos[0] < len(text) and not text[pos[0]].isspace() and text[pos[0]] not in '()\'";':
            pos[0] += 1
        word = text[start:pos[0]]
        try:
            return int(word)
        except ValueError:
            pass
        try:
            if word[-1] != '.' and any(d.isdigit() for d in word) and not word[0].isalpha():
                return float(word)
        except ValueError:
            pass
        name = word.upper()
        return None if name == 'NIL' else Sym(name)
    return one()


def cons(a, b):
    if b is None:
        return [a]
    return [a] + b if isinstance(b, list) else Pair(a, b)


def car(v):
    if v is None:
        return None
    if isinstance(v, Pair):
        return v.car
    if not isinstance(v, list):
        raise LispError('bad argument type: consp %s' % princ(v))
    return v[0]


def cdr(v):
    if v is None:
        return None
    if isinstance(v, Pair):
        return v.cdr
    if not isinstance(v, list):
        raise LispError('bad argument type: consp %s' % princ(v))
    return v[1:] or None


def princ(v, quote=False):
    if v is None:
        return 'nil'
    if isinstance(v, Sym):
        return str(v)
    if isinstance(v, str):
        return '"%s"' % v.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '\\r').replace('\t', '\\t') if quote else v
    if isinstance(v, float):
        return '%g' % v  # chỉ 6 số có nghĩa, như AutoLISP thật
    if isinstance(v, list):
        return '(%s)' % ' '.join(princ(i, quote) for i in v)
    if isinstance(v, Pair):
        return '(%s . %s)' % (princ(v.car, quote), princ(v.cdr, quote))
    if isinstance(v, Ename):
        return '<Entity name: %x>' % id(v.ent)
    return '#<%s>' % type(v).__name__ if not isinstance(v, int) else str(v)


def alist(*pairs):
    return [Pair(a, b) if not isinstance(b, list) else [a] + b for a, b in pairs]


class Drawing(object):
    def __init__(self):
        self.seed, self.ents, self.undo, self.group = 0x2A, [], [], None
        self.tables = {'LAYER': [alist((0, 'LAYER'), (2, '0'), (70, 0), (62, 7))], 'BLOCK': [alist((0, 'BLOCK'), (2, 'CUA'), (70, 2)), alist((0, 'BLOCK'), (2, '*Model_Space'), (70, 0))]}
        self.vars = {'DWGPREFIX': 'C:\\Dự án\\', 'DWGNAME': 'Mặt bằng.dwg', 'LISPSYS': 1, 'CMDACTIVE': 0, 'CMDECHO': 1, 'ACADVER': '24.1s (LMS Tech)', 'PROGRAM': 'acad', 'DWGTITLED': 1,
                     'DBMOD': 0, 'INSUNITS': 4, 'EXTMIN': [0.0, 0.0, 0.0], 'EXTMAX': [1234567.891, 200.0, 0.0], 'CTAB': 'Model', 'CVPORT': 2, 'TILEMODE': 1, 'CLAYER': '0', 'DIMSTYLE': 'ISO-25',
                     'TEXTSTYLE': 'Standard', 'WORLDUCS': 1, 'UNDOCTL': 5, 'SCREENSIZE': [1000.0, 500.0], 'VIEWSIZE': 100.0, 'VIEWCTR': [100.0, 50.0, 0.0]}
        self.view = []

    def state(self):
        return copy.deepcopy((self.ents, self.tables))

    def step(self):
        """Việc ngoài nhóm thì mỗi việc một bước."""
        if self.group is None:
            self.undo.append(self.state())
        else:
            self.group[1] = True

    def begin(self):
        self.group = [self.state(), False]

    def end(self):
        if self.group[1]:
            self.undo.append(self.group[0])
        self.group = None

    def back(self):
        if not self.undo:
            raise LispError('Nothing to undo')
        old, self.tables = self.undo.pop()
        now = {e['h']: e for e in self.ents}
        for e in old:  # giữ nguyên đối tượng để ename cũ còn dùng được
            if e['h'] in now:
                now[e['h']].update(e)
        self.ents = [now.get(e['h'], e) for e in old]

    def add(self, data):
        self.step()
        ent = {'h': '%X' % self.seed, 'data': data, 'dead': False}
        self.seed += 1
        if get(data, 8) is None:
            ent['data'] = data + alist((8, self.vars['CLAYER']))
        self.ents.append(ent)
        return ent


def get(data, code):
    for item in data:
        if car(item) == code:
            return cdr(item)
    return None


def put(ent, code, value):
    ent['data'] = [i for i in ent['data'] if car(i) != code] + alist((code, value))


class Lisp(object):
    def __init__(self, drawing=None):
        self.dwg, self.vars, self.funs, self.started, self.asked, self.reactors = drawing or Drawing(), {}, {}, [], [], []
        self.tbl = {}
        for name in dir(self):
            if name.startswith('f_'):
                self.funs[name[2:].upper().replace('__', '-')] = getattr(self, name)
        self.funs.update({'+': lambda *a: sum(a), '-': lambda a, *b: a - sum(b) if b else -a, '*': lambda *a: math.prod(a), '1+': lambda a: a + 1, '1-': lambda a: a - 1,
                          '/': lambda a, *b: functools.reduce(lambda x, y: x // y if isinstance(x, int) and isinstance(y, int) else x / y, b, a),
                          '=': lambda a, b: truth(a == b), '/=': lambda a, b: truth(a != b), '<': lambda a, b: truth(a < b), '>': lambda a, b: truth(a > b),
                          '<=': lambda a, b: truth(a <= b), '>=': lambda a, b: truth(a >= b), 'CAR': car, 'CDR': cdr, 'CADR': lambda v: car(cdr(v)), 'CAAR': lambda v: car(car(v)),
                          'CADDR': lambda v: car(cdr(cdr(v))), 'CADAR': lambda v: car(cdr(car(v))), 'CAADR': lambda v: car(car(cdr(v))), 'CADADR': lambda v: car(cdr(car(cdr(v)))), 'CONS': cons})

    # ---- chạy

    def run(self, line):
        """Một dòng gõ vào dòng lệnh."""
        try:
            return self.eval(read(line))
        except (LispError, Exit) as error:
            print('; error: %s' % error, file=sys.stderr)

    def load(self, path):
        with open(path, encoding='utf-8') as f:
            text = f.read()
        for form in read('(%s\n)' % text):
            self.eval(form)

    def eval(self, x):
        if isinstance(x, Sym):
            return x if x == 'T' or x.startswith(':') else self.vars.get(x)
        if not isinstance(x, list):
            if isinstance(x, Pair):
                raise LispError('bad function')
            return x
        head = x[0]
        special = getattr(self, 's_' + head.lower(), None) if isinstance(head, Sym) and head.isalpha() else None
        if special:
            return special(*x[1:])
        return self.call(head, [self.eval(a) for a in x[1:]])

    def call(self, f, args):
        if isinstance(f, Sym):
            found = self.funs.get(f) or self.vars.get(f)
            if found is None:
                raise LispError('no function definition: %s' % f)
            f = found
        if isinstance(f, list) and f[0] == 'LAMBDA':
            f = make(f[1], f[2:])
        if isinstance(f, Fun):
            if len(args) != len(f.params):
                raise LispError('too %s arguments' % ('few' if len(args) < len(f.params) else 'many'))
            old = {n: self.vars.get(n) for n in f.params + f.local}
            self.vars.update({n: None for n in f.local})
            self.vars.update(zip(f.params, args))
            try:
                return self.s_progn(*f.body)
            finally:
                self.vars.update(old)
        if not callable(f):
            raise LispError('bad function: %s' % princ(f))
        try:
            return f(*args)
        except TypeError as error:
            raise LispError('bad argument type: %s' % error)

    def s_quote(self, x):
        return x

    def s_function(self, x):
        return x

    def s_progn(self, *body):
        out = None
        for x in body:
            out = self.eval(x)
        return out

    def s_setq(self, *pairs):
        out = None
        for name, value in zip(pairs[::2], pairs[1::2]):
            out = self.vars[name] = self.eval(value)
        return out

    def s_if(self, test, yes, no=None):
        return self.eval(yes if self.eval(test) is not None else no)

    def s_cond(self, *rows):
        for row in rows:
            got = self.eval(row[0])
            if got is not None:
                return self.s_progn(*row[1:]) if len(row) > 1 else got
        return None

    def s_and(self, *xs):
        return truth(all(self.eval(x) is not None for x in xs))

    def s_or(self, *xs):
        return truth(any(self.eval(x) is not None for x in xs))

    def s_while(self, test, *body):
        out = None
        while self.eval(test) is not None:
            out = self.s_progn(*body)
        return out

    def s_repeat(self, times, *body):
        out = None
        for _ in range(self.eval(times)):
            out = self.s_progn(*body)
        return out

    def s_foreach(self, name, values, *body):
        old, out = self.vars.get(name), None
        for value in self.eval(values) or []:
            self.vars[name] = value
            out = self.s_progn(*body)
        self.vars[name] = old
        return out

    def s_defun(self, name, params, *body):
        self.funs[name] = make(params, body)
        return name

    def s_lambda(self, params, *body):
        return make(params, body)

    # ---- hàm chung

    f_null = f_not = staticmethod(lambda v: truth(v is None))
    f_list = staticmethod(lambda *a: list(a) or None)
    f_length = staticmethod(lambda v: len(v or []))
    f_reverse = staticmethod(lambda v: list(reversed(v or [])) or None)
    f_append = staticmethod(lambda *a: [x for v in a for x in (v or [])] or None)
    f_nth = staticmethod(lambda i, v: v[i] if i < len(v or []) else None)
    f_member = staticmethod(lambda x, v: (v or [])[(v or []).index(x):] if x in (v or []) else None)
    f_assoc = staticmethod(lambda key, table: next((row for row in table or [] if car(row) == key), None))
    f_subst = staticmethod(lambda new, old, v: [new if x == old else x for x in v])
    f_min = staticmethod(min)
    f_max = staticmethod(max)
    f_abs = staticmethod(abs)
    f_logand = staticmethod(lambda a, b: a & b)
    f_strcase = staticmethod(lambda s, low=None: s.lower() if low else s.upper())
    f_strlen = staticmethod(len)
    f_itoa = staticmethod(str)
    f_vl__load__com = staticmethod(lambda: None)
    f_vl__princ__to__string = staticmethod(princ)
    f_vl__prin1__to__string = staticmethod(lambda v: princ(v, True))
    f_vl__catch__all__error__p = staticmethod(lambda v: truth(isinstance(v, Caught)))
    f_vl__catch__all__error__message = staticmethod(lambda v: v.message)

    @staticmethod
    def f_strcat(*parts):
        for part in parts:
            if not isinstance(part, str) or isinstance(part, Sym):
                raise LispError('bad argument type: stringp %s' % princ(part))
        return ''.join(parts)

    @staticmethod
    def f_rtos(value, mode, digits):
        assert mode == 2
        return ('%.*f' % (digits, value)).rstrip('0').rstrip('.')  # DIMZIN bỏ số 0 cuối

    @staticmethod
    def f_type(v):
        if v is None:
            return None
        for kind, name in [(Sym, 'SYM'), (str, 'STR'), (int, 'INT'), (float, 'REAL'), ((list, Pair), 'LIST'), (Ename, 'ENAME'), (Fun, 'USUBR')]:
            if isinstance(v, kind):
                return Sym(name)
        return Sym('VLA-OBJECT')

    def f_princ(self, v='', *_):
        return v

    def f_read(self, text):
        return read(text)

    def f_eval(self, x):
        return self.eval(x)

    def f_apply(self, f, args):
        return self.call(f, args or [])

    def f_mapcar(self, f, *lists):
        return [self.call(f, list(row)) for row in zip(*[v or [] for v in lists])] or None

    def f_vl__remove__if__not(self, f, items):
        return [x for x in items or [] if self.call(f, [x]) is not None] or None

    def f_vl__catch__all__apply(self, f, args=None):
        try:
            return self.call(f, args or [])
        except LispError as error:
            return Caught(str(error))
        except Exit:
            return Caught('quit / exit abort')

    def f_exit(self):
        raise Exit()

    # ---- máy, tệp

    f_getenv = staticmethod(lambda name: os.environ.get(name))
    f_findfile = staticmethod(lambda path: path if os.path.isfile(path) else None)

    def f_startapp(self, line):
        self.started.append(line)
        return 1

    def f_open(self, path, mode, encoding=None):
        if (encoding is not None) != (self.dwg.vars['LISPSYS'] != 0):
            raise LispError('too many arguments')
        try:
            return open(path, mode, encoding='utf-8' if encoding else 'cp1252', errors='replace', newline=None if mode == 'r' else '\r\n')
        except OSError:
            return None

    @staticmethod
    def f_close(f):
        f.close()

    @staticmethod
    def f_read__line(f):
        line = f.readline()
        return line.rstrip('\n') if line else None

    @staticmethod
    def f_write__line(text, f):
        f.write(text + '\n')
        return text

    @staticmethod
    def f_vl__file__delete(path):
        try:
            os.remove(path)
        except OSError:
            return None
        return T

    @staticmethod
    def f_vl__file__rename(old, new):
        os.rename(old, new)
        return T

    # ---- bản vẽ

    def f_getvar(self, name):
        return self.dwg.vars.get(name.upper())

    def f_setvar(self, name, value):
        self.dwg.vars[name.upper()] = value
        return value

    def f_layoutlist(self):
        return ['Layout1']

    def f_entget(self, e):
        return None if e.ent['dead'] else alist((5, e.ent['h'])) + e.ent['data']

    def f_entmakex(self, data):
        kind = get(data, 0)
        if kind == 'LAYER':
            self.dwg.step()
            self.dwg.tables['LAYER'].append(data)
            return Ename({'h': '0', 'data': data, 'dead': False})
        need = {'LINE': (10, 11), 'CIRCLE': (10, 40), 'ARC': (10, 40, 50, 51), 'TEXT': (10, 40, 1), 'POINT': (10,), 'LWPOLYLINE': (100, 90, 70, 10)}.get(kind)
        if need is None or any(get(data, code) is None for code in need) or (kind == 'LWPOLYLINE' and get(data, 90) != sum(car(i) == 10 for i in data)):
            return None
        return Ename(self.dwg.add(data))

    def f_entdel(self, e):
        self.dwg.step()
        e.ent['dead'] = not e.ent['dead']
        return e

    def f_handent(self, handle):
        return next((Ename(e) for e in self.dwg.ents if e['h'] == handle.upper()), None)

    # Hệ toạ độ người dùng trùng hệ gốc
    f_trans = staticmethod(lambda p, _from, _to, _way=None: [float(v) for v in p])

    def f_ssget(self, how, filters=None, corner=None):
        alive = [Ename(e) for e in self.dwg.ents if not e['dead']]
        if how == '_C':
            low, high = filters, corner

            def touches(e):
                self.f_vla__getboundingbox(e.ent, 'LOW_', 'HIGH_')
                a, b = self.vars['LOW_'], self.vars['HIGH_']
                return all(a[i] <= high[i] and b[i] >= low[i] for i in (0, 1))
            return [e for e in alive if touches(e)] or None
        if how == '_I':
            return [e for e in alive if e.ent.get('picked')] or None

        def fits(e):
            for row in filters or []:
                code, want = car(row), cdr(row)
                have = 'Model' if code == 410 else get(e.ent['data'], code)
                if str(have).upper() not in str(want).upper().split(','):
                    return False
            return True
        return [e for e in alive if fits(e)] or None

    f_sslength = staticmethod(len)
    f_ssname = staticmethod(lambda ss, i: ss[i])

    def f_tblnext(self, name, first=None):
        i = 0 if first is not None else self.tbl.get(name, 0)
        self.tbl[name] = i + 1
        rows = self.dwg.tables[name]
        return rows[i] if i < len(rows) else None

    def f_tblsearch(self, name, key):
        return next((row for row in self.dwg.tables[name] if get(row, 2).upper() == key.upper()), None)

    def f_command__s(self, name, *args):
        name = name.lstrip('_.')
        if name == 'UNDO' and len(args) == 1 and args[0].isdigit():
            for _ in range(int(args[0])):
                self.dwg.back()
        elif name == 'ZOOM':
            self.dwg.view.append(args)
        else:
            raise LispError('lệnh chưa giả: %s' % name)
        self.command(name)

    def command(self, name):
        """Người dùng, hoặc code, vừa chạy xong một lệnh."""
        for table in self.reactors:
            self.call(cdr(car(table)), ['reactor', [name]])

    def f_vlr__command__reactor(self, _data, table):
        self.reactors.append(table)
        return 'reactor'

    # ---- ActiveX

    f_vlax__get__acad__object = f_vla__get__activedocument = f_vla__get__modelspace = f_vla__get__paperspace = lambda self, *_: self.dwg
    f_vlax__3d__point = staticmethod(lambda p: [float(v) for v in p] + [0.0] * (3 - len(p)))
    f_vlax__ename__to__vla = None
    f_vlax__safearray__to__list = None

    def f_vla__startundomark(self, _doc):
        self.dwg.begin()

    def f_vla__endundomark(self, _doc):
        self.dwg.end()

    def f_vla__getboundingbox(self, obj, low, high):
        data = obj['data']
        points = [cdr(i) for i in data if car(i) in (10, 11) and get(data, 0) != 'TEXT'] or [get(data, 10)]
        r = get(data, 40) if get(data, 0) == 'CIRCLE' else 0
        self.vars[low.upper()] = [min(p[0] for p in points) - r, min(p[1] for p in points) - r, 0.0]
        self.vars[high.upper()] = [max(p[0] for p in points) + r, max(p[1] for p in points) + r, 0.0]

    def _new(self, kind, *pairs):
        return self.dwg.add(alist((0, kind), *pairs))

    def f_vla__adddimrotated(self, _space, a, b, place, turn):
        return self._new('DIMENSION', (13, a), (14, b), (10, place), (50, turn), (42, math.hypot(a[0] - b[0], a[1] - b[1])))

    def f_vla__addmtext(self, _space, place, width, text):
        return self._new('MTEXT', (10, place), (41, width), (1, text))

    def f_vla__addhatch(self, _space, kind, pattern, assoc):
        assert kind == 1 and assoc == ':VLAX-FALSE'
        return self._new('HATCH', (2, pattern), (10, [0.0, 0.0, 0.0]))

    def f_vla__insertblock(self, _space, place, name, x, _y, _z, turn):
        obj = self._new('INSERT', (2, name), (10, place), (41, x), (50, turn))
        obj['tags'] = {'SO': self._new('ATTRIB', (2, 'SO'), (1, '')) if name == 'CUA' else None}
        return obj

    def f_vlax__invoke(self, obj, method, *args):
        if method == 'GETATTRIBUTES':
            return [v for v in obj['tags'].values() if v]
        assert method == 'APPENDOUTERLOOP'
        obj['loop'] = copy.deepcopy(args[0])

    def f_vla__evaluate(self, obj):
        assert obj['loop']

    f_vla__get__handle = staticmethod(lambda obj: obj['h'])
    f_vla__get__tagstring = staticmethod(lambda obj: get(obj['data'], 2))

    def _set(self, obj, code, value):
        self.dwg.step()
        put(obj, code, value)

    def f_vla__put__layer(self, obj, name):
        if self.f_tblsearch('LAYER', name) is None:
            raise LispError('Automation Error. Key not found')
        self._set(obj, 8, name)

    def f_vla__put__color(self, obj, value):
        self._set(obj, 62, value)

    def f_vla__put__height(self, obj, value):
        self._set(obj, 40, value)

    def f_vla__put__textstring(self, obj, value):
        self._set(obj, 1, value)

    f_vla__put__patternscale = f_vla__put__patternangle = lambda self, obj, value: self._set(obj, 41, value)

    def f_vlax__property__available__p(self, obj, name, _change=None):
        assert name == 'TEXTSTRING'
        return truth(get(obj['data'], 1) is not None)

    def _each(self, obj, change):
        self.dwg.step()
        obj['data'] = [[car(i)] + change(cdr(i)) if car(i) in (10, 11, 13, 14) else i for i in obj['data']]

    def f_vla__move(self, obj, a, b):
        self._each(obj, lambda p: [v + to - at for v, at, to in zip(p, a, b)])

    def f_vla__rotate(self, obj, c, turn):
        self._each(obj, lambda p: [c[0] + (p[0] - c[0]) * math.cos(turn) - (p[1] - c[1]) * math.sin(turn), c[1] + (p[0] - c[0]) * math.sin(turn) + (p[1] - c[1]) * math.cos(turn)] + p[2:])

    def f_vla__scaleentity(self, obj, c, k):
        self._each(obj, lambda p: [at + (v - at) * k for v, at in zip(p, c)])

    def f_vla__copy(self, obj):
        return self.dwg.add(copy.deepcopy(obj['data']))

    def f_vla__delete(self, obj):
        self.dwg.step()
        obj['dead'] = True


def truth(v):
    return T if v else None


def make(params, body):
    params = params or []
    cut = params.index('/') if '/' in params else len(params)
    return Fun(params[:cut], params[cut + 1:], body)


def start(path):
    lisp = Lisp()
    lisp.funs['VLAX-ENAME->VLA-OBJECT'] = lambda e: e.ent
    lisp.funs['VLAX-SAFEARRAY->LIST'] = lambda v: v
    lisp.load(path)
    return lisp


def user(lisp, line):
    """Dòng bắt đầu bằng ! là lời điều khiển của bài test, không phải của AutoCAD."""
    words = line[1:].split(' ', 2)
    if words[0] == 'var':
        lisp.dwg.vars[words[1]] = int(words[2]) if words[2].isdigit() else words[2]
    elif words[0] == 'move':  # người dùng tự dời một đối tượng
        lisp.f_vla__move(lisp.f_handent(words[1]).ent, [0, 0, 0], [1, 0, 0])
        lisp.command('MOVE')
    elif words[0] == 'pick':
        lisp.f_handent(words[1]).ent['picked'] = True


if __name__ == '__main__':
    sys.stdin.reconfigure(encoding='utf-8')
    machine = start(sys.argv[1])
    for row in sys.stdin:
        row = row.lstrip('\ufeff')  # .NET có thể chèn BOM vào dòng đầu
        row = row.strip()
        if row.startswith('!'):
            user(machine, row)
        elif row:
            machine.run(row)
        print('.', flush=True)
