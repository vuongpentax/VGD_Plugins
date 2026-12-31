"""Các công cụ Claude dùng trong 3ds Max. Số đo ra vào đều là mm, đổi theo đơn vị hệ thống của cảnh."""
import base64
import hashlib
import math
import os
import re
import tempfile
import time

import pymxs

from . import mcp_tools, risk, store, true_color

rt = pymxs.runtime

PAGE_ITEMS = 40
PAGE_TEXT = 8000
MAX_ITEMS = 300
SIZE = (0.5, 1000000.0)
PLACE = 100000000.0
SHOT_WIDTH, SHOT_RANGE = 800, (200, 1600)
PER_MM = {'inches': 25.4, 'feet': 304.8, 'miles': 1609344.0, 'millimeters': 1.0, 'centimeters': 10.0, 'meters': 1000.0, 'kilometers': 1000000.0}
VIEWS = {'tren': 'view_top', 'truoc': 'view_front', 'sau': 'view_back', 'trai': 'view_left', 'phai': 'view_right', 'phoi_canh': 'view_persp_user'}
WAYS = ('dich', 'xoay', 'gan', 'nhan_ban', 'an', 'hien', 'xoa')


class Bad(Exception):
    """Dữ liệu đưa vào không dùng được; lời của lỗi nói rõ sai ở đâu."""


def text(value, error=False):
    return {'content': [{'type': 'text', 'text': str(value)}], 'isError': error}


class Plan(object):
    """kinds rỗng: chạy luôn. problem: lý do không làm. run: làm thật, trả về kết quả."""

    def __init__(self, run=None, kinds=(), files=(), detail='', problem=None, gone=(), over=(), clear=True, only_files=False, vague=False, named=()):
        self.run, self.kinds, self.files, self.detail, self.problem = run, list(kinds), list(files), detail, problem
        # Cho khung VGD AI Chat xét phép (ve.py): file khai xoá, khai ghi, có biết chắc đụng tới file nào không, có làm gì khác ngoài file không
        self.gone, self.over, self.clear, self.only_files = list(gone), list(over), clear, only_files
        # vague: có đường dẫn ghép hoặc nằm trong biến. named: mọi tên file viết thẳng trong lệnh
        self.vague, self.named = vague, list(named)


