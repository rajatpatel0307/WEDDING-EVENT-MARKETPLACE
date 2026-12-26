param(
    [string]$DeviceId,
    [ValidateSet('profile', 'debug')]
    [string]$BuildMode = 'profile'
)

$ErrorActionPreference = 'Stop'
$appRoot = Split-Path -Parent $PSScriptRoot
$adbCommand = Get-Command adb -ErrorAction SilentlyContinue
if ($adbCommand) {
    $adbPath = $adbCommand.Source
} else {
    $sdkLine = Get-Content -LiteralPath (Join-Path $appRoot 'android/local.properties') |
        Where-Object { $_ -match '^sdk\.dir=' } | Select-Object -First 1
    if (-not $sdkLine) { throw 'Android SDK not found. Add adb to PATH or configure android/local.properties.' }
    $sdkPath = ($sdkLine -replace '^sdk\.dir=', '').Replace('\\', '\').Replace('\:', ':')
    $adbPath = Join-Path $sdkPath 'platform-tools/adb.exe'
}

$devices = @(& $adbPath devices | ForEach-Object {
    if ($_ -match '^(\S+)\s+device\s*$' -and $Matches[1] -notlike 'emulator-*') {
        $Matches[1]
    }
})
if ($LASTEXITCODE -ne 0) { throw 'Unable to list Android devices.' }
if (-not $DeviceId) {
    if ($devices.Count -ne 1) { throw 'Connect and authorize one USB phone, or pass -DeviceId SERIAL.' }
    $DeviceId = $devices[0]
}
if ($DeviceId -notin $devices) { throw 'The selected phone is not connected and authorized for USB debugging.' }

& $adbPath -s $DeviceId reverse tcp:8000 tcp:8000
if ($LASTEXITCODE -ne 0) { throw 'Unable to forward the local backend on port 8000 to the phone.' }

Push-Location $appRoot
try {
    $flutterArguments = @('run', '-d', $DeviceId, "--$BuildMode", '--dart-define-from-file=config/development.usb.json')
    if (Test-Path -LiteralPath (Join-Path $appRoot 'config/push.local.json')) {
        if (-not (Test-Path -LiteralPath (Join-Path $appRoot 'android/app/google-services.json'))) {
            throw 'Firebase push configuration exists, but android/app/google-services.json is missing.'
        }
        $flutterArguments += '--dart-define-from-file=config/push.local.json'
    }
    & flutter @flutterArguments
    if ($LASTEXITCODE -ne 0) { throw 'Flutter could not run the app.' }
} finally {
    Pop-Location
}
