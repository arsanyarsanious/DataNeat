param(
  [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$data = if ($env:DATANEAT_DATA) { $env:DATANEAT_DATA } else { Join-Path $env:LOCALAPPDATA "DataNeat\data" }
$tmp = Join-Path $data "tmp"
$log = Join-Path $data "server.log"
$err = Join-Path $data "server-error.log"
$pidFile = Join-Path $data "server.pid"
$out = Join-Path $root "frontend\out"

New-Item -ItemType Directory -Force -Path $data, $tmp | Out-Null

if (-not (Test-Path (Join-Path $out "index.html"))) {
  throw "The frontend build is missing. Run local\setup.ps1 once to create it."
}

function Test-DataNeatPython([string]$Path) {
  if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return $false }
  try {
    & $Path -c "import fastapi, pandas, uvicorn, openpyxl, sklearn, phonenumbers, reportlab" 2>$null
    return $LASTEXITCODE -eq 0
  } catch { return $false }
}

$candidates = @(
  $env:DATANEAT_PYTHON,
  (Join-Path $PSScriptRoot ".venv\Scripts\python.exe"),
  (Join-Path $root ".venv\Scripts\python.exe")
)
$python = $null
foreach ($candidate in $candidates) {
  if (Test-DataNeatPython $candidate) { $python = $candidate; break }
}
if (-not $python) {
  $command = Get-Command python -ErrorAction SilentlyContinue
  if ($command -and (Test-DataNeatPython $command.Source)) { $python = $command.Source }
}
if (-not $python) {
  throw "DataNeat's local Python environment is missing. Run local\setup.ps1 once."
}

$port = 8765
while (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) {
  $port += 1
  if ($port -gt 8865) { throw "Could not find a free local port." }
}

$env:PYTHONPATH = Join-Path $root "backend"
$env:PYTHONDONTWRITEBYTECODE = "1"
$env:LOCAL_MODE = "true"
$env:REQUIRE_AUTH = "false"
$env:CLOUD_STORAGE = "false"
$env:SUPABASE_URL = ""
$env:SUPABASE_PUBLISHABLE_KEY = ""
$env:SUPABASE_SERVICE_ROLE_KEY = ""
$env:STORAGE_SIGNING_KEY = ""
$env:STATIC_DIR = $out
$env:STORAGE_DIR = $data
$env:CORS_ORIGINS = "http://127.0.0.1:$port"
$env:COOKIE_SECURE = "false"
$env:MAX_UPLOAD_MB = "250"
$env:MAX_UPLOAD_ROWS = "500000"
$env:MAX_UPLOAD_COLUMNS = "200"
$env:MAX_WORKFLOW_CELLS = "10000000"
$env:MAX_WORKBOOK_EXPANDED_MB = "1024"
$env:MAX_STORAGE_MB = "20480"
$env:MAX_STORED_FILES = "2000"
$env:MAX_ACCOUNT_FILES = "1000"
$env:MAX_ACCOUNT_STORAGE_MB = "20480"
$env:CLEANING_WORKERS = "2"
$env:ANALYSIS_SYNC_CELLS = "0"
$env:UPLOAD_INLINE_PARSE_BYTES = "0"
$env:AI_ASSIST_ENABLED = "true"
$env:TMP = $tmp
$env:TEMP = $tmp
$env:USAGE_DB_PATH = Join-Path $data "usage.sqlite3"

if (Test-Path $pidFile) {
  $old = Get-Content $pidFile -ErrorAction SilentlyContinue
  if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
    throw "DataNeat is already running (process $old). Use Stop-DataNeat.vbs or local\stop.ps1 first."
  }
}

$arguments = @(
  "-m", "uvicorn", "app.main:app",
  "--host", "127.0.0.1",
  "--port", "$port",
  "--workers", "1"
)
$process = Start-Process -FilePath $python `
  -ArgumentList $arguments `
  -WorkingDirectory (Join-Path $root "backend") `
  -RedirectStandardOutput $log `
  -RedirectStandardError $err `
  -WindowStyle Hidden `
  -PassThru
$process.Id | Set-Content -LiteralPath $pidFile -Encoding ascii

$url = "http://127.0.0.1:$port/"
$ready = $false
$deadline = (Get-Date).AddSeconds(45)
while ((Get-Date) -lt $deadline) {
  try {
    $health = Invoke-RestMethod -Uri ($url + "api/health") -TimeoutSec 3
    if ($health.status -eq "ok") { $ready = $true; break }
  } catch { Start-Sleep -Milliseconds 500 }
}
if (-not $ready) {
  Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
  throw "DataNeat did not start. See $err"
}

if (-not $NoBrowser) { Start-Process $url }
Write-Host ""
Write-Host "DataNeat Local is running at $url" -ForegroundColor Green
Write-Host "Data folder: $data"
Write-Host "Stop it with Stop-DataNeat.vbs or local\stop.ps1."
Write-Host ""
