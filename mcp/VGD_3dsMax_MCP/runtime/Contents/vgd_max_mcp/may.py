"""RAM của 3ds Max và của máy, hỏi thẳng Windows. Không gọi pymxs."""
import ctypes
import os

GB = 1024.0 ** 3
# Máy còn trống dưới chừng này thì lệnh đang chạy phải dừng
LEAST, PART = 1.5 * GB, 0.08


class _Machine(ctypes.Structure):
    _fields_ = [('size', ctypes.c_ulong), ('load', ctypes.c_ulong)] + [(name, ctypes.c_ulonglong) for name in (
        'total', 'free', 'page', 'page_free', 'space', 'space_free', 'more')]


class _Process(ctypes.Structure):
    _fields_ = [('size', ctypes.c_ulong), ('faults', ctypes.c_ulong)] + [(name, ctypes.c_size_t) for name in (
        'peak', 'used', 'a', 'b', 'c', 'd', 'page', 'page_peak')]


def memory():
    """(3ds Max đang dùng, máy còn trống, cả máy) tính bằng byte; None là không hỏi được."""
    if os.name != 'nt':
        return None
    kernel = ctypes.WinDLL('kernel32')
    kernel.GetCurrentProcess.restype = ctypes.c_void_p
    machine, process = _Machine(), _Process()
    machine.size, process.size = ctypes.sizeof(machine), ctypes.sizeof(process)
    if not kernel.GlobalMemoryStatusEx(ctypes.byref(machine)):
        return None
    if not kernel.K32GetProcessMemoryInfo(ctypes.c_void_p(kernel.GetCurrentProcess()), ctypes.byref(process), process.size):
        return None
    return process.used, machine.free, machine.total


def floor():
    """Mức RAM trống tối thiểu cho lệnh sắp chạy. Máy vốn đã gần hết thì hạ xuống, để lệnh nhẹ vẫn chạy được. 0: không soi."""
    found = memory()
    return min(max(LEAST, found[2] * PART), found[1] * 0.5) if found else 0


def line():
    found = memory()
    return 'RAM: 3ds Max đang dùng %.1f GB, máy còn trống %.1f trong %.1f GB' % tuple(v / GB for v in found) if found else ''
