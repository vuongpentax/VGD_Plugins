"""Các công cụ Claude dùng trong 3ds Max. Số đo ra vào đều là mm, đổi theo đơn vị hệ thống của cảnh."""
import base64
import hashlib
import math
import os
import re
import tempfile
import time

import pymxs

from . import chay, may, mcp_tools, risk, store, true_color

rt = pymxs.runtime

PAGE_ITEMS = 40
PAGE_TEXT = 8000
MAX_ITEMS = 300
SIZE = (0.5, 1000000.0)
PLACE = 100000000.0
SHOT_WIDTH, SHOT_RANGE = 800, (200, 1600)
PER_MM = {'inches': 25.4, 'feet': 304.8, 'miles': 1609344.0, 'millimeters': 1.0, 'centimeters': 10.0, 'meters': 1000.0, 'kilometers': 1000000.0}
VIEWS = {'tren': 'view_top', 'truoc': 'view_front', 'sau': 'view_back', 'trai': 'view_left', 'phai': 'view_right', 'phoi_canh': 'view_persp_user'}
WAYS = ('dich', 'xoay', 'gan', 'nhan_ban', 'an', 'hien', 'xoa', 'modifier', 'bo_modifier')
# Một lần chạy làm cảnh thêm hơn chừng này mặt tam giác thì huỷ, trừ khi khai vuot_nguong
MOST_FACES = 5000000
HEAVIEST = 5
MESH_MOST = 20000
MACROS = 40
DETAIL = 6000
# Thử vật liệu thì chừng này lượt là đủ thấy; Corona để 0 là chạy hoài
PASSES = 10
SHADED = {'canh': None, 'day': 'wireframe'}


class Bad(Exception):
    """Dữ liệu đưa vào không dùng được; lời của lỗi nói rõ sai ở đâu."""


def text(value, error=False):
    return {'content': [{'type': 'text', 'text': str(value)}], 'isError': error}


class Plan(object):
    """kinds rỗng: chạy luôn. problem: lý do không làm. run: làm thật, trả về kết quả."""

    def __init__(self, run=None, kinds=(), files=(), detail='', problem=None, gone=(), over=(), clear=True, only_files=False, vague=False, named=(), waits=False, stamp=''):
        self.run, self.kinds, self.files, self.detail, self.problem = run, list(kinds), list(files), detail, problem
        # Cho khung VGD AI Chat xét phép (ve.py): file khai xoá, khai ghi, có biết chắc đụng tới file nào không, có làm gì khác ngoài file không
        self.gone, self.over, self.clear, self.only_files = list(gone), list(over), clear, only_files
        # vague: có đường dẫn ghép hoặc nằm trong biến. named: mọi tên file viết thẳng trong lệnh
        self.vague, self.named = vague, list(named)
        # waits: có chỗ mở hộp thoại đứng chờ. stamp: nội dung tệp sẽ chạy, để vé xin phép chỉ dùng được cho đúng nội dung đó
        self.waits, self.stamp = waits, stamp


