[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9.-]*$')]
    [string]$VpsHost,

    [Parameter(Mandatory)]
    [ValidatePattern('^[a-zA-Z_][a-zA-Z0-9_.-]*$')]
    [string]$SshUser,

    [ValidateRange(1024, 65535)]
    [int]$LocalPort = 16081,

    [string]$IdentityFile,

    [switch]$NoOpen
)

$ErrorActionPreference = 'Stop'

$ssh = Get-Command ssh.exe -ErrorAction Stop
$target = "$SshUser@$VpsHost"
$url = "http://127.0.0.1:$LocalPort/vnc.html?autoconnect=true&resize=scale"
$stateRoot = Join-Path $env:LOCALAPPDATA 'CyberCommute'
$stateFile = Join-Path $stateRoot "tunnel-$LocalPort.json"

$commonArgs = @(
    '-o', 'BatchMode=yes',
    '-o', 'ConnectTimeout=15',
    '-o', 'ServerAliveInterval=30',
    '-o', 'ServerAliveCountMax=3'
)
if ($IdentityFile) {
    $resolvedIdentity = (Resolve-Path -LiteralPath $IdentityFile).Path
    $commonArgs += @('-i', $resolvedIdentity)
}

& $ssh.Source @commonArgs $target 'sudo -n /usr/local/sbin/cyber-browser-control start'
if ($LASTEXITCODE -ne 0) {
    throw 'Could not start the VPS browser. Verify key login and the server installation.'
}

$ready = $false
try {
    $ready = (Invoke-WebRequest -Uri $url -TimeoutSec 2).StatusCode -eq 200
} catch { }

$tunnel = $null
if (-not $ready) {
    $tunnelArgs = @(
        $commonArgs
        '-o', 'ExitOnForwardFailure=yes',
        '-N',
        '-L', "127.0.0.1:${LocalPort}:127.0.0.1:16081",
        $target
    )
    $quotedTunnelArgs = ($tunnelArgs | ForEach-Object {
        if ($_ -match '[\s"]') {
            '"' + ($_ -replace '"', '\"') + '"'
        } else {
            $_
        }
    }) -join ' '

    $tunnel = Start-Process `
        -FilePath $ssh.Source `
        -ArgumentList $quotedTunnelArgs `
        -WindowStyle Hidden `
        -PassThru

    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        Start-Sleep -Seconds 1
        $tunnel.Refresh()
        if ($tunnel.HasExited) {
            throw 'SSH tunnel stopped before noVNC became ready.'
        }
        try {
            $ready = (Invoke-WebRequest -Uri $url -TimeoutSec 2).StatusCode -eq 200
        } catch { }
        if ($ready) { break }
    }
}

if (-not $ready) {
    if ($tunnel -and -not $tunnel.HasExited) {
        Stop-Process -Id $tunnel.Id
    }
    throw 'The remote browser did not become ready. Run the server verifier.'
}

if ($tunnel) {
    New-Item -ItemType Directory -Force -Path $stateRoot | Out-Null
    [pscustomobject]@{
        processId      = $tunnel.Id
        processStarted = $tunnel.StartTime.ToUniversalTime().ToString('o')
        target         = $target
        localPort      = $LocalPort
    } | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding utf8
}

if (-not $NoOpen) {
    Start-Process $url
}

Write-Host "VPS browser ready: $url" -ForegroundColor Green
Write-Host 'The web page runs on the VPS; this PC only displays it through SSH.'
