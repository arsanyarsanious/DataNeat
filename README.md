# DataNeat

> **Security:** see [SECURITY_AUDIT.md](SECURITY_AUDIT.md) before exposing the API, the Excel companion or a public tunnel.

> **Maintenance rule:** every app change must also update [AGENT_BRIEF.md](AGENT_BRIEF.md), this README when relevant, and the relevant files under `docs/`, in the same commit.

> **Agent handoff:** read [AGENT_BRIEF.md](AGENT_BRIEF.md) first for the complete current architecture, feature inventory, security findings and unfinished work.

> **Current project context (21 October 2026):** see [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) for the complete verified AI handoff. Some historical sections below still describe retired Advanced screens or older preparation behavior. Current source and PROJECT_CONTEXT.md take precedence; do not initialize the current UI through the legacy editor startup route.

Local, guided spreadsheet cleaning. Interactive spreadsheet is the default; Advanced analysis remains optional. No account, payment card or external AI service is needed. Nothing in this update deploys the application publicly.

## Start on Windows (local application)

DataNeat Local runs entirely on this PC in a **native WebView2 window**. No account, Supabase, cloud storage, Docker, tunnel or internet connection is required after setup.

First time:

1. In PowerShell, run:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\local\setup.ps1
   ```
   This creates `local\.venv`, installs the backend dependencies and the native WebView2 shell.
2. Build and install the standalone app:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\local\build_exe.ps1 -Install
   ```
   This creates `local\dist\DataNeat\DataNeat.exe` and installs it to
   `%LOCALAPPDATA%\Programs\DataNeat` with the DataNeat brand icon and shortcuts.
3. Open **DataNeat** from the Desktop or Start Menu. The standalone app does not
   need Python or this project folder after installation.

The app opens directly on the Data cleaner workspace in a native WebView2 window. Stop it with **Stop DataNeat.vbs** or by closing the window. Data is stored in:

```text
%LOCALAPPDATA%\DataNeat\data
```

Set `DATANEAT_DATA` before launching to use another folder. Run `local\backup.ps1` to create a zip backup. Saved files appear under **My files** and stay on this device with their cleaning history.

For a single-file portable copy, build with `local\build_exe.ps1 -Portable`; it produces `local\dist\DataNeat-Portable.exe` (larger, slower first launch, but copyable anywhere). The installed app uses the faster one-folder build.

Local limits are **250 MB uploads, 500,000 rows, 200 columns, 10,000,000 cells**, with a 20 GB data budget. Large/wide sheets are accepted asynchronously and can take minutes to profile; the UI shows the preparation state. See [docs/local-app.md](docs/local-app.md) for setup, limits, performance, data, backup and security details.

The older Docker workflow remains in `Start-DataNeat.ps1`/`docker-compose.yml` for hosted-style development. `local\start.ps1` remains a browser-based fallback; the installed app uses `local\app.py` and WebView2.

## Formats and preservation boundaries

CSV and XLSX. The local application uses 250 MB uploads, 500,000 rows, 200 columns, 10,000,000 cells and a 20 GB data budget; the Docker/hosted configurations keep smaller defaults. CSV text, leading zeros and literal missing markers are retained on import. XLSX uses the selected worksheet, preserves text IDs and simple numeric zero-padding formats, and reads formula text without executing it.

**The output is a cleaned data table, not a preserved Excel workbook.** Formatting, charts, macros, merged cells, other worksheets and executable formulas are not retained. Formula-looking strings are escaped on export. Excel numbers may already have lost precision before upload: keep long IDs as text. Native Excel date values are read; date normalization still requires a reviewed action. Unicode text is preserved in CSV/XLSX and JSON; Arabic PDF shaping is not offered. The PDF report interface is English.

## Interactive workflow

1. Upload a file. New interactive sessions open with the original values; no preparation is applied silently.
2. Open **Preparation**. Outer whitespace trimming and internal whitespace collapsing are separate controls. Choose global missing markers, override markers per column, or exclude a column. Review counts and examples, then apply the reviewed decision.
3. Open **Column rules** to declare intent: text, identifier, numeric, currency, percentage, boolean or date. Add required/unique/allowed values, bounds or wildcard text patterns. Rules identify issues and do not convert values. Wildcards: `*` any text, `?` one character, `[0-9]` a digit; this is not arbitrary regular-expression execution. Currency rules compare literal labels, not exchange rates. Percentage bounds use percentage points; specify how bare numbers are interpreted. Date interpretation is explicit.
4. Highlighted cells show invalid findings, inconsistencies and review suggestions. Rare values and outliers are not automatically wrong. Use **Mark this finding as valid / Ignore** for a reviewed cell; undo the ignore step to restore the finding. An ignore is tied to its row, kind and current value when specified.
5. **Replace all values** in a column with a user-entered value. This overwrites every row in that column, including empty cells; leave the value empty to clear the column. Preview the affected count and confirm; the original upload and undo history are preserved. The same whole-column scope is available from the cell correction panel.
6. **Unify text values** lists distinct text values and frequencies. Suggested spelling groups use local string similarity among at most 1,000 frequent strings up to 100 characters. Select a suggestion, edit the candidates and final spelling, then explicitly apply. Suggestions do not establish semantic or transliteration equivalence.
7. Issue navigation includes only kinds actually present in the selected column across all pages. Next Issue visits different kinds and stops at the end. The legend is optional. Comma separators affect preview display only.
8. Confirmed actions appear in history. Undo replays remaining decisions against a preserved baseline. If a later step depends on the removed step, the job fails without committing and explains the conflict.

