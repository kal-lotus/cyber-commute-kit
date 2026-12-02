[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateRange(-90, 90)]
    [double]$Latitude,

    [Parameter(Mandatory)]
    [ValidateRange(-180, 180)]
    [double]$Longitude,

    [string]$Name = 'Selected location'
)

$ErrorActionPreference = 'Stop'
$toolRoot = Split-Path -Parent $PSScriptRoot
$cli = Join-Path $toolRoot '.venv\Scripts\pymobiledevice3.exe'

if (-not (Test-Path -LiteralPath $cli)) {
    throw 'Run Setup-iPhoneLocation.ps1 first.'
}

$lat = $Latitude.ToString([Globalization.CultureInfo]::InvariantCulture)
$lon = $Longitude.ToString([Globalization.CultureInfo]::InvariantCulture)

Write-Host "$Name location session is starting." -ForegroundColor Cyan
Write-Host 'Keep this window open. Press Enter or Ctrl+C when you want the session to end.'
Write-Host 'Run Restore-RealLocation.ps1 afterward if Maps does not return to the real location.'

try {
    & $cli developer dvt simulate-location set --userspace -- $lat $lon
} finally {
    Write-Host 'Location session ended. Clearing the simulated location...' -ForegroundColor Yellow
    & $cli developer dvt simulate-location clear --userspace
}
