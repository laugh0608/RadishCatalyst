#!/usr/bin/env python3
"""Dependency-free static checks for the formal Godot 4.x game/ project."""

from __future__ import annotations

import re
import sys
from pathlib import Path


RES_PATH_ATTR = re.compile(r'path="(res://[^"]+)"')
SCRIPT_RES_REF = re.compile(r'(?:preload|load|extends)\s*\(?\s*"(res://[^"]+)"')
FORBIDDEN_IMPORT = re.compile(r'(?:preload|load|extends)\s*\(?\s*"[^"]*(?:\.\./|\blegacy/|\bclient/)')


def relative(repo_root: Path, path: Path) -> str:
    return path.relative_to(repo_root).as_posix()


def check_game_project(repo_root: Path) -> list[str]:
    game_root = repo_root / "game"
    errors: list[str] = []

    project_file = game_root / "project.godot"
    if not project_file.is_file():
        return ["game/project.godot: missing formal Godot project file"]

    for path in sorted(game_root.rglob("*")):
        if not path.is_file() or ".godot" in path.parts:
            continue
        suffix = path.suffix.lower()
        if suffix not in {".tscn", ".tres", ".godot", ".gd"}:
            continue
        label = relative(repo_root, path)
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError) as exc:
            errors.append(f"{label}: cannot read UTF-8 text: {exc}")
            continue

        if suffix in {".tscn", ".tres", ".godot"}:
            for match in RES_PATH_ATTR.finditer(text):
                res_path = match.group(1)
                target = game_root / res_path[len("res://"):]
                if not target.is_file():
                    errors.append(f"{label}: missing resource {res_path}")
        elif suffix == ".gd":
            uid_path = path.with_name(f"{path.name}.uid")
            if not uid_path.is_file():
                errors.append(f"{label}: missing Godot script uid sidecar {uid_path.name}")
            for line_no, line in enumerate(text.splitlines(), 1):
                stripped = line.strip()
                if stripped.startswith("#"):
                    continue
                if FORBIDDEN_IMPORT.search(line):
                    errors.append(f"{label}:{line_no}: formal game/ must not import legacy/ or client/")
                for match in SCRIPT_RES_REF.finditer(line):
                    res_path = match.group(1)
                    target = game_root / res_path[len("res://"):]
                    if not target.is_file():
                        errors.append(f"{label}:{line_no}: missing script/resource reference {res_path}")

    return errors


def main() -> int:
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]
    errors = check_game_project(repo_root)
    if errors:
        print("Formal game static checks failed:", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    gd_count = sum(1 for p in (repo_root / "game").rglob("*.gd") if ".godot" not in p.parts)
    scene_count = sum(1 for p in (repo_root / "game").rglob("*.tscn") if ".godot" not in p.parts)
    print(f"Formal game static checks passed ({scene_count} scenes, {gd_count} scripts).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
