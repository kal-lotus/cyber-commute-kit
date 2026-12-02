[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$toolRoot = Split-Path -Parent $PSScriptRoot
$cli = Join-Path $toolRoot '.venv\Scripts\pymobiledevice3.exe'

if (-not (Test-Path -LiteralPath $cli)) {
    throw 'Run Setup-iPhoneLocation.ps1 first.'
}

& $cli developer dvt simulate-location clear --userspace
if ($LASTEXITCODE -ne 0) {
    throw 'The iPhone did not accept the clear command. Keep it unlocked, connected and trusted, then retry.'
}

Write-Host 'Real iPhone location restored.' -ForegroundColor Green