class Tools(object):
    LABELS = {'scene_info': 'Xem cảnh', 'build': 'Dựng khối', 'modify': 'Sửa món', 'run_maxscript': 'Chạy MAXScript',
              'screenshot': 'Chụp khung nhìn', 'undo_last': 'Hoàn tác', 'macro': 'Chạy lệnh đã cài'}

    def __init__(self):
        self.long_text = ''
        # Số lần cảnh được ghi hoàn tác, trước và sau mỗi lần Claude sửa. Lệch là có thao tác khác xen vào
        self.marks = []
        self.macro = ''  # lần chạy lệnh đã cài gần nhất tới đâu rồi
        self.later = _later

    @staticmethod
    def list():
        return mcp_tools.TOOLS

    @staticmethod
    def path():
        return str(rt.maxFilePath) + str(rt.maxFileName)

    def plan(self, name, args):
        try:
            return getattr(self, '_plan_' + name)(args)
        except Bad as error:
            return Plan(problem='Chưa làm gì. %s' % error)

    # ---- đơn vị

    @staticmethod
    def unit():
        """Một mm bằng bao nhiêu đơn vị của cảnh."""
        kind = str(rt.units.SystemType).lstrip('#').lower()
        return 1.0 / (PER_MM.get(kind, 25.4) * float(rt.units.SystemScale))

    def _mm(self, value):
        return _short(float(value) / self.unit())

    def _point(self, place):
        k = self.unit()
        return rt.Point3(*[float(v) * k for v in place])

    # ---- xem

    def _plan_scene_info(self, args):
        return Plan(run=lambda: self._paged(self._info(args)))

    def _info(self, args):
        nodes = list(rt.objects)
        start = max(0, _whole(args.get('bat_dau')))
        lines = []
        name, layer, kind = [str(args.get(key) or '').strip().lower() for key in ('ten', 'lop', 'loai')]
        found = [n for n in nodes if name in str(n.name).lower() and (not layer or str(n.layer.name).lower() == layer)
                 and (not kind or kind in (str(rt.classOf(n)).lower(), str(rt.superClassOf(n)).lower()))]
        filtered = bool(name or layer or kind)
        if not start and not filtered:
            lines += self._summary(nodes)
        if args.get('dang_chon'):
            found = list(rt.selection)
        lines.append('Món %d tới %d trong %d%s:' % (min(start + 1, len(found)), min(start + PAGE_ITEMS, len(found)), len(found), ' món khớp' if filtered else ''))
        lines += [self._line(n) for n in found[start:start + PAGE_ITEMS]]
        if len(found) > start + PAGE_ITEMS:
            lines.append('[Còn nữa: gọi scene_info bat_dau=%d, hoặc lọc bằng ten, lop, loai.]' % (start + PAGE_ITEMS))
        return '\n'.join(lines)

    def _summary(self, nodes):
        layers, classes = {}, {}
        for node in nodes:
            layers[str(node.layer.name)] = layers.get(str(node.layer.name), 0) + 1
            classes[str(rt.classOf(node))] = classes.get(str(rt.classOf(node)), 0) + 1
        for i in range(int(rt.LayerManager.count)):
            layers.setdefault(str(rt.LayerManager.getLayer(i).name), 0)
        cameras = [str(c.name) for c in rt.cameras if str(rt.classOf(c)).lower() != 'targetobject']
        return ['File: %s%s' % (self.path() or 'cảnh chưa lưu', ' (có sửa đổi chưa lưu)' if rt.getSaveRequired() else ''),
                '3ds Max %s, đơn vị hệ thống %s, 1 mm = %.10g đơn vị. Bộ render: %s' % (year(), str(rt.units.SystemType).lstrip('#'), self.unit(), rt.classOf(rt.renderers.current)),
                'Lớp: ' + _counts(layers), 'Loại: ' + _counts(classes)] + self._load() + [
                'Camera: ' + (', '.join(cameras[:PAGE_ITEMS]) or 'không có'),
                'Đang chọn: ' + (', '.join('%s (%d)' % (n.name, handle(n)) for n in list(rt.selection)[:PAGE_ITEMS]) or 'không có')]

    @staticmethod
    def _load():
        """Cảnh nặng cỡ nào, để khỏi làm máy quá tải."""
        found, whole = _weigh()
        faces, points = [sum(row[i] for row in found.values()) for i in (1, 2)]
        heavy = sorted(found.items(), key=lambda item: -item[1][1])[:HEAVIEST]
        lines = ['Cả cảnh %s mặt tam giác, %s đỉnh%s.%s' % (_many(faces), _many(points), '' if whole else ' (cảnh lớn, mới đếm được %d món)' % len(found),
                 ' Nặng nhất: ' + ', '.join('%s (%d) %s' % (row[0], number, _many(row[1])) for number, row in heavy) if faces > 100000 else '')]
        return lines + [line for line in [may.line()] if line]

    def _line(self, node):
        low, high = node.min, node.max
        size = ' x '.join(self._mm(b - a) for a, b in zip(_xyz(low), _xyz(high)))
        parts = ['id %d' % handle(node), str(node.name), str(rt.classOf(node)), 'lớp %s' % node.layer.name,
                 'cỡ %s' % size, 'góc nhỏ nhất (%s)' % ', '.join(self._mm(v) for v in _xyz(low))]
        if node.material is not None and str(node.material) != 'undefined':
            parts.append('vật liệu %s' % node.material.name)
        if node.parent is not None and str(node.parent) != 'undefined':
            parts.append('trong %s' % node.parent.name)
        if node.isHidden:
            parts.append('đang ẩn')
        weight = _weight(node)
        if weight:
            parts.append('%s mặt, %s đỉnh' % tuple(_many(v) for v in weight))
        stack = ['%s%s' % (m.name, '' if m.enabled else ' (tắt)') for m in list(node.modifiers)]
        if stack:
            parts.append('modifier từ trên xuống: ' + ', '.join(stack))
        return ' | '.join(parts)

    def _paged(self, value):
        if len(value) <= PAGE_TEXT:
            return text(value)
        self.long_text = value
        return self._page(0)

    def _page(self, start):
        stop = start + PAGE_TEXT
        page = self.long_text[start:stop]
        if stop >= len(self.long_text):
            return text(page)
        return text('%s\n[Mới hiện tới ký tự %d trong %d. Cần phần sau thì gọi read_more bat_dau=%d.]' % (page, stop, len(self.long_text), stop))

    def _plan_read_more(self, args):
        start = _whole(args.get('bat_dau'))
        if not 0 <= start < len(self.long_text):
            raise Bad('Không có phần nào từ ký tự %d, kết quả dài gần nhất có %d ký tự.' % (start, len(self.long_text)))
        return Plan(run=lambda: self._page(start))

    # ---- sửa

    def _hold(self, name, work):
        """Cả lần gọi là một bước Undo. Lỗi giữa chừng thì trả cảnh lại như trước."""
        before = int(rt.theHold.GetGlobalPutCount())
        rt.theHold.Begin()
        try:
            result = work()
        except Exception as error:
            rt.theHold.Cancel()
            rt.redrawViews()
            raise RuntimeError('%s\nĐã huỷ cả lần sửa này, cảnh như trước.' % error)
        rt.theHold.Accept('Claude: %s' % name)
        rt.redrawViews()
        self.marks.append((before, int(rt.theHold.GetGlobalPutCount())))
        if 'moi' in _total:
            _total[(self.path(), self.marks[-1][1])] = _total.pop('moi')
        return result

    def _plan_build(self, args):
        items = [_item(item, i + 1) for i, item in enumerate(_list(args.get('mon'), 'mon'))]
        count = sum(len(item['o']) for item in items)
        if count > MAX_ITEMS:
            raise Bad('Có %d món, mỗi lần dựng tối đa %d. Chia nhỏ ra.' % (count, MAX_ITEMS))
        job, group = str(args.get('viec') or 'dựng khối')[:60], str(args.get('nhom') or '').strip()
        detail = '\n'.join(['Dựng %d khối: %s' % (count, job)] + ['%s: %s, %d chỗ' % (
            i['ten'], 'lưới %d đỉnh, %d mặt' % (len(i['dinh']), len(i['mat'])) if 'dinh' in i else ' x '.join(_short(v) for v in i['co']) + ' mm', len(i['o'])) for i in items])
        return Plan(run=lambda: self._hold(job, lambda: self._build(items, group)), kinds=[risk.DRAW], detail=detail)

    def _build(self, items, group):
        k, made, notes = self.unit(), [], []
        for item in items:
            first = None
            for corner in item['o']:
                size = item.get('co')
                # Gốc của Box là tâm mặt đáy
                place = self._point([corner[0] + size[0] / 2.0, corner[1] + size[1] / 2.0, corner[2]] if size else corner)
                if first is None and not size:
                    node = first = self._mesh(item)
                    node.pos = place
                elif first is None:
                    node = first = rt.Box(width=size[0] * k, length=size[1] * k, height=size[2] * k, pos=place)
                else:
                    node = rt.instance(first)
                    node.pos = place
                node.name = item['ten'] if len(item['o']) == 1 else str(rt.uniqueName(item['ten'] + '_'))
                self._dress(node, item, notes)
                made.append(node)
        lines = ['Đã dựng %d khối.' % len(made)] + [self._line(n) for n in made[:PAGE_ITEMS]]
        if group:
            head = rt.group(rt.Array(*made), name=group)
            lines.append('Gom vào nhóm %s (id %d).' % (head.name, handle(head)))
        return text('\n'.join(lines + _once(notes)))

    def _mesh(self, item):
        """Editable Poly từ danh sách đỉnh, mặt. Dựng gọn trong một lệnh, vì gọi từng đỉnh từ Python thì chậm."""
        k = self.unit()
        points = ', '.join('[%s]' % ', '.join('%.10g' % (v * k) for v in p) for p in item['dinh'])
        faces = ', '.join('#(%s)' % ', '.join(str(i) for i in face) for face in item['mat'])
        said = str(rt.execute('''(local m = convertToPoly (Editable_Mesh()), hong = #()
for p in #(%s) do polyop.createVert m p
local mat = #(%s)
for i = 1 to mat.count do (local f = undefined; try (f = polyop.createPolygon m mat[i]) catch (); if f == undefined or f == 0 do append hong i)
update m
if hong.count > 0 then (local loi = hong as string; delete m; "HONG " + loi) else (m.inode.handle as string))''' % (points, faces)))
        if not said.isdigit():
            raise Bad('%s: 3ds Max không dựng được mặt số %s. Xem lại thứ tự đỉnh, và mỗi cạnh chỉ thuộc tối đa hai mặt.' % (item['ten'], ', '.join(re.findall(r'\d+', said)[:20]) or '?'))
        return rt.maxOps.getNodeByHandle(int(said))

    def _dress(self, node, item, notes):
        """Lớp chưa có thì tạo; vật liệu chỉ lấy loại đang có trong cảnh, không tự đặt ra."""
        layer = str(item.get('lop') or '').strip()
        if layer:
            found = rt.LayerManager.getLayerFromName(layer)
            if found is None or str(found) == 'undefined':
                found = rt.LayerManager.newLayerFromName(layer)
                notes.append('Đã tạo lớp %s.' % layer)
            found.addNode(node)
        wanted = str(item.get('vat_lieu') or '').strip()
        if wanted:
            material = next((m for m in rt.sceneMaterials if str(m.name).lower() == wanted.lower()), None)
            if material is None:
                notes.append('Trong cảnh chưa có vật liệu %s nên chưa gán.' % wanted)
            else:
                node.material = material

    def _plan_modify(self, args):
        steps = [self._step(step, i + 1) for i, step in enumerate(_list(args.get('viec'), 'viec'))]
        detail = '\n'.join('%s: %s%s' % (WORDS[s['lam']], ', '.join(str(n.name) for n in s['mon'][:10]), _more(len(s['mon']) - 10)) for s in steps)
        work = (lambda: _light(lambda: self._modify(steps))) if any(s['lam'] == 'modifier' for s in steps) else (lambda: self._modify(steps))
        return Plan(run=lambda: self._hold('sửa món', work), kinds=[risk.DRAW], detail=detail)

    @staticmethod
    def _found(ids, where):
        nodes = [rt.maxOps.getNodeByHandle(i) for i in ids]
        lost = [str(i) for i, n in zip(ids, nodes) if n is None or not rt.isValidNode(n)]
        if lost:
            raise Bad('%s: không có món id %s. Gọi scene_info lấy lại id.' % (where, ', '.join(lost)))
        return nodes

    def _step(self, step, number):
        if not isinstance(step, dict) or step.get('lam') not in WAYS:
            raise Bad('Việc %d: lam phải là một trong %s.' % (number, ', '.join(WAYS)))
        ids = [_whole(i, -1) for i in _list(step.get('id'), 'id của việc %d' % number)]
        nodes = self._found(ids, 'Việc %d' % number)
        ready = dict(step, mon=nodes)
        if step['lam'] in ('dich', 'nhan_ban'):
            ready['dich'] = _three(step.get('dich'), 'Việc %d: dich' % number)
            ready['so'] = _whole(step.get('so'), 1)
            if step['lam'] == 'nhan_ban' and not 1 <= ready['so'] * len(nodes) <= MAX_ITEMS:
                raise Bad('Việc %d: so phải từ 1, cả lần tối đa %d món.' % (number, MAX_ITEMS))
        if step['lam'] == 'xoay':
            ready['goc'] = _number(step.get('goc'), 'Việc %d: goc' % number)
            if step.get('truc', 'z') not in ('x', 'y', 'z'):
                raise Bad('Việc %d: truc phải là x, y hoặc z.' % number)
            ready['quanh'] = _three(step['quanh'], 'Việc %d: quanh' % number) if step.get('quanh') is not None else None
        if step['lam'] == 'gan' and not any(step.get(key) for key in ('ten', 'lop', 'vat_lieu')):
            raise Bad('Việc %d: gan cần ten, lop hoặc vat_lieu.' % number)
        if step['lam'] in ('modifier', 'bo_modifier'):
            ready['modifier'] = _modifier(step.get('modifier'), 'Việc %d' % number, step['lam'] == 'modifier')
            ready['thong_so'] = step.get('thong_so') or {}
            if not isinstance(ready['thong_so'], dict):
                raise Bad('Việc %d: thong_so phải là bảng {"tên": giá trị}.' % number)
        return ready

    def _modify(self, steps):
        notes, touched = [], []
        for step in steps:
            for node in step['mon']:
                if not rt.isValidNode(node):
                    raise Bad('Có món đã bị xoá ở việc trước trong cùng danh sách.')
                touched += getattr(self, '_do_' + step['lam'])(node, step, notes)
        alive = [n for n in touched if rt.isValidNode(n)]
        lines = ['Đã làm xong %d việc.' % len(steps)] + [self._line(n) for n in alive[:PAGE_ITEMS]]
        return text('\n'.join(lines + _once(notes)))

    def _do_dich(self, node, step, _notes):
        rt.move(node, self._point(step['dich']))
        return [node]

    def _do_xoay(self, node, step, _notes):
        axis = [1.0 if step.get('truc', 'z') == a else 0.0 for a in 'xyz']
        k = self.unit()
        low, high = _xyz(node.min), _xyz(node.max)
        around = [v * k for v in step['quanh']] if step['quanh'] else [(a + b) / 2 for a, b in zip(low, high)]
        place = _turn([p - c for p, c in zip(_xyz(node.pos), around)], axis.index(1.0), math.radians(step['goc']))
        rt.rotate(node, rt.angleaxis(step['goc'], rt.Point3(*axis)))
        node.pos = rt.Point3(*[p + c for p, c in zip(place, around)])
        return [node]

    def _do_gan(self, node, step, notes):
        if step.get('ten'):
            node.name = str(step['ten'])[:80] if len(step['mon']) == 1 else str(rt.uniqueName(str(step['ten'])[:80] + '_'))
        for part in _whole_group(node):
            self._dress(part, step, notes)
        return [node]

    def _do_nhan_ban(self, node, step, _notes):
        if rt.isGroupHead(node):
            raise Bad('%s là nhóm: nhân bản nhóm thì dùng run_maxscript với maxOps.cloneNodes.' % node.name)
        made = []
        for i in range(step['so']):
            copy = (rt.instance if step.get('lien_ket') else rt.copy)(node)
            rt.move(copy, self._point([v * (i + 1) for v in step['dich']]))
            copy.name = str(rt.uniqueName(str(node.name) + '_'))
            node.layer.addNode(copy)
            made.append(copy)
        return made

    @staticmethod
    def _do_an(node, _step, _notes):
        for part in _whole_group(node):
            rt.hide(part)
        return [node]

    @staticmethod
    def _do_hien(node, _step, _notes):
        for part in _whole_group(node):
            rt.unhide(part)
        return [node]

    @staticmethod
    def _do_xoa(node, _step, _notes):
        for part in _whole_group(node):
            rt.delete(part)
        return []

    def _do_modifier(self, node, step, notes):
        """Món đã có modifier loại đó thì sửa, chưa có thì thêm lên trên cùng."""
        name = step['modifier']
        found = self._stacked(node, name)
        if found is None:
            rt.addModifier(node, getattr(rt, name)())
            found = self._stacked(node, name)
        if found is None:
            raise Bad('%s không nhận modifier %s.' % (node.name, name))
        for key, value in step['thong_so'].items():
            if not rt.isProperty(found, key):
                raise Bad('%s không có thông số %s. Có: %s.' % (name, key, ', '.join(str(p).lstrip('#') for p in rt.getPropNames(found))))
            rt.setProperty(found, key, self._value(value))
        if step['thong_so']:
            notes.append('%s: %s' % (name, ', '.join('%s = %s' % (key, rt.getProperty(found, key)) for key in step['thong_so'])))
        return [node]

    def _do_bo_modifier(self, node, step, _notes):
        found = self._stacked(node, step['modifier'])
        if found is None:
            raise Bad('%s không có modifier %s.' % (node.name, step['modifier']))
        rt.deleteModifier(node, found)
        return [node]

    @staticmethod
    def _stacked(node, name):
        return next((m for m in list(node.modifiers) if name.lower() in (str(m.name).lower().replace(' ', ''), str(rt.classOf(m)).lower())), None)

    def _value(self, value):
        """"20mm" là số đo, đổi sang đơn vị của cảnh; "#ten" là tên lựa chọn của MAXScript."""
        said = str(value).strip()
        length = re.match(r'^(-?\d+(?:\.\d+)?)\s*mm$', said)
        if length:
            return float(length.group(1)) * self.unit()
        if isinstance(value, str) and re.match(r'^#\w+$', said):
            return rt.Name(said[1:])
        return value

    # ---- MAXScript

    def _plan_run_maxscript(self, args):
        code, file, free = str(args.get('code') or ''), str(args.get('tep') or '').strip(), args.get('vuot_nguong') is True
        source = _script(file) if file else ''
        if not code.strip() and not file:
            raise Bad('Chưa có code.')
        # Tệp mã hoá thì không soi được, nên coi như lệnh chưa rõ
        whole = '%s\n%s' % (source or '', code) if file else code
        if re.search(r'vgd_?(?:3ds)?max_?mcp|VGD_Mcp|vgdCanh', whole, re.I):
            raise Bad('Lệnh không được đụng vào phần của VGD 3dsMax MCP.')
        if risk.writes_undo(code):
            raise Bad('Bỏ undo trong code: mỗi lần gọi đã là một bước hoàn tác, lỗi thì tự huỷ.')
        kinds = risk.kinds(whole) + ([risk.UNKNOWN] if source is None else [])
        gone, over = _paths(args.get('xoa')), _paths(args.get('ghi_de'))
        files = list(dict.fromkeys(gone + over + (risk.paths(whole) if set(kinds) & set(risk.FILES) else [])))
        if set(kinds) & set(risk.FILES) and not gone + over:
            raise Bad('Lệnh có chỗ ghi, lưu hoặc xoá file. Khai đường dẫn đầy đủ trong ghi_de hoặc xoa rồi gọi lại.')
        if any(os.path.exists(f) for f in over):
            kinds.append(risk.OVERWRITE)
        if free:
            kinds.append(risk.HEAVY)

        def work():
            return self._paged(chay.run(code, file, _list_or_none(args.get('tham_so')), chay.SECONDS_HEAVY if free else chay.SECONDS))

        if not kinds and risk.reads_only(whole):
            return Plan(run=work)
        # Lưu, mở file, hoàn tác không được nằm trong một bước Undo; script tự mở bước Undo của nó cũng vậy
        outside = bool(set(kinds) & {risk.SAVE, risk.SCENE, risk.LOAD}) or (bool(file) and (source is None or risk.writes_undo(source)))
        # Mở file khác thì số mặt khác đi là đương nhiên
        watched = work if free or risk.SCENE in kinds else lambda: _light(work, not outside)
        run = watched if outside else (lambda: self._hold('MAXScript', watched))
        detail = code if not file else 'Tệp: %s\n%s\n%s' % (file, source[:DETAIL] if source is not None else '(tệp mã hoá, không đọc được bên trong)', code)
        return Plan(run=run, kinds=kinds or [risk.DRAW], files=files, detail=detail, gone=gone, over=over,
                    clear=source is not None and risk.clear(whole, gone + over, self.path()), only_files=risk.only_files(whole),
                    vague=risk.vague(whole), named=risk.named(whole), waits=risk.waits(whole),
                    stamp=hashlib.md5((source or '').encode('utf-8', 'replace')).hexdigest() if file else '')

    # ---- lệnh đã cài thêm (macroscript)

    def _plan_macro(self, args):
        lines = _macros()
        if args.get('chay') is None:
            return Plan(run=lambda: text(self._macro_list(lines, str(args.get('tim') or '').strip().lower())))
        number = _whole(args['chay'], -1)
        line = lines.get(number)
        if line is None:
            raise Bad('Không có lệnh số %s. Gọi macro với tim để lấy số.' % args['chay'])
        return Plan(run=lambda: self._macro(number, line), kinds=[risk.UNKNOWN], detail='Chạy lệnh đã cài: %s' % _macro_name(line))

    def _macro_list(self, lines, wanted):
        found = [(number, line) for number, line in sorted(lines.items()) if all(word in line.lower() for word in wanted.split())]
        head = ['Lần chạy gần nhất: %s' % self.macro] if self.macro else []
        if not wanted:
            groups = {}
            for line in lines.values():
                name = (_quoted(line) + ['', ''])[1]
                groups[name] = groups.get(name, 0) + 1
            return '\n'.join(head + ['Có %d lệnh đã cài. Nhóm: %s' % (len(lines), ', '.join('%s (%d)' % row for row in sorted(groups.items()) if row[0])), 'Gọi lại với tim để lấy số của lệnh.'])
        return '\n'.join(head + ['%d lệnh khớp:' % len(found)] + ['%d: %s' % (number, _macro_name(line)) for number, line in found[:MACROS]] + (['và %d nữa, tìm hẹp hơn.' % (len(found) - MACROS)] if len(found) > MACROS else []))

    def _macro(self, number, line):
        """Trả lời trước rồi mới chạy: lệnh mở hộp thoại thì đứng ở đó, mà bot vẫn phải xem và bấm được hộp thoại đó."""
        name = _macro_name(line)

        def go():
            self.macro = '%s, đang chạy hoặc đang chờ bấm trong hộp thoại' % name
            try:
                rt.macros.run(number)
                self.macro = '%s, đã xong' % name
            except RuntimeError as error:
                self.macro = '%s, lỗi: %s' % (name, str(error).strip()[:600])

        self.macro = '%s, sắp chạy' % name
        self.later(go)
        return text('Đang chạy %s. Chờ một chút rồi xem lại: scene_info, screenshot, hoặc macro không tham số để biết đã xong hay lỗi. Lệnh này không lùi được bằng undo_last.' % name)

    # ---- hoàn tác, sao lưu, chụp

    def _plan_undo_last(self, args):
        """so: số lần sửa liền nhau cần lùi, khung VGD AI Chat dùng cho nút Hoàn tác cả lượt."""
        if not self.marks:
            raise Bad('Chưa có lần sửa nào của mình để lùi.')
        self._still_last()
        times = _whole(args.get('so'), 1)
        if not 1 <= times <= self._in_a_row():
            raise Bad('Giữa các lần sửa đó có thao tác khác xen vào nên không tự lùi %d lần. Nhờ người dùng bấm Ctrl+Z.' % times)
        return Plan(run=lambda: self._undo(times), kinds=[risk.DRAW], detail='Lùi lần sửa gần nhất của Claude.')

    def _in_a_row(self):
        """Số lần sửa gần nhất đứng liền nhau, không có thao tác khác xen giữa."""
        count = 1
        while count < len(self.marks) and self.marks[-count][0] == self.marks[-count - 1][1]:
            count += 1
        return count

    def _still_last(self):
        if int(rt.theHold.GetGlobalPutCount()) != self.marks[-1][1]:
            raise Bad('Sau lần sửa đó đã có thao tác khác trong 3ds Max (người dùng sửa, hoặc bấm chọn món), nên không tự lùi. '
                      'Sửa tiếp cho đúng, hoặc nhờ người dùng bấm Ctrl+Z.')

    def _undo(self, times):
        self._still_last()  # người dùng có thể đã sửa trong lúc chờ bấm
        for _ in range(times):
            rt.execute('max undo')
        del self.marks[-times:]
        # Chỗ vừa lùi về chính là ngay sau lần sửa trước đó, nên tính lại số của mốc đó theo bây giờ
        if self.marks:
            self.marks[-1] = (self.marks[-1][0], int(rt.theHold.GetGlobalPutCount()))
        return text('Đã lùi %s. Gọi scene_info xem lại cảnh.' % ('lần sửa gần nhất' if times == 1 else '%d lần sửa' % times))

    def backup(self):
        """Chép một bản .max trước khi sửa, không đổi file đang mở. Trả về lời báo cho người dùng."""
        if not len(list(rt.objects)):
            return ''
        path = self.path()
        base = re.sub(r'[<>:"/\\|?*]', '_', os.path.splitext(os.path.basename(path))[0])[:60] or 'Canh_chua_luu'
        mark = hashlib.md5(path.lower().encode('utf-8')).hexdigest()[:6]
        folder = os.path.join(store.root(), 'sao_luu', '%s_%s' % (base, mark))
        target = os.path.join(folder, '%s_%s.max' % (base, time.strftime('%y%m%d_%H%M%S')))
        try:
            os.makedirs(folder, exist_ok=True)
            saved = rt.saveMaxFile(target, clearNeedSaveFlag=False, useNewFile=False, quiet=True)
        except (OSError, RuntimeError):
            saved = False
        return 'Đã sao lưu cảnh trước khi sửa: %s' % os.path.basename(target) if saved else 'Chưa sao lưu được cảnh trước khi sửa. Ctrl+Z vẫn dùng được.'

    def _plan_screenshot(self, args):
        if args.get('goc') and args['goc'] not in VIEWS:
            raise Bad('goc phải là một trong %s.' % ', '.join(VIEWS))
        camera = None
        if args.get('camera'):
            camera = next((c for c in rt.cameras if str(c.name).lower() == str(args['camera']).lower()), None)
            if camera is None:
                raise Bad('Không có camera tên %s.' % args['camera'])
        width = min(max(_whole(args.get('rong'), SHOT_WIDTH), SHOT_RANGE[0]), SHOT_RANGE[1])
        kind = args.get('anh') or 'khung_nhin'
        if kind == 'vfb':
            return Plan(run=_last_render)
        if kind == 'render':
            return Plan(run=lambda: _render(camera, width), kinds=[risk.HEAVY], detail='Render thử một ảnh rộng %d px, trả ảnh cho bot, không ghi ra file.' % width)
        if args.get('luoi') and args['luoi'] not in SHADED:
            raise Bad('luoi phải là canh hoặc day.')
        nodes = self._found([_whole(i, -1) for i in _list(args['mon'], 'mon')], 'Chưa chụp') if args.get('mon') else []
        return Plan(run=lambda: self._shoot(camera, args.get('goc'), width, nodes, args.get('luoi')))

    def _shoot(self, camera, view, width, nodes=(), shaded=None):
        """Đổi góc nhìn, kiểu hiện để chụp thì chụp xong trả lại như cũ. Chỉ đụng khung nhìn đang mở, không đụng các khung khác."""
        port = rt.viewport
        moved = camera is not None or bool(view) or bool(nodes)
        old = (port.getType(), port.getTM(), port.getCamera())
        flat = _seen_area() if moved else None
        # So màu với màn hình trước khi đổi góc nhìn: đổi xong màn hình có thể chưa kịp vẽ lại
        way = _way()
        level = (port.GetRenderLevel(), port.GetShowEdgeFaces()) if shaded else None
        try:
            if camera is not None:
                port.setCamera(camera)
            elif view:
                port.setType(rt.Name(VIEWS[view]))
            elif nodes and _there(old[2]):  # phóng tới món thì không được kéo camera của người dùng đi
                port.setType(rt.Name('view_persp_user'))
            if camera is None and (view or nodes):
                box = _bounds(nodes)
                if box:
                    port.ZoomToBounds(False, *box)
            if shaded:
                port.SetRenderLevel(rt.Name('smoothhighlights' if shaded == 'canh' else 'wireframe'))
                port.SetShowEdgeFaces(shaded == 'canh')
            rt.completeRedraw()
            data = _picture(width, way)
        finally:
            if level:
                port.SetRenderLevel(level[0])
                port.SetShowEdgeFaces(level[1])
            if moved:
                if _there(old[2]):
                    port.setCamera(old[2])
                else:
                    port.setType(old[0])
                    port.setTM(old[1])
                    if flat:
                        port.ZoomToBounds(False, *flat)
            if moved or level:
                rt.completeRedraw()
        return _image(data)


