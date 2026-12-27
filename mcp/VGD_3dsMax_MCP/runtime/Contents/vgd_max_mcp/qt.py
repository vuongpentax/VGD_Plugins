"""3ds Max 2022 tới 2024 kèm PySide2, từ 2025 kèm PySide6."""
try:
    from PySide6 import QtCore, QtGui, QtWidgets
except ImportError:
    from PySide2 import QtCore, QtGui, QtWidgets  # noqa: F401
