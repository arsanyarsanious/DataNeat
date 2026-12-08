param(
  [switch]$Install
)

$ErrorActionPreference = "Stop"
$project = Split-Path $PSScriptRoot -Parent
$python = Join-Path $PSScriptRoot ".venv\Scripts\python.exe"
if (-not (Test-Path $python)) { throw "Run local\setup.ps1 first." }
if (-not (Test-Path (Join-Path $project "frontend\out\index.html"))) {
  throw "frontend\out is missing. Build the frontend first."
}

& $python -m PyInstaller --version *> $null
if ($LASTEXITCODE -ne 0) {
  Write-Host "Installing PyInstaller..."
  & $python -m pip install --disable-pip-version-check pyinstaller
  if ($LASTEXITCODE -ne 0) { throw "PyInstaller installation failed." }
}

Write-Host "Building DataNeat.exe (this can take several minutes)..."
Push-Location $project
try {
  & $python -m PyInstaller --noconfirm --clean --distpath (Join-Path $PSScriptRoot "dist") --workpath (Join-Path $PSScriptRoot "build") (Join-Path $PSScriptRoot "DataNeat.spec")
  if ($LASTEXITCODE -ne 0) { throw "PyInstaller build failed." }
} finally { Pop-Location }

$exe = Join-Path $PSScriptRoot "dist\DataNeat\DataNeat.exe"
if (-not (Test-Path $exe)) { throw "DataNeat.exe was not produced." }
Write-Host "DataNeat.exe: $exe" -ForegroundColor Green
if ($Install) {
  & (Join-Path $PSScriptRoot "install.ps1")
}