def _image(data):
    return {'content': [{'type': 'image', 'data': data, 'mimeType': 'image/png'}], 'isError': False}


WORDS = {'dich': 'Dời', 'xoay': 'Xoay', 'gan': 'Đổi tên, lớp, vật liệu', 'nhan_ban': 'Nhân bản', 'an': 'Ẩn', 'hien': 'Hiện', 'xoa': 'Xoá món',
         'modifier': 'Thêm hoặc sửa modifier', 'bo_modifier': 'Bỏ modifier'}


# Các cách chụp thử lần lượt tới khi màu giống màn hình: gammaCorrect lúc chụp, gamma lúc ghi (None: để 3ds Max tự tính)
SHOTS = ((False, None), (False, 1.0), (True, None), (True, 1.0), (False, 2.2), (False, 1 / 2.2))
SHOT_KEY = 'anh_khung_nhin'


def _dib(corrected, gamma):
    """Ảnh khung nhìn đang mở, không có phần trong suốt."""
    from .qt import QtGui
    file = os.path.join(tempfile.gettempdir(), 'vgd_max_%d.png' % os.getpid())
    try:
        shot = rt.viewport.getViewportDib(gammaCorrect=corrected)
        shot.filename = file
        if gamma is None:
            rt.save(shot)
        else:
            rt.save(shot, gamma=gamma)
        rt.close(shot)
        return QtGui.QImage(file).convertToFormat(QtGui.QImage.Format_RGB32)
    finally:
        if os.path.exists(file):
            os.remove(file)


