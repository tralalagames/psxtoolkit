param([string]$Godot = 'D:\Development\Godot\Godot_v4.7.2-stable_win64_console.exe', [switch]$Capture)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $projectRoot '.godot\workspace-check-project'
New-Item -ItemType Directory -Path "$fixture\addons", "$fixture\addons\check_harness", "$fixture\tests", "$fixture\profile" -Force | Out-Null
New-Item -ItemType Directory -Path "$fixture\captures" -Force | Out-Null
Set-Content -LiteralPath "$fixture\captures\.gdignore" -Value '' -Encoding utf8
Set-Content -LiteralPath "$fixture\profile\.gdignore" -Value '' -Encoding utf8
Copy-Item -LiteralPath "$projectRoot\addons\psx_toolkit" -Destination "$fixture\addons" -Recurse -Force
Copy-Item -LiteralPath "$projectRoot\examples" -Destination $fixture -Recurse -Force
Copy-Item -LiteralPath "$PSScriptRoot\workspace_editor_check.gd" -Destination "$fixture\tests\workspace_editor_check.gd" -Force
$env:APPDATA = "$fixture\profile"
$env:LOCALAPPDATA = "$fixture\profile"
@'
config_version=5
[application]
config/name="PSX Workspace Checks"
[rendering]
renderer/rendering_method="gl_compatibility"
'@ | Set-Content -LiteralPath "$fixture\project.godot" -Encoding utf8
@'
[plugin]
name="Workspace Check Harness"
description="Isolated workspace validation."
author="Tralala Games"
version="1"
script="plugin.gd"
'@ | Set-Content -LiteralPath "$fixture\addons\check_harness\plugin.cfg" -Encoding utf8
@'
@tool
extends EditorPlugin
func _enter_tree():
    var check = load("res://tests/workspace_editor_check.gd").new()
    check.host = self
    add_child(check)
'@ | Set-Content -LiteralPath "$fixture\addons\check_harness\plugin.gd" -Encoding utf8
& $Godot --headless --editor --path $fixture --import --quit --log-file "$fixture\import.log"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Add-Content -LiteralPath "$fixture\project.godot" -Value "`n[editor_plugins]`nenabled=PackedStringArray(`"res://addons/psx_toolkit/plugin.cfg`", `"res://addons/check_harness/plugin.cfg`")" -Encoding utf8
if ($Capture) {
    Add-Content -LiteralPath "$fixture\project.godot" -Value "`n[psx_tests]`ncapture=true" -Encoding utf8
    & $Godot --editor --path $fixture --log-file "$PSScriptRoot\workspace-check.log"
} else {
    & $Godot --headless --editor --path $fixture --log-file "$PSScriptRoot\workspace-check.log"
}
$checkExit = $LASTEXITCODE
$errors = Select-String -LiteralPath "$PSScriptRoot\workspace-check.log" -Pattern 'SCRIPT ERROR:|ERROR:'
if ($errors) { $errors; exit 1 }
exit $checkExit
