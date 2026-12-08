param(
  [switch]$Install,
  [switch]$Portable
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

$spec = if ($Portable) { "DataNeatOneFile.spec" } else { "DataNeat.spec" }
$work = if ($Portable) { "build-onefile" } else { "build" }
Write-Host "Building $(if ($Portable) { 'single-file DataNeat-Portable.exe' } else { 'installed DataNeat.exe' }) (this can take several minutes)..."
Push-Location $project
try {
  & $python -m PyInstaller --noconfirm --clean --distpath (Join-Path $PSScriptRoot "dist") --workpath (Join-Path $PSScriptRoot $work) (Join-Path $PSScriptRoot $spec)
  if ($LASTEXITCODE -ne 0) { throw "PyInstaller build failed." }
} finally { Pop-Location }

$exe = if ($Portable) {
  Join-Path $PSScriptRoot "dist\DataNeat-Portable.exe"
} else {
  Join-Path $PSScriptRoot "dist\DataNeat\DataNeat.exe"
}
if (-not (Test-Path $exe)) { throw "DataNeat executable was not produced." }
Write-Host "Executable: $exe" -ForegroundColor Green
if ($Install -and -not $Portable) {
  & (Join-Path $PSScriptRoot "install.ps1")
} elseif ($Install -and $Portable) {
  Write-Warning "Portable builds are not installed; copy DataNeat-Portable.exe wherever you want."
}