def _way():
    """(gammaCorrect, gamma lúc ghi, số mũ chỉnh lại) cho ảnh giống màn hình. Màn hình không so được (thu nhỏ, bị che, đang khoá) thì dùng cách của lần trước."""
    kept = store.settings().get(SHOT_KEY)
    last = (kept[0], kept[1], kept[2]) if isinstance(kept, list) and len(kept) == 3 else (False, None, 1.0)
    try:
        # pymxs có thể trả số cửa sổ kiểu "1234P" của MAXScript
        real = true_color.screen(int(re.sub(r'\D', '', str(rt.viewport.getHWnd())) or 0))
    except (OSError, RuntimeError, AttributeError):
        real = None
    if real is None:
        return last
    best, missed = None, 0
    for corrected, gamma in [last[:2]] + [shot for shot in SHOTS if shot != last[:2]]:
        try:
            image = _dib(corrected, gamma)
            found = None if image.isNull() else true_color.power(image, real)
        except RuntimeError:  # bản 3ds Max này không chịu cách chụp đó
            found = None
        if found is None:
            missed += 1
            if missed == 2 and best is None:  # khung nhìn đang bị che, thử nữa cũng vậy
                break
            continue
        if best is None or abs(math.log(found)) < abs(math.log(best[2])):
            best = (corrected, gamma, 1.0 if true_color.same(found) else found)
        # Đúng màu rồi, hoặc lần trước đã thử hết mà vẫn phải chỉnh đúng chừng này
        if best[2] == 1.0 or (kept and (corrected, gamma) == last[:2] and true_color.same(found / last[2])):
            break
    if best is None:
        return last
    if best[:2] != last[:2] or not kept or not true_color.same(best[2] / last[2]):
        try:
            store.save({SHOT_KEY: list(best)})
        except OSError:  # không ghi được thì lần sau dò lại
            pass
    return best


