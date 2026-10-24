# Starts the Android emulator if none is running, then runs Selfwright on it.
#
#   .\scripts\run-emulator.ps1                 run with hot reload
#   .\scripts\run-emulator.ps1 --start-only    just make sure the emulator is up
#   .\scripts\run-emulator.ps1 --release       extra flags go to `flutter run`
#
# Set SELFWRIGHT_AVD to use another emulator than Medium_Phone_API_37.0.

$startOnly = $args -contains '--start-only'
$runArgs = @($args | Where-Object { $_ -ne '--start-only' })

$adb = Join-Path $env:LOCALAPPDATA 'Android\sdk\platform-tools\adb.exe'
$flutter = Join-Path $PSScriptRoot 'flutter.ps1'
$avd = if ($env:SELFWRIGHT_AVD) { $env:SELFWRIGHT_AVD } else { 'Medium_Phone_API_37.0' }

if (-not (Test-Path -LiteralPath $adb)) {
    throw "adb was not found at $adb. Install the Android SDK platform tools."
}

function Get-RunningEmulator {
    $lines = & $adb devices 2>$null
    foreach ($line in $lines) {
        if ($line -match '^(emulator-\d+)\s+device$') { return $Matches[1] }
    }
    return $null
}

$device = Get-RunningEmulator
if (-not $device) {
    Write-Host "Starting the emulator $avd..."
    & $flutter emulators --launch $avd
    for ($i = 0; $i -lt 60 -and -not $device; $i++) {
        Start-Sleep -Seconds 3
        $device = Get-RunningEmulator
    }
    if (-not $device) {
        throw "The emulator $avd did not come up. Start it from Android Studio's Device Manager and try again."
    }
}

Write-Host "Waiting for $device to finish booting..."
for ($i = 0; $i -lt 60; $i++) {
    $booted = & $adb -s $device shell getprop sys.boot_completed 2>$null
    if ("$booted".Trim() -eq '1') { break }
    Start-Sleep -Seconds 3
}

if ($startOnly) {
    Write-Host "$device is ready."
    exit 0
}

Write-Host "Running Selfwright on $device. Press r to hot reload, R to restart, q to quit."
& $flutter run -d $device @runArgs
exit $LASTEXITCODE
