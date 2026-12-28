#!/usr/bin/env python3
import sys
from pathlib import Path


REQUIRED_TEXT_BY_FILE = {
    "docs/archive/features-demo-v1/demo-playable-ui-and-art-pass-v1.md": [
        "启动界面与基地首屏第一印象",
        "新游戏",
        "载入存档",
        "联机（暂不开放）",
        "不开发真实联机",
    ],
    "legacy/client-demo/scenes/boot/Boot.tscn": [
        "res://scripts/boot/boot.gd",
    ],
    "legacy/client-demo/scripts/boot/boot.gd": [
        "STARTUP_MENU_SCENE",
        "StartupMenu",
        "SliceSaveService",
        "startup_load",
    ],
    "legacy/client-demo/scenes/ui/StartupMenu.tscn": [
        "StartupMenu",
        "res://assets/ui/system/startup_world_backdrop.png",
        "res://assets/themes/slice_ui_system_theme.tres",
        "新游戏",
        "载入存档",
        "联机（暂不开放）",
        "设置",
        "退出",
    ],
    "legacy/client-demo/scripts/ui/startup_menu.gd": [
        "class_name StartupMenu",
        "SYSTEM_PRIMARY_STYLE",
        "_is_unreadable_summary",
        "configure_save_summary",
        "multiplayer_button.disabled = true",
    ],
    "legacy/client-demo/scripts/game/game_root.gd": [
        "startup_load_slot_id",
        "_load_from_slot(startup_load_slot_id)",
    ],
    "legacy/client-demo/scripts/checks/demo_startup_shell_check.gd": [
        "Demo startup shell checks passed.",
        "_check_startup_menu_structure",
        "_check_startup_menu_save_state",
        "_check_boot_starts_on_menu",
    ],
    "legacy/checks-2d/check-client.sh": [
        "check-client-demo-startup-shell.py",
        "demo_startup_shell_check.gd",
    ],
    "legacy/checks-2d/check-client.ps1": [
        "check-client-demo-startup-shell.ps1",
    ],
    "legacy/checks-2d/check-client-flow.ps1": [
        "demo_startup_shell_check.gd",
    ],
}


def main() -> int:
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[2]
    errors: list[str] = []

    for relative_path, required_texts in REQUIRED_TEXT_BY_FILE.items():
        path = repo_root / relative_path
        if not path.is_file():
            errors.append(f"{relative_path}: missing file")
            continue
        content = path.read_text(encoding="utf-8")
        for required_text in required_texts:
            if required_text not in content:
                errors.append(f"{relative_path}: missing demo startup shell text '{required_text}'")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1

    print("Client demo startup shell checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
