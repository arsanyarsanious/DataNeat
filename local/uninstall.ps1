$ErrorActionPreference = "Stop"
$startMenu = Join-Path ([Environment]::GetFolderPath("Programs")) "DataNeat.lnk"
$desktop = Join-Path ([Environment]::GetFolderPath("Desktop")) "DataNeat.lnk"
Remove-Item -LiteralPath $startMenu -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $desktop -Force -ErrorAction SilentlyContinue
Write-Host "DataNeat shortcuts removed. The app folder and your data were not deleted."