def _picture(width, way=None):
    corrected, gamma, found = way or _way()
    image = _dib(corrected, gamma)
    if image.isNull():
        raise RuntimeError('Không chụp được khung nhìn. Mở cửa sổ 3ds Max lên rồi thử lại.')
    if found != 1.0:
        image = true_color.bend(image, found)
    return _png(image, width)


def _png(image, width):
    from .qt import QtCore
    if image.width() > width:
        image = image.scaledToWidth(width, QtCore.Qt.SmoothTransformation)
    store_in = QtCore.QBuffer()
    store_in.open(QtCore.QIODevice.WriteOnly)
    image.save(store_in, 'PNG')
    return base64.b64encode(true_color.plain(bytes(store_in.data()))).decode('ascii')


def year():
    """3ds Max 2022 là 24000."""
    return 1998 + int(rt.maxVersion()[0]) // 1000


def handle(node):
    """Số mà maxOps.getNodeByHandle tra ngược được. getHandleByAnim là một dãy số khác."""
    return int(node.inode.handle)


def _later(work):
    from .qt import QtCore
    QtCore.QTimer.singleShot(300, work)


def _there(value):
    return value is not None and str(value) != 'undefined'


def _weight(node):
    """(số mặt tam giác, số đỉnh) sau mọi modifier; None là món không có lưới."""
    try:
        found = rt.GetTriMeshFaceCount(node)
        return (int(found[0]), int(found[1])) if int(found[0]) else None
    except (RuntimeError, TypeError, IndexError):
        return None


