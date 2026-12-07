param(
  [string]$Destination = ""
)

$ErrorActionPreference = "Stop"
$data = if ($env:DATANEAT_DATA) { $env:DATANEAT_DATA } else { Join-Path $env:LOCALAPPDATA "DataNeat\data" }
if (-not (Test-Path $data)) { throw "Data folder not found: $data" }
if (-not $Destination) {
  $Destination = Join-Path ([Environment]::GetFolderPath("MyDocuments")) ("DataNeat-backup-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".zip")
}
if (Test-Path $Destination) { throw "Backup destination already exists: $Destination" }
Compress-Archive -Path (Join-Path $data "*") -DestinationPath $Destination -CompressionLevel Optimal
Write-Host "Backup created: $Destination"
