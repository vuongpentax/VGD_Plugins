"""Ảnh khung nhìn cho người dùng chấm ghi chú đánh số trong bong bóng VGD AI Chat, và tìm món nằm dưới từng chỗ chấm. Chỉ xem, không sửa gì.

Tia ở bốn góc khung nhìn được nhớ kèm ảnh, nên chấm xong mà người dùng đã xoay góc khác thì vẫn ra đúng món. Cách tính như note_view.rb của khung chat.
"""
import math

from . import scene

WIDTH = 1800
# Tên nhóm ngoài món, tối đa chừng này tầng
LEVELS = 6


def take(tool_box):
    rt = scene.rt
    size = rt.getViewSize()
    wide, tall = float(size.x), float(size.y)
    rays = [rt.mapScreenToWorldRay(rt.Point2(x, y)) for x, y in ((0, 0), (wide, 0), (0, tall), (wide, tall))]
    return {'anh': scene._picture(WIDTH), 'kieu': 'image/png', 'goc': {'tia': [[scene._xyz(ray.pos), scene._xyz(ray.dir)] for ray in rays], 'tep': tool_box.path()}}


def at(tool_box, look, x, y):
    """cho: tên món cho người dùng xem. tai: chỗ đó cho bot."""
    if not isinstance(look, dict) or len(look.get('tia') or []) != 4 or look.get('tep') != tool_box.path():
        return {}
    rt = scene.rt
    start, way = ray(look['tia'], float(x), float(y))
    found = rt.intersectRayScene(rt.ray(rt.Point3(*start), rt.Point3(*way)))
    hits = []
    for pair in found or []:
        node, spot = pair[0], scene._xyz(pair[1].pos)
        if not node.isHidden:
            hits.append((_dot(_less(spot, start), way), node, spot))
    if not hits:
        return {'cho': 'chỗ trống', 'tai': 'không có món nào ở đúng chỗ chấm'}
    _, node, spot = min(hits, key=lambda hit: hit[0])
    names = _names(node)
    return {'cho': ' › '.join(names), 'tai': '3ds Max, món %s (mã %d), chỗ chấm %s mm' % (' > '.join(names), scene.handle(node), ', '.join(str(tool_box._mm(v)) for v in spot))}


def ray(rays, x, y):
    """Tia đi qua một chỗ của ảnh, tính từ tia ở bốn góc: trên trái, trên phải, dưới trái, dưới phải."""
    units = [_unit(way) for _, way in rays]
    middle = _unit([sum(way[i] for way in units) for i in range(3)])
    # Hai mặt phẳng ngang tầm nhìn: đi đều giữa các góc trên từng mặt, rồi nối lại thành tia
    near = [_less(start, [m * _dot(_less(start, rays[0][0]), middle) for m in middle]) for start, _ in rays]
    far = [[n + w / _dot(way, middle) for n, w in zip(start, way)] for start, way in zip(near, units)]
    a, b = [[p[0][i] + (p[1][i] - p[0][i]) * x + (p[2][i] - p[0][i]) * y for i in range(3)] for p in (near, far)]
    return a, _unit(_less(b, a))


def _names(node):
    rt, names = scene.rt, [str(node.name)]
    while len(names) < LEVELS and rt.isGroupMember(node) and node.parent is not None:
        node = node.parent
        names.insert(0, str(node.name))
    return names


def _dot(a, b):
    return sum(p * q for p, q in zip(a, b))


def _less(a, b):
    return [p - q for p, q in zip(a, b)]


def _unit(a):
    size = math.sqrt(_dot(a, a)) or 1.0
    return [p / size for p in a]