def _weigh(most=1500):
    """{id: (tên, mặt, đỉnh)} của cả cảnh, và đếm hết chưa. Đếm trong MAXScript cho lẹ, tối đa most phần nghìn giây."""
    said = str(rt.execute('''(local ra = stringStream "", dau = timeStamp(), het = true
for o in geometry while het do (
    try (local c = GetTriMeshFaceCount o; if c[1] > 0 do format "%%|%%|%%|%%\\n" o.inode.handle c[1] c[2] o.name to:ra) catch ()
    if abs (timeStamp() - dau) > %d do het = false)
format "HET %%" het to:ra
ra as string)''' % most))
    found = {}
    for row in said.splitlines():
        parts = row.split('|', 3)
        if len(parts) == 4 and parts[0].isdigit():
            found[int(parts[0])] = (parts[3], int(parts[1]), int(parts[2]))
    return found, 'HET false' not in said


# Số mặt đếm được sau lần sửa gần nhất, {(file, số lần cảnh được ghi hoàn tác): số mặt}: chưa ai đụng vào cảnh thì lần sau khỏi đếm lại
_total = {}


def _faces():
    found, whole = _weigh(800)
    return sum(row[1] for row in found.values()) if whole else None


def _light(work, held=True):
    """Chạy việc rồi đếm lại: cảnh nặng thêm quá mức thì báo lỗi để cả lần sửa bị huỷ. Không nằm trong bước hoàn tác thì chỉ cảnh báo."""
    now = (Tools.path(), int(rt.theHold.GetGlobalPutCount()))
    before = _total.pop(now, None) or _faces()
    result = work()
    after = _faces() if before is not None else None
    if after is None:  # cảnh quá lớn, đếm không kịp
        return result
    _total.clear()
    more = after - before
    if more <= MOST_FACES:
        if held:
            _total['moi'] = after
        return result
    said = 'Lệnh làm cảnh nặng thêm %s mặt tam giác, quá mức %s.' % (_many(more), _many(MOST_FACES))
    if held:
        raise RuntimeError(said + ' Giảm bớt (ít lặp hơn, dùng instance, proxy). Thật sự cần thì hỏi người dùng rồi chạy lại bằng run_maxscript, khai vuot_nguong.')
    result['content'][0]['text'] += '\nCẢNH BÁO: ' + said
    return result


