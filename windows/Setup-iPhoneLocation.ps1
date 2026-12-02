[CmdletBinding()]
param(
    [string]$PythonCommand = 'py',
    [string]$PythonVersion = '-3.12',
    [string]$Pymobiledevice3Version = '11.62.0'
)

$ErrorActionPreference = 'Stop'
$toolRoot = Split-Path -Parent $PSScriptRoot
$venv = Join-Path $toolRoot '.venv'
$python = Join-Path $venv 'Scripts\python.exe'

if (-not (Get-Command $PythonCommand -ErrorAction SilentlyContinue)) {
    throw 'Python was not found. Install Python 3.12 from python.org, then run this script again.'
}

if (-not (Test-Path -LiteralPath $python)) {
    if ($PythonCommand -eq 'py') {
        & $PythonCommand $PythonVersion -m venv $venv
    } else {
        & $PythonCommand -m venv $venv
    }
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the Python virtual environment.' }
}

& $python -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) { throw 'Could not update pip.' }

& $python -m pip install "pymobiledevice3==$Pymobiledevice3Version"
if ($LASTEXITCODE -ne 0) { throw 'Could not install pymobiledevice3 from PyPI.' }

$cli = Join-Path $venv 'Scripts\pymobiledevice3.exe'
& $cli usbmux list
if ($LASTEXITCODE -ne 0) {
    throw 'pymobiledevice3 is installed, but no usable iPhone connection was found.'
}

Write-Host 'pymobiledevice3 is installed and the device connection was detected.' -ForegroundColor Green
