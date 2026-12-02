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

    [string]$IdentityFile
)

$ErrorActionPreference = 'Stop'
$ssh = Get-Command ssh.exe -ErrorAction Stop
$target = "$SshUser@$VpsHost"
$stateFile = Join-Path (Join-Path $env:LOCALAPPDATA 'CyberCommute') "tunnel-$LocalPort.json"

if (Test-Path -LiteralPath $stateFile) {
    $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    if ($state.target -eq $target -and [int]$state.localPort -eq $LocalPort) {
        $process = Get-Process -Id ([int]$state.processId) -ErrorAction SilentlyContinue
        if ($process) {
            $expectedStart = [datetime]::Parse($state.processStarted).ToUniversalTime()
            $actualStart = $process.StartTime.ToUniversalTime()
            if ($process.ProcessName -eq 'ssh' -and
                [math]::Abs(($actualStart - $expectedStart).TotalSeconds) -lt 2) {
                Stop-Process -Id $process.Id
            }
        }
    }
    Remove-Item -LiteralPath $stateFile -Force
}

$commonArgs = @('-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15')
if ($IdentityFile) {
    $resolvedIdentity = (Resolve-Path -LiteralPath $IdentityFile).Path
    $commonArgs += @('-i', $resolvedIdentity)
}

& $ssh.Source @commonArgs $target 'sudo -n /usr/local/sbin/cyber-browser-control stop'
if ($LASTEXITCODE -ne 0) {
    throw 'The local tunnel was closed, but the remote browser could not be stopped.'
}

Write-Host 'SSH tunnel and VPS browser stopped.' -ForegroundColor Green