def _bounds(nodes):
    """Hai góc bao các món; bỏ trống là mọi hình đang hiện, không tính đèn và camera vì có khi nằm rất xa."""
    if nodes:
        parts = [part for node in nodes for part in _whole_group(node)]
        parts = [p for p in parts if not rt.isGroupHead(p)] or parts
        low = [min(_xyz(p.min)[i] for p in parts) for i in range(3)]
        high = [max(_xyz(p.max)[i] for p in parts) for i in range(3)]
        return rt.Point3(*low), rt.Point3(*high)
    said = str(rt.execute('''(local a, b, dem = 0
for nhom in #(geometry, shapes, objects) while dem == 0 do for o in nhom where not o.isHiddenInVpt and classOf o != Targetobject do (
    local p = o.min, q = o.max
    if dem == 0 then (a = p; b = q) else (for i = 1 to 3 do (a[i] = amin a[i] p[i]; b[i] = amax b[i] q[i]))
    dem += 1)
if dem == 0 then "" else ((a as string) + (b as string)))'''))
    numbers = [float(n) for n in re.findall(r'-?\d+(?:\.\d+)?(?:e[-+]?\d+)?', said)]
    return (rt.Point3(*numbers[:3]), rt.Point3(*numbers[3:])) if len(numbers) == 6 else None


def _seen_area():
    """Khung nhìn thẳng góc không giữ mức phóng trong getTM, nên nhớ hai góc đang thấy để phóng lại. Phối cảnh, camera: None."""
    try:
        if rt.viewport.IsPerspView():
            return None
        size = rt.getViewSize()
        rays = [rt.mapScreenToWorldRay(rt.Point2(x, y)) for x, y in ((0, 0), (float(size.x), float(size.y)))]
        return rays[0].pos, rays[1].pos
    except (RuntimeError, AttributeError):
        return None


def _macros():
    """{số: nguyên dòng 3ds Max liệt kê}, gồm số, tên, nhóm, tệp."""
    said = str(rt.execute('(local ra = stringStream ""; macros.list to:ra; ra as string)'))
    found = {}
    for row in said.splitlines():
        number = re.match(r'\s*(\d+)\b', row)
        if number:
            found[int(number.group(1))] = row.strip()
    return found


def _quoted(line):
    return re.findall(r'"([^"]*)"', line)


def _macro_name(line):
    parts = _quoted(line)
    return '%s, nhóm %s (%s)' % (parts[0], parts[1], re.split(r'[\\/]', parts[3])[-1]) if len(parts) > 3 else line[:200]


def _script(path):
    """Chữ trong tệp script, None là tệp mã hoá."""
    if not os.path.isabs(path) or os.path.splitext(path)[1].lower() not in chay.KINDS:
        raise Bad('tep phải là đường dẫn đầy đủ của một tệp .ms, .mcr hoặc .mse.')
    if not os.path.isfile(path):
        raise Bad('Không có tệp %s.' % path)
    if os.path.getsize(path) > chay.BIGGEST:
        raise Bad('Tệp %s lớn quá, tối đa 2 MB.' % path)
    return chay.read(path)


def _modifier(name, where, adding):
    """Tên loại modifier như trong MAXScript: TurboSmooth, Edit_Poly, Shell."""
    name = str(name or '').strip().replace(' ', '') if not adding else str(name or '').strip().replace(' ', '_')
    if not re.match(r'^[A-Za-z]\w*$', name):
        raise Bad('%s: modifier phải là tên loại, ví dụ TurboSmooth, Shell, Edit_Poly.' % where)
    if not adding:
        return name
    kind = getattr(rt, name, None)
    if not _there(kind) or str(rt.superClassOf(kind)).lower() != 'modifier':
        raise Bad('%s: 3ds Max này không có modifier %s.' % (where, name))
    return name


