# Runs Dart from the first SDK found: this project's .tools, a shared
# .tools next to the client folder, %USERPROFILE%\develop\flutter, or the
# PATH.
# Plain $args, not a param block: an advanced script would swallow
# flags such as -d as PowerShell's own -Debug.
$DartArgs = $args

$projectDirectory = Split-Path -Parent $PSScriptRoot
$parentDirectory = Split-Path -Parent $projectDirectory
$candidates = @(
    (Join-Path $projectDirectory '.tools\flutter\bin\dart.bat'),
    (Join-Path $parentDirectory '.tools\flutter\bin\dart.bat'),
    (Join-Path $env:USERPROFILE 'develop\flutter\bin\dart.bat')
)
$dart = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $dart) {
    $installed = Get-Command dart -ErrorAction SilentlyContinue
    if (-not $installed) {
        throw 'Dart was not found. Install it and add it to PATH, or place the SDK in .tools/flutter.'
    }
    $dart = $installed.Source
}
& $dart @DartArgs
exit $LASTEXITCODE
