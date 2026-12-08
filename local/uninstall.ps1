param(
  [switch]$KeepApp
)

$ErrorActionPreference = "Stop"
$startMenu = Join-Path ([Environment]::GetFolderPath("Programs")) "DataNeat.lnk"
$desktop = Join-Path ([Environment]::GetFolderPath("Desktop")) "DataNeat.lnk"
$installDir = Join-Path $env:LOCALAPPDATA "Programs\DataNeat"
Remove-Item -LiteralPath $startMenu -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $desktop -Force -ErrorAction SilentlyContinue
Get-Process DataNeat -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
if (-not $KeepApp) {
  Remove-Item -LiteralPath $installDir -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "DataNeat app and shortcuts removed. Your data was not deleted."