# ---- render

def _render(camera, width):
    height = max(1, int(width * float(rt.renderHeight) / float(rt.renderWidth)))
    renderer, kept = rt.renderers.current, None
    if rt.isProperty(renderer, 'progressive_passLimit'):
        kept = int(rt.getProperty(renderer, 'progressive_passLimit'))
    limit = kept is not None and not 0 < kept <= PASSES
    extra = {'camera': camera} if camera is not None else {}
    if limit:
        rt.setProperty(renderer, 'progressive_passLimit', PASSES)
    try:
        shot = rt.render(outputwidth=width, outputheight=height, vfb=False, quiet=True, **extra)
    finally:
        if limit:
            rt.setProperty(renderer, 'progressive_passLimit', kept)
    if not _there(shot):
        raise RuntimeError('Render bị dừng giữa chừng nên không có ảnh.')
    return _image(_saved(shot, width))


def _last_render():
    """V-Ray, Corona có khung ảnh riêng; không có thì lấy ảnh của khung render thường. Bản render không có hàm đó thì bỏ qua."""
    shot = rt.execute('''(local anh
try (anh = vrayVFBGetChannelBitmap 1) catch ()
if classOf anh != BitMap do try (anh = CoronaRenderer.CoronaFp.getVfbContent 0 true true) catch ()
if classOf anh != BitMap do anh = getLastRenderedImage()
anh)''')
    if not _there(shot):
        raise RuntimeError('Chưa có ảnh render nào.')
    return _image(_saved(shot, SHOT_WIDTH))


def _saved(shot, width):
    from .qt import QtGui
    file = os.path.join(tempfile.gettempdir(), 'vgd_max_render_%d.png' % os.getpid())
    try:
        shot.filename = file
        rt.save(shot)
        image = QtGui.QImage(file).convertToFormat(QtGui.QImage.Format_RGB32)
    finally:
        if os.path.exists(file):
            os.remove(file)
    if image.isNull():
        raise RuntimeError('Không đọc được ảnh render.')
    return _png(image, width)


def _whole_group(node):
    """Đầu nhóm chỉ là một món rỗng; ẩn, xoá, đổi lớp thì phải làm cả các món bên trong."""
    parts = [node]
    if rt.isGroupHead(node):
        for child in list(node.children):
            parts += _whole_group(child)
    return parts


def _xyz(point):
    return [float(point.x), float(point.y), float(point.z)]


def _turn(p, axis, angle):
    a, b = [(1, 2), (2, 0), (0, 1)][axis]
    out = list(p)
    out[a] = p[a] * math.cos(angle) - p[b] * math.sin(angle)
    out[b] = p[a] * math.sin(angle) + p[b] * math.cos(angle)
    return out


def _short(value):
    shown = ('%.2f' % value).rstrip('0').rstrip('.')
    return '0' if shown in ('-0', '') else shown


def _many(value):
    return '{:,}'.format(value).replace(',', '.')


def _counts(table):
    rows = sorted(table.items(), key=lambda row: (-row[1], row[0]))
    return ', '.join('%s (%d)' % row for row in rows[:PAGE_ITEMS]) + _more(len(rows) - PAGE_ITEMS) or 'không có'


def _more(count):
    return ' và %d nữa' % count if count > 0 else ''


def _once(notes):
    return list(dict.fromkeys(notes))


def _list(value, name):
    if not isinstance(value, list) or not value:
        raise Bad('%s phải là danh sách, chưa có gì trong đó.' % name)
    return value


def _list_or_none(value):
    return value if isinstance(value, list) else []


def _paths(value):
    return [str(p) for p in value if str(p).strip()] if isinstance(value, list) else []


def _whole(value, default=0):
    try:
        return int(value)
    except (TypeError, ValueError, OverflowError):
        return default


def _number(value, name):
    try:
        number = float(value)
    except (TypeError, ValueError):
        number = float('nan')
    if isinstance(value, bool) or not math.isfinite(number):
        raise Bad('%s phải là số.' % name)
    return number


def _three(value, name):
    if not isinstance(value, list) or len(value) != 3:
        raise Bad('%s phải là [x, y, z] mm.' % name)
    numbers = [_number(v, name) for v in value]
    if any(abs(v) > PLACE for v in numbers):
        raise Bad('%s: số lớn quá, xem lại đơn vị mm.' % name)
    return numbers


def _item(item, number):
    if not isinstance(item, dict) or not str(item.get('ten') or '').strip():
        raise Bad('Món %d phải có ten, co, o.' % number)
    name = str(item['ten']).strip()[:80]
    places = item.get('o')
    if isinstance(places, list) and places and not isinstance(places[0], list):
        places = [places]
    if item.get('dinh') is not None:
        points = [_three(p, '%s: dinh' % name) for p in _list(item['dinh'], '%s: dinh' % name)]
        faces = _list(item.get('mat'), '%s: mat' % name)
        if len(points) + len(faces) > MESH_MOST:
            raise Bad('%s: lưới lớn quá, đỉnh và mặt cộng lại tối đa %d.' % (name, MESH_MOST))
        for number, face in enumerate(faces):
            if not isinstance(face, list) or len(face) < 3 or len(set(_whole(i, 0) for i in face)) != len(face) or any(not 1 <= _whole(i, 0) <= len(points) for i in face):
                raise Bad('%s: mặt %d phải là ít nhất 3 số đỉnh khác nhau, đánh số từ 1 tới %d.' % (name, number + 1, len(points)))
        item = {key: value for key, value in item.items() if key != 'co'}
        return dict(item, ten=name, dinh=points, mat=[[_whole(i) for i in face] for face in faces], o=[_three(p, '%s: o' % name) for p in places or [[0, 0, 0]]])
    size = _three(item.get('co'), '%s: co' % name)
    if any(not SIZE[0] <= v <= SIZE[1] for v in size):
        raise Bad('%s: mỗi cạnh trong co phải từ %s tới %s mm.' % (name, _short(SIZE[0]), _short(SIZE[1])))
    return dict(item, ten=name, co=size, o=[_three(p, '%s: o' % name) for p in _list(places, '%s: o' % name)])
