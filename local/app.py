"""Native Windows shell for DataNeat Local.

Starts the local FastAPI server on loopback, opens a WebView2 window via
pywebview and stops the server when the window closes. No browser tab, cloud
service or login is used.
"""
import ctypes
import os
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
DATA = Path(os.environ.get("DATANEAT_DATA") or (Path(os.environ["LOCALAPPDATA"]) / "DataNeat" / "data"))
TMP = DATA / "tmp"
STATIC = ROOT / "frontend" / "out"
BACKEND = ROOT / "backend"
PYTHON = Path(sys.executable)
LOG = DATA / "app-server.log"
PID_FILE = DATA / "server.pid"
PORT_FILE = DATA / "server.port"
APP_PID_FILE = DATA / "app.pid"


def message(text, title="DataNeat"):
    try:
        ctypes.windll.user32.MessageBoxW(None, str(text), title, 0x10)
    except Exception:
        print(text, file=sys.stderr)


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def wait_health(url, process, timeout=45):
    target = url.rstrip("/") + "/api/health"
    deadline = time.time() + timeout
    while time.time() < deadline:
        if process.poll() is not None:
            return False
        try:
            with urllib.request.urlopen(target, timeout=2) as response:
                if response.status == 200:
                    return True
        except (urllib.error.URLError, OSError):
            pass
        time.sleep(0.4)
    return False


def stop_process(process):
    if process is None or process.poll() is not None:
        return
    try:
        subprocess.run(
            ["taskkill", "/PID", str(process.pid), "/T", "/F"],
            capture_output=True,
            timeout=10,
        )
    except Exception:
        try:
            process.terminate()
        except Exception:
            pass


def main():
    DATA.mkdir(parents=True, exist_ok=True)
    TMP.mkdir(parents=True, exist_ok=True)
    if not (STATIC / "index.html").exists():
        message("The frontend build is missing. Run Setup DataNeat.vbs first.")
        return 1
    if not (PYTHON.parent / "python.exe").exists():
        message("DataNeat's local Python environment is missing. Run Setup DataNeat.vbs.")
        return 1

    if PID_FILE.exists():
        try:
            old_pid = int(PID_FILE.read_text().strip())
            old = subprocess.run(
                ["tasklist", "/FI", f"PID eq {old_pid}"],
                capture_output=True,
                text=True,
            ).stdout
            if str(old_pid) in old:
                message("DataNeat is already running. Close the existing DataNeat window first.")
                return 0
        except Exception:
            pass
        PID_FILE.unlink(missing_ok=True)

    port = free_port()
    env = os.environ.copy()
    env.update(
        {
            "PYTHONPATH": str(BACKEND),
            "PYTHONDONTWRITEBYTECODE": "1",
            "LOCAL_MODE": "true",
            "REQUIRE_AUTH": "false",
            "CLOUD_STORAGE": "false",
            "SUPABASE_URL": "",
            "SUPABASE_PUBLISHABLE_KEY": "",
            "SUPABASE_SERVICE_ROLE_KEY": "",
            "STORAGE_SIGNING_KEY": "",
            "STATIC_DIR": str(STATIC),
            "STORAGE_DIR": str(DATA),
            "CORS_ORIGINS": f"http://127.0.0.1:{port}",
            "COOKIE_SECURE": "false",
            "MAX_UPLOAD_MB": "250",
            "MAX_UPLOAD_ROWS": "500000",
            "MAX_UPLOAD_COLUMNS": "200",
            "MAX_WORKFLOW_CELLS": "10000000",
            "MAX_WORKBOOK_EXPANDED_MB": "1024",
            "MAX_STORAGE_MB": "20480",
            "MAX_STORED_FILES": "2000",
            "MAX_ACCOUNT_FILES": "1000",
            "MAX_ACCOUNT_STORAGE_MB": "20480",
            "CLEANING_WORKERS": "2",
            "ANALYSIS_SYNC_CELLS": "0",
            "UPLOAD_INLINE_PARSE_BYTES": "0",
            "AI_ASSIST_ENABLED": "true",
            "TMP": str(TMP),
            "TEMP": str(TMP),
            "USAGE_DB_PATH": str(DATA / "usage.sqlite3"),
        }
    )
    log = open(LOG, "ab", buffering=0)
    process = subprocess.Popen(
        [
            str(PYTHON),
            "-m",
            "uvicorn",
            "app.main:app",
            "--host",
            "127.0.0.1",
            "--port",
            str(port),
            "--workers",
            "1",
        ],
        cwd=str(BACKEND),
        env=env,
        stdout=log,
        stderr=subprocess.STDOUT,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
    )
    PID_FILE.write_text(str(process.pid), encoding="ascii")
    PORT_FILE.write_text(str(port), encoding="ascii")
    APP_PID_FILE.write_text(str(os.getpid()), encoding="ascii")
    base_url = f"http://127.0.0.1:{port}"
    url = base_url + "/workspace/"
    webview_storage = DATA / "webview"
    webview_storage.mkdir(parents=True, exist_ok=True)
    icon = ROOT / "local" / "dataneat.ico"

    try:
        if not wait_health(base_url, process):
            message(f"DataNeat did not start. See {LOG}")
            return 1
        try:
            import webview
        except Exception as error:
            message(
                "The native window component is missing. Run Setup DataNeat.vbs to install it.\n\n"
                + str(error)
            )
            return 1

        webview.create_window(
            "DataNeat",
            url,
            width=1280,
            height=800,
            min_size=(1024, 700),
            maximized=True,
            background_color="#0B0F19",
            confirm_close=False,
            text_select=True,
            menu=[],
        )
        webview.start(
            gui="edgechromium",
            private_mode=False,
            storage_path=str(webview_storage),
            menu=[],
            icon=str(icon) if icon.exists() else None,
        )
        return 0
    finally:
        stop_process(process)
        PID_FILE.unlink(missing_ok=True)
        PORT_FILE.unlink(missing_ok=True)
        APP_PID_FILE.unlink(missing_ok=True)
        try:
            log.close()
        except Exception:
            pass


if __name__ == "__main__":
    raise SystemExit(main())