class Tools(object):
    LABELS = {'scene_info': 'Xem cảnh', 'build': 'Dựng khối', 'modify': 'Sửa món', 'run_maxscript': 'Chạy MAXScript',
              'screenshot': 'Chụp khung nhìn', 'undo_last': 'Hoàn tác'}

    def __init__(self):
        self.long_text = ''
        # Số lần cảnh được ghi hoàn tác, trước và sau mỗi lần Claude sửa. Lệch là có thao tác khác xen vào
        self.marks = []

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
                'Lớp: ' + _counts(layers), 'Loại: ' + _counts(classes),
                'Camera: ' + (', '.join(cameras[:PAGE_ITEMS]) or 'không có'),
                'Đang chọn: ' + (', '.join('%s (%d)' % (n.name, handle(n)) for n in list(rt.selection)[:PAGE_ITEMS]) or 'không có')]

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
        return result

    def _plan_build(self, args):
        items = [_item(item, i + 1) for i, item in enumerate(_list(args.get('mon'), 'mon'))]
        count = sum(len(item['o']) for item in items)
        if count > MAX_ITEMS:
            raise Bad('Có %d món, mỗi lần dựng tối đa %d. Chia nhỏ ra.' % (count, MAX_ITEMS))
        job, group = str(args.get('viec') or 'dựng khối')[:60], str(args.get('nhom') or '').strip()
        detail = '\n'.join(['Dựng %d khối: %s' % (count, job)] + ['%s: %s mm, %d chỗ' % (i['ten'], ' x '.join(_short(v) for v in i['co']), len(i['o'])) for i in items])
        return Plan(run=lambda: self._hold(job, lambda: self._build(items, group)), kinds=[risk.DRAW], detail=detail)

    def _build(self, items, group):
        k, made, notes = self.unit(), [], []
        for item in items:
            first = None
            for corner in item['o']:
                size = item['co']
                # Gốc của Box là tâm mặt đáy
                place = self._point([corner[0] + size[0] / 2.0, corner[1] + size[1] / 2.0, corner[2]])
                if first is None:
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
        return Plan(run=lambda: self._hold('sửa món', lambda: self._modify(steps)), kinds=[risk.DRAW], detail=detail)

    def _step(self, step, number):
        if not isinstance(step, dict) or step.get('lam') not in WAYS:
            raise Bad('Việc %d: lam phải là một trong %s.' % (number, ', '.join(WAYS)))
        ids = [_whole(i, -1) for i in _list(step.get('id'), 'id của việc %d' % number)]
        nodes = [rt.maxOps.getNodeByHandle(i) for i in ids]
        lost = [str(i) for i, n in zip(ids, nodes) if n is None or not rt.isValidNode(n)]
        if lost:
            raise Bad('Việc %d: không có món id %s. Gọi scene_info lấy lại id.' % (number, ', '.join(lost)))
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

    # ---- MAXScript

    def _plan_run_maxscript(self, args):
        code = str(args.get('code') or '')
        if not code.strip():
            raise Bad('Chưa có code.')
        if re.search(r'vgd_?(?:3ds)?max_?mcp|VGD_Mcp', code, re.I):
            raise Bad('Lệnh không được đụng vào phần của VGD 3dsMax MCP.')
        if risk.writes_undo(code):
            raise Bad('Bỏ undo trong code: mỗi lần gọi đã là một bước hoàn tác, lỗi thì tự huỷ.')
        kinds = risk.kinds(code)
        gone, over = _paths(args.get('xoa')), _paths(args.get('ghi_de'))
        files = list(dict.fromkeys(gone + over + (risk.paths(code) if set(kinds) & set(risk.FILES) else [])))
        if set(kinds) & set(risk.FILES) and not gone + over:
            raise Bad('Lệnh có chỗ ghi, lưu hoặc xoá file. Khai đường dẫn đầy đủ trong ghi_de hoặc xoa rồi gọi lại.')
        if any(os.path.exists(f) for f in over):
            kinds.append(risk.OVERWRITE)
        if not kinds and risk.reads_only(code):
            return Plan(run=lambda: self._paged(self._execute(code)))
        # Lưu, mở file, hoàn tác không được nằm trong một bước Undo
        outside = set(kinds) & {risk.SAVE, risk.SCENE, risk.LOAD}
        run = (lambda: self._paged(self._execute(code))) if outside else (lambda: self._hold('MAXScript', lambda: self._paged(self._execute(code))))
        return Plan(run=run, kinds=kinds or [risk.DRAW], files=files, detail=code, gone=gone, over=over,
                    clear=risk.clear(code, gone + over, self.path()), only_files=risk.only_files(code),
                    vague=risk.vague(code), named=risk.named(code))

    @staticmethod
    def _execute(code):
        try:
            result = rt.execute('(local vgdKetQua = (\n%s\n)\nwith printAllElements on (vgdKetQua as string))' % code)
        except RuntimeError as error:
            raise RuntimeError('MAXScript báo lỗi: %s' % str(error).strip())
        return 'Kết quả: %s' % result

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
        return Plan(run=lambda: self._shoot(camera, args.get('goc'), width))

    def _shoot(self, camera, view, width):
        """Đổi góc nhìn để chụp thì chụp xong trả lại như cũ."""
        old = (rt.viewport.getType(), rt.viewport.getTM(), rt.viewport.getCamera())
        # So màu với màn hình trước khi đổi góc nhìn: đổi xong màn hình có thể chưa kịp vẽ lại
        way = _way()
        try:
            if camera is not None:
                rt.viewport.setCamera(camera)
            elif view:
                rt.viewport.setType(rt.Name(VIEWS[view]))
                rt.execute('max zoomext')
            rt.completeRedraw()
            data = _picture(width, way)
        finally:
            if camera is not None or view:
                if old[2] is not None and str(old[2]) != 'undefined':
                    rt.viewport.setCamera(old[2])
                else:
                    rt.viewport.setType(old[0])
                    rt.viewport.setTM(old[1])
                rt.completeRedraw()
        return {'content': [{'type': 'image', 'data': data, 'mimeType': 'image/png'}], 'isError': False}


WORDS = {'dich': 'Dời', 'xoay': 'Xoay', 'gan': 'Đổi tên, lớp, vật liệu', 'nhan_ban': 'Nhân bản', 'an': 'Ẩn', 'hien': 'Hiện', 'xoa': 'Xoá món'}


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
    from .qt import QtCore
    corrected, gamma, found = way or _way()
    image = _dib(corrected, gamma)
    if image.isNull():
        raise RuntimeError('Không chụp được khung nhìn. Mở cửa sổ 3ds Max lên rồi thử lại.')
    if found != 1.0:
        image = true_color.bend(image, found)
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
    return int(rt.getHandleByAnim(node))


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
    size = _three(item.get('co'), '%s: co' % name)
    if any(not SIZE[0] <= v <= SIZE[1] for v in size):
        raise Bad('%s: mỗi cạnh trong co phải từ %s tới %s mm.' % (name, _short(SIZE[0]), _short(SIZE[1])))
    places = item.get('o')
    if isinstance(places, list) and places and not isinstance(places[0], list):
        places = [places]
    return dict(item, ten=name, co=size, o=[_three(p, '%s: o' % name) for p in _list(places, '%s: o' % name)])
