$ErrorActionPreference = "Stop"
$data = if ($env:DATANEAT_DATA) { $env:DATANEAT_DATA } else { Join-Path $env:LOCALAPPDATA "DataNeat\data" }
$pidFile = Join-Path $data "server.pid"
if (-not (Test-Path $pidFile)) {
  Write-Host "DataNeat is not running (no PID file)." 
  exit 0
}
$processId = Get-Content $pidFile -ErrorAction SilentlyContinue
$process = if ($processId) { Get-Process -Id $processId -ErrorAction SilentlyContinue } else { $null }
if ($process) {
  Stop-Process -Id $process.Id -Force
  Write-Host "DataNeat stopped."
} else {
  Write-Host "DataNeat was not running; clearing stale PID file."
}
Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
