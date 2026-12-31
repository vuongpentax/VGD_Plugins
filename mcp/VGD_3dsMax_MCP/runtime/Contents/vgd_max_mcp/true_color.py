"""Ảnh khung nhìn phải cùng màu với khung nhìn trên màn hình.

3ds Max có thể chỉnh gamma ở vài chỗ từ lúc chụp tới lúc ghi tệp, tuỳ bản và tuỳ Preferences, mà getPixels của nó cũng chỉnh theo nên hỏi nó không biết được đúng sai.
Nên so với chính điểm ảnh đang hiện trên màn hình. Điểm ảnh màn hình chỉ để so, không bao giờ đưa vào ảnh: chỗ đó có thể đang bị cửa sổ khác che.
"""
import ctypes
import math
import os
from ctypes import wintypes

# So chừng này x chừng này điểm; chỗ có nét mảnh thì bỏ, vì lệch một điểm ảnh là ra màu khác
GRID, NEAR, FLAT = 72, 2, 3
# Một cặp màu đếm tối đa bằng một phần chừng này số điểm, để mảng lớn một màu (cả cửa sổ che lên) không lấn hết
CAP = 40
# Bao nhiêu phần điểm phải khớp, và trải trên bao nhiêu mức sáng, thì mới tin
SHARE, SPREAD = 0.3, 25
# Số mũ lệch trong khoảng này coi như đúng màu
SAME = 1.07
_POWERS = [1.03 ** step for step in range(-90, 91)]


def screen(window):
    """Điểm ảnh màn hình ở đúng chỗ của cửa sổ (số HWND), hoặc None."""
    from .qt import QtGui
    if os.name != 'nt' or not window:
        return None
    user, gdi = ctypes.WinDLL('user32'), ctypes.WinDLL('gdi32')
    user.GetClientRect.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.RECT)]
    user.ClientToScreen.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.POINT)]
    user.GetDC.argtypes, user.GetDC.restype = [wintypes.HWND], wintypes.HDC
    user.ReleaseDC.argtypes = [wintypes.HWND, wintypes.HDC]
    gdi.CreateCompatibleDC.argtypes, gdi.CreateCompatibleDC.restype = [wintypes.HDC], wintypes.HDC
    gdi.CreateDIBSection.argtypes = [wintypes.HDC, ctypes.c_void_p, wintypes.UINT, ctypes.POINTER(ctypes.c_void_p), wintypes.HANDLE, wintypes.DWORD]
    gdi.CreateDIBSection.restype = wintypes.HBITMAP
    gdi.SelectObject.argtypes, gdi.SelectObject.restype = [wintypes.HDC, wintypes.HGDIOBJ], wintypes.HGDIOBJ
    gdi.BitBlt.argtypes = [wintypes.HDC] + [ctypes.c_int] * 4 + [wintypes.HDC, ctypes.c_int, ctypes.c_int, wintypes.DWORD]
    gdi.DeleteObject.argtypes, gdi.DeleteDC.argtypes = [wintypes.HGDIOBJ], [wintypes.HDC]
    box, corner = wintypes.RECT(), wintypes.POINT(0, 0)
    if not user.GetClientRect(window, ctypes.byref(box)) or not user.ClientToScreen(window, ctypes.byref(corner)):
        return None
    wide, tall = box.right, box.bottom
    if wide <= 0 or tall <= 0:
        return None
    # BITMAPINFOHEADER: 32 bit, chiều cao âm là hàng trên đứng trước
    head = (ctypes.c_int32 * 10)(40, wide, -tall, 1 | 32 << 16)
    whole = user.GetDC(None)
    paper = gdi.CreateCompatibleDC(whole)
    place = ctypes.c_void_p()
    sheet = gdi.CreateDIBSection(whole, head, 0, ctypes.byref(place), None, 0)
    try:
        if not sheet:
            return None
        old = gdi.SelectObject(paper, sheet)
        good = gdi.BitBlt(paper, 0, 0, wide, tall, whole, corner.x, corner.y, 0x00CC0020)  # SRCCOPY
        gdi.GdiFlush()
        data = ctypes.string_at(place, wide * tall * 4) if good else b''
        gdi.SelectObject(paper, old)
    finally:
        if sheet:
            gdi.DeleteObject(sheet)
        gdi.DeleteDC(paper)
        user.ReleaseDC(None, whole)
    return QtGui.QImage(data, wide, tall, wide * 4, QtGui.QImage.Format_RGB32).copy() if data else None


