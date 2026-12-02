param([string]$Godot = 'D:\Development\Godot\Godot_v4.7.2-stable_win64_console.exe', [switch]$Capture)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path $projectRoot '.godot\editor-check-project'
New-Item -ItemType Directory -Path "$fixture\addons", "$fixture\addons\check_harness", "$fixture\tests", "$fixture\profile" -Force | Out-Null
Set-Content -LiteralPath "$fixture\profile\.gdignore" -Value "" -Encoding utf8
Copy-Item -LiteralPath "$projectRoot\addons\psx_toolkit" -Destination "$fixture\addons" -Recurse -Force
Copy-Item -LiteralPath "$projectRoot\examples" -Destination $fixture -Recurse -Force
Copy-Item -LiteralPath "$PSScriptRoot\editor_check.gd" -Destination "$fixture\tests\editor_check.gd" -Force
Copy-Item -LiteralPath "$PSScriptRoot\capture_inventory_editor.gd" -Destination "$fixture\tests\capture_inventory_editor.gd" -Force
$checkScript = if ($Capture) { 'capture_inventory_editor.gd' } else { 'editor_check.gd' }
$env:APPDATA = "$fixture\profile"
$env:LOCALAPPDATA = "$fixture\profile"
$baseConfig = @'
config_version=5
[application]
config/name="PSX Timeline Editor Checks"
[rendering]
renderer/rendering_method="gl_compatibility"
'@
Set-Content -LiteralPath "$fixture\project.godot" -Value $baseConfig -Encoding utf8
@'
[plugin]
name="Timeline Check Harness"
description="Isolated editor validation."
author="Tralala Games"
version="1"
script="plugin.gd"
'@ | Set-Content -LiteralPath "$fixture\addons\check_harness\plugin.cfg" -Encoding utf8
$harness = @'
@tool
extends EditorPlugin
func _enter_tree():
    var check = load("res://tests/EDITOR_CHECK_SCRIPT").new()
    check.host = self
    add_child(check)
'@
$harness.Replace('EDITOR_CHECK_SCRIPT', $checkScript) | Set-Content -LiteralPath "$fixture\addons\check_harness\plugin.gd" -Encoding utf8
& $Godot --headless --editor --path $fixture --import --quit --log-file "$fixture\import.log"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Add-Content -LiteralPath "$fixture\project.godot" -Value "`n[editor_plugins]`nenabled=PackedStringArray(`"res://addons/check_harness/plugin.cfg`")" -Encoding utf8
if ($Capture) {
    & $Godot --editor --path $fixture --log-file "$PSScriptRoot\editor-check.log"
} else {
    & $Godot --headless --editor --path $fixture --log-file "$PSScriptRoot\editor-check.log"
}
$checkExit = $LASTEXITCODE
$errors = Select-String -LiteralPath "$PSScriptRoot\editor-check.log" -Pattern 'SCRIPT ERROR:|ERROR:'
if ($errors) { $errors; exit 1 }
exit $checkExit
