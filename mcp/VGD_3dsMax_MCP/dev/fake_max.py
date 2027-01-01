"""3ds Max giả để chạy test ngoài 3ds Max: chỉ đủ các hàm pymxs mà phần nối gọi tới. Không thay được 3ds Max thật."""
import math
import os
import struct
import sys
import types
import zlib


class Point3(object):
    def __init__(self, x, y, z):
        self.x, self.y, self.z = float(x), float(y), float(z)


class Named(object):
    def __init__(self, name):
        self.name = name

    def __str__(self):
        return self.name


class Layer(Named):
    def __init__(self, scene, name):
        Named.__init__(self, name)
        self.scene = scene

    def addNode(self, node):
        self.scene.put()
        node.layer = self


class Node(object):
    """Khối hộp: pos là tâm mặt đáy như Box của 3ds Max."""

    def __init__(self, scene, kind, size=(0, 0, 0), pos=None, name=''):
        self.__dict__.update(scene=scene, kind=kind, size=size, pos=pos or Point3(0, 0, 0), name=name, layer=scene.layers[0], material=None,
                             parent=None, children=[], isHidden=False, angle=0.0, handle=scene.next_handle(), head=False, modifiers=[], faces=12)
        scene.put()
        scene.nodes.append(self)

    def __setattr__(self, key, value):
        self.scene.put()
        self.__dict__[key] = value

    def _box(self):
        a = math.radians(self.angle)
        w = abs(self.size[0] * math.cos(a)) + abs(self.size[1] * math.sin(a))
        l = abs(self.size[0] * math.sin(a)) + abs(self.size[1] * math.cos(a))
        return w, l

    @property
    def inode(self):
        return types.SimpleNamespace(handle=self.handle)

    @property
    def min(self):
        w, l = self._box()
        return Point3(self.pos.x - w / 2, self.pos.y - l / 2, self.pos.z)

    @property
    def max(self):
        w, l = self._box()
        return Point3(self.pos.x + w / 2, self.pos.y + l / 2, self.pos.z + self.size[2])


KEEP = ('kind', 'size', 'pos', 'name', 'layer', 'material', 'parent', 'isHidden', 'angle', 'faces')


class Hold(object):
    def __init__(self, scene):
        self.scene, self.before, self.puts, self.undo = scene, None, 0, []

    def _state(self):
        return list(self.scene.nodes), [dict({k: n.__dict__[k] for k in KEEP}, modifiers=list(n.modifiers)) for n in self.scene.nodes], list(self.scene.layers)

    def _back(self, state):
        self.scene.nodes[:] = state[0]
        for node, values in zip(*state[:2]):
            node.__dict__.update(values)
        self.scene.layers[:] = state[2]

    def Begin(self):
        assert self.before is None, 'theHold.Begin lồng nhau'
        self.before = self._state()

    def Accept(self, name):
        self.undo.append((name, self.before))
        self.before = None

    def Cancel(self):
        self._back(self.before)
        self.before = None

    def GetGlobalPutCount(self):
        return self.puts


# Khung nhìn giả: các dải màu đứng, mỗi dải rộng chừng này
BAND = 20
COLORS = [(0, 0, 0), (128, 128, 128), (217, 244, 255), (96, 96, 96), (225, 88, 199), (30, 30, 30), (174, 174, 174), (0, 200, 220), (60, 90, 40), (196, 196, 196), (109, 136, 147), (75, 75, 75)]


