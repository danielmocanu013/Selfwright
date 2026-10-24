# Runs Flutter from the first SDK found: this project's .tools, a shared
# .tools next to the client folder, %USERPROFILE%\develop\flutter, or the
# PATH.
# Plain $args, not a param block: an advanced script would swallow
# flags such as -d as PowerShell's own -Debug.
$FlutterArgs = $args

$projectDirectory = Split-Path -Parent $PSScriptRoot
$parentDirectory = Split-Path -Parent $projectDirectory
$candidates = @(
    (Join-Path $projectDirectory '.tools\flutter\bin\flutter.bat'),
    (Join-Path $parentDirectory '.tools\flutter\bin\flutter.bat'),
    (Join-Path $env:USERPROFILE 'develop\flutter\bin\flutter.bat')
)
$flutter = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $flutter) {
    $installed = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $installed) {
        throw 'Flutter was not found. Install it and add it to PATH, or place the SDK in .tools/flutter.'
    }
    $flutter = $installed.Source
}
& $flutter @FlutterArgs
exit $LASTEXITCODE
