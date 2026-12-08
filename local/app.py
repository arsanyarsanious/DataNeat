"""Native Windows shell for DataNeat Local.

Runs the FastAPI backend in a background thread, opens a WebView2 window via
pywebview and stops the server when the window closes. The same file runs from
source and inside the packaged DataNeat.exe.
"""
import ctypes
import logging
import os
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path


FROZEN = bool(getattr(sys, "frozen", False))
MEIPASS = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent.parent))
DATA = Path(os.environ.get("DATANEAT_DATA") or (Path(os.environ["LOCALAPPDATA"]) / "DataNeat" / "data"))
TMP = DATA / "tmp"
BACKEND = MEIPASS / "backend"
STATIC = MEIPASS / "frontend" / "out"
LOG = DATA / "app-server.log"
PID_FILE = DATA / "server.pid"
APP_PID_FILE = DATA / "app.pid"
ICON = MEIPASS / "local" / "dataneat.ico"


def message(text, title="DataNeat"):
    try:
        ctypes.windll.user32.MessageBoxW(None, str(text), title, 0x10)
    except Exception:
        pass


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def process_alive(pid):
    try:
        result = subprocess.run(
            ["tasklist", "/FI", f"PID eq {pid}"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        return str(pid) in result.stdout
    except Exception:
        return False


def wait_health(url, timeout=45):
    target = url.rstrip("/") + "/api/health"
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            with urllib.request.urlopen(target, timeout=2) as response:
                if response.status == 200:
                    return True
        except (urllib.error.URLError, OSError):
            pass
        time.sleep(0.3)
    return False


def start_server(port):
    """Start uvicorn inside this process and return (server, thread).

    A background thread avoids requiring a second Python interpreter in the
    frozen executable. PyInstaller already contains the backend and all data
    science dependencies.
    """
    sys.path.insert(0, str(BACKEND))
    os.chdir(str(BACKEND))
    import uvicorn

    config = uvicorn.Config(
        "app.main:app",
        host="127.0.0.1",
        port=port,
        log_config=None,
        access_log=False,
        workers=1,
    )
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, name="dataneat-server", daemon=True)
    thread.start()
    return server, thread


def stop_server(server, thread):
    if server is not None:
        server.should_exit = True
    if thread is not None:
        thread.join(timeout=8)


def main():
    DATA.mkdir(parents=True, exist_ok=True)
    TMP.mkdir(parents=True, exist_ok=True)
    if not (STATIC / "index.html").exists():
        message("The DataNeat frontend is missing from this build. Rebuild or reinstall DataNeat.")
        return 1

    if PID_FILE.exists():
        try:
            old_pid = int(PID_FILE.read_text().strip())
            if old_pid != os.getpid() and process_alive(old_pid):
                message("DataNeat is already running. Close the existing DataNeat window first.")
                return 0
        except Exception:
            pass
        PID_FILE.unlink(missing_ok=True)

    log = open(LOG, "a", encoding="utf-8", buffering=1)
    sys.stdout = log
    sys.stderr = log
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
        stream=log,
    )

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
    os.environ.update(env)

    server = None
    thread = None
    base_url = f"http://127.0.0.1:{port}"
    url = base_url + "/workspace/"
    webview_storage = DATA / "webview"
    webview_storage.mkdir(parents=True, exist_ok=True)

    try:
        server, thread = start_server(port)
        PID_FILE.write_text(str(os.getpid()), encoding="ascii")
        APP_PID_FILE.write_text(str(os.getpid()), encoding="ascii")

        if not wait_health(base_url):
            message(f"DataNeat did not start. See {LOG}")
            return 1

        try:
            import webview
        except Exception as error:
            message(
                "The native window component is missing. Reinstall DataNeat.\n\n"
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
            icon=str(ICON) if ICON.exists() else None,
        )
        return 0
    finally:
        stop_server(server, thread)
        PID_FILE.unlink(missing_ok=True)
        APP_PID_FILE.unlink(missing_ok=True)
        try:
            log.close()
        except Exception:
            pass


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        logging.exception("DataNeat failed to start")
        message(f"DataNeat failed to start:\n\n{error}")
        raise
