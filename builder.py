"""Compila agent/ a un .exe unico usando Wine + PyInstaller (Linux)."""
import os, sys, json, shutil, subprocess, threading

BASE = os.path.dirname(os.path.abspath(__file__))
WINPY = os.environ.get("WINPY", "/opt/winpy/python.exe")
TIMEOUT = int(os.environ.get("EXE_TIMEOUT", "900"))

# Wine no soporta dos builds concurrentes sobre el mismo prefix.
LOCK = threading.Lock()

ENV = dict(os.environ)
ENV.setdefault("WINEPREFIX", "/opt/wineprefix")
ENV["WINEDEBUG"] = "-all"
ENV["WINEDLLOVERRIDES"] = "mscoree,mshtml="

SPEC = """# -*- mode: python ; coding: utf-8 -*-
a = Analysis(["main.py"], pathex=[], binaries=[], datas=[("_build_config.py", ".")],
    hiddenimports=["PIL.ImageGrab", "Crypto.Cipher.AES", "websocket"],
    hookspath=[], runtime_hooks=[],
    excludes=["tkinter", "matplotlib", "numpy", "cv2", "test", "unittest"], noarchive=False)
pyz = PYZ(a.pure)
exe = EXE(pyz, a.scripts, a.binaries, a.datas, [], name="silentnet", debug=False,
          strip=False, upx=True, console=False, icon=None, version=None)
"""


def available():
    return (os.path.exists(WINPY) and shutil.which("wine") is not None
            and shutil.which("xvfb-run") is not None and shutil.which("xauth") is not None)


def _wine():
    return ["xvfb-run", "-a", "wine"] if shutil.which("xvfb-run") else ["wine"]


def _check_deps():
    p = subprocess.run(_wine() + [WINPY, "-c",
                                  "import PyInstaller, Crypto, PIL, mss, websocket"],
                       env=ENV, capture_output=True, timeout=180)
    if p.returncode != 0:
        raise RuntimeError("dependencias rotas bajo Wine:\n"
                           + (p.stdout + p.stderr).decode("utf-8", "ignore")[-1500:])


def build(bid, cfg, out_path, work_root):
    work = os.path.join(work_root, bid)
    with LOCK:
        shutil.rmtree(work, ignore_errors=True)
        os.makedirs(work, exist_ok=True)

        src = os.path.join(BASE, "agent")
        for name in os.listdir(src):
            if name.endswith(".py"):
                shutil.copy2(os.path.join(src, name), os.path.join(work, name))
        open(os.path.join(work, "_build_config.py"), "w", encoding="utf-8").write(
            "CONFIG = " + json.dumps(cfg, indent=2) + "\n")
        open(os.path.join(work, "silentnet.spec"), "w", encoding="utf-8").write(SPEC)

        _check_deps()

        cmd = _wine() + [WINPY, "-m", "PyInstaller", "--clean", "--noconfirm",
                         "--log-level", "WARN", "silentnet.spec"]
        p = subprocess.run(cmd, cwd=work, env=ENV, capture_output=True, timeout=TIMEOUT)

        exe = os.path.join(work, "dist", "silentnet.exe")
        if not os.path.exists(exe):
            tail = (p.stdout + p.stderr).decode("utf-8", "ignore")[-2500:]
            raise RuntimeError("pyinstaller fallo (rc=%s)\n%s" % (p.returncode, tail))

        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        shutil.copy2(exe, out_path)
        size = os.path.getsize(out_path)
        shutil.rmtree(work, ignore_errors=True)
        return size
