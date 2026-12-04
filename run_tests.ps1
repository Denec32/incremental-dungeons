# Runs the GUT test suite headless. Exits non-zero if a test fails or a script
# does not parse. Extra arguments are passed to GUT; quote them, for example:
#   .\run_tests.ps1 '-gselect=test_goblin.gd' '-gunit_test_name=test_near_miss'
# Godot is taken from $env:GODOT, then PATH, then the default install folder.
$godot = $env:GODOT
if (-not $godot) { $godot = (Get-Command godot -ErrorAction SilentlyContinue).Source }
if (-not $godot) { $godot = 'C:\Program Files\Godot\Godot.exe' }
if (-not (Test-Path $godot)) {
    Write-Error "Godot not found. Set `$env:GODOT to the Godot executable."
    exit 1
}

# Import first so a fresh clone knows the project's and GUT's class names.
# Piping makes PowerShell wait for Godot and set $LASTEXITCODE.
& $godot --headless --path $PSScriptRoot --import | Out-Null
$output = & $godot --headless --path $PSScriptRoot -s addons/gut/gut_cmdln.gd @args 2>&1 |
    ForEach-Object { Write-Host "$_"; "$_" }
$exitCode = $LASTEXITCODE

# GUT skips a test file that does not parse and still reports success.
if ($output -match 'Parse Error|Ignoring script') {
    Write-Host "FAILED: a script did not load, so some tests did not run. See the errors above."
    exit 1
}
exit $exitCode
