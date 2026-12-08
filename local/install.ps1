param(
  [switch]$NoDesktopShortcut
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$bundle = Join-Path $PSScriptRoot "dist\DataNeat"
$installDir = Join-Path $env:LOCALAPPDATA "Programs\DataNeat"
$icon = Join-Path $PSScriptRoot "dataneat.ico"

$installedExe = Join-Path $installDir "DataNeat.exe"
$pythonw = Join-Path $PSScriptRoot ".venv\Scripts\pythonw.exe"
$app = Join-Path $PSScriptRoot "app.py"

if (Test-Path (Join-Path $bundle "DataNeat.exe")) {
  if (Test-Path $installDir) {
    Get-Process DataNeat -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
    Remove-Item -LiteralPath $installDir -Recurse -Force
  }
  New-Item -ItemType Directory -Force -Path $installDir | Out-Null
  Copy-Item (Join-Path $bundle "*") $installDir -Recurse -Force
  $target = $installedExe
  $arguments = ""
  $working = $installDir
  $iconLocation = $installedExe
  Write-Host "Installed standalone app: $installedExe"
} elseif (Test-Path $pythonw) {
  $target = $pythonw
  $arguments = '"' + $app + '"'
  $working = $root
  $iconLocation = $icon
  Write-Host "DataNeat.exe is not built yet; installing the Python launcher instead."
  Write-Host "Run local\build_exe.ps1 to create the standalone executable."
} else {
  throw "DataNeat is not set up. Run Setup DataNeat.vbs first."
}

$shell = New-Object -ComObject WScript.Shell
function New-Shortcut([string]$Path) {
  $shortcut = $shell.CreateShortcut($Path)
  $shortcut.TargetPath = $target
  $shortcut.Arguments = $arguments
  $shortcut.WorkingDirectory = $working
  $shortcut.IconLocation = $iconLocation
  $shortcut.Description = "DataNeat local spreadsheet cleaner"
  $shortcut.Save()
  Write-Host "Shortcut: $Path"
}

$startMenu = Join-Path ([Environment]::GetFolderPath("Programs")) "DataNeat.lnk"
New-Shortcut $startMenu
if (-not $NoDesktopShortcut) {
  $desktop = Join-Path ([Environment]::GetFolderPath("Desktop")) "DataNeat.lnk"
  New-Shortcut $desktop
}
Write-Host ""
Write-Host "DataNeat is installed. Open it from the DataNeat shortcut." -ForegroundColor Green
Write-Host "Local data stays in $env:LOCALAPPDATA\DataNeat\data"
Write-Host "Remove the app with local\uninstall.ps1 (your data is preserved)."