Preparation is a transformation of the current working copy. Changing settings later does not restore earlier changed values; undo the preparation step. Empty cells and actual null values remain missing. Excluding a column preserves literal codes such as `NA` from missing-marker interpretation.

Existing uploaded files and older edits are preserved as a migration baseline. They are not silently re-prepared. Older sample-only history is labelled: complete per-cell audit and enhanced undo begin with new workflow decisions. Baseline steps cannot be removed by enhanced undo. The original upload remains available until expiry.

## Background processing and recovery

Enhanced cleaning, undo/replay, reanalysis, recipe previews/applications and export generation use bounded background jobs. Stage indicators are indeterminate unless there is a real count of recipe steps. Cancellation is cooperative: the current calculation may finish before stopping, but uncommitted work is discarded. Changes commit atomically only if the expected revision is still current. Once a commit completes, use Undo instead of cancellation.

Jobs and export status are stored locally. Refresh in the same tab resumes the saved job and reloads the working revision. A service restart cannot resume in-memory calculations: interrupted jobs fail explicitly; an already committed enhanced revision can be recovered. Advanced preview/cleaning jobs also expose cancellation and persist completed results. The UI retains its Advanced review-before-selection controls.

Column annotations are cached after enhanced analysis/commits and sliced during paging. Initial uploads still parse/profile before the first workspace opens. Analysis uses server threads and does not hold the global storage lock during full-column issue navigation.

## Recipes and batch cleaning

**Recipes** exports/imports version 1 JSON without accounts. A recipe contains reviewed preparation, column rules, approved text mappings and transferable whole-column operations. It intentionally excludes row-specific replacements, issue-clearing replacements and ignored findings. Recipe export is not a record of all manual edits.

Compatibility checks report missing/extra columns, unmatched mapping sources and unmapped values that will remain unchanged (up to 50 examples with a total). Preview before applying. Mean, median and mode are recalculated on the destination file; constants remain fixed. Values absent from a file do not force unrelated changes.

**Batch** uploads files separately, previews each with a selected recipe, applies only preview-compatible files, isolates failures, and provides individual Excel/PDF exports plus a JSON batch summary. Files are never combined. Uploaded batch file IDs, recipe and job status recover from same-tab session metadata after refresh. Files not yet uploaded must be selected again. Committed files remain server-side and owner-scoped until expiry. Batch currently uses the first worksheet for XLSX; use single-file upload to select another sheet.

## Review and exports

**Review** searches the complete enhanced cell-change log and filters by column, action and revision. Removed rows include their original cells. Counts are per operation, not unique changed cells across the entire history. Rule/ignore decisions are in history even if no cells changed.

**Exports** prepares CSV, XLSX, an English PDF, a complete JSON change log, or a ZIP review package in the background. The package contains report.pdf and recipe.json; changes.json is opt-in. It does not contain the full original upload. Reports, recipes and logs can still reveal column names, original/corrected values and examples: share only with authorized reviewers. PDF examples are nonexhaustive; machine-readable change logs provide complete enhanced-workflow records.

## Privacy and retention

All processing occurs on the computer running DataNeat. The local application makes no cloud calls for cleaning or local file persistence. Saved local files do not expire automatically; temporary sessions expire after 24 hours. Docker/hosted deployments retain their separate owner-session and retention rules. Delete removes the upload and associated job/output artifacts. Jobs cannot retrieve an export once its parent upload is inaccessible.

Google/email authentication is not used by local mode. Hosted mode and the Excel companion have separate constraints; see [SECURITY_AUDIT.md](SECURITY_AUDIT.md).

## Validation

Backend tests:

```powershell
docker run --rm --mount "type=bind,source=C:\Users\Arsany Arsanious\Desktop\DataNeat-Portable\backend\tests,target=/app/tests,readonly" dataneat-backend python -m pytest tests -q -p no:cacheprovider
```

Frontend production validation: `docker compose -p dataneat build frontend`.

Tests cover synthetic known errors and legitimate exceptions, session isolation, stale revisions, cancellation, preparation reversal, rules, mapping replay, recipes and export boundaries. They are regression checks, not evidence of real-world detection accuracy. Independent user benchmarking and observed task sessions are still needed.

See IMPLEMENTATION.md and VALIDATION.md for the delivered checks. Earlier technical notes are retained in docs/legacy-README.md for reference; this README describes the current workflow.

## Native development

Requires Python 3.12+ and Node.js 22+. Create a virtual environment and install `backend/requirements.lock.txt` plus `backend/pdf-dependencies.lock`. Run `python -m uvicorn app.main:app --app-dir backend --reload --port 8000` and `npm ci --prefix frontend`, then `npm run dev --prefix frontend`. Native processes do not automatically read .env. Docker Compose reads .env using .env.example as the reference.
