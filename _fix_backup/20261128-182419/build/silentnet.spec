# -*- mode: python ; coding: utf-8 -*-
a = Analysis(["main.py"], pathex=[], binaries=[], datas=[("_build_config.py", ".")],
    hiddenimports=["PIL.ImageGrab", "win32crypt", "win32api", "win32pipe", "win32file",
                   "Crypto.Cipher.AES", "websocket"], hookspath=[], runtime_hooks=[],
    excludes=["tkinter", "matplotlib", "numpy", "cv2"], noarchive=False)
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, a.binaries, a.datas, [], name="silentnet", debug=False,
          strip=False, upx=True, console=False, icon=None, version=None)
