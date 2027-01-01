"""Xem chương trình nào đang gọi vào một cổng trên máy này.

Cổng cho bong bóng VGD AI Chat (ve.py) chỉ nhận đúng chương trình đã cài của nó, vì đường đó không tự hỏi người dùng mà để bong bóng hỏi.
Chương trình khác thì đi đường nối ngoài (link.py), có ô hỏi.
"""
import ctypes
import os
import struct

IPV4, TABLE_WITH_PID, ENOUGH = 2, 5, 65536


def folder():
    """Chỗ cài bong bóng (mcp/VGD_AI_Chat_Panel)."""
    return os.path.join(os.environ.get('LOCALAPPDATA') or '', 'Programs', 'VGD_AI_Chat')


def panel(client_port, port):
    """Đầu gọi ở cổng client_port, đang nối tới cổng port, có phải phần chat của bong bóng không."""
    if os.name != 'nt':  # chỉ khi test
        return True
    try:
        found = _path(_owner(client_port, port))
        return bool(found) and os.path.samefile(found, os.path.join(folder(), 'ruby', 'bin', 'rubyw.exe'))
    except OSError:
        return False


def _owner(client_port, port):
    size = ctypes.c_ulong(ENOUGH)
    for _ in range(5):
        table = ctypes.create_string_buffer(size.value)
        code = ctypes.windll.iphlpapi.GetExtendedTcpTable(table, ctypes.byref(size), 0, IPV4, TABLE_WITH_PID, 0)
        if code == 0:
            break
    else:
        raise OSError(code, 'Không hỏi được danh sách kết nối')
    for number in range(struct.unpack_from('<L', table)[0]):
        _, _, mine, _, other, pid = struct.unpack_from('<6L', table, 4 + number * 24)
        if (_port(mine), _port(other)) == (client_port, port):
            return pid
    return None


def _port(value):
    """Windows ghi số cổng theo thứ tự byte của mạng."""
    return struct.unpack('>H', struct.pack('<H', value & 0xFFFF))[0]


def _path(pid):
    if pid is None:
        return None
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.OpenProcess.restype = ctypes.c_void_p
    handle = kernel.OpenProcess(0x1000, False, pid)  # PROCESS_QUERY_LIMITED_INFORMATION
    if not handle:
        return None
    try:
        name, size = ctypes.create_unicode_buffer(32768), ctypes.c_ulong(32768)
        good = kernel.QueryFullProcessImageNameW(ctypes.c_void_p(handle), 0, name, ctypes.byref(size))
        return name.value if good else None
    finally:
        kernel.CloseHandle(ctypes.c_void_p(handle))
