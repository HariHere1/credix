$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location -LiteralPath $projectRoot

$settingsPath = Join-Path $projectRoot 'supabase.local.json'
if (-not (Test-Path -LiteralPath $settingsPath -PathType Leaf)) {
    throw 'CREDIX Supabase settings are missing. Copy supabase.local.json.example to supabase.local.json and add the project URL and publishable key.'
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter was not found on PATH. Open this project from a terminal where the flutter command is available.'
}

$zenCandidates = @(
    (Join-Path $env:ProgramFiles 'Zen Browser\zen.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Zen Browser\zen.exe')
)
$zenExecutable = $zenCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $zenExecutable) {
    throw 'Zen Browser was not found in Program Files or your local Programs folder.'
}

$port = 7357
$url = "http://127.0.0.1:$port/"
$probe = [System.Net.Sockets.TcpClient]::new()
$portInUse = $false
try {
    $connect = $probe.BeginConnect('127.0.0.1', $port, $null, $null)
    if ($connect.AsyncWaitHandle.WaitOne(500)) {
        try {
            $probe.EndConnect($connect)
            $portInUse = $true
        }
        catch {
            $portInUse = $false
        }
    }
}
finally {
    $probe.Dispose()
}
if ($portInUse) {
    throw "Port $port is already in use. Close the existing local admin server and try again."
}

$flutterArguments = "run -d web-server --web-hostname 127.0.0.1 --web-port $port -t lib/main_admin.dart --dart-define-from-file=supabase.local.json"
$terminalArguments = "/k `"flutter $flutterArguments`""
Start-Process -FilePath $env:ComSpec -ArgumentList $terminalArguments -WorkingDirectory $projectRoot

$deadline = [DateTime]::UtcNow.AddSeconds(90)
$serverReady = $false
while ([DateTime]::UtcNow -lt $deadline) {
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 2
        if ([int]$response.StatusCode -eq 200) {
            $serverReady = $true
            break
        }
        Start-Sleep -Milliseconds 500
    }
    catch {
        Start-Sleep -Milliseconds 500
    }
}

if (-not $serverReady) {
    throw "Flutter's web server did not become ready at $url within 90 seconds. Check the Flutter terminal for errors."
}

Start-Process -FilePath $zenExecutable -ArgumentList $url
