param(
  [string]$Destination = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$venv = Join-Path $PSScriptRoot ".venv"
$python = Join-Path $venv "Scripts\python.exe"
$out = Join-Path $root "frontend\out"

if (-not (Test-Path $python)) {
  throw "Run local\setup.ps1 first; the local Python environment is missing."
}
if (-not (Test-Path (Join-Path $out "index.html"))) {
  throw "The frontend build is missing. Run local\setup.ps1 with Node/npm available first."
}

if (-not $Destination) {
  $Destination = Join-Path $root ("dist\DataNeat-Local-" + (Get-Date -Format "yyyyMMdd"))
}
if (Test-Path $Destination) { throw "Destination already exists: $Destination" }

New-Item -ItemType Directory -Force -Path $Destination | Out-Null
Copy-Item (Join-Path $root "backend") (Join-Path $Destination "backend") -Recurse
New-Item -ItemType Directory -Force -Path (Join-Path $Destination "frontend") | Out-Null
Copy-Item $out (Join-Path $Destination "frontend\out") -Recurse

$localDest = Join-Path $Destination "local"
New-Item -ItemType Directory -Force -Path $localDest | Out-Null
Get-ChildItem $PSScriptRoot -File | ForEach-Object { Copy-Item $_.FullName $localDest }
Copy-Item (Join-Path $root "README.md") (Join-Path $Destination "README.md")
Copy-Item (Join-Path $root "docs\local-app.md") (Join-Path $Destination "LOCAL-APP.md")
Copy-Item (Join-Path $root "Start DataNeat.vbs") (Join-Path $Destination "Start DataNeat.vbs")
Copy-Item (Join-Path $root "Stop DataNeat.vbs") (Join-Path $Destination "Stop DataNeat.vbs")
Copy-Item (Join-Path $root "Setup DataNeat.vbs") (Join-Path $Destination "Setup DataNeat.vbs")
Copy-Item (Join-Path $root "Install DataNeat.vbs") (Join-Path $Destination "Install DataNeat.vbs")

$readme = @"
DataNeat Local portable folder

1. Install 64-bit Python 3.12 or 3.13 (python.org).
2. Right-click Setup DataNeat.vbs and run it.
3. Double-click Start DataNeat.vbs.
4. Data is stored in %LOCALAPPDATA%\DataNeat\data by default.

This folder contains the application source and static build, but not a Python
runtime yet. See LOCAL-APP.md.
"@
[System.IO.File]::WriteAllText((Join-Path $Destination "READ-ME-FIRST.txt"), $readme, [System.Text.UTF8Encoding]::new($false))
Write-Host "Portable folder created: $Destination"
Write-Host "The folder still needs Python 3.12/3.13 and a one-time setup on the target PC."
