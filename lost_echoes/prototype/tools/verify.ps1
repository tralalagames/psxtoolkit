param([string]$Godot = 'D:/Development/Godot/Godot_v4.7.2-stable_win64_console.exe', [switch]$Capture)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$oldAppData = $env:APPDATA
$oldLocalAppData = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $project '.godot/lost-echoes-test-profile'
    $env:LOCALAPPDATA = $env:APPDATA
    New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
    $log = Join-Path $project '.godot/lost-echoes-verify.log'
    & $Godot --headless --path $project --script res://lost_echoes/prototype/tools/check.gd --quit-after 6000 *> $log
    $result = $LASTEXITCODE
    Get-Content -LiteralPath $log
    if ($result -ne 0 -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|ERROR:|FAIL:') -or -not (Select-String -LiteralPath $log -SimpleMatch 'Lost Echoes checks: PASS')) { throw 'Lost Echoes gameplay checks failed.' }
    if ($Capture) {
        & $Godot --path $project --script res://lost_echoes/prototype/tools/capture.gd --quit-after 1800
        if ($LASTEXITCODE -ne 0) { throw 'Capture failed.' }
    }
} finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalAppData
}
