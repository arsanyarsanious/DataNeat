# -*- mode: python ; coding: utf-8 -*-
"""Build DataNeat.exe with the local backend, frontend and runtime bundled."""
import sys
from pathlib import Path

from PyInstaller.utils.hooks import collect_all, collect_submodules

ROOT = Path(SPECPATH).resolve().parent
BACKEND = ROOT / "backend"
FRONTEND = ROOT / "frontend" / "out"
ICON = ROOT / "local" / "dataneat.ico"

sys.path.insert(0, str(BACKEND))

datas = [
    (str(BACKEND / "app"), "backend/app"),
    (str(FRONTEND), "frontend/out"),
    (str(ICON), "local"),
]
binaries = []
hiddenimports = ["app.main"] + collect_submodules("app") + collect_submodules("uvicorn")
for package in (
    "webview",
    "pythonnet",
    "clr_loader",
    "fastapi",
    "starlette",
    "pydantic",
    "pydantic_core",
    "pandas",
    "numpy",
    "scipy",
    "sklearn",
    "openpyxl",
    "phonenumbers",
    "reportlab",
    "httpx",
    "charset_normalizer",
    "dateutil",
    "joblib",
    "threadpoolctl",
    "multipart",
    "PIL",
):
    package_datas, package_binaries, package_hidden = collect_all(package)
    datas += package_datas
    binaries += package_binaries
    hiddenimports += package_hidden

a = Analysis(
    [str(ROOT / "local" / "app.py")],
    pathex=[str(BACKEND)],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)
exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name="DataNeat",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=False,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon=str(ICON),
)
coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=False,
    upx_exclude=[],
    name="DataNeat",
)
