[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
)

$ErrorActionPreference = "Stop"

$requiredTextByFile = @{
    "docs/archive/features-demo-v1/demo-playable-ui-and-art-pass-v1.md" = @(
        "启动界面与基地首屏第一印象",
        "新游戏",
        "载入存档",
        "联机（暂不开放）",
        "不开发真实联机"
    )
    "legacy/client-demo/scenes/boot/Boot.tscn" = @(
        "res://scripts/boot/boot.gd"
    )
    "legacy/client-demo/scripts/boot/boot.gd" = @(
        "STARTUP_MENU_SCENE",
        "StartupMenu",
        "SliceSaveService",
        "startup_load"
    )
    "legacy/client-demo/scenes/ui/StartupMenu.tscn" = @(
        "StartupMenu",
        "res://assets/ui/system/startup_world_backdrop.png",
        "res://assets/themes/slice_ui_system_theme.tres",
        "新游戏",
        "载入存档",
        "联机（暂不开放）",
        "设置",
        "退出"
    )
    "legacy/client-demo/scripts/ui/startup_menu.gd" = @(
        "class_name StartupMenu",
        "SYSTEM_PRIMARY_STYLE",
        "_is_unreadable_summary",
        "configure_save_summary",
        "multiplayer_button.disabled = true"
    )
    "legacy/client-demo/scripts/game/game_root.gd" = @(
        "startup_load_slot_id",
        "_load_from_slot(startup_load_slot_id)"
    )
    "legacy/client-demo/scripts/checks/demo_startup_shell_check.gd" = @(
        "Demo startup shell checks passed.",
        "_check_startup_menu_structure",
        "_check_startup_menu_save_state",
        "_check_boot_starts_on_menu"
    )
    "legacy/checks-2d/check-client.sh" = @(
        "check-client-demo-startup-shell.py",
        "demo_startup_shell_check.gd"
    )
    "legacy/checks-2d/check-client.ps1" = @(
        "check-client-demo-startup-shell.ps1"
    )
    "legacy/checks-2d/check-client-flow.ps1" = @(
        "demo_startup_shell_check.gd"
    )
}

$errors = [System.Collections.Generic.List[string]]::new()

foreach ($relativePath in $requiredTextByFile.Keys) {
    $path = Join-Path $RepoRoot $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        $errors.Add("${relativePath}: missing file")
        continue
    }

    $content = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    foreach ($requiredText in $requiredTextByFile[$relativePath]) {
        if (-not $content.Contains($requiredText)) {
            $errors.Add("${relativePath}: missing demo startup shell text '${requiredText}'")
        }
    }
}

if ($errors.Count -gt 0) {
    foreach ($errorMessage in $errors) {
        Write-Error $errorMessage
    }
    exit 1
}

Write-Host "Client demo startup shell checks passed."