def bands(colors, wide=1000, tall=500, alpha=255):
    from vgd_max_mcp.qt import QtGui
    row = b''.join(bytes((*reversed(colors[x // BAND % len(colors)]), alpha)) for x in range(wide))
    data = row * tall
    return QtGui.QImage(data, wide, tall, wide * 4, QtGui.QImage.Format_ARGB32).copy()


class Scene(object):
    """Đóng vai pymxs.runtime."""

    def __init__(self):
        self.handles, self.theHold = 0, Hold(self)
        self.nodes, self.layers, self.selection, self.sceneMaterials = [], [], [], [Named('Gỗ óc chó')]
        self.layers.append(Layer(self, '0'))
        self.maxFilePath, self.maxFileName, self.dirty = '', '', False
        self.units = types.SimpleNamespace(SystemType='#inches', SystemScale=1.0)
        self.renderers = types.SimpleNamespace(current=Named('Scanline'))
        self.maxOps = types.SimpleNamespace(getNodeByHandle=lambda h: next((n for n in self.nodes if n.handle == h), None))
        self.LayerManager = type('Layers', (types.SimpleNamespace,), {'count': property(lambda _: len(self.layers))})(getLayer=lambda i: self.layers[i], getLayerFromName=lambda name: next((l for l in self.layers if l.name.lower() == name.lower()), None),
                                                  newLayerFromName=self._new_layer)
        self.level, self.zooms, self.logs, self.printed, self.ran = ['#smoothhighlights', False], [], [], '', []
        self.macros = types.SimpleNamespace(run=self.ran.append)
        self.macro_list = ''
        self.renderWidth, self.renderHeight = 1600, 800
        self.scripts, self.saved, self.view, self.view_log = [], [], ['#view_persp_user', 'tm cũ', None], []
        self.viewport = types.SimpleNamespace(getType=lambda: self.view[0], getTM=lambda: self.view[1], getCamera=lambda: self.view[2],
                                              setType=lambda v: self._view(0, str(v)), setTM=lambda v: self._view(1, v), setCamera=lambda c: self._view(2, c),
                                              getViewportDib=self._dib, getHWnd=lambda: '77P',
                                              GetRenderLevel=lambda: self.level[0], GetShowEdgeFaces=lambda: self.level[1], IsPerspView=lambda: 'persp' in self.view[0],
                                              SetRenderLevel=lambda v: self._shade(0, str(v)), SetShowEdgeFaces=lambda v: self._shade(1, v), ZoomToBounds=self._zoom)
        # Ảnh khung nhìn đi lệch những đâu, chỉnh theo từng máy muốn thử:
        # save_gamma: Preferences đặt cho lúc ghi ảnh. dib_steps: getViewportDib đã làm sáng sẵn mấy lần, gammaCorrect nói gì cũng vậy, getPixels cũng thấy y vậy.
        # deaf: save bỏ qua gamma. tag: gamma ghi kèm trong tệp PNG. alpha: độ đục của điểm ảnh
        self.save_gamma, self.dib_steps, self.deaf, self.tag, self.alpha = 1.0, 0, False, None, 255
        self.colors = COLORS
        self.on_execute = lambda code: 'OK'

    def _view(self, i, value):
        self.view[i] = value
        if i == 0:
            self.view[1], self.view[2] = 'tm mặc định', None
        self.view_log.append(value)

    def _shade(self, i, value):
        self.level[i] = value
        self.view_log.append(value)

    def _zoom(self, whole, low, high):
        assert whole is False, 'không được đụng các khung nhìn khác'
        self.zooms.append(((low.x, low.y, low.z), (high.x, high.y, high.z)))

    def put(self):
        self.theHold.puts += 1
        self.dirty = True

    def next_handle(self):
        self.handles += 1
        return self.handles

    def _new_layer(self, name):
        self.layers.append(Layer(self, name))
        return self.layers[-1]

    @property
    def objects(self):
        return list(self.nodes)

    @property
    def cameras(self):
        return [n for n in self.nodes if n.kind in ('Physical', 'Targetobject')]

    def Point3(self, x, y, z):
        return Point3(x, y, z)

    def Name(self, name):
        return '#' + name

    def Array(self, *items):
        return list(items)

    def angleaxis(self, angle, axis):
        return angle, axis

    def Box(self, width, length, height, pos):
        return Node(self, 'Box', (width, length, height), pos, self.uniqueName('Box'))

    def instance(self, node):
        return Node(self, node.kind, node.size, Point3(node.pos.x, node.pos.y, node.pos.z), self.uniqueName(node.name))

    copy = instance

    def uniqueName(self, base):
        names = {n.name for n in self.nodes}
        return next('%s%03d' % (base, i) for i in range(1, 9999) if '%s%03d' % (base, i) not in names)

    def group(self, nodes, name):
        head = Node(self, 'Dummy', (0, 0, 0), None, name)
        head.head = True
        for node in nodes:
            node.parent = head
            head.children.append(node)
        return head

    def isGroupHead(self, node):
        return node.head

    def isValidNode(self, node):
        return node in self.nodes

    def classOf(self, node):
        return node.kind if isinstance(node, (Node, self.Modifier)) else str(node)

    def superClassOf(self, node):
        if node in (self.TurboSmooth, self.Shell):
            return 'modifier'
        return {'Physical': 'camera', 'Dummy': 'helper'}.get(getattr(node, 'kind', ''), 'GeometryClass')

    # Như 3ds Max: số này là một dãy riêng, khác node.handle
    def getHandleByAnim(self, node):
        return node.handle + 1000

    # ---- modifier

    class Modifier(object):
        def __init__(self, kind, **values):
            self.__dict__.update(kind=kind, name=kind.replace('_', ' '), enabled=True, **values)

    def TurboSmooth(self):
        return self.Modifier('TurboSmooth', iterations=1)

    def Shell(self):
        return self.Modifier('Shell', outerAmount=1.0)

    def addModifier(self, node, modifier):
        self.put()
        node.modifiers.insert(0, modifier)

    def deleteModifier(self, node, modifier):
        self.put()
        node.modifiers.remove(modifier)

    def isProperty(self, thing, name):
        return name in getattr(thing, '__dict__', {}) and name not in ('kind', 'name', 'enabled')

    def getPropNames(self, thing):
        return ['#' + key for key in thing.__dict__ if self.isProperty(thing, key)]

    def getProperty(self, thing, name):
        return getattr(thing, name)

    def setProperty(self, thing, name, value):
        setattr(thing, name, value)

    def GetTriMeshFaceCount(self, node):
        if node.kind == 'Dummy':
            raise RuntimeError('không có lưới')
        return [node.faces * 4 ** sum(m.iterations for m in node.modifiers if m.kind == 'TurboSmooth'), 8]

    # ---- chữ in ra Listener

    def openLog(self, path, mode='w', outputOnly=False):
        assert outputOnly
        self.logs.append(path)

    def closeLog(self):
        with open(self.logs[-1], 'w', encoding='utf-8-sig') as f:
            f.write(self.printed)

    def move(self, node, by):
        node.pos = Point3(node.pos.x + by.x, node.pos.y + by.y, node.pos.z + by.z)

    def rotate(self, node, turn):
        if turn[1].z:
            node.angle += turn[0]

    def hide(self, node):
        node.isHidden = True

    def unhide(self, node):
        node.isHidden = False

    def delete(self, node):
        self.put()
        self.nodes.remove(node)

    # Khung nhìn từ trên xuống, 200 x 100 đơn vị, góc trên trái ở (0, 100)
    getViewSize = staticmethod(lambda: types.SimpleNamespace(x=1000.0, y=500.0))
    Point2 = staticmethod(lambda x, y: types.SimpleNamespace(x=float(x), y=float(y)))
    ray = staticmethod(lambda pos, way: types.SimpleNamespace(pos=pos, dir=way))

    def mapScreenToWorldRay(self, spot):
        return self.ray(Point3(spot.x / 5, 100 - spot.y / 5, 500), Point3(0, 0, -1))

    def intersectRayScene(self, ray):
        assert abs(ray.dir.z + 1) < 1e-9
        hit = [n for n in self.nodes if n.size[2] and n.min.x <= ray.pos.x <= n.max.x and n.min.y <= ray.pos.y <= n.max.y]
        return [[n, self.ray(Point3(ray.pos.x, ray.pos.y, n.max.z), ray.dir)] for n in hit]

    def isGroupMember(self, node):
        return node.parent is not None and node.parent.head

    def redrawViews(self):
        pass

    completeRedraw = redrawViews

    def getSaveRequired(self):
        return self.dirty

    def maxVersion(self):
        return [24000, 60, 0]

    def saveMaxFile(self, path, clearNeedSaveFlag=True, useNewFile=True, quiet=False):
        self.saved.append((path, clearNeedSaveFlag, useNewFile, quiet))
        with open(path, 'wb') as f:
            f.write(b'max')
        return True

    # Như 3ds Max: không nói gì thì getViewportDib chỉnh gamma 2.2, và save còn chỉnh theo Preferences
    @staticmethod
    def _bright(color, gamma):
        return tuple(int(round(255 * (value / 255.0) ** (1 / gamma))) for value in color)

    def _dib(self, gammaCorrect=True):
        colors = self.colors
        for _ in range(self.dib_steps + bool(gammaCorrect)):
            colors = [self._bright(color, 2.2) for color in colors]
        return types.SimpleNamespace(filename='', colors=colors)

    def getPixels(self, shot, start, count):
        return [types.SimpleNamespace(**dict(zip('rgb', shot.colors[int(x) // BAND % len(shot.colors)]))) for x in range(int(start.x), int(start.x) + count)]

    def save(self, shot, gamma=None):
        colors = [self._bright(color, self.save_gamma if self.deaf or not gamma else gamma) for color in shot.colors]
        assert bands(colors, alpha=self.alpha).save(shot.filename)
        if self.tag:
            with open(shot.filename, 'rb') as f:
                data = f.read()
            part = b'gAMA' + struct.pack('>L', int(self.tag * 100000))
            with open(shot.filename, 'wb') as f:
                f.write(data[:33] + struct.pack('>L', 4) + part + struct.pack('>L', zlib.crc32(part)) + data[33:])

    def close(self, _shot):
        pass

    def execute(self, code):
        self.scripts.append(code)
        if code == 'max undo':
            self.theHold._back(self.theHold.undo.pop()[1])
            self.put()
            return None
        if code.startswith('max '):
            raise RuntimeError('Compile error: Unrecognized MAX command: ' + code[4:])
        if 'fn vgdCanh' in code or code.startswith(('vgdCanhBat', 'global vgdThamSo')):
            return None
        if 'GetTriMeshFaceCount' in code:
            rows = [(n.handle, self.GetTriMeshFaceCount(n)) + (n.name,) for n in self.nodes if n.kind != 'Dummy']
            return ''.join('%d|%d|%d|%s\n' % (number, count[0], count[1], name) for number, count, name in rows) + 'HET true'
        if 'isHiddenInVpt' in code:
            shown = [n for n in self.nodes if not n.isHidden]
            return ''.join('[%s]' % ','.join('%g' % pick(getattr(getattr(n, side), axis) for n in shown) for axis in 'xyz') for side, pick in (('min', min), ('max', max))) if shown else ''
        if 'macros.list' in code:
            return self.macro_list
        if 'polyop.createPolygon' in code:
            self.mesh = code
            return str(Node(self, 'Editable_Poly', (1, 1, 1), None, 'Editable_Poly001').handle)
        return self.on_execute(code)


def install():
    """Đặt pymxs giả và thư mục mã vào chỗ Python tìm thấy. Trả về cảnh giả."""
    scene = Scene()
    sys.modules['pymxs'] = types.SimpleNamespace(runtime=scene)
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'runtime', 'Contents'))
    os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
    return scene
