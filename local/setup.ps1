param(
  [switch]$SkipFrontendBuild
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$venv = Join-Path $PSScriptRoot ".venv"
$python = Join-Path $venv "Scripts\python.exe"

function Find-BasePython {
  $commands = @()
  if (Get-Command py -ErrorAction SilentlyContinue) {
    foreach ($version in @("-3.12", "-3.13")) {
      try {
        & py $version -c "import sys; print(sys.version)" *> $null
        if ($LASTEXITCODE -eq 0) { return @("py", $version) }
      } catch {}
    }
  }
  $pythonCommand = Get-Command python -ErrorAction SilentlyContinue
  if ($pythonCommand) { return @($pythonCommand.Source) }
  throw "Python 3.12/3.13 was not found. Install 64-bit Python from python.org, then run setup again."
}

if (-not (Test-Path $python)) {
  $base = Find-BasePython
  $executable = $base[0]
  $arguments = @()
  if ($base.Count -gt 1) { $arguments += $base[1] }
  $arguments += @("-m", "venv", $venv)
  Write-Host "Creating local Python environment..."
  & $executable @arguments
  if ($LASTEXITCODE -ne 0) { throw "Python virtual environment creation failed." }
}

Write-Host "Installing DataNeat backend dependencies..."
& $python -m pip install --upgrade pip
& $python -m pip install -r (Join-Path $root "backend\requirements.lock.txt") -r (Join-Path $root "backend\pdf-dependencies.lock") -r (Join-Path $PSScriptRoot "requirements.txt")
if ($LASTEXITCODE -ne 0) { throw "Backend dependency installation failed." }

$out = Join-Path $root "frontend\out"
if (-not $SkipFrontendBuild -and -not (Test-Path (Join-Path $out "index.html"))) {
  $npm = Get-Command npm -ErrorAction SilentlyContinue
  $pnpm = Get-Command pnpm -ErrorAction SilentlyContinue
  if ($pnpm) {
    Push-Location (Join-Path $root "frontend")
    try {
      $env:CLOUDFLARE_EXPORT = "1"
      & pnpm install --no-frozen-lockfile
      if ($LASTEXITCODE -eq 0) { & pnpm run build }
      if ($LASTEXITCODE -ne 0) { throw "Frontend build failed." }
    } finally { Pop-Location }
  } elseif ($npm) {
    Push-Location (Join-Path $root "frontend")
    try {
      $env:CLOUDFLARE_EXPORT = "1"
      & npm ci
      if ($LASTEXITCODE -eq 0) { & npm run build }
      if ($LASTEXITCODE -ne 0) { throw "Frontend build failed." }
    } finally { Pop-Location }
  } else {
    Write-Warning "Frontend build is missing and npm/pnpm was not found. Install Node.js, or copy a prebuilt frontend\\out folder."
  }
}

Write-Host ""
Write-Host "DataNeat Local is ready." -ForegroundColor Green
Write-Host "Start it with Start DataNeat.vbs or local\start.ps1."
Write-Host "Data will be stored in $env:LOCALAPPDATA\DataNeat\data unless DATANEAT_DATA is set."
