# DataNeat Local

A personal, offline Windows application that runs DataNeat in a native WebView2
window on `127.0.0.1`. No account, Supabase, Docker, tunnel or public host is
used.

## First-time setup

```powershell
cd "C:\Users\Arsany Arsanious\Desktop\DataNeat-Portable"
powershell -NoProfile -ExecutionPolicy Bypass -File .\local\setup.ps1
```

- Prefers Python 3.12, then 3.13.
- Creates `local\.venv` and installs `backend\requirements.lock.txt`, the PDF
  locks, and `local\requirements.txt` (pywebview/WebView2 shell).
- Uses the existing `frontend\out` static build. If it is missing and Node/npm
  is available, setup builds it.

## Install / open / stop

Build and install the standalone executable:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\local\build_exe.ps1 -Install
```

This produces `local\dist\DataNeat\DataNeat.exe`, copies the bundled app to
`%LOCALAPPDATA%\Programs\DataNeat`, embeds the DataNeat brand icon (the same
three-shape mark as `frontend\app\icon.svg`) and creates **DataNeat** shortcuts
on the Desktop and Start Menu.

Open **DataNeat**. The native window starts the local server, opens directly on
the Data cleaner workspace and stops the server when the window closes. The
installed executable is standalone: it does not need Python or the project
folder.

- **Start DataNeat.vbs** — open the installed app (falls back to the local
  launcher if the exe is missing).
- **Stop DataNeat.vbs** — stop the local server if needed.
- **local\uninstall.ps1** — remove the installed app and shortcuts; your data is
  preserved.
- **local\start.ps1** — browser fallback for development (`-NoBrowser`
  available).

The internal URL is `http://127.0.0.1:<random port>/workspace/`; it is not meant
to be opened as a website. The window uses WebView2 through pywebview.

## Data and backups

Default data folder:

```text
%LOCALAPPDATA%\DataNeat\data
```

Override with `DATANEAT_DATA` before launch. The folder contains originals,
working snapshots, jobs, the local file library, logs, the WebView2 profile and
the local share-signing key. Back it up with:

```powershell
.\local\backup.ps1
```

Backups are zipped into Documents by default. The data folder is not
cloud-synced; copying/backing it up is your responsibility.

## Local limits

| Limit | Value |
|---|---:|
| Upload size | 250 MB |
| Rows | 500,000 |
| Columns | 200 |
| Cells | 10,000,000 |
| Data budget | 20 GB |
| Saved files | 1,000 |
| Background workers | 2 |

These are intentionally larger than the hosted limits, but the engine still
materializes a pandas DataFrame and profiles columns. RAM, CPU and file shape
determine actual performance. A very wide 10M-cell sheet can take minutes to
analyze; the upload itself is off-request and returns quickly.

Override defaults by setting environment variables before `start.ps1`, for
example `MAX_UPLOAD_MB`, `MAX_UPLOAD_ROWS`, `MAX_UPLOAD_COLUMNS`,
`MAX_WORKFLOW_CELLS`, `MAX_STORAGE_MB` and `MAX_WORKBOOK_EXPANDED_MB`.

## Local mode behavior

- No login or account UI is required.
- Uploaded files are saved to the device automatically and appear under **My files**.
- Saved files do not expire automatically; delete them from My files.
- No cloud calls are made by normal cleaning, exports or local file persistence.
- The AI assistant remains optional and uses your own provider key only when you explicitly request it.
- Share links are created and served by the local server; they are not public beyond this machine.

## Security

- The server binds only to `127.0.0.1`.
- There is no public tunnel, Supabase key or cloud storage configuration.
- Do not change the binding to `0.0.0.0` and do not expose the port through a tunnel.
- The data folder contains sensitive spreadsheet contents. Protect/back it up like any local document library.

## Packaging status

Two executable builds are available:

- **Installed app (recommended):** `%LOCALAPPDATA%\Programs\DataNeat\DataNeat.exe`
  plus its runtime folder. Fast startup, brand icon, Desktop/Start Menu
  shortcuts. Built by `local\build_exe.ps1 -Install`.
- **Single-file portable:** `local\dist\DataNeat-Portable.exe` (about 142 MB).
  Copy it anywhere and double-click; the first start takes longer while the
  bundle extracts. Built by `local\build_exe.ps1 -Portable`.

Both bundle Python, FastAPI, pandas/scikit-learn, pywebview/WebView2 support and
the static frontend, and use the DataNeat brand mark from
`frontend\app\icon.svg`. The installed app needs no Python or project folder.
The executables are unsigned, so SmartScreen may warn on a new PC. A signed
installer is a later distribution step.