def power(image, real):
    """Số mũ đưa màu của image về màu của real: 1 là đã đúng, lớn hơn 1 là ảnh đang sáng quá. None: không đủ chỗ giống nhau để biết."""
    pairs, count = _pairs(image, real)
    cap = max(1, count // CAP)
    pairs = [(shot, true, min(many, cap)) for (shot, true), many in pairs.items()]
    whole = sum(pair[2] for pair in pairs)
    if not whole:
        return None
    scores = []
    for one in _POWERS:
        # Một mức trên ảnh quá sáng ứng với vài mức thật, nên tính cả nửa mức hai bên
        low = [255 * (max(v - 0.6, 0) / 255.0) ** one - 3 for v in range(256)]
        high = [255 * (min(v + 0.6, 255) / 255.0) ** one + 3 for v in range(256)]
        scores.append(sum(many for shot, true, many in pairs if low[shot] <= true <= high[shot]))
    best = max(scores)
    if best < SHARE * whole:
        return None
    # Nhiều số mũ khớp ngang nhau thì lấy giữa
    top = [one for one, score in zip(_POWERS, scores) if score >= 0.98 * best]
    found = math.exp(sum(math.log(one) for one in top) / len(top))
    fits = [true for shot, true, _ in pairs if abs(255 * (shot / 255.0) ** found - true) <= 8]
    return found if fits and max(fits) - min(fits) >= SPREAD else None


def same(found):
    return found is not None and 1 / SAME <= found <= SAME


def bend(image, found):
    """Chỉnh màu cả ảnh theo số mũ. image phải là Format_RGB32: byte thứ tư luôn 255, chỉnh xong vẫn 255."""
    from .qt import QtGui
    table = bytes(int(round(255 * (v / 255.0) ** found)) for v in range(256))
    data = bytes(image.constBits()).translate(table)
    return QtGui.QImage(data, image.width(), image.height(), image.bytesPerLine(), QtGui.QImage.Format_RGB32).copy()


def plain(png):
    """Bỏ gamma và bảng màu ghi kèm trong tệp PNG: trình duyệt đọc thấy là tự đổi màu lần nữa. Không ghi gì thì nó vẽ đúng số của điểm ảnh."""
    out, at = [png[:8]], 8
    while at < len(png):
        end = at + 12 + int.from_bytes(png[at:at + 4], 'big')
        if png[at + 4:at + 8] in (b'IHDR', b'PLTE', b'tRNS', b'IDAT', b'IEND'):
            out.append(png[at:end])
        at = end
    return b''.join(out)


def _pairs(image, real):
    found, count = {}, 0
    wide, tall, real_wide, real_tall = image.width(), image.height(), real.width(), real.height()
    for row in range(GRID):
        y = NEAR + (tall - 2 * NEAR - 1) * row // (GRID - 1)
        for column in range(GRID):
            x = NEAR + (wide - 2 * NEAR - 1) * column // (GRID - 1)
            shot = _rgb(image.pixel(x, y))
            if any(abs(a - b) > FLAT for dx, dy in ((-NEAR, 0), (NEAR, 0), (0, -NEAR), (0, NEAR)) for a, b in zip(shot, _rgb(image.pixel(x + dx, y + dy)))):
                continue
            true = _rgb(real.pixel(min(x * real_wide // wide, real_wide - 1), min(y * real_tall // tall, real_tall - 1)))
            # Đen hẳn, trắng hẳn thì gamma nào cũng y vậy, không cho biết gì
            for pair in zip(shot, true):
                if 0 < pair[0] < 255:
                    found[pair] = found.get(pair, 0) + 1
                    count += 1
    return found, count


def _rgb(value):
    return value >> 16 & 255, value >> 8 & 255, value & 255
