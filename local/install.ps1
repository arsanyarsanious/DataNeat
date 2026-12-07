param(
  [switch]$NoDesktopShortcut
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$pythonw = Join-Path $PSScriptRoot ".venv\Scripts\pythonw.exe"
$app = Join-Path $PSScriptRoot "app.py"
$icon = Join-Path $PSScriptRoot "dataneat.ico"

if (-not (Test-Path $pythonw)) {
  throw "DataNeat's local environment is missing. Run Setup DataNeat.vbs first."
}
if (-not (Test-Path $app)) { throw "local\app.py is missing." }

# Build a small app icon once so shortcuts are not generic Python icons.
if (-not (Test-Path $icon)) {
  & (Join-Path $PSScriptRoot ".venv\Scripts\python.exe") -c @"
from PIL import Image, ImageDraw
img = Image.new('RGBA', (256, 256), (11, 15, 25, 255))
d = ImageDraw.Draw(img)
d.rounded_rectangle((22, 22, 234, 234), radius=56, fill=(31, 41, 55, 255), outline=(16, 185, 129, 255), width=12)
d.polygon([(78, 132), (112, 166), (186, 88)], fill=(16, 185, 129, 255))
img.save(r'$icon', sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
"@
}
if (-not (Test-Path $icon)) { throw "Could not generate the DataNeat icon." }

$shell = New-Object -ComObject WScript.Shell
function New-Shortcut([string]$Path) {
  $shortcut = $shell.CreateShortcut($Path)
  $shortcut.TargetPath = $pythonw
  $shortcut.Arguments = '"' + $app + '"'
  $shortcut.WorkingDirectory = $root
  $shortcut.IconLocation = $icon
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
Write-Host "Remove the shortcuts with local\uninstall.ps1."
