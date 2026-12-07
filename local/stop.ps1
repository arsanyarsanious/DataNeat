$ErrorActionPreference = "Stop"
$data = if ($env:DATANEAT_DATA) { $env:DATANEAT_DATA } else { Join-Path $env:LOCALAPPDATA "DataNeat\data" }
$appPidFile = Join-Path $data "app.pid"
$serverPidFile = Join-Path $data "server.pid"

$appPid = if (Test-Path $appPidFile) { Get-Content $appPidFile -ErrorAction SilentlyContinue } else { $null }
$serverPid = if (Test-Path $serverPidFile) { Get-Content $serverPidFile -ErrorAction SilentlyContinue } else { $null }

if ($appPid -and (Get-Process -Id $appPid -ErrorAction SilentlyContinue)) {
  Stop-Process -Id $appPid -Force -ErrorAction SilentlyContinue
}
if ($serverPid -and (Get-Process -Id $serverPid -ErrorAction SilentlyContinue)) {
  Stop-Process -Id $serverPid -Force -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $appPidFile, $serverPidFile -Force -ErrorAction SilentlyContinue
if ($appPid -or $serverPid) { Write-Host "DataNeat stopped." } else { Write-Host "DataNeat is not running." }
